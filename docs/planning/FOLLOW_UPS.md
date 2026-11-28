# Follow-ups

This file records concrete, accepted future work outside the current outcome.

## Rules

- Fix work required for the current outcome now, or report the exact blocker.
- Before adding an item, check active plans, accepted contracts, current owners,
  and existing follow-ups. Record one owner for each finding.
- Add only a durable, evidence-backed finding with a concrete change, the
  condition that makes it relevant, and the reason for deferral.
- Assign a stable `FU-###` identifier. Keep it stable while the item is open;
  never reuse an identifier for a different finding.
- Remove an item when its owning implementation or contract supersedes it.

## Items

The following work was requested on 2026-11-27 after reviewing the supplied
`archway-architecture-audit.md` (dated 2026-11-25, audit baseline
`665ce90735c5beb81f0c85bb031e39d7c2698faa`) against repository revision
`c9ee6e3d2032744a3c1a55a097087170376ed0d6`.

The user explicitly excluded findings about the removed native bridges.
Commit `671eb57b812e90a0e514b3e2625b8f41ad305539` replaced them with Dart I/O
and revised the supported filesystem boundary. None of these items restores
C/FFI, ABI/assets/hooks, handle-relative writes, raw-name fidelity or custom
Windows process infrastructure. The audit is historical evidence, not current
authority or instructions to execute its recommendations.

There were no active designs, plans or existing follow-ups to duplicate. A
connected GitHub search for `repo:GreatPika/archway is:open` returned no issues
or pull requests at review time. Priorities describe scheduling: P1 before a
release claim that depends on the result; P2 concrete correctness/performance
work; P3 maintenance or diagnostic improvement. Implementation is deferred
because this outcome is the verified work inventory, not its implementation.

### FU-001 — Reject unsupported policy inputs and handle cancellation during loading

- **Priority / source:** P2; F2.
- **Owner:** Plan policy loading, with CLI/entrypoint cancellation routing.
- **Evidence:** `lib/src/plan/policy_loader.dart:12-20` reads policy bytes without
  checking the object type. `bin/archway.dart:12-14` consumes SIGINT, but
  `lib/src/cli/cli.dart:88-103` only passes cancellation to Inspection; the other
  policy commands call `loadPlan` without it. On current macOS arm64, a compiled
  CLI reading an existing `architecture.yaml` FIFO remained alive without JSON
  after two seconds, then another two seconds after SIGINT; the probe killed
  and reaped its process.
- **Change / trigger:** Reject pre-existing FIFO, device and other unsupported
  policy objects at the loading boundary, preserving supported links to regular
  policies. Carry cancellation through the loading stage for every policy-reading
  command, including `check`; define a bounded failure/exit path without relying
  on `Future.timeout` to cancel an outstanding OS read.
- **Acceptance:** A real CLI process with a stable FIFO returns a structured
  `POLICY_READ_FAILED` error and exit 2 within a bounded test deadline. SIGINT
  during loading cannot leave that CLI process hanging. Regular policies,
  supported policy links and ordinary command results retain their behavior.
  Assert process completion and output, not just a cancellation callback. Do not
  claim atomic protection against concurrent path replacement.
- **Deferral:** Requires a Plan/CLI behavior change and process regression proof;
  it is independent of the removed bridge.

### FU-004 — Index observations without losing contradictory baselines

- **Priority / source:** P2 for growing projects; F5.
- **Owner:** `ObservedInputs` within Inspection.
- **Evidence:** `lib/src/inspection/observations.dart:171-195` compares each
  addition with the whole accumulated observation list, giving quadratic pair
  traversal even for unrelated inputs. The audit measured this algorithm on its
  older baseline; its timings are not a current whole-project benchmark.
  `contracts/json/decision.md:132-138` requires retention of contradictory
  observations and invalidation of affected projects/facts.
- **Change / trigger:** Maintain invocation-local indexes for observed URI,
  canonical identity URI and observed link-hop URI, comparing all potentially
  conflicting records reached through those keys. Preserve incompatible baseline
  observations and project attribution, including contradictions within a single
  new observation: the same observed link-hop URI can carry different targets.
  The existing `observations.followedBy([item])` comparison includes this
  self-conflict check; indexing must retain it. Do not overwrite the earlier value
  or introduce a persistent cache. Any duplicated index state needs a documented
  invariant tying it to the retained observations.
