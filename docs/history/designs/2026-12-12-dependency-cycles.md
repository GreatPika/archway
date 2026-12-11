---
schema: architecture-design/v5
date: 2026-12-12
commit: d733afc1e28ab7acc6e26723d75d2f55bffb265f
branch: main
disposition: READY_FOR_CONTRACT
outcome: R-001
---

# Design: Detect dependency cycles

## Basis

### Sources

| ID | Kind | Locator | Use |
| --- | --- | --- | --- |
| S-001 | user | user request | Requested behavior, file trace and confirmed solution |
| S-002 | repository | `AGENTS.md` | Authority and independent evidence rules |
| S-003 | repository | `docs/spec/requirements.md` | Permission, compiler evidence and check behavior |
| S-004 | repository | `docs/spec/architecture.md` | Current owners, import direction and publication |
| S-005 | repository | `docs/spec/acceptance.md` | Independent compiler and process evidence routes |
| S-006 | repository | `contracts/assignment/design.md` | Qualified facts, terminal replay and part relations |
| S-007 | repository | `contracts/json/decision.md` | Public policy and report semantics |
| S-008 | repository | `contracts/json/policy.schema.json` | Closed parsed policy shape |
| S-009 | repository | `contracts/json/public-result.schema.json` | Existing diagnostic fields |
| S-010 | repository | `lib/src/plan/policy_loader.dart` | Declared-cycle route and algorithm |
| S-011 | repository | `lib/src/plan/policy_schema.dart` | Executable policy shape validation |
| S-012 | repository | `lib/src/plan/policy_admission.dart` | Normalized declaration and Plan admission |
| S-013 | repository | `lib/src/plan/plan.dart` | Ownership and boundary evaluation |
| S-014 | repository | `lib/src/inspection/assessment.dart` | Terminal fact qualification and boundary caller |
| S-015 | repository | `lib/src/inspection/inspection.dart` | Final replay and result precedence |
| S-016 | repository | `lib/src/inspection/project_evidence.dart` | Adapter-neutral fact kinds and spans |
| S-017 | repository | `lib/src/plan/repository_path.dart` | Portable paths and stable text order |
| S-018 | repository | `test/module_structure_test.dart` | Executable dependency and capability enforcement |
| S-019 | repository | `contracts/json/oracle/linked.dart` | Finite diagnostic oracle |
| S-020 | repository | `test/inspection/adapter_boundary_test.dart` | Existing alternate adapter proof seam |
| S-021 | repository | `test/dart_check_process_smoke.dart` | Real executable and prepared Dart seam |
| S-022 | repository | `contracts/README.md` | Contract inventory and evidence boundaries |
| S-023 | repository | `contracts/manifest.json` | Contract inventory and version receipt |
| S-024 | repository | `docs/planning/README.md` | Active design placement |
| S-025 | prior_design | `docs/planning/designs/2026-12-02-packages-placement-and-occupancy.md` | Existing structural assessment and temporal locks |
| S-026 | repository | `.agents/rules/naming.md` | File names express primary responsibilities |
| S-027 | repository | `README.md` | Current-source user instructions |
| S-028 | repository | `CHANGELOG.md` | Unreleased behavior history |
| S-029 | repository | `lib/src/cli/cli.dart` | Check composition and transport |
| S-030 | repository | `test/dart_inspection_test.dart` | Existing real compiler proof of paired part relations |
| S-031 | repository | `lib/src/inspection/report.dart` | Inspection diagnostic factory |

### Source Coverage

| Kind | Sources or none |
| --- | --- |
| prior_design | S-025 |
| research | none |
| plan | none |
| user | S-001 |
| repository | S-002, S-003, S-004, S-005, S-006, S-007, S-008, S-009, S-010, S-011, S-012, S-013, S-014, S-015, S-016, S-017, S-018, S-019, S-020, S-021, S-022, S-023, S-024, S-026, S-027, S-028, S-029, S-030, S-031 |
| other | none |

### Evidence

