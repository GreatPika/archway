# Change Contract

## Goal

Archway uses shared directed cycle detection for declared allows and confirmed code dependencies. Check fails on module cycles and, when opted in, on file cycles within individual modules. Declared cycles warn through Plan. Each finding shows one actual closed path per cyclic component and its original per-edge evidence. The current policy and result versions, adapter boundary, access decisions and incomplete-result precedence are preserved.

## Source Inputs

| Category | Source ID | Location or authority |
| --- | --- | --- |
| Design | `cycles-design` | docs/history/designs/2026-12-12-dependency-cycles.md |
| Research | none | none |
| PLAN | none | none |
| Other | `request` | user request |
| Other | `repository-rules` | AGENTS.md |
| Other | `repo-verification` | .agents/rules/verification.md |
| Other | `test-protection` | .agents/rules/testing.md |
| Other | `planning-lifecycle` | docs/planning/README.md |
| Other | `bundle-rules` | contracts/README.md |
| Other | `dart-evidence` | docs/implementation/dart-check.md |

## Classification

Profile: `BEHAVIOR_CHANGE`
Obligations: `PUBLIC_API_CHANGE`, `NEGATIVE_PROOF_AND_FIXTURE_QUARANTINE`, `TEMPORAL_SURFACE_CLOSURE`, `SOURCE_OF_TRUTH_SINGULARITY`, `WORK_BUDGET_CLOSURE`

## Decision Trace

| Decision ID | Independent failure family | Source decision | Contract location | Acceptance or evidence target |
| --- | --- | --- | --- | --- |
| `declared-warning-proof` | Reported allows members do not form an actual warning chain | cycles-design R-001, R-002, D-004, A-006 and I-001/I-009 | Unit 1, warning route | `declared-warning-evidence` |
| `declared-warning-isolation` | Declared permissions trigger code failure or source work on policy routes | cycles-design R-004, D-004, A-006 | Unit 1, policy-only transport and check control | `warning-channel-evidence` |
| `common-solver-bound` | Declaration traversal scales with enumerated paths or adjacency copies | cycles-design D-001, D-003, D-004, A-005 and P-002 | Unit 1, declared route and Work Budget And Cost Displacement | `declared-work-evidence` |
| `canonical-witness` | Deep traversal fails or changing neighbor order changes the chosen path | cycles-design D-001, D-003, A-005 | Unit 1, pure directed graph | `pure-graph-evidence` |
| `independent-finite-proof` | A wrong module report or simultaneous edge and finding omission escapes linked validation | cycles-design D-006, A-008, I-003, I-006 and I-010 | Unit 2, independent model | `finite-module-evidence` |
| `finite-opt-in-proof` | Linked comparison accepts a false file finding when the rule is disabled | cycles-design D-002, D-006 and A-008 | Unit 4, both option states | `finite-file-evidence` |
| `bundle-receipt-freshness` | Amended owner or added oracle is absent or stale in the receipt | cycles-design R-003, I-011, A-009 and E-039 | Order Constraints and Unit 2, receipt rule applies to every bundle edit | `receipt-evidence` |
| `owner-direction` | An adapter decides cycles, owners use different detectors or forbidden imports become reachable | cycles-design D-001, A-001, I-002 and I-007 | Unit 3, production graph and both active callers | `owner-direction-evidence` |
| `confirmed-module-graph` | Module cycles use incorrect endpoints, permissions, directive kinds or project partitions | cycles-design R-001, R-002, D-003, A-003, I-001, I-005 and I-009 | Unit 3, neutral eligibility | `module-graph-evidence` |
| `real-compiler-cycle-facts` | Real imports, canonical alias identity, conditional arms or parts are misinterpreted by the common path | cycles-design D-003, A-003 and E-047 | Unit 3, real compiler evidence | `compiler-cycle-evidence` |
| `raw-conflict-qualification` | Invalidated project facts supply a closing edge | cycles-design R-003, D-003, A-004 | Unit 3, raw gate | `raw-conflict-evidence` |
| `repeated-fact-qualification` | A disputed or superseded operand supplies a closing edge | cycles-design R-003, D-003, A-004 | Unit 3, repeat gate | `repeat-conflict-evidence` |
| `late-change-retention` | Late replay is bypassed, reopens acquisition or removes an independently established cycle | cycles-design D-003, D-005 and A-004 | Unit 3 and Temporal Surface Closure | `late-replay-evidence` |
| `module-diagnostic-transport` | CLI drops evidence, changes shape or maps a complete or incomplete cycle to the wrong exit | cycles-design R-004, D-005, A-007 and I-003 | Unit 3, actual process | `module-process-evidence` |
| `module-work-lifetime` | Repeated operands, extra I/O, duplicate ownership work or retained graph state escape the budget | cycles-design D-003, A-005 and P-002 | Unit 3 and Work Budget And Cost Displacement | `module-work-evidence` |
| `alternate-fixture-quarantine` | Synthetic adapter facts or vocabulary enter production recognition | cycles-design R-005, D-006, P-001 and A-008 | Unit 3 and Negative Proof And Fixture Quarantine | `alternate-binding-evidence` |
| `unreleased-status-guidance` | Existing-policy operators are misled about the new negative result | cycles-design I-013 and A-011 | Unit 3, changelog | `module-release-evidence` |
| `file-setting-admission` | Parsed and executable V2 validation diverge or invalid input starts acquisition | cycles-design D-002, A-002, I-003, I-004 and I-008 | Unit 4, policy entry | `file-setting-evidence` |
| `same-module-file-graph` | Omission enables file checking or different files are confused with self, membership or cross-owner edges | cycles-design R-001, R-002, D-002, D-003, A-002, A-003 and I-009 | Unit 4, optional graph | `file-graph-evidence` |
| `file-diagnostic-transport` | File proof is ambiguous or its exact option pointer or actual exit is wrong | cycles-design D-005, A-007 and I-003 | Unit 4, actual process | `file-process-evidence` |
| `file-work-opt-in` | Disabled or repeated findings incur extra graph work or state | cycles-design D-003 and A-005 | Unit 4 and Work Budget And Cost Displacement | `file-work-evidence` |
| `operator-opt-in-guidance` | Current-source guidance activates the wrong default or tells old loaders to read the key | cycles-design P-003, I-012 and A-012 | Unit 4, README | `file-guide-evidence` |
| `acceptance-route-integrity` | Finite, compiler and actual process observations are treated as interchangeable | cycles-design R-003, A-010 and I-006 | Units 1–4 and Verification Gate | `acceptance-doc-evidence` |
| `scope-and-file-trace` | A compatibility port, resolver change, new public boundary or wrongly placed source is introduced | cycles-design R-005, R-006, D-001 and A-001 | Out of Scope and Owner | `owner-direction-evidence` |
| `architecture-invalidation` | A changed authority proceeds without resolving evidence, output or work bounds | cycles-design H-001, H-002 and R-007 | Order Constraints and Verification Gate | `acceptance-doc-evidence` |

