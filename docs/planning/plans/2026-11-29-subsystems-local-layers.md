# Change Contract

## Goal

Archway accepts unchanged policy-v1 documents and the designed policy-v2 subsystem hierarchy with responsibility descriptions and subsystem-local ordered layers, retains module-only file ownership, and applies one Plan-owned direct-allows, local-layer, and exact-public predicate to policy queries and real Dart inspection. The CLI emits one JSON2 format, exposes module ancestry and complete subsystem context, and preserves declared-flat Mermaid and v1 initialization. Canonical contracts, reference examples, user and delivery guidance, and installed-command acceptance agree with those behaviors without HTML, permission inheritance, new adapter behavior, persistent caches, or additional graph state.

## Source Inputs

| Category | Source ID | Location or authority |
| --- | --- | --- |
| Design | `architecture-design` | docs/planning/designs/2026-11-29-subsystems-local-layers.md |
| Research | none | none |
| PLAN | none | none |
| Other | `user-request` | user request |
| Other | `repository-rules` | AGENTS.md |
| Other | `product-requirements` | docs/spec/requirements.md |
| Other | `module-architecture` | docs/spec/architecture.md |
| Other | `acceptance-rules` | docs/spec/acceptance.md |
| Other | `contract-route` | contracts/README.md |
| Other | `machine-contract` | contracts/json/decision.md |
| Other | `policy-schema` | contracts/json/policy.schema.json |
| Other | `result-schema` | contracts/json/public-result.schema.json |
| Other | `export-schema` | contracts/json/export-diagnostics.schema.json |
| Other | `plan-model` | lib/src/plan/plan.dart |
| Other | `policy-values` | lib/src/plan/policy_definition.dart |
| Other | `policy-admission` | lib/src/plan/policy_schema.dart |
| Other | `policy-loading` | lib/src/plan/policy_loader.dart |
| Other | `inspection-assessment` | lib/src/inspection/assessment.dart |
| Other | `inspection-orchestration` | lib/src/inspection/inspection.dart |
| Other | `cli-routing` | lib/src/cli/cli.dart |
| Other | `cli-grammar` | lib/src/cli/invocation.dart |
| Other | `cli-transport` | lib/src/cli/cli_output.dart |
| Other | `mermaid-rendering` | lib/src/cli/mermaid.dart |
| Other | `quickstart` | README.md |
| Other | `planning-lifecycle` | docs/planning/README.md |
| Other | `follow-ups` | docs/planning/FOLLOW_UPS.md |
| Other | `delivery-contract` | contracts/compatibility/delivery.md |
| Other | `policy-reference` | contracts/json/entrypoint_oracle.dart |
| Other | `public-conformance` | contracts/json/validate_contract.dart |
| Other | `fixture-index` | contracts/json/fixture-index.json |
| Other | `bundle-manifest` | contracts/manifest.json |
| Other | `bundle-runner` | contracts/run_tests.dart |
| Other | `schema-validator` | tool/validation/json_schema.dart |
| Other | `cli-coverage` | test/cli_test.dart |
| Other | `query-coverage` | test/query_cli_test.dart |
| Other | `plan-coverage` | test/plan_test.dart |
| Other | `shape-coverage` | test/plan_conformance_test.dart |
| Other | `loader-order-coverage` | test/plan_loader_order_test.dart |
| Other | `loading-cancellation-coverage` | test/policy_loading_cancellation_test.dart |
| Other | `inspection-coverage` | test/inspection_test.dart |
| Other | `input-mutation-coverage` | test/input_mutations_test.dart |
| Other | `export-coverage` | test/catalogue_export_test.dart |
| Other | `module-boundary-coverage` | test/module_structure_test.dart |
| Other | `finite-conformance-coverage` | test/contracts/public_contract_test.dart |
| Other | `boundary-coverage` | test/contracts/public_boundary_test.dart |
| Other | `cross-contract-coverage` | test/contracts/cross_contract_test.dart |
| Other | `bundle-coverage` | test/contracts/contract_runner_test.dart |
| Other | `release-consistency` | test/release_consistency_test.dart |
| Other | `installed-route` | tool/installed_package_smoke.dart |
| Other | `installation-lifecycle` | tool/installation_lifecycle.dart |
| Other | `installation-coverage` | test/installation_lifecycle_test.dart |
| Other | `ci-guide` | tool/ci/README.md |
| Other | `verification-rules` | .agents/rules/verification.md |
| Other | `contract-workflow` | .agents/skills/change-contract/SKILL.md |
| Other | `unit-criteria` | .agents/skills/change-contract/references/engineering-change-unit-criteria.md |
| Other | `test-value-gate` | .agents/skills/layered-code-review/references/test-marginal-value-gate.md |

## Classification

Profile: `BEHAVIOR_CHANGE`
Obligations: `PUBLIC_API_CHANGE`, `SOURCE_OF_TRUTH_SINGULARITY`, `SEQUENCED_MIGRATION_AND_RETIREMENT`, `NEGATIVE_PROOF_AND_FIXTURE_QUARANTINE`, `TEMPORAL_SURFACE_CLOSURE`, `ALL_OR_NOTHING_FAILURE_BOUNDARY`

## Decision Trace

