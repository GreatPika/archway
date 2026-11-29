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
| Other | `process-cli-coverage` | test/cli_process_smoke.dart |
| Other | `process-query-coverage` | test/plan_query_process_smoke.dart |
| Other | `process-export-coverage` | test/catalogue_export_process_smoke.dart |
| Other | `process-check-coverage` | test/dart_check_process_smoke.dart |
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
| `shared-policy-authority` | A consumer evaluates policy independently or reintroduces a manual shape inventory | architecture-design D-003; A-001; R-005/R-006 | Source of Truth; Units 1, 2 and 5 | `authority-evidence` |
| `immutable-hierarchy-state` | An exposed alias changes a published Plan or its derived indexes | architecture-design D-003/state_data; A-001 | Units 6 and 7 | `immutable-plan-evidence` |
| `complete-hierarchy-admission` | An invalid forest or local partition publishes a Plan or reports a sorted rather than original location | architecture-design D-004/D-005; A-002 | Units 6 and 7; All-Or-Nothing Failure Boundary | `admission-evidence` |
| `conjunctive-local-permission` | Allows or a parent rule bypasses the governing local order or exact public check | architecture-design D-006; A-003 | Unit 7 | `permission-evidence` |
| `policy-only-context` | Subsystem or module context is incomplete, misclassified, nondeterministic, or depends on a compiler | architecture-design D-007; A-004 | Units 6, 8 and 9 | `context-evidence` |
| `one-json-response-format` | A normal, early-error, initialization, or export route retains a JSON1 envelope | architecture-design R-003; D-002; A-005 | Units 3 through 5; Compatibility | `protocol-evidence` |
| `owned-denial-explanation` | CLI and Inspection reconstruct different rule locations for the same owned denial | architecture-design D-006/D-007/D-008; A-003/A-005 | Units 1, 5 and 7 | `explanation-evidence` |
| `real-inspection-policy` | A reliable compiler reference bypasses the layer gate or a known violation disappears under incompleteness | architecture-design D-008; A-006 | Unit 7 | `compiler-evidence` |
| `publication-cancellation` | A partial Plan escapes, cancellation loses accepted-byte identity, or late cancellation deletes acquired findings | architecture-design D-005/atomicity; D-008/temporal; A-007 | Units 6 and 7; Temporal Surface Closure | `cancellation-evidence` |
| `declared-export-and-init` | Hierarchy changes the raw Mermaid graph, v1 export bytes, or initialization safety | architecture-design D-009; A-008 | Units 5 through 7 | `export-evidence` |
| `finite-contract-coherence` | The finite bundle validates stale versions, incorrect linked verdicts, or obsolete bytes | architecture-design I-006 through I-012; A-009 | Units 3 through 9 | `bundle-evidence` |
| `current-product-guidance` | A current product or machine authority contradicts the enabled capability or client migration | architecture-design I-001/I-004/I-005/I-013; A-010 | Units 3 through 9 | `guidance-evidence` |
| `current-owner-and-proof-map` | Architecture or acceptance guidance assigns the wrong owner or mistakes finite fixtures for real acceptance | architecture-design I-002/I-003; A-011 | Units 1 and 6 through 9 | `owner-map-evidence` |
| `installed-dialect-integrity` | Installed commands disagree with the supported policy dialects or JSON2 after source isolation | architecture-design D-010; A-012 | Unit 10 | `installed-evidence` |
| `delivery-compatibility-authority` | Delivery promises JSON1 compatibility despite JSON2 or weakens installation evidence during migration | architecture-design I-014; A-013 | Units 5 through 7 and 10 | `delivery-guidance-evidence` |
| `migration-order` | A new producer is exposed before its consumers, reference semantics, or nearest proof are ready | architecture-design D-010/order; A-012 | Order Constraints; Depends On; Verification Gate | `authority-evidence` |
| `bounded-scope` | Implementation adds HTML, graph state, inherited grants, new languages, or unrelated metric edits | architecture-design D-001; R-002/R-004; H-001/H-004 | Out of Scope; Verification Gate | `authority-evidence` |
| `architecture-reentry` | New ownership, lifecycle, authority, or measured-budget evidence is worked around without a new architecture decision | architecture-design H-001 through H-004 | Verification Gate | `authority-evidence` |
| `balanced-vertical-delivery` | A slice is only scaffolding, leaves a half-migrated seam, or defers its nearest proof to a testing tail | user-request; unit-criteria | Order Constraints; Execution Units; Verification Gate | `authority-evidence` |
| `controlled-conformance-transition` | Transitional version branches weaken exact shapes or survive the writer cutover | architecture-design D-002/D-010; unit-criteria controlled migration | Units 3 through 5; Order Constraints | `transition-evidence` |
| `preserved-corpus-witnesses` | A mechanical migration masks an original invalid state or changes report facts | architecture-design A-009; unit-criteria mechanical migration | Unit 4; Negative Proof And Fixture Quarantine | `corpus-transfer-evidence` |
| `structural-consumer-transfer` | Removing copied key inventories silently removes a structural rejection guarantee | source authority preflight; TEST_REFACTOR rules | Unit 2 | `shape-consumer-evidence` |

## Repository Evidence

- `docs/planning/designs/2026-11-29-subsystems-local-layers.md:1` / accepted handoff: disposition is READY_FOR_CONTRACT and the outcome resolves to R-001 -> consume its D, I, A, and H records without another architecture selection.
- `docs/planning/designs/2026-11-29-subsystems-local-layers.md:497` / typed interface: the design indexes the six selected obligations and all commitments, assurances, impacts, and stops -> preserve each independent assurance route, including delivery authority.
- `lib/src/plan/plan.dart:100` / shared permission: same-owner and direct allows precede the exact-public check -> add local order at this owner, not in a command or adapter.
- `lib/src/plan/policy_definition.dart:70` / decision value: the current result carries decision and reason without rule provenance -> add the applicable pointer once and migrate both real consumers atomically.
- `lib/src/inspection/assessment.dart:197` / direct consumer: Inspection reconstructs allows/public pointers from owner indices -> replace that reconstruction when Plan starts supplying the explanation, without retaining a fallback second authority.
- `lib/src/plan/policy_loader.dart:255` / publication: normalization and cross-module checks precede an exposed Plan -> integrate forest, membership, and original-location checks before that boundary.
- `lib/src/plan/policy_loader.dart:113` / cancellation: completed loading observes cancellation before publishing the Plan -> preserve this existing boundary, accepted-byte hash handling, and post-load Inspection behavior.
- `lib/src/plan/policy_schema.dart:6` / admission owner: root fields and policy version are currently closed to v1 -> introduce the independently valid layerless subset first, rejecting layers in both closed schemas until its complete admission and gate activate.
- `lib/src/cli/cli_output.dart:130` / response authority: one envelope projection supplies schema_version 1 -> retain one serializer throughout the bounded conformance expansion and atomic writer cutover, including export diagnostics.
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
- `.agents/skills/change-contract/references/engineering-change-unit-criteria.md:51` / closed slices: producer, consumer, compatibility, and nearest evidence belong together -> split independently usable unlayered hierarchy from atomic layer recognition/enforcement, and keep the packaged-artifact invariant separate.

