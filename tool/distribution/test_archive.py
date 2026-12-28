"""Exercise archive admission and rollback against actual files, independently of builds."""

import hashlib
import json
from pathlib import Path
import tempfile
import platform
import unittest
from unittest import mock
import zipfile

import archive


class ArchiveTest(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory()
        self.addCleanup(self.temporary.cleanup)
        self.root = Path(self.temporary.name).resolve()
        self.destination = self.root / "installed"
        self.target = {"Darwin":"darwin-arm64","Linux":"linux-amd64","Windows":"windows-amd64"}[platform.system()]
        self.launcher, self.helper = archive.executable_names(self.target)

    def candidate(self, marker=b"launcher one", manifest_changes=None, target=None, protocol=1, **changes):
        target = target or self.target
        launcher, helper = archive.executable_names(target)
        files = {launcher: marker, helper: b"helper one",
                 "LICENSE": b"license", "private/LICENSE.typescript": b"compiler license",
                 "NOTICES": b"Go, Dart and resolved dependency license notices"}
        manifest = {"format": 1, "version": "0.7.1", "target": target,
                    "compiler": {"revision": "715a8bf8d11b6ffac48be74167ea8caefa09e7a7",
                                 "protocol": protocol, "compiler_version": "7.1.2",
                                 "target": target,
                                 "sha256": hashlib.sha256(files[helper]).hexdigest()},
                    "files": {name: hashlib.sha256(value).hexdigest()
                              for name, value in files.items()}}
        manifest.update(manifest_changes or {})
        files["distribution.json"] = json.dumps(manifest).encode()
        files.update(changes)
        path = self.root / "candidate.zip"
        with zipfile.ZipFile(path, "w") as package:
            for name, value in files.items():
                info = zipfile.ZipInfo(name)
                info.create_system = 3
                info.external_attr = (0o100755 if name in (launcher, helper)
                                      else 0o100644) << 16
                package.writestr(info, value)
        return path, hashlib.sha256(path.read_bytes()).hexdigest()

    def test_verified_pair_replaces_whole_version_and_removes_old_files(self):
        path, digest = self.candidate()
        archive.install(path, digest, self.destination)
        self.assertTrue((self.destination / self.launcher).is_file(), "verified candidate must install")
        self.assertEqual((self.destination / self.launcher).read_bytes(), b"launcher one")
        (self.destination / "old-version").write_text("obsolete")
        path, digest = self.candidate(b"launcher two")
        archive.install(path, digest, self.destination)
        self.assertEqual((self.destination / self.launcher).read_bytes(), b"launcher two")
        self.assertFalse((self.destination / "old-version").exists())
        self.assertEqual(sorted(p.name for p in self.root.iterdir()), ["candidate.zip", "installed"])

    def test_outer_authentication_rejects_before_touching_installation(self):
        path, _ = self.candidate()
        self.destination.mkdir()
        (self.destination / self.launcher).write_bytes(b"prior usable pair")
        with self.assertRaisesRegex(ValueError, "archive SHA-256"):
            archive.install(path, "0" * 64, self.destination)
        self.assertEqual((self.destination / self.launcher).read_bytes(), b"prior usable pair")
        self.assertEqual(sorted(p.name for p in self.root.iterdir()), ["candidate.zip", "installed"])

    def test_authenticated_partial_pair_is_rejected_without_replacement(self):
        path, digest = self.candidate(**{self.helper: b"helper two"})
        self.destination.mkdir()
        (self.destination / self.launcher).write_bytes(b"prior usable pair")
        with self.assertRaisesRegex(ValueError, "file digest"):
            archive.install(path, digest, self.destination)
        self.assertEqual((self.destination / self.launcher).read_bytes(), b"prior usable pair")

    def test_failed_rollback_preserves_prior_pair_for_recovery(self):
        path, digest = self.candidate()
        self.destination.mkdir()
        (self.destination / self.launcher).write_bytes(b"prior usable pair")
        rename = Path.rename

        def fail_activation_and_restore(source, target):
            if source.name in ("candidate", "prior"):
                raise OSError("held open")
            return rename(source, target)

        with mock.patch.object(Path, "rename", fail_activation_and_restore):
            with self.assertRaises(OSError):
                archive.install(path, digest, self.destination)
        copies = list(self.root.glob(".archway-install-*/prior/" + self.launcher))
        self.assertEqual([p.read_bytes() for p in copies], [b"prior usable pair"])

    def test_boolean_format_is_not_a_version_number(self):
        path, digest = self.candidate(manifest_changes={"format": True})
        with self.assertRaisesRegex(ValueError, "manifest"):
            archive.install(path, digest, self.destination)

    def test_duplicate_manifest_keys_are_rejected(self):
        path, _ = self.candidate()
        with zipfile.ZipFile(path) as package:
            files = [(info, package.read(info)) for info in package.infolist()]
        with zipfile.ZipFile(path, "w") as package:
            for info, content in files:
                if info.filename == "distribution.json":
                    content = content.replace(b'{', b'{"format": 1, ', 1)
                package.writestr(info, content)
        with self.assertRaisesRegex(ValueError, "duplicate"):
            archive.install(path, hashlib.sha256(path.read_bytes()).hexdigest(), self.destination)

    def test_foreign_target_never_replaces_native_installation(self):
        foreign = "windows-amd64" if self.target != "windows-amd64" else "linux-amd64"
        path, digest = self.candidate(target=foreign)
        self.destination.mkdir()
        (self.destination / self.launcher).write_bytes(b"prior usable pair")
        with self.assertRaisesRegex(ValueError, "target"):
            archive.install(path, digest, self.destination)
        self.assertEqual((self.destination / self.launcher).read_bytes(), b"prior usable pair")

    def test_boolean_protocol_cannot_claim_compiler_identity(self):
        path, digest = self.candidate(protocol=True)
        with self.assertRaisesRegex(ValueError, 'identity'):
            archive.install(path, digest, self.destination)


if __name__ == "__main__":
    unittest.main()
