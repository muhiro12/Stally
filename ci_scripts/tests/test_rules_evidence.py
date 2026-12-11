"""Repository rules distinguish clean sources, violations, and incomplete searches."""
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

REPOSITORY = Path(__file__).resolve().parents[2]


class SearchEvidenceTests(unittest.TestCase):
    def test_boundary_search_reports_each_outcome(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            subprocess.run(["git", "init", "-q", root], check=True)
            for path in ["lib/task_utils.sh", "tasks/check_stally_boundaries.sh"]:
                target = root / "ci_scripts" / path
                target.parent.mkdir(parents=True, exist_ok=True)
                shutil.copyfile(REPOSITORY / "ci_scripts" / path, target)

            def run_check():
                return subprocess.run(
                    ["bash", root / "ci_scripts/tasks/check_stally_boundaries.sh"],
                    cwd=temporary, capture_output=True, text=True,
                )

            missing = run_check()
            self.assertEqual(missing.returncode, 2, missing.stderr)
            self.assertIn("search incomplete", missing.stderr)

            source = root / "Stally/Sources/Example.swift"
            source.parent.mkdir(parents=True)
            source.write_text("struct Example {}\n")
            clean = run_check()
            self.assertEqual(clean.returncode, 0, clean.stderr)

            source.write_text("@Model final class Example {}\nlet example = Item()\n")
            violation = run_check()
            self.assertEqual(violation.returncode, 1, violation.stderr)
            self.assertIn("SwiftData model declarations", violation.stderr)
            self.assertIn("create items through ItemOperations", violation.stderr)

    def test_rules_preflight_reports_missing_search_before_lint(self):
        result = subprocess.run(
            ["/bin/bash", "ci_scripts/tasks/check_environment.sh", "--profile", "rules"],
            cwd=REPOSITORY, capture_output=True, text=True, env={**os.environ, "PATH": "/usr/bin:/bin"},
        )
        self.assertNotEqual(result.returncode, 0, result.stderr)
        self.assertIn("Missing command: rg", result.stderr)


if __name__ == "__main__":
    unittest.main()
