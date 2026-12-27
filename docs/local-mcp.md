# Local MCP on Mac

Stally for macOS 27.2 or later offers the 40 discoverable actions in the
[App Intents inventory](app-intents-publication-review.md) to local MCP
clients. Access starts off. Only macOS includes the MCP server.

## Connect

1. In the Mac app, open **Settings → MCP** and turn on MCP.
2. For Codex, copy the setup command and run it once in Terminal. Other
   clients can launch the same app executable with `--mcp`. Repeat setup
   if the executable moves. Debug registers as `stally-debug` and Release
   as `stally`. Keep the matching app running.
3. Start or reconnect your client. Listing tools reveals no records.
   On the first call, check the signing identifier and Team ID in Stally.
   Deny the request, allow access for 24 hours, or allow access until revoked.
   After a denial the client must reconnect. Reconnecting does not extend a
   grant. Expiration is checked at the start of every call.
4. Revoke a client in Settings, or turn MCP off to disconnect everyone and
   forget all approvals. Quitting disconnects clients but keeps approvals.

**Allow only clients you trust with your entire library.** An approved
client can read and export records, retrieve saved photos with embedded
metadata, and make changes that can sync to other devices. Its connected
services may receive this data. A client can replace fields and tag assignments
without another prompt. Revoking access cannot recall data or undo writes.
If a call is interrupted, inspect the result before repeating a write.

## Tools and files

Tool names use the action identifier without `Intent`, in snake case.
Parameter names retain their spelling. For example, call `find_items`
with `{"text":"Coffee","scope":"all"}`, then `get_item_marks` with the
returned UUID as `item`. Use exact IDs from the open library. The existing
Operations own ordering, partial changes, validation and write guards.
Each recording call adds a separate occurrence.

- Deleting an Item, Mark, period, photo or tag and consolidating tags
  require confirmation in Stally. Review the target IDs before approving.
- `open_item` routes inside Stally. Keep the library window open with no
  sheets attached for this action and `review_import`. `open_item_link`
  asks before handing the saved URL to macOS.
- `get_photo_file` returns a filename and base64 data in `file`.
  `attach_photo` takes base64 image data. `export_records` returns JSON
  without image bytes. `review_import` accepts base64 records JSON and
  opens the review. Only a person in Stally can apply an import.
- Omit `file` to choose an image or an import file with the Mac file
  picker. Use the picker for native packages and large inputs. The stdio
  transport limits incoming messages to 16 MiB, including base64 overhead.
  `export_library` asks where to save the package and includes photos by
  default. No tool accepts an arbitrary local path.

## Access boundary

A second invocation of the executable relays stdio to a Unix socket in
the matching app sandbox. It opens no store or TCP port. The two processes
check the socket peer against the running executable. Stally checks the
relay's immediate parent for a valid Developer ID Application signature
and hardened runtime. It remembers the signing identifier and Team ID in
the app sandbox. This identifies the immediate parent only. Another process
that controls an approved client may use its access. Some wrappers and
unsigned clients cannot connect.

Direct invocation uses Stally's client approval and confirmation dialogs.
It does not invoke the Shortcuts authentication flow. Review access while
the Mac is locked, client distribution signatures, the packaged app's
sandbox, privacy disclosures and the final tool inventory before release.

## Isolated check

Run `python3 -B Tools/LocalMCP/probe.py` with the selected Xcode and a
Developer ID signed Codex executable on PATH. It builds a temporary sandboxed
host with a separate identity, an in-memory library and simulated prompt
decisions. A temporary Codex home and ephemeral threads exercise discovery
and tool calls without requesting a model turn. The probe does not exercise
system panels, the real approval UI, on-device inference or CloudKit.
