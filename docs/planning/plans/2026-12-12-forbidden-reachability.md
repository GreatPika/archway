# Change Contract

## Goal

Archway check enforces optional named dependency reachability bans in policy v2. It uses qualified file dependencies, accepts structural and path selectors and proved terminal package and SDK targets, applies exact rule-local edge exceptions, reports one attributed shortest positive chain per violated rule, and warns about unmatched exceptions only on a complete check. Existing cycle and access decisions, compiler and replay boundaries, and JSON2 transport remain compatible.

## Source Inputs

| Category | Source ID | Location or authority |
| --- | --- | --- |
| Design | `reachability-design` | docs/planning/designs/2026-12-12-forbidden-reachability.md |
| Design | `cycles-design` | docs/history/designs/2026-12-12-dependency-cycles.md |
| Design | `structure-design` | docs/planning/designs/2026-12-02-packages-placement-and-occupancy.md |
| Research | none | none |
| PLAN | none | none |
| Other | `request` | user request |
| Other | `repo-rules` | AGENTS.md |
| Other | `repo-verification` | .agents/rules/verification.md |
| Other | `test-protection` | .agents/rules/testing.md |
| Other | `planning-lifecycle` | docs/planning/README.md |
| Other | `product-authority` | docs/spec/requirements.md |
| Other | `owner-authority` | docs/spec/architecture.md |
| Other | `acceptance-authority` | docs/spec/acceptance.md |
| Other | `machine-authority` | contracts/json/decision.md |
| Other | `policy-shape` | contracts/json/policy.schema.json |
| Other | `result-shape` | contracts/json/public-result.schema.json |
| Other | `qualification-authority` | contracts/assignment/design.md |
| Other | `bundle-rules` | contracts/README.md |
| Other | `compiler-route` | docs/implementation/dart-check.md |
| Other | `filesystem-route` | docs/implementation/filesystem-io.md |
| Other | `replay-route` | docs/implementation/runtime-failures.md |
| Other | `process-route` | tool/ci/README.md |

## Classification

Profile: `BEHAVIOR_CHANGE`
Obligations: `SOURCE_OF_TRUTH_SINGULARITY`, `TEMPORAL_SURFACE_CLOSURE`, `NEGATIVE_PROOF_AND_FIXTURE_QUARANTINE`, `WORK_BUDGET_CLOSURE`

## Decision Trace

| Decision ID | Independent failure family | Source decision | Contract location | Acceptance or evidence target |
| --- | --- | --- | --- | --- |
| `cycle-consumer-retention` | Extracting file adjacency drops an old warning, edge, proof or cycle eligibility | reachability-design R-007, D-003, D-004, A-005, I-008. cycles-design D-001 through D-005 | Unit 1 and compatibility | `cycle-regression-evidence` |
| `dependency-direction` | Common graph reaches native, loader or IO capabilities, or an adapter reaches Assessment policy | reachability-design D-003, A-020, I-009 | Units 1 and 3, Owner | `assessment-direction-evidence` |
| `finite-negative-proof` | A finite report passes after an occurrence and the corresponding finding are both removed | reachability-design D-006, A-009, I-010 | Unit 2, Negative Proof And Fixture Quarantine | `finite-inventory-evidence` |
| `runtime-admission` | Wrong input activates an unchecked policy or reports the wrong original pointer | reachability-design R-002, R-008, D-001, A-001, I-007 | Units 3 through 6, Bounded Recognition Scope | `runtime-policy-evidence` |
| `policy-generation` | A published rule changes on later mutation or expands policy-only acquisition | reachability-design D-001, A-001, I-007 | Unit 3, Compatibility | `policy-generation-evidence` |
| `parsed-policy-shape` | Parsed schema and YAML shape disagree or wildcard syntax leaks into old literal fields | reachability-design D-001, D-002, A-013, I-004 | Units 3 through 6 | `parsed-shape-evidence` |
| `physical-file-chain` | Allowed edges are omitted or unrelated same-module files are stitched into a chain | reachability-design R-001, R-003, D-003, A-002 | Unit 3, file-level check | `file-verdict-evidence` |
| `positive-shortest-proof` | Search reports zero length, a longer path, a false location or input-order-dependent ties | reachability-design R-005, D-004, D-005, A-004 | Unit 3 | `shortest-chain-evidence` |
| `forward-fact-domain` | Reverse, unresolved or wrongly classified facts participate or confirmed forward evidence is lost | reachability-design D-003, A-003, I-005 | Unit 3, qualified projection | `forward-eligibility-evidence` |
| `raw-conflict-exclusion` | A raw-conflicted project's edge creates a proof | reachability-design D-003, A-003, I-005 | Unit 3 | `raw-withholding-evidence` |
| `repeat-conflict-exclusion` | A disputed repeated operand creates a proof despite being withheld from public facts | reachability-design D-003, A-003, I-005 | Unit 3 | `repeat-withholding-evidence` |
| `local-compiler-proof` | Actual alias, conditional or export resolution loses the canonical path or original range | reachability-design D-003, D-005, A-007 | Unit 3, real Dart route | `local-compiler-evidence` |
| `bounded-terminal-work` | Implementation copies adjacency, repeats qualifications or displaces graph work outside terminal Assessment | reachability-design D-004, P-002, A-005, I-002/I-008 | Unit 3, Work Budget And Cost Displacement | `terminal-budget-evidence` |
| `exception-isolation` | A configured pair masks another rule, other import or remaining path | reachability-design R-004, D-001, D-004, A-004 | Units 4 and 6 | `local-mask-evidence` |
| `complete-only-warning` | Absence in a partial graph yields a warning or incompleteness erases known proof | reachability-design R-004, R-005, D-005, A-006, I-015 | Unit 4, Temporal Surface Closure | `final-completeness-evidence` |
| `structural-selection` | Subsystem selection drops descendants or bypasses scope-aware ownership | reachability-design R-002, D-002, D-003, A-002 | Unit 5 | `structural-selection-evidence` |
| `glob-selection` | Path matching conflates component, directory, Unicode, dot or wildcard domains | reachability-design R-002, D-002, A-002, A-013 | Unit 5 | `glob-selection-evidence` |
| `selector-work-bound` | Glob predicates rescan all incoming edges or compile per use | reachability-design D-002, D-004, A-005 | Unit 5 and Work Budget And Cost Displacement | `selector-budget-evidence` |
| `named-target-truth` | Specifier text or optional entry-file evidence replaces the proof key, or the graph walks beyond the terminal | reachability-design R-002, R-006, D-003, A-003/A-007, P-001 | Unit 6, Out of Scope | `named-terminal-evidence` |
| `named-exception-identity` | One exact nonlocal URI exemption silently covers its whole package or an alias spelling | reachability-design D-001, D-004, A-004 | Unit 6 | `named-mask-evidence` |
| `actual-named-provenance` | A fixture binding is treated as proof of real package, SDK or Flutter identity | reachability-design D-003, A-007 | Unit 6 | `named-compiler-evidence` |
| `linked-route-integrity` | Linked reachability bypasses independent inventory or weakens legacy owned-source scope | reachability-design D-006, A-019, I-014 | Unit 7 | `linked-dispatch-evidence` |
| `wire-and-exit` | Captured or compiled CLI loses proof, uses the wrong channels or changes status precedence | reachability-design R-008, D-005, A-008 | Units 3 and 8, Compatibility | `compiled-check-evidence` |
| `product-norm` | Durable product rules omit an approved behavior or silently extend traversal | reachability-design I-001, A-010 | Units 3 through 6, product authority | `product-authority-evidence` |
| `owner-lifetime-norm` | Durable owner text assigns wrong phase, state lifetime or budget | reachability-design I-002, A-011 | Units 1 and 3 through 6, owner authority | `architecture-authority-evidence` |
| `machine-norm` | Machine contract yields a different grammar, exception relation, proof or status | reachability-design I-003, A-012 | Units 2 through 7, machine authority | `machine-authority-evidence` |
| `qualification-norm` | Assignment text widens cycle eligibility or changes fact/recheck order | reachability-design I-005, A-014 | Units 1 and 3 through 6 | `assignment-authority-evidence` |
| `acceptance-norm` | Durable acceptance substitutes finite or captured observations for compiler, replay or process proof | reachability-design I-006, A-015 | Units 2 through 8, Verification Gate | `acceptance-authority-evidence` |
| `bundle-byte-receipt` | Changed normative files or reference bytes leave a stale receipt or change public versions | reachability-design R-008, I-011, A-016. bundle-rules | Every bundle-writing unit, Order Constraints | `bundle-receipt-evidence` |
| `operator-guidance` | The documented example activates a different rule or omits the executable prerequisite | reachability-design I-012, A-017 | Unit 8 | `guide-evidence` |
| `unreleased-description` | The log implies mandatory checking, wrong status or released availability | reachability-design I-013, A-018 | Unit 8 | `release-note-evidence` |
| `scope-exclusions` | Acquisition, source queries, third-party traversal, public test seams or wire structures expand beyond the approved boundary | reachability-design R-006, D-003, D-005, H-003. request | Out of Scope | `assessment-direction-evidence` |
| `architecture-reentry` | Implementation proceeds despite an unproved endpoint, a wider lifecycle or a new output contract | reachability-design H-001, H-002, H-003 | Order Constraints and Verification Gate | `acceptance-authority-evidence` |
| `committable-boundaries` | A unit admits inert syntax, leaves unused preparation or combines unrelated results into an oversized diff | request. reachability-design D-001 through D-006 | Order Constraints, each execution unit and Verification Gate | `runtime-policy-evidence` |

