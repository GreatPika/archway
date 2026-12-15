# Change Contract

## Goal

Archway completes Dart check within the accepted time limits on both 5,000-file layouts and both controls while retaining fresh filesystem evidence, correct supplier attribution, ordered partial results, cancellation behavior and independent revalidation. The existing inspection and physical I/O layers own all acceleration, with unchanged public behavior and no persistent cache.

## Source Inputs

| Category | Source ID | Location or authority |
| --- | --- | --- |
| Design | `inspection-design` | docs/planning/designs/2026-12-15-batch-input-inspection.md |
| Research | none | none |
| PLAN | none | none |
| Other | `request` | user request |
| Other | `project-rules` | AGENTS.md |
| Other | `inspection-rules` | .agents/rules/repository-inspection.md |
| Other | `test-policy` | .agents/rules/testing.md |
| Other | `verification-policy` | .agents/rules/verification.md |
| Other | `follow-ups` | docs/planning/FOLLOW_UPS.md |
| Other | `lifecycle` | docs/planning/README.md |
| Other | `product` | docs/spec/requirements.md |
| Other | `architecture` | docs/spec/architecture.md |
| Other | `acceptance` | docs/spec/acceptance.md |
| Other | `public-contract` | contracts/README.md |
| Other | `dart-guide` | docs/implementation/dart-check.md |
| Other | `filesystem-guide` | docs/implementation/filesystem-io.md |
| Other | `runtime-guide` | docs/implementation/runtime-failures.md |
| Other | `fixture-guide` | tool/ci/README.md |
| Other | `installed-driver` | tool/installed_package_smoke.dart |
| Other | `walk` | lib/src/io/physical_paths.dart |
| Other | `uri` | lib/src/inspection/physical_paths.dart |
| Other | `corpus` | lib/src/inspection/corpus.dart |
| Other | `physical-input` | lib/src/inspection/observations.dart |
| Other | `ledger` | lib/src/inspection/observed_inputs.dart |
| Other | `orchestration` | lib/src/inspection/inspection.dart |
| Other | `provider` | lib/src/inspection/dart_resources.dart |
| Other | `adapter` | lib/src/inspection/dart_adapter.dart |
| Other | `directives` | lib/src/inspection/dart_directives.dart |
| Other | `resolver` | lib/src/inspection/dart_target_resolver.dart |
| Other | `pub` | lib/src/inspection/dart_packages.dart |
| Other | `pub-inputs` | lib/src/inspection/dart_provenance_inputs.dart |
| Other | `graph-policy` | test/module_structure_test.dart |
| Other | `mutations` | test/input_mutations_test.dart |
| Other | `replay-controls` | test/observations_test.dart |
| Other | `path-controls` | test/physical_paths_test.dart |
| Other | `budget` | /private/tmp/archway-checkpoint.uzJDqo/CRITERIA.md |
| Other | `permission-window` | /private/tmp/archway-checkpoint.uzJDqo/race/GOAL.md |
| Other | `comparison-profile` | /private/tmp/archway-import-width.HRlPx2/EXPERIMENT.md |
| Other | `workloads` | /private/tmp/archway-critique.UuVRr4/final-measure.py |
| Other | `access-controls` | /private/tmp/archway-critique.UuVRr4/verify-access.py |
| Other | `graph-layout` | /private/tmp/archway-import-width.HRlPx2/setup.py |
| Other | `profile-controls` | /private/tmp/archway-critique.UuVRr4/test-access.sh |
| Other | `timing-arms` | /private/tmp/archway-critique.UuVRr4/parity-wave.py |
| Other | `measurement` | /private/tmp/archway-critique.UuVRr4/measure-wave.py |

## Classification

Profile: `REFACTOR`
Obligations: `SOURCE_OF_TRUTH_SINGULARITY`, `TEMPORAL_SURFACE_CLOSURE`, `NEGATIVE_PROOF_AND_FIXTURE_QUARANTINE`, `WORK_BUDGET_CLOSURE`

## Decision Trace

| Decision ID | Independent failure family | Source decision | Contract location | Acceptance or evidence target |
| --- | --- | --- | --- | --- |
| `preserve-route` | A normalized path loses the actual failed prefix or an alias | A-006 D-004 R-003 I-004 | Unit 1 | `native-spelling` |
| `bound-prefixes` | A classification retains route facts or lexical data past its limit | A-007 D-004 I-004 | Unit 1 | `lexical-lifetime` |
| `protect-read` | Fast I/O opens a changed or ineligible entry | A-011 D-005 I-004 | Unit 2 | `physical-admission` |
| `retain-yields` | A long inventory starves cancellation | A-011 A-009 D-005 I-004 | Unit 2 | `native-yields` |
| `finish-replay` | An early error suppresses later changes or fault attribution | A-010 R-004 D-005 | Unit 2 | `independent-replay` |
| `bind-endpoint` | A second sample changes target kind or canonical identity | A-006 D-003 I-002 I-003 | Unit 3 | `target-identity` |
| `preserve-mappings` | An apparently irrelevant library skips physical admission | A-006 R-003 D-003 I-002 I-003 | Unit 3 | `library-admission` |
| `validate-inventory` | Equal metadata hides child changes or suppresses observers | A-007 D-004 I-003 | Unit 4 | `inventory-equality` |
| `retain-suppliers` | Fast journal deduplication loses capture or conflicting evidence | A-007 A-003 D-004 I-003 | Unit 4 | `journal-identity` |
| `bound-decodes` | A prior parse, failure or mutable override contaminates another read | A-007 D-004 I-002 | Unit 5 | `fresh-decoding` |
| `limit-extraction` | Derived parse state leaks into preparation or another project | A-007 D-004 R-007 | Unit 5 | `decode-retirement` |
| `isolate-effects` | Reversed completion changes publication or coverage | A-008 D-002 I-002 I-003 | Unit 6 | `ordered-effects` |
| `bound-cells` | A window overflows or an observer crosses an unsettled predecessor | A-008 D-002 I-002 | Unit 6 | `cell-lifetime` |
| `stop-issuance` | Cancellation starts new work or loses a started part | A-009 R-004 D-002 D-005 | Unit 6 | `delivered-stop` |
| `seal-roots` | Reentry or wrong-owner grouping returns another root result | A-004 D-003 I-002 I-003 | Unit 7 | `root-interval` |
| `settle-queue` | Cancelled queued work runs or strands a waiter | A-009 A-004 D-003 | Unit 7 | `pending-cancellation` |
| `stop-on-incompatible-observation` | A new per-request sampling requirement is silently weakened | H-001 D-002 D-003 | Order Constraints | `observation-authority` |
| `seal-existence` | A late manifest request consumes an earlier operation | A-004 D-003 I-002 I-003 | Unit 8 | `manifest-interval` |
| `refuse-uncertain-absence` | A denied or indeterminate lookup promotes an enclosing owner | A-005 R-002 R-003 D-003 I-006 | Unit 8 | `current-absence` |
| `preserve-mutations` | Temporary permissions, alias or input changes escape diagnosis | A-006 R-003 D-003 D-004 | Unit 4 | `mutation-parity` |
| `qualify-large` | One layout misses a time ceiling or shifts work outside measurement | A-001 R-001 R-005 D-006 | Unit 8 | `large-time` |
| `qualify-controls` | Small packages or wider roots regress | A-002 R-005 D-006 | Unit 8 | `control-time` |
| `guard-measurement` | A missing arm or invalid comparison is accepted as speed evidence | H-002 R-005 D-006 | Order Constraints | `comparison-authority` |
| `preserve-reports` | Counts match but an edge, diagnostic or supplier changes | A-003 R-001 R-006 D-001 | Unit 3 | `report-equivalence` |
| `preserve-public-surface` | An internal shortcut alters API or storage | A-003 R-006 D-001 | Compatibility | `public-continuity` |
| `limit-diff` | Preparation, part semantics, persistence or policy changes | A-012 D-001 R-007 | Out of Scope | `scope-integrity` |
| `enforce-direction` | A runtime layer gains unauthorized access | A-012 D-001 I-001 | Owner | `layer-integrity` |
| `exclude-harness` | Fixture data or a probe switch becomes production policy | A-012 R-006 D-006 | Negative Proof And Fixture Quarantine | `fixture-isolation` |
| `align-guides` | An owning guide conflicts with shipped behavior | A-012 I-001 I-005 I-006 | Source of Truth | `authority-consistency` |