- `test/cli_process_smoke.dart:22` / actual consumers: process responses are checked against canonical schemas -> strict JSON2 schema cannot land while the writer still emits JSON1; use the bounded exact-version consumer expansion instead of an invalid intermediate state.
- `test/plan_query_process_smoke.dart:111` / direct corpus consumer: the process probe reads indexed allows examples and compares their complete payloads with the actual command at line 125 -> during the bounded JSON1-writer/JSON2-corpus interval, adapt only the expected comparison to the actual envelope version, retain exact schema and independent semantic validation, and remove that adaptation with the Unit 5 writer cutover.
- `contracts/json/fixture-index.json:1` / concrete corpus: 108 public-result and four export envelopes each have a version and derived hash -> the cutover has roughly 480 changed fixture/receipt lines before authored semantics; separate conformance preparation, corpus transfer and writer retirement to bound total diff rather than hide mechanical volume.
- `contracts/json/fixtures/invalid-schema-version.json:3` / negative witness: 2 is currently unsupported -> move this witness to a genuinely unsupported version at the first JSON2 conformance admission, preserving its failure family.
- `contracts/json/fixture-index.json:1` / migration boundary: query and operational envelopes share the indexed corpus and derived receipt, while exact version-selected query behavior is independently exercised by the existing public conformance suite -> keep schema/reference activation and its nearest falsifying cases in Unit 3, then transfer the entire concrete response corpus mechanically in Unit 4 without duplicating the migration or deferring owner proof.
- `tool/validation/json_schema.dart:8` / existing dialect: Draft 2020-12 and conditional composition already exist -> use exact version branches in the existing schema owner, with no new parser or second schema file.
- `lib/src/cli/mermaid.dart:6` / dialect data flow: current caption is generic and Plan has no version -> retain the actual normalized policy dialect for caption selection; an empty subsystem list cannot identify policy1 versus policy2.

## Boundaries

Owner: Plan owns policy admission, immutable declarations and derived indexes, ownership, permission and rule provenance. CLI owns the single JSON2 transport, grammar, and declared export. Inspection owns acquisition, reliability, precedence projection, revalidation, and report completeness. The existing installed-command owner owns the distinct packaged-artifact invariant; Bootstrap and the Dart adapter retain their existing responsibilities.
In Scope: The ten dependency-closed units below realize the same final D-001 through D-010 and fourteen impacts. Separate currently useful provenance and structural-consumer preparation, bounded versioned-conformance expansion, mechanical corpus transfer, one writer/retirement switch, unlayered forest, complete layers, catalogue, detail, and installed qualification. Ten units remain one coherent contract because the conformance-to-writer retirement condition and later model/query/installed dependency edges would otherwise be duplicated or obscured. Review workload is bounded by one primary algorithm or switch per unit, not equal LOC or equal days.
Out of Scope: HTML, hierarchical Mermaid rendering, effective-neighbor list APIs, observed export, retained assessed-edge data or a Plan field on Report, inherited/transitive grants, subsystem file ownership, new language or adapter behavior, persistent or all-pairs caches, new installation mechanisms, unapproved release or registry publication, unrelated metric refactors, and a separate unit-breakdown document. Existing concurrent owner changes must be preserved. Authoring creates only this contract; implementation is future work under its units.
Source of Truth: The accepted design owns the selected architecture; the machine contract and its schemas own public meaning; the existing runtime Plan boundary implements admission and policy with actionable diagnostics. Their distinct consumers are portable conformance and real typed admission with diagnostic precedence; the invariant is equivalent accepted shape plus the specified semantic errors, closed by independent examples and actual loader results at each capability change. They are specification and execution roles, not permission to add a parallel certification inventory or a new runtime schema framework. The finite oracle and independent expected examples verify the specification and never supply production decisions. The manifest derives bundle identity. Resolve the concrete envelope-key mirrors in cli-coverage and input-mutation-coverage by consuming the existing schema instead of maintaining another field inventory; preserve their meaningful result and failure observations. Do not create marker constants, copied command/ID allowlists, schema-parity inventories, or prose parsers. Derived hierarchy indexes are constructed once from immutable declarations for one Plan lifetime, checked through public behavior, and never independently mutated or persisted.
Compatibility: JSON2 is one release-wide cutover for every normal and early/error/init/export response, including policy-v1 inputs; preserve statuses, exits, streams, selected root/policy/hash, legacy nullable tool-version fields, and public report structure. Introduce nullable rule_pointer in both allows modes and parent_id/ancestor_ids in node details; v1 ancestry is empty. Policy1 admission, errors, paths, owners, direct permissions and public behavior remain unchanged. Policy2 is the exact closed dialect in D-004/D-005 with the D-006 gate. Bootstrap still writes policy1. Old JSON consumers update before upgrade or retain the previous pinned release; no dual writer, auto-rewrite, changed package-identity policy, or stronger filesystem promise is introduced.
Order Constraints: Units 1 and 2 independently improve current policy1 paths. Unit 3 expands only the existing conformance consumer to exact JSON1/JSON2 shapes, selected solely by envelope.schema_version, and establishes exact query conformance with independently specified metadata in the existing finite suite; the indexed concrete response corpus remains JSON1 except for the moved unsupported-version witness, and production still has one JSON1 writer. Unit 4 mechanically transfers the entire concrete response corpus to JSON2. Unit 5 switches all producers/strict decoders together and removes JSON1 schema/reference acceptance, the temporary process expected-payload adaptation and temporary branch-only proof at that first safe point; no legacy writer, second schema owner or compatibility flag remains. This bounded consumer coexistence exists only from Unit 3 through the Unit 5 cutover: existing schemas/reference entry points own selection, current CLI/process results observe failures, each bundle refreshes its manifest, and rollback reverts the cutover and strict consumers together. Unit 6 admits only fully checked layerless v2; both schemas reject layers until Unit 7 adds its complete partition and gate. Unit 8 activates only catalogue; Unit 9 adds ID mode. Every activation updates its normative portions before dependent execution inside that unit, with immediate consumers, truthful current guidance and nearest proof. Only independent installed qualification waits for Unit 10. Input policy1 remains indefinitely.
Temporal Surface Closure: Preserve load, evidence discovery and conflict suppression, assessment, input recheck, cancellation/change diagnostics, and completeness in that order. New hierarchy work is synchronous admission before the existing final Plan-publication check, with no new callback, await, external action, guard, or observer. Cancellation during existing loading waits yields the existing error/no Plan and preserves a hash only after complete bytes were accepted; cancellation or changes after publication remain incomplete and retain independent findings. Do not promise instant preemption or an atomic input snapshot.
All-Or-Nothing Failure Boundary: Forest references and cycles must be valid before local membership semantics; all validation and existing reference probes finish before Plan publication. Any parse, shape, hierarchy, partition, ownership, public, or early-cancellation failure exposes no Plan, launches no adapter, and attempts no export write. Privately built values are not publication. Preserve existing stdout and file-write failure limits, explicit overwrite, and residual behavior; no new transaction or rollback claim is added.
Negative Proof And Fixture Quarantine: Reject the exact invalid states and original-pointer projections of D-005, ownership/public failures, wrong public query modes, and unsupported result versions at their existing owners. Include overlapping error inputs only with the promised stage precedence; do not invent a total order for unrelated failures. Fixture IDs, alternate verdicts, and mutation values remain test data, not production recognition lists or intent signals. Preserve v1 malformed-input witnesses while migrating obsolete invalid-version examples so they still target an actually unsupported version. During conformance expansion, independently reject JSON1 objects with JSON2-only metadata and JSON2 objects missing it; use result version, never policy version or field presence. During corpus transfer, compare pre/post concrete objects allowing only approved version/metadata differences, and exercise the original invalid predicate after normalizing unrelated shape. A merely false valid flag cannot prove the original negative witness survived. Do not commit this mechanical comparison as another fixture registry or permanent migration framework.
Bounded Recognition Scope: Extend only the existing YAML/type/closed-policy admission, structured public schema validation, and central CLI grammar. Use known policy versions and declared ID relationships; no source-derived architecture guessing, general scanner, token heuristic, new JSONPath, network schema fetch, or copied parser is authorized. A grandchild is not an immediate layer member; the implicit root is not a declared query ID. Failed recognition stops at the owning boundary with the specified diagnostic.
Work Budget And Cost Displacement: The design supplies algorithmic rationale and an effort estimate, explicitly not a new runtime budget; WORK_BUDGET_CLOSURE is not selected. Preserve the architectural choices of immutable O(N+L)-style sparse indexes, parent walks, no all-pairs computation, no persistent state, and no added per-fact graph data. Construction belongs to the loader, queries read the published Plan, and cleanup releases invocation-local state. Mutable replay/reset and cache invalidation are inapplicable because no such state is introduced; installation retains its existing owner and limits. Do not shift admission into queries or the adapter or claim benchmark acceptance. A concrete newly accepted workload budget triggers design H-003 instead of silently introducing a cache.

