---
schema: architecture-design/v5
date: 2026-12-22
commit: 208b21af09191780e1e110d426f9a87cab2b31a2
branch: main
disposition: READY_FOR_CONTRACT
outcome: R-001
---

# Design: Language-neutral core and shared dependency acquisition

## Basis

### Sources

| ID | Kind | Locator | Use |
| --- | --- | --- | --- |
| S-001 | user | user request | Language independence, reuse, speed, design confirmation and latest final-only benchmark cadence |
| S-004 | repository | `AGENTS.md` | Contribution constraints |
| S-005 | repository | `architecture.yaml` | Production boundaries |
| S-006 | repository | `docs/adr/README.md` | Decision lifecycle |
| S-007 | repository | `docs/adr/ADR-0002-recheck-original-inputs.md` | Route identity |
| S-008 | repository | `docs/adr/ADR-0003-bound-dart-acquisition.md` | Ordering |
| S-009 | repository | `docs/adr/ADR-0005-separate-acquisition-and-assessment.md` | Qualification |
| S-010 | repository | `docs/adr/ADR-0006-prove-package-origin.md` | Origin |
| S-011 | repository | `docs/adr/ADR-0010-compose-private-inspection-bindings.md` | Composition |
| S-012 | repository | `contracts/json/public-contract.md` | Query behavior |
| S-013 | repository | `contracts/json/policy.schema.json` | Policy dialect |
| S-014 | repository | `contracts/json/public-result.schema.json` | Output dialect |
| S-015 | repository | `tool/validation/generate_policy_path_pattern.dart` | Schema projection |
| S-016 | repository | `tool/validation/generate_contracts.dart` | Publication |
| S-017 | repository | `lib/src/core/plan/project_format.dart` | Name and selector admission |
| S-018 | repository | `lib/src/core/plan/plan.dart` | Format dispatch |
| S-019 | repository | `lib/src/policy_loading/policy_schema.dart` | Selector validation |
| S-020 | repository | `lib/src/core/assessment/project_evidence.dart` | Evidence model |
| S-021 | repository | `lib/src/core/assessment/assessment.dart` | Assessment order |
| S-022 | repository | `lib/src/core/assessment/code_file_dependencies.dart` | File graph |
| S-023 | repository | `lib/src/core/assessment/code_dependency_cycles.dart` | Module graph |
| S-024 | repository | `lib/src/core/assessment/placement.dart` | Name reasoning |
| S-025 | repository | `lib/src/inspection/inspection.dart` | Session control |
| S-026 | repository | `lib/src/adapters/dart/dart_adapter.dart` | Admission and scheduling |
| S-027 | repository | `lib/src/adapters/dart/directives.dart` | Source operands |
| S-028 | repository | `lib/src/adapters/dart/target_resolver.dart` | Resolution and shared reads |
| S-029 | repository | `lib/src/adapters/dart/provenance.dart` | Origin model |
| S-030 | repository | `lib/src/adapters/dart/provenance_inputs.dart` | Immediate and suspended work |
| S-031 | repository | `lib/src/adapters/dart/resources.dart` | Derived data |
| S-032 | repository | `lib/src/adapters/dart/runtime.dart` | Preparation |
| S-033 | repository | `lib/src/adapters/dart/declarations.dart` | Demand and aggregation |
| S-034 | repository | `lib/src/adapters/dart/include_trace.dart` | Configuration paths |
| S-035 | repository | `lib/src/adapters/dart/diagnostic_uri.dart` | Safe display |
| S-036 | repository | `lib/src/adapters/dart/project_format.dart` | Dart vocabulary |
| S-037 | repository | `test/inspection/adapter_boundary_test.dart` | Private composition control |
| S-038 | repository | `test/dart_inspection_test.dart` | Ordered report control |
| S-039 | repository | `lib/src/core/assessment/report.dart` | Wire projection |
| S-040 | repository | `lib/src/inspection/inspection_adapter_binding.dart` | Invocation boundary |
| S-041 | repository | `lib/src/policy_loading/policy_admission.dart` | Policy compilation |
| S-042 | repository | `lib/src/cli/invocation.dart` | Query entry |
| S-043 | repository | `test/contracts/generation_test.dart` | Derivative consumers |
| S-044 | repository | `test/contracts/json_schema_test.dart` | Schema parity |
| S-045 | repository | `lib/src/policy_loading/dependency_rule_admission.dart` | Path admission |
| S-046 | repository | `lib/src/observations/physical_paths.dart` | Native projection |
| S-047 | repository | `lib/src/core/plan/policy_definition.dart` | Structural settings |
| S-048 | other | `/private/tmp/archway-q.grFHjJ/mod.dart` | Isolated queue comparison, design evidence only |
| S-049 | other | `/private/tmp/archway-q.grFHjJ/mod.log` | Paired raw samples for the design comparison |

### Source Coverage

| Kind | Sources or none |
| --- | --- |
| prior_design | none |
| research | none |
| plan | none |
| user | S-001 |
| repository | S-004, S-005, S-006, S-007, S-008, S-009, S-010, S-011, S-012, S-013, S-014, S-015, S-016, S-017, S-018, S-019, S-020, S-021, S-022, S-023, S-024, S-025, S-026, S-027, S-028, S-029, S-030, S-031, S-032, S-033, S-034, S-035, S-036, S-037, S-038, S-039, S-040, S-041, S-042, S-043, S-044, S-045, S-046, S-047 |
| other | S-048, S-049 |

### Evidence

