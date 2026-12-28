"""Run installed archive checks, through the public default CLI and independent native controls."""

import argparse
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import sys
import zipfile

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "ci"))
from observe_operations import OperationObserver, calibrate
from urllib.parse import urljoin

import archive
import build


def write(root, name, value):
    path = root / name
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes((value if isinstance(value, str) else json.dumps(value)).encode("utf-8"))


def partial_candidate(path, destination, helper_name):
    with zipfile.ZipFile(path) as original, zipfile.ZipFile(destination, 'w') as changed:
        for info in original.infolist():
            value = original.read(info)
            if info.filename == helper_name:
                value = bytes([value[0] ^ 1]) + value[1:]
            changed.writestr(info, value)
    return archive.digest(destination.read_bytes())


def corpus(root):
    write(root, "ts/tsconfig.json", {"compilerOptions": {"module": "nodenext", "target": "es2020"},
                                  "files": ["a/main.ts", "b/value.ts"]})
    write(root, "ts/package.json", {"name": "ts", "version": "1.0.0", "packageManager": "npm@10.9.2"})
    write(root, "ts/a/main.ts", '/// <reference lib="es2015.promise" />\nimport "../b/value";\n')
    write(root, "ts/b/value.ts", "export {};\n")
    write(root, "dart/pubspec.yaml", 'name: fixture\nenvironment:\n  sdk: ">=3.0.0 <4.0.0"\n')
    write(root, "dart/.dart_tool/package_config.json", {"configVersion": 2, "packages": [
        {"name": "fixture", "rootUri": "../", "packageUri": "lib/", "languageVersion": "3.0"}]})
    write(root, "dart/lib/a/main.dart", "import '../b/value.dart';\n")
    write(root, "dart/lib/b/value.dart", "class Value {}\n")
    nodes = [{"id": name, "responsibility": name, "owns": [path], "allows": [], "public": "all"}
             for name, path in (("ts_a", "ts/a/"), ("ts_b", "ts/b/"),
                                ("dart_a", "dart/lib/a/"), ("dart_b", "dart/lib/b/"))]
    common = {"version": 5, "scope": ["ts/", "dart/lib/"], "exclude": [], "subsystems": [], "nodes": nodes}
    dart = {"id": "dart", "adapter": "dart", "package_roots": ["dart/"]}
    write(root, "mixed.yaml", dict(common, projects=[dart, {"id": "ts", "adapter": "typescript",
                          "package_roots": ["ts/"], "tsconfig": "ts/tsconfig.json"}]))
    write(root, "dart.yaml", dict(common, scope=["dart/lib/"], projects=[dart]))
    write(root, "typescript.yaml", dict(common, scope=["ts/"], projects=[{"id": "ts", "adapter": "typescript",
          "package_roots": ["ts/"], "tsconfig": "ts/tsconfig.json"}]))


class InstalledCommands:
    def __init__(self, root, environment, observer):
        self.root, self.environment, self.observer = root, environment, observer

    def run(self, executable, arguments, expected):
        result = self.observer.run([str(executable), *arguments], self.root, self.environment)
        if result.returncode != expected or result.stderr:
            raise AssertionError((arguments, result.returncode, result.stdout, result.stderr))
        return result.stdout


def check(executable, commands, mixed=True, complete=True, typescript_only=False):
    value = json.loads(commands.run(executable, ["check", "--policy", "typescript.yaml" if typescript_only else "mixed.yaml" if mixed else "dart.yaml",
                                       "--detail", "full"], 1 if complete else 2))
    assert value["schema_version"] == 7, value
    payload = value["payload"]
    assert payload["analysis_complete"] is complete, value
    local = {(edge["source"], edge["resolution"]["path"])
             for edge in payload["facts"]["edges"] if edge["resolution"]["kind"] == "local"}
    if not typescript_only:
        assert ("dart/lib/a/main.dart", "dart/lib/b/value.dart") in local, value
    if mixed and complete:
        assert ("ts/a/main.ts", "ts/b/value.ts") in local, value
        assert any(edge["resolution"] == {"kind": "builtin", "identity": "es2015.promise"}
                   for edge in payload["facts"]["edges"]), value
        assert len(payload["violations"]) == (1 if typescript_only else 2), value
    elif not mixed:
        assert len(payload["violations"]) == 1, value
    else:
        assert payload["tool_errors"], value
        assert any(v["dependency"]["source_module_id"] == "dart_a" for v in payload["violations"]), value
    return value