| ID | Source | Locator | Observed fact |
| --- | --- | --- | --- |
| E-001 | S-002 | `lines 3-6` | Repository specifications and contracts are authoritative and conflicts block dependent work. |
| E-002 | S-002 | `lines 21-26` | Behavior changes use test-driven development. Fixture validation alone cannot establish compiler or process acceptance. |
| E-003 | S-003 | `lines 228-229` | Same-owner access is allowed, cross-owner permission is direct, and declared cycles warn. |
| E-004 | S-003 | `lines 239-243` | Path queries are policy-only. Check acquires compiler evidence and rechecks inputs. Incompleteness dominates a negative result. |
| E-005 | S-003 | `lines 249-256` | Current inspection distinguishes local, external, builtin and unresolved evidence, and preserves the distinct native source and resolved target identities. |
| E-006 | S-004 | `lines 336-343` | Plan owns validation and permission, Inspection owns common evidence evaluation, adapters supply facts, and CLI composes and renders. |
| E-007 | S-004 | `lines 352-359` | Plan has distinct schema, admission, model and loader responsibilities, and the loader appends cycle warnings after admission and local contract probes. |
| E-008 | S-004 | `lines 618-629` | An existing production graph verifier enforces directions and exact capabilities and has a distinct purpose from runtime project inspection. |
| E-009 | S-005 | `lines 338-350` | Real Dart, alias, conflict, replay and process observations have distinct acceptance meanings. |
| E-010 | S-006 | `lines 36-42` | Extraction keeps eligible contextual positives. After retirement, common Stage F reconciles facts and Stage G independently rechecks original inputs while retaining independently established findings. |
| E-011 | S-006 | `lines 65-67` | Confirmed dependencies preserve each physical source and direct target, with directed access applied separately to `part` and `part_of`. |
| E-012 | S-007 | `lines 25-38` | The current violation, warning, incomplete and invalid policy routes have defined status and exit precedence. |
| E-013 | S-007 | `line 698` | Version 2 policy is closed and self-allows normalize away. |
| E-014 | S-007 | `lines 747-754` | Raw declared cycles warn and public diagnostics carry one primary nullable path, range, project and RFC6901 pointer. |
| E-015 | S-007 | `lines 1190-1198` | Competing proved endpoints or incompatible repeated operands are withheld before policy admission. |
| E-016 | S-007 | `lines 1202-1206` | Raw input conflicts invalidate facts of all affected suppliers before projection, preserving unaffected evidence. |
| E-017 | S-008 | `lines 1095-1103` | Parsed policy has six required root fields and rejects additional undeclared fields. |
| E-018 | S-009 | `lines 210-220` | The public diagnostic object has a closed required field set. |
| E-019 | S-010 | `lines 97-105` | The loader calls its warning function before final cancellation qualification. |
| E-020 | S-010 | `lines 190-250` | Iterative Tarjan finds cyclic components. The warning lists sorted member IDs and points at the first member's original allows list. |
| E-021 | S-011 | `lines 23-37` | The executable loader rejects undeclared root keys at their own pointers. |
| E-022 | S-012 | `lines 249-255` | Admitted allows omit the source module itself and use the normal string normalization path. |
| E-023 | S-012 | `lines 302-339` | Admission constructs one Plan from the validated values before returning it. |
| E-024 | S-013 | `lines 412-424` | Local boundary evaluation classifies the target first and resolves source ownership for a known owned target in the same call. |
| E-025 | S-014 | `lines 952-960` | Assessment excludes conflict-invalidated projects and withheld repeated facts before admitting surviving facts. |
| E-026 | S-014 | `lines 1423-1457` | Admission publishes typed fact data and routes surviving local facts through boundary evaluation. |
| E-027 | S-014 | `lines 1546-1572` | The existing local boundary caller uses Plan's path permission result and reports with the original source range. |
| E-028 | S-015 | `lines 304-361` | The orchestrator projects findings, rechecks inputs, then selects incomplete before negative before clean. |
| E-029 | S-016 | `lines 244-285` | Direct facts carry a physical source, context, directive kind and full range. The vocabulary includes import, export, `part` and `part_of`. |
| E-030 | S-016 | `lines 288-302` | A resolved local target supplies its canonical URI, repository path when representable, and alias path when applicable. |
| E-031 | S-017 | `lines 3-23` | Portable path validation permits names containing the Unicode arrow used for chain separation. |
| E-032 | S-017 | `lines 97-107` | Repository text comparison is stable Unicode code-point order. |
| E-033 | S-018 | `lines 142-164` | Plan may import Plan libraries. Inspection may import Plan, Inspection and I/O libraries subject to additional direction and capability checks. |
| E-034 | S-018 | `lines 169-194` | SDK capabilities including `dart:convert` are granted to specific production libraries. |
| E-035 | S-018 | `lines 404-436` | The verifier maps named Assessment and native libraries to reachability families. |
| E-036 | S-019 | `lines 182-226` | The linked comparison currently derives expected findings from report facts and checks the violations multiset for its modeled scopes. |
| E-037 | S-020 | `lines 501-647` | A bound alternate adapter already reaches real common check and replay, with its production CLI counterpart rejected. |
| E-038 | S-021 | `lines 92-140` | The process driver selects a real executable and SDK and writes a prepared source fixture independently. |
| E-039 | S-022 | `lines 51-58` | Contract amendments require a refreshed inventory, SHA-256 receipt and applicable revision changes. |
| E-040 | S-023 | `lines 2-12` | The receipt records both schema versions, design and artifact revisions and per-file digests. |
| E-041 | S-024 | `lines 8-12` | Direct dated Markdown children register active designs. |
| E-042 | S-025 | `lines 199-206` | The selected structural design relies on Inspection-owned immutable evidence and independent replay. |
| E-043 | S-026 | `lines 72-92` | Production and test filenames follow primary responsibility, owner placement and compatibility. |
| E-044 | S-027 | `lines 166-182` | The current-source README describes the bounded behavior of check for users. |
| E-045 | S-028 | `lines 1-15` | The Unreleased section records observable changes in the policy and command behavior. |
| E-046 | S-029 | `lines 55-69` | The check branch binds the concrete Dart adapter, calls common Inspection and writes the returned report. |
| E-047 | S-030 | `lines 375-439` | The real Dart cases assert both physical part relations and their independent boundary outcomes. |
| E-048 | S-031 | `lines 26-44` | Inspection already creates diagnostics with one structured source location and a message. |

### Requirements