## Execution Units

### [ ] Unit 1: Make Plan own existing denial provenance

Owner: Plan permission decisions, consumed by the existing Inspection boundary.
Boundary: The current policy1 allows/public decision and its real report consumer; no public response-shape change. Planning estimate: 100–200 total changed lines, mainly authored current-path code and owner cases. This is a preliminary added-plus-removed diff estimate, not a measured guarantee; the Review size gate requires re-slicing before landing an oversized result.
Verification Profile: `REFACTOR`
Change: Return the original applicable denial pointer from Plan and have Inspection consume it instead of reconstructing it. Keep current reasons, diagnostic precedence and public JSON1 bytes unchanged. This replaces a currently used second rule-location algorithm, rather than introducing a future-only interface. Update only the changed owner description and nearest existing decision/report evidence.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `denial-provenance-shared` | Owned direct/public denials, reordered module declarations, same-owner and unknown ownership | Evaluate the current permission predicate and inspect reliable local references | Plan supplies the independently expected original allows/public pointer, or null for success/undetermined; Inspection preserves the current report | No consumer-local pointer reconstruction remains; CLI output is still JSON1 and unchanged; rule selection and target/source precedence remain unchanged |

Depends On: None

### [ ] Unit 2: Make current envelope tests consume the owned schema

Owner: Existing CLI and input-mutation structural verification.
Boundary: Transfer two copied complete envelope-key inventories to the existing schema consumer on the current JSON1 path. Planning estimate: 50–120 total changed lines in existing verification consumers. This is a preliminary added-plus-removed diff estimate, not a measured guarantee; the Review size gate requires re-slicing before landing an oversized result.
Verification Profile: `TEST_REFACTOR`
Change: Replace the identified manual key inventories with canonical-schema validation. Preserve every independent init/filesystem, report, finding, identity, status, exit and incompleteness assertion. Reuse the existing schema validator and owner suites; do not introduce a parallel expected-field registry or a new generic test framework.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `envelope-shape-consumed` | Current CLI and mutation cases repeat the complete envelope-key set | Validate those actual responses through the existing owned schema | The same current structural rejection guarantees come from the schema and independent behavioral assertions remain effective | Run existing owning evidence before and after; no new public behavior, vocabulary or copied shape authority |

Depends On: None

### [ ] Unit 3: Prepare exact versioned JSON conformance

Owner: Existing public-result/export schemas and finite semantic/reference consumers.
Boundary: One bounded consumer expansion for the approved JSON2 metadata; production still emits only JSON1. Planning estimate: 300–500 total changed lines, primarily authored exact-version schema/reference work and its nearest conformance cases, with only the unsupported-version witness and derived receipt changing in the indexed corpus. This is a preliminary added-plus-removed diff estimate, not a measured guarantee; the Review size gate requires re-slicing before landing an oversized result.
Verification Profile: `BEHAVIOR_CHANGE`
Change: In the existing schema files, let envelope.schema_version select the exact old JSON1 shape or exact new JSON2 shape for currently supported commands. JSON1 forbids the new node/allows fields; JSON2 requires them. Update existing semantic/linked consumers using that same result version, establish independently specified pointer/root-ancestry and negative-shape cases at the existing conformance boundary, and refresh the bundle receipt. Leave the concrete query envelope migration with the whole-corpus transfer in Unit 4. Move the unsupported-version witness from 2 to an actually unsupported version now. Carry the bounded consumer-migration meaning in the machine/contract guidance; do not advertise policy2 or subsystem commands. No second schema file, writer, parser, version-intent marker or production flag is introduced.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `versioned-conformance-controlled` | Current strict JSON1 schemas and process consumers cannot validate approved JSON2 shapes | Expand the existing version-selected conformance boundary with independently specified query metadata | Exact JSON1 and JSON2 cases validate; mixed-version fields, missing JSON2 metadata, wrong types and unsupported versions are rejected by the appropriate shape/reference rule | Only envelope.schema_version selects shape; linked checks do not infer version from policy or field presence; existing JSON1 runtime/process acceptance stays valid; negative query examples retain their original defects; refresh I-007/I-008/I-009/I-010/I-011/I-012 portions |

Depends On:
- Unit 2 — produces: actual response tests consuming the owned schema; consumed as: current-path structural protection while that schema gains its bounded version branch.

### [ ] Unit 4: Move the portable response corpus to JSON2

Owner: Existing indexed query, operational, check and export examples and their direct process comparison consumer.
Boundary: One mechanical transfer of all concrete response examples after exact-version conformance is ready, including the existing comparison consumer needed to keep the current writer usable; no product runtime behavior or schema expansion. Planning estimate: 450–550 total changed lines, predominantly mechanical headers, query metadata and derived receipts, with a bounded authored comparison adaptation. This is a preliminary added-plus-removed diff estimate, not a measured guarantee; the Review size gate requires re-slicing before landing an oversized result.
Verification Profile: `TEST_REFACTOR`
Change: Migrate all supported envelope examples to JSON2 while preserving their payloads, target failure families and expected validity. Populate allows and node-detail metadata from independently specified original pointers and root ancestry, using the already-proven versioned conformance boundary. Let the existing direct process consumer omit only the new allows metadata from its expected-payload comparison when the actual envelope is JSON1; preserve actual schema validation, independent linked semantics, and equality of every legacy payload value. Retire this comparison adaptation in Unit 5. Refresh the derived manifest. Verify the transformation against the pre-unit objects and the existing owned version-specific schema/reference checks, without committing a transformation harness, copied fixture inventory or extra intent field. This completes the portable consumer corpus before the CLI upgrade; temporary JSON1 acceptance still serves the actual current CLI.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `wire-corpus-migrated` | The indexed query, operational, check and export response examples still use JSON1, while unsupported-version witnesses remain deliberately unsupported | Migrate the complete concrete response corpus, its direct process comparison consumer and derived receipt | Every supported response example uses JSON2 and keeps its independent meaning; unsupported-version examples stay unsupported and other negatives still fail for their original reason; actual current queries retain exact legacy payload equality and version-correct schema/semantic validation | Only approved envelope-version/metadata changes are allowed; check facts, diagnostics, ranges, identities and validity classifications are preserved; inspect invalid cases after shape normalization so a new missing field cannot mask the original defect; the comparison adaptation exists only until Unit 5 and makes no fixture-only compiler/platform claim |

Depends On:
- Unit 3 — produces: exact JSON2 conformance and independently specified query metadata alongside bounded JSON1 acceptance; consumed as: the existing portable validation boundary for the complete concrete response corpus.

### [ ] Unit 5: Switch the single writer to JSON2 and retire transitional acceptance

