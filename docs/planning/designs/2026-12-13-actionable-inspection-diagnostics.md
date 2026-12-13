---
schema: architecture-design/v5
date: 2026-12-13
commit: 3c5a482dbc13db0194d7400d09681b8e0a2f443d
branch: main
disposition: READY_FOR_CONTRACT
outcome: R-001
---

# Design: Inspection — Actionable diagnostics for incomplete architecture analysis

## Basis

### Sources

| ID | Kind | Locator | Use |
| --- | --- | --- | --- |
| S-001 | user | user request | Incomplete analysis scenarios, responsibilities and compatibility |
| S-002 | repository | `docs/spec/requirements.md` | Operational semantics |
| S-003 | repository | `docs/spec/architecture.md` | Dependency and evidence boundaries |
| S-004 | repository | `contracts/json/decision.md` | Public diagnostic semantics |
| S-005 | repository | `contracts/json/public-result.schema.json` | Response grammar |
| S-006 | repository | `contracts/assignment/design.md` | Context admission and extraction |
| S-007 | repository | `lib/src/inspection/inspection.dart` | Completion and conversion |
| S-008 | repository | `lib/src/inspection/report.dart` | Diagnostic construction and normalization |
| S-009 | repository | `lib/src/cli/cli_output.dart` | Renderer |
| S-010 | repository | `lib/src/inspection/dart_adapter.dart` | Compiler failure boundaries |
| S-011 | repository | `lib/src/inspection/dart_context.dart` | Options and package configuration |
| S-012 | repository | `lib/src/inspection/assessment.dart` | Assignment and effects |
| S-013 | repository | `lib/src/inspection/observed_inputs.dart` | Independent replay |
| S-014 | repository | `lib/src/inspection/dart_directives.dart` | Unresolved operands |
| S-015 | repository | `docs/implementation/dart-check.md` | Analyzer integration |
| S-016 | repository | `docs/implementation/runtime-failures.md` | Runtime boundaries |
| S-017 | repository | `lib/src/inspection/dart_runtime.dart` | SDK preparation |
| S-018 | repository | `lib/src/inspection/dart_parts.dart` | Owner search limits |
| S-019 | repository | `lib/src/inspection/corpus.dart` | Inventory failures |
| S-020 | repository | `lib/src/inspection/dart_declarations.dart` | Manifest attribution |
| S-021 | repository | `docs/spec/acceptance.md` | Verification routes |
| S-022 | repository | `contracts/README.md` | Bundle lifecycle |

### Source Coverage

| Kind | Sources or none |
| --- | --- |
| prior_design | none |
| research | none |
| plan | none |
| user | S-001 |
| repository | S-002, S-003, S-004, S-005, S-006, S-007, S-008, S-009, S-010, S-011, S-012, S-013, S-014, S-015, S-016, S-017, S-018, S-019, S-020, S-021, S-022 |
| other | none |

### Evidence