| ID | Kind | Statement | Basis | Open shape |
| --- | --- | --- | --- | --- |
| R-001 | outcome | Make check fail on confirmed code cycles between modules and on file cycles within a module when explicitly enabled. Warn with `POLICY_CYCLE` for a cycle in declared allows. Use shared detection across adapters and show a closed chain with per-edge locations. | S-001, E-003, E-004 | Internal representations and representative test data are open within the decisions below. |
| R-002 | user_decision | Apply the accepted split between mandatory module cycles, opt-in file cycles using `intra_module_file_cycles: true` and advisory allows cycles. Count forward part inclusion for cycles and treat the reverse part-of relation as membership for this predicate. Show one actual closed chain per cyclic group with a location for each edge. | S-001, E-011, E-020, E-029 | Private function, type and file decomposition can vary within the fixed owner and output semantics. |
| R-003 | repository_rule | Preserve the authority split and stage boundaries. Use admitted facts after conflict reconciliation, preserve independent input replay, distinguish fixture, compiler and process acceptance, and publish amended contract files with their current receipt. | E-001, E-002, E-006, E-008, E-009, E-010, E-015, E-016, E-039, E-040, E-042 | Evidence tooling and concrete fixtures remain open within each required seam. |
| R-004 | constraint | Keep policy V2 and JSON2 with existing permission decisions, counts, coverage, status precedence and command routes. Existing policy files require no rewrite. The intentional new result is a code-cycle violation from check. | S-001, E-003, E-004, E-012, E-013, E-014, E-017, E-018 | The private handoff record and rendering implementation remain open within the declared diagnostic contract. |
| R-005 | exclusion | Scope the change to Archway's current analyzed dependencies. New language support, resolver behavior, cross-language runtime semantics, an embedding API or delivery mode, and source-dependency analysis by policy-only commands are outside the change. | S-001, E-004, E-005, E-006, E-046 | A future adapter may supply the same confirmed fact vocabulary through its own supported recognition. |
| R-006 | constraint | Record the traced current files and proposed placements for the next contract in the active design directory. Derive private source and test names from their actual responsibilities. | S-001, E-027, E-033, E-035, E-037, E-038, E-041, E-043, E-047 | Proposed private paths and local decomposition remain open if the owning seam and exact proof are preserved. |
| R-007 | constraint | The additive policy option has no data rewrite or persistent state transition. The added terminal assessment performs pure work before existing output publication and has no write or new irreversible operation. | S-001, E-010, E-012, E-019, E-023, E-028 | Optional use with older executables is handled by upgrade-before-opt-in guidance. |

## Future Pressures

| ID | Pressure | Basis | Treatment | Closure refs | Accepted cost or risk |
| --- | --- | --- | --- | --- | --- |
| P-001 | Additional adapter vocabularies could otherwise create a separate cycle implementation or classify reverse membership inconsistently. | R-001, R-005, E-006, E-029, E-037 | absorbed | D-001, D-003, D-006, A-001, A-008 | Future fact kinds must supply an understood dependency direction at the common boundary. A concrete adapter remains separate work. |
| P-002 | Dense or deeply connected graphs can produce many elementary cycles and repeated directive occurrences. | R-002, E-020, E-026 | absorbed | D-003, A-005 | One deterministic witness is shown per cyclic component. Repairing that witness may reveal another cycle in the same original group on a subsequent check. |
| P-003 | An older V2 loader rejects a policy containing the new key. | E-017, E-021, R-004 | absorbed | D-002, I-012, A-012 | Operators upgrade before adding the key. Existing policies without the key need no edits. |

## Decision Register

### D-001 — Shared detection and owner boundaries
- Concerns: `form`, `owner`, `in_scope`, `out_of_scope`, `source_of_truth`, `dependency`
- Lock: This behavior change adds one pure directed-cycle algorithm under Plan. Plan supplies declared adjacency and owns its loader warnings. Common Inspection supplies the two code projections and owns their evidence and violations. Plan ownership classifications and qualified direct facts are the sole inputs for code-edge eligibility. CLI passes through the existing result and adapters supply the existing facts. Keep the import direction in E-006 and E-033, with the graph leaf independent of loaders, Inspection and adapters. Apply the scope exclusion in R-005.
- Open: Place the pure operation at `lib/src/plan/dependency_cycles.dart` and its direct tests at `test/plan/dependency_cycles_test.dart` in the working projection. Private callable names, transient traversal representation and comparable test layouts stay open.
- Basis: R-001, R-003, R-005, R-006, E-006, E-008, E-020, E-027, E-033, E-034
- Depends on: none
- Contract targets: `classification`, `owner`, `scope`, `source_of_truth`, `dependency`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: Plan already owns stack-safe declared-cycle detection. Extracting its graph operation preserves one implementation and keeps terminal assessment free of loader dependencies.

### D-002 — Policy setting and admission
- Concerns: `policy`, `recognition`, `compatibility`
- Lock: Plan owns the strict optional V2 root boolean `intra_module_file_cycles`. Omission and `false` disable the intra-module projection. `true` enables it for the current Plan generation. A non-boolean, including null, fails the closed shape at `/intra_module_file_cycles` before Plan publication or adapter admission. Validate the key at the existing root admission and keep the same immutable selection in the published Plan. Preserve all other root grammar, policy version and policy-only projections. Upgrade the executable before using the new key with a previously accepted policy.
- Open: Adapt `lib/src/plan/policy_schema.dart`, `policy_admission.dart` and `plan.dart` through their existing owner seams. Extend `test/plan_test.dart` and the public contract suite for strict YAML and parsed JSON shape. Local field access and fixture representation remain open.
- Basis: R-001, R-002, R-003, R-004, R-007, E-013, E-017, E-021, E-023
- Depends on: D-001
- Contract targets: `policy`, `recognition`, `compatibility`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: One optional value at the existing owner expresses the only cycle setting without adding a second configuration owner.