def verify_helper(probe, commands, helper, accepted):
    result = json.loads(commands.run(probe, ["--verify-helper"], 0 if accepted else 2))
    assert result["launches"] == ([str(helper)] * 2 if accepted else []), result
    if accepted:
        identity = result["identity"]
        assert identity["revision"] == archive.PINS["revision"], result
        assert identity["target"] == build.host_target(), result
        assert identity["compiler_version"] == archive.PINS["compiler_version"], result
        assert identity["libraries"] == archive.PINS["libraries"], result
        assert archive.digest(result["library"]["content"].encode()) == archive.PINS["libraries"]["lib.es2015.promise.d.ts"]
    else:
        assert result["refusal"], result
    return result


def predecessor(root, dart, value, files):
    # Compile a real prior package identity from an isolated copy, preserving
    # all compiler and public contracts. This is not a published old release.
    source = root / "prior-source"
    for name in ("lib", "bin"):
        shutil.copytree(build.ROOT / name, source / name)
    version = "0.0.0-archive-predecessor"
    write(source, "lib/src/cli/package_version.g.dart", "const packageVersion = '" + version + "';\n")
    config_path = build.ROOT / ".dart_tool/package_config.json"
    config = json.loads(config_path.read_text())
    for package in config["packages"]:
        package["rootUri"] = (source.as_uri() + "/" if package["name"] == "archway" else
                              urljoin(config_path.as_uri(), package["rootUri"]))
    write(source, ".dart_tool/package_config.json", config)
    launcher = root / archive.executable_names(value["target"])[0]
    subprocess.run([str(dart), "--suppress-analytics", "compile", "exe", "-DARCHWAY_COMPILER_SHA256=" + value["compiler"]["sha256"],
                    "-DARCHWAY_COMPILER_TARGET=" + value["compiler"]["target"], str(source / "bin/archway.dart"),
                    "-o", str(launcher)], check=True, capture_output=True)
    write(source, "tripwire.dart", "import 'dart:io'; void main() { "
          "File('untrusted-process-started').writeAsStringSync('started'); exit(97); }")
    trap = root / ("tripwire.exe" if os.name == "nt" else "tripwire")
    subprocess.run([str(dart), "--suppress-analytics", "compile", "exe", str(source / "tripwire.dart"),
                    "-o", str(trap)], check=True, capture_output=True)
    prior_files = {name: data for name, (data, _) in files.items() if name != "distribution.json"}
    prior_files[launcher.name] = launcher.read_bytes()
    prior_archive = root / "prior.zip"
    build.pack(prior_archive, version, value["target"], value["compiler"], prior_files)
    shutil.rmtree(source)
    launcher.unlink()
    return prior_archive, archive.digest(prior_archive.read_bytes())