Owner: CLI response compatibility and its existing strict consumers.
Boundary: One atomic writer/query/decoder cutover; remove the migration branch at the same safe point. Planning estimate: 200–400 total changed lines, mainly authored wiring, deletion of transitional acceptance, consumer updates and migration guidance. This is a preliminary added-plus-removed diff estimate, not a measured guarantee; the Review size gate requires re-slicing before landing an oversized result.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Switch every normal/early/error/init/export envelope through the existing writer to JSON2. Expose Plan rule provenance in both allows modes and null parent_id/empty ancestor_ids in current policy1 node details. Update existing strict literal/process/installed decoders. With the corpus already migrated, remove all JSON1 schema/reference acceptance, the process expected-payload adaptation and temporary branch-only proof in this same unit; retain strict JSON2 rejection guarantees and all original negative families. Update JSON-client and delivery guidance with the cutover, including prior-release pinning. Run the existing installed policy1 workflow now to establish immediate decoder acceptance; the later installed unit extends its scenarios. Do not advertise not-yet-enabled model/query capabilities.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `json-format-uniform` | Existing commands and early failures with a policy-v1 root or no readable policy | Process ordinary, error, init, and export-warning requests | Every operational JSON object uses schema_version 2 and its correct channel/status/exit; node details include null parent_id and empty ancestor_ids | Help/version remain text, report fields and legacy nullable version keys remain, complete JSON plus LF and exact policy identity are preserved |
| `query-provenance-visible` | Plan already owns current denial locations but allows JSON has no pointer | Return both ID and file permission payloads through JSON2 | rule_pointer is the independently expected original allows/public location, or null on success/undetermined, and agrees with the real report | No CLI reconstruction; policy1 reasons, raw neighbors and ownership remain unchanged |
| `installed-json-decoder-current` | The existing installed policy1 smoke and decoder expect JSON1 | Run the existing installed workflow against the single JSON2 candidate | The actual installed candidate passes its unchanged policy1 command, identity and lifecycle observations with strict JSON2 decoding | Existing foreign-cwd/source-isolation and package identity conditions remain; this is immediate decoder proof, before the later dual-policy scenario extension |
| `policy-authority-singular` | Existing Plan decisions, consumer-local pointer reconstruction, and copied structural inventories | Migrate the explanation owner and structural consumers with the active seam | One Plan decision supplies provenance and owned schemas supply structural expectations; actual changed consumers and slice boundaries remain within the accepted owner graph | No duplicate policy/shape registry, unauthorized scope expansion, or unmanaged producer-before-consumer state remains |
| `wire-bundle-current` | The finite public-result/export examples and current schema consumer | Publish the JSON2 contract vocabulary and validate its positive, negative, and linked examples | Current emitted shapes and examples agree with the owning result/export schemas, semantic checks, index, and refreshed manifest | Preserve independent expectations; invalid-version examples remain invalid; fixture success makes no compiler or platform claim |
| `json-migration-guidance-current` | Current authorities promise JSON1 compatibility | Update the enabled response contract and client guidance | The JSON portions of I-001/I-004/I-005/I-013/I-014 state JSON2, required nullable metadata, update-before-upgrade or prior-release pinning, and unchanged input-v1 support | No unsupported route or policy-v2 availability is advertised; installation, package identity, overwrite, and acceptance limits remain unchanged |

Depends On:
- Unit 1 — produces: the used Plan-owned denial pointer; consumed as: the sole provenance source for public permission payloads.
- Unit 3 — produces: exact version-selected schemas and semantic consumers; consumed as: the replacement JSON2 conformance boundary.
- Unit 4 — produces: a completely migrated concrete JSON2 corpus; consumed as: the retirement condition for JSON1 acceptance.

### [ ] Unit 6: Activate unlayered subsystem forests through existing commands

Owner: Plan hierarchy admission, publication and existing context/export consumers.
Boundary: One usable hierarchy capability; layers remain an unknown closed-shape property. Forest admission, immutable parent/index construction, existing node/export consumers and their nearest independent proof form one activation boundary: separating them would expose partially validated policy2, defer owning proof, or require another transient dialect restriction. Keep that dependency-closed slice. Independent finite forest admission, real-check and cancellation witnesses remain with this activation as required by the accepted assurance routes; the finite reference is a verifier, not another production authority or an independently deferred feature. Revised planning estimate: 950–1100 total changed lines, including approximately 850–1000 authored and 80–100 mechanical/receipt lines. Partition actual review into bounded logical zones with explicit model/reference/transport interactions; mechanical volume does not excuse missing line coverage. This is a preliminary added-plus-removed estimate, not a measured guarantee; inspect actual semantic fan-out and full review coverage before landing rather than splitting proof or adding temporary mechanisms to meet a line count.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Admit policy2 with subsystem responsibilities and optional module/subsystem parents, retaining policy1 exactly. Validate shared IDs, references and the acyclic forest at original locations before publication; construct immutable sparse ID/parent/immediate-child views and retain the normalized policy dialect for export. Expose actual ancestry through existing node details while ownership/counts stay module-only and existing validate/allows/check remain correct. Both normative and runtime schemas reject layers until its own activation. Give every policy2 Mermaid export its declared-before-layers caption now, including subsystems:[], preserving raw edges and v1 bytes. Update the forest portions of canonical contracts, independent reference, user/owner/acceptance/delivery guidance and the current manifest with nearest loader, CLI, real-check and publication evidence.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `hierarchy-admitted-atomically` | Valid empty/nested/unlayered v2 forests and malformed IDs, parents, cycles, ownership/public declarations | Load both dialects and use existing owner/node/permission/check routes | Valid forests publish original module owners and exact node ancestry; invalid input yields its designed code/original pointer and no Plan | Preserve D-005 module-first shared IDs, least-original cyclic index, v1 admission and EMPTY_PLAN; reject layers as POLICY_SCHEMA_INVALID in both closed schemas; no subsystem command yet |
| `published-state-stable` | A published layerless hierarchy and returned parent/child/ancestor values | Read results, attempt alias changes and change policy bytes after loading | Published ownership/context/permissions remain stable; only a fresh explicit load can change generation | Immutable declarations and derived indexes share one Plan lifetime; mutation may fail or affect only a copy; no persistent duplicate |
| `publication-guards-preserved` | A load or check interrupted at existing pre-publication waits or after publication | Deliver cancellation or a recorded input change while loading or checking the new hierarchy | Early load cancellation exposes no Plan or later effect and retains only an accepted-byte hash; later cancellation/change remains incomplete with retained findings | No new asynchronous guard, physical interruption, immediate synchronous preemption, or atomic-snapshot promise is introduced |
| `declared-export-preserved` | Equivalent v1/v2 unlayered module declarations | Export declared Mermaid and initialize a fresh project | Mermaid retains exactly the flat raw module/direct-edge projection and hash, v1 bytes stay stable, v2 identifies declarations before layers, and init still produces the existing v1 files | Escaping, channels, explicit overwrite, regular-file/link checks, conflicts, and residual limits remain unchanged; no grouped or observed graph is added |
| `model-bundle-current` | The portable contract and current runtime previously know only policy1 | Publish and exercise the unlayered policy2 model contract | Policy schema, independent hierarchy/reference examples, linked node results and manifest agree with actual enabled forest behavior | Keep v1 negatives, original pointers and sparse ownership semantics; reject layers in both representations until its activation; finite proof does not replace actual CLI/check proof |
| `model-authorities-current` | Current authorities describe only flat policy1 | Publish the enabled forest capability and its owning evidence boundary | Forest portions of I-001/I-002/I-003/I-004/I-005/I-013/I-014 accurately describe v1/v2 ownership, ancestry and manual conversion | Describe layers and subsystem command as pending, preserve no-HTML scope and finite/compiler/process/installed distinctions |

Depends On:
- Unit 5 — produces: one JSON2 writer with node context fields and shared provenance; consumed as: the unchanged response surface for actual hierarchy context and existing command results.

### [ ] Unit 7: Activate complete local-layer admission and enforcement