## Repository Evidence

- `lib/src/plan/policy_loader.dart:190` / current traversal: iterative Tarjan already finds cyclic components and renders sorted members -> replace the current load path with the shared solver and actual witness in the same unit.
- `lib/src/plan/policy_admission.dart:250` / normalized grants: self-allows are removed before Plan, and each module keeps its original index -> reuse normalized adjacency and existing original allows-list provenance.
- `lib/src/plan/policy_schema.dart:23` / root gate: executable YAML admission is closed and attributes the unknown key -> add the Boolean through that gate and publish it through the existing Plan construction at `lib/src/plan/policy_admission.dart:302`.
- `contracts/json/policy.schema.json:1095` / parsed-data contract: current root shape is closed -> the option is a synchronized optional schema extension. The exact generated derivative at `tool/validation/generate_policy_path_pattern.dart:3` consumes only the path expression -> keep that expression and its generated output unchanged.
- `lib/src/plan/plan.dart:414` / ownership: target-first local permission already resolves both owners and has one symbolic caller at `lib/src/inspection/assessment.dart:1556` -> expose existing classifications without a second owner lookup or a denial-based graph filter.
- `lib/src/inspection/assessment.dart:952` / Stage F: the caller admits surviving facts only after raw conflict and repeated evidence decisions -> aggregate at that seam. The fact transport at `lib/src/inspection/project_evidence.dart:244` already supplies source, kind and span.
- `lib/src/inspection/inspection.dart:304` / report order: findings precede independent replay and status orders incomplete before negative -> consume existing report construction, transport, replay and counts.
- `contracts/json/public-result.schema.json:210` / closed diagnostic shape: fields include one primary range and a message -> encode each edge in the message and reuse the existing anchor, without fields or a version change.
- `test/module_structure_test.dart:169` / enforced imports: exact SDK grants and Assessment reach rules are owned here, with role dispatch at line 404 -> assign the new projection to existing reach restrictions and grant only its standard encoding capability.
- `contracts/json/oracle/linked.dart:182` / finite consumer: linked checks compare the violations multiset against report facts -> add separate finite cycle judgment with independently supplied inventories for cycle fixtures. Preserve current consumers and validate fixture negatives.
- `test/inspection/adapter_boundary_test.dart:501` / alternate adapter: the existing bound fixture reaches common Inspection and production rejects its vocabulary -> extend this fixture seam without adding a public adapter or proof flag.
- `test/input_mutations_test.dart:993` / conflict and replay owner: existing actual shared-input conflicts retain independent violations, and the final recheck hook at line 1251 tests late mutations -> extend the same owner for cycle-specific qualification and retention. The delivered cancellation seam at `test/runtime_failure_test.dart:118` preserves its independent outcome.
- `test/dart_check_process_smoke.dart:92` / executable route: a selected executable and prepared SDK are exercised with an independent source fixture -> use it for actual JSON, standard streams and OS exit, separately from finite results and source evidence.
- `contracts/run_tests.dart:9` / receipt consumer: the runner independently enumerates contract files and compares byte digests -> refresh the receipt in each unit editing bundle files, preserving version fields. Revision rules are in `contracts/README.md:51`.

## Boundaries

Owner: Plan owns pure cycle detection, normalized declarations, policy admission and loader warnings. Common Inspection owns qualified code projections, invocation-local evidence and findings. CLI owns existing JSON2 and exit translation. The linked oracle owns only finite conformance evidence.

In Scope: The two code projections, their witness output, the declared graph route, the optional V2 root Boolean, independent conformance, current verification owners and the durable transitions in cycles-design I-001 through I-013. Proposed private filenames and placements follow D-001, D-003 and D-006 and the repository naming rules.

Out of Scope: New adapters or supported languages, resolver or identity changes, runtime execution semantics, embedding, delivery or package layout changes, source analysis in policy-only commands, and structured per-edge fields or enumeration of elementary cycles. Authority is cycles-design R-005, D-003 through D-005 and H-001/H-002.

Source of Truth: Plan's immutable value is the only runtime setting. The parsed V2 schema declares the accepted boundary and the owning loader enforces it for YAML. Use the same semantics and directly check both consumers. Plan ownership and already qualified facts supply the two derived graphs. JSON2 and its decision text own the output, with no parallel writer or setting. The contract receipt hashes actual bytes rather than copying their meanings. Finite expectations have their own supplied evidence and cannot define production facts.

Compatibility: V2, JSON2, existing fields, directives, facts, counts, permission precedence, scope, warnings and command routes stay in force. A confirmed module cycle can now return negative/1 for an existing policy. Incomplete/2 retains independent findings. Older closed loaders reject the optional key, so upgrade before opting in. Existing policies need no rewrite. Warnings retain their existing severity, primary pointer and result channels.

Order Constraints: Carry direct proof and affected authority text with each result. Use the new solver on the existing warning route as soon as it is added and remove the replaced traversal then. Build the finite module oracle with its authored cases before using it for code-cycle conformance. Introduce the file-rule key, admission and consumer together with its finite and runtime proof. In each unit editing contract bytes update the receipt last. Re-enter architecture on H-001 or H-002 before dependent work proceeds.