| ID | Source | Locator | Observed fact |
| --- | --- | --- | --- |
| E-001 | S-004 | `lines 19-23` | Root grants and decisions govern owner changes. Shared bases currently require a second implementation. |
| E-002 | S-005 | `lines 37-93` | Assessment can use Plan. Inspection can use Assessment and Observations. Dart can use all four. |
| E-003 | S-005 | `lines 195-215` | Async, isolate and collection imports have file exceptions. |
| E-004 | S-006 | `lines 11-28` | Changed decisions require a successor and reciprocal catalog history. |
| E-005 | S-007 | `lines 21-22` | Every original route and link remains subject to verification. |
| E-006 | S-008 | `lines 15-31` | Lazy access can observe new targets. Publication follows admission and issued work settles before retirement. |
| E-007 | S-009 | `lines 22-33` | Independent inventory permits incomplete coverage alongside violations. |
| E-008 | S-010 | `lines 21-32` | Physical location alone cannot prove origin. |
| E-009 | S-011 | `lines 24-38` | Private binding composition freezes admissions before acquisition and detaches sessions before cleanup. |
| E-010 | S-012 | `lines 64-73` | Active namespaces, error precedence and URI heads govern queries and examples. |
| E-011 | S-013 | `lines 6-9` | The policy version is four. |
| E-012 | S-013 | `lines 363-365` | Strict libraries is a public structure option. |
| E-013 | S-014 | `lines 19-21` | Result schema version is six. |
| E-014 | S-014 | `lines 2164-2214` | Dependency output constrains relation labels and branch representation. |
| E-015 | S-015 | `lines 3-4` | The generator targets a file under Plan. |
| E-016 | S-015 | `lines 40-52` | Direct shape and selector syntax share a generated output. |
| E-017 | S-016 | `lines 260-264` | Contract generation publishes the policy derivative. |
| E-018 | S-017 | `lines 7-54` | The finite name alphabet is immutable and case closed. |
| E-019 | S-017 | `lines 126-163` | Selector patterns and named URI head comparisons are implemented by the format. |
| E-020 | S-018 | `lines 143-145` | The strict flag depends on the project format. |
| E-021 | S-018 | `lines 896-905` | Plan dispatches selectors by namespace. |
| E-022 | S-019 | `lines 320-334` | Shape tags dispatch selector validation through the vocabulary. |
| E-023 | S-020 | `lines 347-385` | A fixed enum determines which relations lose branch numbers. |
| E-024 | S-020 | `lines 493-545` | Staged cells transfer original operands. Admissions retain a separate list of nonmembers. |
| E-025 | S-020 | `lines 645-705` | Conflict handling owns SDK and analyzer hints and indexes positive memberships. |
| E-026 | S-021 | `lines 1905-1945` | Self checks precede hard-coded library diagnostics. |
| E-027 | S-021 | `lines 1957-2020` | Local and named targets enter directive assessment before direct rules. |
| E-028 | S-021 | `lines 2334-2390` | Repeated observations reconcile by position and branch with coverage evidence. |
| E-029 | S-022 | `lines 50-52` | The reverse part relation bypasses local file edges. |
| E-030 | S-022 | `lines 81-86` | Named edges have the same exception. |
| E-031 | S-023 | `lines 20-26` | Module cycles filter the reverse relation directly. |
| E-032 | S-024 | `lines 795-812` | Placement enumerates possible final name units to bound folded suffixes. |
| E-033 | S-025 | `lines 256-272` | Inspection assembles per-project requests including strictness and selected evidence. |
| E-034 | S-026 | `lines 220-258` | The adapter tests demand, constructs cells and computes an inventory complement per context. |
| E-035 | S-026 | `lines 295-343` | Folder dispatch preserves zones and limits priority bypass by age. |
| E-036 | S-026 | `lines 366-425` | Pending work drains on context exit, serial boundaries and cancellation. |
| E-037 | S-026 | `lines 445-525` | Settlement clears parsed state. Prefix publication shifts a list and serial collection writes directly. |
| E-038 | S-026 | `lines 543-566` | On operational failure, earlier facts distinguish partial from failed work. |
| E-039 | S-027 | `lines 414-499` | Both publication paths append the same fact to the project or staged list and record its locus. |
| E-040 | S-027 | `lines 502-534` | The supplier assigns branch ordinals and conditionally checks canonical spelling. |
| E-041 | S-027 | `lines 724-772` | Batches issue up to 24 operands and settle before ordered callbacks. |
| E-042 | S-028 | `lines 143-167` | Successful origin proofs produce adapter-specific targets. |
| E-043 | S-028 | `lines 594-629` | Concurrent callers join by context identity, path and owner until native entry. |
| E-044 | S-029 | `lines 76-121` | Three origin outcomes carry optional details. Unresolved causes are ordered by unique key. |
| E-045 | S-029 | `lines 178-198` | Entry paths are projected only for requested keys and carry separate failure reasons. |
| E-046 | S-030 | `lines 242-348` | Immediate and suspended continuations share guarded release and distinguish cancellation. |
| E-047 | S-031 | `lines 229-299` | Two byte caches compare fresh input and evict by entry and byte limits. |
| E-048 | S-031 | `lines 315-363` | Inventories and ordinary recording shortcuts have separate limits and equality checks. |
| E-049 | S-031 | `lines 404-414` | Extraction owns temporary derivations until final cleanup. |
| E-050 | S-031 | `lines 773-784` | Capture and alias recording bypass the shortcut. |
| E-051 | S-032 | `lines 28-48` | Preparation retains inputs even on failure and replays before rethrow. |
| E-052 | S-033 | `lines 25-68` | Ordered work combines selected and structural roots with main evidence demands. |
| E-053 | S-033 | `lines 176-229` | Freezing groups occurrences and references the primary collections from the main view. |
| E-054 | S-034 | `lines 33-105` | Entry-local paths use native edge order and distinguish cycle departure. |
| E-055 | S-035 | `lines 1-29` | Diagnostic rendering filters schemes and strips sensitive components. |
| E-056 | S-036 | `lines 4-30` | Dart supplies its sections, file suffix, namespaces and capability. |
| E-057 | S-037 | `lines 564-598` | Mixed private checks exercise disabled strict requests alongside a Dart finding. |
| E-058 | S-038 | `lines 107-142` | A refill case retains edges across a syntax error. |
| E-059 | S-039 | `lines 129-145` | The report exposes the relation label and branch. |
| E-060 | S-040 | `lines 7-23` | Bindings supply a shared immutable format projection. |
| E-061 | S-041 | `lines 317-329` | Policy admission currently copies strictness into structural configuration. |
| E-062 | S-042 | `lines 189-201` | Query admission checks selector and specifier through the format. |
| E-063 | S-043 | `lines 144-151` | Generation tests address the current derived path. |
| E-064 | S-044 | `lines 103-113` | Schema parity reads the generated output. |
| E-065 | S-045 | `lines 170-180` | Direct rules also consume the generated path pattern. |
| E-066 | S-046 | `lines 63-67` | Relative projection rejects outside targets and uses forward separators. |
| E-067 | S-047 | `lines 257-263` | Strict libraries is stored alongside shared structural switches. |
| E-068 | S-005 | `lines 357-402` | Shared components cannot reach adapters except at CLI composition. Adapters cannot reach the assessment engine or policy loader. |
| E-069 | S-031 | `lines 19-54` | The provider checks observed kind and derives canonical endpoints from completed observations. |
| E-070 | S-021 | `lines 1817-1853` | Surviving evidence feeds one graph for both required dependencies and reachability. |
| E-071 | S-021 | `lines 1869-1891` | Every surviving non-named fact enters local assessment, including unresolved targets. |
| E-072 | S-048 | `lines 1-32` | The prototype uses ListQueue with addLast and removeFirst, reads settlement on the pending item and publishes directly. The control shifts a list at index zero. All items are ready. |
| E-073 | S-048 | `lines 33-54` | Each sample runs 10,000 windows with a checksum. Order alternates for 34 pairs at widths 1, 8 and 128. The first three pairs are discarded. |
| E-074 | S-049 | `lines 1-6` | Taking the middle of each 31-value raw array in sorted order gives list versus queue medians in microseconds of 30,844 versus 30,702 at width 1, 31,868 versus 31,830 at 8 and 297,412 versus 45,457 at 128. The separate printed index-five values are not medians. |

### Requirements

| ID | Kind | Statement | Basis | Open shape |
| --- | --- | --- | --- | --- |
| R-001 | outcome | A private supplier of a different language can participate in the same inspection without editing Plan or Assessment within the supported evidence model. | S-001, E-009, E-023 | Supplier names and packaging |
| R-002 | user_decision | Remove all knowledge of Dart as an inspected language from both core modules, including generated data and diagnostics. Retain Dart as the implementation language. | S-001, E-015, E-025, E-026 | Identifiers and file layout |
| R-003 | user_decision | Share every separable acquisition mechanism now, including bounded parallel execution. Change ownership rules and decisions where required. | S-001, E-001, E-006 | Local decomposition and names |
| R-004 | user_decision | Preserve execution speed on each affected workload. | S-001, E-037, E-058 | Measurement tooling and sample sizes |
| R-005 | constraint | Preserve the public CLI, policy v4, result v6 and existing Dart behavior including diagnostic details and order. | S-001, E-009, E-010, E-011, E-012, E-013, E-014, E-027 | Private representations |
| R-006 | repository_rule | Preserve independent inventory, evidence qualification, original input verification, proven origin and session isolation. | E-005, E-007, E-008, E-009 | Local storage |
| R-007 | exclusion | No public language addition, dynamic plugin API, new grammar engine or change to native resolution. | S-001, E-008, E-009, E-018, E-032 | Private controls |
| R-008 | repository_rule | Keep decision history and grants consistent with the moved authorities. | E-001, E-002, E-003, E-004 | File names within owners |
| R-009 | user_decision | Record the measured FIFO approach for shared execution. | S-001, E-037, E-072, E-073, E-074 | Local type names |
| R-010 | user_decision | Keep independently failing checks separately assessable. | S-001 | Test organization |

## Future Pressures

| ID | Pressure | Basis | Treatment | Closure refs | Accepted cost or risk |
| --- | --- | --- | --- | --- | --- |
| P-001 | Different languages reuse a label with opposite graph semantics. | R-001, E-029 | absorbed | D-003 | Format authors must supply consistent properties. |
| P-002 | A public language needs new labels or unbounded package names. | E-014, E-032, R-007 | deferred | D-001, D-002 | Requires separate compatibility and placement reasoning. |
| P-003 | Slow early operands hold later work in memory. | E-036, E-041 | absorbed | D-006, D-007 | Ordered output can wait behind one slow operation. |
| P-004 | Aliases or changing inputs make reuse unsound. | E-005, E-050 | absorbed | D-009 | Fresh physical reads remain necessary. |

## Decision Register

