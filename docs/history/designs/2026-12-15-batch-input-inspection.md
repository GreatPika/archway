---
schema: architecture-design/v5
date: 2026-12-15
commit: 9a2e005395be558f5783869ec5599152b2d58823
branch: codex/actionable-inspection-diagnostics
disposition: READY_FOR_CONTRACT
outcome: R-001
---

# Design: Faster Dart input inspection with independent replay

## Basis

### Sources

| ID | Kind | Locator | Use |
| --- | --- | --- | --- |
| S-001 | user | user request | Performance target and protection against permission changes |
| S-002 | repository | `docs/implementation/filesystem-io.md` | Terminal absence and route evidence |
| S-003 | repository | `docs/spec/acceptance.md` | Physical acceptance boundary |
| S-004 | repository | `lib/src/io/physical_paths.dart` | Native absence owner |
| S-005 | repository | `lib/src/inspection/dart_packages.dart` | Origin lookup consumers |
| S-006 | repository | `docs/spec/architecture.md` | Ledger ownership and failure semantics |
| S-007 | repository | `docs/implementation/runtime-failures.md` | Cancellation and settlement |
| S-008 | repository | `lib/src/inspection/observed_inputs.dart` | Per-input replay |
| S-009 | repository | `lib/src/inspection/inspection.dart` | Outer replay failure boundary |
| S-010 | other | `/private/tmp/archway-checkpoint.uzJDqo/race/GOAL.md` | Comparison definition |
| S-011 | other | `/private/tmp/archway-checkpoint.uzJDqo/CRITERIA.md` | Earlier workload and correctness controls |
| S-012 | other | `/private/tmp/archway-checkpoint.uzJDqo/race/batch/batch-probe.patch` | Experimental data flow only |
| S-013 | other | `/private/tmp/archway-checkpoint.uzJDqo/race/batch/summary.txt` | Comparator and measured cost envelope |
| S-014 | other | `/private/tmp/archway-checkpoint.uzJDqo/race/batch/EXPERIMENT.md` | Scope of permission experiment |
| S-015 | other | `/private/tmp/archway-critique.UuVRr4/strict-5k.py` | Earlier comparison arms |
| S-016 | other | `/private/tmp/archway-critique.UuVRr4/strict-5k.jsonl` | Earlier listing costs |
| S-017 | repository | `docs/implementation/dart-check.md` | Package origin identity |
| S-018 | other | `/private/tmp/archway-checkpoint.uzJDqo/exact/exact-probe.patch` | Experimental scheduling and operation lifetime |
| S-019 | other | `/private/tmp/archway-checkpoint.uzJDqo/exact/results.txt` | Rotating AOT measurements |
| S-020 | other | `/private/tmp/archway-checkpoint.uzJDqo/exact/ablation.txt` | Diagnostic comparisons |
| S-021 | other | `/private/tmp/archway-checkpoint.uzJDqo/exact/cost.txt` | Computation reuse controls |
| S-022 | repository | `lib/src/inspection/dart_adapter.dart` | Context and cell scheduling |
| S-023 | repository | `lib/src/inspection/dart_directives.dart` | Directive extraction boundary |
| S-024 | repository | `lib/src/inspection/dart_resources.dart` | Recording and capture |
| S-025 | repository | `lib/src/inspection/dart_target_resolver.dart` | Target admission |
| S-026 | repository | `lib/src/inspection/corpus.dart` | Corpus kind admission |
| S-027 | repository | `lib/src/inspection/observations.dart` | Physical read boundary |
| S-028 | other | `/private/tmp/archway-critique.UuVRr4/attacks.py` | Permission fault interval |
| S-029 | other | `/private/tmp/archway-critique.UuVRr4/exact-afcprmtqbyzx.log` | Forced equal metadata experiment |
| S-030 | other | `/private/tmp/archway-critique.UuVRr4/inverted.log` | Completion and publication order |
| S-031 | other | `/private/tmp/archway-critique.UuVRr4/batch-fault.log` | Worker delivery failures |
| S-032 | other | `/private/tmp/archway-critique.UuVRr4/stop-exact.log` | Interrupted acquisitions |
| S-033 | other | `/private/tmp/archway-import-width.HRlPx2/EXPERIMENT.md` | Historical afmt comparison profile |

### Source Coverage

| Kind | Sources or none |
| --- | --- |
| prior_design | none |
| research | none |
| plan | none |
| user | S-001 |
| repository | S-002, S-003, S-004, S-005, S-006, S-007, S-008, S-009, S-017, S-022, S-023, S-024, S-025, S-026, S-027 |
| other | S-010, S-011, S-012, S-013, S-014, S-015, S-016, S-018, S-019, S-020, S-021, S-028, S-029, S-030, S-031, S-032, S-033 |

### Evidence