| Decision ID | Independent failure family | Source decision | Contract location | Acceptance or evidence target |
| --- | --- | --- | --- | --- |
| `shared-policy-authority` | A consumer evaluates policy independently or reintroduces a manual shape inventory | architecture-design D-003; A-001; R-005/R-006 | Source of Truth; Unit 1; Unit 2 | `authority-evidence` |
| `immutable-hierarchy-state` | An exposed alias changes a published Plan or its derived indexes | architecture-design D-003/state_data; A-001 | Unit 2 | `immutable-plan-evidence` |
| `complete-hierarchy-admission` | An invalid forest or local partition publishes a Plan or reports a sorted rather than original location | architecture-design D-004/D-005; A-002 | Unit 2; All-Or-Nothing Failure Boundary | `admission-evidence` |
| `conjunctive-local-permission` | Allows or a parent rule bypasses the governing local order or exact public check | architecture-design D-006; A-003 | Unit 2 | `permission-evidence` |
| `policy-only-context` | Subsystem or module context is incomplete, misclassified, nondeterministic, or depends on a compiler | architecture-design D-007; A-004 | Unit 3 | `context-evidence` |
| `one-json-response-format` | A normal, early-error, initialization, or export route retains a JSON1 envelope | architecture-design R-003; D-002; A-005 | Unit 1; Compatibility | `protocol-evidence` |
| `owned-denial-explanation` | CLI and Inspection reconstruct different rule locations for the same owned denial | architecture-design D-006/D-007/D-008; A-003/A-005 | Unit 1; Unit 2 | `explanation-evidence` |
| `real-inspection-policy` | A reliable compiler reference bypasses the layer gate or a known violation disappears under incompleteness | architecture-design D-008; A-006 | Unit 2 | `compiler-evidence` |
| `publication-cancellation` | A partial Plan escapes, cancellation loses accepted-byte identity, or late cancellation deletes acquired findings | architecture-design D-005/atomicity; D-008/temporal; A-007 | Unit 2; Temporal Surface Closure | `cancellation-evidence` |
| `declared-export-and-init` | Hierarchy changes the raw Mermaid graph, v1 export bytes, or initialization safety | architecture-design D-009; A-008 | Unit 1; Unit 2 | `export-evidence` |
| `finite-contract-coherence` | The finite bundle validates stale versions, incorrect linked verdicts, or obsolete bytes | architecture-design I-006 through I-012; A-009 | Unit 1; Unit 2; Unit 3 | `bundle-evidence` |
| `current-product-guidance` | A current product or machine authority contradicts the enabled capability or client migration | architecture-design I-001/I-004/I-005/I-013; A-010 | Unit 1; Unit 2; Unit 3 | `guidance-evidence` |
| `current-owner-and-proof-map` | Architecture or acceptance guidance assigns the wrong owner or mistakes finite fixtures for real acceptance | architecture-design I-002/I-003; A-011 | Unit 2; Unit 3 | `owner-map-evidence` |
| `installed-dialect-integrity` | Installed commands disagree with the supported policy dialects or JSON2 after source isolation | architecture-design D-010; A-012 | Unit 4 | `installed-evidence` |
| `delivery-compatibility-authority` | Delivery promises JSON1 compatibility despite JSON2 or weakens installation evidence during migration | architecture-design I-014; A-013 | Unit 1; Unit 2; Unit 4 | `delivery-guidance-evidence` |
| `migration-order` | A new producer is exposed before its consumers, reference semantics, or nearest proof are ready | architecture-design D-010/order; A-012 | Order Constraints; Depends On; Verification Gate | `authority-evidence` |
| `bounded-scope` | Implementation adds HTML, graph state, inherited grants, new languages, or unrelated metric edits | architecture-design D-001; R-002/R-004; H-001/H-004 | Out of Scope; Verification Gate | `authority-evidence` |
| `architecture-reentry` | New ownership, lifecycle, authority, or measured-budget evidence is worked around without a new architecture decision | architecture-design H-001 through H-004 | Verification Gate | `authority-evidence` |
| `balanced-vertical-delivery` | A slice is only scaffolding, leaves a half-migrated seam, or defers its nearest proof to a testing tail | user-request; unit-criteria | Order Constraints; Execution Units; Verification Gate | `authority-evidence` |

## Repository Evidence

- `docs/planning/designs/2026-11-29-subsystems-local-layers.md:1` / accepted handoff: disposition is READY_FOR_CONTRACT and the outcome resolves to R-001 -> consume its D, I, A, and H records without another architecture selection.
- `docs/planning/designs/2026-11-29-subsystems-local-layers.md:497` / typed interface: the design indexes the six selected obligations and all commitments, assurances, impacts, and stops -> preserve each independent assurance route, including delivery authority.
- `lib/src/plan/plan.dart:100` / shared permission: same-owner and direct allows precede the exact-public check -> add local order at this owner, not in a command or adapter.
- `lib/src/plan/policy_definition.dart:70` / decision value: the current result carries decision and reason without rule provenance -> add the applicable pointer once and migrate both real consumers atomically.
- `lib/src/inspection/assessment.dart:197` / direct consumer: Inspection reconstructs allows/public pointers from owner indices -> replace that reconstruction when Plan starts supplying the explanation, without retaining a fallback second authority.
- `lib/src/plan/policy_loader.dart:255` / publication: normalization and cross-module checks precede an exposed Plan -> integrate forest, membership, and original-location checks before that boundary.
- `lib/src/plan/policy_loader.dart:113` / cancellation: completed loading observes cancellation before publishing the Plan -> preserve this existing boundary, accepted-byte hash handling, and post-load Inspection behavior.
- `lib/src/plan/policy_schema.dart:6` / admission owner: root fields and policy version are currently closed to v1 -> do not accept v2 before its whole admission and dependency semantics are connected.
- `lib/src/cli/cli_output.dart:130` / response authority: one envelope projection supplies schema_version 1 -> atomically migrate this owner and early/error/export consumers rather than add a second serializer.
- `lib/src/cli/invocation.dart:3` / command vocabulary: command and option admission share one grammar -> add subsystem there without a parallel argument scanner or manually copied command registry.
- `lib/src/cli/mermaid.dart:3` / export consumer: declaredProjection supplies only modules and raw allows -> preserve the set of edges and specialize only the v2 declaration caption.
- `contracts/json/public-result.schema.json:17` / wire shape: the schema owns the accepted response version and required public fields -> validators consume that owner instead of new copied allowed-key lists.
- `test/cli_test.dart:31` / manual mirror: the init test duplicates the full envelope key set -> replace that structural inventory with consumption of the existing result schema while preserving init values and filesystem assertions.
- `test/input_mutations_test.dart:348` / manual mirror: mutation coverage repeats the same envelope key inventory -> transfer only that shape assertion to the schema consumer, retaining the independent incomplete/finding observations.
- `test/contracts/public_contract_test.dart:15` / existing consumer: ContractSchema already consumes the owned schemas and indexed fixtures -> reuse this finite conformance boundary; no new product vocabulary owner is needed.
- `contracts/json/entrypoint_oracle.dart:36` / independent reference: finite policy expectations are separate from the production Plan -> extend independent examples without importing production decisions into the oracle.
- `contracts/run_tests.dart:9` / derived receipt: the runner compares one actual file/hash inventory with the manifest before suite dispatch -> regenerate this receipt after each changed bundle, not as behavior proof or a new parallel registry.
- `tool/installed_package_smoke.dart:653` / external consumer: the installed probe checks complete command results and currently expects version1 -> migrate that decoder in the JSON cutover, before extending its hierarchy scenarios.
- `tool/installation_lifecycle.dart:23` / installation lifetime: the existing lifecycle uses the shared installed-command owner -> extend the existing probe instead of another installer or evidence pipeline.
- `test/release_consistency_test.dart:10` / identity consumer: release checks read package metadata and compare the executable and documented route -> preserve that separate release-identity invariant; response schema version is not the package release version.
- `contracts/compatibility/delivery.md:4` / delivery authority: version1 and compatible JSON layout are currently promised, including the migration text at line44 -> explicitly replace those promises for JSON2 without changing the installation mechanism.
- `.agents/rules/verification.md:9` / repository gate: Dart/public changes require owner tests, full source and finite contracts, analyzer, DCM rules, and metrics -> retain those future gates without running them during authoring.
- `.agents/skills/change-contract/references/engineering-change-unit-criteria.md:51` / closed slices: producer, consumer, compatibility, and nearest evidence belong together -> keep the policy-v2 admission and layer gate in one usable slice and reserve the installed slice for its independent cross-owner invariant.

