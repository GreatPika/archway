"""Project the authoritative compiler pins into the Dart channel."""

import sys

from build import ROOT, dart_identity_source

output = ROOT / "lib/src/adapters/typescript/compiler_identity.dart"
expected = dart_identity_source()
if sys.argv[1:] == ["--check"]:
    if output.read_text() != expected:
        raise SystemExit("stale TypeScript compiler identity; regenerate it")
elif sys.argv[1:]:
    raise SystemExit("usage: generate_identity.py [--check]")
else:
    output.write_text(expected)
