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

### FU-002 — Finalize unique facts and diagnostics before report counts

- **Priority / source:** P2; F3, with the relevant part of R2.
- **Owner:** Inspection report finalization.
- **Evidence:** `lib/src/inspection/dart_directives.dart:167-205` emits each
  conditional branch with the directive's shared range;
  `lib/src/inspection/inspection.dart:220-249` sorts without exact deduplication
  and counts the raw edges. `contracts/json/decision.md:47` requires exact
  duplicates to be removed. A current compiled CLI on a prepared two-file Dart
  fixture with `import '../core/private.dart' if (dart.library.io)
  '../core/private.dart';` returned `analysis_complete=true`, exit 1,
  `observed.edges=2`, two identical facts and two identical
  `DEPENDENCY_NOT_ALLOWED` violations.
- **Change / trigger:** Give Inspection one finalization path for deterministic
  ordering, full-value uniqueness and counts derived from the final arrays.
  Remove only complete duplicates across fact/diagnostic arrays covered by the
  contract. Keep normalization and ownership inside Inspection.
- **Acceptance:** A real analyzer case with identical branches produces one fact
  and one violation; different targets, ranges, projects or contexts remain
  distinct. Identical diagnostics at different source locations remain distinct.
  Counts match the returned facts, and existing schema/status/independent-finding
  invariants continue to hold.
- **Deferral:** A report behavior fix needs an owner-boundary regression. R2 does
  not justify a separate rewrite of every map or a generic model layer.

### FU-003 — Classify proven part owners through the common provenance path

- **Priority / source:** P2; F4, with the relevant part of R2.
- **Owner:** Dart directive extraction and package provenance within Inspection.
- **Evidence:** `lib/src/inspection/dart_directives.dart:114-135` proves a part
  owner and writes `part_of` as `local` directly. Other directives use
  `_dartResolution` at lines 225-283 and `DartPackages.classify`.
  `lib/src/inspection/assessment.dart:166-198` can consequently report a false
  local-target boundary violation. This conflicts with provenance rules in
  `contracts/compatibility/package-provenance.md` and part semantics in
  `contracts/entrypoints/language-notes.md`. The current code path was verified
  statically; the audit's analyzer reproduction used manually prepared consistent
  package metadata, not a genuine hosted-package installation.
- **Change / trigger:** After proving the unique reciprocal part/library
  relationship, classify the physical containing library through the same
  provenance owner used by imports/exports/parts. Insufficient metadata must
  yield unresolved/incomplete evidence. Keep proof of membership separate from
  proof of package origin and from Plan's permission predicate.
- **Acceptance:** Import and `part_of` targeting the same proven external
  library agree on external origin and avoid a spurious
  `LOCAL_TARGET_OUTSIDE_SCOPE`. Local, path and workspace parts stay local;
  builtin origins follow their existing rules. Missing provenance or ambiguous
  owners remain incomplete and preserve independently proven violations.
- **Deferral:** Needs real analyzer/provenance regressions at the affected seam;
  changing dictionary types alone is not a fix.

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

### FU-006 — Use Plan's normalizer for the policy option

- **Priority / source:** P3; R3.
- **Owner:** Plan lexical paths; CLI invocation retains argument grammar/errors.
- **Evidence:** `lib/src/cli/invocation.dart:199-226` separately implements
  policy-path normalization with path/Unicode/character checks, while
  `lib/src/plan/repository_path.dart:3-44` owns portable repository paths.
  `--out` and path-mode operands already call that owner at
  `invocation.dart:151-157,173-175`. No current user-visible disagreement was
  established; duplicated rules create a concrete future divergence risk.
- **Change / trigger:** Route `--policy` through the existing normalizer, keeping
  command-specific grammar and usage diagnostics in CLI. Make intentional option
  differences explicit rather than synchronizing a second copy of the rules.