## Boundaries

Owner: Plan owns policy admission, immutable declarations and derived indexes, ownership, permission and rule provenance. CLI owns the single JSON2 transport, grammar, and declared export. Inspection owns acquisition, reliability, precedence projection, revalidation, and report completeness. The existing installed-command owner owns the distinct packaged-artifact invariant; Bootstrap and the Dart adapter retain their existing responsibilities.
In Scope: The four dependency-closed vertical slices below realize architecture-design D-001 through D-010 and all fourteen impacts. Each slice includes its current consumers, nearest falsifying evidence, and corresponding authoritative knowledge before it lands. The model slice is intentionally indivisible at policy-v2 activation; wire, query, and installed slices carry comparable focused review work. Separate mechanical fixture migration and derived inventory churn from authored semantics during review; no arbitrary line-count or exact-day quota controls the split.
Out of Scope: HTML, hierarchical Mermaid rendering, effective-neighbor list APIs, observed export, retained assessed-edge data or a Plan field on Report, inherited/transitive grants, subsystem file ownership, new language or adapter behavior, persistent or all-pairs caches, new installation mechanisms, unapproved release or registry publication, unrelated metric refactors, and a separate unit-breakdown document. Existing concurrent owner changes must be preserved. Authoring creates only this contract; implementation is future work under its units.
Source of Truth: The accepted design owns the selected architecture; the machine contract and its schemas own public meaning; the existing runtime Plan boundary implements admission and policy with actionable diagnostics. Their distinct consumers are portable conformance and real typed admission with diagnostic precedence; the invariant is equivalent accepted shape plus the specified semantic errors, closed by independent examples and actual loader results at each capability change. They are specification and execution roles, not permission to add a parallel certification inventory or a new runtime schema framework. The finite oracle and independent expected examples verify the specification and never supply production decisions. The manifest derives bundle identity. Resolve the concrete envelope-key mirrors in cli-coverage and input-mutation-coverage by consuming the existing schema instead of maintaining another field inventory; preserve their meaningful result and failure observations. Do not create marker constants, copied command/ID allowlists, schema-parity inventories, or prose parsers. Derived hierarchy indexes are constructed once from immutable declarations for one Plan lifetime, checked through public behavior, and never independently mutated or persisted.
Compatibility: JSON2 is one release-wide cutover for every normal and early/error/init/export response, including policy-v1 inputs; preserve statuses, exits, streams, selected root/policy/hash, legacy nullable tool-version fields, and public report structure. Introduce nullable rule_pointer in both allows modes and parent_id/ancestor_ids in node details; v1 ancestry is empty. Policy1 admission, errors, paths, owners, direct permissions and public behavior remain unchanged. Policy2 is the exact closed dialect in D-004/D-005 with the D-006 gate. Bootstrap still writes policy1. Old JSON consumers update before upgrade or retain the previous pinned release; no dual writer, auto-rewrite, changed package-identity policy, or stronger filesystem promise is introduced.
Order Constraints: Unit 1 establishes the used JSON2/explanation seam, updating all existing consumers and the approved wire vocabulary together. Until Unit 2, the runtime still rejects policy2; until Unit 3, no subsystem command is advertised as implemented. This is a bounded commit sequence, not a runtime feature flag, a second dialect writer, or permission to expose partially checked input. All v2 forest, membership, layer, query-consumer, and Inspection mappings needed by existing commands activate together in Unit 2. Unit 3 exposes the new context route only after that producer. Canonical schemas may establish the agreed next vocabulary before consumer activation as D-010 requires, but current usage guidance must accurately distinguish implemented entry points. Every unit carries its own proof and updates the authoritative portions it changes; no documentation or nearest-test cleanup is deferred to Unit 4. Only the installed cross-owner proof waits for the complete command surface. Retire old pointer reconstruction and JSON1 emission at their first atomic cutover; preserve the v1 input branch indefinitely as designed.
Temporal Surface Closure: Preserve load, evidence discovery and conflict suppression, assessment, input recheck, cancellation/change diagnostics, and completeness in that order. New hierarchy work is synchronous admission before the existing final Plan-publication check, with no new callback, await, external action, guard, or observer. Cancellation during existing loading waits yields the existing error/no Plan and preserves a hash only after complete bytes were accepted; cancellation or changes after publication remain incomplete and retain independent findings. Do not promise instant preemption or an atomic input snapshot.
All-Or-Nothing Failure Boundary: Forest references and cycles must be valid before local membership semantics; all validation and existing reference probes finish before Plan publication. Any parse, shape, hierarchy, partition, ownership, public, or early-cancellation failure exposes no Plan, launches no adapter, and attempts no export write. Privately built values are not publication. Preserve existing stdout and file-write failure limits, explicit overwrite, and residual behavior; no new transaction or rollback claim is added.
Negative Proof And Fixture Quarantine: Reject the exact invalid states and original-pointer projections of D-005, ownership/public failures, wrong public query modes, and unsupported result versions at their existing owners. Include overlapping error inputs only with the promised stage precedence; do not invent a total order for unrelated failures. Fixture IDs, alternate verdicts, and mutation values remain test data, not production recognition lists or intent signals. Preserve v1 malformed-input witnesses while migrating obsolete invalid-version examples so they still target an actually unsupported version.
Bounded Recognition Scope: Extend only the existing YAML/type/closed-policy admission, structured public schema validation, and central CLI grammar. Use known policy versions and declared ID relationships; no source-derived architecture guessing, general scanner, token heuristic, new JSONPath, network schema fetch, or copied parser is authorized. A grandchild is not an immediate layer member; the implicit root is not a declared query ID. Failed recognition stops at the owning boundary with the specified diagnostic.
Work Budget And Cost Displacement: The design supplies algorithmic rationale and an effort estimate, explicitly not a new runtime budget; WORK_BUDGET_CLOSURE is not selected. Preserve the architectural choices of immutable O(N+L)-style sparse indexes, parent walks, no all-pairs computation, no persistent state, and no added per-fact graph data. Construction belongs to the loader, queries read the published Plan, and cleanup releases invocation-local state. Mutable replay/reset and cache invalidation are inapplicable because no such state is introduced; installation retains its existing owner and limits. Do not shift admission into queries or the adapter or claim benchmark acceptance. A concrete newly accepted workload budget triggers design H-003 instead of silently introducing a cache.