### D-001 — Ownership and scope
- Concerns: `form`, `owner`, `in_scope`, `out_of_scope`, `dependency`, `compatibility`, `negative_proof_fixture`
- Lock: Refactor the existing private binding boundary. CLI composes once. Policy Loading and Inspection consume the same immutable formats. Plan and Assessment use detached language-neutral data only. Inspection coordinates acquisition and uses Observations for physical evidence. Adapters depend on these shared owners through narrow exports. No reverse import or native handle in core. Keep analyzer contexts, parsing, lazy access, version checks, SDK and Flutter selection, Pub and Git joins, package configuration, YAML interpretation, part ownership and native failure classification in Dart. Enforce R-005 and R-007 without user migration. Alternate bindings and their expected results stay in private test composition. Public loading rejects unknown adapters before acquisition.
- Open: Internal paths, test inputs and supplier names.
- Basis: R-001, R-002, R-003, R-005, R-007, R-008, E-002, E-009, E-057, E-060, E-068
- Depends on: none
- Contract targets: `classification`, `owner`, `scope`, `dependency`, `compatibility`, `negative_proof_fixture`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: A shared owner can serve independent suppliers without exposing compiler lifetimes to policy queries.

### D-002 — Vocabulary and admission
- Concerns: `source_of_truth`, `policy`, `recognition`
- Lock: Keep the public schema authoritative for policy spelling. Generate common shapes and selector roles for Policy Loading and both use and package selector patterns for the Dart format. Reject unsupported schema projection forms at generation. No generated dialect in Plan. Each format supplies suffixes, manifest, section roles, finite case-closed name alphabet, namespaces and explicit specifier comparison mode. Preserve the enumerable domain used by placement. Dispatch only by active namespace for queries, examples and dependency rules. Apply the Dart URI comparison in E-010 only where selected. Preserve original literals. Policy Loading compiles strict_libraries only for declaring formats into a detached active option on the project request. Absence or false disables it. No format check opens a supplier.
- Open: Names of option values and generated files.
- Basis: R-002, R-005, E-010, E-015, E-016, E-017, E-018, E-019, E-020, E-021, E-022, E-032, E-033, E-056, E-061, E-062, E-067
- Depends on: D-001
- Contract targets: `source_of_truth`, `policy`, `recognition`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: The same compiled format serves planned paths and inspections. Enumerating characters is necessary for suffix proofs.

### D-003 — Relation semantics and findings
- Concerns: `source_of_truth`, `policy`, `order`
- Lock: The adapter supplies immutable relation values with nonempty wire label and graph participation, compared by both fields within project evidence. Keep one meaning per label per format without a runtime registry. Supply branch separately. Dart emits import and export with zero-based branch and both part directions with null. Among Dart relations only part_of skips file and module cycles and the shared graph for required dependencies and local and named reachability. Keep direct checks independent. For the active option Dart supplies a constant finding template with the existing code, message and pointer for either part direction or a noncanonical URI. Otherwise supply none. Pass conflict recovery text through the binding. Assessment routes every surviving fact through the named or local boundary as in E-071, including unresolved facts even without a permission pair, applies self checks then the supplied template before direct rules and ordinary permission findings, and never reinterprets labels. Preserve repeated-slot and witness ordering including null as zero for comparison. Report emits the original label and branch where the schema calls for them.
- Open: Constant identifiers and internal value encoding.
- Basis: R-001, R-002, R-005, E-023, E-025, E-026, E-027, E-028, E-029, E-030, E-031, E-040, E-059, E-070, E-071
- Depends on: D-002
- Contract targets: `source_of_truth`, `policy`, `order`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: Graph eligibility and direct accountability differ. Formatting after assessment would lose qualification and order.

### D-004 — Evidence publication
- Concerns: `owner`, `state_data`, `atomicity`
- Lock: Assessment owns the source and context identity, coverage, typed diagnostic registration, and joint recording of a fact and its original locus. Build admissions from positive members in order and eliminate the unused complement. Publish a context only after its descriptor, inventory and resource checks succeed. Retain the existing collision quarantine and membership validation. Bind recording to the original cell or its private stage. Resolve fallible operand work and attribution before the synchronous append, with no callback between fact and attribution. Track operands only for repeated cells. Transfer settled lists and original fact references once in admission order. Serial work writes directly. Keep earlier commits on later failure. Unattempted stays distinct from complete, incomplete analysis can be partial without an edge, and operational failure uses E-038. Preserve unknowns separately from tool errors. Consume repeated evidence once at final assessment and release staging state after publication.
- Open: Buffer layout and names for recording operations.
- Basis: R-003, R-006, E-007, E-024, E-025, E-028, E-034, E-037, E-038, E-039
- Depends on: D-003
- Contract targets: `owner`, `state_data`, `atomicity`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: Two separate caller writes can disagree. Removing the complement saves one full inventory scan per context.

### D-005 — Declarations and endpoints
- Concerns: `owner`, `state_data`
- Lock: Assessment combines declaration demand once per requesting project in selected order followed by missing structural, presence and name roots. Skip empty demand. Adapters resolve native files and path demands in source order. Freeze the completed occurrences once by root, section and name, preserving duplicates and separate completeness flags. Main presence borrows primary collections for the requested sections. Keep independent refusals on cancellation and discard native text before yielding. Use shared successful local and named targets directly. Keep no attempt distinct from unresolved. For requested keys only, suppliers establish the namespace and physical endpoint, Observations projects the relative path, Assessment distinguishes outside namespace from nonportable file through Plan validation. Preserve base identity on entry failure. Retain detached facts through assessment only.
- Open: Transient index representation.
- Basis: R-003, R-006, E-033, E-042, E-045, E-052, E-053, E-066
- Depends on: D-004
- Contract targets: `owner`, `state_data`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: One demand and index prevent repeated reads and divergent completeness decisions.

### D-006 — Ordered file concurrency
- Concerns: `owner`, `temporal`, `order`
- Lock: Inspection owns a bounded FIFO window per project acquisition. Dart keeps capacity 128 and controls eligibility in the original context. Admit issued work synchronously and publish settled results through the acquisition owner. Require constant-time head removal. At capacity wait for the oldest then release the settled prefix before parsing more. Drain fully before serial collection, at context end and on every exit including cancellation before restoring the failure sink or retiring. Yield once after each nonempty drain. Keep parsing and issued work in their cell zone. Stop new issuance on observed cancellation, retain issued errors with their cell, release parsed state on settlement and publish once. Preserve E-009 across projects.
- Open: Local representation and identifiers may vary within the execution and work bounds.
- Basis: R-003, R-004, R-006, E-006, E-009, E-036, E-037, E-058, R-009, E-072, E-073, E-074
- Depends on: D-004
- Contract targets: `owner`, `temporal`, `order`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: The recommended implementation uses `ListQueue` from `dart:collection`. Append the original pending item with `addLast`, inspect `first.settlement` and publish the item returned by `removeFirst` directly. This avoids shifting up to 127 references on each removal. E-072 through E-074 compare ready windows only, excluding parsing and I/O. A-021 remains independent of this microbenchmark.

### D-007 — Operand batches and read scheduling
- Concerns: `temporal`, `state_data`
- Lock: Inspection supplies separate ordered batches, ranked reads and in-flight sharing. Dart chooses the lazy iterator and barriers. For Dart issue up to 24 operands per batch in source order, check cancellation before and after advancing, always settle issued work, then invoke publications in order. Cancellation leaves incomplete work. Rethrow other errors with their stack at their slot and retain the published prefix. Dispatch one queued folder read per timer turn in the issuing zone, lowest position first with stable ties until the oldest has waited 64 turns, then serve it. Keep priority state per project. Share only pending reads of the same operation by context identity, path and proof owner. Remove the key and empty context bucket before cancellation check and native entry so synchronous reentry or retry starts fresh. Preserve immediate results without suspension and release guarded resources once on success or failure. No pending work survives drain.
- Open: Queue representation and scheduling method names.
- Basis: R-003, R-004, R-006, E-035, E-041, E-043, E-046
- Depends on: D-006
- Contract targets: `temporal`, `state_data`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: Each order serves a different purpose. A single global queue cannot preserve all three.

### D-008 — Proof and diagnostic mechanisms
- Concerns: `owner`, `state_data`, `policy`
- Lock: Inspection owns per-attempt proven, inapplicable and unresolved outcomes. Keep inapplicability distinct from missing evidence. Deduplicate unresolved causes by supplier key in sorted order. Dart owns applicable sources, precedence, keys and recovery text. Apply location rules after proof. Keep independent known edges on failure. Share the entry-local configuration trace, preserving caller and ordinal, unresolved edges, anchors and read failures. Query shortest paths in native tie order and cycles through the specified departure without further I/O. Release trace data after the entry. Observations filters diagnostic URIs by the supplied schemes and preserves only scheme, host, port and path without credentials, query or fragment, rejecting malformed, control-containing or oversized input above 4096 code units with the existing safe fallback.
- Open: Cause value layout and graph storage.
- Basis: R-002, R-003, R-006, E-008, E-044, E-054, E-055
- Depends on: D-005
- Contract targets: `owner`, `state_data`, `policy`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: The same proof mechanics serve multiple origins without standardizing which metadata proves each one.