## Repository Evidence

- `lib/src/plan/policy_schema.dart:23` / YAML root: a closed key set precedes policy publication -> activate only syntax whose Check consumer is in the same valid unit.
- `lib/src/plan/policy_admission.dart:269` / policy semantics: forest, layers and normalized paths are resolved before Plan construction -> validate references against those existing definitions and publish original pointers with one immutable rule model.
- `lib/src/plan/plan.dart:416` / local ownership: the target-first access query returns ownership and its verdict together -> consume already held owners or existing assigned source ownership. Do not make direct permission a reachability filter. Ancestors come from `lib/src/plan/plan.dart:496` and the scope-first rule from `lib/src/plan/plan.dart:571`.
- `lib/src/plan/repository_path.dart:11` / literal path boundary: normalization rejects wildcard characters and canonicalizes separators and NFC -> reuse its existing literal semantics and confine glob recognition to the new selector.
- `contracts/json/policy.schema.json:1098` / parsed policy root: closed parsed-data shape coexists with executable YAML and semantic admission -> align currently supported data shape at every activation. The existing generated derivative reads only the shared path pattern at `tool/validation/generate_policy_path_pattern.dart:6`, which this change preserves.
- `contracts/README.md:60` / standalone export mirror: the public schema owns the version structure, the independent export schema consumes its local copy and the complete definitions are parity-checked at `test/contracts/public_contract_test.dart:47` -> preserve that existing contract without a new schema mirror or version change.
- `lib/src/inspection/assessment.dart:1409` / terminal visit: raw suppliers and disputed repeated facts are absent before original direct facts reach the graph -> add the new projection there and preserve independent findings.
- `lib/src/inspection/code_dependency_cycles.dart:19` / file adjacency: the current optional branch already stores distinct same-owner file pairs and their ranked original facts -> give the replacement an immediate existing cycle consumer and lend the same projection to reachability once enabled.
- `lib/src/inspection/project_evidence.dart:305` / named targets: key, full URI and optional entry file are independent fields. The public projection at `lib/src/inspection/assessment.dart:1837` drops the key -> consume the proof key before projection instead of reconstructing it or adding a public field.
- `lib/src/plan/project_format.dart:117` / selector namespace: the bound format already admits exact qualified dependency tokens -> reuse that vocabulary without an additional adapter implementation or table.
- `lib/src/inspection/inspection.dart:304` / replay owner: Assessment produces findings before independent replay, and completeness incorporates late errors and cancellation at line 342 -> let Inspection gate only absence-based warnings after that predicate.
- `lib/src/cli/cli.dart:59` / command consumer: the command dispatches existing Inspection and forwards its report. `lib/src/cli/cli_output.dart:170` serializes exactly one line and maps status -> verify actual existing transport and exits without adding a renderer route.
- `contracts/json/public-result.schema.json:142` / diagnostic envelope: existing codes, message and nullable anchors support the new results -> retain one structured primary location and encoded evidence for all edges in the message.
- `test/module_structure_test.dart:406` / executable owners: explicit reach families and standard capabilities at line 180 govern production imports -> add exact Assessment entries at the owner's verifier. The selected injected edges at lines 1404 and 1702 are negative controls, not a second inventory of all admissible capabilities.
- `contracts/json/oracle/linked.dart:218` / finite consumer: separately supplied cycle facts are a precedent and the current route requires owned sources -> preserve that scope and use authored reachability inputs at the eligible linked route and separate finite authority beyond it.
- `test/inspection/adapter_boundary_test.dart:54` / existing neutral route: an alternate bound format reaches common Inspection across projects -> exercise adapter-neutral facts there and retain production rejection as a distinct observation.
- `docs/spec/acceptance.md:323` / acceptance seams: loader, finite comparison, common qualification, real compiler and captured CLI prove different claims -> retain their separate observations and actual process evidence.
- `contracts/run_tests.dart:11` / byte receipt: the aggregate tool reads the actual bundle inventory -> refresh coverage and digests after each bundle amendment under `contracts/README.md:51` and maintain the separate revisions and unchanged wire/policy values.
- `docs/planning/README.md:8` / active registry: direct dated files are registered by placement and history requires lifecycle completion -> avoid planner index mirrors and defer lifecycle transitions to integrated completion.

## Boundaries

Owner: Plan owns configuration admission, normalized selectors, ancestry and immutable policy. Common Assessment owns qualified edges, the shared file adjacency and its proof. Inspection owns the complete-only warning gate after independent replay. CLI owns current JSON2 and exit mapping. The finite reference and linked consumer own only test judgment.

In Scope: The optional named rules and selector domain of reachability-design D-001 and D-002, qualified graph and evidence of D-003 through D-005, independent comparison of D-006, and all I-001 through I-015 transitions. Use those working leaf placements at their stated owners. Syntax expansion in the execution sequence is additive and fail-closed until each new form has its owning check in the same unit.

Out of Scope: Package-manager traversal beyond a proved terminal, new language or adapter support, resolver and native acquisition changes, runtime or symbol-level reachability, source inspection in policy-only commands, new embedding or proof-only public APIs, version changes, new wire fields and delivery or package-layout modifications. Authority is reachability-design R-006 through R-008 and H-003. Existing installed-route claims still need their own actual evidence when made.

Source of Truth: The accepted YAML supplies rule instances. The parsed policy schema owns external parsed shape. Existing Plan admission applies that shape and its distinct YAML and semantic checks before publishing one immutable runtime value. Check both consumers directly whenever supported shape expands. Use existing Plan ownership and ancestry, qualified facts and proved keys. Retain one ranked representative per exact pair and share the same-owner partition with the cycle consumer. Normative requirements, owner docs and machine and assignment contracts own their respective meanings. Guides, finite fixtures and the byte receipt consume those values without owning production truth. Preserve the existing bounded export parity consumer and generated literal path derivative.

Compatibility: Keep policy v2 and JSON2, existing facts, counts, coverage, identity, direct access and cycle results, policy-only queries, transport and package layout. Omitted and empty rules are inactive. Existing closed loaders require an upgrade before opt-in. The new named violation and warning use existing channels and one first-edge structured anchor where evidence exists. Complete violations are negative/1, incomplete results remain incomplete/2 with known findings, and warnings alone do not affect the exit. No persistence or migration is introduced.

Order Constraints: Maintain direct proof and affected durable authorities with each activated behavior. The file-cycle route consumes the replacement immediately. Build the independent finite reference with its own authored cases, then attach it to the eligible linked consumer. Schema and YAML admission only accept forms that check already enforces in that unit. Refresh the bundle receipt after each unit's amended contract bytes. A change covered by reachability-design H-001, H-002 or H-003 stops dependent work for architecture resolution. Unit proof and affected final checks precede integration and planning lifecycle closure.

Temporal Surface Closure: Follow adapter retirement, raw merge and repeated qualification with synchronous Assessment. Derive and consume the graph there, then release it before any replay hook or await. Independently recheck original inputs and apply the existing cancellation, coverage and error predicate. Keep positive findings under late failure, with no reopen, recomputation or hiding of known proof. Emit unmatched-exception warnings only after complete is decided.

All-Or-Nothing Failure Boundary: The feature adds no irreversible or persistent mutation and does not modify the existing report writer. Rejected policy produces no usable Plan or adapter work. Completed qualified proof is carried to the existing report path even when independent subsequent work is incomplete.

Negative Proof And Fixture Quarantine: Authored graph inventories, endpoint expectations and named keys remain test-only. A published fact list is compared to separately supplied evidence before using the finite comparator. Retain legacy owned-source linked scope. The separate finite and neutral routes handle cases beyond it. Exercise invalid shape, ineligible facts, raw and repeated withholding, wrong witness/channel/anchor, and simultaneous fact and finding deletion. Keep alternate vocabulary out of production admission.

Bounded Recognition Scope: Amend only the closed opt-in policy block, its declared one-field selectors and exact edge-exception forms. Bound glob recognition to the canonical component rules of D-002 and the existing selector vocabulary. Report the original invalid location and stop before Plan publication. Finite and module-structure guards use their existing owners and never widen source or resolver recognition.