| ID | Source | Locator | Observed fact |
| --- | --- | --- | --- |
| E-001 | S-002 | `lines 262-265` | Check shares its completed result across JSON and text. Incompleteness takes precedence over violations with exit 2. |
| E-002 | S-003 | `lines 336-343` | CLI selects the concrete binding. Common Inspection consumes neutral acquisition operations. |
| E-003 | S-004 | `line 7` | Versioned keys are fixed and codes have an open uppercase vocabulary with stable existing meanings. |
| E-004 | S-004 | `lines 48-52` | Coverage distinguishes assignment from analysis and retains candidates, unresolved projects and reliable partial facts. Ranges use one-based UTF-16 coordinates with exclusive ends. |
| E-005 | S-004 | `line 1508` | Failed assignment retains a separate file diagnostic with fixed message and null project and range. |
| E-006 | S-004 | `line 1516` | Contradictory repeated evidence requires one context-specific unknown per affected group. |
| E-007 | S-004 | `line 1537` | Operational failures after SDK admission use project DART_ANALYSIS_FAILED tool errors. Missing parsed units and uncertain part owners have distinct attribution. |
| E-008 | S-005 | `lines 142-220` | Eight required diagnostic fields exclude arbitrary extensions. |
| E-009 | S-006 | `line 23` | Exact inventory evidence can recover a directly excluded file. Pruned directories can conceal configuration. |
| E-010 | S-007 | `lines 343-390` | The valid-plan verdict considers unknowns, errors, revalidation, assignments and file and project progress. The report keeps counts, coverage, violations and edges separately. |
| E-011 | S-007 | `lines 463-496` | Only the project unknown conversion forwards recovery hints. |
| E-012 | S-008 | `lines 106-126` | Final ordering removes exact canonical duplicates. |
| E-013 | S-009 | `lines 185-242` | Text visits unknowns before tool errors and omits project and recovery hints from individual diagnostics. |
| E-014 | S-010 | `lines 355-383` | Admission selects the broad code from SDK state, stringifies exceptions and combines listing failures. |
| E-015 | S-010 | `lines 296-346` | Missing units and syntax problems differ in coverage. Source syntax diagnostics collapse to one generic message. |
| E-016 | S-011 | `lines 38-45` | A missing selected package configuration stops admission before mapping verification. |
| E-017 | S-011 | `lines 66-123` | Entry-local parsing collects attempted paths. Validation throws on the first blocking diagnostic without projecting its span. |
| E-018 | S-012 | `lines 42-75` | Unresolved discovery precedes candidate cardinality. Candidate pairs and unresolved IDs are sorted. |
| E-019 | S-013 | `lines 96-143` | Replay continues through later hops and inputs but propagates only the first failure. |
| E-020 | S-013 | `lines 148-163` | Change locations distinguish repository paths from external URIs. |
| E-021 | S-014 | `lines 345-380` | Collection has the branch specifier and ordinal when it issues a provenance unknown using only resolution, file and span. |
| E-022 | S-015 | `lines 46-58` | Native warning handling depends on verified direct causes and a pinned wrapper convention. |
| E-023 | S-016 | `lines 8-14` | Preflight has a five-second and 64 KiB combined limit with separate cleanup bounds. |
| E-024 | S-017 | `lines 27-46` | Preparation replays observations and a cached failure to later projects. |
| E-025 | S-018 | `lines 83-98` | Owner discovery can exhaust elapsed time or candidate capacity separately. |
| E-026 | S-019 | `lines 130-163` | Traversal tracks search gaps separately from diagnostics for source locations. |
| E-027 | S-020 | `lines 594-604` | Manifest unknowns carry section, path and policy pointer. |
| E-028 | S-021 | `lines 418-425` | Platform claims depend on actual hosts, fixture execution and recorded skips. |
| E-029 | S-022 | `lines 61-68` | Contract distribution uses a manifest and dedicated conformance checks. |

### Requirements

| ID | Kind | Statement | Basis | Open shape |
| --- | --- | --- | --- | --- |
| R-001 | outcome | For every cause of incomplete architecture analysis, a user or agent can identify the failure and corrective action using the result alone. | S-001, E-010 | Wording and layout may vary within the required information. |
| R-002 | user_decision | Language adapters identify technical causes, language-neutral Inspection preserves, classifies and combines evidence, and CLI presents it. | S-001, E-002 | Private identifiers, decomposition and number of helpers remain open. |
| R-003 | constraint | Use structured evidence where available for stable codes, specific reasons, affected projects, actual paths, spans and literal recovery hints. Distinguish absence, denied access and failed resolution. | S-001, E-011, E-014, E-017 | Local representation and safe phrasing remain open. |
| R-004 | constraint | Explain SDK availability and compatibility, project preparation, options and include chains, exclusion sources, competing candidates, unresolved operands, failed operations, changed resources and exhausted stage limits. | S-001, E-009, E-016, E-018, E-020, E-021, E-023, E-025 | Action wording follows the actual cause. |
| R-005 | constraint | Distinguish common causes from consequences and quantify affected files without obscuring independent errors. Keep text and JSON consistent. | S-001, E-013, E-019 | Text arrangement remains open. |
| R-006 | repository_rule | Preserve JSON2 shape, meanings, channels, mandated cardinalities, coordinates, ordering and exact-value deduplication. | S-001, E-003, E-004, E-005, E-006, E-007, E-008, E-012 | Additional compatible code names are possible. |
| R-007 | exclusion | Exclude changes to architectural decisions, compiler admission, completeness criteria, evidence qualification and exit precedence. Retain successful work and confirmed violations. | S-001, E-001, E-004, E-010, E-022 | Internal diagnostic transport remains open. |
| R-008 | user_decision | Keep mandatory per-file JSON2 records and general operational codes alongside specific causes. Group consequences in Inspection for text presentation. | S-001, E-003, E-005, E-007 | Helper names, internal cardinality and renderer decomposition remain open. |

## Future Pressures

| ID | Pressure | Basis | Treatment | Closure refs | Accepted cost or risk |
| --- | --- | --- | --- | --- | --- |
| P-001 | Analyzer upgrades can change include wrappers or cache behavior. | E-022 | absorbed | D-003, A-004 | Revalidate native attribution with each pin change. |
| P-002 | A single failed admission can affect every known path. | E-005, R-005 | absorbed | D-006 | JSON size and sorting still scale with the number of files. |