### D-009 — Observation reuse
- Concerns: `state_data`, `temporal`
- Lock: Observations owns canonical endpoint and kind checks, capture, replay and bounded derivations. Capture actual preparation inputs before journal deduplication through success or failure. The invocation-local binding retains that capture and outcome, replays into each later project before returning or rethrowing and releases both at invocation end. Keep alias and capture bypasses. During extraction only, compare fresh bytes against private copies by native path before reusing hashes. Keep Dart selection thresholds from E-047 and separate oldest-evicted limits of 64 entries and 4 MiB for ordinary data, 32 and 128 KiB for manifests. Retain at most 128 inventories and 8192 children with full ordered equality and 128 ordinary observation shortcuts with matching project, role, kind, observed URI, canonical URI and digest at the same native key. Skip oversized candidates. Reject nested activation without changing active state and clear in final cleanup. Preserve every route and hop for final replay.
- Open: Data structures within existing limits.
- Basis: R-003, R-004, R-006, E-005, E-047, E-048, E-049, E-050, E-051, E-069
- Depends on: D-007
- Contract targets: `state_data`, `temporal`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: Avoiding repeated derivation is safe only after the physical observation. A cache of answers would hide input mutations.

### D-010 — Cutover and speed
- Concerns: `migration_retirement`, `order`
- Lock: Establish the common contracts and generated destinations before switching producers and consumers together. Include private bindings and contract generation consumers. Retire old models, generated paths, native queue copies and redundant registration paths in that same compatible change once all consumers use their replacements. Keep one live path per operation. Preserve the synchronous fast path, existing bounds and one native acquisition per issued request subject to D-007. S-001’s latest user decision requires one FINAL_ONLY timing and peak-memory benchmark campaign on the final integrated result against the recorded base under R-004; no per-unit benchmarks. This contract-specific cadence overrides ADR-0011’s per-change measurement cadence while retaining its other constraints. Functional correctness, compatibility, architecture and operation-count proofs remain per unit. Keep timing and peak-memory verdicts pending until the final campaign; reject regressions per workload and repeat inconclusive measurements within that campaign. Require a separate verdict per assurance family even when inputs are shared.
- Open: Change grouping, instrumentation and local names.
- Basis: R-004, R-005, R-008, R-010, E-003, E-004, E-017, E-037, E-063, E-064, E-065
- Depends on: D-002, D-003, D-004, D-005, D-006, D-007, D-008, D-009
- Contract targets: `migration_retirement`, `order`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: A parallel legacy route would duplicate policy and could hide accounting errors or extra work.

## Impact Register

### I-001 — Module policy
- Action: update
- Surface: architecture.yaml
- Required by: D-001, D-006, D-007, D-009
- Resulting authority: D-001, D-006, D-007, D-009
- Contract requirement: Grant the adapter access to shared acquisition entry points. Scope collection and async grants to scheduling and typed data to digest handling, reconcile file exceptions, examples and ownership, and remove obsolete grants. Keep compiler dependencies private.

### I-002 — Contribution rule
- Action: update
- Surface: AGENTS.md working rules
- Required by: D-001
- Resulting authority: D-001
- Contract requirement: Allow maintainers to extract demonstrated shared mechanisms under D-001 before a second supplier ships. Retain the restriction on speculative registries and embedding APIs. Point to the successor decision and verify actual dependency paths on owner changes.

### I-003 — Execution and evidence decision
- Action: supersede
- Surface: ADR-0003, ADR-0005, ADR-0006, ADR-0010 and docs/adr/README.md
- Required by: D-001, D-003, D-004, D-006, D-007, D-008, D-009
- Resulting authority: D-001, D-003, D-004, D-006, D-007, D-008, D-009
- Contract requirement: In one new accepted decision supersede ADR-0003, supersede ADR-0005, supersede ADR-0006 and supersede ADR-0010. Record D-001, D-003, D-004, D-006, D-007, D-008 and D-009 as the resulting allocation of responsibilities. Carry forward all existing constraints on ordering, origin proof, independent assessment, composition, preparation, recovery and cleanup. Link each predecessor reciprocally, list the successor once, and keep owner paths and enforcement references current.

### I-004 — Dialect projection
- Action: update
- Surface: tool/validation/generate_policy_path_pattern.dart and tool/validation/generate_contracts.dart policy derivatives
- Required by: D-002, D-010
- Resulting authority: D-002, D-010
- Contract requirement: Generate the D-002 projections from the same policy schema, publish them to Policy Loading and Dart, remove the former core derivative and migrate generation and parity consumers including E-063 through E-065.

### I-005 — Neutral production contract
- Action: update
- Surface: lib/src/core/plan/, lib/src/core/assessment/ and lib/src/policy_loading/
- Required by: D-002, D-003, D-004, D-005, D-010
- Resulting authority: D-002, D-003, D-004, D-005, D-010
- Contract requirement: Transfer the D-002 through D-005 contracts to their production owners. Migrate all plan, validation, placement, reporting, graph and fixture consumers under D-010. Remove language-specific defaults, comments, messages and conditional logic from core.

### I-006 — Shared execution and supplier
- Action: update
- Surface: lib/src/inspection/, lib/src/observations/ and lib/src/adapters/dart/
- Required by: D-001, D-004, D-005, D-006, D-007, D-008, D-009, D-010
- Resulting authority: D-001, D-004, D-005, D-006, D-007, D-008, D-009, D-010
- Contract requirement: Expose D-004 and D-005 to suppliers and relocate D-006 through D-009 to their shared owners. Convert the shipped supplier and all private call sites under D-010, retaining only native choices at integration.

## Assurance Register

### A-001 — Dependency direction
- Verifies: R-008, D-001/dependency, I-001
- Claim: Shared owners remain independent of native suppliers.
- Failure: A transitive path reaches the analyzer.
- Oracle: Inspect actual grants and imports against E-068. Require access to shared operations from adapters and rejection of each prohibited reverse path.
- Proxy risk: Directory names alone hide indirect calls.
- Evidence constraints: Inspect actual use and attempted unauthorized edges including analyzer and native resources.
- Architecture seam: Private binding and module boundary

### A-002 — Composition isolation
- Verifies: R-001, R-005, R-007, D-001/negative_proof_fixture, D-001/compatibility
- Claim: Test formats cannot expand public support.
- Failure: A fixture leaks through public composition.
- Oracle: Submit an alternate ID at source and installed public entry points. Require invalid policy before opening and no test supplier in either distribution.
- Proxy risk: Private success misses accidental registration.
- Evidence constraints: Use private-only identities and inspect the actual public dispatch and contents.
- Architecture seam: CLI composition

### A-003 — Selector admission
- Verifies: D-002/policy
- Claim: Selectors must use the active namespace.
- Failure: An inactive namespace or unrelated dialect accepts a selector.
- Oracle: With disjoint formats, compare use and package selectors in queries and direct rules to independently enumerated legal names. Disable each namespace in turn and require rejection.
- Proxy risk: Single-format coverage misses cross-admission.
- Evidence constraints: Vary target-file presence, case and near misses.
- Architecture seam: Policy vocabulary

### A-004 — Cycle participation
- Verifies: R-001, R-002, D-003/source_of_truth, D-003/policy
- Claim: Cycle detection follows the supplied meaning.
- Failure: Reverse links create spurious cycles or an unrelated label suppresses one.
- Oracle: Use a private forward relation named part_of and a differently named reverse relation with null branch. Make each the sole closing edge. Compare same-owner file cycles and cross-owner module cycles separately to hand-drawn graphs including Dart part pairs.
- Proxy risk: A Dart-only graph permits hard-coded names.
- Evidence constraints: Vary flags independently of spelling and branch.
- Architecture seam: Qualified relation boundary

### A-005 — Finding order
- Verifies: R-005, D-003/order
- Claim: Language findings follow qualification at their original position.
- Failure: A language finding moves behind a direct denial.
- Oracle: Force simultaneous self, language and forbidden findings locally and language, direct and ordinary findings on a named target. Compare each applicable insertion sequence to D-003 and final report order to the base.
- Proxy risk: Sorted reports conceal admission order.
- Evidence constraints: Derive expected events from hand-authored inputs, including both branch types and inactive settings.
- Architecture seam: Assessment and report