## Repository Evidence

- `lib/src/io/physical_paths.dart:172` / terminal absence: traversal and a complete readable parent inventory jointly establish absence -> retain the physical operation inside every shared existence check.
- `lib/src/inspection/physical_paths.dart:52` / original URI: native dot components survive observed spelling -> check lexical fast paths against original routes and decoy endpoints.
- `lib/src/inspection/corpus.dart:248` / traversal: admission resamples kind without following links -> retain this guard on the synchronous route.
- `lib/src/inspection/observations.dart:785` / late kind: the last corpus guard precedes byte reads -> require physical interval evidence on both paths.
- `lib/src/inspection/observations.dart:897` / inventory: each entry has a pre-stat observation point -> verify progress across long streams.
- `lib/src/inspection/observed_inputs.dart:143` / ledger: replay begins unconfirmed and visits originals and hops -> retain the independent sequential ledger.
- `lib/src/inspection/inspection.dart:351` / caller: inspection requests replay after assessment -> an outer catch cannot replace per-row recovery.
- `lib/src/inspection/dart_resources.dart:514` / identity: capture precedes deduplication -> a duplicate shortcut must preserve capture and changed suppliers.
- `lib/src/inspection/dart_resources.dart:645` / directory: no-follow listing and per-entry kind feed the inventory -> reuse only the computation after those validations.
- `lib/src/inspection/dart_target_resolver.dart:121` / target: recording precedes separate canonical resolution -> obtain the endpoint from the corresponding admission.
- `lib/src/inspection/dart_packages.dart:110` / manifest: per-classification evidence and a separate content read exist -> preserve their scope and distinguish lookup from decoding.
- `lib/src/inspection/dart_packages.dart:409` / target selection: target ownership precedes source admission at line 469 -> preserve distinct owners even for identical folders.
- `lib/src/inspection/dart_packages.dart:562` / library: physical existence precedes containment and compiler mapping -> retain foreign probes before filtering.
- `lib/src/inspection/dart_provenance_inputs.dart:159` / folder: provider canonicalization requires directory kind -> share this entire operation with its attributed error.
- `lib/src/inspection/dart_adapter.dart:234` / scheduling: per-cell offsets rely on serial collection -> isolate effects before overlapping cells.
- `lib/src/inspection/dart_directives.dart:153` / collection: completion resets for each cell before the context observer -> preserve individual coverage and observer order.
- `docs/spec/architecture.md:827` / graph policy: the module verifier is the executable authority -> consume it directly without new grants or a copied inventory.
- `test/module_structure_test.dart:169` / imports: external entries are exact role grants -> keep async and native dependencies inside authorized owners.
- `test/input_mutations_test.dart:1042` / cancellation: overlapping candidates retain the started part -> compare actual facts under delivered cancellation.
- `docs/implementation/runtime-failures.md:78` / delivery: optional acquisition closes while replay remains mandatory -> distinguish signal time and observed delivery.
- `docs/planning/README.md:9` / active registry: directory membership registers dated artifacts -> preserve active placement until individual retirement.
- `.agents/rules/verification.md:12` / combined routes: Dart, physical and documentation changes select cumulative checks -> close focused and repository evidence separately.

## Boundaries

