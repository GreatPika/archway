# Dart package checks

Use workflow path filters instead of skip directives. [Package checks](../../.github/workflows/dart-package.yml)
run on three hosts. [Explorer](../../.github/workflows/explorer.yml) and
[ADR checks](../../.github/workflows/decisions.yml) run independently on Linux.
Update each filter when its inputs change, including ADR owners outside `lib/`.
Release tags run all three workflows regardless of paths.

If the [published revision](https://greatpika.github.io/archway/revision.txt) trails `main`,
wait for the scheduled refresh or run [Architecture Pages](../../.github/workflows/architecture.yml) on `main`.

## Mixed self-check

Use system Node.js 26.15.0 and an external Dart SDK. From the repository root:

```sh
dart pub get --enforce-lockfile
(cd tool/typescript && npm ci --ignore-scripts && npm run build -- --release)
git diff --exit-code -- lib/src/setup/typescript_release.g.dart
dart run bin/archway.dart setup typescript --offline tool/typescript/typescript.bin
dart run bin/archway.dart validate
dart run bin/archway.dart check
dart test test/self_check_test.dart
```

Keep the prepared dependencies for the source suite. The root covers Dart in
`bin/` and `lib/` and authored TypeScript under `tool/typescript/`. The
[shared build](action.yml) also prepares the Pages and Explorer jobs.

The default `dart test` suite includes the guarded TypeScript tests. Set
`ARCHWAY_TEST_NODE` to the absolute Node executable and `ARCHWAY_TEST_TSC`
to the independent TypeScript 7.1.2 executable. The [package workflow](../../.github/workflows/dart-package.yml)
prepares both outside the inspected project.

## Release comparisons

Follow [ADR-0015](../../docs/adr/ADR-0015-qualify-mixed-checks.md).
Run independent compilers outside the project with `--traceResolution --listFiles`.
Check each executable’s version and the effective resolver. Use TypeScript 5.9.3
for simple ES2020/Node10 without modern exports and require explicit Node10.
Native 7.1.2 rejects Node10 and may use Bundler despite matching targets.
Use it for NodeNext/NodeNext, Node20/Node16 and ESNext/Bundler. Compare files,
resolution and emitted requests with full check results. Keep both compilers
outside the installed inspection environment.

## Explorer

Use the [TypeScript preview build](../../README.md#check-typescript) to prepare
`tool/typescript/typescript.bin` with the pinned Node version. Then in
`tool/explorer` run `npm ci --ignore-scripts`, `npm run build` and `npm test`.
The Linux job checks both generated files for drift and exercises the fresh
permission and actual HTML exports plus mixed Mermaid output. The mixed test
installs the archive in a temporary home.

## Optional genuine Dart and Flutter fixtures

From a clean checkout with Git and native archive tools, choose the
[pinned target](fixture_pins.dart) matching the driver Dart process ABI.
Use a fresh output path. Preparation can download dependencies.

```sh
dart run tool/ci/prepare_fixtures.dart --target macos-arm64 --output /absolute/fresh-fixtures
```

Set `ARCHWAY_PUB_GIT_FIXTURE` and `ARCHWAY_FLUTTER_FIXTURE` to the output's
`git-fixture` and `flutter-fixture` directories. For
[Flutter tests](../../test/dart_flutter_test.dart), put the prepared Flutter
SDK's embedded Dart on PATH.

For Git alone, use a fresh `BASE` and an absolute Dart executable. Omit
`--git` to prepare hosted, path and workspace fixtures from the offline cache.

```sh
dart run tool/ci/prepare_package_process_pub.dart --git BASE DART
```

## Process and installation evidence

Keep installation Dart-only, without Node, Flutter, a C compiler, custom wrappers,
updaters, archive caches, build hooks, native assets, FFI or asset overrides.
Use the [CI matrix](../../.github/workflows/dart-package.yml) for [Git identity and installed checks](../installed_package_smoke.dart)
and [SDK lifecycle](../installation_lifecycle.dart). Report runs and skips [per host](../../.agents/rules/verification.md).
Only tag runs verify remote release identity. Inspect the active bundle’s `pubspec.lock`.

The package matrix saves a separate Node 24 bin directory in `ARCHWAY_OLD_NODE`.
With this variable set, the Git installation probe checks the verified executable
against the mixed checkout in a fresh store. It checks Dart alone without Node,
missing assets, missing and incompatible Node, offline recovery, ownership and
a reverse import. Guard tests use `ARCHWAY_TEST_NODE` set to the pinned executable.
Retain the revision, OS, runtime, archive digest and completed system and module
traces before qualifying a tuple. A green build or a skipped probe cannot qualify it.
See [preview host status](../../README.md#check-typescript).

Run individual probes with the installed executable and matching SDKs.
On Linux set `ARCHWAY_SYSCALL_TRACE=1` to request tracing. Count only completed traces.

```sh
dart run test/dart_check_process_smoke.dart "$EXE" "$DART_SDK"
dart run test/dart_flutter_process_smoke.dart "$EXE" "$FLUTTER_SDK" "$ARCHWAY_FLUTTER_FIXTURE"
```

### Preparing package release identity

Edit the top-level `version` in [pubspec.yaml](../../pubspec.yaml). Regenerate
the compiled version before following the [release notes rules](../../.agents/rules/releases.md).

```sh
dart run tool/installation_lifecycle.dart --refresh-package-version
dart run tool/installation_lifecycle.dart --check-package-version
```

## Private portability evidence

The original D-012 measurement ran outside the release tree at `b4a1a04` on
macOS ARM64 (Dart 3.14.2, Node 26.15.0). The private Python binding covered
direct local imports in two unmodified TheAlgorithms files under `maths/`. See
[least_common_multiple.py](https://github.com/TheAlgorithms/Python/blob/54aa73fdf091dfaf25f1971db443b33169d799f4/maths/least_common_multiple.py)
and [greatest_common_divisor.py](https://github.com/TheAlgorithms/Python/blob/54aa73fdf091dfaf25f1971db443b33169d799f4/maths/greatest_common_divisor.py).

To repeat the check on the current checkout, keep the probe outside the release
tree. Assign the files to Multiple and Divisor with public targets. Freeze standard library
names from Python 3.14.10 before inspection to exclude `unittest` and `timeit`.

Use `@maxgfr/codeindex` 2.32.12’s stock `extractCode` and `renderScip` on
admitted bytes. Build the same guard with `zlib` and `worker_threads` added
to `guardBuiltins` only in the private build. Check that worker functions
are blocked before loading the bundle. Keep Node permissions
enabled without worker privileges. Name the verified directory
`grammars-extended` and point both `CODEINDEX_GRAMMAR_DIR` and
`XDG_CACHE_HOME` there to keep grammar probes within it. Pin Codeindex’s
bundled Python grammar, disable pulls and reject parser fallback.
Each of the five original runs launched a new guarded indexer and produced
2,702 bytes. After exit, Dart decoded the index.
The separate web-tree-sitter 0.25.10 profile with tree-sitter-python 0.23.6
matched the line 34 call to the imported name and unique definition.
ScipIndex joined the module operand and Inspection assessed both staged cells.

- Allowing Multiple → Divisor gave one edge and two complete files.
- Removing the grant preserved both and gave `DEPENDENCY_NOT_ALLOWED`
  at `/nodes/0/allows`, line 4, columns 6–35 (exclusive end) in the importer.
- Removing decoded references before syntax gave incomplete coverage.
- Appending a newline to the target after publication retained the edge and
  gave `INPUT_CHANGED` on final replay. Restoration reproduced the allowed report.

Exclude scip-python 0.6.8’s temporary write probe and Codeindex’s Git-spawning
repository scan. The guard rejected caught spawn, worker, network, write,
outside read and stream attempts. No saved index counted. Verify every archive
digest. Compare the four production bundles’ local `modules.json` inputs with
the tracked TypeScript sources, excluding esbuild’s virtual `<define:guardBuiltins>`
entry. No private tools or Python support ship.

### Gross line counts

Count physical lines with blanks, comments and reused material from `c2ac2b2`
through `b4a1a04`. Separate the PikaSkills update through `1876bc4` (+253/−328).
Charge setup slices of CLI, schemas and tests to delivery. Count embedded
fixtures with tests. The fixture column covers standalone inputs.

| Owner | Production | Tests | Fixtures | Tools | Added | Removed | Target |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Shared | 1,538 | 1,396 | 11 | 0 | 2,945 | 365 | 2,500 |
| TypeScript | 2,662 | 2,210 | 0 | 64 | 4,936 | 0 | 1,500 |
| Integration | 877 | 1,605 | 32 | 164 | 2,678 | 662 | 1,000 |
| Delivery | 342 | 269 | 1 | 132 | 744 | 0 | 500–900 |

Before delivery, 10,559 exceeds the 5,000 target and 4,250–6,250 forecast.
Shared production exceeded 650–950 because decoding cannot prove original
coordinates, guard receipts or replay (D-004/005/009). TypeScript exceeded
1,200–1,800 because membership, unused imports and selected installations need
independent checks per project (D-006–008). Integration fits 750–1,100.
Tests and fixtures reached 5,254 against 1,300–1,900. In particular, producer
tests cannot detect reader drift, lost CLI diagnostics or incorrect exported
graphs (D-003/010). Tools used 228 against 350–500. D-011 isolates installation.

Including delivery, +11,303/−1,027 exceeds 4,750–7,150. Reconcile to +15,204/−1,297
with prose +1,885/−18, generated files +814/−133, locks +872, mechanical JSON
fixtures +129/−119 and license +201. Exclude the 757-byte SCIP fixture and
39,649,432-byte archive from line counts. The three D-002 adaptations from
`961f737` cover context opt-in, the name alphabet ceiling and config binding.
The release uses stock indexing, Dart evidence and digest-based installation
without the donor’s Go host, virtual filesystem or distribution tools.

The trial added 318 language and binding lines, 139 controls and 118 tooling
lines including guard changes and reconciliation, totalling 575 against
500–1,500. Shared production changes were zero. Count 66 more lines for
rejected probes, diagnostics and superseded trial code, giving 11,944
handwritten additions across release and experiments.