### A-006 — Context admission
- Verifies: D-004/atomicity
- Claim: Only intact contexts become candidates.
- Failure: Partial inventory leaks a member after a listing failure.
- Oracle: Fault descriptor, listing and membership acquisition separately. Watch every admission and require zero members from the failed attempt with all independent successes preserved.
- Proxy risk: Final counts hide temporary exposure.
- Evidence constraints: Interleave valid and failing contexts in both orders.
- Architecture seam: Admission boundary

### A-007 — Cell publication
- Verifies: D-004/atomicity
- Claim: Attribution and facts stay together across failures.
- Failure: An occurrence is visible without its original position.
- Oracle: Interrupt before and after each operand and during settlement in serial and staged work. Observe every visible append, object identity, original position, branch, transfers and consumption. Require exactly one matching attribution on repeats, none on ordinary cells and no observable half-append.
- Proxy risk: Equal rows can hide different instances.
- Evidence constraints: Include ordinary and repeated cells, reverse completion and consumption after retirement.
- Architecture seam: Cell recording and reconciliation

### A-008 — Declaration demand
- Verifies: R-003, D-005/owner, D-005/state_data
- Claim: Only requested declaration work runs.
- Failure: Overlapping demand rereads a manifest.
- Oracle: Enumerate demanded native files and target probes independently. Trace order and multiplicity for empty, overlapping, cancelled and refused demands. Require no extra reads and no native text retained across yields.
- Proxy risk: Result names mask extra work.
- Evidence constraints: Separate optional overrides and path probes.
- Architecture seam: Project request and declaration index

### A-009 — Entry projection
- Verifies: R-006, D-005/owner
- Claim: Entry failure does not erase proven identity.
- Failure: An outside path is collapsed into an unresolved package.
- Oracle: Compare canonical entry, namespace escape and nonportable spelling against independent physical targets. Inspect base identity, precise reason.
- Proxy risk: A denied result alone hides the reason.
- Evidence constraints: Cover local, external, builtin, unresolved and no-attempt paths independently.
- Architecture seam: Target handoff

### A-010 — Ordered refill
- Verifies: D-006/order
- Claim: Publication releases the settled prefix in order.
- Failure: Refill overtakes the head.
- Oracle: Hold the oldest cell and settle successors in reverse order with a gap. Compare publication and yield events with D-006 at each refill and through final release.
- Proxy risk: A sorted report masks early exposure.
- Evidence constraints: Observe empty and nonempty drains with E-058 as a control.
- Architecture seam: File window

### A-011 — Batch issuance
- Verifies: R-003, R-004, D-007/temporal
- Claim: Lazy acquisition stops at the proper boundary.
- Failure: An extra operand is accessed.
- Oracle: Trace getter access and issue for 23, 24 and 25 operands. Cancel before and after advancing. Require the D-007 stop point at every turn.
- Proxy risk: Final unknown counts hide speculative input reads.
- Evidence constraints: Control advancement independently of completion.
- Architecture seam: Operand scheduling

### A-012 — Priority
- Verifies: D-007/temporal
- Claim: Priority bypass is bounded.
- Failure: A deep read starves.
- Oracle: Keep adding lower positions and equal ties. Observe every timer dispatch, including throws. Compare turns around age 64 with the independent D-007 rule. Check project reset.
- Proxy risk: Total throughput hides starvation.
- Evidence constraints: Use distinguishable positions, admission times and failure sinks.
- Architecture seam: Read dispatch

### A-013 — Concurrent reads
- Verifies: D-007/state_data
- Claim: Only genuinely pending identical work joins.
- Failure: Equal-looking contexts share a result.
- Oracle: Hold native entry, issue simultaneous matches, then vary each key dimension independently. Require one native call per pending class and distinct calls across classes.
- Proxy risk: Same bytes hide duplicate reads.
- Evidence constraints: Use distinct equal-looking contexts and observe every transition through drain.
- Architecture seam: Read admission

### A-014 — Origin proof
- Verifies: R-006, D-008/owner, D-008/policy
- Claim: Origin precedes location.
- Failure: A failed join becomes a local fallback.
- Oracle: Place a hosted instance inside and a path instance outside the repository. Vary manifest, mapping and lock independently. Check all three proof states, target, independent edges and resulting denials against known instances.
- Proxy risk: Spelling does not identify the installed instance.
- Evidence constraints: Include SDK and Flutter controls and unrelated failures.
- Architecture seam: Origin handoff

### A-015 — Trace lifetime
- Verifies: D-008/state_data
- Claim: Configuration witnesses use only captured edges.
- Failure: The next entry inherits an earlier cycle.
- Oracle: Use successive entries sharing paths with opposite edges. Monitor all query reads and retained edges, texts and failures. Expect zero new reads and no state crossing the entry boundary.
- Proxy risk: Equal witnesses can hide stale data.
- Evidence constraints: Include release on exceptional exit.
- Architecture seam: Configuration trace

### A-016 — Safe diagnostics
- Verifies: D-008/policy
- Claim: Only bounded safe URI details reach output.
- Failure: A malformed URI leaks credentials or throws.
- Oracle: Feed allowed and rejected schemes, credentials, query, fragment, control characters, malformed ports and lengths 4095 through 4097. Inspect all emitted messages and hints for expected safe paths or fallback and absence of secrets.
- Proxy risk: A valid URI sample misses lazy parse failures.
- Evidence constraints: Use distinct sentinel values per hidden component and both scheme modes.
- Architecture seam: Diagnostic projection

### A-017 — Preparation replay
- Verifies: R-006, D-009/temporal
- Claim: Each project receives the original preparation evidence.
- Failure: A failed first supplier hides an input already recorded elsewhere.
- Oracle: Trace capture, deduplication, reuse, errors and cleanup across two projects per binding and a fresh invocation. Require one preparation per used binding, capture before deduplication, delivery before rethrow and fresh work next invocation.
- Proxy risk: An error alone cannot prove delivery.
- Evidence constraints: Include failed and empty preparation, independent suppliers and every original hop.
- Architecture seam: Preparation

### A-018 — Digest validity
- Verifies: D-009/state_data
- Claim: Reuse depends on fresh byte equality.
- Failure: Same-size changes produce stale hashes.
- Oracle: Observe fresh reads and compare with independent hashing. Require reuse on unchanged eligible inputs and recomputation on any changed byte.
- Proxy risk: Length and timestamps can match.
- Evidence constraints: Vary first, middle and trailing bytes in both classes.
- Architecture seam: Digest derivation

### A-019 — Cutover
- Verifies: D-010/migration_retirement, D-010/order, I-006
- Claim: Every consumer switches without a legacy route.
- Failure: A hidden consumer needs a retired representation.
- Oracle: Trace producers and consumers through cutover. Require destinations before use and exactly one live publication route per operation. Run both suppliers without retired paths.
- Proxy risk: Final builds miss temporary dual execution.
- Evidence constraints: Cover private and production consumers of queues, target models, inventory complements and registration.
- Architecture seam: Production ownership transition

### A-020 — Public parity
- Verifies: R-005, D-001/compatibility
- Claim: Existing clients observe the same contract.
- Failure: A wire value, status or diagnostic changes.
- Oracle: Compare source and installed CLI against the recorded base on identical prepared paths. Require matching stdout, stderr, exit status and identical compact and full reports, including branches, errors and recovery text.
- Proxy risk: Baseline comparison alone can preserve a bug.
- Evidence constraints: Include valid and invalid examples, planned queries, mixed coverage, package origin and collisions.
- Architecture seam: Public command boundary

### A-021 — Speed
- Verifies: R-004, D-010/order
- Claim: No workload slows down.
- Failure: A faster wide window masks a slower small project.
- Oracle: FINAL_ONLY: in the single final integrated benchmark campaign, pair baseline and final candidate in alternating order on fixed inputs, SDK, machine and installation mode. Evaluate startup, acquisition and end-to-end check independently. Record a separate decision for every workload, phase, mode and statistic. Reject any reproducible slowdown and investigate inconclusive differences before acceptance.
- Proxy risk: An end-to-end gain can mask a slower phase.
- Evidence constraints: Timing and peak-memory evidence are FINAL_ONLY and remain pending until that campaign; unit completion neither passes nor waives them. Separate cold and warm, source and installed runs. Include small, large, multi-context, repeated import, serial, error and cancellation cases. Report paired spread and peak memory. Report median and 95th percentile separately. Check output parity separately and observe operation counts outside timed runs.
- Architecture seam: Invocation and acquisition boundaries