## Decision Register

### D-001 — Inspection boundary
- Concerns: `form`, `owner`, `in_scope`, `out_of_scope`, `dependency`
- Lock: Treat the improvement as a behavior change to check after Plan admission. Apply R-002 at producer, report and presentation boundaries. Native compiler objects and technical interpretation stay inside the binding. Neutral acquisition owns filesystem and process events. Assessment owns semantic gaps. Report owns normalization and grouping. CLI alone owns streams. Apply R-007 also to pre-Plan failures, other commands and unexpected exceptions outside existing recovery boundaries.
- Open: Private file and function organization within each layer.
- Basis: R-001, R-002, R-007, E-002, E-010, E-028
- Depends on: none
- Contract targets: `classification`, `owner`, `scope`, `dependency`, `unit_family`, `durable_impact`
- Rationale: Native context and policy evidence exist at different boundaries. Both transports consume one completed result.

### D-002 — Diagnostic identity and projection
- Concerns: `source_of_truth`, `compatibility`, `policy`
- Lock: Preserve R-006 and R-008 without migration. Capture typed details before lossy catches and convert project issues uniformly into unknowns or tool_errors, carrying all eight fields including literal hints. Use existing distinct codes directly. For each project and stage with specific operational causes hidden by DART_ANALYSIS_FAILED or DART_SDK_UNAVAILABLE retain one general stage summary and each distinct specific in that same channel. Keep each unclassified failure separately with stage and safe original detail, including alongside classified failures. Apply exact deduplication within channels only. Attach real source coordinates only to the established file, with nulls on project-only failures. For external or unrepresentable locations keep fields null and report safe identity and available coordinates in display text. Do not expose raw input bodies, environment dumps or credentials. No inference from formatted prose where structured evidence exists.
- Open: Private error carriers, wording and constructor organization.
- Basis: R-003, R-006, R-008, E-003, E-007, E-008, E-011, E-012, E-014, E-029
- Depends on: D-001
- Contract targets: `source_of_truth`, `compatibility`, `policy`, `durable_impact`
- Rationale: A general project error cannot identify the faulty resource or distinguish recovery actions for machine consumers.

### D-003 — Configuration provenance
- Concerns: `state_data`, `order`, `temporal`
- Lock: Each native options entry owns a synchronous trace of actual resolution calls and read attempts. Install before parsing, delegate once with the original factory semantics, record caller, URI, ordinal, result or failure and release in finally on every exit. Preserve the existing nested capture rejection without touching outer state. Keep one factory identity for that entry's parse session. Resolve diagnostics against captured text, YAML nodes and completed cached nodes only. Never initiate another native read, resolution, admission or project action for explanation. Preserve the existing warning admission filter. Collect independent reported blockers before rejection. Use the initial include span to select a branch and a visited traversal in native order for one shortest proven chain per distinct anchor and failure. Show the closing edge of cycles. Use the direct leaf span when proven, otherwise the genuine parent span and established links. Null resolution yields DART_INCLUDE_UNRESOLVED, confirmed absence DART_INCLUDE_NOT_FOUND, recursion DART_INCLUDE_CYCLE and invalid options DART_OPTIONS_INVALID with native code where available. Keep read refusals distinct. Only compact diagnostic values escape, including on early throws.
- Open: Edge storage and lookup within entry lifetime.
- Basis: R-003, R-004, E-017, E-022
- Depends on: D-002
- Contract targets: `state_data`, `order`, `temporal`, `evidence`, `durable_impact`
- Rationale: A native wrapper can point at the first include. Read order cannot reconstruct branching. Temporary references scale with resolutions and reads even on success.