| ID | Source | Locator | Observed fact |
| --- | --- | --- | --- |
| E-001 | S-002 | `lines 137-145` | Typed absence needs a missing terminal, a readable parent inventory excluding its name and successful traversal. A listed name with native notFound is indeterminate. |
| E-002 | S-003 | `line 507` | Acceptance distinguishes traversal from reading and requires actual alias, access, first-prefix and replay observations on claimed hosts. |
| E-003 | S-004 | `lines 172-198` | PhysicalPaths checks the parent dot route, enumerates without following links and refuses an enumerated name or listing error. |
| E-004 | S-005 | `lines 284-299` | Owner search ascends from a file's parent until a manifest is found or the root is exhausted. |
| E-005 | S-005 | `line 409` | Target selection asks for the target manifest owner. |
| E-006 | S-005 | `line 469` | Source admission asks for the source manifest owner. |
| E-007 | S-006 | `lines 385-395` | Replay follows retirement and assessment. It continues after faults and keeps rechecked false on failure. |
| E-008 | S-006 | `lines 650-658` | Inspection owns the invocation ledger outside Dart acquisition. The physical library supplies per-original observation. |
| E-009 | S-007 | `lines 78-91` | Delivered cancellation stops optional issuance while outstanding work may settle. Independent replay and retained evidence survive. |
| E-010 | S-008 | `lines 143-157` | The ledger starts with rechecked false and visits original observations and their old hops. |
| E-011 | S-008 | `lines 211-231` | A content change is marked independently. Per-row exceptions accumulate before the first fault is rethrown without a collector or failures are returned to the collector. |
| E-012 | S-009 | `lines 348-373` | Inspection reports a thrown replay failure and collected details. This outer catch does not resume an interrupted ledger iteration. |
| E-013 | S-010 | `lines 2-3` | The comparison names afmt for both large layouts and access for small controls, with a transient permission case and fresh replay. |
| E-014 | S-011 | `lines 7-9` | The earlier experiment specifies independent processes, warmup, small controls, bounded concurrency and memory measurement. |
| E-015 | S-011 | `lines 13-17` | Stable output, mutations, access denials, aliases, independent results and cancellation are distinct experimental checks. |
| E-016 | S-012 | `lines 267-280` | The stream probe cancels on the first entry. It cannot observe a later name or a later enumeration failure. |
| E-017 | S-012 | `lines 347-368` | A repeated probe discards the small directory listing or awaits the stream probe, then authorizes one path for the manifest lookup. |
| E-018 | S-012 | `lines 1101-1104` | The experimental leaf predicate accepts macOS symbolic link resolution error number 2. |
| E-019 | S-012 | `lines 1179-1187` | For an eligible missing manifest, equal directory metadata, path authorization and the leaf predicate return previously recorded names. |
| E-020 | S-012 | `lines 93-119` | The corpus branch gathers up to 128 eligible files and awaits grouped workers before merging their rows. |
| E-021 | S-012 | `lines 1008-1028` | Eligible file rows are partitioned four ways. The replay join precedes both receipt of completed groups and the loop over remaining originals. |
| E-022 | S-012 | `lines 1047-1059` | Workers catch per-item faults inside the isolate. The result map is delivered only upon group return. |
| E-023 | S-013 | `lines 1-8` | Six runs per arm report batch versus afmt medians of 5.9852 versus 6.3704 seconds at two directories and 6.1842 versus 6.4058 at twenty. Peak RSS differences are 4.9 and 5.1 MiB. |
| E-024 | S-014 | `lines 9-13` | The injected denial spans the owner probe and is restored immediately afterwards. The record distinguishes that window from arbitrary changes between samples. |
| E-025 | S-015 | `lines 3-11` | The earlier strict arm uses collision-archway and compares against af, a different configuration from afmt. |
| E-026 | S-016 | `line 1` | One strict twenty-directory run reports 15,000 manifest listings taking 5.14 seconds. |
| E-027 | S-016 | `line 6` | One strict two-directory run reports 15,000 manifest listings taking 47.57 seconds. |
| E-028 | S-017 | `lines 247-260` | Physical package selection joins compiler and manifest identities. A more specific library cannot borrow enclosing self identity. |
| E-029 | S-018 | `lines 51-64` | The experiment removes a pending key before invoking the native operation. Existing waiters receive its result or error. |
| E-030 | S-018 | `lines 462-474` | Individually qualified manifest requests join an existence operation by path and provenance owner. |
| E-031 | S-018 | `lines 124-130` | The experimental adapter drains in submission order and yields. |
| E-032 | S-018 | `lines 162-168` | The default experimental window holds up to 128 eligible cells. |
| E-033 | S-019 | `lines 1-16` | In four rounds per large layout exact took median 4.894 and 4.742 seconds versus 6.497 and 6.805 for afmt. Peak resident memory for exact was 118.61 and 116.81 MiB. The smaller window took 5.950 and 4.964 seconds. |
| E-034 | S-019 | `lines 17-24` | Control medians fell by 13.80 and 42.00 percent relative to access. Peak resident memory grew by 6.67 and 3.75 MiB respectively. |
| E-035 | S-020 | `lines 1-10` | Single serial and staged runs without joining each required 15,000 listings per layout. Exact used 126 and 162 for 15,000 logical confirmations. Without root sharing the runs took 6.299 and 6.202 seconds. |
| E-036 | S-021 | `lines 1-4` | Computation reuse won all four pairs on each small control. The two-directory comparison split evenly. |
| E-037 | S-022 | `lines 224-254` | Acquisition visits eligible contexts and cells sequentially, using fact and provider failure offsets to account for individual cells. |
| E-038 | S-023 | `lines 145-162` | Collection resets completion per cell, obtains native analyzer state and invokes a context observer before visiting directives. |
| E-039 | S-024 | `lines 514-531` | Capture precedes project deduplication by observed route and identity. Existence records the route before native confirmation and distinguishes invalid continuations. |
| E-040 | S-025 | `lines 116-134` | Target admission records the logical path and then separately resolves its canonical endpoint with operation-specific failure attribution. |
| E-041 | S-026 | `lines 243-252` | Corpus traversal samples native kind without following links and checks changed admission. |
| E-042 | S-027 | `lines 784-811` | The observation owner checks late corpus kind and route before file byte acquisition. |
| E-043 | S-006 | `lines 706-728` | Dart admission separates declaration and SDK lifetimes from provider capture. An admitted read returns its own canonical endpoint without a mutable last-observation lookup. |
| E-044 | S-028 | `lines 6-17` | The probe denies listing while permitting traversal immediately before the existence operation and restores access on exit. |
| E-045 | S-029 | `lines 1-8` | A hidden name and a late listing error each refused twenty edges. Denial during only the first or second group refused complementary sets of ten. |
| E-046 | S-030 | `lines 2-6` | Two failures finished in reverse order and retained distinct paths in input order. |
| E-047 | S-031 | `lines 2-13` | Group replay faults at startup, exit and delivery lost the independent change. Corresponding corpus faults retained only 500 of 1,000 files. |
| E-048 | S-032 | `lines 1-2` | Signal delivery in enumeration and acquisition produced incomplete reports with completed replay. The latter retained 632 facts. |
| E-049 | S-033 | `lines 3-16` | The macOS ARM64 Dart 3.14.2 experiment combines metadata-based absence and inventory reuse, reuse of existence bytes and canonical target projection under afmt. |