Temporal Surface Closure: The existing guarded acquisition, retirement and ordered raw merge precede terminal repeated reconciliation. Only then may the synchronous Assessment consume surviving local facts. Final original-route replay and cancellation qualification follow the existing projection order without reopening acquisition or rebuilding graphs. Late inputs may make the report incomplete while independent findings survive.

All-Or-Nothing Failure Boundary: No new irreversible mutation or persistence is introduced. Strict type failures leave no published Plan and issue no adapter work. Graph state is private to the existing synchronous owner and the existing report publication consumes its findings.

Negative Proof And Fixture Quarantine: Exercise conflicting observations, disputed operands and invalid option types at their owning boundaries. Alternate facts and vocabulary stay in the test-only adapter binding. Audit actual report edges against independently supplied finite cycle evidence before judging findings. Use real prepared Dart and actual executable streams for their respective claims.

Bounded Recognition Scope: Existing Plan configuration validation admits one exact optional Boolean and preserves the otherwise closed root vocabulary, rejecting other scalar types at the original pointer. Existing declared IDs and confirmed typed fact classes bound graph input. No new source scanner or output schema recognizer is needed. Finite message evidence is confined to this diagnostic and its exact ordered transitions.

Work Budget And Cost Displacement: Construction visits existing declared pairs and, for code, surviving facts once at terminal Assessment after qualification, reusing boundary ownership and retaining only one fact and project per unique eligible pair. Omission and false allocate no file-cycle index. Iterative Tarjan and witness extraction are linear in indexed vertices and distinct pairs apart from text comparisons, with vertex-linear scratch and no reverse graph, neighbor sort or full adjacency copy. Each cyclic group uses its least vertex and least internal successor in repository text order, then forward breadth-first return search within that group with the least preceding-level predecessor on ties. No mutation, update or replay rebuild is applicable because each graph is a synchronous read-only projection from one accepted input. Final replay retains the existing native and corpus work. Publication projects one witness per cyclic component into the existing channel without freeze, install work or a duplicate graph. Ordinary policy queries incur only the existing loader warning phase. There is no code-cycle work in acquisition, late reads or cleanup. Release indexes after projection and retain only diagnostics, with no rollback state or reuse across invocations.

## Execution Units

### [x] Unit 1: Show the actual declared cycle

Owner: Plan loader and Plan graph leaf.
Boundary: Existing policy read, normalized grants and warning publication.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Replace the member-list warning traversal with one pure iterative solver that yields real deterministic witnesses. Reach it through the current warning route and retain policy status and primary allows pointer. Record the declared warning in requirements, architecture and machine semantics with its applicable acceptance route. Refresh affected bundled bytes in the receipt.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `declared-cycle-witnesses` | Raw grants contain two cyclic components, a layer-denied grant, an acyclic tail and a normalized self-allow | Load the policy | One warning per cyclic component with a real deterministic closed chain and original allows-list pointer and target per transition | Preserve direct grants and existing first pointer and cancellation qualification. Member sorting cannot imply an edge |
| `stack-safe-graph-witnesses` | Independently known directed graphs include deep paths, disjoint cyclic groups and permuted edge orders | Evaluate pure directed input | Each cyclic group yields a real witness with the agreed canonical start, successor and return path, independent of adjacency order | Acyclic tails and other groups contribute no edges to a witness |
| `policy-only-warning` | Allows is cyclic but prepared code is acyclic | Run policy-only commands and check | Existing warning channels retain `POLICY_CYCLE`, with no code-cycle violation or warning-induced nonzero exit | Policy-only commands acquire no source or SDK |
| `bounded-declared-traversal` | Deep, dense and disjoint input graphs | Load policies through the shared traversal | Stack-safe witnesses match authored graph expectations and work satisfies the declared phase bound | No second traversal implementation, adjacency copy or post-load graph work |

Depends On: None

### [x] Unit 2: Judge module-cycle reports independently

Owner: Linked contract oracle and contract receipt.
Boundary: Finite module-cycle reports with separately supplied facts.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Extend linked conformance with independent reachability and direct chain and span checks. Require an authored inventory in the cycle cases and retain current linked scopes. Register the finite proof boundary, its acceptance and amended bundle receipt. This finite comparison is useful on authored JSON2 reports independently of runtime evaluation.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `finite-module-verdict` | Authored module-cycle facts and good and corrupted linked results | Compare each report to its policy and independent facts | Only the coherent cycle report is accepted, with one matching finding and full evidence per cyclic component | Reject simultaneous fact and finding removal, omitted or fabricated transitions, unclosed and duplicate findings, and incorrect span, anchor or pointer. Preserve existing linked cases |
| `current-contract-receipt` | Amended machine contract and new finite oracle | Verify the published bundle inventory | The inventory and each digest match the current bundle and revision fields reflect the change | Existing policy and response versions are preserved and receipt updates accompany each bundle edit |

Depends On: None

### [x] Unit 3: Fail check for confirmed module cycles