### D-004 — Native and semantic causes
- Concerns: `policy`, `state_data`
- Lock: Use the current preflight and admission predicates as sole authorities. Distinguish DART_SDK_NOT_FOUND, DART_SDK_VERSION_UNSUPPORTED and DART_SDK_METADATA_INVALID with actual version, applicable bounds and external SDK or Flutter repair. Reuse invocation-local preparation success or failure and original observations for later projects. Report actual stage and configured limit for RUNTIME_DEADLINE_EXCEEDED and RUNTIME_OUTPUT_LIMIT_EXCEEDED, retaining launch, exit, cancellation and cleanup separately. Distinguish DART_PACKAGE_CONFIG_MISSING from DART_PACKAGE_CONFIG_INVALID and label expected workspace-aware locations separately from observed files. Suggest preparation outside check. Preserve exclusion recovery, attribute proven pruning to directory and matched pattern with declaring file only when established. Emit actual syntax spans, unsupported language bounds, parsed-unit, extraction, listing and close failures independently. Attach original URI and conditional ordinal to unresolved directives with proven provenance reasons. Preserve part-owner gaps and their actual time or candidate limits. Keep declaration section, role, manifest and pointer, repeated evidence and unavailable entry facets. Explain missing proof for structural discovery, membership, placement, required and forbidden files and occupancy. Project acquisition owns transient details until conversion and releases native handles at existing retirement. Keep only detached values through assessment.
- Open: Internal representation of local discriminants and recovery wording.
- Basis: R-003, R-004, R-007, E-006, E-009, E-014, E-015, E-016, E-021, E-023, E-024, E-025, E-027
- Depends on: D-002
- Contract targets: `policy`, `state_data`, `acceptance`, `durable_impact`
- Rationale: Only the originating operation knows which prerequisite failed and which evidence survived.

### D-005 — Observation and completion
- Concerns: `order`, `temporal`, `state_data`
- Lock: Retain operation, resource and actual refusal at policy observation, corpus traversal, search-only gaps and required probes, including INPUT_READ_FAILED for otherwise indistinct read refusals. Keep observation facts independent of diagnostic strings. Preserve admission, frozen assignment, extraction, retirement, conflict qualification, assessment and independent replay order. Distinguish earlier supplier conflicts from later changes using ledger locations and proven suppliers. Emit INPUT_CHANGED for each changed identity. During replay report every failed hop or row synchronously to an optional Inspection collector as INPUT_RECHECK_FAILED, continue all remaining checks and leave rechecked false on any failure. The collector only appends detached details and cannot mutate or reenter the ledger. Without it preserve the first original throw after traversal. Report delivered cancellation even with zero known files, start no new optional work after cancellation and retain mandatory replay. Only after replay finalize the existing completeness predicate and report. Release invocation state on exit.
- Open: Internal routing of operation detail to the collector.
- Basis: R-003, R-004, R-007, E-010, E-019, E-020, E-026
- Depends on: D-002
- Contract targets: `order`, `temporal`, `state_data`, `verification`, `durable_impact`
- Rationale: Propagating only the first exception conceals other failed resources. A second traversal would observe a different state.

### D-006 — Scope and presentation of consequences
- Concerns: `source_of_truth`, `state_data`, `compatibility`
- Lock: From final coverage count distinct failed assignment paths once globally and once per listed unresolved project. Include the project total in applicable admission summaries without claiming each cause prevented extraction. Expose actual candidate pairs on ambiguity and explain missing context from proven evidence. On text demand derive a temporary view of finalized unknowns. Group only file-level failed assignment diagnostics matching E-005 and a failed coverage row, identical in all fields except path with equal unresolved project sets. Render the common fields once with count and every path. Preserve independent project, pruning, repeated, source and policy findings. Show status and progress, actionable causes before consequences, confirmed violations, remaining independent issues and warnings with channel identity, project, original spans, pointers and all hints. No truncation, status recomputation or persisted group index. Release the view after rendering. JSON retains the original flat rows and order.
- Open: Heading names, spacing and wrapping of complete path lists.
- Basis: R-005, R-006, R-008, E-004, E-005, E-013, E-018
- Depends on: D-002, D-005
- Contract targets: `source_of_truth`, `state_data`, `compatibility`, `acceptance`, `durable_impact`
- Rationale: Assignment uncertainty can span projects even when a file has usable evidence. Removing rows would lose required public attribution.

## Impact Register

### I-001 — requirements.md authority
- Action: update
- Surface: docs/spec/requirements.md
- Required by: D-001, D-006
- Resulting authority: D-001, D-006
- Contract requirement: Document the user-visible cause, recovery and coverage expectations for incomplete checks.

### I-002 — architecture.md authority
- Action: update
- Surface: docs/spec/architecture.md
- Required by: D-001, D-002, D-003, D-004, D-005, D-006
- Resulting authority: D-001, D-002, D-003, D-004, D-005, D-006
- Contract requirement: Describe producer boundaries, transient evidence lifetimes and the neutral report projection.

### I-003 — decision.md authority
- Action: update
- Surface: contracts/json/decision.md
- Required by: D-002, D-003, D-004, D-005, D-006
- Resulting authority: D-002, D-003, D-004, D-005, D-006
- Contract requirement: Specify stable cause codes, attribution, channel multiplicity and lossless text semantics within JSON2.