### D-003 — Qualified code projections and bounded lifetime
- Concerns: `state_data`, `order`, `temporal`, `policy`
- Lock: At terminal Stage F common Assessment consumes only positive local dependency facts surviving raw invalidation and repeated-endpoint reconciliation. Project the union across projects and confirmed conditional alternatives. Reuse the already determined source and target owners from the existing target-first Plan call, including dependencies that independently violate access. Accept confirmed import, export and forward part facts irrespective of `type_only`. The reverse `part_of` remains a boundary fact under E-011. Skip builtin, external, unresolved, outside, excluded and unowned endpoints in the cycle graphs. Add an edge between distinct module IDs for a cross-owner fact. Under D-002 add an edge between distinct canonical repository file paths for a same-owner fact. Use the direct target and physical source, with no transitive, declaration or alias-derived edge. Store one representative original fact and its project per directed pair, ranked by source path, numeric start line and column, numeric end line and column, project ID and context ID, applying E-032 to text. Equal ranks are equivalent for emitted evidence. Build and consume the indexes synchronously inside this terminal assessment, following compiler retirement and qualification. Produce graph verdicts in this assessment before G. Do not open the opt-in graph when disabled. The existing boundary and report lifecycle may continue to independent replay and cancellation handling without reopening the indexes or reacquiring facts. A previously invalidated supplier cannot add an edge. An independent late input change or cancellation changes completeness and preserves the already established findings under E-010 and E-028. Discard derived graph state after projection. Use the existing iterative Tarjan approach in the common operation over deduplicated adjacency. For each cyclic component choose its least vertex and least internal successor using E-032. Find a directed return path by forward breadth-first search inside that component, using the least predecessor at the preceding distance on ties. Finish at the chosen start and reconstruct the witness from actual edges. Bound graph work by one admission visit per surviving fact and linear traversal in indexed vertices and distinct directed pairs, plus text comparisons. Use linear vertex scratch for traversal and extraction. Keep only the caller's compact adjacency and avoid adjacency copies, reverse graphs, neighborhood sorts, extra I/O and graph work displaced to acquisition, final replay, policy queries or later invocations. The declared graph route in D-004 is the existing policy-only exception.
- Open: Extend the existing result in `lib/src/plan/plan.dart` to expose the source owner already classified by the local permission path. Route surviving facts from `lib/src/inspection/assessment.dart` into the proposed `lib/src/inspection/code_dependency_cycles.dart`. Extend `test/inspection/assignment_test.dart` for qualified evidence and `test/inspection/adapter_boundary_test.dart` for alternate and cross-project evidence. Callback, index, queue and iterator shapes are open within the work and lifetime bounds.
- Basis: R-001, R-002, R-003, R-004, R-006, E-005, E-010, E-011, E-015, E-016, E-024, E-025, E-026, E-027, E-028, E-029, E-030, E-032, E-042
- Depends on: D-001, D-002
- Contract targets: `state_data`, `order`, `temporal`, `policy`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: Positive facts suffice to prove a cycle. Terminal aggregation reuses their existing qualification and ownership decisions, and forward search produces an actual stable witness with bounded state.

### D-004 — Declared cycle warnings
- Concerns: `policy`
- Lock: Use D-001's operation and the deterministic witness rule of D-003 on the existing normalized raw allows graph in the loader's current warning phase. Preserve normalized-away self allows, direct permissions, raw grants hidden by layers, and existing cancellation qualification. Emit one `POLICY_CYCLE` warning per cyclic component, without making the declared graph a condition of Plan validity. Use the least witness vertex's original `/nodes/i/allows` as the primary pointer. Show the closed chain and each source module's original allows-list pointer with its target ID. Policy-only commands continue to use only the loader warnings. Code facts and project acquisition are unnecessary for this route.
- Open: Rework `lib/src/plan/policy_loader.dart` and its existing warning tests in `test/plan_test.dart`. Local rendering helpers and iteration records remain open within the original warning phase.
- Basis: R-001, R-002, R-004, E-003, E-007, E-013, E-014, E-019, E-020, E-022
- Depends on: D-001, D-003
- Contract targets: `policy`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: The declared graph answers what policy grants. The code graphs answer what dependencies exist. Both require the same cycle operation and distinct factual inputs.

### D-005 — Code violations and public transport
- Concerns: `compatibility`
- Lock: Emit one `MODULE_DEPENDENCY_CYCLE` or `INTRA_MODULE_FILE_CYCLE` error per cyclic component of the respective code graph. Display the actual simple directed chain with its first vertex repeated at the end and the selected evidence for each transition in chain order. Each transition carries the source file and complete 1-based start and end line and column. JSON-quote filename tokens in the message so allowed delimiters and Unicode arrows round-trip. Set structured path, range and project from the first transition. Use null rule pointer for the mandatory module cycle and `/intra_module_file_cycles` for the opt-in file cycle. Retain warnings in their existing channels and code errors in violations. Apply E-012, E-018 and E-028 so a complete finding returns negative/1 and an incomplete invocation retains qualified findings under incomplete/2. Preserve JSON2 shape, fact output, observed counts and coverage, and retain independent access violations.
- Open: Render the new code findings through the existing inspection diagnostic factory from the assessment projection. Extend `test/dart_inspection_test.dart` and `test/dart_check_process_smoke.dart` to trace real spans, options and exit codes. Local message phrasing and structuring of cases are open within the closed-chain and exact evidence contract.
- Basis: R-001, R-002, R-004, E-012, E-014, E-018, E-028, E-029, E-031, E-038, E-044, E-045, E-046, E-048
- Depends on: D-002, D-003, D-004
- Contract targets: `compatibility`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: One bounded finding per cyclic group preserves the existing transport while showing enough evidence to reproduce each displayed transition.

