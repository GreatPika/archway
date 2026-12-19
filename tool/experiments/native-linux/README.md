# Native Linux filesystem prototype

This is a performance experiment, not a new installation requirement. The CLI uses the existing Dart implementation by default. Linux with working `openat2` is needed for the whole-path experiment. The directory and missing-name flags are independent. No macOS, Windows, or release-CI support is asserted here.

From the repository root, using a prepared project and the same Dart SDK and dependencies for both modes:

```sh
dart pub get --enforce-lockfile
dart compile exe bin/archway.dart -o /tmp/archway-experiment
cc -O3 -fPIC -shared tool/experiments/native-linux/whole_path.c \
  tool/experiments/native-linux/directory.c -o /tmp/libarchway-experiment.so
```

From the prepared project's root run the baseline with all lab flags unset. Run the native configuration with:

```sh
ARCHWAY_LAB_WHOLE_PATH=1 ARCHWAY_LAB_WHOLE_PATH_PLUS=1 \
ARCHWAY_LAB_FUSED=1 ARCHWAY_LAB_ABSENCE_NAMES=1 \
ARCHWAY_LAB_WHOLE_PATH_LIB=/tmp/libarchway-experiment.so \
ARCHWAY_LAB_FUSED_LIB=/tmp/libarchway-experiment.so \
/tmp/archway-experiment check
```

Compare stdout byte-for-byte and compare status, exit code, and input recheck results. A completed architecture violation can legitimately exit 1. Keep project paths identical, keep `DART_VM_OPTIONS` unset, and alternate processes without other concurrent runs. Do not use private fixtures or raw project reports in public CI.

The whole-path fast lane returns a positive result only for the guarded ordinary absolute route and falls back to ordered Dart tracing when it cannot prove it. Directory packing retains native order and separately checks the current kind of each child. The absence lane uses ordered names after the existing searchability check. Independent input replay stays in Dart. The helper has no persistent observation cache.

Optional second Dart-side experiment: add `ARCHWAY_LAB_PACKED_MEMO=1` to the native configuration. On an exact byte-for-byte match against a previously validated directory listing, reuse the derived listing identity. A fresh native enumeration and a fresh check of every child's kind still run. The comparison excludes unused padding, and reuse does not apply during observation capture or with a directory observer. Independent replay is unchanged. Set `ARCHWAY_LAB_PACKED_MEMO_STATS=1` during a separate diagnostic run to count hits and misses.