Owner: Plan local partition and permission predicate, with its real Inspection consumer.
Boundary: Recognize layer-bearing input only when partition validity, rank/LCA decisions and diagnostic mapping work together. Planning estimate: 350–550 total changed lines, mainly partition/LCA enforcement and nearest evidence with a small derived receipt. This is a preliminary added-plus-removed diff estimate, not a measured guarantee; the Review size gate requires re-slicing before landing an oversized result.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Add the complete layers shape and immediate-child partition admission, original locations and immutable local-rank views. Compose the LCA gate with direct allows and exact public at Plan, and map the new shared denial in Inspection. Add the independent truth table/nested cases and bounded real compiler/incomplete observations with this activation, preserving publication/cancellation behavior. Extend the canonical policy/result/reference contracts, meaningful linked examples, guidance and manifest for this now-enabled capability; use existing loader, query, acquisition and recheck owners.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `local-partition-admitted-atomically` | Valid layer groups or invalid shape, duplicate IDs/members, unknown/nonchild/grandchild members or omitted children | Load the now-supported layer-bearing policy2 | Valid input publishes a complete local partition; invalid input receives the exact D-005 original pointer/code without Plan, adapter or export write | Forest validity precedes semantic membership; original group/member order is retained; empty subsystems require absent layers; no silently unchecked or partially applied partition |
| `local-gate-conjunctive` | Direct allow, layer direction, and target-public membership vary independently across nested branches | Evaluate module and exact-file permissions | The eight combinations and nested cases match the independent table, with same-owner allowance, missing-allow then layer then public precedence, exact reasons, and the governing pointer | Equal/skipped ranks pass; first-to-later direction is explicit; root/unlayered LCA adds no rule; no inherited or transitive grant or extra conflict warning appears |
| `real-layer-findings-retained` | Prepared Dart references with public/private cross-layer targets and independent unresolved, unsupported, changed-input, or missing-source-owner evidence | Inspect real code through the existing acquisition and recheck lifetime | Reliable edges get the shared verdict and exact diagnostic location; known findings survive incomplete status and target-classification precedence | All existing supported edge kinds, source spans, project context, fact/report structure, conflict suppression, and no-project-code execution remain intact |
| `layer-state-stable` | A published ordered hierarchy with returned layer/member values | Attempt alias mutation and repeat public permission/context reads | Original layer order and derived ranks continue producing the same independently specified decisions | No independently mutable rank state; fresh load alone observes new policy bytes |
| `layer-publication-guards-preserved` | Layer normalization runs inside the existing loading and assessment lifetimes | Cancel at existing loading waits or change/cancel after publication | No partial Plan or later effect escapes early; accepted-byte hash and acquired late findings retain the existing semantics | Use the same no-new-await/guard and incompleteness limits as the forest activation |
| `layered-export-declared` | A valid direct edge is denied only by local layer order | Export the same policy through the existing Mermaid route | The raw module/direct edge is still present and v2 caption truthfully identifies pre-layer declarations | No effective-edge filtering, grouped graph or changed safe-write/hash behavior |
| `layer-bundle-current` | Layerless policy2 and direct/public reference cases are already current | Extend canonical finite conformance to the complete local-layer dialect | Portable admission, independent layer verdicts/pointers and actual query results agree with the refreshed manifest | Independent oracle does not call production Plan; invalid witnesses retain their targeted failure and do not prove compiler execution |
| `layer-authorities-current` | Forest guidance accurately marks layers pending | Publish the enabled local-order semantics and real acceptance boundary | Layer portions of I-001/I-002/I-003/I-004/I-005/I-013/I-014 state D-005/D-006 direction, scope, conjunction, precedence and absence of inheritance | No conflict-warning or effective-neighbor feature; subsystem query remains pending until its own activation |

Depends On:
- Unit 6 — produces: validated immutable forests, original positions, actual node ancestry and truthful declared export; consumed as: the parent/branch/publication basis for local partition admission and LCA enforcement.

### [ ] Unit 8: Expose the complete subsystem catalogue

Owner: CLI policy-only catalogue backed by published Plan hierarchy.
Boundary: Zero-operand subsystem route with complete sorted rows and exact usage admission. Planning estimate: 150–300 total changed lines for one catalogue mode and its consumers/proof. This is a preliminary added-plus-removed diff estimate, not a measured guarantee; the Review size gate requires re-slicing before landing an oversized result.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Add the zero-operand subsystem catalogue in the central grammar using the existing Plan declarations. Return every ID-sorted id/responsibility/parent_id row and total, including empty policy1 results. Reject path/pagination/unsupported options and operands before effects; ID detail remains unsupported and unadvertised until its activation. Carry exact catalogue schema/reference/help/product/owner/acceptance guidance and the current manifest with actual policy-only CLI proof.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `subsystem-catalogue-complete` | Nested/empty subsystem forests, future paths or policy1, without SDK preparation | Request subsystem without an operand | Return mode catalogue and all sorted subsystem rows with exact parents/responsibilities/total; policy1 returns an empty catalogue | No truncation, implicit-root record, source/compiler/resolver acquisition or changed module catalogue semantics |
| `subsystem-catalogue-input-rejected` | Catalogue requests with path/pagination flags, unknown options or operands | Submit those unsupported selections | usage_error64 occurs before side effects | Existing global root/read-policy flags work; no public ID mode yet; all responses use JSON2 |
| `catalogue-bundle-current` | No subsystem response is admitted in the current public contract | Publish complete catalogue conformance with the route | I-007/I-010/I-011/I-012 admit the exact catalogue shape, ordering and arithmetic | Do not add detail mode before its consumer or a copied command/field registry |
| `catalogue-authorities-current` | Hierarchy is enabled but subsystem command is not advertised | Publish the zero-operand catalogue grammar/help/user/owner acceptance meaning | Applicable query portions of I-001/I-002/I-003/I-005/I-013 describe the actual complete policy-only catalogue | Detail mode stays explicitly pending; documentation does not certify execution |

Depends On:
- Unit 6 — produces: validated immutable subsystem IDs, responsibilities and parents; consumed as: the catalogue projection source.

### [ ] Unit 9: Expose one complete subsystem detail record

Owner: CLI policy-only subsystem ID selection.
Boundary: Extend the current catalogue route with exactly one subsystem ID and complete immediate context. Planning estimate: 180–350 total changed lines for one detail mode and its consumers/proof. This is a preliminary added-plus-removed diff estimate, not a measured guarantee; the Review size gate requires re-slicing before landing an oversized result.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Admit one optional subsystem ID through the central grammar and return its designed parent/ancestry/typed immediate children/ordered layers context. Preserve complete catalogue behavior. Unknown and module-kind IDs produce the specified error2/null payload; invalid modes remain usage64 before effects. Carry detail schema/reference/help/user/owner/acceptance meaning, manifest and nearest actual CLI proof in this activation.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `context-complete-and-policy-only` | Nested policies with future paths, reordered declarations, sealed modules, or a policy-v1 empty hierarchy and no prepared SDK | Request subsystem catalogue/detail and existing module details | The exact designed mode, total, responsibility, parent, outermost-to-parent ancestry, immediate child kinds, and ordered layers are complete and deterministically sorted | Layers absence is null, members sort without changing layer order, module counts/owners and raw neighbors retain meaning, and no source/resolver/compiler acquisition occurs |
| `context-input-rejected` | Unknown or module-kind subsystem IDs, unsupported path/pagination flags, extra operands, and malformed selections | Submit the corresponding context request | Unknown or wrong-kind IDs give UNKNOWN_SUBSYSTEM_ID/error2/null payload; usage failures give usage_error64 before side effects | The implicit root has no declared query record; existing node pagination and other command grammar remain unchanged; every response uses JSON2 |
| `context-bundle-current` | The new query route and its independently specified contexts | Validate complete actual context results and linked finite examples | I-007/I-010/I-011/I-012 admit exactly the new public payload and its semantic sorting/count rules | Do not add effective lists, recursive expansion, a graph API, hidden truncation, or a copied command/field inventory |
| `context-authorities-current` | The model producer is active but subsystem context is not yet advertised | Publish query grammar, help, ownership, and user guidance with the route | Query portions of I-001/I-002/I-003/I-005/I-013 accurately describe the implemented commands and policy-only limits | Schema and current guidance move together; no real execution, release, or viewer claim follows from documentation alone |

Depends On:
- Unit 7 — produces: fully admitted immutable local layers and member context; consumed as: the exact ordered layer projection.
- Unit 8 — produces: the central subsystem catalogue route and subsystem identity projection; consumed as: the existing command extended with its ID selection mode.

### [ ] Unit 10: Qualify the installed architecture workflow across both policy dialects