### D-006 — Independent checks and fixture quarantine
- Concerns: `negative_proof_fixture`
- Lock: Finite cases enter at the linked contract boundary with an independently authored fact inventory for cycle-specific scenarios. Verify it against the supplied report before judging cycle results. Derive the expected cyclic groups by independent reachability over eligible pairs, and then verify the whole matched result including closed direction, exact representative evidence and the primary location. Reject a missing fact with a missing finding, a fabricated or omitted edge proof, extra or missing findings, unclosed chains, incorrect pointers and disabled intra-module findings. These finite inputs provide no production recognition, analyzer provenance or command delivery proof. Keep alternate injected facts on the existing test-only binding, and use independently authored source and policy for real compiler and executable evidence.
- Open: The working projection adds `contracts/json/oracle/dependency_cycles.dart`, connects it from `contracts/json/oracle/linked.dart`, and extends `test/contracts/public_contract_test.dart` using inline, independently authored cycle inputs. Concrete representation and evidence capture remain open.
- Basis: R-001, R-003, R-005, R-006, E-002, E-009, E-036, E-037, E-038, E-047
- Depends on: D-003, D-004, D-005
- Contract targets: `negative_proof_fixture`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: A linked oracle derived only from reported edges could miss simultaneous removal of an edge and its diagnostic.

## Impact Register

### I-001 — Product behavior
- Action: update
- Surface: `docs/spec/requirements.md`
- Required by: D-002, D-003, D-004
- Resulting authority: R-001, R-002
- Contract requirement: Record the distinct code, opt-in file and declared-allow outcomes and resolve the existing warning wording against D-002 through D-004.

### I-002 — Owner and lifecycle map
- Action: update
- Surface: `docs/spec/architecture.md`
- Required by: D-001, D-003
- Resulting authority: D-001, D-003
- Contract requirement: Document the shared solver, separately owned graph inputs and invocation-local terminal evaluation and retain the existing adapter and replay boundaries.

### I-003 — Machine semantics
- Action: update
- Surface: `contracts/json/decision.md`
- Required by: D-002, D-004, D-005, D-006
- Resulting authority: D-002, D-004, D-005, D-006
- Contract requirement: Specify admission, ordering, graph eligibility by reference to its owner, per-edge evidence, pointers, finding categories and status outcomes. Record the finite oracle boundary and retain the existing JSON2 schema.

### I-004 — Parsed policy shape
- Action: update
- Surface: `contracts/json/policy.schema.json`
- Required by: D-002
- Resulting authority: D-002
- Contract requirement: Admit only the optional root boolean of D-002. Keep the required set, portable path pattern and closed root validation.

### I-005 — Confirmed dependency interpretation
- Action: update
- Surface: `contracts/assignment/design.md`
- Required by: D-003
- Resulting authority: D-003
- Contract requirement: Record the F-stage qualified code projection, the forward inclusion and reverse membership distinction for cycle evaluation and the existing independent boundary checks.

### I-006 — Acceptance routes
- Action: update
- Surface: `docs/spec/acceptance.md`
- Required by: D-006
- Resulting authority: D-006
- Contract requirement: Specify the separate graph, neutral evidence, compiler, executable and finite contract proof limits and the direct cases in the Assurance Register. State their respective acceptance criteria without attributing execution to the design.

### I-007 — Executable import boundary
- Action: update
- Surface: `test/module_structure_test.dart`
- Required by: D-001
- Resulting authority: D-001
- Contract requirement: Keep new production libraries within existing owners. Apply the Assessment reach rules to the cycle projection and grant the exact standard encoding capability needed for quoted evidence to the rendering library. Keep the owner's existing rejection of unauthorized directions and capabilities.

### I-008 — Executable policy admission
- Action: update
- Surface: Plan's root validation, typed admission and immutable configuration in `lib/src/plan/policy_schema.dart`, `lib/src/plan/policy_admission.dart` and `lib/src/plan/plan.dart`
- Required by: D-002
- Resulting authority: D-002
- Contract requirement: Implement D-002 at the existing owning entry and consume its value directly for file-cycle selection.

### I-009 — Executable graph evaluation
- Action: update
- Surface: The declared-warning path at `lib/src/plan/policy_loader.dart`, the local ownership handoff in `lib/src/plan/plan.dart`, and the terminal fact route in `lib/src/inspection/assessment.dart`, with the working leaf placements in D-001 and D-003
- Required by: D-001, D-003, D-004, D-005
- Resulting authority: D-001, D-003, D-004, D-005
- Contract requirement: Route both owners through the one solver, preserve original evidence and existing publication, and retire the loader's component-only warning traversal in the same change.