Owner: Inspection owns orchestration and the sole invocation ledger. The Dart adapter owns context scheduling, directives own per-cell extraction, the resolver owns live request groups and Pub computation state, and DartResources owns physical recording. Shared I/O owns native walking and observations without access to Dart policy. Keep the D-001 import direction and existing closed capability grants.
In Scope: D-001 through D-006 at the existing executable and documentation owners I-001 through I-006. Cross-cutting outcomes assigned to their first relevant owner apply at every affected landing and again on the final tree. For each landing, retain before and after owning checks, compare against the original design revision for product semantics, and repeat affected observations after integrating later units. Each unit updates its own slice of the architecture and affected guides when the behavior lands. Preserve each assurance's direct interval and independent oracle. Units may choose private tactics within the locks.
Out of Scope: R-007 excludes changes to preparation, declaration admission, SDK caching, part ownership, policy, reporting formats and persistent storage. No continuous monitoring between samples, new runtime service, worker group, public mode, dependency, ADR transition or deployment migration.
Source of Truth: The design owns the selected change until incorporated. Existing native evidence and the project journal remain authoritative for each route and supplier. Only successful derived values within D-004 limits may accelerate equivalent fresh observations. Architecture owns lifetimes and limits, the Dart and filesystem guides explain their domains by reference. No mutable last-observation lookup, copied verifier policy, parallel registry or secondary completeness signal.
Compatibility: Preserve every existing API, command, configuration, policy version, generated and persisted representation, schema, status, exit, stream, diagnostic, coverage, graph, package identity and consumer contract. No schema or installation changes. Preserve the authority of existing documentation outside I-001, I-005 and I-006.
Order Constraints: Establish before evidence on a fixed base, including access to comparison arms. Land producer and all affected consumers together, guard failures before enabling each shortcut, replace locally with no unused parallel path and keep serial fallback operational throughout. Close temporal evidence before publication. On H-001 or H-002 stop dependent work for architecture re-entry and require the corresponding design resolution before resuming. Keep project retirement before assessment and replay before reporting. Close work only after all evidence and integration.
Temporal Surface Closure: D-002 through D-005 govern issuance through settlement, including synchronous callbacks. Install pending membership before suspension, remove before native entry or callback, and treat any later request as new. No cross-project or cross-context sharing. Observe delivery before every new optional operation. Finish started transactions and publish retained effects in order before releasing each window. Mandatory cleanup and replay survive all exits.
All-Or-Nothing Failure Boundary: No irreversible mutation or all-or-nothing transaction exists. Preserve independently completed results and partial failure accounting under R-004. Never convert an indeterminate read into proof or erase a peer.
Negative Proof And Fixture Quarantine: Per D-006 use the original revision for semantics and the historical arms only for speed. Keep flags, counters, injected faults, timing controls and fixture recognition outside production. Exercise invalid routes through their real owner including native denial independent of replay.
Bounded Recognition Scope: No new scanner, syntax recognizer or guardrail. Continue using native route evidence, existing analyzer classifications and the sole graph verifier.
Work Budget And Cost Displacement: Construction/import/reset starts with empty project-local state, no speculative tree scan or prewarming inside product work. Query/read permits a complete native walk, complete inventory and foreign validations per required operation, with only the D-003 pending joins and D-004 equality shortcuts. Mutation/update/replay performs fresh checks on changes and a mandatory sequential pass over all originals and old hops, never a deferred classification or cache rebuild. Freeze/publication drains at most 128 staged cells per context window in admission order with no second extraction. No installation work is involved. Cleanup/rollback settles and releases scoped state without new optional scans or work shifted past process exit. Apply both R-005 ceilings to the complete process, including all yields and cleanup.

## Execution Units

### [x] Unit 1: Preserve native identity while reusing lexical work

Owner: PhysicalPaths and the inspection URI boundary
Boundary: I-004 path walking and spelling with the classification-local lifetime in D-004, plus I-001 and I-006.
Verification Profile: `REFACTOR`
Change: Reuse plain prefix decomposition only within one Pub classification. Keep current native samples and recursive link expansion on the original route. Limit direct projection to equivalent simple ASCII absolute POSIX spelling, retaining native handling elsewhere. Document lexical equivalence and lifetime at their existing owners.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `native-spelling` | Ordinary, escaped, dotted, Unicode, repeated-separator and aliased inputs with known topology | Inspection walks and projects their routes | Native kind, original and canonical URI, hop sequence and first failing prefix match the original walk | Only unreserved segments with no dot segments or doubled separators take equivalent direct projection. Preserve exact platform spelling and failures on fallback. |
| `lexical-lifetime` | Repeated and changed routes within and across classifications | A classification revisits prefixes then ends | Only plain lexical decompositions are reused within that classification and all native facts are reacquired | At most 128 paths, each shorter than 1,024 code units with at most 32 components. Release on every exit, including fault. |
| `layer-integrity` | Each production change enters the existing namespace graph | The package resolves the production graph | D-001 ownership, capability grants and direction hold transitively | No reverse edges, new dependencies, duplicated authorities or worker service. |
| `public-continuity` | Existing callers and stored inputs consume the changed package | Each change exposes its interfaces and representations | Public APIs, commands, versions, configuration, schemas, generated and persistent formats remain unchanged | No migration, new mode or consumer adaptation. |

Depends On: None

### [x] Unit 2: Bound synchronous physical acquisition and preserve sequential replay

Owner: Corpus traversal and the shared observation transport
Boundary: I-004 ordinary file and directory operations across corpus and revalidation, with I-001 and I-006.
Verification Profile: `REFACTOR`
Change: Apply D-005 within existing operation guards, retaining asynchronous fallback and independent ledger traversal. Keep late admission, safe errors and yield opportunities at the physical owner. Document the sampling boundary and replay independence.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `physical-admission` | Ordinary, aliased, overridden, unreadable, changing and nonregular routes | Corpus and replay inspect kind, resolve and read | Ordinary native kind and plain alias-free resolution can run synchronously, synchronous bytes only for freshly sampled regular sizes 1 through 65,536 inclusive | No overrides on fast paths. Retain late no-follow and route checks, existing refusal attribution, async fallback for other reads and no opening known nonregular entries. |
| `native-yields` | Plain files and asynchronous inventories with pending cancellation | Inspection consumes files and entries | Yield before plain file acquisition and at least every 32 entries, preserving listed order and validation | Delivered cancellation prevents new optional work. Required settlement and replay still progress. |
| `independent-replay` | Original routes and old hops include two unreadable inputs and a later independent change | After retirement and assessment Inspection revalidates with or without a collector | All originals and hops are attempted in order. Preserve later changes, independent findings and all ordered collector errors or rethrow the first original fault with stack after traversal | Rechecked is false on failure and true on fault-free replay even with changed content. Never reuse acquisition state. |
| `fixture-isolation` | Fixture-like paths and experimental settings reach a shipped build | Users invoke normal inspection | Only product inputs and capabilities determine behavior | No probe paths, flags, fault controls or counters in production. |

Depends On: None

### [x] Unit 3: Bind target and library endpoints to their own observations

Owner: DartResources canonical admission
Boundary: I-003 provider result and its I-002 target resolver and physical package consumers, with I-001, I-005 and I-006.
Verification Profile: `REFACTOR`
Change: Supply the canonical endpoint from the matching admitted observation of the required kind. Consume that result directly for targets and eligible library probes. Preserve compiler mapping, refusal and fallback semantics. Explain which observations may supply endpoints.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `target-identity` | Ordinary targets, aliases, invalid native kinds and unstable routes | The resolver admits a target | A successful target uses its own admitted file endpoint without redundant resolution. Refusal keeps the responsible operation and logical path | No last-observation lookup or loss of canonical bracket, input or hop evidence. Preserve library, part, SDK and Flutter consumers. |
| `library-admission` | Multiple configured packages include unrelated, nested, denied and redirected roots | Physical selection checks each eligible mapping before filtering | Reuse only its admitted directory result and preserve deepest-root, compiler and manifest agreement and any attributed refusal | No missing foreign or child check, no promotion from unconfirmed mappings and no substitution of another root's identity. |
| `report-equivalence` | Stable workloads and mixed valid, invalid, missing and conflicting inputs exercise the whole change | Users run check on identical inputs | Full stdout bytes, stderr and exit match the unoptimized revision, including graph, diagnostics, coverage, supplier attribution and replay | All checks use the same fixed baseline and independent graph expectations. |