- **Acceptance:** Existing changed-input, alias and cross-project contradiction
  cases retain their outcomes, including a final filesystem state matching an
  earlier observation. Conflicting targets for the same link-hop URI within one
  observation still invalidate that observation and its attributed project. An
  isolated increasing-N benchmark demonstrates improved growth for unrelated
  observations; then measure a real prepared project before making an end-to-end
  performance claim. Use `test/input_mutations_test.dart` as existing behavioral
  coverage rather than copying the same tests.
- **Deferral:** An algorithm change must preserve identity semantics; the
  inventory review does not implement or benchmark the replacement.

### FU-005 — Apply part-discovery budgets during initial inventory

- **Priority / source:** P2; the concrete budget discrepancy within R6.
- **Owner:** `DartParts` discovery within Inspection.
- **Evidence:** `docs/implementation/dart-check.md:23-27` says the invocation-local
  index stops at 100,000 files or 120 seconds. In
  `lib/src/inspection/dart_parts.dart:43-73`, `analyzedFiles()` and package-folder
  children are first collected into `seeds`; the file counter increments only
  during later `knownFiles` processing at lines 87-95. Initial inventory and seed
  loading can therefore exceed the documented file bound before it is enforced.
  A real time/memory overrun has not been reproduced.
- **Change / trigger:** Enforce the discovery budget while collecting and loading
  candidates, including broad/flat package folders, rather than only after that
  work. Specify the counted unit once and align the guide with the implemented
  bound. Preserve the stated limitation that an individual synchronous analyzer
  or filesystem operation is not instantly interruptible.
- **Acceptance:** A prepared input exceeding the file budget stops the
  discovery-owned seed collection/loading at the configured count, with explicit
  incomplete evidence and independent facts/violations intact. Check the
  time-budget path through an appropriate bounded integration scenario, without
  adding a mandatory 120-second test or promising a hard deadline for an
  indivisible synchronous call. Normal URI/named-part discovery, cycles and owner
  ambiguity retain existing semantics.
- **Deferral:** Needs a focused discovery change and meaningful exhaustion proof;
  this is not a proposal to move the analyzer to another process.

## Closed release work — 0.2.0

These records retain the separate acceptance criteria and revision-bound receipts;
FU-008 and FU-009 are no longer outstanding work.

### FU-008 — Align the advertised install revision with the delivered implementation

- **Status:** Closed for preview `0.2.0`, immutable `v0.2.0` at accepted commit
  `01fe9a15fd199ca670558bca021e7e742029a0a5`.