Work Budget And Cost Displacement: Construction compiles policy tokens once per Plan and takes one existing terminal visit of surviving facts with no repeated qualification, ownership work or acquisition. Retain one original representative per pair, one shared same-owner partition, and no reachability graph for absent or empty rules. Mutation/update/replay has no graph update or second graph scan and retains the existing independent original-input pass. Freeze/publication passes only findings and compact unmatched exception evidence to final completeness, with no reconstruction after replay or state carried to another invocation. Query/read uses one bounded multi-source graph traversal per rule with O(V) rule scratch, O(R(V+E)) graph work plus selector cost, O(P × L) per glob comparison, one source match per source and lazy at most one target match per reached file per rule. Check exception presence by exact lookup per pair. Cleanup/rollback releases temporary graph and scratch before replay. No install or rollback is added because there is no persistent change. Use direct per-phase work observations; equivalent reports do not demonstrate the bound.

## Execution Units

### [ ] Unit 1: Reuse the existing file-cycle projection

Owner: Common Assessment and the production module-boundary verifier.
Boundary: Existing optional same-owner file cycles from qualified fact admission to the exact current witness.
Verification Profile: `REFACTOR`
Change: Move ordered file-pair retention and original-evidence ranking to the owning file projection used immediately by current intra-module file cycles. Maintain the module cycle route, optional activation, current eligibility and release point. Replace the old file storage path in this unit. Classify the extracted leaf in the existing Assessment guardrail and align owner and Stage F documentation with the live topology.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `cycle-projection-compatible` | Current file cycle opt-in and off controls with parallel, distinct-owner, self and reverse relations | Run ordinary policy and common checks across the projection replacement | Current module findings, optional same-owner witnesses and exact original spans remain equivalent | Existing access, declared warnings, counts and recheck behavior stay in force and the old file-storage path retires |
| `assessment-direction-preserved` | Extracted and later graph leaves enter existing production module rules | Inspect the admitted import graph and evaluate a forbidden direction or capability control | The leaves are Assessment consumers and prohibited reach and excess encoding capability are rejected | Preserve the existing native/Plan boundaries and adjust the same guardrail with each affected new leaf |
| `graph-owner-authority` | The live cycle storage is moved and the later reachability path shares it | Reconcile current architecture with the actual graph owners and lifecycle | The owner text describes the live consumers, pair ownership, qualified fact source and release and replay order | Refresh the same owner text with each graph-affecting unit. Product requirements and schema retain their own roles |

Depends On: None

### [ ] Unit 2: Establish independent finite proof

Owner: The contract bundle's finite evidence boundary.
Boundary: Authored policies or selector sets, typed expected facts and serialized report judgments, independent from the runtime.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Add the finite reachability comparator with independent authored expectations for selector sets, full input inventory, named keys, and a bounded shortest positive proof. Give it direct finite authored cases and corruption controls, including unowned or terminal-outside-corpus cases. Record its proof limits and receipt. Leave the runtime grammar and linked consumer behavior as they are until their owning units.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `finite-inventory-judgment` | Authored complete and partial facts with independent named keys, parallel witnesses, exceptions and literal expected results | Compare authored correct and corrupted JSON2 reports | Exact valid findings and warnings are admitted and any omitted non-witness fact, fabricated proof, wrong key, pointer, channel or span is rejected | Coherent fact-plus-finding deletion is detected. Production matcher, traversal and fixture vocabulary are not evidence authorities |
| `fresh-bundle-receipt` | A unit changes normative bundle bytes or adds a finite reference and its cases | Refresh the contract bundle receipt | The actual path inventory and digests agree with the final bytes and revisions record the amendment | Apply after every bundle amendment and retain policy and public schema versions |

Depends On: None

### [ ] Unit 3: Enforce named bans on local files

Owner: Common Inspection's qualified check, with the corresponding Plan and public policy admission.
Boundary: A complete named local rule with exact or directory-prefix path endpoints, from closed policy to a positive Check finding.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Admit the explicit opt-in map, exact and prefix local selectors, and Plan generation ownership at the existing policy boundary. Feed eligible local facts from the single qualified pass into the existing same-owner and remaining partitions. Produce the deterministic shortest positive proof using existing JSON2 diagnostic fields, with checked-direct-edge policy remaining independent. Retain the finding on incomplete runs. Bring the admitted shape, qualification and diagnostics authorities in sync with this working slice. Unsupported later selector and exception forms remain invalid until their owning slices.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `strict-local-policy` | Old policies and authored valid or malformed named local configurations | Load actual YAML through Plan | Omitted and empty maps stay inactive. The supported closed slices admit typed values and reject invalid or not-yet-enforced forms at the original pointer | No rejected Plan or adapter acquisition. Carry the same check through each supported grammar expansion |
| `parsed-local-policy` | Authored parsed policies exercise new and existing root and path forms | Validate against the parsed-policy authority | The schema accepts the exact active data shapes and rejects unsupported fields and wildcard syntax in old literal fields | YAML grammar, reference admission and original error provenance stay with Plan |
| `frozen-policy-selection` | A Plan successfully loads the named rule and an old policy separately | Mutate caller values or policy bytes after load and use the existing query and check routes | Only a new Plan can select the changed configuration. Old queries still use the old projection without compiler acquisition | Observe actual policies, valid generation and acquired boundaries, with no secondary runtime settings |
| `local-chain-verdict` | A split-service and a connected case have all direct permissions granted, with canonical aliases and local boundary targets | Run ordinary common check | Only the actual qualifying chain produces the new error. Unowned local files and a confirmed repository terminal can be selected by path without synthetic outgoing edges | No architecture-ID stitching, unknown or reverse edge or duplicated boundary rule |
| `deterministic-shortest-chain` | Direct, indirect, equal-length, overlapping, real return and no-edge cases use known locations | Search under permuted factor and fact discovery order | One shortest positive witness per violated rule, reverse vertex tie order and exact ranked original evidence | Preserve original path, full range, project and context per step and first-edge structured anchor |
| `qualified-forward-domain` | Confirmed forward, conditional and type-only facts, ambiguous contexts and ineligible controls occur across projects | Project existing surviving facts and run the ban | Reachability uses the qualified static relation and preserves relevant incompleteness | Reverse membership, unresolved facts and unauthorized fixture recognition stay ineligible |
| `raw-conflict-proof-exclusion` | A would-be chain depends on an invalidated raw supplier, with an independent chain | Run common check with conflicting original observations | The unsupported proof is absent and the independent violation is retained under incomplete | Match actual supplier conflict and admitted facts, not only status |
| `repeated-conflict-proof-exclusion` | A would-be chain depends on disagreement within repeated acquisition, with an independent chain | Reconcile actual repeated input before projecting | The disputed operand cannot support a finding even if it would have closed a path | Retain the unrelated qualified findings and established coverage behavior |
| `compiler-local-proof` | Prepared Dart source has aliases, exports, conditional branches, and independently specified source ranges | Inspect it with the new rule active | The compiler-backed canonical path and selected actual transition ranges agree with the independently authored fixtures | A finite alternative adapter is not compiler evidence |
| `bounded-projection-work` | Qualified inputs run with omitted, empty, cycle-only, reachability-only and dual activation, then a repeated invocation | Project graphs and complete recheck | Exactly the appropriate compact state is used, the same-owner pairs are shared, and measured work and lifetime obey the stated phase bounds | Preserve current cycle findings, with no graph state in replay, duplicate access resolution, extra I/O or retained cross-invocation state |
| `product-rule-authority` | Local rule enforcement starts and later slices extend the accepted rule forms | Reconcile the owning product requirements with the current Check behavior | Each activated behavior, proof, incompleteness status and terminal limit is correctly stated | Amend the requirements with activation and reconcile the full approved set at completion |
| `machine-rule-authority` | The bundle starts defining the admitted opt-in and extends it when working forms land | Reconcile the normative machine contract with admitted input and observed report | Accepted shapes, attribution, proof selection, channels, status and evidence scope agree with the actual owner boundaries | Preserve the existing versions and keep each semantic rule in its current authoritative contract |
| `qualification-authority-current` | The same qualified-fact visit provides different cycle and reachability projections | Reconcile the Stage F authority with actual admission and replay | Eligibility, provenance, graph retirement and retained findings are accurate for each projection | Reconcile every change to Stage F and preserve the prior cycle and independent replay meaning |

Depends On:
- Unit 1 — produces: the live same-owner pair projection and representative evidence; consumed as: the shared member partition of the reachability graph.

### [ ] Unit 4: Apply local edge exceptions and gate unmatched warnings