### A-022 — Decision history
- Verifies: R-008, I-003
- Claim: Decision history leads to one successor.
- Failure: A predecessor still governs the changed behavior.
- Oracle: Follow the decision catalog in both directions. Require reciprocal history, retained constraints, correct live owners and grants matching actual dependencies.
- Proxy risk: Catalog validity alone misses conflicting guidance.
- Evidence constraints: Compare predecessor obligations to the successor and source owners, including preparation and failure recovery.
- Architecture seam: Decision catalog

### A-023 — Shared implementation
- Verifies: R-001, R-003, D-001/owner
- Claim: Both suppliers use shared behavior.
- Failure: Dart keeps a second implementation.
- Oracle: Run each extracted operation with Dart and a private supplier. Trace execution to the same production owner, including error paths.
- Proxy risk: An accessible export may never run.
- Evidence constraints: Link the private control without Dart integration and inspect dispatch in both runs.
- Architecture seam: Supplier calls

### A-024 — Binding composition
- Verifies: R-001, D-001/owner
- Claim: One immutable composition supplies the graph.
- Failure: Formats diverge between validation and acquisition.
- Oracle: Vary project order and mutate the input collection after capture. Require original formats, one graph across providers and duplicate identity rejection before opening.
- Proxy risk: Per-project reports hide partitioning.
- Evidence constraints: Derive cross-project edges from independent sources.
- Architecture seam: Binding capture

### A-025 — Schema projection
- Verifies: R-002, D-002/source_of_truth, I-004
- Claim: One source controls both generated destinations.
- Failure: A stale pattern survives outside its owner.
- Oracle: Change each selector pattern independently in a valid schema copy. Compare generated values and roles to that input and check consumption without the former core output. Detect stale derivatives.
- Proxy risk: Byte parity alone can reproduce a generator error.
- Evidence constraints: Inspect clean outputs and stale-output detection separately from language admission.
- Architecture seam: Contract generation

### A-026 — Projection rejection
- Verifies: D-002/recognition
- Claim: Unsupported schema forms stop generation.
- Failure: An unknown reference silently broadens admission.
- Oracle: Mutate the direct rule schema one form at a time outside the existing closed projection. Require rejection before publication. Retain supported neighboring controls.
- Proxy risk: Runtime rejection is too late.
- Evidence constraints: Cover reference siblings, unexpected types, unsupported properties and invalid selector definitions.
- Architecture seam: Projection boundary

### A-027 — Specifier admission
- Verifies: R-005, D-002/policy
- Claim: Explicit heads preserve E-010.
- Failure: A mismatch bypasses a query or example.
- Oracle: Submit matched and mismatched heads at both entries. Compare precedence, status, pointer and original literal against E-010.
- Proxy risk: Selector validity cannot establish URI consistency.
- Evidence constraints: Include authority, malformed URI, unrelated and relative literals and an alternate comparison mode.
- Architecture seam: Query and example boundaries

### A-028 — Name placement
- Verifies: D-002/policy
- Claim: Placement uses the format alphabet.
- Failure: A foreign name yields a false placement witness.
- Oracle: Enumerate a small bounded domain for each of two disjoint alphabets. Compare actual possible placements with independently substituted names and complete directory data.
- Proxy risk: A few legal names miss folded bounds.
- Evidence constraints: Vary affixes, suffix normalization and case near the boundary.
- Architecture seam: Placement inference

### A-029 — Relation identity
- Verifies: D-003/source_of_truth
- Claim: Repeated operands compare relation values structurally.
- Failure: Fresh equal values disagree or different graph flags compare equal.
- Oracle: Use equal fresh values and change each field independently in repeated observations. Compare retained and disputed slots with known equality. Verify each real supplier uses a consistent flag per label.
- Proxy risk: Equal serialized labels conceal differing meaning.
- Evidence constraints: Hold locus, branch and endpoint fixed. Inject conflicting values only through a private test supplier.
- Architecture seam: Reconciliation

### A-030 — Reachability
- Verifies: D-003/policy
- Claim: Only participating relations connect a path.
- Failure: A reverse link connects an otherwise unreachable target.
- Oracle: Use A-004 edge controls on a unique two-hop path. Compare reachable local and named terminals to manual traversal.
- Proxy risk: Cycle evidence misses acyclic paths.
- Evidence constraints: Vary intermediate and terminal edges separately.
- Architecture seam: Path evaluation

### A-031 — Required dependencies
- Verifies: D-003/policy
- Claim: Required paths follow graph eligibility.
- Failure: An excluded link satisfies a requirement.
- Oracle: Make the only route to a required dependency pass through each A-004 control. Compare missing requirements to hand-enumerated permitted routes.
- Proxy risk: An unrelated reachable path can mask a defect.
- Evidence constraints: Exclude alternate paths and include an independent positive requirement.
- Architecture seam: Missing dependency evaluation

### A-032 — Direct accountability
- Verifies: D-003/policy
- Claim: Graph exemption leaves direct checks intact.
- Failure: A reverse relation evades an explicit ban.
- Oracle: For identical prohibited endpoints toggle graph participation only. Require identical direct decisions and rule pointers on the supplied facts.
- Proxy risk: Transitive failure can masquerade as direct denial.
- Evidence constraints: Disable transitive rules and include a self-edge control.
- Architecture seam: Direct checks

### A-033 — Language eligibility
- Verifies: R-005, D-003/policy
- Claim: Only qualifying syntax produces a language finding.
- Failure: An unknown target suppresses a valid syntax finding.
- Oracle: Activate and disable strict rules on each part direction and noncanonical local and named operands. For retained unresolved references require the applicable language finding alongside the unknown. Expect none for canonical imports, withheld facts or unsupported formats.
- Proxy risk: An incomplete status hides lost findings.
- Evidence constraints: Compare exact code, text, range, recovery hints and pointer to original expectations for each branch.
- Architecture seam: Qualified findings

### A-034 — Membership reconciliation
- Verifies: R-006, D-004/owner
- Claim: Conflicting contexts cannot silently qualify.
- Failure: A descriptor collision is treated as a membership gap.
- Oracle: Submit descriptor conflicts, membership gaps, foreign cells, empty and repeated IDs. Compare eligible members, candidate sets, completeness and diagnostics with E-025 in both orders.
- Proxy risk: Row counts miss wrong membership.
- Evidence constraints: Include simultaneous collision and gap and an unaffected context.
- Architecture seam: Context indexing

### A-035 — Coverage
- Verifies: R-006, D-004/state_data
- Claim: Coverage reflects usable work.
- Failure: An empty successful analysis looks failed.
- Oracle: Observe original and staged transitions under no attempt, clean empty, incomplete empty, first failure and later failure. Compare each final state to D-004.
- Proxy risk: Edge count cannot distinguish empty outcomes.
- Evidence constraints: Use serial and staged work with the same authored results.
- Architecture seam: Cell coverage

### A-036 — Partial publication
- Verifies: R-003, D-004/state_data
- Claim: Earlier completed results survive later failure.
- Failure: An exception discards a known violation.
- Oracle: Interrupt each operand boundary and settlement. Require exactly the committed prefix, original unknowns and tool errors in their separate channels, and release of staged buffers after transfer.
- Proxy risk: Failure status hides lost facts.
- Evidence constraints: Track object identity and ordering through final assessment on both paths.
- Architecture seam: Publication lifetime

### A-037 — Declaration index
- Verifies: D-005/state_data
- Claim: Frozen views preserve occurrences and completeness.
- Failure: Duplicate names disappear or main presence copies the index.
- Oracle: Compare each section and name to hand-counted occurrences and completeness flags. Require shared identity for existing primary collections in the main view.
- Proxy risk: Name sets hide multiplicity.
- Evidence constraints: Include overrides, missing sections and independent source refusals.
- Architecture seam: Frozen declarations

### A-038 — Entry demand
- Verifies: D-005/owner
- Claim: Only demanded entry facets incur projection.
- Failure: All endpoints undergo projection.
- Oracle: Trace projection attempts while varying requested keys with identical verified endpoints. Require one per demanded eligible occurrence and none for unrequested keys.
- Proxy risk: Equivalent final targets hide wasted work.
- Evidence constraints: Separate failed base proof from failed projection.
- Architecture seam: Entry demand

