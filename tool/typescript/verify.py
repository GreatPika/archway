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
    identity = {"protocol": PINS["protocol"], "compiler": PINS["revision"],
                "target": TARGET, "invocation": "build-verification", "project": "none",
                "phase": "probe", "context": None, "source": None}
    operation = {"operation": value["kind"]}
    if "name" in value:
        operation["name"] = value["name"]
    data = bytearray()
    for sequence, (kind, payload) in enumerate((("hello", {}), ("request", operation))):
        frame = json.dumps(dict(identity, kind=kind, sequence=sequence, payload=payload)).encode()
        data.extend(struct.pack(">I", len(frame)))
        data.extend(frame)
    with tempfile.TemporaryDirectory() as directory:
        Path(directory, "lib.es5.d.ts").write_text("forged project library")
        result = subprocess.run(
            [str(HELPER)], input=data, capture_output=True, cwd=directory, timeout=15,
            env={"PATH": directory, "SystemRoot": os.environ.get("SystemRoot", "")},
        )
    frames = []
    output = result.stdout
    while output:
        if len(output) < 4:
            raise AssertionError("truncated length")
        size, = struct.unpack(">I", output[:4])
        if size > 8388608 or len(output) < size + 4:
            raise AssertionError("invalid frame length")
        frame = json.loads(output[4:4 + size])
        for key, expected in identity.items():
            if frame.get(key) != expected:
                raise AssertionError("foreign response identity: " + key)
        if frame.get("sequence") != len(frames):
            raise AssertionError("response order")
        frames.append(frame)
        output = output[size + 4:]
    if rejected:
        if result.returncode == 0 or any(f["kind"] != "ready" for f in frames):
            raise AssertionError("invalid library request was accepted")
        return None
    if result.returncode:
        raise AssertionError(result.stderr.decode())
    if [f["kind"] for f in frames] != ["ready", "result", "terminal"]:
        raise AssertionError("missing terminal coverage")
    if frames[-1]["payload"] != {"host_requests": 0, "results": 1, "positions": 0}:
        raise AssertionError("terminal accounting mismatch")
    return frames[1]["payload"]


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