Owner: Inspection rule traversal and final completeness publication.
Boundary: A local exact ordered pair from policy admission through its one rule and final warning channel.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Admit local exact exceptions with first original normalized-pair pointers. Mask only their precise directed pairs for the named rule and determine unmatched membership before graph release. Publish warning candidates only after final Inspection completeness. Align admitted syntax and warning semantics with the machine and product authorities.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `local-exception-mask` | Multiple rules share an edge, an independent path remains, and duplicate local exception spellings normalize to one pair | Admit and check the local exceptions | Only the intended directed pair of its own rule is masked and the alternate path remains a violation | Exact file-only exceptions, stable first pointer and membership independent of path discovery |
| `final-warning-gate` | Present but disconnected and absent pairs coexist with proved and empty searches under clean, partial and late failure conditions | Compute positive evidence and perform actual independent replay, failure or cancellation | Only absent pairs on complete checks warn. Incomplete reports keep known proof, omit warnings and return incomplete/2 even if no proof exists | Status qualification follows real replay and cancellation. No reopening graph or moving membership work past the replay boundary |

Depends On:
- Unit 3 — produces: enforced named rules with qualified positive witnesses; consumed as: the rule-local graph and proof route filtered by exact pairs.

### [ ] Unit 5: Select structural groups and bounded path patterns

Owner: Plan selector admission and matching.
Boundary: Structural and glob selectors expanded into endpoint selection for already enforced local bans.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Admit ordered-policy original pointers for typed declared modules and subsystems, and use scope-aware ownership plus existing ancestry to select descendants. Add bounded component glob matching for path selectors only, retaining existing exact and prefix paths. Extend parsed-policy shape, Plan proofs and authority text with each newly supported selector.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `structural-selectors` | Multiple typed module and subsystem selectors encounter nested, unowned, excluded and out-of-scope paths | Admit rules and check independently known endpoints | OR selection includes all intended descendants and assigns no hidden owner. Wrong-kind and missing references fail at their original pointers | Existing ownership and ancestry are the sole source. An independently matched path remains legal |
| `bounded-glob-selectors` | Exact, prefix, wildcard and malformed paths overlap independently listed canonical file endpoints | Admit selector patterns and check graphs | Only the defined component and zero-or-more segment semantics select paths. Wrong syntax is rejected without acquisition | Preserve portable normalization, case, exact exception paths and the old literal path grammar everywhere else |
| `selector-work-lifetime` | A compiled pattern is used on a graph with dense incoming edges and unreachable targets | Admit Plan, traverse active rules and recheck | Compile once per Plan, match at most once per covered vertex role at the required phase, and bound each component comparison | Retain only rule-local scratch and perform no filesystem matching or deferred replay work |

Depends On:
- Unit 3 — produces: admitted, enforced local source and target selectors; consumed as: the common matching boundary extended with structural and glob forms.

### [ ] Unit 6: Stop confirmed chains at named dependencies

Owner: Common Assessment and Plan's existing bound selector vocabulary.
Boundary: Proven external or SDK target and exact URI exception from the qualified fact, including compiler proof.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Admit target-only dependency selectors and a named exception endpoint with exact key and full identity URI. Use the existing proved key independently of public URI spelling, optional entry file and direct permission. Add terminal named edges to the remaining graph partition and complete their public witness and mask behavior. Integrate current-source compiler proof and extend affected contract authorities.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `proved-terminal-dependency` | Qualified named facts and local or unresolved lookalikes, with and without optional entry-file evidence | Check rules with named target selectors | Real proved package and SDK keys match as terminals, with complete evidence when available, and lookalikes cannot supply a named target | Exact format vocabulary, no named source selector, no package-manager continuation, no new reads or public key field |
| `exact-named-mask` | One source has two proved URI targets in the same key, with an exception for one exact URI | Admit and check the exact exception | Only the matching named edge is masked and the unmasked URI still yields a finding | Reject malformed targets at original pointers and preserve original facts and other rules |
| `real-named-compiler-proof` | Prepared real hosted and SDK/Flutter source and independently known target origins and directive locations | Run the owning Dart and Flutter Inspection routes | The correct qualified keys and terminal identities and actual source ranges determine findings, including alias and local/unresolved controls | Claim only actually prepared origin, compiler and host evidence |

Depends On:
- Unit 4 — produces: exact rule-local masking and final unused-exception policy; consumed as: the existing exception semantics extended to proved key-and-URI endpoints.

### [ ] Unit 7: Route eligible linked reports through independent judgment

Owner: The existing linked contract comparator.
Boundary: The authored inventory-backed reachability route and existing legacy linked input scope.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Connect eligible linked Check cases to the finite reachability comparator when the independent inventory is supplied. Keep actual diagnostic channels separate and reject reachability findings that have no authorized route. Keep legacy owned-source validation and the separate beyond-scope comparator. Update the linked machine contract, evidence route and receipt together.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `linked-reachability-routing` | Existing linked cases and independently authored reachability cases include missing inventories, invalid channels and an unowned-source control | Run normal and eligible linked comparisons | Valid linked cases compare the authored input and exact reachability outputs. Legacy comparisons preserve their original scope and misplaced, unsupported or silently dropped results are rejected | Use the separate finite or common route beyond the legacy precondition and keep evidence non-production |

Depends On:
- Unit 2 — produces: the tested independent finite comparator; consumed as: the linked route's authoritative finite evidence comparison.
- Unit 5 — produces: the full local selector domain; consumed as: the policy domain in eligible linked cases.
- Unit 6 — produces: named targets and exceptions under the existing report; consumed as: the typed coverage of linked reachability evidence.

### [ ] Unit 8: Verify the complete command and publish operator guidance

Owner: Existing CLI and process evidence, current-source guide and Unreleased history.
Boundary: The fully enabled Check report on real command routes and accurate user-visible guidance.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Verify captured and actual compiled command results with the complete rule domain and authored inputs. Add only the focused process coverage needed for report framing, status and attributable chain evidence. Publish the working YAML example, upgrade prerequisite, exact exception semantics and Unreleased scope, and finish the acceptance authority.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `captured-check-transport` | An authored existing check seam observes active and inactive policies and proven complete or incomplete results | Run normal CLI dispatch with captured streams | Existing JSON2 output transfers each new diagnostic to its exact channel and maps complete and incomplete statuses correctly | Check primary anchor, chain and absence of new fields. Captured output makes no OS-process claim |
| `compiled-check-transport` | A prepared project and actual compiled executable exercise complete negative, complete warning-only, incomplete with a proof and inactive control | Invoke the real check command | Actual exit and both streams agree with the expected single JSON line, exact channel, proof and original coordinates | An existing direct-access or cycle error cannot substitute for the named diagnostic. Installed and host claims require their own actual routes |
| `working-opt-in-guidance` | A reader follows the current-source YAML example in a project with its declared endpoints | Load and check the shown policy | The sample activates the intended ban and exception and correctly explains the upgrade prerequisite and report behavior | Link to the machine authority and retain an inactive control |
| `accurate-unreleased-scope` | Current-source active and inactive command results are known | Compare Unreleased description with the owning results | The note describes the opt-in, warning and status as unreleased behavior | No mandatory, installed or released feature claim without corresponding evidence |
| `separate-acceptance-authority` | Each activated behavior has an owning acceptance seam and the complete CLI route can be exercised | Reconcile the acceptance authority with each actual proof family | Every required Plan, finite, neutral, graph budget, replay, compiler, captured and process route states its separate claim and limit | Update affected evidence with each unit and reconcile the combined authority at completion. Installation and platform claims require their own measured evidence |

Depends On:
- Unit 5 — produces: the complete local selector feature; consumed as: the selector examples and end-to-end command inputs.
- Unit 6 — produces: the terminal named feature and exact exception behavior; consumed as: full command evidence and accurate opt-in guidance.

## Verification Matrix