### Requirements

| ID | Kind | Statement | Basis | Open shape |
| --- | --- | --- | --- | --- |
| R-001 | outcome | Match or beat afmt for full Dart check on each 5,000-file, 5,000-edge layout with two and twenty directories while retaining inspection guarantees. | S-001, E-013 | Local decomposition remains open. |
| R-002 | user_decision | Preserve speed and correctness together. Loss of listing permission after initial acquisition must be observed when denial spans the later owner probe, even if restored before replay. | S-001, E-016, E-017, E-018, E-019, E-024, E-029, E-030, E-044, E-045 | Permission probe mechanics and identifiers remain open. |
| R-003 | repository_rule | Require the physical absence proof in E-001 for source and target lookups, retaining original route, first failing prefix and alias evidence. Do not let an unconfirmed nearer manifest select an enclosing package. | E-001, E-002, E-003, E-004, E-005, E-006, E-028 | Representation of valid evidence is open. |
| R-004 | repository_rule | Preserve independent replay of every original and old hop after failure, the collector and first-fault behaviors, and cancellation limits on optional issuance. | E-007, E-008, E-009, E-010, E-011, E-012, E-020, E-021, E-022, E-047, E-048 | Internal fault transport remains open. |
| R-005 | constraint | Compare medians of alternating fresh AOT processes on the same host after warmup, at least three pairs per layout with extra pairs near ties. Include replay, compare complete stdout and exit status to the unoptimized reference, record spread, peak memory and concurrency, and require at least 5 percent less time than access on each large layout and at most 5 percent slowdown against access on each control (101 packages and 1,000 files with 100 extra entries in each root). | E-013, E-014, E-015, E-023, E-025, E-026, E-027, E-033, E-034, E-035, E-036, E-049 | Timing and observation tooling remain open. |
| R-006 | constraint | Preserve public APIs, configuration, schemas, diagnostics, coverage and independent suppliers. Keep experimental instrumentation and host-specific test values outside production. | S-001, E-008, E-015, E-037, E-039, E-046 | Internal interfaces and instrumentation of isolated experiments remain open. |
| R-007 | exclusion | No change to preparation, declaration admission, SDK caching, part ownership, policy, reporting formats or persistent storage. No continuous monitoring guarantee between filesystem samples. | E-008, E-024, E-028, E-043 | Existing owners retain their internal choices. |

## Future Pressures

| ID | Pressure | Basis | Treatment | Closure refs | Accepted cost or risk |
| --- | --- | --- | --- | --- | --- |
| P-001 | More imports per directory multiply membership scans. | E-026, E-027, E-035 | absorbed | D-002, D-003 | Sparse requests still pay full cost. |
| P-002 | Wider inventories and repeated configuration decoding raise costs even with shared operations. | E-034, E-036 | absorbed | D-004 | Bounded memory and equality checks can cost time on narrow trees. |
| P-003 | Larger groups delay cancellation and increase exposure to delivery faults. | E-009, E-022, E-047, E-048 | absorbed | D-002, D-005 | Started operations may finish. Replay still costs a complete pass. |

## Decision Register