### I-010 — Finite linked evidence
- Action: update
- Surface: `contracts/json/oracle/linked.dart` and the cycle oracle contribution proposed in D-006
- Required by: D-006
- Resulting authority: D-006
- Contract requirement: Add independent judgment of cycles alongside the linked checks for current violations. Pin separately supplied facts in the cycle cases and observe each diagnostic's claimed transition and coordinates.

### I-011 — Contract receipt
- Action: update
- Surface: `contracts/manifest.json`
- Required by: D-006
- Resulting authority: R-003
- Contract requirement: Refresh the receipt for the final amended and added contract files after I-003 through I-005 and I-010. Advance applicable design and artifact revisions and retain policy and response version fields per E-039.

### I-012 — User opt-in and upgrade guidance
- Action: update
- Surface: `README.md`
- Required by: D-002, D-005
- Resulting authority: D-002, D-005
- Contract requirement: In the current-source check guidance, show the Boolean example, default, mandatory cross-module behavior and upgrade-before-opt-in constraint. Link to the authoritative semantics in I-003.

### I-013 — Unreleased result change
- Action: update
- Surface: `CHANGELOG.md`
- Required by: D-005
- Resulting authority: D-005
- Contract requirement: Record that a complete check of an existing policy now reports negative for a confirmed module cycle. Mention the optional file rule and the existing warning class for allows.

## Assurance Register

### A-001 — Production owner direction
- Verifies: D-001/owner, D-001/source_of_truth, D-001/dependency, I-002, I-007
- Claim: The two judgments use one common algorithm under the intended production import directions.
- Failure: The adapter decides cycles, Plan reaches Inspection, or the two owners have separate detection implementations.
- Oracle: Trace from policy load and the common check boundary to their actual qualified inputs and graph invocation. Inspect the complete admitted production import graph for forbidden reach, verify the shared evaluation operation on both real routes, and compare the named owner map with the executing architecture.
- Proxy risk: A file name or successful feature test can conceal a second detector or forbidden reach.
- Evidence constraints: Observe production routes and real admitted imports. Demonstrate rejection of an unauthorized acquisition or adapter-to-evaluation edge independently of the valid graph.
- Architecture seam: Plan loader and common terminal Assessment with the existing module-structure verifier.

### A-002 — Policy shape and published value
- Verifies: D-002/policy, D-002/recognition, D-002/compatibility, I-004, I-008
- Claim: The policy option has exactly the selected default and closed type.
- Failure: Null or coerced values are accepted, omission enables the graph, or invalid policy starts native acquisition.
- Oracle: Admit independently authored V2 policies with omission, false, true, null, string, integer and unknown key. Observe the executable admission and parsed schema domains directly. Confirm exact invalid pointer and no adapter admission on rejection. Use a known same-owner file cycle to discriminate the values in complete reports.
- Proxy risk: Schema acceptance alone can conceal a loader mismatch or an unused setting.
- Evidence constraints: Use the declared input operations with an unchanged fixture corpus and observe real adapter entry for the rejection boundary.
- Architecture seam: Closed Plan admission and the check option consumer.

### A-003 — Code graph eligibility
- Verifies: R-001, D-003/policy, D-005/compatibility, I-001, I-005, I-009
- Claim: Code cycles follow the approved graph projections and respect option and access independence.
- Failure: A declared grant creates a code edge, a denied confirmed dependency disappears, a wrong target builds a cycle, or ordinary paired parts fail as a cycle.
- Oracle: Observe actual check facts and findings against independently authored occurrences for a complete module cycle, cross-project union, optional file cycle, open chain, parallel witnesses, distinct cyclic groups, excluded and unowned or outside targets, named or unresolved targets, canonical aliases and confirmed conditional arms. Assert the selected facts and chain, the exact code findings and separate access findings. Include paired parts both within and across owners and reject a same-file candidate as an intra-module cycle.
- Proxy risk: A fatal or incomplete report without matching code and proof can pass a status-only check.
- Evidence constraints: Use controlled neutral facts to distinguish admission and graph policies and real Dart inputs for resolution, conditional and part claims. Independently author the expected facts and accepted representative ordering. A neutral part case can exercise a forward edge without asserting unsupported Dart syntax.
- Architecture seam: Common terminal graph assessment at the existing check boundary.

### A-004 — Pre-projection qualification and final replay
- Verifies: D-003/order, D-003/temporal
- Claim: Raw conflict and repeat reconciliation precede graph admission. Independent final replay can change completeness while preserving independently established findings.
- Failure: A raw-invalidated or disputed supplier forms a cycle, or a late mutation drops a previously established cycle or bypasses input replay.
- Oracle: Supply independently conflicting original observations and separately conflicting repeated positive endpoints. In each case observe exclusion of the would-be closing edge and retention of a disjoint proved cycle. In an independent run deliver a real input change at final replay or cancellation with a qualified cycle. Observe terminal order, original-route reobservation, retained finding and incomplete/2, with no reopened extraction or reassignment.
- Proxy risk: A final incomplete status can conceal evaluation of a withheld edge or work performed after retirement.
- Evidence constraints: Independently observe fixture admission, retirement, reconciliation effects and original-route replay across the invocation. Include a clean control with the same admitted edges.
- Architecture seam: Existing observation merge, terminal Assessment and independent replay.