Depends On: None

### [x] Unit 4: Eliminate repeated provider computations after fresh validation

Owner: DartResources recording and capture
Boundary: I-003 inventory hashing and journal deduplication for extraction, with I-001 and I-006.
Verification Profile: `REFACTOR`
Change: Keep bounded derived equality data only during extraction. Reuse hashes after fresh validation and avoid key rebuilding only for identical retained ordinary entries. Capture, observation and conflict ownership stay at the provider. Document bypass, disposal and the distinction from a filesystem cache.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `inventory-equality` | Repeated directories with unchanged or reordered names, changed kinds and active observers | The provider records a directory again | A fresh complete no-follow listing and every validated child precede any hash reuse for equal path and ordered path-kind sequence | At most 128 directories and 8,192 children total. Preserve observer evidence. Bypass uncertainty, mismatch or excess, never retain a failure. |
| `journal-identity` | Repeated entries include captures, refusals, aliases and distinct suppliers | The provider records and deduplicates evidence | Only identical retained ordinary entries with equal project, native route, role, kind, observed and canonical identities and hash may skip key construction | Up to 128 derived entries. Capture precedes deduplication, all conflicts and hops survive. Both recording shortcuts expire before replay including on cancellation. |
| `mutation-parity` | The nine mutation and four access controls run with ordinary and equal metadata | The checker acquires and revalidates all evidence | Original affected edges, changes, causes and independent surviving facts match the reference | Preserve foreign checks and actual early and late faults through replay. |

Depends On: None

### [x] Unit 5: Reuse successful Pub decodes on identical fresh text

Owner: Dart package provenance in the project resolver
Boundary: I-002 configuration and manifest interpretation during extraction, with I-001 and I-005.
Verification Profile: `REFACTOR`
Change: Reuse only immutable successful decodes by exact path, format and identical freshly read text. Keep effective overrides and classification-local manifest state separate. Describe extraction lifetime and its separation from declaration and SDK work.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `fresh-decoding` | Equal, malformed, corrected and same-length changed YAML and JSON are requested under different owners | Pub classification reads and interprets them | Matching successful parses may be reused after fresh content acquisition. Other inputs are independently interpreted with original error attribution | Never substitute existence bytes, reuse failure, mutate shared values through overrides or bypass native recording. |
| `decode-retirement` | A project exceeds entry or text limits and then finishes, fails or is cancelled | The resolver admits, replaces or bypasses values and retires | At most 16 decodes per format with text at most 16,384 code units each. No surviving entries before replay or across projects | Replace only after success. Preserve original per-classification scope and independent pre-SDK and declaration lifetimes. |
| `scope-integrity` | Preparation, declarations, SDK and part discovery surround extraction | Each changed path runs under existing semantics | All R-007 exclusions hold and existing policy and reporting remain authoritative | No monitoring claim outside actual samples or new service or storage. |
| `authority-consistency` | Each affected owner and its guidance land together | Maintainers consult I-001, I-005 and I-006 | Each affected section describes its actual owner, timing, limits, fallback and release responsibilities | Guides reference architectural limits without duplicating authority. |

Depends On: None

### [x] Unit 6: Publish overlapping namespace cells in admission order

Owner: DartAdapter project acquisition
Boundary: I-002 adapter, directives and resolver handoff plus I-003 cell failure attribution, I-001 and I-005.
Verification Profile: `REFACTOR`
Change: Stage eligible cells on one isolate and settle actual directive work with independent native operations. Keep synchronous analyzer access in the original session, isolate per-cell effects from first access and drain in order. Preserve all serial consumers including parts. Document the publication and cancellation boundaries.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `ordered-effects` | Different cells finish in reverse order with parse gaps, provider errors and partial operands | The adapter settles and publishes each issued cell | Facts, unknowns, operand registrations, coverage and attributed failures appear exactly once in admission and directive order | Keep actual project observations immediate. A failed cell cannot discard a peer or misassign a provider error. |
| `cell-lifetime` | Adjacent contexts include empty or namespace-only units, parts, parse errors, observers and overrides | The adapter parses in admission order and crosses a window or serial boundary | Only clean namespace-only or empty lists overlap, up to 128 cells within one eligible context. Drain before serial processing, switch, retirement or exit | Original observer context and ordering, synchronous analyzer access, no worker channel, release references after publication and yield between windows. |
| `delivered-stop` | Cancellation reaches an empty, partially issued or draining acquisition, including an active part | The runtime delivers cancellation | No later optional start. Started work settles, retained facts and coverage survive, interrupted work is incomplete | Preserve diagnostic stage and counts, retirement, independent replay and final incomplete precedence. Apply again with pending operations enabled. |

Depends On: None

### [x] Unit 7: Share pending canonical directory operations

Owner: Project resolver canonical root acquisition
Boundary: I-002 mapping and ownership consumers of I-003 provider operations within the adapter window, with I-001 and I-005.
Verification Profile: `REFACTOR`
Change: Group eligible canonical directory requests under D-003, preserving independent library checks. Carry settlement and delivered cancellation through the asynchronous callers. Land the live canonical consumer with its pending lifetime and document the operation boundary.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `root-interval` | Concurrent compatible canonical directory requests plus distinct owners and reentrant calls | Resolver dispatches directory admission | One complete provider operation per eligible pending group, returning the canonical endpoint or attributed error to every waiter | Exact absolute normalized native spelling, operation and provenance owner within one context. Install membership before suspension and remove before any callback or native work. Later, reentrant, serial or uncertain requests use fresh operations. |
| `pending-cancellation` | Requests wait for dispatch or a native operation has started | Cancellation or synchronous failure interrupts normal progress | Before dispatch cancellation settles every waiter without a read. Started operations settle with independent outcomes | Release on every exit, no optional restart, stale failure, unresolved waiter or cross-context state. Repeat for existence groups when available. |
| `observation-authority` | A consumer requires a distinct sample per overlap or visible interleaving | The change reconciles its observation interval | H-001 stops dependent adoption for architecture resolution of owner, timing and compatible scope | Never weaken the consumer guarantee silently. |
| `comparison-authority` | A required comparator is unavailable or meeting a bound would compromise evidence | Qualification evaluates admissibility | H-002 stops dependent work pending equivalent comparators and a measured architecture satisfying all workloads | No substitution of historical elapsed time or relaxation of bounds. |

Depends On:

