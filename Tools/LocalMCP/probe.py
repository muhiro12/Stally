"""Check the Mac relay and real tools against an isolated in-memory library."""

import base64
import json
import os
from pathlib import Path
import plistlib
import re
import select
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]
BUNDLE = "com.example.StallyMCPProbe"


def build(work):
    original = ROOT / "Stally.xcodeproj"
    project = work / original.name
    project.mkdir()
    spec = json.loads(subprocess.check_output([
        "plutil", "-convert", "json", "-o", "-", original / "project.xcproj",
    ]))
    target, = spec["targets"]
    settings = target["build-settings"]
    for key in list(settings):
        if key.startswith(("CODE_SIGN", "INFOPLIST", "PRODUCT_", "ENABLE_USER_SELECTED",
                           "DEVELOPMENT_TEAM", "REGISTER_APP_GROUPS")):
            del settings[key]
    settings.update(PRODUCT_NAME="Stally", PRODUCT_BUNDLE_IDENTIFIER=BUNDLE,
                    CODE_SIGN_IDENTITY="-", CODE_SIGN_STYLE="Manual", LM_SKIP_METADATA_EXTRACTION="YES")
    (project / "project.xcproj").write_text(json.dumps(spec))
    pins = Path("project.xcworkspace/xcshareddata/swiftpm/Package.resolved")
    (project / pins).parent.mkdir(parents=True)
    shutil.copy(original / pins, project / pins)
    for name in ("Stally", "StallyLibrary"):
        shutil.copytree(ROOT / name, work / name, ignore=shutil.ignore_patterns(".swiftpm", ".build", "xcuserdata"))
    entry = work / "Stally/Sources/LocalMCP/StallyMCPEntry.swift"
    shutil.copy(Path(__file__).with_name("Probe.swift"), entry)
    subprocess.run([
        "xcodebuild", "-project", project, "-scheme", "Stally", "-configuration", "Debug",
        "-destination", "platform=macOS", "-derivedDataPath", work / "BuildData",
        "-disableAutomaticPackageResolution", "build",
    ], cwd=work, check=True)
    return work / "BuildData/Build/Products/Debug/Stally.app"


def verified_command(app):
    subprocess.run(["codesign", "--verify", "--deep", "--strict", app], check=True)
    rights = plistlib.loads(subprocess.check_output(["codesign", "-d", "--entitlements", "-", "--xml", app]))
    info = plistlib.loads((app / "Contents/Info.plist").read_bytes())
    if (info["CFBundleIdentifier"] != BUNDLE or info["CFBundleExecutable"] != "Stally"
            or {"CFBundleURLTypes", "CFBundleDocumentTypes", "UTExportedTypeDeclarations"} & info.keys()
            or not rights.get("com.apple.security.app-sandbox")
            or rights.keys() - {"com.apple.security.app-sandbox", "com.apple.security.get-task-allow"}):
        raise ValueError("Unexpected test host identity or entitlements")
    return app / "Contents/MacOS/Stally"


def receive(stream):
    if not select.select([stream], [], [], 30)[0]:
        raise TimeoutError("Probe timed out")
    line = stream.readline()
    if not line:
        raise RuntimeError("Probe exited early")
    return line


def run_client(home, env, mode, control):
    process = subprocess.Popen(["codex", "app-server"], cwd=home, env=env,
                               stdin=subprocess.PIPE, stdout=subprocess.PIPE, bufsize=0)
    sequence = 0

    def send(method, params=None):
        nonlocal sequence
        sequence += 1
        request = {"method": method}
        if params is not None:
            request.update(id=sequence, params=params)
        process.stdin.write((json.dumps(request) + "\n").encode())
        if params is None:
            return
        while True:
            response = json.loads(receive(process.stdout))
            if response.get("id") == sequence and "method" not in response:
                if "error" in response:
                    raise ValueError(response["error"])
                return response["result"]

    def call(tool, rejected=False, **arguments):
        try:
            reply = send("mcpServer/tool/call", {
                "threadId": thread, "server": "stally-probe", "tool": tool, "arguments": arguments,
            })
        except ValueError:
            if rejected:
                return
            raise
        if rejected:
            assert reply.get("isError"), tool
            return
        assert not reply.get("isError"), tool
        return json.loads(reply["content"][0]["text"])

    try:
        send("initialize", {"clientInfo": {"name": "stally_probe", "version": "1"}})
        send("initialized")
        thread = send("thread/start", {"cwd": str(home), "ephemeral": True})["thread"]["id"]
        status = send("mcpServerStatus/list", {
            "serverName": "stally-probe", "threadId": thread, "detail": "toolsAndAuthOnly",
        })
        server, = [value for value in status["data"] if value["name"] == "stally-probe"]
        expected = {re.sub(r"(?<!^)([A-Z])", r"_\1", path.stem[:-6]).lower()
                    for path in (ROOT / "Stally/Sources/Intents").glob("*Intent.swift")
                    if "isDiscoverable = false" not in path.read_text()}
        assert expected == set(server["tools"]), expected ^ set(server["tools"])
        print(f"Discovered {len(expected)} tools ({mode})", flush=True)
        if mode == "deny":
            call("find_items", rejected=True)
            control(None, "prompt")
            return
        assert call("find_items") == []
        control(None, "prompt")
        if mode == "expire":
            control("expire")
            call("find_items", rejected=True)
            control(None, "prompt")
            return
        exercise(call, control)
        control("revoke")
        call("find_items", rejected=True)
    finally:
        process.stdin.close()
        try:
            process.wait(timeout=5)
        except subprocess.TimeoutExpired:
            process.kill()
            process.wait()


