"""Assemble one native paired candidate from an authenticated compiler build."""

import argparse
import importlib.util
import json
import os
from pathlib import Path
import subprocess
import zipfile

from archive import digest, validate_manifest, executable_names, host_target
from notices import collect_notices

ROOT = Path(__file__).resolve().parents[2]


def compile_entry(dart, entry, destination, compiler):
    subprocess.run([str(dart), "--suppress-analytics", "compile", "exe",
                    "-DARCHWAY_COMPILER_SHA256=" + compiler["sha256"],
                    "-DARCHWAY_COMPILER_TARGET=" + compiler["target"],
                    str(ROOT / entry), "-o", str(destination)], cwd=ROOT, check=True)


def pack(path, version, target, compiler, files):
    value = validate_manifest({"format": 1, "version": version, "target": target, "compiler": compiler,
                      "files": {name: digest(data) for name, data in files.items()}})
    contents = dict(files, **{"distribution.json": (json.dumps(value, indent=2) + "\n").encode()})
    with zipfile.ZipFile(path, "w", compression=zipfile.ZIP_DEFLATED) as package:
        for name, data in sorted(contents.items()):
            entry = zipfile.ZipInfo(name)
            entry.create_system = 3
            entry.external_attr = (0o100755 if name in executable_names(target) else 0o100644) << 16
            entry.compress_type = zipfile.ZIP_DEFLATED
            package.writestr(entry, data)
    return value


def build(work, dart, output):
    target = host_target()
    if not dart.is_absolute() or not dart.is_file():
        raise ValueError("--dart must select an absolute external Dart executable")
    if not output.is_absolute() or ROOT == output.resolve() or ROOT in output.resolve().parents:
        raise ValueError("output must be absolute and outside the checkout")
    output.mkdir()  # A fresh output never reuses a prior release or partial build.
    spec = importlib.util.spec_from_file_location("native_build", ROOT / "tool/typescript/build.py")
    native = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(native)
    native.authenticate_module(work)
    native.authenticate_toolchain(work, target)
    native.authenticate_peer(work)
    compiler = json.loads((work / "out" / target / "build.json").read_text())
    launcher_name, helper_name = executable_names(target)
    helper = work / "out" / target / Path(helper_name).name
    subprocess.run([str(dart), "run", "tool/installation_lifecycle.dart", "--check-package-version"],
                   cwd=ROOT, check=True)
    compile_entry(dart, "bin/archway.dart", output / launcher_name, compiler)
    version_output = subprocess.check_output([str(output / launcher_name), "--version"], text=True).strip()
    if not version_output.startswith("archway "):
        raise ValueError("compiled launcher has no package identity")
    version = version_output.removeprefix("archway ")
    compile_entry(dart, "test/support/distribution/compiler_probe.dart",
                  output / ("private-composition" + (".exe" if os.name == "nt" else "")), compiler)
    compile_entry(dart, "test/support/distribution/compiler_probe.dart",
                  output / ("foreign-target-composition" + (".exe" if os.name == "nt" else "")),
                  dict(compiler, target="linux-amd64" if target != "linux-amd64" else "windows-amd64"))
    files = {launcher_name: (output / launcher_name).read_bytes(),
             helper_name: helper.read_bytes(), "LICENSE": (ROOT / "LICENSE").read_bytes(),
             "NOTICES": collect_notices(ROOT, work, dart, target),
             "private/LICENSE.typescript": (work / "module/LICENSE").read_bytes()}
    path = output / ("archway-" + version + "-" + target + ".zip")
    value = pack(path, version, target, compiler, files)
    # This descriptor is outside the archive. Consumers must authenticate its
    # delivery channel, rather than trusting an adjacent attacker-supplied file.
    receipt = {"archive": path.name, "sha256": digest(path.read_bytes()), "distribution": value,
               "source": subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ROOT, text=True).strip(),
               "source_inputs": {p.relative_to(ROOT).as_posix(): digest(p.read_bytes())
                                 for directory in (ROOT / "lib", ROOT / "bin")
                                 for p in sorted(directory.rglob("*.dart"))},
               "native_build_info_sha256": digest((work / "out" / target / "build-info.txt").read_bytes()),
               "lock_sha256": digest((ROOT / "pubspec.lock").read_bytes())}
    receipt['source_inputs'].update({
        p.relative_to(ROOT).as_posix(): digest(p.read_bytes())
        for p in [ROOT / 'test/support/distribution/compiler_probe.dart',
                  *sorted(Path(__file__).parent.glob('*.py'))]})
    receipt['source_dirty'] = bool(subprocess.check_output(['git', 'status', '--porcelain'], cwd=ROOT))
    (output / "candidate.json").write_text(json.dumps(receipt, indent=2) + "\n")
    print(json.dumps(receipt))
    return receipt


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--compiler-work", required=True, type=Path)
    parser.add_argument("--dart", required=True, type=Path)
    parser.add_argument("--output", required=True, type=Path)
    args = parser.parse_args()
    build(args.compiler_work.resolve(), args.dart, args.output)


if __name__ == "__main__":
    main()