- Unit 3 — produces: admitted library endpoints and independent physical candidate filtering; consumed as: eligibility and physical comparison for canonical root requests
- Unit 6 — produces: issued overlapping namespace cells and ordered settlement; consumed as: concurrent root request and waiter lifetime

### [x] Unit 8: Share complete manifest checks and qualify the integrated inspection

Owner: Dart package owner search in the project resolver
Boundary: I-002 and I-003 live existence operations at the physical boundary, I-001, I-005 and I-006, with D-006 qualification of the combined path.
Verification Profile: `REFACTOR`
Change: Admit eligible missing manifest requests individually and share only their complete pending existence operation. Keep source and target obligations distinct and fallback fresh. Complete guidance on access failures and lookup intervals. Qualify both workload budgets on the complete path.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `manifest-interval` | Overlapping source and target lookups with positive, negative or uncertain qualification | Owner search requests existence | Each plain POSIX candidate first receives its own missing no-follow terminal and successful parent-dot check. Only equal pending existence requests share a full recording operation under the root interval rules | Separate operation keys. Preserve local manifest scope, fresh content reads, distinct provenance owners and ordinary serial, uncertain and overridden routes. |
| `current-absence` | Listing or search fails during the current operation, a hidden terminal is listed last or enumeration fails late | Each owner seeks a nearer manifest | Only actual terminal absence with successful traversal and a complete readable inventory excluding the name admits absence. Uncertainty retains the actual failure and refuses promotion, yielding incomplete and exit 2 | Restoration before replay cannot erase the failure. Later requests reflect restored access. Preserve actual prefixes and hops. |
| `large-time` | Each R-001 layout is prepared on the comparison host | Full check runs in fresh AOT processes | Median time on each layout is at most afmt and at most 95 percent of access | Same candidate, complete output and independent replay. Retain paired spread, concurrency and peak RSS. |
| `control-time` | The two R-005 controls exercise unrelated packages and wide roots | Full check runs under the same process protocol | Each median is at most 105 percent of access | Same workload and output, with no skipped foreign inputs or deferred work. |

Depends On:

- Unit 7 — produces: live group admission, sealing and settlement; consumed as: the distinct existence operation with identical pending lifetime
- Unit 5 — produces: separate freshly read Pub content and decode lifetime; consumed as: manifest interpretation following existence without historical bytes
- Unit 4 — produces: fresh inventory and retained identity shortcuts; consumed as: recording behavior on the fully optimized provider path
- Unit 2 — produces: bounded acquisition and independent sequential replay; consumed as: the timed initial and final processing boundaries
- Unit 1 — produces: original-route lexical handling; consumed as: native qualification and trace semantics for missing manifests

## Verification Matrix

