"""Authenticated paired archive installation; never imported by installed commands."""

import hashlib
import io
import json
import os
import platform
from pathlib import Path
import re
import shutil
import stat
import tempfile
import zipfile

TARGETS = ("linux-amd64", "darwin-arm64", "windows-amd64")
PINS = json.loads((Path(__file__).resolve().parents[1] / "typescript/pins.json").read_text())
MAX_ARCHIVE = 256 * 1024 * 1024


def host_target():
    system = {'Darwin': 'darwin', 'Linux': 'linux', 'Windows': 'windows'}[platform.system()]
    arch = {'arm64': 'arm64', 'aarch64': 'arm64', 'AMD64': 'amd64', 'x86_64': 'amd64'}[platform.machine()]
    target = system + '-' + arch
    if target not in TARGETS:
        raise ValueError('unsupported installation target')
    return target


def digest(data):
    return hashlib.sha256(data).hexdigest()


def executable_names(target):
    suffix = ".exe" if target == "windows-amd64" else ""
    return "archway" + suffix, "private/archway-typescript" + suffix


def validate_manifest(value):
    if (not isinstance(value, dict) or set(value) !=
            {"format", "version", "target", "compiler", "files"} or
            type(value["format"]) is not int or value["format"] != 1 or value["target"] not in TARGETS or
            not isinstance(value["version"], str) or
            not re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+(?:[-+][0-9A-Za-z.+-]+)?", value["version"])):
        raise ValueError("invalid distribution manifest")
    launcher, helper = executable_names(value["target"])
    files = value["files"]
    if (not isinstance(files, dict) or set(files) !=
            {launcher, helper, "LICENSE", "private/LICENSE.typescript", "NOTICES"} or
            any(not isinstance(h, str) or not re.fullmatch("[0-9a-f]{64}", h)
                for h in files.values())):
        raise ValueError("invalid distribution file inventory")
    compiler = value["compiler"]
    if (not isinstance(compiler, dict) or type(compiler.get('protocol')) is not int or
            compiler != {"revision": PINS["revision"], "protocol": PINS["protocol"],
                    "compiler_version": PINS["compiler_version"],
                    "target": value["target"], "sha256": files[helper]}):
        raise ValueError("unpaired compiler identity")
    return value


def authenticate(data, expected_sha256):
    # The expected digest comes from a trusted channel, never an archive member
    # or an automatically selected adjacent checksum file.
    if len(data) > MAX_ARCHIVE or digest(data) != expected_sha256:
        raise ValueError("archive SHA-256 mismatch or size limit")
    with zipfile.ZipFile(io.BytesIO(data)) as package:
        entries = package.infolist()
        inventory = {entry.filename: entry for entry in entries}
        if (len(inventory) != len(entries) or "distribution.json" not in inventory or
                sum(entry.file_size for entry in entries) > MAX_ARCHIVE or
                inventory["distribution.json"].file_size > 65536):
            raise ValueError("invalid archive inventory or size")
        value = validate_manifest(json.loads(package.read("distribution.json"), object_pairs_hook=unique_keys))
        if set(inventory) != set(value["files"]) | {"distribution.json"}:
            raise ValueError("unexpected archive member")
        executables = executable_names(value["target"])
        result = {}
        for name, entry in inventory.items():
            mode = entry.external_attr >> 16
            expected_mode = 0o100755 if name in executables else 0o100644
            if entry.create_system != 3 or mode != expected_mode or entry.flag_bits & 1:
                raise ValueError("invalid archive file permissions")
            content = package.read(entry)
            if name != "distribution.json" and digest(content) != value["files"][name]:
                raise ValueError("distribution file digest mismatch: " + name)
            result[name] = (content, stat.S_IMODE(mode))
    return value, result


def unique_keys(pairs):
    result = {}
    for key, value in pairs:
        if key in result:
            raise ValueError("duplicate manifest key: " + key)
        result[key] = value
    return result


def validate_destination(destination):
    path = Path(os.path.abspath(destination))
    if (path.parent.resolve(strict=True) != path.parent or path.is_symlink() or
            path.parent == path or (path.exists() and not path.is_dir())):
        raise ValueError("installation needs an ordinary directory in a canonical parent")
    return path


def install(archive, expected_sha256, destination):
    """Verify once, stage privately, switch the whole pair, or restore its predecessor."""
    with Path(archive).open("rb") as source:
        data = source.read(MAX_ARCHIVE + 1)
    value, files = authenticate(data, expected_sha256)
    if value['target'] != host_target():
        raise ValueError('archive target does not match installation host')
    destination = validate_destination(destination)
    lock = destination.with_name(destination.name + ".install-lock")
    lock.mkdir()
    try:
        temporary = Path(tempfile.mkdtemp(prefix=".archway-install-", dir=destination.parent))
        stage, prior = temporary / "candidate", temporary / "prior"
        preserve_prior = False
        try:
            stage.mkdir()
            for name, (content, mode) in files.items():
                path = stage / name
                path.parent.mkdir(exist_ok=True)
                path.write_bytes(content)
                path.chmod(mode)
            had_prior = destination.exists()
            if had_prior:
                destination.rename(prior)
            try:
                stage.rename(destination)
            except OSError:
                if had_prior:
                    try:
                        prior.rename(destination)
                    except OSError:
                        # Never delete the only usable copy if the filesystem
                        # also refuses restoration. Keep its recovery location.
                        preserve_prior = True
                        raise OSError("restore prior installation from " + str(prior))
                raise
        finally:
            if not preserve_prior:
                shutil.rmtree(temporary)
    finally:
        lock.rmdir()
    return value


def remove(destination):
    destination = validate_destination(destination)
    lock = destination.with_name(destination.name + ".install-lock")
    lock.mkdir()
    try:
        if destination.exists():
            validate_manifest(json.loads((destination / "distribution.json").read_text()))
            shutil.rmtree(destination)
    finally:
        lock.rmdir()