Owner: Existing installed-command and delivery acceptance, a cross-owner packaged-artifact invariant.
Boundary: Actual SDK-installed candidate, foreign cwd and disposable source isolation, using the existing smoke/lifecycle owner. Planning estimate: 150–300 total changed lines within the existing installed workflow. This is a preliminary added-plus-removed diff estimate, not a measured guarantee; the Review size gate requires re-slicing before landing an oversized result.
Verification Profile: `BUILD_OR_CI`
Change: Extend the existing installation probe with bounded v1/v2 hierarchy/layer/query/check/export observations and retained package identity, update/reinstall/uninstall and source-isolation conditions. Reuse current installation/lifecycle mechanics and the already-migrated JSON2 decoder. This owns independent installed qualification, not missing feature tests, deferred authority updates or a new installation harness.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `installed-workflow-consistent` | The actual candidate installed through the existing SDK Git route and roots containing unchanged v1 or migrated v2 policies | Use installed initialization, node/subsystem/permission queries, prepared inspection, and stdout/file Mermaid export during the existing source-isolation and lifecycle probe | Installed routes agree with the selected policy, JSON2, exact diagnostics, complete context, module ownership, raw graph, and package/CLI identity | Retain source-unavailable probe conditions, foreign/Unicode paths, actual bundle identity, existing update/reinstall/uninstall and Windows limits; local installation does not prove hosted publication or unexecuted platforms |
| `delivery-authority-consistent` | The completed commands and the updated delivery and migration documentation | Compare the delivered workflow and its guidance with observed installed behavior | I-014 agrees with JSON2, retained v1 admission, manual v2 conversion, prior-release fallback, and the unchanged SDK and evidence limits | No automatic migration, weaker acceptance, new installer, release publication, or synthetic candidate equivalence is introduced |

Depends On:
- Unit 5 — produces: the strict JSON2 installed-result decoder and client migration contract; consumed as: actual installed response acceptance.
- Unit 7 — produces: fully enforced local layers with nearest real compiler proof; consumed as: the installed prepared-check and raw-export workflow.
- Unit 9 — produces: complete subsystem catalogue/detail context with nearest CLI proof; consumed as: the installed architecture workflow.

## Verification Matrix