Owner: Common Inspection terminal Assessment.
Boundary: Confirmed code between distinct owned modules, from qualified facts to current Report and CLI.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Use Plan's existing target-first classification and the shared solver to report `MODULE_DEPENDENCY_CYCLE`. Aggregate qualified local import, export and part facts across projects and confirmed branches, irrespective of `type_only` and access verdict. The reverse `part_of` still undergoes its separate access check. Rank representative facts per ordered pair by source path, numeric start and end coordinates, project ID and context ID, using repository text order for strings. Emit the real chain and each source path with complete 1-based span, with the first transition as the structured anchor. JSON-quote path tokens. Preserve phase order and current exit precedence. Update production direction, qualified-fact semantics, normative module behavior, JSON2 guidance, acceptance and Unreleased history with the corresponding receipt.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `shared-production-route` | Loader and common check have their respective inputs | Invoke both routes and verify the admitted production graph | Both judge with one pure operation under Plan. The adapter emits facts and the collector is reachable only along allowed directions | The collector has Assessment's reach restrictions and its exact standard encoding grant. Scope exclusions hold |
| `confirmed-module-cycle` | Independent neutral and real sources supply allowed and denied dependencies, parallel facts, project boundaries, aliases, conditional arms and part relations | Check the sources | One module violation per proved cyclic component, with canonical endpoints and the ranked witness. Acyclic and ineligible controls yield no module cycle | Retain original facts and access violations. Reverse membership, announced grants, unresolved or nonlocal and nonowned endpoints cannot supply an edge |
| `raw-conflict-cycle-exclusion` | A raw-conflicted project supplies a would-be closing edge and another group has unaffected proof | Check and qualify competing observations | Only the unaffected module cycle remains, with incomplete status | Preserve original conflict reporting and current coverage semantics |
| `repeated-conflict-cycle-exclusion` | Two repeated proved operands disagree about a would-be closing edge | Reconcile and evaluate surviving dependencies | The disputed positive supplies no cycle edge and independent evidence survives | Do not erase the independent report evidence or admit an alternative merely because it has a compatible spelling |
| `independent-cycle-on-replay` | A proved cycle precedes a late input change or cancellation | Deliver the change at the existing terminal boundary | The independently established cycle survives incomplete/2 with the current input or cancellation diagnostic | Actual original-route replay and existing retirement order apply. No new extraction or reassignment |
| `module-cycle-json-and-exit` | Prepared real imports close a module cycle, with separate complete and qualified incomplete cases | Invoke the executable check | Actual exit is 1 or 2 respectively, with existing JSON2 framing and channels, actual edge paths and full spans, first-edge anchor and null pointer | A warning-only or unrelated negative result cannot satisfy the case. Fact, coverage and other finding contracts still apply |
| `bounded-module-projection` | Dense, sparse, deep, repeated and subsequent check inputs | Consume qualified facts and finalize each check | The existing owner pass and one compact module graph satisfy the work and lifetime bounds | No repeated ownership evaluation, compiler work, reset or replay rebuild |
| `alternate-cycle-fixture-isolated` | A test binding supplies alternate facts and an equivalent form reaches production admission | Check through each boundary | Shared judgments work through the fixture binding and production rejects the alternate format before acquisition | No fixture vocabulary, discovery flags or synthetic facts enter production |
| `module-result-in-release-history` | Existing policies can yield a new module-cycle finding | Read current Unreleased guidance | It records the mandatory new negative result and distinguishes warn-only declared cycles | Product proof comes from the process route |

Depends On:
- Unit 1 — produces: a supported common directed-cycle operation with deterministic evidence; consumed as: the module graph solver.
- Unit 2 — produces: the linked module-cycle conformance route and authored inventory discipline; consumed as: the finite oracle for the new module result.

### [x] Unit 4: Enable opt-in file cycles within a module

Owner: Plan admission and common Inspection file-cycle projection.
Boundary: The optional V2 Boolean and its file result, from closed input to CLI.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Admit `intra_module_file_cycles` as a strict optional Boolean and activate the same-owner file projection only when true. Use the shared solver and emit `INTRA_MODULE_FILE_CYCLE` with the option pointer. Extend the finite check for opted-in files. Publish the matching schema, explanatory contracts, owner and acceptance updates, current-source usage, upgrade guidance and receipt in this unit.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `strict-file-cycle-policy` | V2 policies omit the key or supply true, false, null, string, number or an unknown key | Validate parsed data and load the YAML | Omission and booleans pass, the former and false selecting off. Other values fail at the original pointer before acquisition | Existing keys and schema versions remain. No coercion, path-grammar or generated output change |
| `opt-in-file-cycle` | Distinct files of one owner form a confirmed cycle, with ordinary part pairs, self and cross-owner controls | Check with omission, false and true | Only true adds the real file-cycle finding. Controls cannot manufacture an intra-module edge and module behavior still applies | Use ranked per-edge facts, the canonical file endpoints and current incomplete precedence |
| `file-cycle-json-and-exit` | Prepared same-owner imports form a cycle including an allowable delimiter in a path | Invoke the executable with the rule off and on | Off is clean on the fixture and on returns negative/1 with its exact option pointer, distinct code, every full span and unambiguous quoted paths | Observe actual streams, schema and primary anchor as with the module finding |
| `finite-file-verdict` | Independent file-cycle facts and correct and wrong reports exercise both option states | Compare linked results | Exact file diagnostics pass when enabled. A disabled-rule finding, missing fact or wrong chain, span or anchor is rejected | The judgment is based on separately authored inventory and does not use the production solver |
| `opt-in-graph-work` | The same qualified facts are checked across off, on, and subsequent runs | Evaluate the optional graph | Only the enabled call builds the file index with work and retention within the existing bound | No extra native calls, retained graph or work displaced into other phases |
| `usable-file-cycle-guide` | Current-source operator follows the documented policy example | Load and check an authored file-cycle case | The example enables the option and omission disables it | Guidance names the upgrade requirement and points to the machine authority |
| `separate-acceptance-routes` | All graph, fixture, compiler, process and replay routes are described by their owning authorities | Compare finished acceptance text with the contract decisions | Each claim has its distinct direct route, limits and class of evidence | No route certifies broader runtime or delivery work |

Depends On:
- Unit 3 — produces: the qualified code projection, cycle rendering and report boundary with module enforcement; consumed as: the existing code assessment path for the optional file projection.
- Unit 2 — produces: the independent linked reachability and proof boundary; consumed as: the file-mode extension of finite conformance.

## Verification Matrix