### I-004 — manifest.json authority
- Action: update
- Surface: contracts/manifest.json
- Required by: D-002
- Resulting authority: D-002
- Contract requirement: Refresh the contract receipt after final normative changes using the existing bundle procedure.

### I-005 — dart-check.md authority
- Action: update
- Surface: docs/implementation/dart-check.md
- Required by: D-003, D-004
- Resulting authority: D-003, D-004
- Contract requirement: Record pinned include attribution, cache restrictions, exclusion proof and native fallback rules.

### I-006 — runtime-failures.md authority
- Action: update
- Surface: docs/implementation/runtime-failures.md
- Required by: D-004, D-005
- Resulting authority: D-004, D-005
- Contract requirement: Explain stage-specific runtime failures, cancellation and replay error reporting.

### I-007 — acceptance.md authority
- Action: update
- Surface: docs/spec/acceptance.md
- Required by: D-001, D-006
- Resulting authority: D-001, D-006
- Contract requirement: Specify diagnostic parity and native, process and platform evidence limits.

### I-008 — dart_adapter.dart authority
- Action: update
- Surface: lib/src/inspection/ Dart acquisition in dart_adapter.dart, dart_runtime.dart, dart_flutter.dart, dart_context.dart, dart_resources.dart, dart_declarations.dart, dart_directives.dart, dart_target_resolver.dart, dart_parts.dart, dart_packages.dart, dart_provenance.dart and dart_provenance_inputs.dart
- Required by: D-003, D-004
- Resulting authority: D-003, D-004
- Contract requirement: Preserve native causes through preparation, context admission, directives, declarations and retirement.

### I-009 — Runtime and filesystem evidence
- Action: update
- Surface: lib/src/inspection/runtime_process.dart, corpus.dart, observations.dart and observed_inputs.dart
- Required by: D-004, D-005
- Resulting authority: D-004, D-005
- Contract requirement: Keep operational refusal evidence and independent replay outcomes at their acquisition boundaries.

### I-010 — Inspection result ownership
- Action: update
- Surface: lib/src/inspection/inspection.dart, project_evidence.dart, assessment.dart, required_files.dart, forbidden_paths.dart and report.dart
- Required by: D-001, D-002, D-005, D-006
- Resulting authority: D-001, D-002, D-005, D-006
- Contract requirement: Implement neutral propagation, structural reasons, preserved verdicts, attribution and grouping.

### I-011 — cli_output.dart authority
- Action: update
- Surface: lib/src/cli/cli_output.dart
- Required by: D-006
- Resulting authority: D-006
- Contract requirement: Consume the completed view for complete human presentation while retaining default transport.

## Assurance Register

### A-001 — Actionable output
- Verifies: R-001, R-003, R-004, D-001/owner, D-002/policy
- Claim: Users can locate and correct a blocking event.
- Failure: A generic summary obscures the only specific reason.
- Oracle: For each R-004 scenario compare completed output against preselected failing inputs, known project, reason, resource, available coordinates and a corrective action addressing that prerequisite.
- Proxy risk: A populated hint can be irrelevant.
- Evidence constraints: Independently label causes and applicable actions from the inputs before inspection.
- Architecture seam: Public check result

### A-002 — Neutral ownership
- Verifies: R-002, D-001/dependency, D-002/source_of_truth, I-010
- Claim: Both issue channels preserve producer facts across language boundaries.
- Failure: A Dart-only renderer or a dropped tool hint changes evidence.
- Oracle: Trace production imports and all report consumers. Pass distinct contributions with an alternate binding through both channels and compare every resulting field against supplied values including project attribution.
- Proxy risk: A built-in success cannot expose adapter coupling.
- Evidence constraints: Inspect actual dependency edges independently of behavioral comparisons.
- Architecture seam: Inspection binding and Report

### A-003 — Wire compatibility
- Verifies: R-006, R-008, D-002/compatibility, D-006/compatibility
- Claim: Old consumers retain required rows alongside specific causes.
- Failure: A code is replaced, independent errors merged or fields added.
- Oracle: Validate complete responses with the unchanged strict schema and independently enumerate expected channel values and order for zero, one and multiple typed causes mixed with generic failures, exact duplicates, two projects and repeated evidence.
- Proxy risk: Schema alone allows wrong counts.
- Evidence constraints: Compare exact multisets, order, framing, exit and absence of unsafe resource details with manually established expectations.
- Architecture seam: Default CLI stdout and process exit