def exercise(args, root):
    data = args.archive.read_bytes()
    value, files = archive.authenticate(data, args.sha256)
    installed = root / "installed"
    project = root / "project"
    corpus(project)
    environment = {key: os.environ[key] for key in ("SystemRoot", "TEMP", "TMP", "TMPDIR") if key in os.environ}
    decoys = project / "decoys"
    decoys.mkdir()
    environment.update(PATH=os.pathsep.join((str(args.dart.parent), str(decoys))), DASH__SUPPRESS_ANALYTICS="true",
                       ARCHWAY_COMPILER_SHA256="forged runtime digest", ARCHWAY_COMPILER_TARGET="forged target")
    commands = InstalledCommands(project, environment, args.observer)
    launcher_name, helper_name = archive.executable_names(value["target"])
    launcher, helper = installed / launcher_name, installed / helper_name
    prior, prior_digest = predecessor(root, args.dart, value, files)
    trap = root / ("tripwire.exe" if os.name == "nt" else "tripwire")
    suffix = ".exe" if os.name == "nt" else ""
    for name in ("archway-typescript", "go", "node", "tsc"):
        shutil.copy2(trap, decoys / (name + suffix))
    shutil.copy2(trap, project / ("archway-typescript" + suffix))
    write(project, "lib.es2015.promise.d.ts", "forged project library")
    environment["ARCHWAY_TYPESCRIPT_BUILD"] = str(project)
    archive.install(prior, prior_digest, installed)
    assert commands.run(launcher, ["--version"], 0).strip() == "archway 0.0.0-archive-predecessor"
    check(launcher, commands, mixed=False)
    (installed / "obsolete-version-file").write_text("must disappear")
    archive.install(args.archive, args.sha256, installed)
    assert not (installed / "obsolete-version-file").exists()
    assert commands.run(launcher, ["--version"], 0).strip() == "archway " + value["version"]
    subprocess.run([str(args.dart), "run", str(build.ROOT / "tool/installed_package_smoke.dart"),
                    "--archive", str(launcher)], cwd=build.ROOT, check=True)
    check(launcher, commands, mixed=False)
    snapshot = {name: archive.digest((installed / name).read_bytes()) for name in files}
    for expected in ("0" * 64, archive.digest(data[:-1])):
        try:
            archive.install(args.archive, expected, installed)
        except ValueError:
            pass
        else:
            raise AssertionError("unauthenticated archive replaced an installation")
        assert {name: archive.digest((installed / name).read_bytes()) for name in files} == snapshot
        check(launcher, commands, mixed=False)
    partial = root / 'partial.zip'
    partial_digest = partial_candidate(args.archive, partial, helper_name)
    try:
        archive.install(partial, partial_digest, installed)
    except ValueError as error:
        assert 'file digest' in str(error), error
    else:
        raise AssertionError('authenticated mixed pair replaced an installation')
    assert {name: archive.digest((installed / name).read_bytes()) for name in files} == snapshot
    check(launcher, commands, mixed=False)
    probe = installed / args.private_probe.name
    shutil.copy2(args.private_probe, probe)
    verify_helper(probe, commands, helper, True)
    cancellation = json.loads(commands.run(probe, ['--cancel-helper'], 0))
    assert cancellation['cancelled'] and len(cancellation['children']) == 1, cancellation
    assert len(cancellation['exits']) == 1 and cancellation['exits'][0] != 0, cancellation
    assert cancellation['cleanup'] is None, cancellation
    verify_helper(probe, commands, helper, True)
    control = check(launcher, commands)
    check(launcher, commands, typescript_only=True)
    original = helper.read_bytes()
    mutations = (None, bytes([original[0] ^ 1]) + original[1:])
    for mutation in mutations:
        if helper.exists():
            helper.unlink()
        if mutation is not None:
            helper.write_bytes(mutation)
            helper.chmod(0o755)
        verify_helper(probe, commands, helper, False)
        check(launcher, commands, complete=False)
        check(launcher, commands, mixed=False)
    helper.write_bytes(original)
    helper.chmod(0o755)
    escaped = root / helper.name
    escaped.write_bytes(original)
    helper.unlink()
    helper.symlink_to(escaped)
    verify_helper(probe, commands, helper, False)
    check(launcher, commands, complete=False)
    helper.unlink()
    helper.write_bytes(original)
    helper.chmod(0o755)
    foreign = installed / args.foreign_probe.name
    shutil.copy2(args.foreign_probe, foreign)
    verify_helper(foreign, commands, helper, False)
    check(foreign, commands, complete=False)
    foreign.unlink()
    assert check(launcher, commands) == control
    probe.unlink()
    archive.install(args.archive, args.sha256, installed)
    assert {name: archive.digest((installed / name).read_bytes()) for name in files} == snapshot
    check(launcher, commands, mixed=False)
    assert check(launcher, commands) == control
    check(launcher, commands, typescript_only=True)
    archive.remove(installed)
    assert not installed.exists()
    assert not list(root.glob(".archway-install-*"))
    assert not (project / "untrusted-process-started").exists()
    return {"archive_sha256": args.sha256, "distribution": value,
            "observer_sources": {name: archive.digest((build.ROOT / 'tool/ci' / name).read_bytes())
                                 for name in ('observe_operations.py', 'windows_operations.py')},
            "private_composition_sha256": archive.digest(args.private_probe.read_bytes()),
            "installed_cancellation": cancellation,
            "host": build.host_target(), "source": "public default CLI; private probes supplement native trust controls",
            "checks": ["prior identity", "whole-pair update", "outer rejection", "Dart default",
                       "public TypeScript and mixed facts", "embedded library", "missing helper", "mutated helper",
                       "runtime environment refusal", "reinstall", "remove"]}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--archive", required=True, type=Path)
    parser.add_argument("--sha256", required=True)
    parser.add_argument("--private-probe", required=True, type=Path)
    parser.add_argument("--foreign-probe", required=True, type=Path)
    parser.add_argument("--dart", required=True, type=Path)
    parser.add_argument("--evidence", required=True, type=Path)
    parser.add_argument("--compiler-work", required=True, type=Path)
    args = parser.parse_args()
    operations = args.evidence.with_suffix('.operations')
    calibration = calibrate(operations / 'calibration')
    args.observer = OperationObserver(operations, [build.ROOT, args.archive.parent,
                                       args.compiler_work, Path.home() / '.pub-cache'], [args.dart])
    hidden = args.compiler_work.with_name(args.compiler_work.name + '.offline-unit14')
    args.compiler_work.rename(hidden)
    try:
        with tempfile.TemporaryDirectory(prefix="archway-archive-lifecycle-") as temporary:
            evidence = exercise(args, Path(temporary).resolve())
        evidence['operation_calibration'] = calibration
    finally:
        hidden.rename(args.compiler_work)
        args.observer.save()
    args.evidence.write_text(json.dumps(evidence, indent=2) + "\n")
    print(json.dumps(evidence))


if __name__ == "__main__":
    main()