| Evidence key | Covers | Evidence class | Evidence surface | Pre-implementation witness | Pass signal | Evidence constraints and rejected proxy | Adversarial false-positive case and kill signal | Durable impact | Artifact target | Admission |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `declared-warning-evidence` | `declared-cycle-witnesses` | `TEST` | Plan loader suite with independently listed ordered grants and policy indices | Current warning lists sorted IDs even when consecutive IDs have no grant | Every witness is closed and backed by each original grant and correct pointer, including layer-denied raw grants | Observe loader result and accepted permissions. Membership or warning count alone misses chain soundness | The sorted list claims a nonexistent edge. Exact consecutive-grant assertion fails | `EXTEND_COVERAGE` | `test/plan_test.dart` | `declared-chain-admission` |
| `pure-graph-evidence` | `stack-safe-graph-witnesses` | `TEST` | Pure Plan cycle operation with authored deep, disjoint and permuted graphs | The component-only traversal has no closed-path or order-independent witness output | All expected paths are closed, backed by input edges and unchanged when adjacency is permuted | Observe the actual solver result directly. Counts or a no-throw assertion can miss a false witness | Recursive traversal exhausts the stack or a predecessor tie changes when adjacency is reversed. Path or stack-safety assertion fails | `ADD` | Plan dependency cycle owner tests, proposed `test/plan/dependency_cycles_test.dart` | `pure-cycle-admission` |
| `warning-channel-evidence` | `policy-only-warning` | `RUNTIME` | Existing validate, query, export and check routes on independent policy/code control | Current member-list warning through policy reads provides no per-edge evidence | Warning is carried in the existing channel with the exact path and success on the acyclic code control. Policy routes do no source or SDK work | Inspect actual output and acquisition boundary. A successful policy load alone does not prove channel or scope | Policy query runs Inspection but returns status 0. Initiated source or SDK acquisition fails the check | `NONE` | None | None |
| `declared-work-evidence` | `bounded-declared-traversal` | `TEMPORARY_REPRODUCER` | Executing Plan graph and warning route with independent counters and stress graphs | The current traversal returns components and lacks a real witness with bounded extraction | Observe one adjacency source, bounded passes and scratch, real deterministic witnesses and stack safety | Instrument work and lifetime without adding durable counters. Elapsed time or member counts are proxies | A solver builds reverse adjacency or scans all pairs in each component while output agrees. Retained adjacency or visit bounds fail | `NONE` | None | None |
| `finite-module-evidence` | `finite-module-verdict` | `TEST` | Linked checker and independent module facts with valid and invalid JSON2 result variants | The linked comparator has no cycle judgment against authored facts | Correct evidence passes and every D-006 false result is rejected for the relevant disagreement | Use independent mutual reachability and fact inventory. Schema validation or reusing solver output is insufficient | Delete an edge and its violation together. Inventory disagreement rejects the report even when remaining output is coherent | `EXTEND_COVERAGE` | `test/contracts/public_contract_test.dart` | `linked-cycle-admission` |
| `receipt-evidence` | `current-contract-receipt` | `STRUCTURED_DATA_CHECK` | Bundle receipt route `dart --suppress-analytics run contracts/run_tests.dart --manifest-only` and direct revision/version comparison | Current inventory lacks the new oracle and cannot describe changed contract bytes | Actual path set and digests match and the revision transition preserves current policy and JSON2 versions | Inspect actual amended bytes and fields. Finite fixture success cannot establish fresh receipt or revisions | Keep the old hash or omit the new file while schema is valid. Receipt enumerator reports mismatch or unlisted path | `NONE` | None | None |
| `owner-direction-evidence` | `shared-production-route` | `SOURCE_QUERY` | Active loader, terminal Assessment and admitted production import verifier with invalid edge challenge, plus owned architecture text | Loader owns its local traversal and there is no use by Inspection | Both owners reach the same pure operation and verifier rejects unauthorized direction and capability | Trace actual calls and complete admitted graph. A common filename alone cannot rule out a second code path | The new collector accepts adapter-to-evaluation reach or the loader keeps its independent traversal. Reach audit or call trace fails | `UPDATE_EXISTING` | `test/module_structure_test.dart` | None |
| `module-graph-evidence` | `confirmed-module-cycle` | `TEST` | Common neutral Inspection admits independent graph facts across projects and asserts full findings | No terminal code-cycle projection exists | Exact projected graph and findings match for allowed and denied edges, independent components, parallel witnesses and ineligible controls | Use real common inspection with authored fact types. A mock that returns a violation bypasses graph admission | Discard a confirmed edge because the target is private. The resulting missing module-cycle finding fails the neutral oracle | `EXTEND_COVERAGE` | `test/inspection/adapter_boundary_test.dart` | `module-graph-admission` |
| `compiler-cycle-evidence` | `confirmed-module-cycle` | `TEST` | Prepared Dart source route with independently authored import, alias, conditional and part proof | Existing real part tests distinguish two directions only for access, and complete import cycles are not evaluated | Assert corresponding canonical facts and cycle diagnostics, with ordinary paired parts and open-chain controls | Keep compiler inputs and expected ranges independent. Neutral fixtures cannot prove physical resolution or Dart extraction | Use the alias spelling as a new vertex or count part-of as a second dependency. Exact canonical witness or ordinary part control fails | `EXTEND_COVERAGE` | `test/dart_inspection_test.dart` | `compiler-fact-admission` |
| `raw-conflict-evidence` | `raw-conflict-cycle-exclusion` | `TEST` | Common Inspection merges conflicting actual observations with an unaffected cycle | Current raw-conflict gate has no dependent cycle outcome to assert | Retained report contains incomplete and only the unaffected cycle | Observe actual merged observations and origin. Incomplete by itself can hide a false cycle | Add a finding from the invalidated baseline project. Exact qualified finding set rejects it | `EXTEND_COVERAGE` | `test/input_mutations_test.dart` | `raw-conflict-admission` |
| `repeat-conflict-evidence` | `repeated-conflict-cycle-exclusion` | `TEST` | Terminal Assessment's owning repeated-evidence suite with independently conflicting operands | The existing repeated-endpoint test detects withholding but has no downstream cycle verdict | No disputed-edge cycle and independent proved facts and findings are retained | Drive real repeat verdict and downstream graph. Asserting only a withheld fact does not exclude an early graph pass | Build graph before operand reconciliation while removing the fact from the report. The extra violation fails | `EXTEND_COVERAGE` | `test/inspection/assignment_test.dart` | `repeat-conflict-admission` |
| `late-replay-evidence` | `independent-cycle-on-replay` | `TEST` | Existing common Inspection mutation and cancellation seams with an admitted module cycle | Existing replay preserves other independent findings but no cycle finding exists | Actual late change or cancellation yields incomplete/2 and retained cycle with correct replay and retirement | Observe original routes, delivered change and positive prequalified witness. Synthetic incomplete status is insufficient | Recompute from a fresh corpus after replay or clear violations if incomplete. Temporal observation or retained known finding assertion fails | `EXTEND_COVERAGE` | `test/input_mutations_test.dart` and `test/runtime_failure_test.dart` | `cycle-replay-admission` |
| `module-process-evidence` | `module-cycle-json-and-exit` | `RUNTIME` | `dart --suppress-analytics run test/dart_check_process_smoke.dart "$EXE" "$DART_SDK"` on prepared real source and executable | The executable accepts complete module cycles without the new JSON2 violation | Observe exact JSON and streams, exit 1 or incomplete/2, correct anchor and all real spans, independent of access diagnostics | Use actual stderr, stdout, OS status and authored directive coordinates. Captured invocation or schema alone misses real framing and attribution | A boundary denial yields exit 1 but contains no cycle evidence, or exit 2 discards a known cycle. Dedicated code, full proof and exit assertions fail | `EXTEND_COVERAGE` | `test/dart_check_process_smoke.dart` | `module-process-admission` |
| `module-work-evidence` | `bounded-module-projection` | `TEMPORARY_REPRODUCER` | Owning terminal cycle graph and native input ledger under independent work instrumentation | No current graph/index exists to exercise phase or lifetime bounds | Qualified fact visits, pair retention, scratch, traversal, release and replay work satisfy the budget | Observe actual work and retained state across load, assessment, replay and subsequent check. Timing or final graph size alone cannot certify displacement | Each fact repeats Plan ownership or all original occurrences are retained while results agree. Per-stage work or peak retention exceeds the bound | `NONE` | None | None |
| `alternate-binding-evidence` | `alternate-cycle-fixture-isolated` | `TEST` | Existing bound alternate adapter and actual production admission in the same owning test route | Common adapter proof does not exercise new cycle judgments | Fixture facts yield the expected cycle and production rejects the alternate format before acquisition | Observe actual production rejection at the adapter boundary. Looking for a Dart filename is a proxy | The neutral fixture passes by registering an alternate runtime in CLI. Production reaches acquisition and the rejection control fails | `EXTEND_COVERAGE` | `test/inspection/adapter_boundary_test.dart` | `alternate-cycle-admission` |
| `module-release-evidence` | `module-result-in-release-history` | `MANUAL_INSPECTION` | Existing Unreleased scope and actual process evidence from the owning route | The history does not state the new module-cycle status | Exact entry distinguishes mandatory failure from opt-in and declared warnings | Compare prose to D-005 and real outcome. A headline is insufficient | The history advertises mandatory checks as opt-in. Wording contradicts observed unchanged-policy exit 1 | `NONE` | None | None |
| `file-setting-evidence` | `strict-file-cycle-policy` | `TEST` | Existing Plan and parsed-schema owner tests with authored values and original pointers | Current closed root rejects the new key even when true | JSON shape and loader admit only the allowed key and types and reject invalid inputs before acquisition | Read both owner boundaries and actual lack of adapter admission. Acceptance in one validator does not cover the other | JSON rejects true while loader accepts, or the loader coerces null. Direct parity controls fail | `EXTEND_COVERAGE` | `test/plan_test.dart` and `test/contracts/public_contract_test.dart` | `file-setting-admission` |
| `file-graph-evidence` | `opt-in-file-cycle` | `TEST` | Real prepared file cycle and neutral graph controls compared over absent, false and true | An omitted option preserves current behavior, but the same-file-domain cycle cannot be opted in | Only true yields exact independent file evidence and existing module findings remain | Exercise normal policy-to-assessment and actual facts. Reading the Boolean or loading a helper fixture is insufficient | A same-file edge or reverse membership creates a false file cycle. Authored controls reject the unexpected finding | `EXTEND_COVERAGE` | `test/dart_inspection_test.dart` and `test/inspection/adapter_boundary_test.dart` | `file-graph-admission` |
| `file-process-evidence` | `file-cycle-json-and-exit` | `RUNTIME` | Existing real executable check smoke and prepared same-owner path with a delimiter | There is no opt-in result, option pointer or file evidence in process output | Off is clean and on exits 1, exact declared pointer and decoded per-edge message match independently authored locations | Observe both real process statuses, complete JSON and source spans. A correctly quoted primary path alone is insufficient | Joining unquoted path tokens makes an internal arrow look like a vertex. Exact decoded vertex and per-edge range assertion fails | `EXTEND_COVERAGE` | `test/dart_check_process_smoke.dart` | `file-process-admission` |
| `finite-file-evidence` | `finite-file-verdict` | `TEST` | Linked comparison on separately authored file facts and corruptions, under both option states | Finite checker cannot judge optional file cycles | All correct cases pass and incorrect findings, absent facts and spans fail | Use independent authored facts and finite reachability. Trusting report facts alone is insufficient | Inject a plausible cycle finding while disabled, or remove a fact and its finding. Rule eligibility or pinned facts fails | `EXTEND_COVERAGE` | `test/contracts/public_contract_test.dart` | `linked-cycle-admission` |
| `file-work-evidence` | `opt-in-graph-work` | `TEMPORARY_REPRODUCER` | Executing Stage F and independent observation ledger in off, on and later invocations | No current opt-in graph is available to measure | Off allocates no file graph. On uses one compact index and bounded scratch, released before replay. Native work is identical where inputs allow | Observe state creation, visits, release and native work directly. Matching reports conceal inactive work | Build a file graph unconditionally and discard its findings when off. The inactive allocation and traversal observations fail | `NONE` | None | None |
| `file-guide-evidence` | `usable-file-cycle-guide` | `MANUAL_INSPECTION` | Saved current-source guide and the actual loader/check on the documented sample | Existing user instructions do not show the opt-in key or older-loader behavior | The sample activates the rule against independent source and omission disables it. Link and upgrade statement match the owner | Use the actual sample and option owner. A source text mention does not establish the route | Correct option is shown with no upgrade warning or wrong YAML type. Admission or old-loader compatibility comparison fails | `NONE` | None | None |
| `acceptance-doc-evidence` | `separate-acceptance-routes` | `MANUAL_INSPECTION` | Current acceptance authority compared to the actual distinct evidence owners and linked contract route | Current acceptance does not separate cycle evidence across boundaries | Each asserted graph, qualification, finite, real compiler and executable result maps to its direct route and limits. Evidence crossing H-001/H-002 stops dependent work | Compare exact claims and route registration. No wording token or document count substitutes for this check | Accept a finite fixture as process proof or proceed despite a changed endpoint contract. The route and authority comparison identifies the unsupported claim | `NONE` | None | None |

