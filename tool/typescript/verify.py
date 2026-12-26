"""Exercise the built peer across real pipes without a runtime toolchain."""

import hashlib
import json
import os
from pathlib import Path
import struct
import subprocess
import sys
import tempfile
import unittest

PINS = json.loads(Path(__file__).with_name("pins.json").read_text())
HELPER = Path(sys.argv.pop(1)).resolve()
TARGET = sys.argv.pop(1)


def request(value, rejected=False):
    data = json.dumps(value).encode()
    with tempfile.TemporaryDirectory() as directory:
        # A matching-name decoy must never supply the embedded library.
        Path(directory, "lib.es5.d.ts").write_text("forged project library")
        result = subprocess.run(
            [str(HELPER)], input=struct.pack(">I", len(data)) + data,
            capture_output=True, cwd=directory, timeout=15,
            env={"PATH": directory, "SystemRoot": os.environ.get("SystemRoot", "")},
        )
    if rejected:
        if result.returncode == 0 or result.stdout:
            raise AssertionError("invalid library request was accepted")
        return None
    if result.returncode:
        raise AssertionError(result.stderr.decode())
    if len(result.stdout) < 4:
        raise AssertionError("missing response frame")
    size, = struct.unpack(">I", result.stdout[:4])
    if size != len(result.stdout) - 4:
        raise AssertionError("truncated or extra response")
    return json.loads(result.stdout[4:])


class CompilerBuildTest(unittest.TestCase):
    def test_foreign_library_paths_are_rejected(self):
        for name in ("../lib.es5.d.ts", "/lib.es5.d.ts", "lib.missing.d.ts"):
            with self.subTest(name=name):
                request({"kind": "library", "name": name}, rejected=True)

    def test_identity_matches_authenticated_build(self):
        identity = request({"kind": "identity"})
        self.assertEqual(identity.get("compiler_version"), "7.1.2")
        self.assertEqual(identity.get("revision"), PINS["revision"])
        self.assertEqual(identity.get("protocol"), 1)
        self.assertEqual(identity.get("target"), TARGET)
        self.assertEqual(identity.get("go_version"), "go" + PINS["go_version"])
        self.assertEqual(identity.get("libraries"), PINS["libraries"])

    def test_real_embedded_library_has_authenticated_bytes(self):
        # Every library is checked, including referenced default libraries.
        for name, expected in PINS["libraries"].items():
            with self.subTest(name=name):
                reply = request({"kind": "library", "name": name})
                self.assertEqual(
                    hashlib.sha256(reply.get("content", "").encode()).hexdigest(),
                    expected,
                )


if __name__ == "__main__":
    unittest.main()