| Evidence key | Covers | Evidence class | Evidence surface | Pre-implementation witness | Pass signal | Evidence constraints and rejected proxy | Adversarial false-positive case and kill signal | Durable impact | Artifact target | Admission |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `protocol-evidence` | `json-format-uniform` | `TEST` | Existing CLI/transport suite, together with the existing real process smoke owners named in Source Inputs: from repository root, `dart --suppress-analytics test test/cli_test.dart test/query_cli_test.dart test/catalogue_export_test.dart`; exercise every normal and early/error/init/export envelope | Current real responses emit JSON1 and lack the required nullable context metadata | Actual complete objects validate against the new owned schemas and preserve channels, identity, status, and exit mapping | Observe stdout/stderr/exit for the actual CLI, including errors before a policy version is known; reject a version constant, schema-only fixture, or one successful route as proof | A happy query emits2 but an invalid argument or export warning emits1; kill: that actual object's version/shape/channel assertion fails | `UPDATE_EXISTING` | Existing CLI, query, and export envelope coverage | None |
| `explanation-evidence` | `denial-provenance-shared`, `query-provenance-visible` | `TEST` | Plan/query owning cases and corresponding reliable Inspection reports; use the CLI invocation above and the Plan/Inspection invocations below | Plan results have no rule pointer and Inspection reconstructs the original location itself | At the provenance refactor Plan/report original locations agree while current JSON stays unchanged; at writer activation both query modes expose the same independently specified pointer/null; layers extend this at their activation | Independently specify original policy indices, including sorting changes; reject a shared private helper assertion or comparing two consumers without an independent expected pointer | Both consumers agree on a wrong sorted index; kill: hand-specified original pointer differs | `EXTEND_COVERAGE` | Existing Plan, query, and Inspection denial-provenance owner families | `explanation-admission` |
| `authority-evidence` | `policy-authority-singular` | `MANUAL_INSPECTION` | Review changed Plan, CLI, Inspection, schema, and test consumers for authority, accepted scope, dependency direction, and dependency-closed activation, including the two identified key-inventory mirrors; inspect each slice with its nearest recorded evidence | Existing consumer-local structural inventories and Inspection pointer reconstruction must migrate with the new owner result | Plan is the sole rule/pointer producer, actual schemas own shape expectations, derived state has one immutable lifetime, and each slice respects its real dependencies and accepted scope without invalidating H-001 through H-004 | Read the actual changed definitions and consumers; reject prose markers, helper cardinality, source token searches, or a copied exact-parity inventory as singularity proof | Matching outputs conceal a second pointer algorithm or manually synchronized shape list; kill: consumer inspection identifies the retained independent definition | `NONE` | None | None |
| `admission-evidence` | `hierarchy-admitted-atomically`, `local-partition-admitted-atomically` | `TEST` | Existing loadPlan suites: from repository root, `dart --suppress-analytics test test/plan_test.dart test/plan_conformance_test.dart test/plan_loader_order_test.dart` | Policy2 is currently unsupported, and no forest or local-membership failure can receive its designed result | At each activation, independently authored states produce the exact Plan/no-Plan, ownership, code and original pointer; forest-only admission rejects layers in both schemas before layer activation | Include all D-005 failure variants, multiple cycles, empty subsystems, future paths, existing overlap/public precedence, and v1 new-key rejection; reject schema validity alone | A schema accepts parent strings but a grandchild or cycle reaches a Plan; kill: the production loader must reject that exact input before a consumer can run | `EXTEND_COVERAGE` | Existing Plan admission/conformance/order suites | `hierarchy-admission` |
| `immutable-plan-evidence` | `published-state-stable`, `layer-state-stable` | `TEST` | Plan owning runner above, observing public results before and after attempted alias mutation and later input-file changes | Current model has no nested child/layer collections or derived rank views to exercise this alias risk | Repeated owner, context, and permission results remain consistent with the original published Plan; a fresh load alone can change generation | Use returned/exposed values and actual decisions; reject private collection type names or a snapshot of one initial response | A mutable layer member silently changes a cached rank or later answer; kill: repeated public observations diverge from the original independent expectations | `EXTEND_COVERAGE` | Existing Plan immutable-publication owner family | `immutable-admission` |
| `permission-evidence` | `local-gate-conjunctive` | `TEST` | Plan/query runner above with independent eight-case and hand-computed nested examples, including same-owner and unknown exceptions | The current predicate would allow a declared/public upward cross-layer pair and cannot name its governing layer | Both modes return exactly the specified verdict/reason/pointer for conjunction, LCA, first-to-later direction, equal/skipped ranks, and moves | Expected tables must not call the production predicate or reuse its traversal; reject one denied example or a passing reference oracle alone | Layers incorrectly grant an undeclared edge, or an outer scope incorrectly blocks a same-branch edge; kill: the relevant independently enumerated row fails | `EXTEND_COVERAGE` | Existing Plan and public-boundary permission families | `permission-admission` |
| `compiler-evidence` | `real-layer-findings-retained` | `TEST` | Existing prepared Inspection cases: from repository root, `dart --suppress-analytics test test/inspection_test.dart test/input_mutations_test.dart`; observe real supported reference kinds and incomplete/recheck reports | Policy2 cannot currently reach the compiler route, and no real edge can emit a layer finding | Actual retained facts carry the expected principal diagnosis and original rule pointer; known violations survive independent uncertainty and late input changes | Use real prepared Dart inputs and existing recheck/fault boundaries; record readiness and skips; reject fabricated adapter facts, policy fixtures, or source queries as compiler proof | A synthetic assessment passes but real export/part evidence bypasses the layer check, or recheck deletes a known violation; kill: the real report lacks its required finding or is falsely clean | `EXTEND_COVERAGE` | Existing Inspection and input-mutation owner families | `compiler-admission` |
| `cancellation-evidence` | `publication-guards-preserved`, `layer-publication-guards-preserved` | `TEST` | Existing load cancellation owner: from repository root, `dart --suppress-analytics test test/policy_loading_cancellation_test.dart`; combine its real loading boundaries with the existing post-publication Inspection cases | Existing cancellation proof does not exercise a policy2 hierarchy passing through the new admission work | Pre-publication requests expose no Plan/later adapter/write and preserve accepted-byte hashes; later cancellation/change retains findings and incomplete status | Preserve current real wait and signal-delivery setups; reject a pre-completed signal alone or a helper-call assertion | An early signal case passes but a signal after accepted bytes leaks a Plan or loses its hash; kill: the corresponding real boundary observation fails | `UPDATE_EXISTING` | Existing policy-loading and post-publication cancellation coverage | None |
| `export-evidence` | `declared-export-preserved`, `layered-export-declared` | `TEST` | Existing export/initialization coverage in the CLI runner above, comparing declared module/direct-edge sets, v1 text, hash, safe file outcomes, and initialized files; independently inspect the v2 caption meaning | Current export rejects policy2; after forest activation, layer activation must also preserve a newly denied raw edge | Actual graph and files match the independent declarations and unchanged safety contracts; the v2 caption explicitly identifies pre-layer declarations | Compare output and real filesystem outcomes, not renderer calls; keep precise caption wording free while checking its declared-only meaning | Effective permission filters a blocked raw edge or a grouped node replaces modules while export still exits0; kill: expected raw graph differs; inspect caption to reject an effective-permission claim | `UPDATE_EXISTING` | Existing catalogue/export, CLI init, and filesystem-output coverage | None |
| `context-evidence` | `subsystem-catalogue-complete`, `subsystem-catalogue-input-rejected`, `context-complete-and-policy-only`, `context-input-rejected` | `TEST` | Existing query/CLI runner above with new catalogue/detail and invalid-mode families | The current command grammar rejects subsystem and module detail has no ancestry | Exact independent contexts, ordering, null/empty distinctions, full totals, error codes, and no-I/O failure behavior are observed through CLI | Exercise catalogue at its activation and ID detail at its own; include absent SDK/future files, v1 empty hierarchy, wrong-kind IDs, root exclusion, sorting and member order; reject a private projection or schema fixture as transport proof | A happy detail works but a catalogue truncates or an invalid flag triggers a write/read; kill: full-catalogue arithmetic or side-effect/error observation fails | `EXTEND_COVERAGE` | Existing query CLI context and command-admission family | `context-admission` |
| `bundle-evidence` | `wire-bundle-current`, `model-bundle-current`, `layer-bundle-current`, `catalogue-bundle-current`, `context-bundle-current` | `STRUCTURED_DATA_CHECK` | Existing finite runner, from repository root: `dart --suppress-analytics run contracts/run_tests.dart`; compare linked actual CLI/Plan results with independent expected examples | Current schemas require JSON1/policy1 and the finite oracle has no local-layer gate | Owned schemas, reference expectations, linked results, fixture index, version metadata, and captured manifest inventory agree for the enabled capability | Preserve unsupported-version and invalid-shape witnesses; reject manifest/hash success or an oracle importing production decisions as behavior proof | Schema shape and hashes pass but the reference accepts an upward layer edge or linked pointer is wrong; kill: the independent linked semantic example is rejected or mismatches the actual result | `EXTEND_COVERAGE` | Existing public-contract/reference and linked-fixture conformance family | `conformance-admission` |
| `guidance-evidence` | `json-migration-guidance-current`, `model-authorities-current`, `layer-authorities-current`, `catalogue-authorities-current`, `context-authorities-current` | `MANUAL_INSPECTION` | Read the applicable complete product, machine, contract-route, and quickstart meaning in I-001/I-004/I-005/I-013 against independently specified and actual enabled examples | Current authorities promise flat policy1/JSON1 and have no hierarchy or subsystem workflow | Each enabled capability, direction, command, nullable field, and migration route is accurately documented at the unit that changes it | Inspect full affected meaning and executable examples; reject wording-token or link-only checks and claims that document edits certify execution | Examples and links look current but text still promises JSON1 or implies inherited grants; kill: semantic comparison finds that contradiction | `NONE` | None | None |
| `owner-map-evidence` | `model-authorities-current`, `layer-authorities-current`, `catalogue-authorities-current`, `context-authorities-current` | `MANUAL_INSPECTION` | Independently compare I-002/I-003 with changed production dependencies, actual owning seams, and the evidence classes required here | Current map lists only flat queries and current acceptance excludes hierarchy | Owner and acceptance maps describe the real hierarchy and command ownership while separating fixtures, compiler, process, and installed proof | Inspect declared authorities, not copied inventories or private helper names; reject a documentation lint as owner proof | A new Plan function is documented but an adapter actually evaluates layers, or fixtures are counted as installed proof; kill: direct owner/evidence-class review finds the mismatch | `NONE` | None | None |
| `installed-decoder-evidence` | `installed-json-decoder-current` | `RUNTIME` | Existing installed smoke/lifecycle commands named in installed-evidence, using their current policy1 scenarios at the writer cutover | Current installed decoder rejects JSON2 and the candidate still emits JSON1 | Actual installed policy1 results pass strict JSON2 decoding and preserve the existing command/identity/lifecycle observations | Use the real installed candidate and existing source-isolation setup; reject changing the version literal alone or substituting source-tree CLI results | Source tests pass but the installed decoder or an early installed response retains JSON1; kill: the actual current installed workflow fails at the cutover | `UPDATE_EXISTING` | Existing installed-command decoder and policy1 smoke/lifecycle observations | None |
| `installed-evidence` | `installed-workflow-consistent` | `RUNTIME` | Existing installed SDK route, from repository root: `dart run tool/installed_package_smoke.dart --install-git REPOSITORY --ref REF --expected-commit SHA`, and the existing `dart run tool/installation_lifecycle.dart` driver under its documented setup | Installed probes currently accept only JSON1 and have no policy2/context/layer scenarios | The actual installed candidate completes the independent v1/v2 command probes with expected payloads, findings, graphs, exits, identity, and lifecycle behavior under existing source isolation | Reuse actual candidate and bundle checks, report host and real passes/failures/skips; reject source tests, AOT success, synthetic matching files, or a fabricated package lock as installed proof | Source-tree behavior passes but the installed command rejects subsystem or retains JSON1; kill: that actual installed result violates the expected workflow | `EXTEND_COVERAGE` | Existing installed-command probe family and its lifecycle consumer | `installed-admission` |
| `delivery-guidance-evidence` | `json-migration-guidance-current`, `model-authorities-current`, `layer-authorities-current`, `delivery-authority-consistent` | `MANUAL_INSPECTION` | Read I-014's complete version/migration and installation guarantees against the real response and installed observations above | Delivery currently promises policy/public version1 and compatible JSON layouts | Delivery distinguishes retained policy1, manual policy2 conversion, JSON2 client migration and previous-release route without weakening SDK/platform evidence | Inspect full meaning, distinguish candidate from previous release, and keep installation proof separate from document changes; reject editing one version token as closure | Header says2 but later prose promises unchanged JSON layouts or no client update; kill: complete migration-section review finds the false guarantee | `NONE` | None | None |
| `shape-consumer-evidence` | `envelope-shape-consumed` | `TEST` | Existing CLI/input-mutation owning runners below, before and after the schema-consumption transfer; inspect retained independent assertions | Two current full key inventories can drift from their schema | Actual current responses satisfy the owned schema and retain the same independent behavior/failure observations | Transfer rather than weaken structural rejection; reject removing shape assertions or adding a copied key list elsewhere | A response missing a required envelope field still passes the replacement assertion; kill: the canonical schema rejects the same changed response | `UPDATE_EXISTING` | Existing CLI and input-mutation envelope structure assertions | None |
| `transition-evidence` | `versioned-conformance-controlled` | `STRUCTURED_DATA_CHECK` | Existing finite conformance runner named in this Matrix, plus actual current CLI/process results through the expanded schemas | Current schemas reject approved JSON2 and process consumers still need exact JSON1 | Version1 remains exact; version2 requires the new metadata; mixed shapes, missing fields, wrong types and unsupported versions fail; linked metadata uses the result version | Observe both exact branches and original negative predicates; reject an enum-only version expansion, field-presence selector, or common permissive payload | Both valid versions pass but version1 with new fields or version2 without them also passes; kill: cross-contaminated object must fail; after cutover every JSON1 object must fail | `EXTEND_COVERAGE` | Existing public-contract/reference and linked-fixture conformance family | `conformance-admission` |
| `corpus-transfer-evidence` | `wire-corpus-migrated` | `STRUCTURED_DATA_CHECK` | Existing indexed corpus/reference runner named in this Matrix and a bounded pre/post structured comparison using the prior revision as input; no committed comparison artifact | Indexed query/operational/check/export concrete examples still carry JSON1 except deliberately unsupported-version witnesses | Every migrated envelope/receipt is current and only approved version/metadata differences exist; every negative retains its original failing predicate | Normalize unrelated shape when checking the original negative predicate; inspect unsupported-version handling separately; reject unchanged valid:false alone, byte-count similarity, or manifest-only success | A negative remains false solely because new metadata is absent, or a fact range changes during formatting; kill: original-predicate check or permitted-difference comparison fails | `UPDATE_EXISTING` | Existing indexed public-result and export concrete fixtures, query metadata and manifest receipt | None |
| `corpus-consumer-evidence` | `wire-corpus-migrated` | `RUNTIME` | Existing actual query process probe: from repository root, `dart --suppress-analytics run test/plan_query_process_smoke.dart EXE`, with EXE compiled from the current source by the established process preparation | Migrated JSON2 allows payloads differ from the unchanged JSON1 writer only by the new metadata, breaking the existing full-payload comparison | The actual current command passes exact version-selected schema validation, independent linked semantics and equality of all legacy payload values; after Unit 5 it compares the complete JSON2 payload directly | Select the expected comparison solely by the actual envelope version; reject dropping payload equality, bypassing schema/reference validation, or retaining the adaptation after writer cutover | A projection hides a changed decision/reason/owner, or suppresses JSON2 provenance after activation; kill: full legacy equality or direct post-cutover JSON2 equality fails | `UPDATE_EXISTING` | Existing plan/query process comparison consumer | None |