## Permanent Artifact Admissions

### `pure-cycle-admission`: Deterministic stack-safe graph witnesses

Covers: `stack-safe-graph-witnesses`
Impact: `ADD`
Failure family: Deep graph traversal fails or equivalent directed inputs select different witnesses.
Failure mode or stable invariant: Each witness is a valid closed path with deterministic tie handling regardless of input order.
Verification owner: Pure Plan dependency-cycle operation.
Current verification gap: Existing loader protection covers warning presence, with no pure witness result to challenge.
Failing witness: A deep graph closes through a return path with two possible equal-distance predecessors supplied in different orders.
Durable and refactor-stable value: Protects the shared solver contract without runtime preparation or private traversal assertions.
Artifact target: Plan dependency cycle owner tests, proposed `test/plan/dependency_cycles_test.dart`

### `declared-chain-admission`: Declared warning paths and pointers

Covers: `declared-cycle-witnesses`
Impact: `EXTEND_COVERAGE`
Failure family: Declared SCC members render a nonexistent edge or wrong original pointer.
Failure mode or stable invariant: Each warning is one real path with exact declaration evidence and current grant semantics.
Verification owner: Plan loader suite.
Current verification gap: Existing warning cases assert code and severity without the actual path and all pointers.
Failing witness: A directed cycle whose lexically sorted members are not an adjacent path.
Durable and refactor-stable value: Tests public loader diagnostics independent of traversal implementation.
Artifact target: `test/plan_test.dart`