### D-001 — Internal inspection refactor
- Concerns: `form`, `owner`, `in_scope`, `out_of_scope`, `compatibility`, `dependency`
- Lock: Apply R-001 within the existing Dart acquisition and shared native observation owners, subject to R-006 and R-007. Inspection keeps orchestration and the sole invocation ledger. The Dart adapter uses the recording provider and lower physical layer. No reverse imports, new runtime dependency, worker service, public mode or data migration. Shared native changes must preserve every consumer.
- Open: Private decomposition and names inside those boundaries.
- Basis: R-001, R-006, R-007, E-008, E-043
- Depends on: none
- Contract targets: `classification`, `owner`, `scope`, `compatibility`, `dependency`, `acceptance`, `durable_impact`, `unit_family`
- Rationale: Changing how evidence is acquired leaves the assessment and public interpretation intact.

### D-002 — Bounded cell scheduling
- Concerns: `owner`, `order`, `state_data`, `temporal`
- Lock: On one isolate the adapter stages at most 128 cells in one eligible project context at a time. Parse in admission order. Only clean parsed units with namespace directives exclusively (including empty directive lists) may overlap. Isolate parse issues, fact and unknown buffers, operand registrations, coverage and provider failures per cell from first access. Keep analyzer calls synchronous within their existing sessions and journal actual provider observations immediately under their project. Settle every issued cell on success or error, then publish its retained effects exactly once in admission and directive order. Drain before serial processing, context switch, retirement or exit. Parts, parse gaps, context observers and I/O overrides follow serial semantics. An observer sees the original context and no staged predecessor. Release staged references after publication. Yield between windows. Delivered cancellation closes optional issuance before each cell and each new optional operation including queued reads. Settle started work including an active serial part transaction, retain completed evidence and mark interrupted work incomplete.
- Open: Buffer representation, scheduling primitives and error transport inside the bound.
- Basis: R-004, R-006, E-009, E-031, E-032, E-033, E-037, E-038, E-046, E-048
- Depends on: D-001
- Contract targets: `owner`, `order`, `state_data`, `temporal`, `acceptance`, `durable_impact`, `unit_family`
- Rationale: The wider window reduces duplicate work while cell-local accounting replaces offsets that would otherwise include unrelated completions.

### D-003 — Share only pending native operations
- Concerns: `owner`, `source_of_truth`, `policy`, `state_data`, `temporal`
- Lock: The Dart resolver groups only concurrent requests within D-002 by operation, exact absolute normalized native spelling and provenance owner. Separate manifest existence from canonical directory resolution. On plain POSIX routes qualify each missing candidate with its own native no-follow terminal and parent-dot search before joining. Install pending membership before suspension and remove it before any native work or callback. A later or reentrant request starts fresh. Execute one complete provider operation for the sealed group, including E-001 inside the existence operation. Return its value or attributed failure to every waiter and release it on settlement. Cancellation before dispatch settles all waiters without starting the read. Use ordinary physical admission for uncertain routes, overrides and serial work. Preserve prefix and hop evidence through native walking, including aliases discovered during admission. Keep existing classification-local manifest scope, fresh content reads, all foreign library checks and distinct source and target obligations. Reuse canonical endpoints only from the corresponding admitted observation of the required kind, with existing kind, mapping and diagnostic rules. No completed operation answers a later request.
- Open: Key representation, queue mechanics and delivery transport.
- Basis: R-002, R-003, R-004, E-003, E-004, E-005, E-006, E-028, E-029, E-030, E-035, E-039, E-040, E-044, E-045
- Depends on: D-002
- Contract targets: `owner`, `source_of_truth`, `policy`, `state_data`, `temporal`, `acceptance`, `durable_impact`, `unit_family`
- Rationale: A fresh full operation after all requests arrive detects failures that metadata or an early stream entry would conceal.

### D-004 — Reuse computations on freshly established inputs
- Concerns: `source_of_truth`, `state_data`, `policy`
- Lock: During project extraction only, the resolver may reuse successful immutable Pub YAML and JSON decodes by exact path, format and freshly read identical text (16 entries per format, at most 16,384 code units each). The provider may reuse a directory hash only after fresh complete no-follow enumeration and validation of every child, matching the exact path and ordered child path and kind sequence (128 directories and 8,192 children total). Skip duplicate journal key construction only for an already retained identical ordinary route, project, role, kind, observed and canonical identity and hash (128 entries). Never bypass observation, captures, observers, refusals, alias recording or conflict detection. Keep only derived equality data for this shortcut. Lexical prefix reuse ends at classification (128 plain paths of fewer than 1,024 code units and up to 32 components). Use direct URI projection only for absolute simple ASCII POSIX paths with unreserved segment characters, no repeated separators or dot segments and identical native encoding. Fall back on uncertainty. Never cache an error. Replace only after successful validation or bypass on mismatch or overflow. Discard all derived state before replay.
- Open: Storage and eviction below the ceilings, including earlier disposal.
- Basis: R-003, R-006, R-007, E-015, E-034, E-036, E-039, E-043
- Depends on: D-003
- Contract targets: `source_of_truth`, `state_data`, `policy`, `acceptance`, `durable_impact`, `unit_family`
- Rationale: Fresh equality permits bounded savings on wide trees without turning a prior access decision into evidence.

