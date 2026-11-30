# Archway change verification

## Select checks

Inspect every changed owner and its direct consumers. Repeat for discovered
impacts until each is addressed or explicitly inapplicable. Combine all matching
rows below. Prepare dependencies and fixtures before inspection; run selected
checks against the final files and refresh evidence affected by later edits.

| Changed concern | Required checks |
| --- | --- |
| Dart code, dependencies, or analyzer/DCM configuration | Dart analyzer, DCM rules, repository-wide metrics, focused owning tests, full source suite, aggregate contracts |
| Public fields, precedence, schemas, or contract fixtures | Aggregate contracts and relevant runtime/CLI tests selected through [contracts](../../contracts/README.md) |
| Compiler inputs, filesystem identity, cancellation, or process behavior | Tests and process checks from the owning [Dart](../../docs/implementation/dart-check.md), [filesystem](../../docs/implementation/filesystem-io.md), or [runtime](../../docs/implementation/runtime-failures.md) guide |
| Package layout, installation/update/removal, or release workflow | Applicable installed-command and lifecycle checks from the [CI guide](../../tool/ci/README.md) and [delivery contract](../../contracts/compatibility/delivery.md) |
| Documentation, policy, or navigation | Compare prose with owning sources, check changed links, and run domain checks affected by policy changes |
| Planning routes or active artifact placement/lifecycle | `python3 .agents/scripts/verify_artifacts.py --root .`; apply [planning lifecycle](../../docs/planning/README.md) and the applicable design/contract skill's lint and review gates |
| Skill or repository tool | Validate owned paths, metadata, documented invocations, focused behavioral evidence, and checks required by its language and procedure |

Always review the final diff against a fixed base, repository standards, and
[acceptance criteria](../../docs/spec/acceptance.md); run `git diff --check`
and apply finding disposition below.

## Preparation and Dart checks

Run from the repository root with a supported external Dart SDK on PATH:

```sh
dart --suppress-analytics pub get --enforce-lockfile
```

Set `PUB_CACHE` explicitly to the prepared cache containing the `collection`
version selected by [`fixtureCollectionVersion`](../../tool/ci/fixture_pins.dart)
and its hosted archive hash. The offline preparation test requires both even
when Dart's default cache contains the package. Follow the
[fixture preparation guide](../../tool/ci/README.md#optional-genuine-dart-and-flutter-fixtures)
for Git/Flutter fixtures and platform preparation.

```sh
dart --suppress-analytics analyze
dart --suppress-analytics test
dart --suppress-analytics run contracts/run_tests.dart
```

Also run focused tests for each changed Dart owner. The metrics runner's suite
is `dart --suppress-analytics test test/tool/dcm_metrics/check_metrics_test.dart`.

## DCM rules and metrics

Run with activated DCM on PATH. These are separate mandatory local checks for
the Dart/configuration row; package CI does not require DCM:

```sh
dcm analyze . --no-analytics
dart --suppress-analytics run tool/dcm_metrics/check_metrics.dart
```

Report one repository-wide metrics check. It passes only when the entire scan
is complete and no violations remain. Rule analysis does not satisfy metrics.
Keep sources unchanged during scanning. Use the runner's `--help` for options;
its printed report directory contains logs and `summary.json`. Exit codes are
`0` clean, `1` violations, and `2` incomplete or invalid invocation.
The runner's `summary.json` field `complete: true` and exit code `0` are based on
console classification, not on verifying which files DCM scanned; `inventory`
lists Git-selected candidate paths, not scanned files.

[analysis_options.yaml](../../analysis_options.yaml) owns enabled rules,
thresholds, and exclusions. Resolve each metric violation at its owner:

- Fix a real design problem, or preserve cohesive code with an exact
  `// ignore: <metric>` on the affected declaration and a nearby rationale.
- Allow `ignore_for_file` with a nearby rationale only for `number-of-imports`
  and `number-of-external-imports`.
- Do not weaken thresholds, add local threshold exceptions, broadly suppress,
  or exclude existing code to obtain a pass. Metric values alone do not justify
  unrelated structural rewrites. Unresolved violations leave the check failed.

## Findings and reporting

Fix findings required for the current outcome or report the exact blocker.
Cite an existing plan, contract, authority, or follow-up when it already owns a
finding. Record other durable, evidence-backed findings in
[FOLLOW_UPS.md](../../docs/planning/FOLLOW_UPS.md) with a stable `FU-###`, change,
trigger, evidence, and deferral reason. Leave speculation, style preferences,
and metric-only noise out. A follow-up does not waive a failed required check.

Report every selected check as passed, failed, or blocked, with its command or
manual evidence and any failure or actual blocker. Name new follow-ups and why,
or state that none was needed. Report fixture/platform/opt-in skips explicitly;
claim only the routes actually verified, naming the host and candidate revision
for installation/platform evidence. Omitted, failed, or blocked checks prevent
a successful verification claim. Close implementation work only after acceptance
and integration, as required by `AGENTS.md`.
