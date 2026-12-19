# Native Linux filesystem prototype

This is an experiment, not a release or installation requirement. Build the optional helper from this same revision. Use its absolute path from a trusted location; the CLI never searches the current directory or PATH for executable code.

```sh
dart pub get --enforce-lockfile
dart compile exe bin/archway.dart -o /tmp/archway-experiment
cc -O3 -fPIC -shared tool/experiments/native-linux/whole_path.c \
  tool/experiments/native-linux/directory.c -o /tmp/libarchway-experiment.so
```

Run from a prepared project root. There are no per-optimization switches:

```sh
ARCHWAY_LINUX_FS_LIBRARY=/tmp/libarchway-experiment.so \
  /tmp/archway-experiment check
```

The CLI selects the verified fast path for each eligible operation. No helper, an incompatible helper, an unsupported platform, or an ineligible route uses Dart. A real filesystem refusal does not become a successful result. Rebuild the helper if using an older lab build.

The native code performs a guarded whole-path check, complete ordered directory reads with fresh child-kind checks, and ordered names for an absence check. A byte-identical freshly acquired directory list can reuse its validated representation. Independent input replay remains in Dart. No completed filesystem answer is cached across requests.

For parity, run the same binary with the library path unset, set to the helper, and set to a nonexistent path. Compare complete stdout, exit code, and the input recheck result. Exit 1 can mean a completed architecture violation. Optional diagnostic counters on stderr are available with `ARCHWAY_LAB_FS_STATS=1`; leave them unset for timing runs.