## Execution Units

### [ ] Unit 1: Publish JSON2 and shared permission explanations on existing commands

Owner: CLI response compatibility, with Plan supplying the provenance consumed by existing query and Inspection routes.
Boundary: The used response and explanation seam across existing commands; policy-v1 remains the only admitted input dialect until the model producer is complete.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Cut existing routes over to the single JSON2 envelope and required nullable metadata, make Plan supply existing allows/public denial pointers, and migrate CLI and Inspection off independent pointer reconstruction. Update existing strict consumers and public contract data in the same cutover, consume owned schemas instead of repeated envelope inventories, and carry the JSON-client migration and delivery-version knowledge with that current behavior. Establish the final approved wire vocabulary without advertising the not-yet-enabled subsystem route or policy-v2 admission.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `json-format-uniform` | Existing commands and early failures with a policy-v1 root or no readable policy | Process ordinary, error, init, and export-warning requests | Every operational JSON object uses schema_version 2 and its correct channel/status/exit; node details include null parent_id and empty ancestor_ids | Help/version remain text, report fields and legacy nullable version keys remain, complete JSON plus LF and exact policy identity are preserved |
| `denial-provenance-shared` | Owned public/private targets with direct allows present or missing, plus same-owner and unknown ownership cases | Ask permission in ID and exact-file modes and inspect the corresponding reliable local references | Applicable source-allows or target-public pointers come from Plan and agree between query and report; success and undetermined pointers are null | No second pointer reconstruction remains; reasons and primary diagnostic precedence stay unchanged for policy1 |
| `policy-authority-singular` | Existing Plan decisions, consumer-local pointer reconstruction, and copied structural inventories | Migrate the explanation owner and structural consumers with the active seam | One Plan decision supplies provenance and owned schemas supply structural expectations; actual changed consumers and slice boundaries remain within the accepted owner graph | No duplicate policy/shape registry, unauthorized scope expansion, or unmanaged producer-before-consumer state remains |
| `wire-bundle-current` | The finite public-result/export examples and current schema consumer | Publish the JSON2 contract vocabulary and validate its positive, negative, and linked examples | Current emitted shapes and examples agree with the owning result/export schemas, semantic checks, index, and refreshed manifest | Preserve independent expectations; invalid-version examples remain invalid; fixture success makes no compiler or platform claim |
| `json-migration-guidance-current` | Current authorities promise JSON1 compatibility | Update the enabled response contract and client guidance | The JSON portions of I-001/I-004/I-005/I-013/I-014 state JSON2, required nullable metadata, update-before-upgrade or prior-release pinning, and unchanged input-v1 support | No unsupported route or policy-v2 availability is advertised; installation, package identity, overwrite, and acceptance limits remain unchanged |

Depends On: None

### [ ] Unit 2: Enforce the complete policy-v2 hierarchy through existing queries and check

Owner: Plan policy-v2 admission and permission semantics, including the existing CLI and Inspection consumers required for immediate enforcement.
Boundary: One complete new-policy activation: immutable hierarchy, forest and partition admission, LCA ordering, original rule locations, existing query ancestry, and real reference evaluation.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Admit the designed v2 document only when its entire forest and local partition are valid, retain module-only ownership and original positions, construct immutable sparse hierarchy views, and compose the layer gate with direct allows and exact public. Make existing permission, node, validation, check, and declared-export consumers correctly handle the new policy together. Preserve loading and revalidation lifetimes and update the v2 policy/reference/machine authorities and nearest proof at this owner change; no partially enforced layer syntax is exposed.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `hierarchy-admitted-atomically` | Valid nested, empty, unlayered, or single-layer policies and invalid IDs, parent references, cycles, memberships, or ownership/public declarations | Load policy-v1 and policy-v2 documents and query existing owners and validation results | Valid v2 publishes the exact hierarchy with the original module owners; invalid input returns the designed code and original pointer with no Plan | Shape and IDs precede parent forest, which precedes semantic membership; smallest original cyclic index is deterministic; v1 admission/order and EMPTY_PLAN meaning remain unchanged |
| `published-state-stable` | A valid loaded hierarchy and contexts returned to a consumer | Read repeatedly, attempt to change exposed collection values, and change policy bytes after that load | Previously published Plan ownership, context, and permission decisions stay unchanged and all derived indexes agree | Mutation may be rejected or confined to a returned copy, never the Plan; a fresh explicit load may observe new bytes; no cache or persistent duplicate is created |
| `local-gate-conjunctive` | Direct allow, layer direction, and target-public membership vary independently across nested branches | Evaluate module and exact-file permissions | The eight combinations and nested cases match the independent table, with same-owner allowance, missing-allow then layer then public precedence, exact reasons, and the governing pointer | Equal/skipped ranks pass; first-to-later direction is explicit; root/unlayered LCA adds no rule; no inherited or transitive grant or extra conflict warning appears |
| `real-layer-findings-retained` | Prepared Dart references with public/private cross-layer targets and independent unresolved, unsupported, changed-input, or missing-source-owner evidence | Inspect real code through the existing acquisition and recheck lifetime | Reliable edges get the shared verdict and exact diagnostic location; known findings survive incomplete status and target-classification precedence | All existing supported edge kinds, source spans, project context, fact/report structure, conflict suppression, and no-project-code execution remain intact |
| `publication-guards-preserved` | A load or check interrupted at existing pre-publication waits or after publication | Deliver cancellation or a recorded input change while loading or checking the new hierarchy | Early load cancellation exposes no Plan or later effect and retains only an accepted-byte hash; later cancellation/change remains incomplete with retained findings | No new asynchronous guard, physical interruption, immediate synchronous preemption, or atomic-snapshot promise is introduced |
| `declared-export-preserved` | Equivalent v1/v2 module declarations whose raw edge can be blocked by layers | Export declared Mermaid and initialize a fresh project | Mermaid retains exactly the flat raw module/direct-edge projection and hash, v1 bytes stay stable, v2 identifies declarations before layers, and init still produces the existing v1 files | Escaping, channels, explicit overwrite, regular-file/link checks, conflicts, and residual limits remain unchanged; no grouped or observed graph is added |
| `model-bundle-current` | New policy shapes and independently derived layer decisions | Validate the extended finite admission, linked result, and reference examples against the production queries | I-006/I-009/I-010/I-011/I-012 reflect the same dialect, ordering, original pointers, and new denial while preserving v1 semantic cases | The oracle does not call production Plan decisions; schema and manifest acceptance alone do not certify real inspection |
| `model-authorities-current` | Current product and owner documents exclude hierarchy | Publish the now-enabled model semantics and direct acceptance boundary | The model portions of I-001/I-002/I-003/I-004/I-005/I-013/I-014 describe the actual v1/v2 admission, ownership, local order, manual conversion, and preserved owners/lifetimes | Keep HTML excluded, maintain the distinction between finite/real evidence, and describe the subsystem context route as pending until its own activation |