### D-005 — Sequential physical work and independent replay
- Concerns: `owner`, `order`, `policy`, `temporal`
- Lock: Keep corpus traversal and mandatory ledger replay sequential. Native owners may sample admitted ordinary file kinds synchronously and resolve plain alias-free files synchronously without overrides. Yield before plain file acquisition and at least every 32 inventory entries during asynchronous inventory acquisition. Synchronous byte reads require a fresh regular file size of 1 through 65,536 bytes and the ordinary route. Preserve existing late kind checks, refusal attribution and asynchronous fallback for other reads. Keep required operation order across yields and apply R-004 before further optional work. After settlement, retirement and assessment, revalidate from original routes through the sole ledger independent of all acquisition reuse. Preserve E-010 and E-011 including first fault and stack, collector details, retained changes and final rechecked state. Report only after replay.
- Open: Local I/O primitives and more frequent yields consistent with the work budget.
- Basis: R-004, R-005, E-007, E-008, E-009, E-010, E-011, E-012, E-041, E-042, E-047
- Depends on: D-001, D-002
- Contract targets: `owner`, `order`, `policy`, `temporal`, `acceptance`, `durable_impact`, `unit_family`
- Rationale: No original depends on successful delivery of a worker group.

### D-006 — Qualification boundary
- Concerns: `policy`, `negative_proof_fixture`
- Lock: Require the same candidate to satisfy R-001 through R-006. Keep comparison programs, injected denials, scheduling controls, counters, forced timestamps and fixture values confined to external validation. Never use their presence, paths or toggles to select production behavior. Compare semantics to the unoptimized revision, speed to the specified comparison arms. Limit host claims to actual evidence.
- Open: Test organization and external measurement tools.
- Basis: R-001, R-005, R-006, E-002, E-013, E-014, E-015, E-033, E-034
- Depends on: D-003, D-004, D-005
- Contract targets: `policy`, `negative_proof_fixture`, `acceptance`, `evidence`, `verification`, `unit_family`
- Rationale: A faster experimental comparator can share the defect being tested.

## Impact Register

### I-001 — Inspection boundaries
- Action: update
- Surface: docs/spec/architecture.md
- Required by: D-001, D-002, D-003, D-004, D-005
- Resulting authority: D-001, D-002, D-003, D-004, D-005
- Contract requirement: Specify the extraction lifecycle, ownership of pending operations, computation limits and retirement boundary. Distinguish extraction reuse from pre-SDK declaration lifetime and unchanged independent ledger responsibilities.

### I-002 — Dart scheduling and resolution
- Action: update
- Surface: lib/src/inspection/dart_adapter.dart, lib/src/inspection/dart_directives.dart, lib/src/inspection/dart_target_resolver.dart, lib/src/inspection/dart_packages.dart
- Required by: D-002, D-003, D-004
- Resulting authority: D-002, D-003, D-004
- Contract requirement: Establish bounded admission and ordered publication within context lifetime, sharing eligible operations and decode work in the resolver while keeping ownership, failures and settlement distinct.

### I-003 — Provider admission
- Action: update
- Surface: lib/src/inspection/dart_resources.dart
- Required by: D-003, D-004
- Resulting authority: D-003, D-004
- Contract requirement: Expose the admitted canonical result with its observation, isolate failure attribution and apply the fresh inventory and journal equality constraints at the recording boundary.

### I-004 — Native observation
- Action: update
- Surface: lib/src/inspection/corpus.dart, lib/src/inspection/observations.dart, lib/src/inspection/physical_paths.dart, lib/src/io/physical_paths.dart
- Required by: D-004, D-005
- Resulting authority: D-004, D-005
- Contract requirement: Keep lexical acceleration and synchronous operation eligibility within native owners, preserving all admission, identity and cancellation boundaries without importing Dart provider state into shared I/O.

### I-005 — Dart acquisition guidance
- Action: update
- Surface: docs/implementation/dart-check.md
- Required by: D-002, D-003, D-004
- Resulting authority: D-002, D-003, D-004
- Contract requirement: Explain how to distinguish coalesced live provenance work from separate reads and how ordered cell outcomes and serial fallback relate to context diagnostics. Reference the architectural limits at I-001.

### I-006 — Native acquisition guidance
- Action: update
- Surface: docs/implementation/filesystem-io.md
- Required by: D-003, D-004, D-005
- Resulting authority: D-003, D-004, D-005
- Contract requirement: Clarify the complete native observation interval, unchanged negative evidence obligations, lexical equivalence and independent revalidation. Reference the budget owner at I-001.

## Assurance Register

### A-001 — Large workload time
- Verifies: R-001, R-005, D-006/policy
- Claim: Both large layouts meet every large-run timing bound.
- Failure: A layout regresses or a phase moves outside the timer.
- Oracle: Apply R-005 from process launch through exit to each R-001 layout independently. Use 2,500 importing files with two distinct local edges each to 2,500 targets, evenly partitioning each half across half the directories. Rotate candidate, afmt and access order. Compare per-layout medians with the specified ceilings. Require A-003 for the candidate on each timed run. Require matching stdout and exit code on the stable comparison arms, with instrumentation isolated on stderr.
- Proxy risk: Summed overlapping timers, microbenchmarks or a pooled median hide lost work or regressions.
- Evidence constraints: Use matching SDK, hardware, fixture paths and build settings, fresh AOT processes without concurrent builds or tests. Preserve raw paired times, peak RSS and run order. Extend overlapping ranges before drawing conclusions. Identify comparator versions by E-049 (afmt) and the access checkpoint beside S-011 with its documented profile. Missing or non-equivalent comparators invalidate the comparison.
- Architecture seam: Public check process including retirement and replay.