| Evidence key | Covers | Evidence class | Evidence surface | Pre-implementation witness | Pass signal | Evidence constraints and rejected proxy | Adversarial false-positive case and kill signal | Durable impact | Artifact target | Admission |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `cycle-regression-evidence` | `cycle-projection-compatible` | `TEST` | Existing common cycles, Plan warnings and real Dart cycle cases on each side of the replacement | The current cycle results have no characterization of the proposed shared storage path | Existing exact findings, proven per-edge spans, access, warnings and off behavior agree before and after | Compare ordinary Check and load outputs with established expectations. A no-throw check misses changed eligibility or representative choice | Switching storage drops a same-owner witness or treats reverse membership as forward. Exact current error and negative-control comparisons fail | `NONE` | None | None |
| `assessment-direction-evidence` | `assessment-direction-preserved` | `TEST` | Existing production graph verifier and its separate forbidden capability and transitive direction controls | The closed Assessment classification does not know the proposed leaves | Actual production graph and targeted negative import controls give the expected boundaries for each new consumer | Observe actual admitted graphs plus injected forbidden routes. A duplicate list of filenames or mere import existence is insufficient | A new Assessment leaf can transitively reach a native resolver, or the adapter reaches evaluation. The module verifier reports the forbidden direction | `UPDATE_EXISTING` | `test/module_structure_test.dart` | None |
| `architecture-authority-evidence` | `graph-owner-authority` | `MANUAL_INSPECTION` | Architecture owner text reconciled with actual callers and phase measurements | Current architecture documents only the present cycle collector | Text agrees with graph ownership, pair reuse, state and stage lifetime at each change | Compare the owner text to real caller, guard and measurement evidence. A file list does not establish state ownership | Text promises retirement at projection while graph lives into recheck. Phase observation and owner comparison disagree | `NONE` | None | None |
| `finite-inventory-evidence` | `finite-inventory-judgment` | `TEST` | Independent reachability reference with authored typed inventory and separate literal endpoint and report expectations | The cycle comparator is finite but has no named reachability judgment | Correct reports pass and omitted parallel or non-witness facts, wrong proof keys, paths, ranges, pointers and channels fail after independent inventory comparison | Compare public facts to the authored inventory, then judge positive length and warning status independently. A valid JSON document or an oracle using the production matcher is insufficient | Remove a suppressed or parallel fact and its finding together while leaving coherent JSON. The pinned full inventory rejects the report | `ADD` | Contract reachability oracle and its finite test owner | `finite-inventory-admission` |
| `bundle-receipt-evidence` | `fresh-bundle-receipt` | `STRUCTURED_DATA_CHECK` | `dart --suppress-analytics run contracts/run_tests.dart --manifest-only` from repository root and comparison of exact receipt revisions and version fields | The current receipt cannot index added reference bytes or the amended contract | Actual contract file set and digests match and policy v2 and JSON2 remain independent of the changed revisions | Read final amended bytes and actual inventory. Finite success does not establish receipt freshness or version policy | Add the reference or modify the policy schema without refreshing its recorded hash. Real enumeration or digest validation fails | `NONE` | None | None |
| `runtime-policy-evidence` | `strict-local-policy` | `TEST` | YAML Plan load and pre-adapter admission against authored good and bad maps and exact pointers | Runtime policy rejects the new key, including a coherent named local rule | Supported forms load and nulls, invalid tokens, unsupported selector roles and closed fields fail at the original binding without acquisition | Read actual Plan result, semantic errors and whether acquisition began. Successful parsing alone misses type, reference and acquisition failures | Runtime accepts a valid-looking later form but Check has no consumer, or malformed shape reaches adapter. Active verdict or admission control fails | `EXTEND_COVERAGE` | `test/plan_test.dart` and pre-acquisition controls at the common Check seam | `runtime-policy-admission` |
| `policy-generation-evidence` | `frozen-policy-selection` | `TEST` | Existing Plan generation and policy-only paths with actual policy bytes and independent adapter acquisition observation | No admitted runtime value can currently demonstrate named-rule generation isolation | Classified values survive changes in the original document and queries initiate no source/SDK work | Observe both the existing Plan generation and a fresh load. Repeatedly reading an unchanged policy does not prove isolation | Plan reads the rule again after the file is edited, or policy-only validate performs the check. Old-generation results or acquisition control fail | `EXTEND_COVERAGE` | `test/plan_test.dart` and existing policy command boundary | `policy-generation-admission` |
| `parsed-shape-evidence` | `parsed-local-policy` | `TEST` | Parsed policy schema controls for each activation and matched shape inputs at executable YAML admission | Closed parsed shape rejects the entire new named block | The schema recognizes exactly the introduced shapes, including late selector/exception expansions, while old literal fields reject glob | Compare authored expected outcomes in both shape boundaries. Treat YAML grammar, references and semantic validity as separate. Matching names is insufficient | JSON schema permits a wildcard in owns or fails a newly enforced exception. Schema negative or matching shape pair fails | `EXTEND_COVERAGE` | `test/contracts/public_contract_test.dart` | `parsed-policy-admission` |
| `file-verdict-evidence` | `local-chain-verdict` | `TEST` | Existing neutral Inspection boundary with split-service graph and independently authored connected, unowned and outside terminal controls | There is no verdict distinguishing permitted local file reach from permitted individual edges | Dedicated finding appears only on the expected actual chains and retains the precise path identity | Observe normal program fact admission and actual proof. Module reachability, exit 1 or synthetic finding can pass on the wrong graph | A module projection connects service/api to independent service/job, or drops an unowned intermediate. False-positive and authored positive comparisons fail | `EXTEND_COVERAGE` | `test/inspection/adapter_boundary_test.dart` | `file-verdict-admission` |
| `shortest-chain-evidence` | `deterministic-shortest-chain` | `TEST` | Authored neutral production Check cases for shortest, equal and returning routes and original locations | No existing Check output gives the named positive proof | Exact canonical witnesses and representatives agree under reordered facts, and overlaps alone remain clean | Assert complete witness, edge evidence and first anchor independently of production choice. Expected length alone misses wrong paths | A traversal chooses a longer route, accepts a zero-length overlap or changes the span when edges arrive reversed. Exact witness comparison fails | `EXTEND_COVERAGE` | `test/inspection/adapter_boundary_test.dart` | `shortest-chain-admission` |
| `forward-eligibility-evidence` | `qualified-forward-domain` | `TEST` | Bound neutral adapter exercises qualified positives and negative edges with multi-project and ambiguous contexts | Existing qualification and cycle eligibility provide no named Check witness | Only surviving forward paths supply findings, independently denied access remains visible, and ambiguous coverage remains partial | Inspect actual attributed report facts and independent exact verdicts. The alternate adapter must exercise the fact pipeline and production rejection separately | Reverse membership creates a path or the bound fixture vocabulary becomes valid production input. Witness comparison or real pre-acquisition rejection fails | `EXTEND_COVERAGE` | `test/inspection/adapter_boundary_test.dart` | `forward-eligibility-admission` |
| `raw-withholding-evidence` | `raw-conflict-proof-exclusion` | `TEST` | Real common conflict/replay fixture supplies contradictory original observations and independent graph evidence | Current raw conflict suite cannot detect an unsupported named proof | An incomplete report retains the disjoint witness and omits the path sourced from the invalidated project | Inspect original conflicting observations and exact qualified report proof. Incomplete alone can hide a false finding | Graph admits both projects before merging and hides conflicted public facts. The unsupported extra violation fails the exact result | `EXTEND_COVERAGE` | `test/input_mutations_test.dart` | `raw-withholding-admission` |
| `repeat-withholding-evidence` | `repeated-conflict-proof-exclusion` | `TEST` | Existing repeated-evidence suite feeds incompatible actual operands and independent positives to Assessment | Current repeat reconciliation can be observed, but no named reachability proof is checked downstream | A path depending on the withheld operand is absent while independent proved facts and findings remain | Exercise real repeated qualification and its consumer. Observing only the public facts does not eliminate early, erroneous graph construction | A repeated disputed edge is excluded from facts but already stored in the graph. The wrong accompanying violation fails | `EXTEND_COVERAGE` | `test/inspection/assignment_test.dart` | `repeat-withholding-admission` |
| `local-compiler-evidence` | `compiler-local-proof` | `TEST` | Real prepared Dart project aliases, exports and conditional branches through current Inspection | Existing real source tests confirm direct evidence, not the named terminal proof | Actual canonical local chain and original directive ranges match independently authored expectations | Compare real source coordinates and canonical resolution. A neutral fixture or a matching final path alone cannot prove compiler branches | Alias spelling becomes a separate vertex or compiler-selected one platform arm hides a confirmed other branch. The actual witness comparison fails | `EXTEND_COVERAGE` | `test/dart_inspection_test.dart` | `local-compiler-admission` |
| `terminal-budget-evidence` | `bounded-projection-work` | `TEMPORARY_REPRODUCER` | Measure actual terminal work, allocations and source/replay boundary for inactive and enabled combinations and repeat invocations | The current cycle route has no combined reachability graph against which to observe share and phase bounds | Each phase meets the owner visitation and retention bounds and the graph expires before replay | Observe actual fact visits, pair keys, search scope, scratch, release and native work. End results, time and published edge counts can conceal duplicate state or displaced work | Store same-owner pairs in two maps, or rebuild the graph after replay. Projection retention or replay work exceeds the bound even though JSON agrees | `NONE` | None | None |
| `product-authority-evidence` | `product-rule-authority` | `MANUAL_INSPECTION` | Owning requirements compared with admitted rules and direct product results after each slice | Current requirements describe direct permissions and cycles and omit named reach | Product text describes the actual stable selectors, exceptions, proof, completeness and terminal boundaries for each completed slice | Compare against independently observed local, named and late-failure results. Text existence is insufficient | Requirements say metadata traversal continues into the package. Terminal behavior and the approved exclusion contradict the text | `NONE` | None | None |
| `machine-authority-evidence` | `machine-rule-authority` | `MANUAL_INSPECTION` | Machine contract reconciled with JSON and admission results against approved rule semantics | Current contract has no named proof or complete-only warning channels | Public authority yields the admitted token and exact pair rules, positive proof, attribution, status and fixture scope | Read saved normative sections and compare directly to governed behavior and the approved design. Unchanged JSON2 fields alone cannot demonstrate semantics | Normative contract permits a package-wide exception or mismatched warning precedence. Authored exact-pair and status cases contradict it | `NONE` | None | None |
| `assignment-authority-evidence` | `qualification-authority-current` | `MANUAL_INSPECTION` | Assignment authority reconciled with actual qualification, pair eligibility and post-qualification replay | Existing Stage F contract covers cycles only | Its two projections and lifetimes describe all qualified edges, conflicts and old code-cycle restrictions accurately | Compare the owner text with raw/repeated and late observations. A fact wire field is not an eligibility proof | Revised text says reachability can consume withheld facts or old file cycles now use external edges. Qualified result comparisons contradict the authority | `NONE` | None | None |
| `local-mask-evidence` | `local-exception-mask` | `TEST` | Existing neutral Check with exact normalized paths, disjoint rules, alternate path and disconnected present exception | Policy cannot express a local exact reachability exemption | Only the targeted directed pair in its own rule is ignored and a different eligible path remains proven | Assert exact route, stable first pointer and unmatched calculation independently of path search. A single suppressed report may pass for a broad mask | Mask every outgoing edge from the source or treat an early-unvisited edge as unused. Alternate-path or disconnected-present case fails | `EXTEND_COVERAGE` | `test/inspection/adapter_boundary_test.dart` | `local-mask-admission` |
| `final-completeness-evidence` | `final-warning-gate` | `TEST` | Existing original-input replay, late mutation and delivered cancellation or recheck-failure seams with matched complete controls | Existing final completeness carries cycles but cannot test reachability warnings and proof together | Completed absent exceptions warn. Late changes/errors suppress those warnings, keep known violations, and incomplete empty search never passes | Observe actual inputs, delivered event, recheck and final status. Injecting a final incomplete flag alone cannot detect early publication or reacquisition | A warning computed early remains in the late-incomplete report or incomplete drops the proof. Actual replay controls fail the exact channel and status checks | `EXTEND_COVERAGE` | `test/input_mutations_test.dart` and `test/runtime_failure_test.dart` | `warning-gate-admission` |
| `structural-selection-evidence` | `structural-selectors` | `TEST` | Plan and common Check with independently declared ancestry and endpoint sets | Current structure describes owners but no named rule can select them | Typed module and recursive subsystem references select exact expected files and invalid kinds fail at original pointers | Observe scope and exclusion-aware ownership on actual paths. A correct matched count can hide an incorrect descendant or hidden owner | An excluded file under raw owns is selected by subsystem, or only immediate children are used. Exact selector and proof controls fail | `EXTEND_COVERAGE` | `test/plan_test.dart` and `test/inspection/adapter_boundary_test.dart` | `structural-selector-admission` |
| `glob-selection-evidence` | `bounded-glob-selectors` | `TEST` | Authored expected canonical endpoint sets for prefix, zero/multiple components and malformed glob cases at the Plan and rule seams | Existing path grammar can only match exact and prefix paths | Bounded glob syntax accepts exactly expected forms and matches the correct endpoint set independently of plain literal paths | Compare authored positive and negative endpoints and exact guards. A sample glob that matches one file cannot distinguish greedy or platform-specific behavior | A single star crosses separators or a root traversal wildcard makes a hidden match. Exact independent endpoint and admission control fails | `EXTEND_COVERAGE` | `test/plan_test.dart` and common selector coverage at the existing Check boundary | `glob-selector-admission` |
| `selector-budget-evidence` | `selector-work-lifetime` | `TEMPORARY_REPRODUCER` | Observe Plan-generation compilation, component matching work and vertex reuse on dense, disconnected and long patterns | The current literal matcher has no compiled reachability pattern state or per-rule cost to measure | Bounded compilation and matching occur only at their owned phases, with required comparison and scratch bounds | Count observed work across load/traversal/replay on matched controls. Timing and equal matches cannot demonstrate absence of repeated work | A target pattern runs once per incoming edge or an adversarial pattern backtracks exponentially. Direct per-vertex or size bound fails | `NONE` | None | None |
| `named-terminal-evidence` | `proved-terminal-dependency` | `TEST` | Neutral Check facts with an independently supplied proof-key vocabulary, distinct URI/specifier and disputed optional entry-file controls | Named use policy checks single edges, not common reach from another file | Key-based named terminal proofs match for authorized target vocabulary and lose no edge merely because an optional entry-file facet is unavailable | Observe facts, proof name and terminal path. Testing only literal package strings cannot distinguish evidence from spelling | A package-looking local target is treated as external or missing entry file drops a confirmed named result. Exact positive and negative checks fail | `EXTEND_COVERAGE` | `test/inspection/adapter_boundary_test.dart` | `named-terminal-admission` |
| `named-mask-evidence` | `exact-named-mask` | `TEST` | Common Check with two same-key URI targets, a scoped exception and exact-vs-variant URI inputs | There is no reachability exemption keyed by named target identity | The exempt endpoint alone is skipped and the other URI still appears in the proof | Observe qualified identity URI and exact candidate membership. A package-level warning count is insufficient | A mask removes every target with that package key or normalizes the literal URI. The remaining path or true unmatched control fails | `EXTEND_COVERAGE` | `test/inspection/adapter_boundary_test.dart` | `named-mask-admission` |
| `named-compiler-evidence` | `real-named-compiler-proof` | `TEST` | Prepared real hosted Dart, ordinary SDK and Flutter routes with known key origins, physical alias, local and unresolved controls | Current custom package and SDK key tests provide no file-chain judgment | Actual proved origins and source ranges support the expected terminal findings through intervening files | Prepared compiler evidence and independently authored expected URI/key attribution are required. Synthetic keys prove no real origin | Use the user specifier or cache spelling instead of the proved package or SDK key. Actual alias or SDK/library proof comparison fails | `EXTEND_COVERAGE` | `test/dart_package_origins_test.dart`, `test/dart_inspection_test.dart` and `test/dart_flutter_test.dart` at their existing origin seams | `named-compiler-admission` |
| `linked-dispatch-evidence` | `linked-reachability-routing` | `TEST` | Existing linked test consumer with unchanged legacy cases and separate authored reachability inputs | Comparator only routes authored specialized cycle inventories | Reachability uses required inventory and exact channels, and existing precondition and unrelated judgments continue | Compare actual linked acceptance and rejection against separately specified expected route and the standalone reference. Testing the oracle alone misses bypass | A new finding is dropped from old comparison without invoking reachability validation, or unowned input is admitted to legacy. Missing-input and ownership controls fail | `EXTEND_COVERAGE` | `test/contracts/public_contract_test.dart` at the linked contract seam | `linked-dispatch-admission` |
| `captured-check-evidence` | `captured-check-transport` | `TEST` | Existing `CLI.run` with captured streams and authored Check inputs | Current captured Check knows no named reachability fields or statuses | Existing JSON2 envelope, correct required channels and exact first anchor and proof survive normal CLI dispatch | Observe actual captured buffers and returned outcome with an independent expected object. A helper diagnostic test or schema alone bypasses transport | Violation is written in top-level diagnostics or warning is classified as a violation. Exact captured channels and status comparison fails | `EXTEND_COVERAGE` | `test/cli_test.dart` | `captured-check-admission` |
| `compiled-check-evidence` | `compiled-check-transport` | `RUNTIME` | `dart --suppress-analytics run test/dart_check_process_smoke.dart "$EXE" "$DART_SDK"` from the root, with prepared real source and candidate executable | Existing process checks can report cycles/access but no named reachability proof or warning | Actual OS exit, exact JSON line, stderr, known proof and primary attribution agree for complete negative, warning only, incomplete and inactive | Inspect actual process result and independently authored source locations. Captured invocation, existing access exit 1 or schema alone cannot prove this | Existing private-target denial exits 1 while the named violation is missing, or incomplete output drops its proof. Exact required code, chain and exit comparisons fail | `EXTEND_COVERAGE` | `test/dart_check_process_smoke.dart` | `compiled-check-admission` |
| `guide-evidence` | `working-opt-in-guidance` | `MANUAL_INSPECTION` | Current-source README policy example loaded with the declared endpoints and independently exercised Check | No documented new-block example or upgrade prerequisite exists | The exact sample yields the intended ban and exception and correctly points to the machine authority and upgrade rule | Observe actual YAML admission and result. An attractive snippet or a matching keyword does not prove usable configuration | Sample uses a package as a source or misses the older executable restriction. Actual admission or guide/authority comparison fails | `NONE` | None | None |
| `release-note-evidence` | `accurate-unreleased-scope` | `MANUAL_INSPECTION` | Unreleased entry compared with actual active and inactive report evidence | Current changelog describes dependency cycles but no named opt-in | Entry correctly states new opt-in, warning and status without making a published or installed claim | Inspect the saved entry and actual case outputs together. A feature headline alone misses an unconditional or released claim | Change is described as mandatory on old policies. An inactive control and direct text comparison disagree | `NONE` | None | None |
| `acceptance-authority-evidence` | `separate-acceptance-authority` | `MANUAL_INSPECTION` | Owning acceptance rules compared against each receipt, graph, replay, compiler and transport evidence domain | Existing acceptance separates cycles but lacks named reachability routes and limits | Each new requirement has its own effective observation and true verification limit. H-001 through H-003 stop work when relevant | Trace actual owner seams and measurable outputs. Test names, overall status or schema success cannot establish a missing route | A source fixture is offered as OS, host or installation evidence, or a widened endpoint proceeds without resolution. Authority and route comparison fails | `NONE` | None | None |

