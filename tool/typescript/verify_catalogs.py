"""Independent native inventory comparison; run on Linux x64 at release/update.

Pass the authenticated official Node archive and a prepared compiler --work.
The optional --reference-out feeds the Dart query suite without invoking Node
from any Archway operation. Neither expected inventory uses the generator.
"""

import argparse
import json
from pathlib import Path
import re
import subprocess
import tempfile

import build
import generate_catalogs as inputs


def independent_node_inventory(node):
    script = r'''
const mod = require('node:module');
const accepted = {}, rejected = [];
const candidates = new Set(['fs', 'fs/promises', 'test', 'test/reporters',
  'node:FS', 'node:invented', 'node:fs/promises/more']);
mod.builtinModules.forEach(value => {
  const bare = value.replace(/^node:/, '');
  candidates.add(bare); candidates.add(`node:${bare}`);
});
for (const text of candidates) {
  if (mod.isBuiltin(text)) accepted[text] = text.startsWith('node:') ? text : `node:${text}`;
  else rejected.push(text);
}
console.log(JSON.stringify({version: process.version, platform: process.platform,
  arch: process.arch, members: mod.builtinModules, accepted, rejected}));
'''
    reference = json.loads(subprocess.check_output([str(node), "-e", script], env={}, cwd=node.parent, text=True))
    if (reference["version"], reference["platform"], reference["arch"]) != (inputs.NODE["version"], "linux", "x64"):
        raise ValueError("wrong independent Node reference")
    return reference


def independent_library_inventory(work):
    build.authenticate_module(work)
    build.authenticate_toolchain(work, "linux-amd64")
    with tempfile.TemporaryDirectory(prefix="catalog-reference-", dir=work / "module/cmd") as directory:
        Path(directory, "main.go").write_text('''package main
import (
  "encoding/json"
  "os"
  "github.com/microsoft/TypeScript/tsc/internal/tsoptions"
)
func main() { if err := json.NewEncoder(os.Stdout).Encode(tsoptions.Libs); err != nil { panic(err) } }
''')
        environment = build.environment(work, "linux-amd64")
        environment["GOPROXY"] = "off"
        return json.loads(subprocess.check_output([str(work / "go/bin/go"), "run", "."], cwd=directory, env=environment, text=True))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--node-archive", type=Path, required=True)
    parser.add_argument("--work", type=Path, required=True)
    parser.add_argument("--reference-out", type=Path)
    args = parser.parse_args()
    with tempfile.TemporaryDirectory(prefix="archway-catalog-verify-") as directory:
        node = inputs.node_executable(args.node_archive, Path(directory) / "node")
        reference = independent_node_inventory(node)
    reference["libraries"] = independent_library_inventory(args.work.resolve())
    source = inputs.OUTPUT.read_text()
    actual_node = dict(re.findall(r"  '([^']+)': '([^']+)',", source))
    actual_libraries = re.findall(r"  '([^']+)',", source)
    if actual_node != reference["accepted"] or sorted(actual_libraries) != sorted(reference["libraries"]):
        raise ValueError("detached catalogs differ from independent native inventories")
    if args.reference_out:
        args.reference_out.write_text(json.dumps(reference, indent=2) + "\n")
    print(json.dumps({"status": "ok", "node_spellings": len(actual_node), "libraries": len(actual_libraries)}))


if __name__ == "__main__":
    main()