### A-002 — Small workload time
- Verifies: R-005, D-006/policy
- Claim: Both controls stay inside their separate R-005 slowdown limits.
- Failure: A wide directory or unrelated package makes the candidate slower than the permitted margin.
- Oracle: Apply the A-001 process interval and R-005 pairing to access and candidate on 101 packages with 100 edges and on 1,000 files with 1,000 edges in twenty directories and 100 additional entries each in package and library roots. Compare each median independently, retaining A-003.
- Proxy risk: Large runs alone conceal work proportional to unrelated packages.
- Evidence constraints: Preserve both spreads and memory peaks on identical inputs, including all foreign probes.
- Architecture seam: Public process and independent fixture inventories.

### A-003 — Report compatibility
- Verifies: R-001, R-005, R-006, D-001/compatibility
- Claim: Stable invocations preserve all public output, interfaces and supplier attribution.
- Failure: An edge, coverage field, conflict, diagnostic or exit status changes despite matching totals.
- Oracle: Compare full stdout bytes, stderr and exit status on the same root to the unoptimized design revision for each workload and mixed valid, invalid, missing and conflicting inputs. Independently enumerate expected routes and graph endpoints, confirm replay status and compare exported APIs, configuration, schema and persistent formats with the same revision.
- Proxy risk: afmt and access may skip evidence. Aggregate counts admit wrong owners.
- Evidence constraints: Hold SDK, input paths and access fixed. Isolate timing instrumentation from product streams. Include overlapping suppliers, equal bytes on different aliases and independent surviving facts.
- Architecture seam: Existing CLI, public library and serialization boundaries.

### A-004 — Operation admission and lifetime
- Verifies: D-003/owner, D-003/state_data, D-003/temporal, I-002, I-003
- Claim: Only simultaneous compatible requests share one complete operation.
- Failure: A late request joins a running read or a failure leaks across owners.
- Oracle: Trace every request, individual qualification, group closure, native entry, callback, result and release. Submit equivalent pending requests and vary path, operation, owner, context and project separately. Require one native operation for each eligible pending equivalence class, distinct operations for mismatches, and fresh operations at reentry after closure, after success and after failure. Check each waiter's value, original cause and project against independently arranged native outcomes. Observe no pending entry at native entry or after drain.
- Proxy risk: Final output alone hides stale reuse, over-sharing and leaks.
- Evidence constraints: Cover canonical and existence operations, synchronous throws, denied then restored access and the reverse transition. Observe native work without forcing the serial override path.
- Architecture seam: Resolver admission and recording provider operation interval.

### A-005 — Current absence and access
- Verifies: R-002, R-003, D-003/policy, D-003/source_of_truth, I-003, I-006
- Claim: Absence is admitted only with all of E-001 during the current operation.
- Failure: A denied list, failed traversal or hidden nearer manifest allows an enclosing owner.
- Oracle: At source and target independently, after qualification revoke listing while search succeeds, hold through the existence operation and restore before replay. Reverse the permissions and independently place an inaccessible listed terminal last, inject late enumeration failure and test a truly absent readable control. Observe the actual full enumeration, traversal, terminal and refusal boundaries. Require the control alone to prove absence, failures to retain the native cause and affected lookup, no owner promotion, incomplete status and exit 2 on affected checks. Require later independent requests to reflect restored access.
- Proxy risk: Replay can miss a restored denial. First-entry success and equal stamps do not establish membership.
- Evidence constraints: Exercise grouped and serial paths with ordinary and equal metadata. Confirm actual capability changes on each claimed host. Separate real access evidence from injected enumeration faults.
- Architecture seam: Physical walk through publication of typed evidence and final report.

### A-006 — Original routes and independent packages
- Verifies: R-003, D-003/policy, D-004/policy, I-003, I-004
- Claim: Optimized endpoints and lexical transforms preserve original route semantics and foreign checks.
- Failure: An alias, URI rewrite or skipped child masks a bad prefix or merges unrelated identities.
- Oracle: Against the original physical walk and known native topology compare kind, canonical and observed URI, first failed prefix, hop order, refusal operation, package mapping and edge outcome for ordinary and dotted paths, escaped and Unicode names, platform separators, dangling, cyclic and retargeted aliases, unsupported kinds and unrelated roots. Observe each candidate's physical library and child validations. Exercise the nine E-015 mutations (late and transient manifest, late and transient inventory, transient child kind, transient config and pubspec text, transient permission and late config alias) and four access cases at both metadata settings, requiring reference outcomes and respectively 18, 98, 18 and 18 unresolved edges on those exact denial fixtures.
- Proxy risk: Canonical path equality cannot prove original-route identity or a foreign probe.
- Evidence constraints: Use actual filesystem routes and independently known changes. Include kind transitions between samples, access loss on a child and a separate changed supplier.
- Architecture seam: Provider journal, physical trace and dependency publication.