| Evidence key | Covers | Evidence class | Evidence surface | Pre-implementation witness | Pass signal | Evidence constraints and rejected proxy | Adversarial false-positive case and kill signal | Durable impact | Artifact target | Admission |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `compare-walk` | `native-spelling` | `RUNTIME` | PhysicalPaths and both observation transports. Run `dart --suppress-analytics test test/physical_paths_test.dart` before and after. Compare actual original routes with independently constructed native trees and original walk results | Repeated decomposition currently has no shortcut boundary | Exact native-spelling fields for accepted and refused routes, including recursive expansion, outer continuations and failure kinds | Exercise case and Unicode variants, escaped and backslash names, dot continuations, platform separators, dangling and cyclic links, alias retargeting, invalid intermediates and original-route replay on actual hosts. Canonical equality misses a wrong route | A raw alias followed by parent traversal reaches a lexical decoy. Differing observed URI, hop order, first failure or actual replay input kills equivalence | `NONE` | None | None |
| `trace-prefixes` | `lexical-lifetime` | `TEMPORARY_REPRODUCER` | Trace lexical admissions and native prefix samples during each real classification, including release after exceptions and cancellation | No retained prefix reuse to stress | Equal eligible requests reuse decomposition only. Every walk samples native kinds. No excess or surviving entry | Vary 127/128/129 paths, 1,023/1,024/1,025 code units and 31/32/33 components, fallback spellings and intervening link replacement. RSS cannot prove release | Reuse after a prefix changes to a link still prints the same URI. A missing native step, excess peak or cross-classification hit kills the shortcut | `NONE` | None | None |
| `inspect-graph` | `layer-integrity` | `SOURCE_QUERY` | Inspect all resolved import and export arms, entry registrations, dependencies, transitive production reach and data ownership against the sole policy in test/module_structure_test.dart, before and after each change | Prototype dependencies do not establish production permissions | Existing grants and directions hold including disconnected sources. One evidence owner remains with no dependency or service added | Include dynamic inputs, aliases and actual consumers under lib and bin. Grepping direct imports misses transitive edges. This evidence covers structure only | A helper reachable through a barrel leads from shared I/O to the adapter. A reachable prohibited edge, widened grant or parallel policy fails | `NONE` | None | None |
| `compare-interfaces` | `public-continuity` | `MANUAL_INSPECTION` | Compare fixed base and candidate exported declarations, CLI options, dependency manifests, configuration readers, schema, generated, serialization and persisted surfaces and direct client use | New internal access paths could escape through public consumers | No changed external signature, command surface, version, consumer obligation or representation | Inspect actual exports and writers, not unchanged version numbers. Runtime bytes are checked separately | Same schema version gains a required property. A changed reader requirement or writer shape rejects compatibility | `NONE` | None | None |
| `trace-physical` | `physical-admission` | `TEMPORARY_REPRODUCER` | Observe real corpus and replay operations from kind admission to byte completion. Pair native runs with controlled errors at kind, resolution, stat, late check and read, plus fallback controls | Ordinary and overridden reads currently use the asynchronous transport | D-005 eligibility and original kind, route, operation, refusal and retained evidence hold at every transition | Trace actual dispatch for 0, 1, 65,536 and 65,537 bytes, unsupported kinds, aliases, overrides and kind replacement before admission. An override-only test disables the fast path | A large file reads successfully synchronously or a changed kind reaches open. Wrong dispatch, skipped late sample or open on known nonregular input kills the result | `NONE` | None | None |
| `trace-progress` | `native-yields` | `TEMPORARY_REPRODUCER` | Observe event delivery, kind validation, entry order, optional issuance and replay on native files and inventories of 31, 32, 33 and multiple windows of entries | Current async entries do not exercise a synchronous run | D-005 yields and delivery limits hold throughout enumeration, file acquisition and replay, including failure | Trace each interval with queued work ready and controlled delivery. Terminal cancellation alone hides starvation | A yield occurs only at the end of 65 entries. More than 32 entries between opportunities, no pre-file yield or later optional start fails | `NONE` | None | None |
| `replay-faults` | `independent-replay` | `RUNTIME` | ObservedInputs and Inspection. Run `dart --suppress-analytics test test/observations_test.dart test/input_mutations_test.dart` before and after. Trace each original and old hop in both collector modes against an independent ordered ledger including two faults and a last changed file | New fast paths can abort later native samples | Original order after retirement and assessment, distinct operation, resource, reason and recovery per collected fault, first original fault and stack only after exhaustion otherwise. Preserve later changes, findings and correct rechecked flag before reporting | Include retargeting, prior supplier conflicts, cancellation, stable and changed fault-free controls. Incomplete alone cannot show exhaustive replay | First read fails and the last file is skipped. A missing attempt, lost change, recursive collector mutation, early throw or wrong rechecked state fails | `NONE` | None | None |
| `challenge-fixtures` | `fixture-isolation` | `RUNTIME` | Inspect shipped selection inputs and actual dispatch in matched candidate processes with fixture-like names, experimental settings present and absent, including negative controls | Historical timing and fault switches can influence experimental branches | No harness code, environment switch, fixture exception or timing output in production. Equivalent product inputs follow the same rules | Inspect reachable dynamic paths and product streams together. A clean normal invocation misses dormant branches | A setting enables prior listing reuse only on benchmark names. A production branch reading that setting, changed physical observation or extra stderr kills isolation | `NONE` | None | None |
| `compare-targets` | `target-identity` | `TEMPORARY_REPRODUCER` | Observe actual target admission, kind, canonical bracket and consumer result for regular files, aliases, directory substitutions and attributed faults including part, SDK and prepared Flutter routes | Target resolver can sample an endpoint separately after recording | Same admission supplies the required endpoint with unchanged evidence and diagnostics. No redundant post-admission resolution | Compare actual route and native calls to known topology, including substitution after admission and refusal controls. One final path cannot identify its sample | A second resolve succeeds on the same path after recording. Extra resolve outside the required bracket, a different sample or lost original operation fails | `NONE` | None | None |
| `observe-mappings` | `library-admission` | `TEMPORARY_REPRODUCER` | Trace every configured physical library, child validation, compiler and manifest join in prepared projects. Compare with independently arranged nested, foreign, inaccessible, redirected and conflicting roots | Separate library existence and canonical lookups can tempt early filtering | Every required library is checked before exclusion. Eligible endpoints use their own admitted kind. Deepest physical mapping and owner, declaration and compiler results match original semantics | Check unequal aliases and equal canonical roots, denied foreign children and separate changed suppliers. A selected local edge cannot prove other probes | Filter a foreign library by URI before opening it. Missing validation, lost denial or borrowed enclosing identity fails | `NONE` | None | None |
| `compare-reports` | `report-equivalence` | `RUNTIME` | Original design revision and uninstrumented candidate CLI on the same resolved root. Compare entire stdout bytes, stderr and exit per invocation. Independently enumerate files, endpoints and expected coverage for both large layouts, both controls, mixed malformed, missing, overlapping and conflicting suppliers | No established full-report comparison for overlapping acquisition | Exact public output and supplier attribution, confirmed graph, diagnostics, independent findings and replay on every stable case including each timed candidate run | Hold paths, access and SDK fixed. Exercise default JSON and explicit text. Compare product streams separately from comparator timing output. Matching edge totals or agreement with afmt cannot certify correctness | Two edges swap owners without changing totals. A byte difference, different exit, supplier, coverage or independently wrong graph fails | `NONE` | None | None |
| `challenge-inventory` | `inventory-equality` | `TEMPORARY_REPRODUCER` | Compare every provider inventory to independent uncached computation under reorder, changed kind or path, restored metadata, enumeration error, inaccessible child and observer activation | No derived vector exists on the original path | Each hit follows complete fresh enumeration and child validation with exact ordered equality. Hash, observers and faults match, retained storage never exceeds limits and ends before replay | Exercise 127/128/129 directories and 8,191/8,192/8,193 children total including empty directories and replacements. Trace actual reuse, bypass, retained counts and disposal even on cancellation. Equal hashes can hide skipped validation | Reordered names produce the same hash. Reuse despite a different vector, missed observer or any excess or surviving state fails | `NONE` | None | None |
| `challenge-retention` | `journal-identity` | `TEMPORARY_REPRODUCER` | Trace supplied observations, captures, retained keys and conflicts through consolidation, cancellation and replay against independent expected suppliers with equal and changed inputs | Existing journal deduplicates only after capture | Only qualifying ordinary duplicates skip repeated derivation. Every distinct observation, capture, alias, refusal and conflict remains visible. Release before replay | Vary every journal-identity component separately, 127/128/129 entries, warm capture, aliases and a return to original bytes. A final matching hash cannot prove earlier conflicts | A warmed route bypasses capture for a second supplier. Missing captured evidence, lost project conflict, reuse of a refusal or leaked entry fails | `NONE` | None | None |
| `challenge-mutations` | `mutation-parity` | `RUNTIME` | Reproduce the design A-006 controls on the original and candidate before and after affected changes. Use the external access-controls setup on equivalent disposable roots (twenty-edge controls and the hundred-edge foreign control). For the four denials revoke after the first two edges, restore before replay and confirm actual changed native state, both ordinary and forced equal metadata | Current serial controls cannot expose stale shared results | Reference outcomes for late and transient manifest, late and transient inventory, transient child kind, config text, pubspec text and permission, and late config alias. Child attributes, foreign child attributes, parent listing and hidden manifest respectively produce 18, 98, 18 and 18 unresolved edges, incomplete/2 and completed replay on those restored controls | Compare affected paths, aliases, unknowns, causes, changed inputs and surviving facts. Exercise actual native denial and confirm restoration. Forced stamps alone cannot prove access | One denial is hidden until restoration. A missing refusal or independent change, different set of affected edges or lost cause fails even if totals match | `NONE` | None | None |
| `compare-decodes` | `fresh-decoding` | `TEMPORARY_REPRODUCER` | Trace acquisition, parsing, hit and independent interpretation per Pub document against a fresh decoder on authored texts and real file reads | Repeated identical content is decoded again | Actual reuse for eligible equal successes only, fresh reads and correct per-owner mapping and failures on every path | Vary format, path, owner, exact text, equal-size edits, transient permission, malformed then corrected content and effective overrides. Observe counts and values together. Equal parsed values cannot prove fresh reads | Reuse bytes between existence and a denied read. Missing read, stale mapping, cached exception or cross-request override mutation kills the result | `NONE` | None | None |
| `observe-retirement` | `decode-retirement` | `TEMPORARY_REPRODUCER` | Observe retained state, replacement, overflow and release in both formats over repeated projects, cancellation, failure, replay and another invocation | No extraction decode lifetime exists to qualify | Observe each format independently within decode-retirement limits, no allocation in preparation and no post-retirement hit | Use 15/16/17 entries and 16,383/16,384/16,385 code units with non-ASCII data. Inspect state at every transition, not just process RSS | A failed replacement leaves reusable malformed content or a second project inherits entries. Any invalid hit, excessive peak or state past extraction fails | `NONE` | None | None |
| `check-exclusions` | `scope-integrity` | `RUNTIME` | Compare actual pre-SDK declaration reads and yields, cold and warm preparation, SDK capture, part outcomes and policy and reporting with original behavior. Inspect changed boundaries and native effects | Extraction reuse could leak into earlier transactions | R-007 domains retain ownership, order, outcomes and lifetimes. No new persistence, monitoring or service | Exercise inactive and active declarations, independent SDK facts, serial ownership with parts and repeated invocations. Diff paths alone miss changed shared behavior | A warm declaration retains YAML across its yield. Retained text, changed admission, new monitoring, state or altered results fail | `NONE` | None | None |
| `read-authorities` | `authority-consistency` | `MANUAL_INSPECTION` | Compare each affected I-001, I-005 and I-006 section with the actual producer and consumers as each lands | Existing guidance covers sequential acquisition | Architecture owns the actual limits and responsibilities. Guides reference them and explain pending scope, cell diagnostics, access interval, bypass and replay accurately | Check ownership, values, examples, relative links and applicability in context. Matching words cannot prove agreement | A guide suggests later requests can reuse a listing or maintains an independent limit. A counterexample to the documented flow, second authority or broken reference fails | `NONE` | None | None |
| `reverse-publication` | `ordered-effects` | `TEMPORARY_REPRODUCER` | Trace actual adapter admission, immediate project journal and every published prefix. Force reverse completion with distinct per-cell provider and resolution failures, earlier valid operands and intervening parse gaps | Serial offsets cannot distinguish overlapping failures | Independently expected serial facts, failures, unknowns, coverage and operand ordinals exactly once at each publication prefix | Include conditional arms, equal offsets across cells, failed and partially successful cells and synchronous errors. A final sorted report hides interleaving | A later failure appears on the first cell then gets sorted. Any wrong prefix, discarded peer, duplicated operand or delayed required project observation fails | `NONE` | None | None |
| `observe-windows` | `cell-lifetime` | `TEMPORARY_REPRODUCER` | Observe adapter admission through disposal with 127, 128, 129 and multiple windows of clean empty and namespace-only cells interleaved with parts, malformed units, context observers, overrides and adjacent projects | Current per-cell awaits do not exercise window boundaries | Actual eligible overlap, at most 128 staged, original parse order and session, all serial barriers drained and references released before leaving each window | Count live cells at every admission, settlement and publication. Verify actual observer arguments on serial paths and unobserved native paths separately. A serial observer run cannot establish concurrent bounds | A context switch happens with a predecessor unpublished. Any cross-context work, lingering buffer, worker transfer, excessive window, omitted yield or wrong callback order fails | `NONE` | None | None |
| `trace-delivery` | `delivered-stop` | `RUNTIME` | Trace real runtime issuance, delivery, settlement, retirement and replay through exit. Retain active part and overlapping candidate controls. Separately deliver actual SIGINT during enumeration and acquisition | Optional continuation points increase with overlapping work | At each delivery boundary no further optional operation starts. Issued work settles, evidence including the started part survives, stage and retained counts are exact and final incomplete/2 follows mandatory replay | Cover before admission, zero files, between cells, pending, drain, active serial part and failed settlement. Use controlled delivery as well as executable signals. Signal send time cannot establish observed delivery | Terminal status is cancelled but one later probe starts. Any forbidden start, missing retained fact or incorrect retirement or replay order fails | `NONE` | None | None |
| `trace-roots` | `root-interval` | `TEMPORARY_REPRODUCER` | Observe request, membership, sealing, native entry, callback, delivery and disposal for actual directory canonicalization. Vary one key dimension at a time, then reenter and repeat after success and failure | Repeated canonical root work is independent today | Exactly one complete provider admission per eligible pending class, distinct admissions on mismatches, matching endpoint or owner-attributed error for every waiter, no discoverable entry at native start | Vary spelling, kind, operation, owner, project and context. Include synchronous throws, permission transitions and noneligible paths. Count actual operations and receipts, not returned values alone | A callback joins the running call and gets the same result. No new operation for that request, a stale key or misattributed error fails | `NONE` | None | None |
| `cancel-groups` | `pending-cancellation` | `TEMPORARY_REPRODUCER` | Observe every request and waiter across cancellation before dispatch, native entry, callback and synchronous failure for each enabled operation | Serial acquisition lacks pending settlement states | Queued reads cancelled before dispatch never start. Started work settles and each waiter receives its proper terminal disposition exactly once before release | Trace native starts, callbacks, settlement and release through a subsequent request. Cancellation status alone hides abandoned futures | The group disappears from the index but a waiter remains unsettled. A missing receipt, duplicate, retry, forbidden start or retained state fails | `NONE` | None | None |
| `review-observation-interval` | `observation-authority` | `MANUAL_INSPECTION` | At each change inspect actual consumer requirements and observer intervals against H-001 before using shared observations | Sequential consumers previously had separate observation points | Compatible consumers retain their required samples and visibility or dependent adoption stops until architecture resolution | Compare caller semantics to actual timing evidence. A shared method signature proves no timing agreement | A consumer requires separate native samples but joins the group. Unresolved incompatible intervals with continued adoption fail | `NONE` | None | None |
| `review-comparators` | `comparison-authority` | `MANUAL_INSPECTION` | Use timing-arms and measurement for the original archway-proto with afmt and access-archway with afcprmtqbyz, keeping experimental switches away from the product candidate. Inspect build identities, workload construction, host, comparison configuration and exact measured boundaries against H-002 before relying on results | The comparison arms are experimental and external | Reproducible equivalent arms and unchanged obligations or dependent qualification stops for architecture re-entry | Verify actual binary provenance and controls, not historical summaries. Reassess if bounds require weaker evidence | Replacing afmt with a slower subset still produces a win. A missing switch, inequivalent case or weakened guard without re-entry fails | `NONE` | None | None |
| `trace-manifests` | `manifest-interval` | `TEMPORARY_REPRODUCER` | Trace all owner requests, per-caller native qualification, pending membership, complete provider existence checks, errors, waiter delivery and release. Reenter at native entry and submit again after completion | Per-classification search has no shared request interval | Each eligible pre-dispatch equivalence class gets one fresh full operation. Later requests start independently. Serial and uncertain cases use ordinary admission | Vary operation, owner, spelling, project, context and access separately. Include present, missing, uncertain, alias, override and synchronous throw cases. No forced serial observer for grouped evidence. A single returned boolean cannot prove scope | A request arriving after closure inherits the first negative. Wrong operation count or sequence, missing qualification, live entry at native start, cross-owner response or lost error fails | `NONE` | None | None |
| `deny-current-access` | `current-absence` | `TEMPORARY_REPRODUCER` | Arrange actual list denial with successful traversal after individual qualification and throughout the exact existence operation, restoring before replay. Independently reverse permissions, hide a listed terminal last, inject late enumeration error and supply a readable absent control | Earlier permission tests can force serial paths or miss the exact interval | Only complete readable, searchable absence qualifies. Current refusal retains native cause and affected route, prevents enclosing promotion and produces incomplete/2. A subsequent independent lookup sees restored access | Observe native capability, all entries, terminal and traversal inside the operation for both owners, grouped and serial, both metadata modes, denial then recovery and reverse. Distinguish real permissions from injected faults and limit claims to observed hosts. Final replay or first entry alone is insufficient | A restored denial leaves a clean replay. Any denied waiter with a resolved enclosing owner, lost failure, stale denial after recovery or skipped listing kills admission | `NONE` | None | None |
| `measure-large` | `large-time` | `RUNTIME` | Public full check, process launch through exit including assessment, replay, output and cleanup. Use design A-001 with 2,500 importers, two distinct local edges each to 2,500 targets, evenly split each half across one or ten directories, with importer i targeting i and its cyclic successor per graph-layout. Compare the same candidate, afmt and access | The sequential baseline repeats complete inventories | Every layout individually meets large-time and report-equivalence. Stable comparator stdout and exit agree, measurement stderr isolated | Use AOT, same prepared paths, SDK, host and build settings, small warmup and at least three paired rounds of alternating fresh processes rotating order. No concurrent builds or tests. Extend near ties or overlapping ranges. Retain raw times, spread, order, peak RSS and live concurrency evidence separately from timed instrumentation. Never sum overlapping timers or pool layouts | One layout wins by omitting revalidation. Missing work, wrong bytes, a ceiling exceeded on either layout or work moved outside the interval fails | `NONE` | None | None |
| `measure-controls` | `control-time` | `RUNTIME` | Repeat the complete measure-large process protocol against access on 101 packages with 100 edges and on 1,000 files with 1,000 edges across twenty directories and 100 extra entries in each package and library root | Large layout results cannot detect work proportional to unrelated packages | Each control meets control-time and report-equivalence including independent replay and all physical candidates | Keep separate medians, spread, peak memory and concurrency for identical workloads. Observe foreign probes separately on the same path. A faster large case cannot compensate | Filtering a foreign package conceals a slowdown. A missing probe, output mismatch or either median over its own limit fails | `NONE` | None | None |