## Permanent Artifact Admissions

### `finite-inventory-admission`: Independent finite reachability proof

Covers: `finite-inventory-judgment`
Impact: `ADD`
Failure family: A false proof survives coherent removal of supporting input
Failure mode or stable invariant: The result follows an independently pinned fact inventory and shortest positive judgment
Verification owner: The contract bundle reachability oracle
Current verification gap: Existing finite fixtures compare dependency cycles, not named path results
Failing witness: Remove a non-witness fact, then separately remove a witness and the associated finding
Durable and refactor-stable value: Detect loss and misattribution without relying on the current graph implementation or wire shape alone
Artifact target: Contract reachability oracle and its finite test owner

### `runtime-policy-admission`: Runtime admission before acquisition

Covers: `strict-local-policy`
Impact: `EXTEND_COVERAGE`
Failure family: Executable policy accepts unusable syntax or emits bad policy provenance
Failure mode or stable invariant: Each supported closed slice admits only valid named rules and rejects invalid original inputs before adapter admission
Verification owner: Plan runtime loader and bound Check admission
Current verification gap: The current executable rejects every named reachability option
Failing witness: Load the agreed minimum named local rule, then supply invalid fields, selector roles, references and types at original positions
Durable and refactor-stable value: Admission and ordinal pointer semantics protect policy users independently of parser/helper organization
Artifact target: `test/plan_test.dart` and pre-acquisition controls at the common Check seam