### A-007 — Bounded derived values
- Verifies: D-004/source_of_truth, D-004/state_data, D-004/policy, I-002, I-003, I-004
- Claim: Each D-004 reuse is equivalent to fresh computation and expires at its defined boundary.
- Failure: Changed bytes, reordered children, active capture or an earlier refusal produce a stale result.
- Oracle: For each transform compare the entire sequence to independent uncached computation. Observe fresh source reads and child validation, actual reuse, replacement, bypass, retained size and disposal throughout. Vary one equality component at a time, including equal-length edits under equal stamps, child kinds, path spellings, roles, project and observed identity. Require fresh computation on mismatch, identical facts on equal inputs, uninterrupted capture and no cross-lifetime hit. Exercise each bound below, at and above it.
- Proxy risk: Equal end reports can conceal skipped reads or excessive retained data.
- Evidence constraints: Include observers, failed parses, transient mutations restored before replay, disabled fast paths, cancellation and repeated invocations. Count live entries independently of final RSS.
- Architecture seam: Extraction inputs, provider capture and journal, classification and project retirement.

### A-008 — Publication and isolation
- Verifies: D-002/owner, D-002/order, D-002/state_data, I-002, I-003
- Claim: Per-cell effects agree with serial admission order under arbitrary completion order.
- Failure: A late provider failure reaches a different cell or a parse gap erases a completed operand.
- Oracle: Reverse completion of independent cells with distinguishable provider and resolution errors. Compare each published prefix of facts, unknowns, operands, coverage and failures with independently ordered serial expectations. Observe immediate project recording, exactly one publication per issued cell and release at drain. Interleave malformed units, conditional directives, parts, observers, overrides and context changes. Require serial barriers and original observer arguments.
- Proxy risk: Sorted reports can erase ordering mistakes before inspection.
- Evidence constraints: Exercise partial success before failure, equal offsets across cells and windows of 127, 128 and 129 cells. Check live staged counts at every issuance and settlement.
- Architecture seam: Adapter session, directive publication and provider error boundary.

### A-009 — Cancellation
- Verifies: R-004, D-002/temporal, D-005/temporal, I-002, I-004
- Claim: Delivered cancellation stops new optional operations without dropping started evidence.
- Failure: A queued request starts after delivery or a started part loses its result.
- Oracle: Deliver cancellation before work, between cells, with pending reads, during serial part ownership, during enumeration and at drain. Record every issuance, delivery, settlement, yield, retirement and replay through exit. Require D-002 and D-005 at each transition, no new optional starts after delivery, retained completed facts, incomplete coverage of interrupted work, cancellation diagnostic and mandatory independent replay.
- Proxy risk: Sending a signal does not prove delivery or bound work after delivery.
- Evidence constraints: Exercise actual signals and controlled delivery separately, including zero known files, overlapping candidates and failure during settlement.
- Architecture seam: Invocation runtime, adapter issuance and independent ledger.

### A-010 — Independent replay and fault order
- Verifies: R-004, D-005/owner, D-005/order
- Claim: Every original and old hop is attempted even when previous revalidation failed.
- Failure: A failed row or a changed alias hides an independent later change.
- Oracle: Enumerate originals and hops from independent acquisition evidence. Fail early and late reads, retarget an alias and modify a separate last file. Trace all replay attempts after retirement and assessment in original order. Require all independent changes, rechecked false on failure, all collected errors in order or first original fault with stack after exhaustion without a collector. Require successful replay to set rechecked true even when content changed.
- Proxy risk: A single incomplete status cannot distinguish truncated replay.
- Evidence constraints: Cover both collector modes, cancellation, stable controls and repeated suppliers. Observe every original without using candidate reuse as the oracle.
- Architecture seam: Inspection retirement, ledger and public input identity.

### A-011 — Physical operation boundaries
- Verifies: D-005/policy, D-005/temporal, I-004, I-006
- Claim: Native acceleration retains the operation and admission boundaries of E-041 and E-042.
- Failure: A synchronous shortcut skips a late check, blocks on a known nonregular input or starves delivery.
- Oracle: Observe the sequence of kind, route, resolution, stat, byte, entry and yield operations through success and injected failures on both acquisition and replay. Compare with D-005 eligibility and original refusal semantics. Include 0, 1, 65,536 and 65,537 bytes, aliases, overrides, unreadable and nonregular entries, kind changes and inventories around each yield boundary.
- Proxy risk: Timing cannot establish which work moved or disappeared.
- Evidence constraints: Check actual native admissions, error operation and retained evidence. Bound synchronous eligibility at sampling time, without promising atomicity against replacement.
- Architecture seam: Corpus and shared physical acquisition.