### A-005 — Bounded graph work and lifetime
- Verifies: D-003/state_data
- Claim: Cycle work is linear in qualified admissions and indexed graph size, within the lifetime of the owning stage.
- Failure: The implementation retains all operands, enumerates elementary cycles, scans whole adjacency per component, retains graph state across checks or works on the opt-out graph.
- Oracle: Observe actual graph and acquisition work across sparse, dense, deep, repeated-edge and independent-component inputs for both policy and check. Distinguish original admitted fact visits, index keys, edge traversals and peak scratch with the bounds in D-003. Observe creation, release and phase placement, including off/on runs and a subsequent invocation. Confirm no additional native observation or replay work.
- Proxy risk: Equal report size, elapsed time or counting only yielded witnesses can hide excessive work or duplicate state.
- Evidence constraints: Temporary independent instrumentation must observe real operations and retained graph state without adding a long-lived test or production registry. No claim of native work reduction follows solely from a finite graph exercise.
- Architecture seam: Pure solver and invocation-local terminal cycle projection.

### A-006 — Declared warning independence
- Verifies: D-004/policy, I-001, I-009
- Claim: Declared cyclic permissions remain valid with truthful warnings.
- Failure: Warning output lists nonexistent transitions, loses layer-denied raw grants, warns for a normalized self-allow, or changes policy-only status.
- Oracle: Load a policy with an independently specified directed cycle whose sorted member list is not an actual path, a second cyclic component, an acyclic tail, a self-allow and a layer-denied raw grant. Compare the reported paths and pointers with the original declarations. Invoke policy-only routes to observe warning transport, exit and no source or SDK acquisition. Include a check with cyclic allows and acyclic code.
- Proxy risk: The code and count of warnings alone cannot prove a real chain or distinguish code and declared graphs.
- Evidence constraints: Observe accepted policy declarations and real load and selected CLI routes. Use explicit expected transitions and original list pointers.
- Architecture seam: Plan loader and ordinary policy warning transport.

### A-007 — Diagnostic evidence and process outcome
- Verifies: D-005/compatibility, I-003
- Claim: The observable diagnostic exposes real proof for the whole chain in the current JSON2 shape.
- Failure: An unclosed or fabricated transition, incorrect full span, wrong primary project or pointer, ambiguous filename quoting or an incorrect CLI exit reaches a user.
- Oracle: On independently authored real code, read the actual process streams and exit. Check negative/1 for complete cycles and incomplete/2 with retained findings on its qualified case, current envelope, each full coordinate and transition, primary attribution, and the distinct module and opt-in pointers. Check an allowed name with a Unicode arrow or delimiter and match the decoded token to the original source. Compare the machine contract wording with the three agreed routes and transports.
- Proxy risk: A schema-valid string or captured in-process stream misses attribution, process framing or the actual OS exit.
- Evidence constraints: Finite variants can challenge rendering and negative evidence. Actual compiled or installed invocation is required for the corresponding process claim and real compiler evidence for coordinates. Keep those routes separately attributed.
- Architecture seam: Existing inspection diagnostic factory and executable response boundary.

### A-008 — Independent finite result judgment
- Verifies: D-006/negative_proof_fixture, I-010
- Claim: The linked oracle detects both incorrect cycle judgment and removal of its evidence within its stated model.
- Failure: Simultaneous loss of an edge and diagnostic, a false chain, a malformed span or a duplicate escapes validation, or fixture inputs enter production recognition.
- Oracle: Observe acceptance of independently authored correct cases and rejection of each corruption in D-006, including delimiter paths. Challenge the real production composition with the alternate test format and observe the current adapter rejection before acquisition. Inspect the finite layer's dependencies to confirm its oracle is independent of the production solver.
- Proxy risk: Reusing the production traversal or trusting a generated edge inventory can repeat the implementation error in the oracle.
- Evidence constraints: Use a separate finite reachability model and authored expected input facts. Keep the alternate adapter guarded by the test-only binding. Keep compiler and process claims with A-003 and A-007.
- Architecture seam: Linked result and policy comparison and the existing neutral adapter binding.

### A-009 — Receipt integrity
- Verifies: I-011
- Claim: The final receipt accounts for current contract bytes and revisions.
- Failure: Amended contract input or new oracle file is missing from the inventory or recorded with a stale hash or version.
- Oracle: Independently enumerate the admitted contract files and recompute their digests against the saved receipt after all bundle amendments. Compare version and revision fields with E-039 and the actual transition.
- Proxy risk: A successful schema check alone proves neither inventory completeness nor freshness.
- Evidence constraints: Observe actual bundle bytes and keep receipt evidence separate from schema semantics and execution.
- Architecture seam: Existing contract receipt validator.

### A-010 — Durable acceptance obligations
- Verifies: I-006
- Claim: Future acceptance requires distinct direct evidence for every new behavior boundary.
- Failure: The specification treats a linked fixture, source run or a status-only process run as interchangeable proof of the complete feature.
- Oracle: Compare the updated acceptance authority with the independent graph, evidence qualification, Plan, compiler and process claims in A-002 through A-008. Require each route and its proof limits to remain identifiable.
- Proxy risk: Linking a test directory says nothing about the claimed observation and conditions.
- Evidence constraints: Inspect final normative acceptance text against the selected rules and the new durable proof surfaces.
- Architecture seam: Repository acceptance specification.