### `parsed-policy-admission`: Parsed policy shape

Covers: `parsed-local-policy`
Impact: `EXTEND_COVERAGE`
Failure family: The parsed fixture schema drifts from the accepted data shape or changes old literal fields
Failure mode or stable invariant: Each activated shape is available to parsed consumers while old literal path rules hold
Verification owner: Parsed contract schema test suite
Current verification gap: No named policy map is accepted by the current closed schema
Failing witness: The valid optional exact path case is rejected or a malformed nested selector incorrectly accepted
Durable and refactor-stable value: Protects a distinct machine-input boundary at low fixture cost with no copied runtime truth
Artifact target: `test/contracts/public_contract_test.dart`

### `policy-generation-admission`: Immutable generation and policy-only behavior

Covers: `frozen-policy-selection`
Impact: `EXTEND_COVERAGE`
Failure family: Later policy edits affect an existing generation or trigger native work in policy queries
Failure mode or stable invariant: The admitted selection is immutable and policy-only routes stay policy-only
Verification owner: Plan generation and existing policy query owner
Current verification gap: No admitted reachability selection exists to exercise after policy mutation
Failing witness: Change a loaded policy shape and compare old-generation state and fresh admission, observing actual acquisition
Durable and refactor-stable value: Protects the public policy generation boundary rather than a private cache shape
Artifact target: `test/plan_test.dart` and existing policy command boundary

### `file-verdict-admission`: Confirmed file reachability

Covers: `local-chain-verdict`
Impact: `EXTEND_COVERAGE`
Failure family: Independent files in one module create a false chain or actual unowned intermediates disappear
Failure mode or stable invariant: Only actual canonical-file paths establish the named rule verdict
Verification owner: Common Inspection neutral Check owner
Current verification gap: Current confirmed cycle rules cannot answer a named reachability query
Failing witness: Contrast a split service with the same endpoint files connected by evidenced imports
Durable and refactor-stable value: Direct configured result prevents both broad module false positives and dropped real file chains
Artifact target: `test/inspection/adapter_boundary_test.dart`

### `shortest-chain-admission`: Deterministic attributed positive proof

Covers: `deterministic-shortest-chain`
Impact: `EXTEND_COVERAGE`
Failure family: A finding uses wrong length, tie, source edge or positional evidence
Failure mode or stable invariant: Exact witness is a deterministic shortest positive original-edge path with first anchor
Verification owner: Common Inspection neutral Check owner
Current verification gap: Existing Check has no named positive path selection
Failing witness: Provide overlapping selectors with no edge and equal valid routes with deliberately reversed fact order
Durable and refactor-stable value: Independent expected proof keeps user-facing diagnostic semantics stable through traversal replacement
Artifact target: `test/inspection/adapter_boundary_test.dart`

### `forward-eligibility-admission`: Qualified forward facts and fixture quarantine

Covers: `qualified-forward-domain`
Impact: `EXTEND_COVERAGE`
Failure family: Reverse or unresolved operands enter a proof, or neutral fixtures become available in production
Failure mode or stable invariant: Only eligible original facts reach Assessment and fixture vocabulary stays bound to the test route
Verification owner: Common Inspection neutral binding owner
Current verification gap: Existing forward eligibility protects cycles, not named rule findings
Failing witness: Use a reverse-only link, admitted cross-project positives and an alternate vocabulary rejected by the actual production boundary
Durable and refactor-stable value: Detects eligibility and binding drift through the same existing neutral route with independent actual production refusal
Artifact target: `test/inspection/adapter_boundary_test.dart`

### `raw-withholding-admission`: Raw project conflict proof boundary

Covers: `raw-conflict-proof-exclusion`
Impact: `EXTEND_COVERAGE`
Failure family: A raw-invalidated edge creates a named proof
Failure mode or stable invariant: Only independent qualified conflicts-free graph evidence appears in findings
Verification owner: Common input observation and conflict owner
Current verification gap: Existing raw-conflict cases can retain cycle findings but do not detect a falsely retained reachability result
Failing witness: Use conflicting suppliers to build the only candidate path for one rule, and disjoint positive evidence for another
Durable and refactor-stable value: Detects stale raw supplier proof at the real merge boundary using an existing fault setup
Artifact target: `test/input_mutations_test.dart`

### `repeat-withholding-admission`: Repeated qualifier proof boundary

Covers: `repeated-conflict-proof-exclusion`
Impact: `EXTEND_COVERAGE`
Failure family: A repeated disputed operand is filtered from wire facts yet used by graph construction
Failure mode or stable invariant: One qualified fact interpretation controls both proof and publication
Verification owner: Repeated-evidence Assessment owner
Current verification gap: The existing repeated-evidence route has no named finding comparison
Failing witness: Give contradictory original operands a possible closing edge and pin an independent allowed surviving result
Durable and refactor-stable value: Detects evaluation too early even when reported facts and incomplete status are otherwise valid
Artifact target: `test/inspection/assignment_test.dart`

### `local-compiler-admission`: Actual local compiler reachability evidence

Covers: `compiler-local-proof`
Impact: `EXTEND_COVERAGE`
Failure family: A real alias or alternate compiler branch yields wrong canonical path or source coordinates
Failure mode or stable invariant: The named proof uses real direct compiler targets and spans
Verification owner: Real Dart Inspection owner
Current verification gap: No compiler fixture exercises named proof for a real local chain
Failing witness: Reach a target through an actual resolved alias and export or conditional branch that differs from the operating system-selected arm
Durable and refactor-stable value: Protects compiler-backed evidence that a neutral bound fixture can only assert as input
Artifact target: `test/dart_inspection_test.dart`

### `local-mask-admission`: Exact directed local exception

Covers: `local-exception-mask`
Impact: `EXTEND_COVERAGE`
Failure family: A broad match eliminates another path or another rule's evidence
Failure mode or stable invariant: The precise local pair is masked for one rule and the first original normalized duplicate pointer survives
Verification owner: Common Inspection rule evaluation owner
Current verification gap: No exact optional local suppression exists in the policy/check path
Failing witness: Two rules share the same pair and one has an alternate path. Add an unreachable but present exception
Durable and refactor-stable value: Detects overly broad or traversal-dependent exemptions using the configured rule boundary
Artifact target: `test/inspection/adapter_boundary_test.dart`