### A-004 — Include attribution
- Verifies: D-003/order
- Claim: Coordinates identify the proven source.
- Failure: A root offset is presented as a leaf location or a missing URI as confirmed absence.
- Oracle: Compare actual parser-backed check diagnostics to authored offsets, edges and refusal kinds for direct, nested, shared, repeated, cyclic, missing, denied and ambiguous cases including CRLF, surrogate pairs and EOF. Check unchanged warning-only admission.
- Proxy risk: A simple chain masks branch confusion.
- Evidence constraints: Use real pinned analyzer cases and independent literal source positions.
- Architecture seam: Dart context admission

### A-005 — Capture lifetime
- Verifies: D-003/state_data, D-003/temporal
- Claim: Capture never alters native work or leaks between entries.
- Failure: A diagnostic read or failed nested capture corrupts the next entry.
- Oracle: From entry start through success, throw and subsequent entry trace every resolver and provider operation against the uninstrumented admission sequence, including nested rejection preserving outer events. Inspect retained references at each exit.
- Proxy risk: Matching final hashes hide extra calls.
- Evidence constraints: Observe full native sequences and retention separately from final diagnostic assertions.
- Architecture seam: Options resolution and resource provider

### A-006 — Preparation and runtime
- Verifies: D-004/policy, I-009
- Claim: Stages identify the actual failed prerequisite.
- Failure: A version error appears as a missing SDK or a limit loses its unit.
- Oracle: Drive absent, incompatible, mismatched and valid SDK and Flutter installations, missing and malformed workspace maps, spawn, exit, timeout, output and cleanup failures. Compare reported stage, configured bound, version, resource and recovery to independently arranged conditions.
- Proxy risk: Injected processes cannot establish real launch behavior.
- Evidence constraints: Separate controlled deadlines from actual installed runtime observations.
- Architecture seam: Preflight and project admission

### A-007 — Native evidence lifetime
- Verifies: D-004/state_data, I-008
- Claim: Native evidence remains scoped to its issuer.
- Failure: Cached faults acquire the wrong project or disposal drops previous work.
- Oracle: Trace cold and warm projects through every preparation, cell and close including sibling failure, listing deltas and failed disposal. Compare supplier IDs, launch and close counts to actual returned sessions and check detached results retain no compiler handles.
- Proxy risk: Public totals hide per-project work.
- Evidence constraints: Use native lifetime observation plus independent reference inspection.
- Architecture seam: Project session boundary

### A-008 — Extraction and structural attribution
- Verifies: R-004, D-004/policy, I-010
- Claim: Independent gaps have distinct evidence.
- Failure: URI arms collapse or a skipped scan implies absence.
- Oracle: Compare prepared direct exclusion and directory pruning, overlaps, syntax and conditional arms, part-owner budgets, manifest roles, facets, required probes and structural gaps to known candidates, actual URIs, section pointers, unavailable predicates and limits.
- Proxy risk: Inventories cannot prove compiler behavior.
- Evidence constraints: Use authored native projects and actual acquisition alongside finite assessment cases.
- Architecture seam: Acquisition and Assessment

### A-009 — Independent replay
- Verifies: D-005/state_data, D-005/temporal, I-009
- Claim: Every relevant failure survives replay.
- Failure: A second failure or later change disappears.
- Oracle: Trace every recorded hop and input through two separate read failures followed by a changed alias and external resource. Compare attempted sequence, resource identities, errors and false rechecked state. Repeat without collection for the first original throw. Inspect callback paths for ledger mutation and reentry.
- Proxy risk: One failure proves no continuation.
- Evidence constraints: Schedule actual mutations and independently record original routes and callback intervals.
- Architecture seam: Observed input replay

### A-010 — Preserved verdicts
- Verifies: R-007, D-005/order
- Claim: Incompleteness preserves qualified evidence.
- Failure: A late failure hides a proved violation or an early conflict admits disputed facts.
- Oracle: Compare complete clean, negative and partial runs against manually specified file assignments, project progress, surviving facts, violations and exit. Trace from Plan acceptance through each cancellation boundary, zero files, conflicting suppliers, retirement and final replay for permitted work only. Check invalid Plan stops before acquisition.
- Proxy risk: Equal exit codes conceal different verdicts.
- Evidence constraints: Distinguish early conflict and late change with independent input timelines.
- Architecture seam: Inspection.check