## Permanent Artifact Admissions

None

## Verification Gate

| Check | Scope | Future command or evidence | Pass signal |
| --- | --- | --- | --- |
| Preparation | Root before inspection on fixed base and candidate | `dart --suppress-analytics pub get --enforce-lockfile` with supported external SDK and explicit prepared PUB_CACHE including pinned collection and archive hash. Follow fixture-guide for genuine Git and Flutter fixtures | Locked resolution, recorded SDK, fixture readiness and identical access environment. No preparation inside inspection |
| Owning suites | Before and after each affected landing, then final tree, including Matrix-owned routes | `dart --suppress-analytics test test/dart*_test.dart`, `dart test test/runtime_failure_test.dart` and focused source tests for the affected corpus, assignment, discovery, physical compiler, policy cancellation, source identity and module graph owners | Existing guarantees retained with failures attributed. Preserve the budget controls including the profile-controls suite (at least 148 passing, no additional skips beyond the original 20). Report opt-ins and platform limitations separately |
| Static checks | Changed Dart owners and all direct consumers | `dart --suppress-analytics analyze` and `dcm analyze . --no-analytics` | Both analyses clean without widened exclusions or thresholds |
| Metrics | Stable repository-wide input | `dart --suppress-analytics run tool/dcm_metrics/check_metrics.dart` | One complete repository-wide scan with exit zero and no outstanding violations. Preserve logs and verify actual coverage beyond summary status |
| Suite and contracts | Whole final source and aggregate contracts, compared with baseline | `dart --suppress-analytics test` and `dart --suppress-analytics run contracts/run_tests.dart` | Both succeed including actual graph policy and public contract checks. Record all skips |
| Compiled and installed routes | Actual candidate and prepared hosts | `dart run tool/installed_package_smoke.dart --install-git REPOSITORY --ref REF --expected-commit SHA` for the candidate revision. Use the installed Dart check route `dart --suppress-analytics run test/dart_check_process_smoke.dart "$EXE" "$DART_SDK"` and, with genuine prepared Flutter, `dart --suppress-analytics run test/dart_flutter_process_smoke.dart "$EXE" "$FLUTTER_SDK" "$ARCHWAY_FLUTTER_FIXTURE"` | Actual executable streams, exits, native aliases, input identity, Dart resources and independent findings match established suites. Separate actual installation, process, fixture, platform and opt-in trace claims |
| Cross-owner cost and authority | Integrated candidate from construction through release | Reconcile owner traces with complete process intervals and check each changed guide and link against production consumers. Retain existing permanent suites. Use disposable native and schedule probes for otherwise invisible intervals and external timing controls because production hooks or permanent host-timing tests would couple behavior to scheduling and access capabilities | No omitted, deferred or duplicate phase, competing authority or test-only runtime dependency. Report residual recurrence risk for host-only and temporary observations |
| Finding disposition | Final diff against fixed base, repository standards and acceptance separately | Apply verification-policy, record commands or manual evidence and all failed, skipped or blocked checks. Fix required issues, cite existing owners or record new durable out-of-scope findings in docs/planning/FOLLOW_UPS.md with trigger, evidence and deferral | No unresolved required issue or waived failed check. Report new follow-ups or why none apply |
| Diff hygiene | Whole change | `git diff --check` | Exit 0 |
| Lifecycle closure | Active design and contract | `python3 .agents/scripts/verify_artifacts.py --root .` and applicable design and contract lint and independent review under their owning skills. Follow lifecycle after acceptance and integration | Correct direct membership, no redundant registry. Move each completed or explicitly removed artifact to its corresponding history directory under its original name only on its own retirement |