- **Acceptance:** Extend the owning CLI path-case table for `--policy`, `--out`
  and `allows --paths`, covering separators, normalization, invalid absolute or
  escaping paths and supported filename rules. Preserve transport/error behavior
  and documented differences; avoid implementation-string assertions.
- **Deferral:** Small maintenance work, best completed before the next change to
  portable path rules; not required to prepare this inventory.

### FU-007 — Retain actionable reasons for unresolved provenance

- **Priority / source:** P3; R4.
- **Owner:** Dart package/Flutter provenance and Inspection diagnostic handoff.
- **Evidence:** `lib/src/inspection/dart_packages.dart:152-342` collapses several
  metadata failures and exceptions into unresolved results;
  `lib/src/inspection/dart_flutter.dart:114-150` exposes a boolean decision.
  `dart_directives.dart:188-195` emits a generic `UNRESOLVED_IMPORT`, and
  `report.dart:24-41` supplies empty recovery hints. The existing diagnostic
  schema and `contracts/json/decision.md:86` already allow useful messages/hints.
  The current fail-closed classification is retained; this is a diagnostic gap.
- **Change / trigger:** Carry a private structured reason and relevant input path
  from failed provenance joins/read operations to the existing public diagnostic
  boundary. Distinguish missing lock evidence, contradictory versions/mappings
  and read failures. Do not add a public origin category or expose file contents,
  credentials or other sensitive metadata.
- **Acceptance:** Prepared missing-lock and version/mapping-conflict cases remain
  unresolved/incomplete but identify distinct actionable causes through the
  existing schema. Read faults identify their cause and remain incomplete through
  the appropriate unknown or tool-error channel. Independent known
  edges/violations survive; deterministic output and appropriate redaction remain
  intact.
- **Deferral:** Requires a diagnostic data-flow change and failure-case proof;
  no package authenticity or new public schema promise is added.

### FU-008 — Align the advertised install revision with the delivered implementation

- **Priority / source:** P1 to correct the currently advertised Dart-only install
  route and before further release claims; additional current finding while
  checking F6/R7 and delivery scope.
- **Owner:** Package release metadata and delivery documentation.
- **Evidence:** `README.md:10-13`, `contracts/compatibility/delivery.md:9-13` and
  `CHANGELOG.md:3-13` describe installation of `v0.1.0` as the current Dart-only
  package. `git ls-remote --tags origin refs/tags/v0.1.0` during this review instead
  resolved to `052c301`; its tree contains the old build hook, native assets and
  bindings. These instructions deliver an older implementation than the one
  described by the current filesystem contract. This is a release-reference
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
- **Deferral:** Requires release/version preparation, current route evidence and
  separately authorized publication; this review does not create or move tags.

### FU-009 — Obtain current package and platform acceptance evidence

- **Priority / source:** P1 for delivery claims; current evidence gap remaining
  from F6 and the audit's unrun acceptance areas.