### A-011 — Unreleased behavior history
- Verifies: I-013
- Claim: Upgrade readers can identify the intentional negative result for existing policies.
- Failure: Changelog prose presents cross-module detection as opt-in or treats declared cycles as a failing result.
- Oracle: Read the Unreleased entry against D-002, D-004 and D-005 and compare the stated status with real process evidence from A-007.
- Proxy risk: A general cycle-feature headline can leave readers unaware of a breaking check result.
- Evidence constraints: Read the exact current entry without using it as evidence of process execution.
- Architecture seam: Existing changelog.

### A-012 — Operator guidance
- Verifies: I-012
- Claim: The current-source user instructions provide a usable opt-in and state the upgrade rule.
- Failure: The sample fails admission, inverts the default, or directs an old loader to read the new key.
- Oracle: Follow the documented YAML setting in a prepared cyclic same-owner case and observe the active result and documented default when omitted. Compare the link and upgrade qualification with the closed admission rule of D-002.
- Proxy risk: A correct example without its version and treatment boundary can mislead users of older executables.
- Evidence constraints: The sample is read from the final guide. The authoritative rule and exact pointer remain sourced by I-003 and I-004.
- Architecture seam: Current-source README and normal policy admission.

## Stop Conditions

### H-001 — Evidence or adapter boundary changes
- Trigger: A supported relation requires a different canonical endpoint, qualification epoch or meaning of reverse membership, or previously qualified edges cannot be consumed at the existing Assessment boundary.
- Invalidates: D-003, D-005, D-006, A-003, A-004, A-008, I-005, I-009
- Resolution requires: Re-establish accepted eligibility and temporal semantics with Plan and Inspection, and derive direct evidence before contract authoring continues.

### H-002 — Result or resource contract changes
- Trigger: A current authority requires structured per-edge fields, all elementary cycles, a new writer/dialect or work beyond the accepted bounded graph and diagnostics contract.
- Invalidates: D-002, D-003, D-005, A-002, A-005, A-007, I-003, I-004
- Resolution requires: Resolve the affected product and compatibility choices and revisit the work bound and output proof before changing architecture.

## Contract Interface

- Profile: `BEHAVIOR_CHANGE`
- Obligations: `PUBLIC_API_CHANGE`, `NEGATIVE_PROOF_AND_FIXTURE_QUARANTINE`, `TEMPORAL_SURFACE_CLOSURE`, `SOURCE_OF_TRUTH_SINGULARITY`, `WORK_BUDGET_CLOSURE`
- ADR Impact: none
- Sources: S-001, S-002, S-003, S-004, S-005, S-006, S-007, S-008, S-009, S-010, S-011, S-012, S-013, S-014, S-015, S-016, S-017, S-018, S-019, S-020, S-021, S-022, S-023, S-024, S-025, S-026, S-027, S-028, S-029, S-030, S-031
- Requirements: R-001, R-002, R-003, R-004, R-005, R-006, R-007
- Commitments: D-001, D-002, D-003, D-004, D-005, D-006
- Assurance: A-001, A-002, A-003, A-004, A-005, A-006, A-007, A-008, A-009, A-010, A-011, A-012
- Impacts: I-001, I-002, I-003, I-004, I-005, I-006, I-007, I-008, I-009, I-010, I-011, I-012, I-013
- Stops: H-001, H-002

## Diagrams

None: D-001 separates the two owner routes and D-003 states the terminal ordering and state lifetime.

## Readiness Matrix

### Architecture Closure

| Concern | Status | Support refs |
| --- | --- | --- |
| owner | closed | D-001 |
| in_scope | closed | D-001 |
| out_of_scope | closed | D-001 |
| source_of_truth | closed | D-001 |
| compatibility | closed | D-002, D-005 |
| order | closed | D-003 |
| policy | closed | D-002, D-003, D-004 |
| dependency | closed | D-001 |
| state_data | closed | D-003 |
| migration_retirement | not_applicable | R-007, E-013, E-023 |
| temporal | closed | D-003 |
| atomicity | not_applicable | R-007, E-010, E-028 |
| negative_proof_fixture | closed | D-006 |
| recognition | closed | D-002 |

### Gate Closure

| Gate | Status | Support refs |
| --- | --- | --- |
| Owner-Level Fix | pass | D-001, R-001, A-001 |
| Ownership | pass | D-001, A-001 |
| Source-Of-Truth Singularity | pass | D-001, A-001 |
| Source-Truth Minimality | pass | D-001, R-003, A-001 |
| Boundary-Owned Policy | pass | D-002, D-003, D-004, A-002, A-003, A-006 |
| Dependency Direction | pass | D-001, A-001 |
| Outcome-Proof Fit | pass | A-001, A-002, A-003, A-004, A-005, A-006, A-007, A-008, A-009, A-010, A-011, A-012 |
| Verification | pass | A-001, A-002, A-003, A-004, A-005, A-006, A-007, A-008, A-009, A-010, A-011, A-012 |
| Future Pressure | pass | P-001, P-002, P-003 |
| Handoff Consumability | pass | CONTRACT, H-001, H-002 |
| Negative Proof And Fixture Quarantine | pass | D-006, A-008 |
| State/Data Ownership | pass | D-003, A-005 |
| Sequenced Migration And Retirement | not_applicable | R-007, E-013, E-023 |
| Temporal Surface Closure | pass | D-003, A-004 |
| All-Or-Nothing Failure Boundary | not_applicable | R-007, E-010, E-028 |
| Bounded Recognition Scope | pass | D-002, A-002 |

## Open Blockers

None