Depends On:
- Unit 1 — produces: JSON2 responses and Plan-owned denial provenance with migrated existing consumers; consumed as: the wire and explanation seam for policy-v2 decisions and existing check routes.

### [ ] Unit 3: Expose complete subsystem context through the CLI

Owner: CLI architecture-context queries backed by the already-admitted Plan hierarchy.
Boundary: The new subsystem catalogue/detail route and truthful module context, with its complete grammar, data projection, and published contract.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Add the designed subsystem command to the central grammar and expose complete, sorted catalogue/detail context using the Plan hierarchy. Preserve module-only node/owner/allows identities, raw neighbors, node pagination, and policy-only operation. Carry the corresponding result-schema, conformance, help, user, architecture, and acceptance updates with the route rather than deferring them to delivery qualification.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `context-complete-and-policy-only` | Nested policies with future paths, reordered declarations, sealed modules, or a policy-v1 empty hierarchy and no prepared SDK | Request subsystem catalogue/detail and existing module details | The exact designed mode, total, responsibility, parent, outermost-to-parent ancestry, immediate child kinds, and ordered layers are complete and deterministically sorted | Layers absence is null, members sort without changing layer order, module counts/owners and raw neighbors retain meaning, and no source/resolver/compiler acquisition occurs |
| `context-input-rejected` | Unknown or module-kind subsystem IDs, unsupported path/pagination flags, extra operands, and malformed selections | Submit the corresponding context request | Unknown or wrong-kind IDs give UNKNOWN_SUBSYSTEM_ID/error2/null payload; usage failures give usage_error64 before side effects | The implicit root has no declared query record; existing node pagination and other command grammar remain unchanged; every response uses JSON2 |
| `context-bundle-current` | The new query route and its independently specified contexts | Validate complete actual context results and linked finite examples | I-007/I-010/I-011/I-012 admit exactly the new public payload and its semantic sorting/count rules | Do not add effective lists, recursive expansion, a graph API, hidden truncation, or a copied command/field inventory |
| `context-authorities-current` | The model producer is active but subsystem context is not yet advertised | Publish query grammar, help, ownership, and user guidance with the route | Query portions of I-001/I-002/I-003/I-005/I-013 accurately describe the implemented commands and policy-only limits | Schema and current guidance move together; no real execution, release, or viewer claim follows from documentation alone |

Depends On:
- Unit 1 — produces: the one JSON2 envelope and strict consumers; consumed as: the response compatibility boundary for the added route.
- Unit 2 — produces: validated immutable parent, child, layer, and ancestry data with correct existing-command semantics; consumed as: the subsystem and module-context projection source.

### [ ] Unit 4: Qualify the installed architecture workflow across both policy dialects

Owner: Existing installed-command and delivery acceptance, a cross-owner packaged-artifact invariant.
Boundary: The actual SDK-installed candidate with the complete query/check/export workflow and current version/migration authority, including the existing hidden-source probe and lifecycle owner.
Verification Profile: `BUILD_OR_CI`
Change: Extend the existing installation probe with the complete policy-v1/v2 architecture workflow and its JSON2, layer, query, and declared-export observations, reusing the current installation/lifecycle mechanics. Establish that the installed artifact behaves correctly from a foreign working directory with disposable source inputs isolated. This slice owns installed cross-owner protection, not missing owner tests or deferred feature documentation.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `installed-workflow-consistent` | The actual candidate installed through the existing SDK Git route and roots containing unchanged v1 or migrated v2 policies | Use installed initialization, node/subsystem/permission queries, prepared inspection, and stdout/file Mermaid export during the existing source-isolation and lifecycle probe | Installed routes agree with the selected policy, JSON2, exact diagnostics, complete context, module ownership, raw graph, and package/CLI identity | Retain source-unavailable probe conditions, foreign/Unicode paths, actual bundle identity, existing update/reinstall/uninstall and Windows limits; local installation does not prove hosted publication or unexecuted platforms |
| `delivery-authority-consistent` | The completed commands and the updated delivery and migration documentation | Compare the delivered workflow and its guidance with observed installed behavior | I-014 agrees with JSON2, retained v1 admission, manual v2 conversion, prior-release fallback, and the unchanged SDK and evidence limits | No automatic migration, weaker acceptance, new installer, release publication, or synthetic candidate equivalence is introduced |

Depends On:
- Unit 1 — produces: the JSON2-aware installed-result decoder and migration contract; consumed as: the common installed response acceptance boundary.
- Unit 2 — produces: fully enforced policy-v2 semantics and source-owner proof; consumed as: the prepared installed check and raw-export cases.
- Unit 3 — produces: the complete public architecture-context route and nearest proof; consumed as: the installed end-to-end workflow.

## Verification Matrix