### `linked-cycle-admission`: Independent finite cycle conformance

Covers: `finite-module-verdict`, `finite-file-verdict`
Impact: `EXTEND_COVERAGE`
Failure family: Linked finite check accepts wrong cycle proof or an incomplete fact inventory.
Failure mode or stable invariant: Independent input and expected reachability must both support each finding under the specified mode.
Verification owner: Linked finite contract suite.
Current verification gap: Existing comparator checks independently scoped boundary findings without cycle obligations.
Failing witness: Drop a closing edge and its diagnostic together, or add a disabled file finding.
Durable and refactor-stable value: Guards the conformance boundary without copying the production graph algorithm.
Artifact target: `test/contracts/public_contract_test.dart`

### `module-graph-admission`: Qualified module graph eligibility

Covers: `confirmed-module-cycle`
Impact: `EXTEND_COVERAGE`
Failure family: The common graph drops a qualified dependency or admits an ineligible one.
Failure mode or stable invariant: Only eligible source facts and their owner pairs affect the witness, even across projects.
Verification owner: Existing neutral Inspection binding suite.
Current verification gap: Common neutral inspection does not exercise cyclic ownership pairs.
Failing witness: A cross-project cycle with a confirmed edge that independently violates a grant.
Durable and refactor-stable value: Detects ownership, eligibility and aggregation errors without coupling to a language or graph type.
Artifact target: `test/inspection/adapter_boundary_test.dart`

### `compiler-fact-admission`: Real compiler cycle evidence

Covers: `confirmed-module-cycle`
Impact: `EXTEND_COVERAGE`
Failure family: The graph misinterprets real compiler identity, conditional or part evidence.
Failure mode or stable invariant: Real compiler facts feed the same projection with their admitted identities and spans.
Verification owner: Prepared Dart inspection suite.
Current verification gap: Existing real facts and part cases check permissions without the new cycle result.
Failing witness: Real imports form a cycle through a canonical alias, alongside an ordinary part pair.
Durable and refactor-stable value: Captures extraction-to-evaluation errors that supplied neutral facts cannot reveal.
Artifact target: `test/dart_inspection_test.dart`

### `raw-conflict-admission`: Raw qualification before cycles

Covers: `raw-conflict-cycle-exclusion`
Impact: `EXTEND_COVERAGE`
Failure family: Raw-invalidated suppliers can still close a cycle.
Failure mode or stable invariant: Conflict qualification precedes use of every inherited dependency.
Verification owner: Common Inspection raw-conflict suite.
Current verification gap: The raw gate has no graph consumer whose false finding can survive fact filtering.
Failing witness: A conflicting project closes one loop while an unrelated loop survives.
Durable and refactor-stable value: Detects false attributed findings even if facts and coverage appear correct.
Artifact target: `test/input_mutations_test.dart`

### `repeat-conflict-admission`: Repeated evidence before cycles

Covers: `repeated-conflict-cycle-exclusion`
Impact: `EXTEND_COVERAGE`
Failure family: Disputed repeated facts create a violation despite final fact withholding.
Failure mode or stable invariant: Only reconciled repeated positives contribute.
Verification owner: Terminal Assessment repeated-evidence suite.
Current verification gap: The current suite checks withheld facts and independent local findings without a graph consumer.
Failing witness: A disputed repeated slot is the sole would-be closing module edge.
Durable and refactor-stable value: Guards common terminal sequencing independently of representative storage.
Artifact target: `test/inspection/assignment_test.dart`