### `warning-gate-admission`: Final completeness and warning qualification

Covers: `final-warning-gate`
Impact: `EXTEND_COVERAGE`
Failure family: Early absence warnings survive independent failure or known positive proof vanishes
Failure mode or stable invariant: Complete status alone authorizes absence-based warnings and preserves final precedence
Verification owner: Existing Inspection replay and cancellation owners
Current verification gap: Current replay tests do not observe named warning gating with retained positive evidence
Failing witness: Deliver late change or cancellation to a case with a missing exception and a confirmed violation, with matched complete control
Durable and refactor-stable value: Protects temporal behavior at replay and cancellation without new production hooks
Artifact target: `test/input_mutations_test.dart` and `test/runtime_failure_test.dart`

### `structural-selector-admission`: Scope-aware structural endpoint selection

Covers: `structural-selectors`
Impact: `EXTEND_COVERAGE`
Failure family: Subsystem matching omits deep descendants or assigns via raw owns despite exclusion
Failure mode or stable invariant: Structural rule sets consume existing scope-aware Plan ownership and ancestors
Verification owner: Plan and common rule selection owners
Current verification gap: Current owner queries have no corresponding rule selection consumer
Failing witness: Place one target in a nested module and another outside scope under the same raw ownership claim
Durable and refactor-stable value: Proves user-visible endpoint set and original invalid reference pointers across private lookup changes
Artifact target: `test/plan_test.dart` and `test/inspection/adapter_boundary_test.dart`

### `glob-selector-admission`: Bounded canonical path selection

Covers: `bounded-glob-selectors`
Impact: `EXTEND_COVERAGE`
Failure family: Wildcard patterns overmatch or change original exact literal scopes
Failure mode or stable invariant: Defined component syntax selects precisely the expected canonical files
Verification owner: Plan path-selector and common rule owners
Current verification gap: Existing selectors admit no reachability glob grammar
Failing witness: Cross-directory single-star negative, zero-segment double-star positive and rejected dot and other wildcard controls
Durable and refactor-stable value: Protects stable portable matching without coupling to a particular matcher representation
Artifact target: `test/plan_test.dart` and common selector coverage at the existing Check boundary

### `named-terminal-admission`: Proved key as a terminal target

Covers: `proved-terminal-dependency`
Impact: `EXTEND_COVERAGE`
Failure family: Graph equates a specifier or optional file fact with a named dependency key
Failure mode or stable invariant: Only proved adapter-neutral named keys select a terminal dependency
Verification owner: Common Inspection named fact owner
Current verification gap: Existing direct external name checks do not establish terminal reachability
Failing witness: Provide a local package-looking literal and a proved named key through a distinct URI without entry-file evidence
Durable and refactor-stable value: Protects the qualified endpoint contract independently of concrete origin acquisition
Artifact target: `test/inspection/adapter_boundary_test.dart`

### `named-mask-admission`: Proof-key and full-URI exception identity

Covers: `exact-named-mask`
Impact: `EXTEND_COVERAGE`
Failure family: A named exception masks other targets of that package or a different URI spelling
Failure mode or stable invariant: Only the exact proved named pair is removed for its rule
Verification owner: Common Inspection rule evaluation owner
Current verification gap: Current admission has no exact named reachability exemptions
Failing witness: Import two distinct targets within one confirmed dependency key and exempt only one
Durable and refactor-stable value: Detects ambiguous or broadened exclusion without requiring new resolver behavior
Artifact target: `test/inspection/adapter_boundary_test.dart`

### `named-compiler-admission`: Real named origin and range proof

Covers: `real-named-compiler-proof`
Impact: `EXTEND_COVERAGE`
Failure family: Actual compiler provenance is replaced by a specifier or incorrectly assigned SDK origin
Failure mode or stable invariant: Ordinary SDK, selected Flutter SDK targets and hosted physical aliases retain independently proved keys
Verification owner: Existing Dart SDK, Flutter and prepared package origin suites
Current verification gap: Current direct-use tests do not exercise the effect of real named facts as chain termini
Failing witness: Find the named key through a real compiler alias distinct from its spelling and check local/unresolved controls
Durable and refactor-stable value: Protects actual origins and locations that synthetic typed evidence cannot establish
Artifact target: `test/dart_package_origins_test.dart`, `test/dart_inspection_test.dart` and `test/dart_flutter_test.dart` at their existing origin seams

### `linked-dispatch-admission`: Finite linked routing and legacy scope

Covers: `linked-reachability-routing`
Impact: `EXTEND_COVERAGE`
Failure family: Existing linked diagnostics bypass the pinned reachability inventory or accept unowned legacy sources
Failure mode or stable invariant: Reachability consumes an authored inventory at the eligible linked seam and existing legacy judgments remain intact
Verification owner: Public contract suite and linked oracle
Current verification gap: The linked comparator has no routing or channel guard for named reachability
Failing witness: Run an eligible authored case with and without required input and a misplaced diagnostic, and exercise an unowned legacy control
Durable and refactor-stable value: Protects routing and unchanged scope independently of the standalone comparator's correctness
Artifact target: `test/contracts/public_contract_test.dart` at the linked contract seam

### `captured-check-admission`: Public captured report integration

Covers: `captured-check-transport`
Impact: `EXTEND_COVERAGE`
Failure family: The report transport loses a named proof, route or status despite correct Inspection state
Failure mode or stable invariant: The existing CLI command forwards exact new channels and attribution in JSON2
Verification owner: Captured CLI run suite
Current verification gap: No captured result can assert the new named report semantics
Failing witness: Use active, inactive and incomplete input and compare the full report family and return code
Durable and refactor-stable value: Captures existing public wiring and exact internal stream behavior without pretending to prove OS transport
Artifact target: `test/cli_test.dart`

### `compiled-check-admission`: Real compiled command proof and exit

Covers: `compiled-check-transport`
Impact: `EXTEND_COVERAGE`
Failure family: The real command exits for an unrelated reason or discards the named proof during serialization
Failure mode or stable invariant: Actual process streams and exit carry the exact result under complete and incomplete conditions
Verification owner: Current executable Dart Check smoke
Current verification gap: Existing process output has no named path diagnostic or absence warning
Failing witness: Use independently authored complete violations, unused exceptions and incomplete known proof, then inspect exact standard streams and OS exit
Durable and refactor-stable value: Detects real delivery and framing that valid in-process or finite output does not establish
Artifact target: `test/dart_check_process_smoke.dart`

## Verification Gate

| Check | Scope | Future command or evidence | Pass signal |
| --- | --- | --- | --- |
| Changed Dart owners | Plan, Assessment, contract Dart reference and direct consumers, final repository root | Prepare with `dart --suppress-analytics pub get --enforce-lockfile` and the pinned `PUB_CACHE` and fixture rules. Run `dart --suppress-analytics analyze` and the focused owning tests named in the Matrix | Valid prepared checkout, clean analyzer and owning proofs against the final files |
| DCM rules | Final affected Dart source and configuration under existing thresholds | `dcm analyze . --no-analytics` | Clean separate rule analysis |
| DCM metrics | Whole repository, unchanged while scanned | `dart --suppress-analytics run tool/dcm_metrics/check_metrics.dart` | Exit 0 and a complete scan without violations, with candidate inventory and actual scan distinguished |
| Source suite | All owners and direct integration on the prepared candidate | `dart --suppress-analytics test` | Full source-suite success with applicable fixture/platform gaps identified |
| Aggregate contracts | Complete contract bundle and new comparison consumer | `dart --suppress-analytics run contracts/run_tests.dart` | Bundle and full contract-suite acceptance |
| Canonical route integrity | Actual CLI, Plan, common Assessment, finite oracle and owning documents | Compare the incorporated results and link targets against the exact existing routes in Repository Evidence and the distinct proof domains of the Matrix | Existing entrypoints use their owning path or reject unsupported input. No alternate production registration, version mirror or displaced graph pass |
| Budget coordination | Cross-unit result after later masks and selector extensions | Reconcile phase observations already required by the Matrix on the final candidate across inactive, cycle-only and dual modes and repeat Check | No invalidation of the earlier phase observations or new work crossing the published boundary |
| Finding disposition | Complete diff against fixed implementation base and requirements | Review repository standards and acceptance separately and record required repairs or concrete blockers under the repository verification rules | Required findings resolved before integration. An evidence-backed follow-up does not waive a failed required check |
| Diff hygiene | Whole change | `git diff --check` | Exit 0 |
| Lifecycle closure | Active contract and source design, only after implementation acceptance and integration | Verify planning placement using `python3 .agents/scripts/verify_artifacts.py --root .` and apply the lifecycle rules to the exact related artifacts | No premature history move or closure and no manual active index mirror. Record installed/host checks only when actually measured on the applicable candidate |