### A-039 — Window budget
- Verifies: R-004, D-006/owner
- Claim: Read-ahead remains bounded.
- Failure: The next parse starts before space exists.
- Oracle: Count occupied slots at every parse and release around 127, 128, 129 and several windows. Block the head and require no overflow or next parse at capacity.
- Proxy risk: Final memory cannot show excess work.
- Evidence constraints: Distinguish live work from retained capacity and exclude measurement probes from timing.
- Architecture seam: Acquisition capacity

### A-040 — Drain and cancellation
- Verifies: R-003, D-006/temporal
- Claim: Issued work finishes before release.
- Failure: A callback uses a retired context.
- Oracle: Cancel during parsing, settlement and serial transitions. Trace issue, zone, parsed-state release, serial entry, sink restoration and retirement. Require D-006 ordering on every exit and no new work after observed cancellation.
- Proxy risk: Normal exit misses early return.
- Evidence constraints: Include throwing callbacks, context switches and reentry after session detachment, requiring no new native operations.
- Architecture seam: Session lifetime

### A-041 — Batch completion
- Verifies: D-007/temporal
- Claim: Issued operands settle before ordered publication.
- Failure: A later success crosses a thrown callback.
- Oracle: Resolve children out of order, cancel or fail each slot. Require settlement of all issued work and compare published prefix, incomplete state, thrown position and stack with D-007.
- Proxy risk: Issued count cannot prove delivery.
- Evidence constraints: Include synchronous issuance failure and delayed completion.
- Architecture seam: Batch delivery

### A-042 — Guarded work
- Verifies: R-004, D-007/temporal
- Claim: Immediate work stays synchronous and guarded resources release once.
- Failure: A synchronous return acquires an extra suspension or skips release.
- Oracle: Trace return, next event turn, failure handling and release for immediate and suspended successes and failures. Require no suspension on immediate paths and exactly one release on every path.
- Proxy risk: Timing hides extra async boundaries.
- Evidence constraints: Include a throwing error handler and cancellation.
- Architecture seam: Continuation boundary

### A-043 — Read attribution
- Verifies: D-007/temporal
- Claim: Read failures stay in the issuing zone.
- Failure: A timer delivers failure to a sibling cell.
- Oracle: Interleave distinct zones with identical priorities and throw in one read. Check every completion and sink against the original issuer.
- Proxy risk: The global error count still matches.
- Evidence constraints: Reverse issuer order and vary the failing read.
- Architecture seam: Dispatch context

### A-044 — Read retries
- Verifies: D-007/temporal
- Claim: Pending identity expires before native entry.
- Failure: Reentry receives stale work.
- Oracle: Reenter synchronously at native entry and retry after failure or delivered cancellation with unchanged inputs. Require key removal first, no cancelled native call, fresh permitted retry and empty buckets after drain.
- Proxy risk: Identical bytes conceal reuse.
- Evidence constraints: Trace every key transition and native call.
- Architecture seam: Read lifetime

### A-045 — Cause normalization
- Verifies: D-008/policy
- Claim: Unresolved reasons are stable and unique.
- Failure: Provider order alters diagnostics.
- Oracle: Submit duplicate and distinct causes in reverse and forward order. Compare retained reasons to independently sorted unique supplier keys.
- Proxy risk: A single reason hides duplicate handling.
- Evidence constraints: Use causes differing in one component each.
- Architecture seam: Proof reduction

### A-046 — Diagnostic paths
- Verifies: D-008/state_data
- Claim: Configuration witnesses preserve native tie order.
- Failure: A diagnostic selects the wrong cycle departure.
- Oracle: Compare shortest paths and departure-constrained cycles to hand-enumerated routes for tied edges and nested cycles. Reverse native order.
- Proxy risk: Cycle presence misses the witness.
- Evidence constraints: Include missing anchors, unresolved edges and shared prefixes.
- Architecture seam: Configuration witnesses

### A-047 — Original routes
- Verifies: R-006, D-009/temporal
- Claim: Final verification observes aliases independently.
- Failure: Retargeting escapes detection.
- Oracle: Keep the original destination intact, change a link hop after capture and compare every attempted verification and failure with known routes. Require continued checks after failure.
- Proxy risk: Destination hashes can remain equal.
- Evidence constraints: Include successful and failed suppliers sharing a physical destination.
- Architecture seam: Final verification

### A-048 — File retention
- Verifies: R-004, D-009/state_data
- Claim: Each byte pool stays within both limits.
- Failure: Entry eviction ignores byte pressure.
- Oracle: Drive each pool separately below, at and above both D-009 bounds. Track all retained bytes, entry counts and victims at each mutation. Require oldest eviction and oversized bypass.
- Proxy risk: Final totals miss temporary peaks.
- Evidence constraints: Use small distinct files and large files to isolate the limiting dimension.
- Architecture seam: Byte storage

### A-049 — Inventory validity
- Verifies: D-009/state_data
- Claim: Directory reuse requires a fresh equal inventory.
- Failure: A changed child kind yields the previous hash.
- Oracle: Compare each fresh listing and derived value with independent ordered entries. Vary path, order and kind separately. Require reuse only for exact matches.
- Proxy risk: File count can stay constant.
- Evidence constraints: Include empty and repeated listings.
- Architecture seam: Inventory derivation

### A-050 — Inventory budget
- Verifies: R-004, D-009/state_data
- Claim: Both inventory limits apply throughout.
- Failure: Many empty directories or one wide listing defeat retention bounds.
- Oracle: Observe live inventories and child counts on every replacement near each D-009 bound. Check oversized bypass and oldest eviction independently.
- Proxy risk: Memory at exit hides over-retention.
- Evidence constraints: Include replacement with different width and both pressure sequences.
- Architecture seam: Inventory storage

### A-051 — Journal shortcut
- Verifies: R-006, D-009/state_data
- Claim: Only confirmed identical ordinary observations bypass key construction.
- Failure: A distinct role disappears from replay.
- Oracle: Vary each D-009 identity component and eligibility condition after one admitted observation. Compare journal and conflicts to independent uncached recording. Require alias and capture bypass.
- Proxy risk: A matching hash cannot prove identity.
- Evidence constraints: Include rejected keys, nonordinary observations and repeated originals.
- Architecture seam: Observation admission

### A-052 — Shortcut budget
- Verifies: R-004, D-009/state_data
- Claim: Ordinary recording retention is bounded.
- Failure: Distinct observations accumulate indefinitely.
- Oracle: Measure the live shortcut population on each update below, at and over the D-009 ordinary limit. Require eviction on new keys at capacity.
- Proxy risk: Journal length measures different state.
- Evidence constraints: Vary keys separately from repeated updates.
- Architecture seam: Shortcut storage

### A-053 — Extraction scope
- Verifies: D-009/temporal
- Claim: Derived state is exclusive and temporary.
- Failure: Nested activation replaces live caches.
- Oracle: Attempt reentry during extraction. Require rejection without mutation and observe release after success, cancellation and failure before the next extraction.
- Proxy risk: Correct values can survive stale state.
- Evidence constraints: Repeat identical inputs in consecutive extractions and trace state lifetime.
- Architecture seam: Extraction boundary

### A-054 — Core independence
- Verifies: R-002, D-001/owner, I-005
- Claim: Core carries no analyzed-language decisions.
- Failure: A generated value or disguised condition still selects Dart.
- Oracle: Trace every format-dependent branch and default in both core modules through the owning data source. Require no embedded native semantics, messages or generated dialect and no changes for a second private format.
- Proxy risk: Name searches miss semantic aliases.
- Evidence constraints: Include comments, recovery text, graph eligibility, selector data and placement. Distinguish host imports.
- Architecture seam: Core ownership

### A-055 — Public shape
- Verifies: R-005, D-001/compatibility
- Claim: Published policy and results satisfy existing schemas.
- Failure: Both binaries produce the same invalid shape.
- Oracle: Validate accepted and rejected policy samples and emitted compact and full reports against the unchanged schema versions. Check nullable and numbered branch cases against E-014 where present.
- Proxy risk: Comparison alone can reproduce a baseline defect.
- Evidence constraints: Use independent positive and negative controls, including unrecognized public kinds.
- Architecture seam: Public schemas

### A-056 — Contribution guidance
- Verifies: R-008, I-002
- Claim: The working rules permit the agreed extraction.
- Failure: An obsolete prerequisite still forbids common execution.
- Oracle: Follow the contributor entry for one demonstrated shared mechanism and one speculative registry. Require the distinction in I-002 and a live decision reference.
- Proxy risk: A valid link can point to conflicting guidance.
- Evidence constraints: Compare the effective rule and current production owners.
- Architecture seam: Contributor entry