### A-011 — Lossless presentation
- Verifies: R-005, D-006/source_of_truth, D-006/state_data, I-011
- Claim: Text groups exactly the known consequences.
- Failure: Overlapping projects double count or pruning merges into assignment.
- Oracle: For a common fault across 200 paths, overlapping projects and unrelated errors compare expanded text fields and channel membership to JSON and counts to distinct expected paths. Check causal order, candidate IDs and every path. Inspect view lifetime during successive JSON and text renders.
- Proxy risk: Substring checks miss omissions and duplicate groups.
- Evidence constraints: Use independently enumerated affected sets and captured streams plus actual command execution.
- Architecture seam: CLI result rendering

### A-012 — Bundle identity
- Verifies: I-004
- Claim: The receipt describes the final bundle.
- Failure: Normative edits leave stale hashes.
- Oracle: Independently enumerate covered files and compare their byte digests to the published inventory after edits.
- Proxy risk: Receipt equality cannot establish diagnostic correctness.
- Evidence constraints: Use actual final bytes and the existing inventory scope.
- Architecture seam: Contract distribution

### A-013 — Evidence boundaries
- Verifies: I-007
- Claim: Acceptance distinguishes actual platform coverage.
- Failure: A skipped route is presented as verified.
- Oracle: Compare documented acceptance routes to E-028 and ensure each distinguishes native, captured, installed and skipped evidence with the required observations in A-001 through A-011.
- Proxy risk: Listing route names alone proves no coverage.
- Evidence constraints: Examine stated observations and limits independently of test names.
- Architecture seam: Acceptance specification

### A-014 — requirements.md semantic coverage
- Verifies: I-001
- Claim: The published authority covers the explanation of causes, recovery, project impact and retained findings.
- Failure: An omission or conflicting legacy rule survives the update.
- Oracle: After all edits read the entire I-001 surface. Compare the explanation of causes, recovery, project impact and retained findings against each applicable lock in I-001.Resulting authority and its contract requirement. Reject missing, weaker or contradictory instructions.
- Proxy risk: Correct runtime output and current hashes can coexist with stale guidance.
- Evidence constraints: Inspect the final normative text directly against the accepted decisions, independently of examples and generated indexes.
- Architecture seam: docs/spec/requirements.md

### A-015 — architecture.md semantic coverage
- Verifies: I-002
- Claim: The published authority covers the allocation of producer, ledger, report and CLI responsibilities including capture and release.
- Failure: An omission or conflicting legacy rule survives the update.
- Oracle: After all edits read the entire I-002 surface. Compare the allocation of producer, ledger, report and CLI responsibilities including capture and release against each applicable lock in I-002.Resulting authority and its contract requirement. Reject missing, weaker or contradictory instructions.
- Proxy risk: Correct runtime output and current hashes can coexist with stale guidance.
- Evidence constraints: Inspect the final normative text directly against the accepted decisions, independently of examples and generated indexes.
- Architecture seam: docs/spec/architecture.md

### A-016 — decision.md semantic coverage
- Verifies: I-003
- Claim: The published authority covers the code vocabulary, summary cardinality, field semantics and lossless channel projections.
- Failure: An omission or conflicting legacy rule survives the update.
- Oracle: After all edits read the entire I-003 surface. Compare the code vocabulary, summary cardinality, field semantics and lossless channel projections against each applicable lock in I-003.Resulting authority and its contract requirement. Reject missing, weaker or contradictory instructions.
- Proxy risk: Correct runtime output and current hashes can coexist with stale guidance.
- Evidence constraints: Inspect the final normative text directly against the accepted decisions, independently of examples and generated indexes.
- Architecture seam: contracts/json/decision.md

### A-017 — dart-check.md semantic coverage
- Verifies: I-005
- Claim: The published authority covers the actual options trace, cache limits, exclusion evidence and attribution fallback.
- Failure: An omission or conflicting legacy rule survives the update.
- Oracle: After all edits read the entire I-005 surface. Compare the actual options trace, cache limits, exclusion evidence and attribution fallback against each applicable lock in I-005.Resulting authority and its contract requirement. Reject missing, weaker or contradictory instructions.
- Proxy risk: Correct runtime output and current hashes can coexist with stale guidance.
- Evidence constraints: Inspect the final normative text directly against the accepted decisions, independently of examples and generated indexes.
- Architecture seam: docs/implementation/dart-check.md

### A-018 — runtime-failures.md semantic coverage
- Verifies: I-006
- Claim: The published authority covers the stage limits, independent cleanup, cancellation and every-error replay guarantees.
- Failure: An omission or conflicting legacy rule survives the update.
- Oracle: After all edits read the entire I-006 surface. Compare the stage limits, independent cleanup, cancellation and every-error replay guarantees against each applicable lock in I-006.Resulting authority and its contract requirement. Reject missing, weaker or contradictory instructions.
- Proxy risk: Correct runtime output and current hashes can coexist with stale guidance.
- Evidence constraints: Inspect the final normative text directly against the accepted decisions, independently of examples and generated indexes.
- Architecture seam: docs/implementation/runtime-failures.md