### `cycle-replay-admission`: Qualified cycle retention

Covers: `independent-cycle-on-replay`
Impact: `EXTEND_COVERAGE`
Failure family: Replay suppresses a proved cycle or the projection causes work outside retirement and qualification.
Failure mode or stable invariant: Independent late invalidation changes completeness and retains qualified findings on the existing replay path.
Verification owner: Inspection input mutation and cancellation owners.
Current verification gap: Existing replay and cancellation cases retain other positive findings without a cycle case.
Failing witness: Change a recorded input at final recheck after a proved module cycle.
Durable and refactor-stable value: Protects user-visible known findings and existing input lifecycle on failure.
Artifact target: `test/input_mutations_test.dart` and `test/runtime_failure_test.dart`

### `module-process-admission`: Module-cycle executable transport

Covers: `module-cycle-json-and-exit`
Impact: `EXTEND_COVERAGE`
Failure family: The executable omits or misattributes module-cycle evidence or emits the wrong exit.
Failure mode or stable invariant: Actual process status, stdout and stderr follow the existing transport and preserve the full proof.
Verification owner: Real Dart executable smoke.
Current verification gap: Process fixtures do not assert the new module violation and every location.
Failing witness: A prepared import loop with separate positive and incomplete reports.
Durable and refactor-stable value: Covers framing, OS exit and real source provenance beyond in-process tests.
Artifact target: `test/dart_check_process_smoke.dart`

### `alternate-cycle-admission`: Alternate cycle fact confinement

Covers: `alternate-cycle-fixture-isolated`
Impact: `EXTEND_COVERAGE`
Failure family: Cycle support is coupled to the concrete adapter or opens production fixture recognition.
Failure mode or stable invariant: The test binding exercises the same graph owner while production retains closed selection.
Verification owner: Existing alternate adapter boundary suite.
Current verification gap: Its end-to-end test does not pass cycle facts through neutral assessment.
Failing witness: Alternate admitted facts close a cycle and their production policy remains unsupported.
Durable and refactor-stable value: Retains behavioral isolation between test vocabulary and deployable selection.
Artifact target: `test/inspection/adapter_boundary_test.dart`

### `file-setting-admission`: Strict opt-in policy shape

Covers: `strict-file-cycle-policy`
Impact: `EXTEND_COVERAGE`
Failure family: Executable YAML admission and parsed-data shape diverge or accept invalid type.
Failure mode or stable invariant: Only an omitted key or a real Boolean is admitted at the closed root boundary.
Verification owner: Plan loader and public parsed-policy schema owners.
Current verification gap: Current policy schema and loader lack the new key.
Failing witness: A valid true option must load and a null option must fail before any adapter admission.
Durable and refactor-stable value: Protects exact public configuration compatibility across both consumers.
Artifact target: `test/plan_test.dart` and `test/contracts/public_contract_test.dart`

### `file-graph-admission`: Opt-in same-owner projection

Covers: `opt-in-file-cycle`
Impact: `EXTEND_COVERAGE`
Failure family: The file rule imposes default work or merges wrong partitions and endpoints.
Failure mode or stable invariant: Only explicitly enabled, distinct canonical files of one owner can contribute a file-cycle finding.
Verification owner: Prepared Dart and common Inspection graph owners.
Current verification gap: A complete same-owner file loop has no opt-in result.
Failing witness: The same authored same-owner loop is checked with omission, false and true.
Durable and refactor-stable value: Protects the independent opt-in behavior and file eligibility, regardless of index shape.
Artifact target: `test/dart_inspection_test.dart` and `test/inspection/adapter_boundary_test.dart`

### `file-process-admission`: File-cycle executable evidence

Covers: `file-cycle-json-and-exit`
Impact: `EXTEND_COVERAGE`
Failure family: Optional file diagnostics lose their pointer or produce ambiguous per-edge proof in actual JSON.
Failure mode or stable invariant: Correct opt-in code and exit, explicit option pointer and full round-trip evidence for portable filenames.
Verification owner: Real Dart executable smoke.
Current verification gap: No executable fixture checks the activated file route or its quoted evidence.
Failing witness: A same-owner cycle contains a valid filename with the cycle arrow and is invoked off and on.
Durable and refactor-stable value: Protects quoting, spans and independently observable executable behavior.
Artifact target: `test/dart_check_process_smoke.dart`

## Verification Gate

| Check | Scope | Future command or evidence | Pass signal |
| --- | --- | --- | --- |
| Dart analyzer | All changed Dart owners and consumers | `dart --suppress-analytics analyze` | No unresolved diagnostics |
| DCM rules | Repository Dart rules | `dcm analyze . --no-analytics` | No unresolved violations |
| DCM metrics | Whole repository | `dart --suppress-analytics run tool/dcm_metrics/check_metrics.dart` | Complete scan and exit 0 |
| Full source suite | Cross-unit Dart behavior | `dart --suppress-analytics test` with the supported prepared SDK and cache selected under repo-verification | All required source checks pass and unsupported routes are reported separately |
| Aggregate contracts | Complete bundle and finite cases | `dart --suppress-analytics run contracts/run_tests.dart` | Receipt and all linked and standalone contract checks pass |
| Canonical route integrity | Changed normative docs, README and Changelog | Compare final text and changed links against actual owner files, schemas, acceptance routes and unchanged path derivative. Keep declarations, code outcomes and proof classes distinct | One current authority per concept and all changed links reach their owners |
| Finding disposition | Fixed-base diff, repository standards, acceptance and invalidation stops | Verify findings under repo-verification and H-001/H-002. Resolve required blockers before continuing and record durable deferrals only through the repository's owning process | No unresolved required finding or unhandled design invalidation |
| Diff hygiene | Whole change | `git diff --check` | Exit 0 |
| Lifecycle closure | Active plan and source design | `python3 .agents/scripts/verify_artifacts.py --root .` and the planning lifecycle gate after acceptance and integration | Artifact state and destinations match the planning rules after actual completion |