## Permanent Artifact Admissions

### `explanation-admission`: Owning rule provenance across real consumers

Covers: `denial-provenance-shared`, `query-provenance-visible`
Impact: `EXTEND_COVERAGE`
Failure family: policy queries and Inspection explain an owned denial with different or incorrect original rule locations
Failure mode or stable invariant: the shared Plan result owns the applicable pointer and its real consumers preserve it
Verification owner: existing Plan/query/Inspection denial-provenance suites
Current verification gap: the query has no pointer and Inspection independently reconstructs it; existing reason tests cannot detect provenance disagreement
Failing witness: an owned denial currently lacks the required query rule_pointer, and sorted definitions can conceal a wrong reconstructed index
Durable and refactor-stable value: protecting user-visible governing-rule identity survives internal model and mapping refactors; extend current cases rather than introduce a provenance harness
Artifact target: Existing Plan, query, and Inspection denial-provenance owner families

### `hierarchy-admission`: Atomic forest and local-partition validity

Covers: `hierarchy-admitted-atomically`, `local-partition-admitted-atomically`
Impact: `EXTEND_COVERAGE`
Failure family: invalid hierarchy or layer membership is exposed as a usable Plan or loses its original diagnostic location
Failure mode or stable invariant: production admission rejects all specified malformed forests and partitions before publication while preserving existing ownership and v1 behavior
Verification owner: existing Plan admission/conformance/order suites
Current verification gap: current admission supports only flat v1 and cannot distinguish the new invalid states
Failing witness: a valid v2 document is rejected as unsupported and its invalid-parent/partition variants cannot receive their specified outcomes
Durable and refactor-stable value: wrong ownership/order policy can silently permit architecture violations; a compact table at the loader boundary is cheaper and more diagnostic than replaying each invalid input through compiler processes
Artifact target: Existing Plan admission/conformance/order suites

### `immutable-admission`: Stable published hierarchy

Covers: `published-state-stable`, `layer-state-stable`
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

Covers: `subsystem-catalogue-complete`, `subsystem-catalogue-input-rejected`, `context-complete-and-policy-only`, `context-input-rejected`
Impact: `EXTEND_COVERAGE`
Failure family: subsystem context is missing or misclassified, silently truncated, or accepts an invalid mode with unintended effects
Failure mode or stable invariant: the actual context route returns the designed complete data and rejects unsupported IDs/options before side effects without SDK acquisition
Verification owner: existing query CLI context and argument-admission family
Current verification gap: there is no subsystem command or nested context path in current public query cases
Failing witness: the current command grammar rejects a valid subsystem request and cannot return ancestry or layer members
Durable and refactor-stable value: agents rely on complete truthful context before code exists; extending the current captured-stream query suite protects that risk without browser, compiler, or generic scanner infrastructure
Artifact target: Existing query CLI context and command-admission family

### `conformance-admission`: Versioned finite contract agreement

Covers: `versioned-conformance-controlled`, `wire-bundle-current`, `model-bundle-current`, `layer-bundle-current`, `catalogue-bundle-current`, `context-bundle-current`
Impact: `EXTEND_COVERAGE`
Failure family: public schemas and independent linked examples permit incorrect version-selected shapes or model/query results despite valid structure or inventory hashes
Failure mode or stable invariant: finite conformance accepts correct versioned results and rejects independently specified contradictory verdicts, pointers, arithmetic, and scope
Verification owner: existing public contract, reference, and linked-fixture conformance family
Current verification gap: the finite bundle is v1-only, has no exact JSON2/cross-version metadata rejection and its reference has no local-layer decision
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
| unit-boundary-integrity | Every unit and its real producer/consumer edges | Review each landed slice against unit-criteria and its nearest recorded Matrix results, changed-authority portions, generated/mechanical churn, and actual dependencies | Each slice is usable, compiles with all required consumers, has falsifying proof before activation, and leaves no accepted-but-unenforced layer syntax, mixed writer, dormant migration flag, stale manifest, or deferred owner-test/documentation tail; the bounded conformance branch is removed with the writer cutover |
| Review size | Each proposed implementation slice, including proof, docs and receipt churn | Before coding/landing, estimate and then inspect authored, mechanical/deletion and total added/removed lines separately; compare the actual owner graph with that unit's single algorithm/switch | No giant diff is waived as mechanical. If total review is excessive or another independent algorithm/authority appears, re-slice before landing while preserving atomic seams and nearest proof. If a preliminary estimate is exceeded, first reassess dependency-closed cuts against the actual owner graph; split when a valid independent result exists, otherwise record a revised estimate and the concrete closure reason, keeping authored, mechanical/deletion and total volume visible and every line within the required review zones. Around 500 authored changed lines is only a local warning hypothesis, not a repository limit, allowance or guarantee; do not defer proof or add transient mechanisms merely to hit it |
| Finding disposition | Whole change and all reported findings | Review the final diff against the implementation's fixed starting base, accepted design, and acceptance criteria; dispose of each relevant finding or map it to an existing authoritative stop | No unsupported extra mechanism, overwritten concurrent work, unresolved finding, or added permanent artifact without its required admission remains |
| architecture-freshness | Accepted design and current owner evidence | Reconcile H-001 through H-004 with the actual affected sources and changed consumers before closing the contract | Ownership, compatibility, lifetime, direct proof, and authority remain applicable; a new measured budget or architecture conflict is resolved in its owning design rather than bypassed |
| Canonical routes | Actual CLI grammar, public schemas, and installation consumers | Independently compare the changed entry points and consumer paths with the owned machine contract and actual Matrix observations | One command grammar, one JSON2 writer, one Plan policy owner, and the existing installation route remain; no copied registry or stale manual mirror survives |
| Diff hygiene | Whole change | `git diff --check` | Exit0 |
| Lifecycle closure | This active contract, its source design, and final implementation evidence | Apply planning-lifecycle; use `python3 .agents/scripts/verify_artifacts.py --root .` and the active contract/design linters through their owning workflows after all implementation acceptance and integration | Check off units only after their evidence exists; close and archive each artifact only when its own lifecycle permits, without changing sources to waive missing evidence or implying release authorization |