## Stop Conditions

### H-001 — Native evidence drift
- Trigger: The selected analyzer cannot expose actual include transitions without additional resolution or a change to admission.
- Invalidates: D-003, A-004, A-005, I-005
- Resolution requires: Reopen the native evidence boundary before changing the diagnostic attribution strategy.

### H-002 — Wire incompatibility
- Trigger: A binding consumer contract requires exact operational error cardinality incompatible with additional specific codes.
- Invalidates: D-002, D-006, I-003, A-003
- Resolution requires: Resolve the compatibility conflict with the product owner before changing public semantics.

## Contract Interface

- Profile: `BEHAVIOR_CHANGE`
- Obligations: `PUBLIC_API_CHANGE`, `SOURCE_OF_TRUTH_SINGULARITY`, `TEMPORAL_SURFACE_CLOSURE`, `WORK_BUDGET_CLOSURE`
- ADR Impact: none
- Sources: S-001, S-002, S-003, S-004, S-005, S-006, S-007, S-008, S-009, S-010, S-011, S-012, S-013, S-014, S-015, S-016, S-017, S-018, S-019, S-020, S-021, S-022
- Requirements: R-001, R-002, R-003, R-004, R-005, R-006, R-007, R-008
- Commitments: D-001, D-002, D-003, D-004, D-005, D-006
- Assurance: A-001, A-002, A-003, A-004, A-005, A-006, A-007, A-008, A-009, A-010, A-011, A-012, A-013, A-014, A-015, A-016, A-017, A-018
- Impacts: I-001, I-002, I-003, I-004, I-005, I-006, I-007, I-008, I-009, I-010, I-011
- Stops: H-001, H-002

## Diagrams

None: D-001 identifies the three owners and D-005 fixes their observation and publication sequence.

## Readiness Matrix

### Architecture Closure

| Concern | Status | Support refs |
| --- | --- | --- |
| owner | closed | D-001 |
| in_scope | closed | D-001 |
| out_of_scope | closed | D-001 |
| source_of_truth | closed | D-002, D-006 |
| compatibility | closed | D-002, D-006 |
| order | closed | D-003, D-005 |
| policy | closed | D-002, D-004 |
| dependency | closed | D-001 |
| state_data | closed | D-003, D-004, D-005, D-006 |
| migration_retirement | not_applicable | R-006, E-003 |
| temporal | closed | D-003, D-005 |
| atomicity | not_applicable | R-007, E-010 |
| negative_proof_fixture | not_applicable | R-003, E-002 |
| recognition | not_applicable | R-003, E-022 |

### Gate Closure

| Gate | Status | Support refs |
| --- | --- | --- |
| Owner-Level Fix | pass | D-001, A-001, E-011, E-014 |
| Ownership | pass | D-001, A-001, A-002 |
| Source-Of-Truth Singularity | pass | D-002, D-006, A-002, A-011 |
| Source-Truth Minimality | pass | D-002, D-006, E-004, E-008, A-002, A-011 |
| Boundary-Owned Policy | pass | D-002, D-004, A-001, A-006, A-008 |
| Dependency Direction | pass | D-001, A-002 |
| Outcome-Proof Fit | pass | A-001, A-002, A-003, A-004, A-005, A-006, A-007, A-008, A-009, A-010, A-011, A-012, A-013, A-014, A-015, A-016, A-017, A-018 |
| Verification | pass | A-001, A-002, A-003, A-004, A-005, A-006, A-007, A-008, A-009, A-010, A-011, A-012, A-013, A-014, A-015, A-016, A-017, A-018 |
| Future Pressure | pass | P-001, P-002 |
| Handoff Consumability | pass | CONTRACT, H-001, H-002 |
| Negative Proof And Fixture Quarantine | not_applicable | R-003, E-002 |
| State/Data Ownership | pass | D-003, D-004, D-005, D-006, A-005, A-007, A-009, A-011 |
| Sequenced Migration And Retirement | not_applicable | R-006, E-003 |
| Temporal Surface Closure | pass | D-003, D-005, A-005, A-009 |
| All-Or-Nothing Failure Boundary | not_applicable | R-007, E-010 |
| Bounded Recognition Scope | not_applicable | R-003, E-022 |

## Open Blockers

None