- **Result:** Package metadata, CLI version, changelog and installation links
  agree on `0.2.0`. The [published preview](https://github.com/GreatPika/archway/releases/tag/v0.2.0)
  supplies source archives, not a separate installer. The old `v0.1.0` remains at
  `052c301140d7a2704769389327356565156fa70d`.

- **Priority / source:** P1 to correct the install-reference discrepancy found
  during the initial F6/R7 and delivery review, before further release claims.
- **Owner:** Package release metadata and delivery documentation.
- **Evidence:** At the initial review, as retained in baseline `65bed00`,
  `README.md:10-13`, `contracts/compatibility/delivery.md:9-13` and
  `CHANGELOG.md:3-13` described installation of `v0.1.0` as the current Dart-only
  package. `git ls-remote --tags origin refs/tags/v0.1.0` during that review instead
  resolved to `052c301`; its tree contained the old build hook, native assets and
  bindings. The instructions at that baseline delivered an older implementation
  than its filesystem contract described. This was a release-reference
  discrepancy, not a task to repair or restore the old native implementation.
- **Change / trigger:** Prepare a new version/revision reference for the intended
  Dart-only implementation and reconcile README, changelog and delivery/install
  instructions with what that exact revision supplies. Describe the filesystem
  guarantee change accurately. Keep the already published tag immutable;
  publication is a separate authorized action.
- **Acceptance:** The documented exact Git descriptor resolves to the reviewed
  implementation; package version, changelog, CLI version and installation
  instructions agree. After authorized publication, actually install that remote
  descriptor and run the required installed-command/lifecycle checks with source
  unavailable. A text check for a matching tag string is insufficient.
- **Completion evidence:** After publication, the exact public URL and
  `v0.2.0` descriptor were actually installed on both local macOS SDKs and all
  six tagged CI cells. Each installed-step receipt identified that public URL,
  `ref: v0.2.0`, `resolved_ref: 01fe9a15fd199ca670558bca021e7e742029a0a5`
  and `version: 0.2.0`; package, CLI and JSON tool versions agreed. Remote peeled
  SHA checks matched before and after the commands. Source-unavailable command
  checks, ordinary installed suites and uninstall passed. Shared exact-commit
  lifecycle evidence and per-host results are recorded below under FU-009.

### FU-009 — Obtain current automated package acceptance evidence

- **Status:** Closed for the same accepted release commit
  `01fe9a15fd199ca670558bca021e7e742029a0a5`; this is a separate acceptance
  outcome from FU-008.
- **Result:** The [candidate matrix](https://github.com/GreatPika/archway/actions/runs/46167671747)
  and [published-tag matrix](https://github.com/GreatPika/archway/actions/runs/46168208565)
  both passed all six declared host/SDK cells on that exact commit. The tag
  matrix installed the actual public URL/tag rather than a local substitute.

- **Priority / source:** P1 for delivery claims; evidence gap identified by F6
  and the initial audit's unrun acceptance areas.
- **Owner:** Package CI/release acceptance under
  [automated platform checks](../spec/acceptance.md#automated-platform-checks)
  and [CI guide](../../tool/ci/README.md).
- **Evidence:** At review time, the latest published workflow run was
  [41426774728](https://github.com/GreatPika/archway/actions/runs/41426774728)
  on the old `665ce907` audit baseline, not the reviewed Dart-only revision.
  Its Windows source-test failure prevented installed-package/lifecycle stages.
  The failing DCM test/tool no longer exists, so that historical failure does not
  establish a failure of current code. The package workflow retains the full
  source, contract, installed-command and lifecycle sequence.
- **Change / trigger:** Run that sequence on the exact intended release revision
  for all declared CI hosts; record passes, failures and skips for that revision.
  Resolve any newly reproduced failure at its owner. Record actual prepared
  Dart/Flutter fixture coverage and skips. The separate manual OS/filesystem
  matrix and its stable-release blocker were removed at the user's request;
  this item retains the automated CI and package-route evidence.
- **Acceptance:** Fresh evidence reaches installation, update, reinstall and
  uninstall on every CI host; required installed command paths work with source
  unavailable. Executable relocation is not required; the SDK-managed bundle
  remains in place. Results identify their actual runner host and executed
  cases; prepared Flutter coverage is reported separately from fixture skips.
  Use the existing automated acceptance authorities without restoring removed
  native process tests or adding manual OS/filesystem release gates.
- **Completion evidence:** All six published-tag cells passed analysis,
  the source suite, 301 aggregate contract tests, actual public-descriptor
  installation, six ordinary installed process suites, and the SDK lifecycle.
  The lifecycle installed a private predecessor, updated to the original accepted
  commit, reinstalled that same commit, uninstalled, freshly installed it again
  and uninstalled cleanly. All five source-unavailable stages per cell (the
  public smoke and four lifecycle probes) passed seven command checks plus
  `--version`. The final lifecycle receipt identified the accepted commit and
  tree `b7b9a0d7aed61edf4cfb21a5b9d56a19ddd5f50d`.

### Acceptance evidence for v0.2.0

The accepted and published release is `v0.2.0` at
`01fe9a15fd199ca670558bca021e7e742029a0a5`, tree
`b7b9a0d7aed61edf4cfb21a5b9d56a19ddd5f50d`. This closure record is a later,
administrative documentation update. It does not relabel its own HEAD as the
tested release; every file outside this record remains identical to the accepted
commit. The separate FU-008 and FU-009 outcomes reuse the receipts below.

The final published-tag matrix observed these actual hosts and source results:

| Observed host | Dart SDK | Source passed | Source skipped | Tagged CI job |
| --- | --- | ---: | ---: | --- |
| Windows Server 2025 Datacenter, 10.0.26100, x64 | 3.13.3 | 596 | 28 | [141050420022](https://github.com/GreatPika/archway/actions/runs/46168208565/job/141050420022) |
| Windows Server 2025 Datacenter, 10.0.26100, x64 | 3.14.0 | 595 | 28 | [141050420254](https://github.com/GreatPika/archway/actions/runs/46168208565/job/141050420254) |
| Ubuntu 24.04.5 LTS, x64 | 3.13.3 | 609 | 15 | [141050420263](https://github.com/GreatPika/archway/actions/runs/46168208565/job/141050420263) |
| Ubuntu 24.04.5 LTS, x64 | 3.14.0 | 608 | 15 | [141050420269](https://github.com/GreatPika/archway/actions/runs/46168208565/job/141050420269) |
| macOS 15.8.2, build 24H232, arm64 | 3.13.3 | 602 | 22 | [141050420234](https://github.com/GreatPika/archway/actions/runs/46168208565/job/141050420234) |
| macOS 15.8.2, build 24H232, arm64 | 3.14.0 | 601 | 22 | [141050420209](https://github.com/GreatPika/archway/actions/runs/46168208565/job/141050420209) |

Every cell passed the aggregate contracts (301 tests), public installed-command
checks and all lifecycle stages. The six ordinary process suites covered CLI
transport/schema, plan/query, catalogue/export, physical paths, prepared Dart
inspection and resource types. Required source-unavailable probes exercised init
writes, repeated-init conflict, linked-policy validation, owner query, prepared
link-bearing Dart check, Mermaid file export and version output. The disposable
original checkout, installation source and resolution cache were unavailable;
the SDK-managed application bundle stayed in place. Ordinary process suites had
their maintenance source available and are not claimed as source-unavailable.

The genuine pinned Git fixture was prepared on all six hosts. The Flutter fixture
was not prepared: the skip totals include 11 Flutter cases and host-specific
cases. Skips are not passes, and these runs do not establish Flutter
compatibility. Windows evidence validates the SDK batch template and runs its
referenced native executable through Dart's process API; it does not certify
arbitrary shell/batch invocation. No manual OS/filesystem gate was added.

An earlier [candidate run](https://github.com/GreatPika/archway/actions/runs/46167169987)
failed the Windows fixture's mixed-separator output-path extraction on
`31dde93`. The owning test was corrected in `01fe9a1`; the final candidate and
published-tag matrices passed, with no failing acceptance case deferred. Synthetic
`installed_git` records printed by unit fixtures are not actual installation
receipts; the acceptance above uses the installed step's real public-URL receipt
and source-unavailable/lifecycle results.

Local macOS 26.6.2 (build 25G83), arm64, additionally passed actual installation
and the full lifecycle of the exact accepted commit with both SDKs. After tag
publication, both SDKs also passed the actual public descriptor, its before/after
remote peeled-SHA checks, source-unavailable probes, ordinary installed suites
and clean uninstall. Commands used matching SDK binaries on PATH and an explicit
prepared `PUB_CACHE`, from a clean checkout of the accepted commit:

```sh
dart run tool/installed_package_smoke.dart --install-git https://github.com/GreatPika/archway.git --ref v0.2.0 --expected-commit 01fe9a15fd199ca670558bca021e7e742029a0a5
dart run tool/installation_lifecycle.dart
```

Local lifecycle receipts and the tagged CI lifecycle refer to the same original
accepted commit; a second remote lifecycle was not needed. Administrative closure
changes only this documentation record, so it does not repeat the source tests,
installation cycles or CI matrix already verified for that release.

## Audit disposition

Every F/R item is accounted for below; excluded and unmeasured concerns are not
silently promoted into required implementation work.

| Audit point | Current disposition |
| --- | --- |
| F1a — native post-create failure | Excluded: the native operation is removed; current Bootstrap records creation immediately after Dart exclusive creation (`bootstrap.dart:72-74`). |
| F1b — invalid native result bypasses Bootstrap | Excluded: depends on the removed ABI/protocol. Current Dart filesystem failures have explicit residual handling (`bootstrap.dart:68-111`); no separate surviving defect was established. |
| F2 — policy FIFO / cancellation | FU-001; reproduced on the current compiled CLI. |
| F3 — exact duplicate facts/violations | Implemented: Inspection finalizes complete-value uniqueness before report counts; real-analyzer regressions cover identical branches and distinct targets/spans. |
| F4 — inconsistent `part_of` provenance | Implemented: proven part owners use the common physical-target provenance path; genuine hosted import/export branches and reciprocal part_of agree on external origin without false local violations. |
| F5 — quadratic observations | FU-004; current algorithm confirmed, historical timing only. |
| F6 — failed Windows DCM test / missing delivery evidence | Old test/tool removed; do not restore them. FU-008 and FU-009 are closed separately for `v0.2.0`: exact public install reference and fresh automated package/lifecycle evidence are recorded above. |
| F7 — ignored native directory-close result | Excluded: native directory handles and their close result no longer exist. |
| R1 — native manifest/source provenance | Excluded: manifests, binaries, ABI and verification tooling were removed. |
| R2 — mutable map-based internal results | No independently demonstrated defect. Report finalization and common provenance acquisition are centralized. Private typed values or immutability remain implementation choices, not a wholesale rewrite task. |
| R3 — duplicated path normalization | Implemented: CLI routes `--policy` through Plan's exact-file path normalizer, preserving its usage diagnostic; CLI path cases cover policy, output and path-mode operands. |
| R4 — lost unresolved-origin reasons | Implemented: structured provenance causes retain actual input paths through CLI diagnostics, with safe recovery hints, independent membership uncertainty and complete-value ordering. |
| R5 — dependency internal APIs | `analyzer/src` is documented intentional pinned integration (`docs/implementation/dart-check.md:10-17`); `yaml/src` is used in `policy_yaml.dart` with a pinned YAML version. Neither establishes a current defect. Reassess with a dependency upgrade and real analyzer/YAML regressions. |
| R6 — Plan lookup / part discovery / synchronous cancellation | Discovery-budget discrepancy is FU-005. Linear Plan lookup has no measured product bottleneck; synchronous cancellation limits are already documented in `docs/implementation/runtime-failures.md:16-20`. No speculative indexing or process split. |
| R7 — DCM and tag/main gates | DCM is no longer required by current AGENTS or CI. The old tag/main rule is not current authority. Do not reinstate either implicitly; the independently verified install-reference defect was closed by FU-008 for `v0.2.0`. |
| F5 supplement — repeated provenance metadata parsing | Cross-reference parsing remains unmeasured; within-call owner/manifest reuse is implemented with the common provenance fix. Profile after FU-004 on a target prepared project before considering broader reuse that preserves observations and revalidation. No speculative cache task. |

Suggested order: FU-001 for current correctness; FU-004/FU-005
for bounded discovery and scale.
FU-008 and FU-009 are closed as separate outcomes for the exact accepted
`v0.2.0` revision above. Their recorded results do not establish acceptance of a
later source revision or collapse their distinct criteria into one outcome.

## Evidence recorded for the initial inventory

These historical observations predate the release-cycle acceptance above.

- Current source and normative contracts were reviewed by four focused
  codebase-research agents and the main reviewer. No product code was changed.
- macOS arm64, pinned Dart 3.13.3, analyzer 14.5.0: static analysis passed;
  the source suite passed with **585 passed, 19 skipped**, using the existing
  prepared pub cache and genuine Git fixture. The first suite attempt lacked
  the required explicit `PUB_CACHE`; after correcting preparation, the full
  suite passed. Skips do not establish their optional platform/Flutter cases.
- A freshly compiled CLI reproduced FU-001 and FU-002 in temporary roots.
  Probe processes were bounded and reaped; the prepared metadata for the
  conditional-import probe was synthetic, consistent with the existing source
  fixture, and did not involve downloading a package.
- Current F4, F5, R3, R4 and the discovery-budget conclusions are source-level
  findings; no fresh external-package F4 reproduction, whole-project performance
  result or budget-exhaustion measurement is claimed.
- No fresh Windows/Linux CI run, prepared Flutter process run, remote install,
  release publication or tag mutation was performed for this inventory. Existing
  authorities own the remaining automated and package-route checks.