### A-057 — Physical admission
- Verifies: R-006, D-009/state_data
- Claim: Endpoint projection respects observed kind.
- Failure: A wrong-kind input acquires a canonical file target.
- Oracle: Provide known file, directory, absent and missing-canonical observations. Require only matching completed kinds with a canonical endpoint to return the expected native path. Compare plain and encoded routes.
- Proxy risk: Spelling alone cannot prove kind.
- Evidence constraints: Use independent native endpoints, including invalid projections.
- Architecture seam: Observation endpoint

### A-058 — Head removal work
- Verifies: R-004, R-009, D-006/owner
- Claim: Queue removal cost is independent of remaining occupancy.
- Failure: A refill shifts the retained suffix.
- Oracle: Compare work per head removal at several occupancies with identical ready heads. Require constant-time release without moving the remaining entries.
- Proxy risk: Throughput can hide a linear shift at small widths.
- Evidence constraints: Inspect actual queue operations and retained identities through repeated refill and drain separately from timing.
- Architecture seam: Window storage

### A-059 — Independent verdicts
- Verifies: R-010, D-010/order
- Claim: Evidence for one family cannot certify an independent family.
- Failure: A passing aggregate hides a failed check.
- Oracle: For each shared scenario, vary one expected outcome at a time with all other inputs fixed. Require its own failure to remain visible and independently decided checks to retain their results. Missing observations must never count as a pass.
- Proxy risk: Separate test names can still share one verdict.
- Evidence constraints: Inspect the evidence and decision per claim, including correct output with an exceeded work limit and fast execution with a wrong result.
- Architecture seam: Acceptance evidence

## Stop Conditions

### H-001 — New semantics
- Trigger: A required format cannot express its name domain, relation or option within the selected data model, or public compatibility requires a new wire shape.
- Invalidates: D-001, D-002, D-003, A-020
- Resolution requires: Reopen the affected vocabulary, proof boundary and versioning decision before accepting a format-specific branch in core.

### H-002 — Incompatible execution constraints
- Trigger: Preserving native observation order or speed would require exceeding the agreed limits, changing cancellation visibility or skipping original route checks.
- Invalidates: D-006, D-007, D-009, A-021
- Resolution requires: Reassess scheduling and state lifetimes with the failing trace and paired workloads. Do not average away the regression.

## Contract Interface

- Profile: `REFACTOR`
- Obligations: `SEAM_MIGRATION`, `SEQUENCED_MIGRATION_AND_RETIREMENT`, `NEGATIVE_PROOF_AND_FIXTURE_QUARANTINE`, `TEMPORAL_SURFACE_CLOSURE`, `ALL_OR_NOTHING_FAILURE_BOUNDARY`, `SOURCE_OF_TRUTH_SINGULARITY`, `WORK_BUDGET_CLOSURE`
- ADR Impact: supersede ADR-0003, ADR-0005, ADR-0006, ADR-0010
- Sources: S-001, S-004, S-005, S-006, S-007, S-008, S-009, S-010, S-011, S-012, S-013, S-014, S-015, S-016, S-017, S-018, S-019, S-020, S-021, S-022, S-023, S-024, S-025, S-026, S-027, S-028, S-029, S-030, S-031, S-032, S-033, S-034, S-035, S-036, S-037, S-038, S-039, S-040, S-041, S-042, S-043, S-044, S-045, S-046, S-047, S-048, S-049
- Requirements: R-001, R-002, R-003, R-004, R-005, R-006, R-007, R-008, R-009, R-010
- Commitments: D-001, D-002, D-003, D-004, D-005, D-006, D-007, D-008, D-009, D-010
- Assurance: A-001, A-002, A-003, A-004, A-005, A-006, A-007, A-008, A-009, A-010, A-011, A-012, A-013, A-014, A-015, A-016, A-017, A-018, A-019, A-020, A-021, A-022, A-023, A-024, A-025, A-026, A-027, A-028, A-029, A-030, A-031, A-032, A-033, A-034, A-035, A-036, A-037, A-038, A-039, A-040, A-041, A-042, A-043, A-044, A-045, A-046, A-047, A-048, A-049, A-050, A-051, A-052, A-053, A-054, A-055, A-056, A-057, A-058, A-059
- Impacts: I-001, I-002, I-003, I-004, I-005, I-006
- Stops: H-001, H-002

## Diagrams

None: D-001 defines the dependency direction and D-006 through D-009 specify distinct lifetimes and ordering without a shared global sequence.

## Readiness Matrix

### Architecture Closure

| Concern | Status | Support refs |
| --- | --- | --- |
| owner | closed | D-001, D-004, D-005, D-006, D-008 |
| in_scope | closed | D-001 |
| out_of_scope | closed | D-001 |
| source_of_truth | closed | D-002, D-003 |
| compatibility | closed | D-001 |
| order | closed | D-003, D-006, D-010 |
| policy | closed | D-002, D-003, D-008 |
| dependency | closed | D-001 |
| state_data | closed | D-004, D-005, D-007, D-008, D-009 |
| migration_retirement | closed | D-010 |
| temporal | closed | D-006, D-007, D-009 |
| atomicity | closed | D-004 |
| negative_proof_fixture | closed | D-001 |
| recognition | closed | D-002 |

### Gate Closure

| Gate | Status | Support refs |
| --- | --- | --- |
| Owner-Level Fix | pass | D-001, D-004, D-005, D-006, D-008, R-001, E-023, A-008, A-009, A-014, A-023, A-024, A-034, A-038, A-039, A-054, A-058 |
| Ownership | pass | D-001, D-004, D-005, D-006, D-008, A-008, A-009, A-014, A-023, A-024, A-034, A-038, A-039, A-054, A-058 |
| Source-Of-Truth Singularity | pass | D-002, D-003, A-004, A-025, A-029 |
| Source-Truth Minimality | pass | D-002, D-003, R-002, E-016, A-004, A-025, A-029 |
| Boundary-Owned Policy | pass | D-002, D-003, D-008, A-003, A-004, A-014, A-016, A-027, A-028, A-030, A-031, A-032, A-033, A-045 |
| Dependency Direction | pass | D-001, A-001 |
| Outcome-Proof Fit | pass | A-001, A-002, A-003, A-004, A-005, A-006, A-007, A-008, A-009, A-010, A-011, A-012, A-013, A-014, A-015, A-016, A-017, A-018, A-019, A-020, A-021, A-022, A-023, A-024, A-025, A-026, A-027, A-028, A-029, A-030, A-031, A-032, A-033, A-034, A-035, A-036, A-037, A-038, A-039, A-040, A-041, A-042, A-043, A-044, A-045, A-046, A-047, A-048, A-049, A-050, A-051, A-052, A-053, A-054, A-055, A-056, A-057, A-058, A-059 |
| Verification | pass | A-001, A-002, A-003, A-004, A-005, A-006, A-007, A-008, A-009, A-010, A-011, A-012, A-013, A-014, A-015, A-016, A-017, A-018, A-019, A-020, A-021, A-022, A-023, A-024, A-025, A-026, A-027, A-028, A-029, A-030, A-031, A-032, A-033, A-034, A-035, A-036, A-037, A-038, A-039, A-040, A-041, A-042, A-043, A-044, A-045, A-046, A-047, A-048, A-049, A-050, A-051, A-052, A-053, A-054, A-055, A-056, A-057, A-058, A-059 |
| Future Pressure | pass | P-001, P-002, P-003, P-004 |
| Handoff Consumability | pass | CONTRACT, H-001, H-002 |
| Negative Proof And Fixture Quarantine | pass | D-001, A-002 |
| State/Data Ownership | pass | D-004, D-005, D-007, D-008, D-009, A-008, A-013, A-015, A-018, A-035, A-036, A-037, A-046, A-048, A-049, A-050, A-051, A-052, A-057 |
| Sequenced Migration And Retirement | pass | D-010, A-019 |
| Temporal Surface Closure | pass | D-006, D-007, D-009, A-011, A-012, A-017, A-040, A-041, A-042, A-043, A-044, A-047, A-053 |
| All-Or-Nothing Failure Boundary | pass | D-004, A-006, A-007 |
| Bounded Recognition Scope | pass | D-002, A-026 |

## Open Blockers

None