### A-012 — Authority and isolation
- Verifies: R-006, R-007, D-001/owner, D-001/dependency, D-006/negative_proof_fixture, I-001, I-005, I-006
- Claim: The existing layers remain authoritative and no experimental mechanism controls production.
- Failure: Shared I/O reaches the Dart resolver or a fixture flag enables a shortcut.
- Oracle: Inspect the resolved production dependency graph, shipped entry points and actual selection inputs against D-001 and D-006. Check that adversarial fixture names and experimental environment settings cannot change decisions. Compare guidance and executable ownership for every affected boundary, including unchanged preparation and ledger lifetimes.
- Proxy risk: A text search or agreement between copied references cannot establish dependency direction or independence.
- Evidence constraints: Follow transitive imports and dynamic inputs, check shipped behavior without the test harness and inspect each impacted document at its owning section.
- Architecture seam: Production library graph, entry points and authoritative documentation.

## Stop Conditions

### H-001 — Incompatible observation semantics
- Trigger: A required consumer depends on a separate native sample for each overlapping request or on visible interleaved cell publication.
- Invalidates: D-002, D-003, A-004, A-008
- Resolution requires: Reconcile the observation owner, timing and compatible sharing scope before proceeding.

### H-002 — Lost qualification boundary
- Trigger: The frozen comparison arms or workload definitions cannot be reproduced, or meeting both timing ceilings requires skipping mandatory evidence or changing the bounds.
- Invalidates: D-004, D-005, D-006, A-001, A-002
- Resolution requires: Reestablish equivalent comparators and a measured architecture covering all workloads and evidence obligations.

## Contract Interface

- Profile: `REFACTOR`
- Obligations: `SOURCE_OF_TRUTH_SINGULARITY`, `TEMPORAL_SURFACE_CLOSURE`, `NEGATIVE_PROOF_AND_FIXTURE_QUARANTINE`, `WORK_BUDGET_CLOSURE`
- ADR Impact: none
- Sources: S-001, S-002, S-003, S-004, S-005, S-006, S-007, S-008, S-009, S-010, S-011, S-012, S-013, S-014, S-015, S-016, S-017, S-018, S-019, S-020, S-021, S-022, S-023, S-024, S-025, S-026, S-027, S-028, S-029, S-030, S-031, S-032, S-033
- Requirements: R-001, R-002, R-003, R-004, R-005, R-006, R-007
- Commitments: D-001, D-002, D-003, D-004, D-005, D-006
- Assurance: A-001, A-002, A-003, A-004, A-005, A-006, A-007, A-008, A-009, A-010, A-011, A-012
- Impacts: I-001, I-002, I-003, I-004, I-005, I-006
- Stops: H-001, H-002

## Diagrams

None: D-002 and D-003 specify the two lifetimes and their exact ordering directly.

## Readiness Matrix

### Architecture Closure

| Concern | Status | Support refs |
| --- | --- | --- |
| owner | closed | D-001, D-002, D-003, D-005 |
| in_scope | closed | D-001 |
| out_of_scope | closed | D-001 |
| source_of_truth | closed | D-003, D-004 |
| compatibility | closed | D-001 |
| order | closed | D-002, D-005 |
| policy | closed | D-003, D-004, D-005, D-006 |
| dependency | closed | D-001 |
| state_data | closed | D-002, D-003, D-004 |
| migration_retirement | not_applicable | R-006, R-007, E-008 |
| temporal | closed | D-002, D-003, D-005 |
| atomicity | not_applicable | R-004, R-007, E-011 |
| negative_proof_fixture | closed | D-006 |
| recognition | not_applicable | R-006, R-007, E-003 |

### Gate Closure

| Gate | Status | Support refs |
| --- | --- | --- |
| Owner-Level Fix | pass | D-001, D-002, D-003, D-005, E-037, R-003, A-004, A-008, A-010, A-012 |
| Ownership | pass | D-001, D-002, D-003, D-005, A-004, A-008, A-010, A-012 |
| Source-Of-Truth Singularity | pass | D-003, D-004, A-005, A-007 |
| Source-Truth Minimality | pass | D-003, D-004, E-039, A-005, A-007 |
| Boundary-Owned Policy | pass | D-003, D-004, D-005, D-006, A-001, A-002, A-005, A-006, A-007, A-011 |
| Dependency Direction | pass | D-001, A-012 |
| Outcome-Proof Fit | pass | A-001, A-002, A-003, A-004, A-005, A-006, A-007, A-008, A-009, A-010, A-011, A-012 |
| Verification | pass | A-001, A-002, A-003, A-004, A-005, A-006, A-007, A-008, A-009, A-010, A-011, A-012 |
| Future Pressure | pass | P-001, P-002, P-003, A-001, A-002, A-009 |
| Handoff Consumability | pass | CONTRACT, H-001, H-002, A-012 |
| Negative Proof And Fixture Quarantine | pass | D-006, A-012 |
| State/Data Ownership | pass | D-002, D-003, D-004, A-004, A-007, A-008 |
| Sequenced Migration And Retirement | not_applicable | R-006, R-007, E-008 |
| Temporal Surface Closure | pass | D-002, D-003, D-005, A-004, A-009, A-011 |
| All-Or-Nothing Failure Boundary | not_applicable | R-004, R-007, E-011 |
| Bounded Recognition Scope | not_applicable | R-006, R-007, E-003 |

## Open Blockers

None