| Evidence key | Covers | Evidence class | Evidence surface | Pre-implementation witness | Pass signal | Evidence constraints and rejected proxy | Adversarial false-positive case and kill signal | Durable impact | Artifact target | Admission |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `protocol-evidence` | `json-format-uniform` | `TEST` | Existing CLI/transport suite: from repository root, `dart --suppress-analytics test test/cli_test.dart test/query_cli_test.dart test/catalogue_export_test.dart`; exercise every normal and early/error/init/export envelope | Current real responses emit JSON1 and lack the required nullable context metadata | Actual complete objects validate against the new owned schemas and preserve channels, identity, status, and exit mapping | Observe stdout/stderr/exit for the actual CLI, including errors before a policy version is known; reject a version constant, schema-only fixture, or one successful route as proof | A happy query emits2 but an invalid argument or export warning emits1; kill: that actual object's version/shape/channel assertion fails | `UPDATE_EXISTING` | Existing CLI, query, and export envelope coverage | None |
| `explanation-evidence` | `denial-provenance-shared` | `TEST` | Plan/query owning cases and corresponding reliable Inspection reports; use the CLI invocation above and the Plan/Inspection invocations below | Plan results have no rule pointer and Inspection reconstructs the original location itself | Direct-denial/public-denial locations, null success/unknown locations, and source ranges agree through both real consumers | Independently specify original policy indices, including sorting changes; reject a shared private helper assertion or comparing two consumers without an independent expected pointer | Both consumers agree on a wrong sorted index; kill: hand-specified original pointer differs | `EXTEND_COVERAGE` | Existing Plan, query, and Inspection denial-provenance owner families | `explanation-admission` |
| `authority-evidence` | `policy-authority-singular` | `MANUAL_INSPECTION` | Review changed Plan, CLI, Inspection, schema, and test consumers for authority, accepted scope, dependency direction, and dependency-closed activation, including the two identified key-inventory mirrors; inspect each slice with its nearest recorded evidence | Existing consumer-local structural inventories and Inspection pointer reconstruction must migrate with the new owner result | Plan is the sole rule/pointer producer, actual schemas own shape expectations, derived state has one immutable lifetime, and each slice respects its real dependencies and accepted scope without invalidating H-001 through H-004 | Read the actual changed definitions and consumers; reject prose markers, helper cardinality, source token searches, or a copied exact-parity inventory as singularity proof | Matching outputs conceal a second pointer algorithm or manually synchronized shape list; kill: consumer inspection identifies the retained independent definition | `NONE` | None | None |
| `admission-evidence` | `hierarchy-admitted-atomically` | `TEST` | Existing loadPlan suites: from repository root, `dart --suppress-analytics test test/plan_test.dart test/plan_conformance_test.dart test/plan_loader_order_test.dart` | Policy2 is currently unsupported, and no forest or local-membership failure can receive its designed result | Every independently authored valid/invalid state produces the exact Plan/no-Plan, ownership, code, and original pointer | Include all D-005 failure variants, multiple cycles, empty subsystems, future paths, existing overlap/public precedence, and v1 new-key rejection; reject schema validity alone | A schema accepts parent strings but a grandchild or cycle reaches a Plan; kill: the production loader must reject that exact input before a consumer can run | `EXTEND_COVERAGE` | Existing Plan admission/conformance/order suites | `hierarchy-admission` |
| `immutable-plan-evidence` | `published-state-stable` | `TEST` | Plan owning runner above, observing public results before and after attempted alias mutation and later input-file changes | Current model has no nested child/layer collections or derived rank views to exercise this alias risk | Repeated owner, context, and permission results remain consistent with the original published Plan; a fresh load alone can change generation | Use returned/exposed values and actual decisions; reject private collection type names or a snapshot of one initial response | A mutable layer member silently changes a cached rank or later answer; kill: repeated public observations diverge from the original independent expectations | `EXTEND_COVERAGE` | Existing Plan immutable-publication owner family | `immutable-admission` |
| `permission-evidence` | `local-gate-conjunctive` | `TEST` | Plan/query runner above with independent eight-case and hand-computed nested examples, including same-owner and unknown exceptions | The current predicate would allow a declared/public upward cross-layer pair and cannot name its governing layer | Both modes return exactly the specified verdict/reason/pointer for conjunction, LCA, first-to-later direction, equal/skipped ranks, and moves | Expected tables must not call the production predicate or reuse its traversal; reject one denied example or a passing reference oracle alone | Layers incorrectly grant an undeclared edge, or an outer scope incorrectly blocks a same-branch edge; kill: the relevant independently enumerated row fails | `EXTEND_COVERAGE` | Existing Plan and public-boundary permission families | `permission-admission` |
| `compiler-evidence` | `real-layer-findings-retained` | `TEST` | Existing prepared Inspection cases: from repository root, `dart --suppress-analytics test test/inspection_test.dart test/input_mutations_test.dart`; observe real supported reference kinds and incomplete/recheck reports | Policy2 cannot currently reach the compiler route, and no real edge can emit a layer finding | Actual retained facts carry the expected principal diagnosis and original rule pointer; known violations survive independent uncertainty and late input changes | Use real prepared Dart inputs and existing recheck/fault boundaries; record readiness and skips; reject fabricated adapter facts, policy fixtures, or source queries as compiler proof | A synthetic assessment passes but real export/part evidence bypasses the layer check, or recheck deletes a known violation; kill: the real report lacks its required finding or is falsely clean | `EXTEND_COVERAGE` | Existing Inspection and input-mutation owner families | `compiler-admission` |
| `cancellation-evidence` | `publication-guards-preserved` | `TEST` | Existing load cancellation owner: from repository root, `dart --suppress-analytics test test/policy_loading_cancellation_test.dart`; combine its real loading boundaries with the existing post-publication Inspection cases | Existing cancellation proof does not exercise a policy2 hierarchy passing through the new admission work | Pre-publication requests expose no Plan/later adapter/write and preserve accepted-byte hashes; later cancellation/change retains findings and incomplete status | Preserve current real wait and signal-delivery setups; reject a pre-completed signal alone or a helper-call assertion | An early signal case passes but a signal after accepted bytes leaks a Plan or loses its hash; kill: the corresponding real boundary observation fails | `UPDATE_EXISTING` | Existing policy-loading and post-publication cancellation coverage | None |
| `export-evidence` | `declared-export-preserved` | `TEST` | Existing export/initialization coverage in the CLI runner above, comparing declared module/direct-edge sets, v1 text, hash, safe file outcomes, and initialized files; independently inspect the v2 caption meaning | Current export rejects policy2, so it cannot demonstrate the required raw graph or truthful caption | Actual graph and files match the independent declarations and unchanged safety contracts; the v2 caption explicitly identifies pre-layer declarations | Compare output and real filesystem outcomes, not renderer calls; keep precise caption wording free while checking its declared-only meaning | Effective permission filters a blocked raw edge or a grouped node replaces modules while export still exits0; kill: expected raw graph differs; inspect caption to reject an effective-permission claim | `UPDATE_EXISTING` | Existing catalogue/export, CLI init, and filesystem-output coverage | None |
| `context-evidence` | `context-complete-and-policy-only`, `context-input-rejected` | `TEST` | Existing query/CLI runner above with new catalogue/detail and invalid-mode families | The current command grammar rejects subsystem and module detail has no ancestry | Exact independent contexts, ordering, null/empty distinctions, full totals, error codes, and no-I/O failure behavior are observed through CLI | Include absent SDK/future files, v1 empty hierarchy, wrong-kind IDs, root exclusion, sorting and member order; reject a private projection or schema fixture as transport proof | A happy detail works but a catalogue truncates or an invalid flag triggers a write/read; kill: full-catalogue arithmetic or side-effect/error observation fails | `EXTEND_COVERAGE` | Existing query CLI context and command-admission family | `context-admission` |
| `bundle-evidence` | `wire-bundle-current`, `model-bundle-current`, `context-bundle-current` | `STRUCTURED_DATA_CHECK` | Existing finite runner, from repository root: `dart --suppress-analytics run contracts/run_tests.dart`; compare linked actual CLI/Plan results with independent expected examples | Current schemas require JSON1/policy1 and the finite oracle has no local-layer gate | Owned schemas, reference expectations, linked results, fixture index, version metadata, and captured manifest inventory agree for the enabled capability | Preserve unsupported-version and invalid-shape witnesses; reject manifest/hash success or an oracle importing production decisions as behavior proof | Schema shape and hashes pass but the reference accepts an upward layer edge or linked pointer is wrong; kill: the independent linked semantic example is rejected or mismatches the actual result | `EXTEND_COVERAGE` | Existing public-contract/reference and linked-fixture conformance family | `conformance-admission` |
| `guidance-evidence` | `json-migration-guidance-current`, `model-authorities-current`, `context-authorities-current` | `MANUAL_INSPECTION` | Read the applicable complete product, machine, contract-route, and quickstart meaning in I-001/I-004/I-005/I-013 against independently specified and actual enabled examples | Current authorities promise flat policy1/JSON1 and have no hierarchy or subsystem workflow | Each enabled capability, direction, command, nullable field, and migration route is accurately documented at the unit that changes it | Inspect full affected meaning and executable examples; reject wording-token or link-only checks and claims that document edits certify execution | Examples and links look current but text still promises JSON1 or implies inherited grants; kill: semantic comparison finds that contradiction | `NONE` | None | None |
| `owner-map-evidence` | `model-authorities-current`, `context-authorities-current` | `MANUAL_INSPECTION` | Independently compare I-002/I-003 with changed production dependencies, actual owning seams, and the evidence classes required here | Current map lists only flat queries and current acceptance excludes hierarchy | Owner and acceptance maps describe the real hierarchy and command ownership while separating fixtures, compiler, process, and installed proof | Inspect declared authorities, not copied inventories or private helper names; reject a documentation lint as owner proof | A new Plan function is documented but an adapter actually evaluates layers, or fixtures are counted as installed proof; kill: direct owner/evidence-class review finds the mismatch | `NONE` | None | None |
| `installed-evidence` | `installed-workflow-consistent` | `RUNTIME` | Existing installed SDK route, from repository root: `dart run tool/installed_package_smoke.dart --install-git REPOSITORY --ref REF --expected-commit SHA`, and the existing `dart run tool/installation_lifecycle.dart` driver under its documented setup | Installed probes currently accept only JSON1 and have no policy2/context/layer scenarios | The actual installed candidate completes the independent v1/v2 command probes with expected payloads, findings, graphs, exits, identity, and lifecycle behavior under existing source isolation | Reuse actual candidate and bundle checks, report host and real passes/failures/skips; reject source tests, AOT success, synthetic matching files, or a fabricated package lock as installed proof | Source-tree behavior passes but the installed command rejects subsystem or retains JSON1; kill: that actual installed result violates the expected workflow | `EXTEND_COVERAGE` | Existing installed-command probe family and its lifecycle consumer | `installed-admission` |
| `delivery-guidance-evidence` | `json-migration-guidance-current`, `model-authorities-current`, `delivery-authority-consistent` | `MANUAL_INSPECTION` | Read I-014's complete version/migration and installation guarantees against the real response and installed observations above | Delivery currently promises policy/public version1 and compatible JSON layouts | Delivery distinguishes retained policy1, manual policy2 conversion, JSON2 client migration and previous-release route without weakening SDK/platform evidence | Inspect full meaning, distinguish candidate from previous release, and keep installation proof separate from document changes; reject editing one version token as closure | Header says2 but later prose promises unchanged JSON layouts or no client update; kill: complete migration-section review finds the false guarantee | `NONE` | None | None |