- **Owner:** Package CI/release acceptance under
  [the existing acceptance matrix](../spec/acceptance.md#required-release-matrix)
  and [CI guide](../../tool/ci/README.md).
- **Evidence:** At review time, the latest published workflow run was
  [41426774728](https://github.com/GreatPika/archway/actions/runs/41426774728)
  on the old `665ce907` audit baseline, not the reviewed Dart-only revision.
  Its Windows source-test failure prevented installed-package/lifecycle stages.
  The failing DCM test/tool no longer exists, so that historical failure does not
  establish a failure of current code. The current workflow at
  `.github/workflows/dart-package.yml:98-113` retains the full source, contract,
  installed-command and lifecycle sequence.
- **Change / trigger:** Run that sequence on the exact intended release revision
  for all declared CI hosts; record passes, failures and skips for that revision.
  Resolve any newly reproduced failure at its owner. For a stable-release claim,
  complete the already required clean Ubuntu 24.04/glibc, macOS 15/APFS and Windows
  11 24H2/NTFS matrix with prepared Dart/Flutter inputs and package routes. Keep
  qualified-preview claims tied to actual tested hosts until those cells pass.
- **Acceptance:** Fresh evidence reaches installation, update, reinstall and
  uninstall on every CI host; required installed/copy-only executable paths work
  with source unavailable. Windows Server results are labeled as such and do not
  certify Windows 11. Record real prepared Flutter coverage separately from
  fixture skips. Use the existing acceptance authorities rather than introducing
  a second matrix or restoring removed native process tests.
- **Deferral:** Remote CI publication and clean target machines are outside this
  inventory task. Local source-test success is narrower evidence.

## Audit disposition

Every F/R item is accounted for below; excluded and unmeasured concerns are not
silently promoted into required implementation work.

| Audit point | Current disposition |
| --- | --- |
| F1a — native post-create failure | Excluded: the native operation is removed; current Bootstrap records creation immediately after Dart exclusive creation (`bootstrap.dart:72-74`). |
| F1b — invalid native result bypasses Bootstrap | Excluded: depends on the removed ABI/protocol. Current Dart filesystem failures have explicit residual handling (`bootstrap.dart:68-111`); no separate surviving defect was established. |
| F2 — policy FIFO / cancellation | FU-001; reproduced on the current compiled CLI. |
| F3 — exact duplicate facts/violations | FU-002; reproduced on the current compiled CLI. |
| F4 — inconsistent `part_of` provenance | FU-003; current source/contract mismatch, historical analyzer reproduction only. |
| F5 — quadratic observations | FU-004; current algorithm confirmed, historical timing only. |
| F6 — failed Windows DCM test / missing delivery evidence | Old test/tool removed; do not restore them. Current delivery evidence belongs to FU-009; advertised revision mismatch is FU-008. |
| F7 — ignored native directory-close result | Excluded: native directory handles and their close result no longer exist. |
| R1 — native manifest/source provenance | Excluded: manifests, binaries, ABI and verification tooling were removed. |
| R2 — mutable map-based internal results | No independently demonstrated defect. Centralize the affected finalization/provenance boundaries in FU-002/FU-003; private typed values or immutability are implementation choices, not a wholesale rewrite task. |
| R3 — duplicated path normalization | FU-006; current duplication confirmed, no user-visible disagreement measured. |
| R4 — lost unresolved-origin reasons | FU-007; current diagnostic loss confirmed. |
| R5 — dependency internal APIs | `analyzer/src` is documented intentional pinned integration (`docs/implementation/dart-check.md:10-17`); `yaml/src` is used in `policy_yaml.dart` with a pinned YAML version. Neither establishes a current defect. Reassess with a dependency upgrade and real analyzer/YAML regressions. |
| R6 — Plan lookup / part discovery / synchronous cancellation | Discovery-budget discrepancy is FU-005. Linear Plan lookup has no measured product bottleneck; synchronous cancellation limits are already documented in `docs/implementation/runtime-failures.md:16-20`. No speculative indexing or process split. |
| R7 — DCM and tag/main gates | DCM is no longer required by current AGENTS or CI. The old tag/main rule is not current authority. Do not reinstate either implicitly; the independently verified install-reference defect is FU-008. |
| F5 supplement — repeated provenance metadata parsing | Current repetition exists, but its end-to-end contribution is unmeasured. Profile after FU-004 on a target prepared project; only then consider invocation-local reuse that preserves all observations and revalidation. No speculative cache task. |

Suggested order: FU-001/FU-002/FU-003 for current correctness; FU-004/FU-005
for bounded discovery and scale; FU-006/FU-007 for maintainability/diagnostics.
Prepare FU-008 alongside the fixes and close FU-009 on the exact candidate before
making the corresponding release claims. These are separate outcomes, not a
single accepted implementation contract.

## Evidence recorded for this inventory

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
- No fresh Windows/Linux clean-machine run, full Flutter matrix, remote install,
  release publication or tag mutation was performed. Existing authorities still
  own those acceptance gates.