def exercise(call, control):
    call("create_item", name="Test", unknown=True, rejected=True)
    call("find_items", scope="missing", rejected=True)
    item = call("create_item", name="Test", note="Keep", link="https://example.com/")["id"]
    assert call("open_item", item=item)
    control(None, "presentation")
    call("open_item_link", item=item, rejected=True)
    control(None, "confirmation")
    assert call("edit_item", item=item, name="Edited")["note"] == "Keep"
    assert call("get_item_details", item=item)["name"] == "Edited"
    assert "Edited" in call("get_item_content", item=item)
    call("set_item_favorite", item=item, favorite=True)
    assert call("find_items", favoritesOnly=True)[0]["id"] == item
    call("set_item_archive", item=item, archived=True)
    assert not call("find_items")
    call("set_item_archive", item=item, archived=False)
    call("set_item_recording", item=item, enabled=False)
    call("record_now", item=item, rejected=True)
    call("set_item_recording", item=item, enabled=True)
    mark = call("add_mark", item=item, localDateTime="2020-04-05")["id"]
    call("correct_mark", mark=mark, localDateTime="2020-04-06T12:00")
    assert call("get_item_marks", item=item)[0]["localDateTime"] == "2020-04-06T12:00"
    call("record_now", item=item)
    call("record_today", item=item)
    assert len(call("get_item_marks", item=item)) == 3
    period = call("add_period", item=item, start="2018")["id"]
    call("end_period", period=period, end="2020")
    call("correct_period", period=period, start="2019")
    assert call("get_item_periods", item=item)[0]["end"] == "2020"
    assert call("resume_period", period=period, start="2021")["id"] != period
    assert call("get_period_readings", item=item)
    tag = call("create_tag", name="First")["id"]
    survivor = call("create_tag", name="Second")["id"]
    call("rename_tag", tag=tag, name="Renamed")
    call("assign_tags", item=item, tags=[tag])
    assert call("get_item_tags", item=item)[0]["name"] == "Renamed"
    image = ("iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk"
             "+A8AAQUBAScY42YAAAAASUVORK5CYII=")
    call("attach_photo", item=item, file=image)
    photo = call("get_item_photos", item=item)[0]["id"]
    call("edit_photo_caption", photo=photo, caption="First")
    call("move_photo", photo=photo, position=1)
    assert call("get_photo_file", photo=photo)["file"] == image
    records = call("export_records")
    data = base64.b64encode(json.dumps(records).encode()).decode()
    assert "Nothing has been imported" in call("review_import", file=data)
    control(None, "presentation")
    operations = [
        ("consolidate_tags", dict(source=tag, survivor=survivor)),
        ("delete_tag", dict(tag=survivor)), ("delete_mark", dict(mark=mark)),
        ("delete_period", dict(period=period)), ("delete_photo", dict(photo=photo)),
        ("delete_item", dict(item=item)),
    ]
    for denied in (True, False):
        if not denied:
            control("confirm")
        for name, params in operations:
            call(name, rejected=denied, **params)
            control(None, "confirmation")
        assert bool(call("find_items")) == denied
    print("Library operations, review and destructive confirmations passed", flush=True)


def check(app, home):
    executable = verified_command(app)
    env = {"HOME": str(home), "CODEX_HOME": str(home), "TMPDIR": str(home), "PATH": os.environ["PATH"]}
    (home / "config.toml").write_text(
        f'[mcp_servers.stally-probe]\ncommand = {json.dumps(str(executable))}\nargs = ["--mcp"]\n'
    )
    with subprocess.Popen([executable, "--host"], cwd=home, env=env, bufsize=0,
                          stdin=subprocess.PIPE, stdout=subprocess.PIPE) as host:
        def control(command, expected="done"):
            if command:
                host.stdin.write((command + "\n").encode())
            assert receive(host.stdout).strip() == expected.encode(), expected

        try:
            control(None, "ready")
            duplicate = subprocess.run([executable, "--host"], cwd=home, env=env, input=b"",
                                       stdout=subprocess.PIPE, timeout=10, check=True)
            assert not duplicate.stdout, "A second host took ownership of the socket"
            with subprocess.Popen([executable, "--mcp"], cwd=home, env=env, stdin=subprocess.PIPE,
                                  stdout=subprocess.PIPE) as relay:
                try:
                    assert relay.wait(timeout=10) == 0 and not relay.stdout.read()
                finally:
                    if relay.poll() is None:
                        relay.kill()
            for mode in ("deny", "expire", "write", "deny"):
                if mode != "deny":
                    control("approve")
                run_client(home, env, mode, control)
            control("stop", "disabled")
            assert host.wait(timeout=10) == 0
        finally:
            if host.poll() is None:
                host.kill()
    print("Denial, expiry, revocation and shutdown passed")


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as directory, tempfile.TemporaryDirectory() as client:
        root = Path(directory).resolve()
        (root / "MHPlatform").symlink_to(ROOT.parent / "MHPlatform", target_is_directory=True)
        work = root / "Stally"
        work.mkdir()
        check(build(work), Path(client).resolve())