## Permanent Artifact Admissions

### `explanation-admission`: Owning rule provenance across real consumers

Covers: `denial-provenance-shared`
Impact: `EXTEND_COVERAGE`
Failure family: policy queries and Inspection explain an owned denial with different or incorrect original rule locations
Failure mode or stable invariant: the shared Plan result owns the applicable pointer and its real consumers preserve it
Verification owner: existing Plan/query/Inspection denial-provenance suites
Current verification gap: the query has no pointer and Inspection independently reconstructs it; existing reason tests cannot detect provenance disagreement
Failing witness: an owned denial currently lacks the required query rule_pointer, and sorted definitions can conceal a wrong reconstructed index
Durable and refactor-stable value: protecting user-visible governing-rule identity survives internal model and mapping refactors; extend current cases rather than introduce a provenance harness
Artifact target: Existing Plan, query, and Inspection denial-provenance owner families

### `hierarchy-admission`: Atomic forest and local-partition validity

Covers: `hierarchy-admitted-atomically`
Impact: `EXTEND_COVERAGE`
Failure family: invalid hierarchy or layer membership is exposed as a usable Plan or loses its original diagnostic location
Failure mode or stable invariant: production admission rejects all specified malformed forests and partitions before publication while preserving existing ownership and v1 behavior
Verification owner: existing Plan admission/conformance/order suites
Current verification gap: current admission supports only flat v1 and cannot distinguish the new invalid states
Failing witness: a valid v2 document is rejected as unsupported and its invalid-parent/partition variants cannot receive their specified outcomes
Durable and refactor-stable value: wrong ownership/order policy can silently permit architecture violations; a compact table at the loader boundary is cheaper and more diagnostic than replaying each invalid input through compiler processes
Artifact target: Existing Plan admission/conformance/order suites

### `immutable-admission`: Stable published hierarchy

Covers: `published-state-stable`
Impact: `EXTEND_COVERAGE`
Failure family: exposed nested hierarchy values mutate the published policy or diverge from derived ranks
Failure mode or stable invariant: a published Plan's observable decisions remain stable across attempted alias changes until a fresh explicit load
Verification owner: existing Plan immutable-publication family
Current verification gap: flat immutable values do not exercise nested membership/rank aliasing
Failing witness: the current model cannot publish and query the nested values needed for this mutation scenario
Durable and refactor-stable value: a policy that changes while a check uses it can misclassify dependencies; public before/after observations protect this without freezing private collection types or adding fault seams
Artifact target: Existing Plan immutable-publication owner family

### `permission-admission`: Directed local-layer conjunction

Covers: `local-gate-conjunctive`
Impact: `EXTEND_COVERAGE`
Failure family: a dependency bypasses direct permission, scoped layer direction, or exact public access
Failure mode or stable invariant: independent permission combinations and nested boundary examples return the selected verdict, reason, and rule pointer
Verification owner: existing Plan and public-boundary permission families
Current verification gap: current direct/public cases contain no layer rank, LCA, or nested-scope observation
Failing witness: a currently declared/public pair would pass without the new gate, and policy2 is unsupported
Durable and refactor-stable value: a finite independent truth table and nested examples detect permission regressions across traversal refactors at far lower cost than many compiler projects; existing cases remain the owner
Artifact target: Existing Plan and public-boundary permission families

