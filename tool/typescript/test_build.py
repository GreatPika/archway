"""Check dependency provenance through the contributor build command."""

import argparse
from pathlib import Path
import re
import stat
import subprocess
import sys
import unittest

PARSER = argparse.ArgumentParser(description=__doc__)
PARSER.add_argument("--work", type=Path, required=True)
ARGS, TEST_ARGS = PARSER.parse_known_args()
WORK = ARGS.work.resolve()
BUILD = Path(__file__).with_name("build.py")


class DependencyProvenanceTest(unittest.TestCase):
    def test_changed_extracted_dependency_is_rejected_before_compilation(self):
        command = [sys.executable, str(BUILD), "build", "--work", str(WORK)]
        control = subprocess.run(command, capture_output=True, text=True)
        self.assertEqual(control.returncode, 0, control.stdout + control.stderr)
        receipts = {p: p.stat().st_mtime_ns for p in WORK.glob("out/*/build.json")}

        # The authenticated upstream module selects this real helper dependency.
        versions = re.findall(r"^\s*golang.org/x/sync (\S+)$",
                              (WORK / "module/go.mod").read_text(), re.MULTILINE)
        self.assertEqual(len(versions), 1)
        source = WORK / f"modules/golang.org/x/sync@{versions[0]}/errgroup/errgroup.go"
        original = source.read_bytes()
        mode = stat.S_IMODE(source.stat().st_mode)
        try:
            source.chmod(mode | stat.S_IWUSR)
            # Keep the Go input compilable so only provenance can reject it.
            source.write_bytes(original + b"\n// Altered dependency negative control.\n")
            changed = subprocess.run(command, capture_output=True, text=True)
            with self.subTest("rejection"):
                self.assertNotEqual(changed.returncode, 0, changed.stdout + changed.stderr)
                self.assertIn("golang.org/x/sync", changed.stdout + changed.stderr)
                self.assertIn("dir has been modified", changed.stdout + changed.stderr)
            with self.subTest("receipt"):
                self.assertEqual(
                    {p: p.stat().st_mtime_ns for p in WORK.glob("out/*/build.json")},
                    receipts,
                )
        finally:
            source.write_bytes(original)
            source.chmod(mode)


if __name__ == "__main__":
    unittest.main(argv=[sys.argv[0], *TEST_ARGS])