### `compiler-admission`: Real layer findings under incomplete evidence

Covers: `real-layer-findings-retained`
Impact: `EXTEND_COVERAGE`
Failure family: actual compiler references miss layer enforcement or lose known findings when other evidence is incomplete
Failure mode or stable invariant: reliable supported facts preserve the shared layer verdict and principal diagnostic through the real acquisition and recheck lifetime
Verification owner: existing Inspection and input-mutation suites
Current verification gap: real current cases exercise direct/public boundaries but cannot emit a layer finding or retain it under uncertainty
Failing witness: a v2 public-target upward reference cannot currently reach the required compiler result
Durable and refactor-stable value: policy-only tests cannot detect wrong integration, fact admission, or late filtering; add bounded cases to existing prepared projects and mutation seams rather than a new adapter/harness
Artifact target: Existing Inspection and input-mutation owner families

### `context-admission`: Complete policy-only subsystem context

Covers: `context-complete-and-policy-only`, `context-input-rejected`
Impact: `EXTEND_COVERAGE`
Failure family: subsystem context is missing or misclassified, silently truncated, or accepts an invalid mode with unintended effects
Failure mode or stable invariant: the actual context route returns the designed complete data and rejects unsupported IDs/options before side effects without SDK acquisition
Verification owner: existing query CLI context and argument-admission family
Current verification gap: there is no subsystem command or nested context path in current public query cases
Failing witness: the current command grammar rejects a valid subsystem request and cannot return ancestry or layer members
Durable and refactor-stable value: agents rely on complete truthful context before code exists; extending the current captured-stream query suite protects that risk without browser, compiler, or generic scanner infrastructure
Artifact target: Existing query CLI context and command-admission family

### `conformance-admission`: Versioned finite contract agreement

Covers: `wire-bundle-current`, `model-bundle-current`, `context-bundle-current`
Impact: `EXTEND_COVERAGE`
Failure family: public schemas and independent linked examples permit incorrect versioned model/query results despite valid structure or inventory hashes
Failure mode or stable invariant: finite conformance accepts correct versioned results and rejects independently specified contradictory verdicts, pointers, arithmetic, and scope
Verification owner: existing public contract, reference, and linked-fixture conformance family
Current verification gap: the finite bundle is v1-only and its reference has no local-layer decision
Failing witness: current schemas reject correct JSON2/policy2 cases, and the current oracle cannot reject a declared/public upward pair on layer grounds
Durable and refactor-stable value: the portable machine contract is separately consumed and explicitly required by the design; reuse its existing indexed fixtures and validator rather than duplicate production algorithms or build a new registry
Artifact target: Existing public-contract/reference and linked-fixture conformance family

### `installed-admission`: Installed dual-policy architecture workflow

Covers: `installed-workflow-consistent`
Impact: `EXTEND_COVERAGE`
Failure family: the SDK-installed artifact cannot execute the complete versioned architecture workflow under the existing delivery conditions
Failure mode or stable invariant: the actual candidate, after source isolation, retains correct v1/v2 policy, JSON2, hierarchy, layer, export, and package-identity behavior
Verification owner: existing installed-command probe and lifecycle consumer
Current verification gap: current installed scenarios and decoder cover only the previous flat policy/response workflow
Failing witness: the current installed binary rejects the new policy/context route and the old decoder rejects a correct JSON2 result
Durable and refactor-stable value: package/entrypoint, decoder, foreign-cwd, and source-isolation failures cannot be established by source tests; extend the current coherent probe instead of repeating every owner scenario or adding a separate installer
Artifact target: Existing installed-command probe family and its lifecycle consumer

## Verification Gate

| Check | Scope | Future command or evidence | Pass signal |
| --- | --- | --- | --- |
| Preparation | Changed Dart and real-source owners | From repository root, `dart --suppress-analytics pub get --enforce-lockfile`; prepare existing guide-owned fixtures separately and set PUB_CACHE to the required pinned hosted cache | Lock-enforced dependencies and all selected scenario prerequisites are ready; no skipped preparation is counted as executed acceptance |
| Analyzer | Changed Dart owners and direct consumers | From repository root, `dart --suppress-analytics analyze` | No analyzer error |
| DCM rules | Changed Dart owners and direct consumers | From repository root, `dcm analyze . --no-analytics` | Rule analysis is complete and clean without weakening repository configuration |
| Repository metrics | Entire source scan and metric-owner integrity | From repository root, `dart --suppress-analytics run tool/dcm_metrics/check_metrics.dart`; retain its actual report and exit status | Complete repository-wide scan with no violation; no unrelated refactor, broad suppression, threshold change, or partial scan is substituted |
| Full source regression | Cross-unit source integration | From repository root, `dart --suppress-analytics test` after the nearest Matrix cases; preserve existing release and module-structure checks | The complete suite detects no regression; focused cases, finite contracts, and installed routes retain their distinct evidence roles |
| unit-boundary-integrity | Every unit and its real producer/consumer edges | Review each landed slice against unit-criteria and its nearest recorded Matrix results, changed-authority portions, generated/mechanical churn, and actual dependencies | Each slice is usable, compiles with all required consumers, has falsifying proof before activation, and leaves no partial v2 admission, mixed writer, dormant migration flag, or deferred owner-test/documentation tail |
| Finding disposition | Whole change and all reported findings | Review the final diff against the implementation's fixed starting base, accepted design, and acceptance criteria; dispose of each relevant finding or map it to an existing authoritative stop | No unsupported extra mechanism, overwritten concurrent work, unresolved finding, or added permanent artifact without its required admission remains |
| architecture-freshness | Accepted design and current owner evidence | Reconcile H-001 through H-004 with the actual affected sources and changed consumers before closing the contract | Ownership, compatibility, lifetime, direct proof, and authority remain applicable; a new measured budget or architecture conflict is resolved in its owning design rather than bypassed |
| Canonical routes | Actual CLI grammar, public schemas, and installation consumers | Independently compare the changed entry points and consumer paths with the owned machine contract and actual Matrix observations | One command grammar, one JSON2 writer, one Plan policy owner, and the existing installation route remain; no copied registry or stale manual mirror survives |
| Diff hygiene | Whole change | `git diff --check` | Exit0 |
| Lifecycle closure | This active contract, its source design, and final implementation evidence | Apply planning-lifecycle; use `python3 .agents/scripts/verify_artifacts.py --root .` and the active contract/design linters through their owning workflows after all implementation acceptance and integration | Check off units only after their evidence exists; close and archive each artifact only when its own lifecycle permits, without changing sources to waive missing evidence or implying release authorization |
