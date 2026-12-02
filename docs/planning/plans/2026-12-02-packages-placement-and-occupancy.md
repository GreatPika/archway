# Change Contract

## Goal

Archway supports opt-in verification of realized package and source structure through the existing check pipeline: bounded exact package discovery, native identity and roots, actual package/file/owner membership, configurable unique placement and shared-owner leaves, independent node/original-path/placement occupancy, exact required and conditional facade files, and prohibited current paths, with trustworthy completeness and independent replay, while preserving existing planned policies, ownership, declaration permissions, compiler admission and JSON2/query compatibility.

## Source Inputs

| Category | Source ID | Location or authority |
| --- | --- | --- |
| Design | `realized-structure-design` | docs/planning/designs/2026-12-02-packages-placement-and-occupancy.md |
| Research | none | none |
| PLAN | `accepted-vertical-units` | /Users/blackpika/.codex/attachments/3dd95457-61f2-42c3-b1ea-868f6be09168/Pasted text.txt |
| Other | `contract-request` | user request |
| Other | `repository-instructions` | AGENTS.md |
| Other | `contract-authoring` | .agents/skills/change-contract/SKILL.md |
| Other | `unit-criteria` | .agents/skills/change-contract/references/engineering-change-unit-criteria.md |
| Other | `permanent-proof-value` | .agents/skills/layered-code-review/references/test-marginal-value-gate.md |
| Other | `verification-rules` | .agents/rules/verification.md |
| Other | `product-authority` | docs/spec/requirements.md |
| Other | `architecture-authority` | docs/spec/architecture.md |
| Other | `acceptance-authority` | docs/spec/acceptance.md |
| Other | `contract-routes` | contracts/README.md |
| Other | `policy-semantics` | contracts/json/decision.md |
| Other | `policy-shape` | contracts/json/policy.schema.json |
| Other | `result-shape` | contracts/json/public-result.schema.json |
| Other | `assignment-contract` | contracts/assignment/design.md |
| Other | `filesystem-authority` | docs/implementation/filesystem-io.md |
| Other | `native-authority` | docs/implementation/dart-check.md |
| Other | `runtime-authority` | docs/implementation/runtime-failures.md |
| Other | `delivery-authority` | contracts/compatibility/delivery.md |
| Other | `ci-evidence-authority` | tool/ci/README.md |
| Other | `planning-lifecycle` | docs/planning/README.md |
| Other | `prior-language-decisions` | docs/history/designs/2026-12-02-dependency-entries-and-declarations.md |
| Other | `plan-executable` | lib/src/plan/plan.dart |
| Other | `policy-values` | lib/src/plan/policy_definition.dart |
| Other | `runtime-policy-shape` | lib/src/plan/policy_schema.dart |
| Other | `policy-normalization` | lib/src/plan/policy_loader.dart |
| Other | `portable-paths` | lib/src/plan/repository_path.dart |
| Other | `pub-codec` | lib/src/plan/pub_policy_codec.dart |
| Other | `inspection-sequencing` | lib/src/inspection/inspection.dart |
| Other | `source-acquisition` | lib/src/inspection/corpus.dart |
| Other | `factual-values` | lib/src/inspection/project_evidence.dart |
| Other | `terminal-assessment` | lib/src/inspection/assessment.dart |
| Other | `native-dispatch` | lib/src/inspection/dart_adapter.dart |
| Other | `native-main-acquisition` | lib/src/inspection/dart_declarations.dart |
| Other | `observation-values` | lib/src/inspection/input_observation.dart |
| Other | `observation-ledger` | lib/src/inspection/observations.dart |
| Other | `schema-verification` | test/contracts/json_schema_test.dart |
| Other | `public-schema-verification` | test/contracts/public_contract_test.dart |
| Other | `module-boundary-authority` | test/module_structure_test.dart |
| Other | `receipt-owner` | contracts/run_tests.dart |

## Classification

Profile: `BEHAVIOR_CHANGE`
Obligations: `SOURCE_OF_TRUTH_SINGULARITY`, `TEMPORAL_SURFACE_CLOSURE`, `NEGATIVE_PROOF_AND_FIXTURE_QUARANTINE`, `WORK_BUDGET_CLOSURE`

## Decision Trace

| Decision ID | Independent failure family | Source decision | Contract location | Acceptance or evidence target |
| --- | --- | --- | --- | --- |
| `preserve-bounded-package-discovery` | bounded package discovery | design A-001; R-008, D-003/owner, D-003/state_data, D-003/temporal | Unit 2; Boundaries | `bounded-package-discovery` |
| `preserve-exact-observed-package-set` | exact observed package set | design A-002; R-001, D-003/order | Unit 2; Boundaries | `exact-observed-package-set` |
| `preserve-candidate-and-root-kinds` | candidate and root kinds | design A-003; R-001, D-004/owner | Unit 2; Boundaries | `candidate-and-root-kinds` |
| `preserve-native-package-names` | native package names | design A-004; R-003, D-004/recognition, D-004/state_data | Unit 3; Boundaries | `native-package-names` |
| `preserve-independent-current-corpus` | independent current corpus | design A-005; R-007, D-003/owner | Unit 2; Boundaries | `independent-current-corpus` |
| `preserve-physical-package-identity` | physical package identity | design A-006; R-008, D-004/dependency | Unit 3; Boundaries | `physical-package-identity` |
| `preserve-unique-package-membership` | unique package membership | design A-007; R-007, D-005/owner | Unit 4; Boundaries | `unique-package-membership` |
| `preserve-expected-owner-membership` | expected owner membership | design A-008; R-004, D-005/policy, D-005/source_of_truth | Unit 4; Boundaries | `expected-owner-membership` |
| `preserve-optional-singular-attribution` | optional singular attribution | design A-009; R-004, D-005/owner | Unit 4; Boundaries | `optional-singular-attribution` |
| `preserve-code-aware-declaration-presence` | code aware declaration presence | design A-010; R-005, D-004/owner, D-005/policy | Unit 5; Boundaries | `code-aware-declaration-presence` |
| `preserve-staged-route-grammar` | staged route grammar | design A-011; R-003, D-002/policy, D-006/recognition | Unit 7; Boundaries | `staged-route-grammar` |
| `preserve-coordinate-formats-and-tuples` | coordinate formats and tuples | design A-012; R-003, D-006/policy | Unit 7; Boundaries | `coordinate-formats-and-tuples` |
| `preserve-package-relative-placement` | package relative placement | design A-013; R-001, D-006/order | Unit 6; Boundaries | `package-relative-placement` |
| `preserve-placement-assignment-collisions` | placement assignment collisions | design A-014; R-003, D-006/policy | Unit 7; Boundaries | `placement-assignment-collisions` |
| `preserve-normal-special-placement-cardinality` | normal special placement cardinality | design A-015; R-001, D-007/policy | Unit 6; Boundaries | `normal-special-placement-cardinality` |
| `preserve-owner-leaf-formats` | owner leaf formats | design A-016; R-003, D-007/policy | Unit 8; Boundaries | `owner-leaf-formats` |
| `preserve-consistent-owner-leaf` | consistent owner leaf | design A-017; R-003, D-007/source_of_truth | Unit 8; Boundaries | `consistent-owner-leaf` |
| `preserve-singular-leaf-exceptions` | singular leaf exceptions | design A-018; R-003, D-007/policy | Unit 8; Boundaries | `singular-leaf-exceptions` |
| `preserve-shared-owner-leaf-partition` | shared owner leaf partition | design A-019; R-004, D-007/policy | Unit 8; Boundaries | `shared-owner-leaf-partition` |
| `preserve-unused-static-leaf-exceptions` | unused static leaf exceptions | design A-020; R-003, D-007/source_of_truth | Unit 8; Boundaries | `unused-static-leaf-exceptions` |
| `preserve-selected-node-occupancy` | selected node occupancy | design A-021; R-001, D-008/policy | Unit 1; Boundaries | `selected-node-occupancy` |
| `preserve-every-original-owns-occupancy` | every original owns occupancy | design A-022; R-009, D-002/source_of_truth, D-002/state_data, D-008/source_of_truth | Unit 9; Boundaries | `every-original-owns-occupancy` |
| `preserve-every-canonical-placement-occupancy` | every canonical placement occupancy | design A-023; R-009, D-008/order | Unit 9; Boundaries | `every-canonical-placement-occupancy` |
| `preserve-configured-forbidden-path-predicates` | configured forbidden path predicates | design A-024; R-011, D-002/recognition, D-009/recognition | Unit 11; Boundaries | `configured-forbidden-path-predicates` |
| `preserve-owner-independent-retired-paths` | owner independent retired paths | design A-025; R-011, D-009/policy | Unit 11; Boundaries | `owner-independent-retired-paths` |
| `preserve-conditional-exact-facade` | conditional exact facade | design A-026; R-001, D-009/policy | Unit 10; Boundaries | `conditional-exact-facade` |
| `preserve-realized-file-and-pure-owner-query` | realized file and pure owner query | design A-027; R-010, D-001/compatibility | Unit 6; Boundaries | `realized-file-and-pure-owner-query` |
| `preserve-realized-directories-and-pure-node-query` | realized directories and pure node query | design A-028; R-010, D-008/policy | Unit 9; Boundaries | `realized-directories-and-pure-node-query` |
| `preserve-complete-configured-structure` | complete configured structure | design A-029; R-001, R-011, D-012/negative_proof_fixture, D-012/order | Unit 11; Boundaries | `complete-configured-structure` |
| `preserve-required-exact-file-assertions` | required exact file assertions | design A-030; R-001, D-009/policy, D-007/policy | Unit 10; Boundaries | `required-exact-file-assertions` |
| `preserve-observation-conflicts-and-replay` | observation conflicts and replay | design A-031; R-008, R-016, D-010/state_data, D-010/temporal, D-010/owner, D-004/state_data | Unit 2; Boundaries | `observation-conflicts-and-replay` |
| `preserve-legacy-and-report-compatibility` | legacy and report compatibility | design A-032; R-002, R-006, R-007, R-013, R-014, D-001/owner, D-001/compatibility, D-001/dependency, D-002/state_data | Unit 1; Boundaries | `legacy-and-report-compatibility` |
| `preserve-shared-traversal-work-bound` | shared traversal work bound | design A-033; R-016, D-003/state_data, D-004/state_data | Unit 2; Boundaries | `shared-traversal-work-bound` |
| `preserve-shared-main-role-work-bound` | shared main role work bound | design A-033; R-016, D-003/state_data, D-004/state_data | Unit 3; Boundaries | `shared-main-role-work-bound` |
| `preserve-invocation-state-lifetimes` | invocation state lifetimes | design A-033; R-016, D-003/state_data, D-004/state_data | Unit 3; Boundaries | `invocation-state-lifetimes` |
| `preserve-product-behavior-authority` | product behavior authority | design A-034; I-001 | Unit 1; Boundaries | `product-behavior-authority` |
| `preserve-architecture-and-lifetime-authority` | architecture and lifetime authority | design A-035; I-002 | Unit 1; Boundaries | `architecture-and-lifetime-authority` |
| `preserve-normative-structure-semantics` | normative structure semantics | design A-036; I-003 | Unit 1; Boundaries | `normative-structure-semantics` |
| `preserve-optional-policy-schema` | optional policy schema | design A-037; I-004 | Unit 1; Boundaries | `optional-policy-schema` |
| `preserve-structural-acceptance-authority` | structural acceptance authority | design A-038; I-005 | Unit 1; Boundaries | `structural-acceptance-authority` |
| `preserve-filesystem-observation-authority` | filesystem observation authority | design A-039; I-006 | Unit 2; Boundaries | `filesystem-observation-authority` |
| `preserve-contract-receipt-integrity` | contract receipt integrity | design A-040; I-007 | Unit 1; Boundaries | `contract-receipt-integrity` |
| `preserve-compiler-neutral-fact-handoff` | compiler neutral fact handoff | design A-041; R-001, R-012, R-015, R-016, D-011/dependency, D-011/compatibility, D-011/order, D-012/order | Unit 7; Boundaries | `compiler-neutral-fact-handoff` |
| `preserve-plan-executable-transition` | plan executable transition | design A-042; I-008 | Unit 9; Boundaries | `plan-executable-transition` |
| `preserve-corpus-executable-transition` | corpus executable transition | design A-043; I-009 | Unit 2; Boundaries | `corpus-executable-transition` |
| `preserve-native-executable-transition` | native executable transition | design A-044; I-010 | Unit 5; Boundaries | `native-executable-transition` |
| `preserve-observation-executable-transition` | observation executable transition | design A-045; I-011 | Unit 2; Boundaries | `observation-executable-transition` |
| `preserve-terminal-executable-transition` | terminal executable transition | design A-046; I-012 | Unit 11; Boundaries | `terminal-executable-transition` |
| `preserve-dart-acquisition-guide` | dart acquisition guide | design A-047; I-013 | Unit 3; Boundaries | `dart-acquisition-guide` |
| `preserve-unit-decomposition` | An independently committable result is split into scaffolding or merged into a reliability/integration tail | accepted-vertical-units; user request; engineering-change-unit-criteria.md | Execution Units; In Scope | `complete-configured-structure` |
| `preserve-configured-vocabulary` | Project words/routes become built-in privilege or naming truth | R-003; D-002/D-006/D-007/D-009 | Bounded Recognition Scope; Units 3 and 6–11 | `coordinate-formats-and-tuples` |
| `preserve-existing-roles-and-access` | Structural eligibility grants permission or weakens completed declaration checks | R-005/R-007; D-004/D-005; Plan shared access evidence | Source of Truth; Units 3–5 | `code-aware-declaration-presence` |
| `preserve-closed-public-projection` | Public fields/version/metadata counts change without authority | R-006/R-010/R-014; D-001/D-011 | Compatibility; all units | `legacy-and-report-compatibility` |
| `preserve-future-integration-stop` | A later incompatible consumer silently changes selectors/conditions/diagnostics | R-012; D-011/D-012; H-001 | Order Constraints; Verification Gate future handoff | `compiler-neutral-fact-handoff` |
| `preserve-lossless-structural-coverage` | A configured predicate is dropped or only marked unavailable instead of supported positive/negative behavior | R-011/R-016; D-012; H-002 | Bounded Recognition Scope; Verification Gate stop disposition | `complete-configured-structure` |
| `preserve-cost-reentry` | Recurring traversal/retention cost is hidden or fixed through an unauthorized cache | D-003/D-004; H-003 | Work Budget And Cost Displacement; Verification Gate residual coordination | `shared-traversal-work-bound` |
| `preserve-native-reentry` | Unproved identity/host assumptions extend native or future-language claims | R-008/R-015; D-004/D-010/D-011; H-004 | Temporal Surface Closure; Out of Scope; Verification Gate stop disposition | `physical-package-identity` |
| `preserve-authorized-exclusions` | Unrequested language/AST/plugin/query/source-I/O work enters B | R-013; D-001/D-002/D-011; user request | Out of Scope | `compiler-neutral-fact-handoff` |
| `preserve-planning-stage` | Contract authoring is mistaken for implementation, integration or acceptance | R-002/R-016; user contract request; planning lifecycle | Out of Scope; Verification Gate lifecycle | `structural-acceptance-authority` |
| `preserve-derivative-authority` | A handwritten copy or broadened path grammar replaces the owning schema derivative | contracts/README.md:72; json_schema_test.dart:14; I-004 | Source of Truth; Compatibility | `optional-policy-schema` |
| `preserve-existing-version-authority` | New semantic parity marker duplicates unchanged response-version truth | contracts/README.md:62; existing public conformance owner | Source of Truth; Compatibility | `legacy-and-report-compatibility` |
| `preserve-module-verification-owner` | A feature-local scanner duplicates the existing graph/capability authority | architecture.md:3; module_structure_test.dart:15 | Owner; Bounded Recognition Scope; Verification Gate module directions | `compiler-neutral-fact-handoff` |
| `preserve-canonical-native-collections` | Central acquisition selection manually mirrors the native collection catalogue | AGENTS.md single source of truth; pub_policy_codec.dart:7; plan.dart:161; R-005/R-014; D-005 | Source of Truth; Unit 5 | `canonical-native-collection-selection` |

## Repository Evidence

- `contracts/README.md:23` / public policy route and `contracts/README.md:47` / assignment route: the current canonical authorities are `contracts/json/decision.md` and `contracts/assignment/design.md`; assignment links use `contracts/compatibility/decisions.md` -> the design and this contract consume/update these same canonical authorities for S-006/S-018/I-003/A-036 without changing their semantic obligations.
- `lib/src/inspection/inspection.dart:47` / Inspection.check: Plan loading, independent corpus acquisition, native admission, assignment, retirement, terminal assessment and final input replay already have one invocation owner -> extend this path, preserving its phase order.
- `lib/src/inspection/corpus.dart:19` / enumerateCorpus and `corpus.dart:199` / scope admission: current source traversal and per-scope prefix admission do not return structural prefix completeness -> fuse local dispatch/admission in the existing concrete traversal instead of adding a second walker.
- `lib/src/inspection/project_evidence.dart:10` / CanonicalCorpus and `project_evidence.dart:35` / ProjectRequest: source selection is distinct from actual compiler membership -> add qualified structural requests/facts without assigning contexts or enlarging C.
- `lib/src/plan/policy_loader.dart:255` / ownership normalization and `policy_loader.dart:1002` / path-array handling: redundant prefixes and repeated paths are removed -> capture original occupancy occurrences before both operations, leaving the classifier unchanged.
- `lib/src/plan/pub_policy_codec.dart:7` / pubDependencyCollections, `policy_schema.dart:193` / native binding admission, and `plan.dart:161` / selectedDependencies: the codec owns the native collection catalogue and schema/decoder consumers already iterate it, but central acquisition handwrites the same list -> Unit 5 makes that projection consume the canonical catalogue directly, preserving its section pointers and selection semantics with no parity inventory/test.
- `lib/src/plan/plan.dart:221` / requiredDeclarationPermission: required presence already has a pure Plan predicate -> compose exact-section and explicitly selected MAIN-union inputs with one decision primitive.
- `lib/src/plan/plan.dart:406` / shared file permission and `plan.dart:542` / classifyPlanPath: lexical ownership/public/access is centralized -> discovery, exact probes and placement cannot create grants or replace Plan ownership.
- `lib/src/plan/policy_loader.dart:487` / central declaration references and `policy_loader.dart:560` / bindings: existing explicit registration is the admitted logical authority -> discovery uses a selected projection, never a copied registry.
- `lib/src/inspection/dart_adapter.dart:47` / admit and `dart_declarations.dart:19` / acquireDeclarations: selected MAIN work precedes SDK preparation -> add factual roles to this transaction, so completed structural facts survive SDK faults.
- `lib/src/inspection/dart_declarations.dart:173` / target-demand acquisition and `dart_declarations.dart:289` / selected binding decode: actual target routes precede name memo reuse and selected roles share strict document decoding -> preserve fresh target/root/entry proof while sharing structural roles.
- `lib/src/inspection/assessment.dart:201` / projectEvidence and `assessment.dart:560` / required admission: raw conflicts gate terminal eligibility before coverage, while complete MAIN names govern required absence -> extend dependency qualification and retain independent negatives without native I/O in Assessment.
- `lib/src/inspection/observations.dart:413` / ObservedInputs and `observations.dart:475` / recheck: one ledger retains every original observation/hop and continues rechecking after failures -> expose affected original routes for non-project structural facts; add no parallel conflict index or cached replay.
- `lib/src/plan/policy_schema.dart:9` / closed root admission: only current optional external configuration is admitted -> opt-in structure requires simultaneous runtime/schema changes in both dialects; legacy policies stay valid.
- `contracts/README.md:54` / contract routes and `contracts/README.md:72` / path derivative: schema path grammar owns its generated Dart pattern and conformance checks its exact derivative -> preserve that existing grammar/derivative; structural selectors do not expand owns syntax.
- `contracts/README.md:62` / standalone versions projection and `test/contracts/public_contract_test.dart` / existing version conformance owner: the independently usable export schema has an explicitly owned version-shape projection -> leave version definitions unchanged, consume existing conformance, and add no structure-specific parity mirror.
- `test/contracts/json_schema_test.dart:14` / derivative check: the current schema owner compares generated bytes without writing -> conformance remains distinct from runtime structural behavior and bundle receipts.
- `test/module_structure_test.dart:15` / implementation graph policy: existing tests own closed implementation directions/capabilities -> keep this authority for new private libraries rather than add a feature-local import recognizer or copied module inventory.
- `docs/spec/architecture.md:3` / four modules and `docs/history/designs/2026-12-02-dependency-entries-and-declarations.md:268` / native/common seam: Plan is pure, native APIs remain concrete, and slot/actual identity/literal/compiler file differ -> common B facts cannot import Pub YAML/ASCII selector/analyzer assumptions; no speculative adapter runtime.
- `docs/planning/README.md:9` / lifecycle: directory membership is the active registry -> keep one dated active contract, with no manually maintained active-artifact link registry.
- `tool/ci/README.md:66` / process evidence and `.agents/rules/verification.md:9` / changed-owner selection: finite, native, captured, installed and OS routes have different evidence limits -> select actual changed-owner checks and never promote unexecuted routes to acceptance.

## Boundaries

Owner: Plan owns immutable configuration, stage-safe references, original pointers and pure predicates; Inspection owns C, discovery, qualified facts, assessment, completeness and the sole observation/replay lifecycle; concrete Dart owners own Pub/native package decoding and compiler handles; existing Report/CLI own public projection. Bootstrap has no structural responsibility. New private libraries may be factored only within these established directions.

In Scope: The accepted eleven vertical units implement D-001 through D-012. Each unit closes configuration, necessary acquisition/facts, pure assessment, diagnostics, relevant cancellation/conflict/replay behavior and direct owning evidence before its result is authoritative. Every unit changes only its feature-owned portions of I-001 through I-013 as applicable, in the same commit-sized transition: product/architecture/acceptance, normative policy, both-dialect schema, affected filesystem/native guidance, executable owners and final-per-slice contract receipt. Authorities describe delivered behavior progressively; the complete I transitions are mandatory at final completion. The accepted breakdown's functional boundaries remain intact; Unit 11 additionally consumes Units 9 and 10 for the design-mandated complete configured acceptance scenario, so its executable evidence cannot precede those producers. These acceptance prerequisites do not add features or change the convenient 1–11 sequence. Eleven units form one producer pipeline; splitting contracts would duplicate the same corpus/native/fact handoff and obscure discovery → membership/placement → occupancy dependencies. No separate infrastructure-only, documentation, final integration or reliability unit is introduced.

Out of Scope: No remote publish, release or installed/platform acceptance is claimed by this contract. If delivery or OS acceptance is claimed during execution, use the actual installed/lifecycle and executed-host routes already owned by the delivery/CI authorities; source, captured CLI and standalone evidence cannot substitute for those claims. Current authoring changes only this contract. Future execution excludes TypeScript implementation or acceptance, generic rule/plugin/adapter runtimes, a new command or observed-query mode, arbitrary regex/JSONPath/callback/AST recognizers, symbol/export-surface/import policies, automatic scope changes or policy migration, persistent caches, new I/O drivers and external publication. These are the authorized exclusions of R-013/D-001/D-002/D-011. Existing adapter: dart admission and module ownership stay; future language work supplies its own concrete codec, native roots/host evidence and any separately accepted descriptor migration.

Source of Truth: Existing binding registration supplies the selected admitted-set projection; it is neither discovery nor source-presence proof. Plan owns all actual file ownership through the existing minimized owns classifier, exact public/access rules and one required-presence decision. Every original owns occurrence is immutable obligation provenance, not a second ownership index. The concrete pure Pub codec owns pubDependencyCollections; central Plan.selectedDependencies acquisition must consume this catalogue directly, as native binding admission and decoding already do, rather than retain its handwritten full-collection list. This is concrete Pub capability truth, not a collection list in common structural facts. The concrete native transaction supplies one primary admitted-name index; distinct native-validation and selected raw-presence completeness reflect different predicates without copying name sets. C is the only source corpus. Actual compiler admission/candidates remain independently owned ProjectEvidence facts. ObservedInputs is the sole raw conflict/original replay ledger. Request masks and compact joins are invocation derivations, not durable registries. Schema shape and runtime semantic admission retain their distinct current roles; leave existing generated path and response-version projections unchanged and validated by their existing owners. No new property inventory, parity marker, ownership map or verification registry may duplicate these truths.

Compatibility: Optional structure configuration is additive in both dialects, with no default obligations, additional acquisition or findings for absent/empty configuration. Upgrade older binaries before opt-in because they reject unknown keys; there is one writer, no migration/compatibility flag and no dialect/JSON2 version bump. Future files, empty planned nodes and exact/prefix owns remain valid by default. validate, owner, node, subsystem, allows and declared export remain policy-only, without source stat or SDK work. Source/analyzed/edge counts exclude metadata/probe work. Use the closed existing diagnostic fields, deterministic sort/dedup and incomplete-before-negative status; structural known violations and unavailable proof occupy existing arrays. Preserve #1 required/override/placement, role reconciliation, path/root/name/entry and shared access semantics. No public package table, grant, context, persistent data format or installation layout is added. Keep all native working-copy, case/NFC and hardlink identity limits.

Order Constraints: All commands below are future implementation checks from the repository root. Prepare supported external SDK/dependencies and genuine fixtures before inspection, with the explicit prepared PUB_CACHE/fixture pins required by the guides. Do not turn skipped/unavailable routes into passes. Each unit must remain compilable and compatible with focused evidence before its behavior is authoritative; later units may not defer another unit's required evidence or authority update. Validate closed policy shapes/references/stage axes before acquisition. Freeze static source/discovery requests, then locally admit original boundaries as the single walk reaches them; no global upfront inventory pass. Acquire all selected native MAIN facets before SDK work. Build structure only after originals enter the sole raw-conflict gate. Discovery/native identity precede actual membership, placement, then occupancy/conditional/path assertions; always/has-current-owned-source cannot read later required/occupancy results. Independent owner-free path negatives do not wait for successful owner/compiler admission. Keep actual compiler assignment before extraction and terminal handle retirement before pure final assessment/replay. Producer edges are listed per unit; sequential 1–11 is valid but unlisted scheduling relations are not invented dependencies. Reconcile the proposed A selectors, conditions and diagnostic spellings before future dependent A/C implementation; no A artifact or approval is presumed now. Later disagreement reopens H-001 rather than silently redefining B.

Temporal Surface Closure: Plan is deeply immutable for its generation. Keep request-specific original boundary rights and separate source/discovery exclusions/failure/cancellation; a broader visit cannot heal a failed narrow request. Only source-admitted recognized regular files enter C. Finish/classify already-issued native observations; delivered cancellation issues no later optional native work, preserves independent completed evidence and does not suppress mandatory final replay. Keep typed parent/traversal absence, actual child endpoint/raw-route bracket, aliases and every original row/hop. Confirmed configured forbidden-link kind is a negative with unvisited-target uncertainty; record minimal no-target kind-only proof without fabricated content/target or public wire kinds. Current raw conflicts invalidate dependent facts before coverage, including facts with no project ID. Independent final replay performs fresh native observations after handle retirement, without rebuilding C or reusing cached results; late change makes the report incomplete while retaining independently known findings. atomic_snapshot remains false.

All-Or-Nothing Failure Boundary: Invalid policy publishes no Plan or structural acquisition. Native facts publish only their actually admitted facets and explicit validity/completion; a failed section/root cannot supply fabricated names, membership or absence, but independently completed facets survive. A unique claim requires qualified competing domains; known contradictory owners/roots/placements cannot choose a winner. Discovery grants no authority and cannot promote compiler assignment or heal sticky gaps. Report completeness is conjunctive over requested structural work, existing compiler coverage and final replay; incompleteness is not global deletion of known evidence. No structure action mutates user sources/policy, installs dependencies or invokes project code. Compiler handles keep the existing single awaited terminal-close/detachment behavior even under failure.

Negative Proof And Fixture Quarantine: Each admission extends the named existing owner family, not one test or new file per row. Distinct controls may share one coherent fixture; reuse its setup and do not reproduce the same invariant at every layer. Existing native, module, schema and transport checks retain their current guarantees. Temporary work/lifetime instrumentation and bounded document comparisons create no permanent proof artifact. Exact new private hooks and fixture names remain implementation choices inside the existing owners, subject to the same marginal-value gate. Independently construct actual temporary package trees and finite expected paths/owners/placements/pointers; never generate expectations through production traversal, rendering, minimization or completeness predicates. Every structural family needs positive and negative proof as well as an incomplete control; unsupported/incomplete does not count as its transfer. Separate omitted-input completeness challenges from replay freshness. Include equal-count wrong sets, wrong owner/root/placement, original duplicate occurrences, invalid native kinds, wrong public entry, hidden scope and retained negatives. All invalid values, fault substitutions and temporary instrumentation stay in test inputs or isolated current seams; no fixture names/tokens/paths become defaults, recognizers or production privilege. Pure facts do not prove native acquisition, real compiler, captured/installed process or unexecuted platform behavior.

Bounded Recognition Scope: Use only finite union/conjunction selectors and closed stage-specific forms from D-002: acquisition has static bounds/exclusions/native shapes; native demands have actual/expected roots, binding refs and factual roles; membership has C/path/kind, admitted package/root/name and Plan owner; placement has declared catalogue coordinates plus prior package/file/owner facts; terminal assertions consume preceding qualified facts. Conditions are always and three-valued has-current-owned-source over fixed C/owner membership. Templates use literal/whole optional segments and, only after acquisition, package.name for placement/required/special paths. Name formats have configured first/rest classes, optional nonempty segmented separators and independent forbidden values. Finite allowed coordinate tuples, exact/prefix/basename-contains/suffix predicates and exact or current Dart Unicode-lowercase comparison suffice; comparison never changes native identity. No arbitrary globs beyond existing owns grammar or general analyzer/DSL is authorized. If a required predicate is unrepresentable, or only unknown replaces its negative, H-002 returns the precise predicate/counterexample to the lead and stops affected work before acceptance.

Work Budget And Cost Displacement: At construction/import/reset, derive immutable Plan policy/provenance once per generation and freeze static finite requests; no stat/decoding/source scan is moved into Plan or caller mutation. At acquisition/update, reuse fixed C and one streaming locally admitted traversal over the union of actually required logical source/discovery/admission directories, with one current shareable traversal/admission inventory per visit; no per-rule rewalk, separate repeated prefix pass or retained cross-phase inventory cache. Preserve independent masks and every mandatory actual child/endpoint/absence/alias/source:path acquisition; this is not a universal one-I/O bound. Per requesting project/logical selected MAIN, one strict read/decode supplies combined selected roles; structural MAIN demand does not auto-select companions. The existing project-local target-name memo follows every fresh target route and never crosses projects. At replay, each actual original row and old hop is freshly reobserved even after earlier failure; this permitted whole-ledger pass is mandatory, never a cache hit or second corpus construction. At freeze/publication, permit the existing bounded whole-corpus/evidence reconciliation and immutable compact projections; no new native scan/MAIN decode or second mutable authority. At query/read, all policy-only queries remain pure and Assessment consumes admitted compact facts; no deferred inventory/decoding/permission acquisition. At cleanup/rollback, release current entries when the recursive visit ends, raw bytes/YAML before each native yield, masks/target memos at acquisition end, facts after assessment/report, and observations after replay/report; retain the existing one-close compiler retirement. No hidden scan/parse may be shifted to publication, query, failure cleanup or retirement. No persistent install/reset state is introduced: package installation is unchanged, and every next invocation reacquires its own observations. Measure actual attempted/completed work separately from proof reads and cancelled work. H-003 requires measured architecture re-entry for material recurring traversal/retention cost; do not add an unproved cache or latency/heap target. H-004 stops claims requiring new native identity/host guarantees.

## Execution Units

### [ ] Unit 1: Enable truthful opt-in node occupancy

Owner: Plan policy admission and Inspection node-occupancy assessment
Boundary: Introduce only the minimal selected-node mode and source-domain completeness required for this result; existing queries and JSON projection stay compatible.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Add immutable optional configuration in both dialects, qualify actual source work and assess current owned-source witnesses through the existing check/Report path. Carry only this feature's policy/schema/product/architecture/acceptance transitions and receipt amendments with the result; later structural forms are introduced by their owning units.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `selected-node-occupancy` | An opt-in node has an A-owned current source, only data/B sources, no sources, or unfinished selected coverage. | Check selected node occupancy and project through Assessment and Report. | A valid A witness passes; a complete empty/data-only/B-only node violates occupancy; unfinished absence stays unknown. | No mode keeps future files and empty planned nodes valid; full-domain claims need actual scope coverage; independent occupied nodes keep their witnesses. |
| `legacy-and-report-compatibility` | Both legacy dialects omit/empty structure, or select it with mixed structural negatives and unknowns. | Load/query/check and project captured CLI results. | Absent/empty structure adds no work/findings; JSON2 payload, counts, deterministic diagnostic projection and incomplete-before-negative exit precedence remain; selected structure affects only demanded checks. | Plan containers are deeply immutable; discovery grants no ownership/public/context; native structural facts survive SDK failure while full check remains incomplete. Older binaries require upgrade before opt-in, with no migration/alternate writer. |
| `product-behavior-authority` | The product requirements currently describe planned ownership and existing check behavior. | Update the feature-owned requirements with each delivered vertical slice. | The product authority describes opt-in realized structure, selected/full domains, actual membership, all occupancy dimensions, required/facade/path behavior and unchanged pure queries as they become available. | Do not publish later-unit behavior as implemented; keep future A reconciliation explicit; final coverage includes all I-001 transitions. |
| `architecture-and-lifetime-authority` | The architecture names four owners but no structural demand pipeline. | Update applicable architecture sections with their executable owner changes. | The architecture records original provenance, fused local admission, sole C, concrete MAIN reuse, pure assessment, conflict dependencies, invocation lifetimes and separately accounted native proof. | No new catch-all owner, I/O driver, second registry/corpus or permanent cache; update progressively, with all I-002 transitions by final completion. |
| `normative-structure-semantics` | The normative decision contract defines existing registry/declaration and JSON2 behavior. | Extend its closed configuration and result semantics alongside each feature. | The authority specifies finite predicates, original pointers, exact cardinality, relevant completeness, conditional presence, diagnostic attribution/precedence and unchanged JSON2 meaning. | Preserve all existing declaration permissions and per-section semantics; include every I-003 transition by completion; future consumer reconciliation cannot silently change B semantics. |
| `optional-policy-schema` | Both current dialects reject unknown structure configuration and retain existing exact/prefix path grammar. | Extend the canonical policy schema and runtime closed-shape admission with each feature. | Both dialects admit only the bounded optional feature shape and preserve old valid policies and existing path/response schemas. | Runtime owns semantic references/stage admission; schema owns coarse shape; no copied inventory becomes semantic authority; original first-pointer precedence remains. |
| `structural-acceptance-authority` | Acceptance separates finite, compiler, process and installed/platform evidence but lacks these structural families. | Extend acceptance with each feature's independent oracles. | Acceptance carries all A-001 through A-047 families, independent completeness/freshness and configured positive/negative/incomplete routes by completion. | Finite algebra, actual native trees, real Dart, captured CLI, standalone/installed and actually executed OS evidence remain distinct; unexecuted or unavailable routes do not pass. |
| `contract-receipt-integrity` | A vertical slice changes normative bundle text/schema or accepted fixtures. | Refresh the existing receipt after that slice's authoritative bundle bytes and inventory are final. | The receipt covers actual final bundle files and hashes with existing version metadata/revision rules. | Refresh again after any later normative edit; receipt proves byte/inventory integrity only and cannot certify behavioral, native or schema-semantic correctness. |

Depends On: None

### [ ] Unit 2: Discover packages within admitted bounds

Owner: Inspection corpus traversal, observation ledger and pure request/evidence values
Boundary: Fuse current source traversal and original prefix admission with independently qualified package-search purposes; no alternate walker or cross-phase cache.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Freeze static requests and serve shareable source/discovery/pending-prefix purposes from each current directory inventory while retaining actual child/route/absence proof. Compare exact registry projection and observed sets, validate candidate/root kinds, publish qualified completion and preserve kind-only refusal/raw-conflict/replay behavior through check. Update the affected filesystem, normative and executable-owner authorities with this transition.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `bounded-package-discovery` | A bounded search contains included, excluded and unreadable subtrees. | Check the configured discovery profile. | Only included candidates are observed; each original boundary has truthful completion, and delivered cancellation starts no later visit. | Exclusions and gaps stay qualified per request; a found independent invalid package survives unfinished search. |
| `exact-observed-package-set` | The selected registry projection is {root,a}; native observed MAINs are {root,b}. | Compare qualified observed and admitted sets during check. | Report missing a and unexpected b independently; equal cardinality cannot cancel differences. | Incomplete relevant search withholds absence/equality but retains observed unexpected b; no second admitted registry. |
| `candidate-and-root-kinds` | MAINs have directory, regular-file, absent and linked configured sibling roots, including an unregistered MAIN. | Discover candidates and validate observed root kinds. | Any configured sibling entry can establish candidate presence; only the required real directory is valid. Expected missing roots and confirmed forbidden links yield negatives. | A linked MAIN excluded by the profile stays a set mismatch; hidden link targets remain unknown, without readLink/target reads or new public wire kinds. |
| `independent-current-corpus` | Explicit source and discovery domains overlap or disagree; generated sources, data files and compiler-excluded sources exist. | Acquire C and structural coverage through the fused traversal. | Only admitted ordinary source scope adds recognized regular files to C; compiler filters do not remove current files, metadata search cannot enlarge C. | Whole-root demands across scope gaps or unaligned exclusions stay incomplete; data and forbidden links never fill source occupancy. |
| `observation-conflicts-and-replay` | Actual input rows include discovery-only conflicts with no project ID, forbidden kinds, absences, aliases, delivered cancellation and late mutations. | Admit structural facts through the sole ledger, retire compiler handles and independently replay every original row/hop. | Raw conflicts downgrade their dependent claims before coverage; late changes make the report incomplete, preserve independent findings and do not skip later original replay after an earlier failure. | Coverage comes from actual finished work, not unknown-array emptiness; cancellation stops new optional work but not final ledger replay; atomic_snapshot remains false. |
| `shared-traversal-work-bound` | One versus many B obligations use overlapping/disjoint bounds, shared source prefixes, exact-file scopes and opposing exclusions. | Acquire source/discovery facts with local boundary admission. | One current traversal/admission inventory serves each shareable logical directory visit, independently qualifying each purpose; added obligations do not rescan C or repeat shared prefix passes. | Actual child kind/raw-route/endpoint/absence and target proof remain separate mandatory work; broader success cannot heal a failed narrow boundary; cancellation counts only actual attempted/completed work. |
| `filesystem-observation-authority` | The filesystem guide describes current path/kind/alias/absence/replay boundaries. | Update its discovery/source request and structural probe sections with their owning changes. | The guide describes independent masks, local boundary admission, actual package identity, kind-only refusals, typed absence and every-original replay. | Retain hardlinks as distinct canonical paths, no native spelling repair, ordinary-working-copy limits and atomic_snapshot false; exact probes added later extend this same authority. |
| `corpus-executable-transition` | The existing corpus/evidence owners acquire sources before compiler admission. | Extend that actual path with independent discovery purposes and qualified completion. | The running corpus path emits source/discovery candidate/kind/completion facts from one locally admitted progression, preserving sole C and separate compiler admission. | No alternate traversal facade or retained directory cache; source/discovery exclusions and pending prefix rights stay separate. |
| `observation-executable-transition` | New structural refusals and non-project raw observations enter input_observation.dart and observations.dart. | Use the existing sole ledger for conflicts and independent fresh replay. | The actual owner records minimal kind-only raw-route refusal and exposes affected original routes, with no fabricated target/content or second mutable index. | Every acquired row/hop replays after prior failures; original alias permission and native replay behavior remain. |

Depends On:

- Unit 1 — produces: opt-in structure configuration and qualified source coverage; consumed as: the existing check activation and source-domain completeness for bounded discovery.

### [ ] Unit 3: Admit actual package identities through native MAIN acquisition

Owner: Concrete Dart package/declaration acquisition and its pure evidence projection
Boundary: Extend the current pre-SDK transaction; factual MAIN demand remains separate from declaration permission and compiler admission.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Join registered, discovered-only and expected MAIN demands with existing selected name/collection reads. Publish native name/root/MAIN identity, validity and namespace checks while retaining per-project logical-document decode sharing, mandatory target-route proofs, parse-state release and findings through SDK failure. Update identity-related native and common authority sections.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `native-package-names` | Actual selected MAINs contain valid maps, malformed YAML, invalid/missing names, configured forbidden names or duplicate names. | Acquire strict native name facts and evaluate the configured namespace. | Distinct valid names pass; document/name/format/forbidden/duplicate faults remain distinct structural negatives. | Unreadable or changed input supplies no name or uniqueness proof; a manifest profile may allow a_ and a__b independently of route profiles. |
| `physical-package-identity` | Logical references include compatible aliases, two claims on one canonical package, equal bytes in different roots and hardlinked MAINs. | Admit actual root/MAIN identities under existing native path rules. | Compatible references share factual identity without merging permissions; distinct claims on one physical package fail uniqueness; distinct canonical roots remain distinct. | Conflicting aliases or unavailable identity withhold dependent proof; portable/NFC rewriting cannot repair native identity; all original routes survive. |
| `shared-main-role-work-bound` | One requesting project/logical MAIN serves selected name/collection roles and actual source:path targets; other projects/aliases may demand the same content. | Acquire all selected MAIN facets before SDK preparation. | One strict selected-document read/decode supplies combined roles; added roles add no role decode; independent target/root/entry/alias routes are freshly acquired before project-local target-name memo reuse. | Discovered-only demands add no rules/registration; structural main-only demands add no companion; no cross-project content memo; SDK failure retains completed independent facets. |
| `invocation-state-lifetimes` | Acquisition crosses recursive visits, native yields, assessment, publication, final replay and terminal cleanup. | Publish compact immutable facts and retire transient state at its owning boundary. | Decoded entries end with their visit; raw bytes/YAML end before every native yield; masks/target memos end with acquisition; compact facts last through assessment and originals through replay/report only. | No cross-phase directory cache, persistent snapshot or additional scan is displaced into freeze, query or cleanup; compiler handles preserve one terminal close/detachment. |
| `dart-acquisition-guide` | The native guide describes pre-SDK work selected by existing declaration bindings. | Extend its factual-demand documentation in the identity and declaration-presence slices. | The guide describes opt-in package/name demands and selected MAIN-only aggregate presence without expanding permissions, compiler admission or companion selection. | Keep native alias proof, independent replay, section-specific semantics and parse-state lifetimes; union documentation is delivered with Unit 5 behavior. |

Depends On:

- Unit 2 — produces: qualified candidate/expected roots, original native observations and completeness; consumed as: factual MAIN demands and discovery membership prerequisites.

### [ ] Unit 4: Validate factual package file and owner membership

Owner: Inspection pure membership/attribution assessment over Plan and admitted native facts
Boundary: Use C and actual source-root identities; contains-owner and optional singular attribution are distinct from static roles and compiler membership.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Build qualified package/file/Plan-owner relations without longest-prefix guessing or removing ambiguous files from C. Enforce expected-owner code presence, explicitly selected singular attribution and ordered root non-role exemptions. Expose invocation-owned compiler-neutral identity/root/membership facts for later placement and the proposed future A/C handoff, without adding a language framework.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `unique-package-membership` | Current files lie in disjoint, overlapping or incompletely proved source roots. | Join admitted roots with C and Plan ownership. | Each selected file has one proved applicable package/root relation; two applicable relations are ambiguous, with no longest-prefix winner. | An unknown competing root prevents singular proof; explicit project partitions may disambiguate; C and compiler candidates stay unchanged. |
| `expected-owner-membership` | A selected package declares owner A but contains A+B, only B, no sources or an unfinished selected subtree. | Evaluate actual contains-owner assertions. | Only a current uniquely A-owned source in that root proves A membership; a complete B-only or empty root fails. | Many owners are generally valid; a positive A witness may prove contains despite unrelated gaps, without proving singular attribution. |
| `optional-singular-attribution` | A profile optionally requests singular attribution, with empty, unowned, A-only, A+B and explicitly exempt root packages. | Attribute selected packages after actual membership. | Reject known nonsingular members first; complete empty is unmapped; then an explicit non-role exemption applies; otherwise exactly one distinct owner is required. | The exemption waives neither contains-owner nor existing static roles; unfinished membership cannot skip prerequisites; many-owner mode remains valid. |

Depends On:

- Unit 3 — produces: admitted actual package identities, roots, names and fact completeness; consumed as: the unique root relation and actual owner-membership prerequisites.

### [ ] Unit 5: Compose declarations with actual owner code presence

Owner: Plan required-presence predicate, concrete native section facets and Inspection declaration joins
Boundary: Reuse existing central placement and permission decisions; add only separately selected structural membership/aggregate obligations.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Condition configured declaration presence and allowed-root attribution on actual owner membership. Make central full-collection acquisition selection read the existing canonical Pub codec catalogue directly, removing its handwritten collection mirror without changing active selection, original pointers or companion semantics. Factor the single Plan required-presence primitive, feed the existing primary name index with explicit source-shape completeness and support the selected three-MAIN-section union without selecting a companion or weakening per-section rules. Deliver the aggregate-presence part of the native guide and normative contract here.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `code-aware-declaration-presence` | Actual owner membership and selected MAIN sections vary independently from static roles, allowed bindings and companion content. | Compose structural declaration attribution and conditional required presence with the existing Plan primitive. | Actual eligible roots and required names satisfy selected obligations; wrong-owner roots fail. Explicit MAIN union accepts dependencies/dev_dependencies/dependency_overrides and never a companion. | Preserve exact per-section required/override/role/path/access rules. A known nonmap is empty only for selected raw-presence semantics; unfinished maps cannot prove absence; both facets share the primary name index. |
| `native-executable-transition` | Registered/discovered-only MAIN demands and declaration roles use the concrete Dart pre-SDK path. | Acquire actual selected structural/name/section facets through the existing native transaction. | Actual native acquisition publishes demanded facts before SDK work, shares selected MAIN decoding and retains independent path/alias/companion/per-section semantics. | No standalone structural YAML reader, extra permission selection or cross-project memo; completed facts survive later SDK faults. |
| `canonical-native-collection-selection` | The Pub codec owns the collection catalogue; central acquisition currently handwrites the same full list. | Form the central declaration acquisition projection in Plan. | The projection directly consumes the canonical native catalogue and preserves current section selection and original pointers, without a second collection inventory. | Keep Pub capability specifics concrete; no new semantic parity marker, copied list or permanent source recognizer. Existing section/companion behavior remains unchanged. |

Depends On:

- Unit 4 — produces: qualified package/owner membership and source-presence conditions; consumed as: actual-root eligibility and conditional declaration obligations.

### [ ] Unit 6: Resolve literal normal and special file placements

Owner: Plan literal placement catalogue and Inspection current-file matching
Boundary: Introduce literal package-relative routes with explicit exact-parent/subtree semantics and exact special paths; no template grammar is required yet.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Validate literal references and addresses, render through existing portable paths and require exactly one placement for every selected current uniquely owned/package-member file. Subtract declared exact special paths from normal selection while keeping special cardinality and pure owner queries intact. Integrate placement diagnostics, completeness and feature-owned schema/normative changes immediately.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `package-relative-placement` | Literal routes select exact parent directories or subtrees under actual package/source roots. | Match selected current files to configured placements. | Render relative to the selected root; a deeper file fails direct-parent mode and may pass an explicitly selected subtree mode. | Use the existing portable normalizer; escapes reject; unproved root/name affects only dependent matching. |
| `normal-special-placement-cardinality` | Normal files and configured exact special entry/facade rows share some directories. | Subtract the explicit special set from normal selection and resolve every selected current file. | Require exactly one normal or special row; zero/two matches fail, including two special rows for one facade. | A special remains uniquely owned and cannot fill ordinary occupancy; named special interpolation extends the same engine later; unavailable names retain independent normal findings. |
| `realized-file-and-pure-owner-query` | A lexical future path has an owner; current-file counterparts may be absent, nonregular, unowned or multiply placed. | Use check for realized predicates and the existing owner query for the same planned path. | Check requires actual physical/C/unique-owner/placement proof and reports relevant negatives/unknowns; owner returns the existing lexical answer without source stat. | Confirmed forbidden links are negative while their hidden targets remain unknown; no new source-reading query is added. |

Depends On:

- Unit 4 — produces: unique qualified package/source-root and Plan-owner membership; consumed as: literal placement eligibility and actual package-relative rendering.

### [ ] Unit 7: Extend placements with finite templates and coordinates

Owner: Plan stage-safe route grammar and Inspection native-name interpolation
Boundary: Extend the same working placement engine; names, shapes, roles, formats, tuples and forbidden values stay project data.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Admit finite required/optional/absent coordinate alternatives and whole-segment templates, including observed package.name in placement/required/special addresses. Reject backward/self-dependent selector axes before I/O and detect static or newly decidable effective-address collisions without another traversal. Extend literal/special controls and their normative/schema authorities.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `staged-route-grammar` | Policies contain finite route alternatives and selectors at acquisition, native, membership, placement and terminal stages. | Validate and publish Plan before any structural acquisition. | Admit required/optional/absent coordinate shapes and declared route permissions; reject unknown fields/refs and backward or self-dependent selections at original pointers. | Acquisition is static; native demands cannot depend on names/owners/placement; membership cannot use placement/occupancy/required results; placement cannot select its own result; no generic dependency evaluator. |
| `coordinate-formats-and-tuples` | Projects choose different first/rest classes, segmented separators, forbidden values and allowed coordinate tuples. | Validate coordinates and render using qualified native names. | Selected a_b and allowed tuples pass; a_, a__b, invalid characters, forbidden values and disallowed tuples fail under the stricter segmented profile. | Distinct manifest profiles may accept underscores freely; unavailable package.name is unknown, never replaced by a selector guess; comparison modes do not rewrite identity. |
| `placement-assignment-collisions` | Repeated placements and different assignments may render equal effective addresses. | Validate static assignments and post-native interpolation collisions. | Reject identical declarations and equal same-owner/package effective addresses with original pointers; distinct addresses coexist. | Unavailable native name delays only dependent collisions; mere region intersection is judged on current files rather than globally forbidden. |
| `compiler-neutral-fact-handoff` | Qualified package facts describe one package with two owners and separate compiler candidates; later A/C consumers are not implemented here. | Expose immutable invocation facts and consume them through pure B assessment; reconcile future dependent A semantics before its implementation. | Identity/roots/native names, actual membership, placement and per-domain completion are reusable without rewalking, Pub/YAML/analyzer objects or fabricated roles/contexts. | Use only always and three-valued has-current-owned-source; exact presence remains an assertion. Stage axes/status/attribution are fixed; future A disagreement invokes H-001 before dependent work, without assuming A exists now. |

Depends On:

- Unit 6 — produces: working literal rendering, explicit special partition and placement cardinality; consumed as: the single engine extended by finite coordinate/name substitution.

### [ ] Unit 8: Enforce shared-location owner leaf partitions

Owner: Plan static placement-group and structural-exception predicates
Boundary: Group by package/source root, route and every non-leaf coordinate; static declaration usage is independent of current occupancy.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Validate leaf syntax and one coherent assignment per owner/group. Require null or an exact configured exception for a single owner and distinct nonempty leaves for several owners; report unused static leaf exceptions from complete declarations. Keep runtime path exemptions stateless and exact, and carry the result through existing policy/check diagnostics.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `owner-leaf-formats` | Selected routes identify a leaf coordinate with project format and forbidden values. | Validate owner leaf declarations before inspection. | Admit null or valid a_b where allowed; reject a_, a__b, other invalid or forbidden leaves at original pointers. | Source cancellation cannot defer a complete static invalidity or cause acquisition for invalid Plan. |
| `consistent-owner-leaf` | One owner declares null/leaf_a or leaf_a/leaf_b in one non-leaf coordinate group. | Validate the complete declaration group. | Exactly one consistent leaf assignment per owner/group is permitted; conflicting assignments reject even when both directories are occupied. | Grouping uses package/source root, route and all non-leaf coordinates; identical repeated placements retain their separate collision error. |
| `singular-leaf-exceptions` | One consistent owner occupies a declaration group with null or a concrete leaf. | Apply configured singular-owner sharing rules. | Null passes; a nonempty leaf passes only through its exact declared structural exception. | Runtime occupancy cannot waive this static rule; source gaps affect occupancy separately. |
| `shared-owner-leaf-partition` | Two owners share the same non-leaf group. | Validate their leaf partition. | Require distinct nonempty leaves; null or reused leaf rejects, while several owners per package remain valid. | Files still use unique Plan owns; static declaration validity and runtime fullness are independent. |
| `unused-static-leaf-exceptions` | A configured leaf exception is used in a consistent singular group, only shared/conflicting groups, or nowhere. | Evaluate exception usage from complete Plan declarations. | Only the consistent singular declaration consumes its exact exception; every remaining configured static exception is unused. | Current source emptiness and delivered cancellation do not alter usage; runtime forbidden-path exemptions gain no usage requirement. |

Depends On:

- Unit 7 — produces: validated route/coordinate catalogue and rendered placement declarations; consumed as: complete non-leaf groups, owner assignments and exact structural exceptions.

### [ ] Unit 9: Preserve and check every path and placement occupancy obligation

Owner: Plan original owns provenance and Inspection occupancy assessment
Boundary: Capture every original occurrence before existing dedup/minimization; ownership still uses the existing minimized classifier.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Retain normalized original paths with all original pointers, including repeated values, and assess selected original-path and concrete-placement obligations independently from node occupancy. Require witnesses uniquely resolved to the appropriate domain/placement and preserve pure planned node queries. Extend the existing Plan/Inspection authorities without a parallel owner index.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `every-original-owns-occupancy` | Original owns includes [a/,a/b/] and repeated a/b/ occurrences. | Retain normalized original occurrences before Set/dedup/minimization and evaluate each selected obligation. | Each occurrence has its original pointer and own qualifying witness; only a/x.dart leaves every empty b occurrence violated. | Minimized query ownership is unchanged; unreadable b withholds only dependent absence; provenance is not a second ownership classifier. |
| `every-canonical-placement-occupancy` | A node/path is occupied but one of its selected canonical placements is empty. | Evaluate occupancy by uniquely resolved placement identity. | Every selected placement needs its own current source; facade-only, another placement or a deeper direct-mode file cannot fill the empty slot. | Unavailable membership or competing placement prevents uniqueness/emptiness proof; original node/path obligations remain separate. |
| `realized-directories-and-pure-node-query` | A planned node emits several placements, only one of which contains qualifying sources. | Check each selected realized placement and query the existing node catalogue. | The empty placement fails independently; node remains the same complete planned catalogue, including unknown-ID behavior, without source I/O. | Failed selected coverage leaves absence unknown; no first-occupied shortcut or hidden query inspection. |
| `plan-executable-transition` | The concrete Plan owner must publish the accumulated structural policy, including original path occurrences. | Load real policies through policy_definition/policy_schema/policy_loader/plan and use returned public predicates. | Actual executable admission/freezing preserves all required provenance, bounded grammar and the single required-presence primitive without changing minimized ownership. | Coherent private factoring remains free inside Plan; no second ownership/name registry; original pointers and caller immutability are observed, not private names. |

Depends On:

- Unit 8 — produces: validated complete placement groups and special/ordinary partition; consumed as: the canonical placement catalogue whose individual fullness is checked.

### [ ] Unit 10: Check exact required files and conditional public entries

Owner: Plan exact-file obligations, existing native safe probes/ledger and Inspection terminal assertions
Boundary: Conditions consume fixed prior source membership; probes may not add C, permission or compiler context.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Render exact required paths, including extensionless entries, and evaluate selected kind/owner/current-corpus/exact-public assertions through existing safe route observations and replay. Apply always or three-valued has-current-owned-source to configured facade presence, keeping public/AST strengthening separately opt-in or excluded. Include required-probe/native guide and normative transitions with this behavior.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `conditional-exact-facade` | A selected owner has current source, complete empty membership, or unfinished source selection; its exact configured facade may be absent or scope-hidden. | Evaluate three-valued has-current-owned-source and the selected exact current-corpus requirement. | A positive source activates the facade; complete empty is inapplicable; unknown activation stays unknown. An active confirmed absence violates. | The exact facade must be in C when configured; presence-only adds no AST/export/public requirement; required probes cannot feed activation or C. |
| `required-exact-file-assertions` | Configured exact files, including extensionless ones, have optional kind/owner/C/exact-public assertions and exact path exemptions. | Probe only authorized exact routes and assess selected assertions. | A regular exact owned/public file passes; confirmed absence, wrong kind, foreign owner or nonpublic membership fails the corresponding assertion; near-name paths gain no exemption. | Unknown route/read is distinct from absent; probes add no C/ownership/grants; existing exact public membership is authoritative; runtime exemptions have no usage state. |

Depends On:

- Unit 5 — produces: shared required-presence decision and qualified actual-source condition semantics; consumed as: conditional absence/presence evaluation without a second rule engine.
- Unit 7 — produces: validated finite package-relative/name-rendered exact addresses; consumed as: required and special entry address resolution without new acquisition masks.

### [ ] Unit 11: Reject configured prohibited current paths

Owner: Plan finite path predicates and Inspection source/MAIN terminal assessment
Boundary: Apply configurable prefix/immediate/basename/suffix predicates and exact exemptions, including owner-independent retired paths.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Assess actual selected current sources and discovered/selected MAIN paths with configured comparison modes and owner filters. Preserve known owner-independent path violations through attribution/compiler gaps, while keeping clean-domain claims qualified. Complete this feature's normative updates and exercise the accumulated configured pipeline; previously delivered integration and reliability remain owned by their original units.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `configured-forbidden-path-predicates` | Projects configure container prefixes, immediate tokens, descendant basename tokens, suffixes, comparison modes and exact exemptions. | Evaluate selected current path predicates. | Immediate and nested predicates have distinct configured meaning; owner/path filters and exact subtraction are honored. | P/other/blocked/plain.dart is outside an immediate-token rule; P/blocked/plain.dart and matching descendant basenames violate their selected rules; no built-in vocabulary. |
| `owner-independent-retired-paths` | A configured retired prefix contains current owned/unowned sources or discovered/selected MAINs. | Assess owner-independent prohibited current paths before owner-dependent admission. | Every observed matching source/MAIN violates; replacement and similar retired_extra controls remain allowed. | Unknown unvisited subtrees cannot prove clean; independent compiler or attribution failures cannot erase an observed path violation. |
| `complete-configured-structure` | An independent complete configured project covers all structural families, scope/registry bounds, route variants, leaves and conditional files. | Check the project and independently mutate each required failure family. | The complete positive passes its demanded structural checks; each negative yields its exact attributed finding; genuine unavailable proof remains incomplete and never substitutes for the negative. | Use existing exact/prefix owns only; quarantine invalid values/fault seams; completeness and replay freshness have independent oracles; no compiler/platform claims from finite fixtures. |
| `terminal-executable-transition` | The accumulated structure pipeline has both independent violations and unavailable demands. | Evaluate through InspectionAssessment and project the existing Inspection Report before final independent replay. | The executing terminal owner assesses every selected family, preserves attribution/counts/precedence and conjunctively requires structural, compiler and replay completeness. | Assessment adds no native I/O or compiler reassignment; retain known negatives under unrelated SDK/cancellation/conflict faults; queries remain pure. |

Depends On:

- Unit 4 — produces: actual source/MAIN identity and owner membership with separate compiler facts; consumed as: selected and owner-independent observed-path domains.
- Unit 7 — produces: finite validated selector/template/comparison vocabulary; consumed as: configured path predicates and exact exemptions without arbitrary recognition.
- Unit 9 — produces: original-path and canonical-placement occupancy over validated leaf groups; consumed as: the complete configured structural scenario required by this unit's final pipeline acceptance.
- Unit 10 — produces: exact required files and conditional facade/public-entry behavior; consumed as: the complete configured structural scenario required by this unit's final pipeline acceptance.


## Verification Matrix

| Evidence key | Covers | Evidence class | Evidence surface | Pre-implementation witness | Pass signal | Evidence constraints and rejected proxy | Adversarial false-positive case and kill signal | Durable impact | Artifact target | Admission |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `verify-bounded-package-discovery` | `bounded-package-discovery` | `TEST` | Inspection corpus/discovery through actual temporary native trees in test/inspection_test.dart | No bounded structural discovery exists; an unregistered included MAIN has no structural result. | Included/excluded controls plus an invalid root and a refused/unreadable subtree distinguish complete, negative and incomplete results; compare exact independently planted paths. | Registered-only iteration or an empty unknown array cannot establish exhaustive discovery. Require actual original pointers, logical path/project where applicable and null file/root ranges; unknown cannot certify a negative. | Hide an included subtree or continue a visit after delivered cancellation; the independently expected candidate/completion or attempt trace must disagree. | `EXTEND_COVERAGE` | test/inspection_test.dart | `protect-bounded-package-discovery` |
| `verify-exact-observed-package-set` | `exact-observed-package-set` | `TEST` | Inspection exact-set assessment in test/inspection_test.dart | The current explicit registry neither discovers b nor proves a missing from an exhaustive domain. | Equal sets pass; equal-count different-path sets emit both original-bound findings; an unreadable branch makes only unsupported absence unknown. | Counts, registered-file reads and a copied expected registry are insufficient. Require actual original pointers, logical path/project where applicable and null file/root ranges; unknown cannot certify a negative. | Replace set equality with count equality or omit b; exact expected missing/extra path diagnostics must fail. | `EXTEND_COVERAGE` | test/inspection_test.dart | `protect-exact-observed-package-set` |
| `verify-candidate-and-root-kinds` | `candidate-and-root-kinds` | `TEST` | Actual native corpus/refusal cases in test/inspection_test.dart and test/observations_test.dart | No structural candidate/root-kind distinction or kind-only forbidden-link observation is available. | Run actual native kinds, both child sort orders and an expected MAIN without a root; assert root-kind findings and hidden-domain uncertainty separately. | A parent listing alone cannot prove the child's endpoint, absence or usable source directory. Require actual original pointers, logical path/project where applicable and null file/root ranges; unknown cannot certify a negative. | Drop MAIN plus file/link root as a noncandidate or follow its link; the expected violation or target-read prohibition must fail. | `EXTEND_COVERAGE` | Existing Inspection/native observation scenario families | `protect-candidate-and-root-kinds` |
| `verify-native-package-names` | `native-package-names` | `TEST` | Concrete native acquisition through test/dart_declarations_test.dart | The existing declaration reader does not publish structural package name/namespace validity demands. | Use two physical packages, strict malformed/nonmap controls, independently selected vocabularies and unavailable MAINs; observe actual name/path/project findings. | Dependency selector spelling, equal content or analyzer keyword tables do not prove actual architectural names. Require actual original pointers, logical path/project where applicable and null file/root ranges; unknown cannot certify a negative. | Accept a configured forbidden name or merge duplicate names; the expected actual-MAIN finding must disappear and fail the case. | `EXTEND_COVERAGE` | test/dart_declarations_test.dart | `protect-native-package-names` |
| `verify-independent-current-corpus` | `independent-current-corpus` | `TEST` | Corpus acquisition in test/inspection_test.dart | The returned corpus has no qualified structural full-root coverage to distinguish omitted scope from empty roots. | Compare exact planted C with opposing exclusions, generated files, data-only roots and an out-of-scope full-root demand; preserve source-unowned negatives. | Compiler candidates, gitignore output and discovered manifests are not C. Require actual original pointers, logical path/project where applicable and null file/root ranges; unknown cannot certify a negative. | Union metadata files into C or treat an uncovered root as empty; exact C/counts and the expected coverage gap must fail. | `EXTEND_COVERAGE` | test/inspection_test.dart | `protect-independent-current-corpus` |
| `verify-physical-package-identity` | `physical-package-identity` | `TEST` | Native identity scenarios in test/dart_declarations_test.dart | Registered declaration roles exist, but no structural package identity uniqueness result joins discovered roots. | Use real aliases and supported hardlink controls, not only fabricated canonical strings; check logical binding permissions and canonical pairs separately. | Equal bytes, normalized strings or one alias read do not establish physical identity or permission equivalence. Require actual original pointers, logical path/project where applicable and null file/root ranges; unknown cannot certify a negative. | Count two aliases as two independent packages or merge equal bytes across roots; expected identity/permission results must fail. | `EXTEND_COVERAGE` | test/dart_declarations_test.dart | `protect-physical-package-identity` |
| `verify-unique-package-membership` | `unique-package-membership` | `TEST` | Pure membership assessment exercised by test/inspection_test.dart | No factual package-to-C membership relation currently exists. | Independently place files in disjoint and nested roots; compare exact membership and ambiguity, including one known and one unfinished competitor. | A lexical path prefix, context assignment or deepest root is not unique package membership. Require actual original pointers, logical path/project where applicable and null file/root ranges; unknown cannot certify a negative. | Choose the longest root or remove an ambiguous file from C; membership diagnostics and unchanged C must fail. | `EXTEND_COVERAGE` | test/inspection_test.dart | `protect-unique-package-membership` |
| `verify-expected-owner-membership` | `expected-owner-membership` | `TEST` | Inspection actual membership in test/inspection_test.dart | Static manifest roles can be checked, but actual code presence is not assessed. | Use actual C files owned by A/B and move A's file to another package; exact root/owner findings distinguish positive, absent and unknown. | A registered owner role or A code in another package cannot satisfy contains-owner. Require actual original pointers, logical path/project where applicable and null file/root ranges; unknown cannot certify a negative. | Use the static role or any package source as witness; B-only and moved-A cases must fail. | `EXTEND_COVERAGE` | test/inspection_test.dart | `protect-expected-owner-membership` |
| `verify-optional-singular-attribution` | `optional-singular-attribution` | `TEST` | Inspection attribution in test/inspection_test.dart | There is no optional factual singular attribution with ordered non-role exemption semantics. | A+B passes default mode, fails selected singular mode, and yields non-role only for an eligible exemption; empty/unowned exempt controls still fail. | First observed owner, exempt-root shortcut or static role cannot establish attribution. Require actual original pointers, logical path/project where applicable and null file/root ranges; unknown cannot certify a negative. | Apply exemption before empty/unowned validation or enforce singularity globally; expected ordered outcomes must fail. | `EXTEND_COVERAGE` | test/inspection_test.dart | `protect-optional-singular-attribution` |
| `verify-code-aware-declaration-presence` | `code-aware-declaration-presence` | `TEST` | Real MAIN and membership joins in test/dart_declarations_test.dart and test/inspection_test.dart | The current per-section required predicate has no actual-owner eligibility or separately selected three-section MAIN union. | Exercise each MAIN section alone, companion-only, complete missing, malformed section, unfinished mapping, wrong root and independent SDK failure; assert original obligation pointers and retained independent findings. | Registration, a copied name set, a companion name or any declaration in another root cannot satisfy this MAIN obligation. Require actual original pointers, logical path/project where applicable and null file/root ranges; unknown cannot certify a negative. | Let companion satisfy union, require only one complete section for absence or relax native invalid-section unknowns; exact section/union results must fail. | `EXTEND_COVERAGE` | Existing native declaration and Inspection join families | `protect-code-aware-declaration-presence` |
| `verify-staged-route-grammar` | `staged-route-grammar` | `TEST` | loadPlan admission in test/plan_test.dart | Current closed policy shape rejects structural routes entirely and has no stage-specific forms. | Use valid optional/no-coordinate routes plus missing/forbidden fields, undeclared owner route, name-gated demand and self-placement controls; invalid Plans issue no acquisition. | Successful rendering or a general expression engine is not stage-safe policy admission. Require actual original pointers, logical path/project where applicable and null file/root ranges; unknown cannot certify a negative. | Allow a name-dependent acquisition mask or self-selection; original-pointer rejection and no-acquisition controls must fail. | `EXTEND_COVERAGE` | test/plan_test.dart | `protect-staged-route-grammar` |
| `verify-coordinate-formats-and-tuples` | `coordinate-formats-and-tuples` | `TEST` | Plan grammar and Inspection interpolation in test/plan_test.dart and test/inspection_test.dart | No project-defined coordinate grammar/tuple admission exists. | Independently authored format tables with two vocabularies and missing native name distinguish static rejection and dependent unknown. | One hardcoded lower-snake regex or a manifest-name validator cannot prove configurable coordinate semantics. Require actual original pointers, logical path/project where applicable and null file/root ranges; unknown cannot certify a negative. | Share a permissive manifest profile with leaf/routes or ignore a forbidden tuple; exact expected rejection must fail. | `EXTEND_COVERAGE` | Existing Plan/Inspection placement families | `protect-coordinate-formats-and-tuples` |
| `verify-package-relative-placement` | `package-relative-placement` | `TEST` | Placement assessment in test/inspection_test.dart | Current check has no package-relative placement or explicit exact-directory cardinality predicate. | Use independently authored expected directories, source-root entry routes, deeper files and two physical package roots; later template cases extend this same family. | Prefix-only matching, repository-root rendering or expectations generated by production rendering are insufficient. Require actual original pointers, logical path/project where applicable and null file/root ranges; unknown cannot certify a negative. | Match src/area/deeper/a.dart to direct src/area or render at repository root; expected placement identity must fail. | `EXTEND_COVERAGE` | test/inspection_test.dart | `protect-package-relative-placement` |
| `verify-placement-assignment-collisions` | `placement-assignment-collisions` | `TEST` | Plan and actual-name placement cases in test/plan_test.dart and test/inspection_test.dart | No structural assignments exist, so deduplication/collision semantics are unimplemented. | Duplicate rows, optional-absent versus fixed-tail equality, equal rendered tuples and nonintersecting controls observe each rejection point. | Deduplicated sets or a global ban on intersecting future regions cannot prove the required collision semantics. Require actual original pointers, logical path/project where applicable and null file/root ranges; unknown cannot certify a negative. | Deduplicate repeated rows or ignore post-name equality; exact conflict pointers must fail. | `EXTEND_COVERAGE` | Existing Plan/Inspection placement families | `protect-placement-assignment-collisions` |
| `verify-normal-special-placement-cardinality` | `normal-special-placement-cardinality` | `TEST` | Inspection normal/special matching in test/inspection_test.dart | There is no placement cardinality or explicit special partition in check. | Use normal direct files, exact literal specials, overlapping special rows and normal zero/two matches; add observed-name special controls with templates. | A facade bypass, implicit filename heuristic or match deduplication cannot establish exactly one row. Require actual original pointers, logical path/project where applicable and null file/root ranges; unknown cannot certify a negative. | Skip a special from cardinality or count it as ordinary occupancy; expected ambiguous/empty findings must fail. | `EXTEND_COVERAGE` | test/inspection_test.dart | `protect-normal-special-placement-cardinality` |
| `verify-owner-leaf-formats` | `owner-leaf-formats` | `TEST` | Leaf admission in test/plan_test.dart | The current policy has no configured owner-leaf syntax. | Use null, segmented format and two forbidden vocabularies; observe direct loadPlan rejection and no acquired native inputs. | Directory existence or the manifest-name grammar is not leaf validity. Require actual original pointers, logical path/project where applicable and null file/root ranges; unknown cannot certify a negative. | Accept an invalid leaf because files exist there; direct invalid-policy outcome must fail. | `EXTEND_COVERAGE` | test/plan_test.dart | `protect-owner-leaf-formats` |
| `verify-consistent-owner-leaf` | `consistent-owner-leaf` | `TEST` | Static sharing predicates in test/plan_test.dart | No grouped owner-leaf consistency rule exists. | Compare one coherent assignment with null-versus-leaf and two-leaf conflicts; vary coordinates to prove distinct groups remain independent. | Occupied paths, first-wins maps or globally grouping only by owner are insufficient. Require actual original pointers, logical path/project where applicable and null file/root ranges; unknown cannot certify a negative. | Overwrite the first leaf or merge distinct coordinate groups; exact expected conflict/group result must fail. | `EXTEND_COVERAGE` | test/plan_test.dart | `protect-consistent-owner-leaf` |
| `verify-singular-leaf-exceptions` | `singular-leaf-exceptions` | `TEST` | Plan singular sharing validation in test/plan_test.dart | No exact singular-owner leaf-exception predicate exists. | Use null, exact leaf_a exception and unlisted leaf_b, with occupied/unoccupied native controls irrelevant to static admission. | Any exception in the registry or a nonempty directory cannot authorize a different leaf. Require actual original pointers, logical path/project where applicable and null file/root ranges; unknown cannot certify a negative. | Treat exceptions as broad owner waivers; leaf_b must retain its original-pointer rejection. | `EXTEND_COVERAGE` | test/plan_test.dart | `protect-singular-leaf-exceptions` |
| `verify-shared-owner-leaf-partition` | `shared-owner-leaf-partition` | `TEST` | Plan shared-group validation in test/plan_test.dart | There is no shared placement partition rule. | A/leaf_b+B/leaf_a passes; A/null+B/leaf_a and repeated leaf_a fail; independently varied package/group controls stay distinct. | Package-level single ownership or merely nonempty individual leaf strings cannot prove the partition. Require actual original pointers, logical path/project where applicable and null file/root ranges; unknown cannot certify a negative. | Allow null/reused shared leaves or force one owner per package; exact group outcome must fail. | `EXTEND_COVERAGE` | test/plan_test.dart | `protect-shared-owner-leaf-partition` |
| `verify-unused-static-leaf-exceptions` | `unused-static-leaf-exceptions` | `TEST` | Static exception assessment in test/plan_test.dart | There is no declaration-based exception-usage assessment. | Run used, shared-only, conflicting and undeclared cases; a later cancelled check must retain the same static result. | Runtime occupancy, any appearance of the leaf token or an empty exception registry cannot prove correct usage. Require actual original pointers, logical path/project where applicable and null file/root ranges; unknown cannot certify a negative. | Mark shared-only exceptions used or require runtime path exemptions to be used; exact static outcomes must fail. | `EXTEND_COVERAGE` | test/plan_test.dart | `protect-unused-static-leaf-exceptions` |
| `verify-selected-node-occupancy` | `selected-node-occupancy` | `TEST` | Inspection.check node occupancy in test/inspection_test.dart | Current check allows empty planned nodes and has no selected realized occupancy requirement. | Use real trees with independent C/owner expectations, complete empty and unreadable/cancelled/scope-gap controls; inspect exact node pointer and completeness. | Directory or manifest existence and an empty finding list do not establish source occupancy. Require actual original pointers, logical path/project where applicable and null file/root ranges; unknown cannot certify a negative. | Use another owner's file or a data file as witness, or call an unfinished root empty; the expected violation/unknown must fail. | `EXTEND_COVERAGE` | test/inspection_test.dart | `protect-selected-node-occupancy` |
| `verify-every-original-owns-occupancy` | `every-original-owns-occupancy` | `TEST` | Plan publication and Inspection occupancy in test/plan_test.dart and test/inspection_test.dart | The loader currently deduplicates paths and minimizes same-owner prefixes, losing the required occurrences. | Independent a/x.dart plus optional a/b/y.dart controls distinguish node/a/b fullness; inspect every duplicate source pointer and unchanged lexical owner. | The minimized owns union, an occurrence count or an occupied node cannot prove each original obligation. Require actual original pointers, logical path/project where applicable and null file/root ranges; unknown cannot certify a negative. | Drop the redundant b or collapse duplicate pointers; exact per-occurrence expected diagnostics must fail. | `EXTEND_COVERAGE` | Existing Plan provenance and Inspection occupancy families | `protect-every-original-owns-occupancy` |
| `verify-every-canonical-placement-occupancy` | `every-canonical-placement-occupancy` | `TEST` | Inspection placement occupancy in test/inspection_test.dart | No per-placement realized fullness exists. | Use two ordinary placements and one exact special; move the sole source between placements and into a deeper directory, checking exact empty-placement pointers. | A node total, parent-directory prefix or any special file cannot establish canonical occupancy. Require actual original pointers, logical path/project where applicable and null file/root ranges; unknown cannot certify a negative. | Certify all placements from the first witness; the independent empty-slot assertion must fail. | `EXTEND_COVERAGE` | test/inspection_test.dart | `protect-every-canonical-placement-occupancy` |
| `verify-configured-forbidden-path-predicates` | `configured-forbidden-path-predicates` | `TEST` | Inspection configured path assessment in test/inspection_test.dart | No finite configurable structural forbidden-path checks exist. | Use independent cases for blocked/denied, filename prefix, nested basename and .dart, then repeat with different words/suffix/comparison; incomplete traversal retains observed negatives. | One recursive token search, hardcoded words or case normalization of native identity cannot prove these predicates. Require actual original pointers, logical path/project where applicable and null file/root ranges; unknown cannot certify a negative. | Treat an immediate rule recursively or ignore nested basename/owner filters; the exact allowed/forbidden control must fail. | `EXTEND_COVERAGE` | test/inspection_test.dart | `protect-configured-forbidden-path-predicates` |
| `verify-owner-independent-retired-paths` | `owner-independent-retired-paths` | `TEST` | Inspection source/MAIN path assessment in test/inspection_test.dart | Current source-unowned or compiler failures have no independent configured retired-path violation. | Plant an unowned source and selected MAIN under src/retired/ plus near-name controls, and combine one known violation with failed SDK/traversal. | Valid owner membership or successful compiler extraction is not a prerequisite for an owner-independent path ban. Require actual original pointers, logical path/project where applicable and null file/root ranges; unknown cannot certify a negative. | Return early after unowned membership or SDK failure; the retained actual-path finding must fail. | `EXTEND_COVERAGE` | test/inspection_test.dart | `protect-owner-independent-retired-paths` |
| `verify-conditional-exact-facade` | `conditional-exact-facade` | `TEST` | Inspection conditional required-file behavior in test/inspection_test.dart | No conditional facade assertion is currently evaluated. | Use current A source with exact facade, missing facade, other-name facade, complete empty A and unfinished/scope-hidden cases; assert condition and resulting finding. | A static role, another facade name, probe-only file or planned owner cannot activate or satisfy this current-corpus assertion. Require actual original pointers, logical path/project where applicable and null file/root ranges; unknown cannot certify a negative. | Activate an empty planned owner or accept a similarly named facade; the independently expected inapplicable/missing result must fail. | `EXTEND_COVERAGE` | test/inspection_test.dart | `protect-conditional-exact-facade` |
| `verify-realized-file-and-pure-owner-query` | `realized-file-and-pure-owner-query` | `TEST` | Inspection file cases and existing captured query boundary in test/inspection_test.dart and test/query_cli_test.dart | Owner is correctly lexical, but no structural current-file placement validation exists to distinguish its answer from realized proof. | Pair real current-file controls with a future-path owner query, changing/removing source files without changing policy; observe check findings and unchanged query acquisition. | A successful owner query or arbitrary stat alone cannot prove valid realized placement. Require actual original pointers, logical path/project where applicable and null file/root ranges; unknown cannot certify a negative. | Treat lexical ownership as realized validity or add source reads to owner; the paired expected results/read trace must fail. | `EXTEND_COVERAGE` | Existing Inspection placement and query CLI families | `protect-realized-file-and-pure-owner-query` |
| `verify-realized-directories-and-pure-node-query` | `realized-directories-and-pure-node-query` | `TEST` | Inspection occupancy plus test/query_cli_test.dart node boundary | The planned node query exists but no multi-placement fullness assessment exists. | Observe two independently planted placements, a failed-root control and paired node queries before/after file removal. | A populated first directory or a source-aware catalogue snapshot cannot certify all placements or pure query behavior. Require actual original pointers, logical path/project where applicable and null file/root ranges; unknown cannot certify a negative. | Use the node's first witness for every placement or stat during node; expected empty finding/query trace must fail. | `EXTEND_COVERAGE` | Existing Inspection occupancy and query CLI families | `protect-realized-directories-and-pure-node-query` |
| `verify-complete-configured-structure` | `complete-configured-structure` | `TEST` | Whole configured Inspection route in test/inspection_test.dart | No single current check can evaluate this configured structural pipeline end to end. | Construct real trees and finite expected results without production discovery/renderer/minimizer/completeness code; challenge omitted package/file/original obligation, wrong attribution and fabricated completion. | All-unknown output, a perfect replay of an incomplete ledger or a fixture receipt cannot establish complete structural coverage. Require actual original pointers, logical path/project where applicable and null file/root ranges; unknown cannot certify a negative. | Omit an extra MAIN/source or replace a required negative by unknown; exact planted inventory and expected finding must fail. | `EXTEND_COVERAGE` | test/inspection_test.dart | `protect-complete-configured-structure` |
| `verify-required-exact-file-assertions` | `required-exact-file-assertions` | `TEST` | Inspection required-entry/native probes in test/inspection_test.dart and test/observations_test.dart | No generic structural exact-file/public requirement exists. | Actual absent/file/directory/link/extensionless cases, foreign owner, public-list membership, exact/near exemption and unfinished-parent controls observe each selected assertion and replay. | Directory existence, prefix-public matching, inferred exports or a broad exemption cannot establish the exact assertions. Require actual original pointers, logical path/project where applicable and null file/root ranges; unknown cannot certify a negative. | Accept a directory/nonpublic file or waive a near-name path; the exact assertion/path result must fail. | `EXTEND_COVERAGE` | Existing Inspection exact-probe and observation families | `protect-required-exact-file-assertions` |
| `verify-observation-conflicts-and-replay` | `observation-conflicts-and-replay` | `TEST` | Actual native ledger and Inspection reconciliation in test/observations_test.dart and test/inspection_test.dart | The ledger tracks existing originals, but new structural non-project dependencies and kind-only forbidden-link replay are absent. | Mutate original inventory, MAIN, absent required route and alias; inject a discovery-only conflict, a replay failure followed by another changing row, and cancelled unfinished work with a known negative. | Cached replay, project-only conflict IDs, one current alias or successful rechecking of an omitted-input ledger cannot prove integrity. Require actual original pointers, logical path/project where applicable and null file/root ranges; unknown cannot certify a negative. | Ignore a non-project raw conflict, skip remaining replay or discard a known negative; exact dependent coverage/changed path/retained finding and remaining-attempt evidence must fail. | `EXTEND_COVERAGE` | Existing observation/reconciliation families | `protect-observation-conflicts-and-replay` |
| `verify-legacy-and-report-compatibility` | `legacy-and-report-compatibility` | `TEST` | Existing Plan, Inspection source-admission/report, query and captured CLI compatibility owners in test/plan_test.dart, test/inspection_test.dart, test/query_cli_test.dart and test/cli_test.dart | The optional key is currently rejected, so selected structural reports cannot be projected under existing JSON2; fused admission can move an original source-scope diagnostic to its failed prefix without changing wire shape. | Compare absent/empty exact legacy projections and acquisition traces; mutate caller containers; capture mixed violation/unknown streams, source/analyzed/edge counts and actual paths/pointers/null ranges. Native source-admission failures at or before the requested scope retain that original scope; failures inside an admitted scope retain the actual child path. | Schema-only conformance, source existence or a valid finite report cannot prove native reads, immutable Plan or captured transport behavior. Observe native source locations through Inspection.check, retaining separate query-purity and captured-transport evidence at their existing owners. Require actual original pointers, logical path/project where applicable and null file/root ranges; unknown cannot certify a negative. | Count metadata probes as sources, add a JSON field, let mutation change verdicts, read source in queries or project linked/nested.dart and linked/ failures as linked; exact projection/count/read/decision and original-scope/descendant-path checks must fail. | `EXTEND_COVERAGE` | Existing Plan/Inspection source-admission-report/query/captured CLI compatibility families | `protect-legacy-and-report-compatibility` |
| `verify-shared-traversal-work-bound` | `shared-traversal-work-bound` | `TEMPORARY_REPRODUCER` | Temporary observation instrumentation around actual Inspection traversal | Existing per-scope admission and visitor repeat prefix inventory work; no fused structural dispatch exists. | Record actual native inventory/positive-source attempts and purpose results, compare independent configured trees and one/many rules; separately account native provenance and final replay. | Total elapsed time, helper invocation counts, cached parent listings or a universal one-I/O claim cannot prove bounded shareable traversal. Require actual original pointers, logical path/project where applicable and null file/root ranges; unknown cannot certify a negative. | Rescan per rule, repeat shared-prefix admission, leak exact-file descendants or suppress child proofs; actual-route attempt/result comparisons must fail. | `NONE` | None | None |
| `verify-shared-main-role-work-bound` | `shared-main-role-work-bound` | `TEMPORARY_REPRODUCER` | Temporary semantic-decode and actual-route instrumentation in concrete native declaration acquisition | The current pre-SDK transaction has no structural factual roles to share with declaration roles. | Compare one/many roles, discovered-only/registered-only demands and separate projects; trace real selected-document decoding separately from target/provenance/replay reads and retained facts. | A single aggregate read counter, equal bytes or a target memo hit cannot justify skipping an actual route or distinguish source decode from replay. Require actual original pointers, logical path/project where applicable and null file/root ranges; unknown cannot certify a negative. | Decode once per role or cache away a repeated actual target route; separate semantic/native traces must detect the excess or omitted proof. | `NONE` | None | None |
| `verify-invocation-state-lifetimes` | `invocation-state-lifetimes` | `MANUAL_INSPECTION` | Bounded source/lifetime inspection of corpus, native acquisition and Inspection owners with temporary retention traces where needed | New structural state has no existing lifetime contract in executable owners. | Inspect actual retained references across yields/retirement and run temporary one/many-obligation traces for final publication/query/cleanup work; use real native observations for claimed route behavior. | Heap totals, latency claims, comments or correct final diagnostics alone cannot prove reference release and no displaced work. Require actual original pointers, logical path/project where applicable and null file/root ranges; unknown cannot certify a negative. | Retain full inventories/YAML after their boundary or issue a second walk during freeze/cleanup; direct retention/work evidence must expose it. | `NONE` | None | None |
| `verify-product-behavior-authority` | `product-behavior-authority` | `MANUAL_INSPECTION` | Bounded comparison of docs/spec/requirements.md with D-001/D-003/D-005/D-008/D-009/D-011 and actual owning boundary evidence | The current product authority has no optional realized-structure behavior. | Review each changed product claim against the matching direct behavior rows; deliberately absent or contrary scope/fullness/query wording must be identified at this authority. | Document existence, word matching and a bundle hash do not prove semantic agreement or product behavior.  | Leave a requirement implying every green default check proves realized completeness; the authority comparison must reject it. | `NONE` | None | None |
| `verify-architecture-and-lifetime-authority` | `architecture-and-lifetime-authority` | `MANUAL_INSPECTION` | Bounded semantic comparison of docs/spec/architecture.md with changed owners and D-001 through D-005/D-010/D-011 | The current architecture does not specify realized package/placement fact lifetimes. | Compare documentation to actual owner boundaries and work/lifetime evidence; identify a retained separate-walk/cache claim or compiler/ownership conflation. | A list of touched libraries or import parity alone cannot prove the documented owner/lifetime model.  | Document discovery as assigning compiler context or retain two admitted registries; the authority/behavior comparison must reject it. | `NONE` | None | None |
| `verify-normative-structure-semantics` | `normative-structure-semantics` | `MANUAL_INSPECTION` | Bounded semantic review of contracts/json/decision.md against D-001/D-002/D-005 through D-011 and direct load/check/CLI evidence | Current normative policy lacks structural configuration and its diagnostic/completeness rules. | Compare each new policy/result clause to actual independently configured positive/negative/incomplete outputs; omitted or weakened exact matching/absence clauses are mismatches. | Text tokens, receipt freshness and schema acceptance cannot establish normative semantic agreement.  | Allow a companion to satisfy MAIN-only presence or describe unknown as successful structure; the normative comparison must reject it. | `NONE` | None | None |
| `verify-optional-policy-schema` | `optional-policy-schema` | `STRUCTURED_DATA_CHECK` | Existing schema conformance in test/contracts/json_schema_test.dart and loadPlan admission | A valid new optional structure object currently fails the closed schema. | Independently authored old/new valid and malformed shapes in both dialects, unknown fields and required/optional alternatives agree with loadPlan without deriving expected validity from it. | Updating only runtime, checking only receipt bytes or comparing duplicated property-name lists cannot prove the public shape.  | Omit one dialect or leave runtime/schema inconsistent for a concrete new shape; direct conformance/admission must fail. | `EXTEND_COVERAGE` | test/contracts/json_schema_test.dart | `protect-optional-policy-schema` |
| `verify-structural-acceptance-authority` | `structural-acceptance-authority` | `MANUAL_INSPECTION` | Bounded review of docs/spec/acceptance.md against direct Matrix routes and D-012 | No current acceptance route covers every realized-structure family. | Compare each semantic family to its native/pure/transport owner and executed-route limitations; identify omitted family or a fixture promoted to compiler/process proof. | An assurance count, a green fixture receipt or copied checklist is not acceptance evidence.  | Call all-unknown results a migrated structural check or let replay alone certify completeness; the acceptance comparison must reject it. | `NONE` | None | None |
| `verify-filesystem-observation-authority` | `filesystem-observation-authority` | `MANUAL_INSPECTION` | Bounded comparison of docs/implementation/filesystem-io.md to D-003/D-004/D-010 and actual native evidence | Current guide does not describe structural discovery/refusal demands. | Compare independently observed link/absence/alias/conflict/replay behavior with the guide, including unvisited targets and original routes. | A canonical path example or byte receipt cannot prove native guarantees.  | Describe parent inventory as sufficient child proof or cache replay by canonical path; the native-guide comparison must reject it. | `NONE` | None | None |
| `verify-contract-receipt-integrity` | `contract-receipt-integrity` | `STRUCTURED_DATA_CHECK` | Existing contracts/run_tests.dart receipt owner | The current receipt cannot describe future structural schema/text/fixture bytes. | Compare actual final file inventory and hashes through the established aggregate contract route; stale bytes or omitted added fixture must fail before conformance. | A receipt computed before final edits, a copied inventory or passing receipt alone is not behavioral acceptance.  | Amend a covered normative file after refresh or omit a new fixture; the existing receipt check must reject it. | `UPDATE_EXISTING` | contracts/manifest.json | None |
| `verify-compiler-neutral-fact-handoff` | `compiler-neutral-fact-handoff` | `TEST` | Pure fact/assessment boundary in test/inspection_test.dart plus the mandatory future handoff gate | Current ProjectEvidence has compiler-neutral values but no B package/membership/placement/completion facts. | Consume independently authored pure facts for two owners and distinct compiler candidates; observe unchanged grants/context candidates and existing diagnostic shape; separately inspect native-only dependencies. | An adapter framework, an imagined TypeScript manifest, path-based identity guesses or absence of an A artifact is not handoff agreement. Require actual original pointers, logical path/project where applicable and null file/root ranges; unknown cannot certify a negative. | Require Pub section nodes in common evaluation, merge package/compiler membership or start contradictory dependent A work; pure consumption and the handoff gate must reject it. | `EXTEND_COVERAGE` | Existing Inspection pure-evidence/assessment family | `protect-compiler-neutral-fact-handoff` |
| `verify-plan-executable-transition` | `plan-executable-transition` | `TEST` | Reuse direct loadPlan/provenance/presence boundary evidence from verify-staged-route-grammar, verify-every-original-owns-occupancy and verify-code-aware-declaration-presence | The current executable owner loses original owns occurrences and has no structural predicates. | Observe real returned Plan decisions for a/ plus a/b/, duplicate pointers, a__b and MAIN-union/per-section controls; use the existing module ownership check for direction, without a new transition-only suite. | Edited filenames, a facade over an unchanged loader or a fresh receipt cannot establish executable semantics. Require actual original pointers, logical path/project where applicable and null file/root ranges; unknown cannot certify a negative. | Update schema/docs but leave real loadPlan minimizing away the b obligation; exact returned-predicate/check evidence must fail. | `NONE` | None | None |
| `verify-corpus-executable-transition` | `corpus-executable-transition` | `TEST` | Reuse actual boundary evidence from verify-bounded-package-discovery, verify-independent-current-corpus and verify-shared-traversal-work-bound in corpus.dart/project_evidence.dart | Current enumerateCorpus returns no discovery/prefix-completeness facts and performs separate scope admissions. | Use the same native overlapping/disjoint/opposing-exclusion/exact-file/cancellation cases to observe actual C, omissions and completion; no new file-presence or helper-call tests. | A new unused evidence type or duplicate walker cannot establish migration of the executing owner. Require actual original pointers, logical path/project where applicable and null file/root ranges; unknown cannot certify a negative. | Keep the current source path unchanged while a disconnected helper reports packages; actual check C/discovery/attempt evidence must fail. | `NONE` | None | None |
| `verify-native-executable-transition` | `native-executable-transition` | `TEST` | Reuse native evidence from verify-native-package-names, verify-code-aware-declaration-presence and verify-shared-main-role-work-bound in dart_adapter.dart/dart_declarations.dart | DartAdapter.admit triggers acquisition only for selectedDependencies, with no structural factual demand. | Observe real dependencies/dev/MAIN-overrides/companion/discovered-only/alias/failure cases through check; source-decode traces distinguish selected roles from mandatory actual target reads. | A synthetic evidence fixture, extra reader or passing SDK preparation cannot prove actual pre-SDK acquisition. Require actual original pointers, logical path/project where applicable and null file/root ranges; unknown cannot certify a negative. | Implement structural data only in a fixture adapter or lose facts on SDK failure; the real native path and retained-output checks must fail. | `NONE` | None | None |
| `verify-observation-executable-transition` | `observation-executable-transition` | `TEST` | Reuse actual evidence from verify-candidate-and-root-kinds and verify-observation-conflicts-and-replay at the existing observation owner | Current NativeKindRefusal replay follows its existing endpoint mode rather than the new kind-only structural refusal contract. | Observe actual forbidden links, parent/absence witnesses, discovery-only conflicts and late kind replacement, retaining old-hop controls; no transition-only inventory of private classes. | A second structure conflict map or public wire kind cannot substitute for the actual ledger transition. Require actual original pointers, logical path/project where applicable and null file/root ranges; unknown cannot certify a negative. | Leave the original ledger unaware of discovery-only conflicts or read a refused target; actual changed-route/read/coverage evidence must fail. | `NONE` | None | None |
| `verify-terminal-executable-transition` | `terminal-executable-transition` | `TEST` | Reuse actual check/captured CLI evidence from verify-complete-configured-structure, verify-legacy-and-report-compatibility and verify-observation-conflicts-and-replay in assessment.dart/inspection.dart | The current terminal path has no structural assessment/completeness conjunction. | Run complete/failing real configured trees and mixed known-negative/unknown captured outputs with independent expectations; existing owner-direction checks constrain private factoring. | A standalone rule helper, metadata table or green parity receipt does not prove running check integration. Require actual original pointers, logical path/project where applicable and null file/root ranges; unknown cannot certify a negative. | Compute structure but omit it from Report completeness or erase known negatives; exact Report/status/count evidence must fail. | `NONE` | None | None |
| `verify-dart-acquisition-guide` | `dart-acquisition-guide` | `MANUAL_INSPECTION` | Bounded comparison of docs/implementation/dart-check.md to D-004/D-005/D-010/D-011 and actual native evidence | The current guide describes only active declaration-binding demand and no structural MAIN union. | Compare the final guide with real no-opt-in/discovered-only/MAIN-section/companion/SDK-failure traces from the native evidence rows. | Document presence or passing finite name fixtures cannot prove concrete acquisition agreement. Require actual original pointers, logical path/project where applicable and null file/root ranges; unknown cannot certify a negative. | Retain an only-active-declarations claim or let companion satisfy aggregate presence; native-guide comparison must reject it. | `NONE` | None | None |
| `verify-canonical-native-collection-selection` | `canonical-native-collection-selection` | `SOURCE_QUERY` | Bounded inspection of pub_policy_codec.dart pubDependencyCollections and its immediate Plan.selectedDependencies/schema/decoder consumers | Plan.selectedDependencies currently writes the same three collection literals instead of reading their owning catalogue. | The central full-collection projection iterates the owning codec catalogue directly; existing section/companion behavior remains covered by verify-code-aware-declaration-presence. | Inspect the actual dataflow at this finite owner/consumer seam; equal current list values, comments, a copied parity test or passing runtime output cannot establish singular ownership. This query proves the source-of-truth transition, not native runtime behavior. | Keep all runtime tests green while restoring the handwritten full list; direct inspection must identify the independent mirror and reject the transition. | `NONE` | None | None |

## Permanent Artifact Admissions

### `protect-bounded-package-discovery`: bounded package discovery

Covers: `bounded-package-discovery`
Impact: `EXTEND_COVERAGE`
Failure family: bounded package discovery
Failure mode or stable invariant: Only included candidates are observed; each original boundary has truthful completion, and delivered cancellation starts no later visit.
Verification owner: Inspection corpus/discovery through actual temporary native trees in test/inspection_test.dart
Current verification gap: No bounded structural discovery exists; an unregistered included MAIN has no structural result.
Failing witness: A bounded search contains included, excluded and unreadable subtrees. Hide an included subtree or continue a visit after delivered cancellation; the independently expected candidate/completion or attempt trace must disagree.
Durable and refactor-stable value: Missed packages and false clean checks are user-visible; extend the existing acquisition family with bounded native cases rather than add a scanner suite.
Artifact target: test/inspection_test.dart

### `protect-exact-observed-package-set`: exact observed package set

Covers: `exact-observed-package-set`
Impact: `EXTEND_COVERAGE`
Failure family: exact observed package set
Failure mode or stable invariant: Report missing a and unexpected b independently; equal cardinality cannot cancel differences.
Verification owner: Inspection exact-set assessment in test/inspection_test.dart
Current verification gap: The current explicit registry neither discovers b nor proves a missing from an exhaustive domain.
Failing witness: The selected registry projection is {root,a}; native observed MAINs are {root,b}. Replace set equality with count equality or omit b; exact expected missing/extra path diagnostics must fail.
Durable and refactor-stable value: Equal-count substitution is a distinct false-clean risk; a compact case at the existing terminal boundary protects it cheaply.
Artifact target: test/inspection_test.dart

### `protect-candidate-and-root-kinds`: candidate and root kinds

Covers: `candidate-and-root-kinds`
Impact: `EXTEND_COVERAGE`
Failure family: candidate and root kinds
Failure mode or stable invariant: Any configured sibling entry can establish candidate presence; only the required real directory is valid. Expected missing roots and confirmed forbidden links yield negatives.
Verification owner: Actual native corpus/refusal cases in test/inspection_test.dart and test/observations_test.dart
Current verification gap: No structural candidate/root-kind distinction or kind-only forbidden-link observation is available.
Failing witness: MAINs have directory, regular-file, absent and linked configured sibling roots, including an unregistered MAIN. Drop MAIN plus file/link root as a noncandidate or follow its link; the expected violation or target-read prohibition must fail.
Durable and refactor-stable value: Silently skipped invalid packages conceal architecture faults; retain a small native-kind table and reuse existing refusal coverage.
Artifact target: Existing Inspection/native observation scenario families

### `protect-native-package-names`: native package names

Covers: `native-package-names`
Impact: `EXTEND_COVERAGE`
Failure family: native package names
Failure mode or stable invariant: Distinct valid names pass; document/name/format/forbidden/duplicate faults remain distinct structural negatives.
Verification owner: Concrete native acquisition through test/dart_declarations_test.dart
Current verification gap: The existing declaration reader does not publish structural package name/namespace validity demands.
Failing witness: Actual selected MAINs contain valid maps, malformed YAML, invalid/missing names, configured forbidden names or duplicate names. Accept a configured forbidden name or merge duplicate names; the expected actual-MAIN finding must disappear and fail the case.
Durable and refactor-stable value: Wrong package names and namespace collisions misattribute later rules; extend the native MAIN owner once with independent profile controls.
Artifact target: test/dart_declarations_test.dart

### `protect-independent-current-corpus`: independent current corpus

Covers: `independent-current-corpus`
Impact: `EXTEND_COVERAGE`
Failure family: independent current corpus
Failure mode or stable invariant: Only admitted ordinary source scope adds recognized regular files to C; compiler filters do not remove current files, metadata search cannot enlarge C.
Verification owner: Corpus acquisition in test/inspection_test.dart
Current verification gap: The returned corpus has no qualified structural full-root coverage to distinguish omitted scope from empty roots.
Failing witness: Explicit source and discovery domains overlap or disagree; generated sources, data files and compiler-excluded sources exist. Union metadata files into C or treat an uncovered root as empty; exact C/counts and the expected coverage gap must fail.
Durable and refactor-stable value: Source leakage or omission changes both architecture and counts; extend existing corpus cases, avoiding a parallel inventory oracle.
Artifact target: test/inspection_test.dart

### `protect-physical-package-identity`: physical package identity

Covers: `physical-package-identity`
Impact: `EXTEND_COVERAGE`
Failure family: physical package identity
Failure mode or stable invariant: Compatible references share factual identity without merging permissions; distinct claims on one physical package fail uniqueness; distinct canonical roots remain distinct.
Verification owner: Native identity scenarios in test/dart_declarations_test.dart
Current verification gap: Registered declaration roles exist, but no structural package identity uniqueness result joins discovered roots.
Failing witness: Logical references include compatible aliases, two claims on one canonical package, equal bytes in different roots and hardlinked MAINs. Count two aliases as two independent packages or merge equal bytes across roots; expected identity/permission results must fail.
Durable and refactor-stable value: Alias collisions can falsely certify package sets; extend existing native identity coverage and keep platform claims route-specific.
Artifact target: test/dart_declarations_test.dart

### `protect-unique-package-membership`: unique package membership

Covers: `unique-package-membership`
Impact: `EXTEND_COVERAGE`
Failure family: unique package membership
Failure mode or stable invariant: Each selected file has one proved applicable package/root relation; two applicable relations are ambiguous, with no longest-prefix winner.
Verification owner: Pure membership assessment exercised by test/inspection_test.dart
Current verification gap: No factual package-to-C membership relation currently exists.
Failing witness: Current files lie in disjoint, overlapping or incompletely proved source roots. Choose the longest root or remove an ambiguous file from C; membership diagnostics and unchanged C must fail.
Durable and refactor-stable value: Wrong package attribution contaminates all downstream rules; a small membership relation table at the owning boundary is sufficient.
Artifact target: test/inspection_test.dart

### `protect-expected-owner-membership`: expected owner membership

Covers: `expected-owner-membership`
Impact: `EXTEND_COVERAGE`
Failure family: expected owner membership
Failure mode or stable invariant: Only a current uniquely A-owned source in that root proves A membership; a complete B-only or empty root fails.
Verification owner: Inspection actual membership in test/inspection_test.dart
Current verification gap: Static manifest roles can be checked, but actual code presence is not assessed.
Failing witness: A selected package declares owner A but contains A+B, only B, no sources or an unfinished selected subtree. Use the static role or any package source as witness; B-only and moved-A cases must fail.
Durable and refactor-stable value: Declared roles without code would falsely satisfy structural obligations; extend membership cases without a second owner index.
Artifact target: test/inspection_test.dart

### `protect-optional-singular-attribution`: optional singular attribution

Covers: `optional-singular-attribution`
Impact: `EXTEND_COVERAGE`
Failure family: optional singular attribution
Failure mode or stable invariant: Reject known nonsingular members first; complete empty is unmapped; then an explicit non-role exemption applies; otherwise exactly one distinct owner is required.
Verification owner: Inspection attribution in test/inspection_test.dart
Current verification gap: There is no optional factual singular attribution with ordered non-role exemption semantics.
Failing witness: A profile optionally requests singular attribution, with empty, unowned, A-only, A+B and explicitly exempt root packages. Apply exemption before empty/unowned validation or enforce singularity globally; expected ordered outcomes must fail.
Durable and refactor-stable value: An optional policy must neither force global single-owner packages nor mask invalid members; one bounded attribution table protects the distinction.
Artifact target: test/inspection_test.dart

### `protect-code-aware-declaration-presence`: code aware declaration presence

Covers: `code-aware-declaration-presence`
Impact: `EXTEND_COVERAGE`
Failure family: code aware declaration presence
Failure mode or stable invariant: Actual eligible roots and required names satisfy selected obligations; wrong-owner roots fail. Explicit MAIN union accepts dependencies/dev_dependencies/dependency_overrides and never a companion.
Verification owner: Real MAIN and membership joins in test/dart_declarations_test.dart and test/inspection_test.dart
Current verification gap: The current per-section required predicate has no actual-owner eligibility or separately selected three-section MAIN union.
Failing witness: Actual owner membership and selected MAIN sections vary independently from static roles, allowed bindings and companion content. Let companion satisfy union, require only one complete section for absence or relax native invalid-section unknowns; exact section/union results must fail.
Durable and refactor-stable value: Source-aware required presence has distinct absence semantics; extend the current owner suites using the same shared predicate rather than duplicate an evaluator.
Artifact target: Existing native declaration and Inspection join families

### `protect-staged-route-grammar`: staged route grammar

Covers: `staged-route-grammar`
Impact: `EXTEND_COVERAGE`
Failure family: staged route grammar
Failure mode or stable invariant: Admit required/optional/absent coordinate shapes and declared route permissions; reject unknown fields/refs and backward or self-dependent selections at original pointers.
Verification owner: loadPlan admission in test/plan_test.dart
Current verification gap: Current closed policy shape rejects structural routes entirely and has no stage-specific forms.
Failing witness: Policies contain finite route alternatives and selectors at acquisition, native, membership, placement and terminal stages. Allow a name-dependent acquisition mask or self-selection; original-pointer rejection and no-acquisition controls must fail.
Durable and refactor-stable value: Backward dependencies would make results circular or require repeated I/O; bounded load-time cases protect the owning grammar with little runtime cost.
Artifact target: test/plan_test.dart

### `protect-coordinate-formats-and-tuples`: coordinate formats and tuples

Covers: `coordinate-formats-and-tuples`
Impact: `EXTEND_COVERAGE`
Failure family: coordinate formats and tuples
Failure mode or stable invariant: Selected a_b and allowed tuples pass; a_, a__b, invalid characters, forbidden values and disallowed tuples fail under the stricter segmented profile.
Verification owner: Plan grammar and Inspection interpolation in test/plan_test.dart and test/inspection_test.dart
Current verification gap: No project-defined coordinate grammar/tuple admission exists.
Failing witness: Projects choose different first/rest classes, segmented separators, forbidden values and allowed coordinate tuples. Share a permissive manifest profile with leaf/routes or ignore a forbidden tuple; exact expected rejection must fail.
Durable and refactor-stable value: Grammar confusion permits illegal addresses; a finite table in the existing placement owner is cheaper than a new recognizer.
Artifact target: Existing Plan/Inspection placement families

### `protect-package-relative-placement`: package relative placement

Covers: `package-relative-placement`
Impact: `EXTEND_COVERAGE`
Failure family: package relative placement
Failure mode or stable invariant: Render relative to the selected root; a deeper file fails direct-parent mode and may pass an explicitly selected subtree mode.
Verification owner: Placement assessment in test/inspection_test.dart
Current verification gap: Current check has no package-relative placement or explicit exact-directory cardinality predicate.
Failing witness: Literal routes select exact parent directories or subtrees under actual package/source roots. Match src/area/deeper/a.dart to direct src/area or render at repository root; expected placement identity must fail.
Durable and refactor-stable value: Direct-directory errors falsely fill structure; extend the existing Inspection suite with exact/subtree controls.
Artifact target: test/inspection_test.dart

### `protect-placement-assignment-collisions`: placement assignment collisions

Covers: `placement-assignment-collisions`
Impact: `EXTEND_COVERAGE`
Failure family: placement assignment collisions
Failure mode or stable invariant: Reject identical declarations and equal same-owner/package effective addresses with original pointers; distinct addresses coexist.
Verification owner: Plan and actual-name placement cases in test/plan_test.dart and test/inspection_test.dart
Current verification gap: No structural assignments exist, so deduplication/collision semantics are unimplemented.
Failing witness: Repeated placements and different assignments may render equal effective addresses. Deduplicate repeated rows or ignore post-name equality; exact conflict pointers must fail.
Durable and refactor-stable value: Silent assignment merging loses policy intent; extend the placement family, with no new mirror of rendered addresses.
Artifact target: Existing Plan/Inspection placement families

### `protect-normal-special-placement-cardinality`: normal special placement cardinality

Covers: `normal-special-placement-cardinality`
Impact: `EXTEND_COVERAGE`
Failure family: normal special placement cardinality
Failure mode or stable invariant: Require exactly one normal or special row; zero/two matches fail, including two special rows for one facade.
Verification owner: Inspection normal/special matching in test/inspection_test.dart
Current verification gap: There is no placement cardinality or explicit special partition in check.
Failing witness: Normal files and configured exact special entry/facade rows share some directories. Skip a special from cardinality or count it as ordinary occupancy; expected ambiguous/empty findings must fail.
Durable and refactor-stable value: Special-case bypasses are a credible false-clean path; one existing matching family should own all cardinality cases.
Artifact target: test/inspection_test.dart

### `protect-owner-leaf-formats`: owner leaf formats

Covers: `owner-leaf-formats`
Impact: `EXTEND_COVERAGE`
Failure family: owner leaf formats
Failure mode or stable invariant: Admit null or valid a_b where allowed; reject a_, a__b, other invalid or forbidden leaves at original pointers.
Verification owner: Leaf admission in test/plan_test.dart
Current verification gap: The current policy has no configured owner-leaf syntax.
Failing witness: Selected routes identify a leaf coordinate with project format and forbidden values. Accept an invalid leaf because files exist there; direct invalid-policy outcome must fail.
Durable and refactor-stable value: Invalid leaves bypass structural partitioning; extend the static route owner with a bounded format table.
Artifact target: test/plan_test.dart

### `protect-consistent-owner-leaf`: consistent owner leaf

Covers: `consistent-owner-leaf`
Impact: `EXTEND_COVERAGE`
Failure family: consistent owner leaf
Failure mode or stable invariant: Exactly one consistent leaf assignment per owner/group is permitted; conflicting assignments reject even when both directories are occupied.
Verification owner: Static sharing predicates in test/plan_test.dart
Current verification gap: No grouped owner-leaf consistency rule exists.
Failing witness: One owner declares null/leaf_a or leaf_a/leaf_b in one non-leaf coordinate group. Overwrite the first leaf or merge distinct coordinate groups; exact expected conflict/group result must fail.
Durable and refactor-stable value: Conflicting claims become order-dependent without this invariant; a compact static group table supplies distinct protection.
Artifact target: test/plan_test.dart

### `protect-singular-leaf-exceptions`: singular leaf exceptions

Covers: `singular-leaf-exceptions`
Impact: `EXTEND_COVERAGE`
Failure family: singular leaf exceptions
Failure mode or stable invariant: Null passes; a nonempty leaf passes only through its exact declared structural exception.
Verification owner: Plan singular sharing validation in test/plan_test.dart
Current verification gap: No exact singular-owner leaf-exception predicate exists.
Failing witness: One consistent owner occupies a declaration group with null or a concrete leaf. Treat exceptions as broad owner waivers; leaf_b must retain its original-pointer rejection.
Durable and refactor-stable value: Overbroad exceptions weaken project structure; an exact-value control in the existing sharing family is sufficient.
Artifact target: test/plan_test.dart

### `protect-shared-owner-leaf-partition`: shared owner leaf partition

Covers: `shared-owner-leaf-partition`
Impact: `EXTEND_COVERAGE`
Failure family: shared owner leaf partition
Failure mode or stable invariant: Require distinct nonempty leaves; null or reused leaf rejects, while several owners per package remain valid.
Verification owner: Plan shared-group validation in test/plan_test.dart
Current verification gap: There is no shared placement partition rule.
Failing witness: Two owners share the same non-leaf group. Allow null/reused shared leaves or force one owner per package; exact group outcome must fail.
Durable and refactor-stable value: Shared-directory collisions break owner separation; extend current Plan coverage without extra runtime scans.
Artifact target: test/plan_test.dart

### `protect-unused-static-leaf-exceptions`: unused static leaf exceptions

Covers: `unused-static-leaf-exceptions`
Impact: `EXTEND_COVERAGE`
Failure family: unused static leaf exceptions
Failure mode or stable invariant: Only the consistent singular declaration consumes its exact exception; every remaining configured static exception is unused.
Verification owner: Static exception assessment in test/plan_test.dart
Current verification gap: There is no declaration-based exception-usage assessment.
Failing witness: A configured leaf exception is used in a consistent singular group, only shared/conflicting groups, or nowhere. Mark shared-only exceptions used or require runtime path exemptions to be used; exact static outcomes must fail.
Durable and refactor-stable value: Stale waivers silently accumulate; a declaration-only table is cheaper and more deterministic than runtime usage state.
Artifact target: test/plan_test.dart

### `protect-selected-node-occupancy`: selected node occupancy

Covers: `selected-node-occupancy`
Impact: `EXTEND_COVERAGE`
Failure family: selected node occupancy
Failure mode or stable invariant: A valid A witness passes; a complete empty/data-only/B-only node violates occupancy; unfinished absence stays unknown.
Verification owner: Inspection.check node occupancy in test/inspection_test.dart
Current verification gap: Current check allows empty planned nodes and has no selected realized occupancy requirement.
Failing witness: An opt-in node has an A-owned current source, only data/B sources, no sources, or unfinished selected coverage. Use another owner's file or a data file as witness, or call an unfinished root empty; the expected violation/unknown must fail.
Durable and refactor-stable value: False green on selected empty structure is the first requested behavior; extend the owning integration family rather than test an internal counter.
Artifact target: test/inspection_test.dart

### `protect-every-original-owns-occupancy`: every original owns occupancy

Covers: `every-original-owns-occupancy`
Impact: `EXTEND_COVERAGE`
Failure family: every original owns occupancy
Failure mode or stable invariant: Each occurrence has its original pointer and own qualifying witness; only a/x.dart leaves every empty b occurrence violated.
Verification owner: Plan publication and Inspection occupancy in test/plan_test.dart and test/inspection_test.dart
Current verification gap: The loader currently deduplicates paths and minimizes same-owner prefixes, losing the required occurrences.
Failing witness: Original owns includes [a/,a/b/] and repeated a/b/ occurrences. Drop the redundant b or collapse duplicate pointers; exact per-occurrence expected diagnostics must fail.
Durable and refactor-stable value: This is a documented destructive-normalization risk; a small public-pointer scenario protects real information loss across refactors.
Artifact target: Existing Plan provenance and Inspection occupancy families

### `protect-every-canonical-placement-occupancy`: every canonical placement occupancy

Covers: `every-canonical-placement-occupancy`
Impact: `EXTEND_COVERAGE`
Failure family: every canonical placement occupancy
Failure mode or stable invariant: Every selected placement needs its own current source; facade-only, another placement or a deeper direct-mode file cannot fill the empty slot.
Verification owner: Inspection placement occupancy in test/inspection_test.dart
Current verification gap: No per-placement realized fullness exists.
Failing witness: A node/path is occupied but one of its selected canonical placements is empty. Certify all placements from the first witness; the independent empty-slot assertion must fail.
Durable and refactor-stable value: Occupied parents conceal empty intended slots; extend the placement family with one multi-slot scenario, not a separate directory scanner.
Artifact target: test/inspection_test.dart

### `protect-configured-forbidden-path-predicates`: configured forbidden path predicates

Covers: `configured-forbidden-path-predicates`
Impact: `EXTEND_COVERAGE`
Failure family: configured forbidden path predicates
Failure mode or stable invariant: Immediate and nested predicates have distinct configured meaning; owner/path filters and exact subtraction are honored.
Verification owner: Inspection configured path assessment in test/inspection_test.dart
Current verification gap: No finite configurable structural forbidden-path checks exist.
Failing witness: Projects configure container prefixes, immediate tokens, descendant basename tokens, suffixes, comparison modes and exact exemptions. Treat an immediate rule recursively or ignore nested basename/owner filters; the exact allowed/forbidden control must fail.
Durable and refactor-stable value: Mis-scoped path bans produce both false positives and missed violations; one finite table in the existing terminal owner is sufficient.
Artifact target: test/inspection_test.dart

### `protect-owner-independent-retired-paths`: owner independent retired paths

Covers: `owner-independent-retired-paths`
Impact: `EXTEND_COVERAGE`
Failure family: owner independent retired paths
Failure mode or stable invariant: Every observed matching source/MAIN violates; replacement and similar retired_extra controls remain allowed.
Verification owner: Inspection source/MAIN path assessment in test/inspection_test.dart
Current verification gap: Current source-unowned or compiler failures have no independent configured retired-path violation.
Failing witness: A configured retired prefix contains current owned/unowned sources or discovered/selected MAINs. Return early after unowned membership or SDK failure; the retained actual-path finding must fail.
Durable and refactor-stable value: Retired unowned code is precisely what a structural check must catch; extend the existing negative-preservation family with MAIN/source controls.
Artifact target: test/inspection_test.dart

### `protect-conditional-exact-facade`: conditional exact facade

Covers: `conditional-exact-facade`
Impact: `EXTEND_COVERAGE`
Failure family: conditional exact facade
Failure mode or stable invariant: A positive source activates the facade; complete empty is inapplicable; unknown activation stays unknown. An active confirmed absence violates.
Verification owner: Inspection conditional required-file behavior in test/inspection_test.dart
Current verification gap: No conditional facade assertion is currently evaluated.
Failing witness: A selected owner has current source, complete empty membership, or unfinished source selection; its exact configured facade may be absent or scope-hidden. Activate an empty planned owner or accept a similarly named facade; the independently expected inapplicable/missing result must fail.
Durable and refactor-stable value: Conditional materialization must distinguish plans from current code; extend required-file coverage with one three-valued activation family.
Artifact target: test/inspection_test.dart

### `protect-realized-file-and-pure-owner-query`: realized file and pure owner query

Covers: `realized-file-and-pure-owner-query`
Impact: `EXTEND_COVERAGE`
Failure family: realized file and pure owner query
Failure mode or stable invariant: Check requires actual physical/C/unique-owner/placement proof and reports relevant negatives/unknowns; owner returns the existing lexical answer without source stat.
Verification owner: Inspection file cases and existing captured query boundary in test/inspection_test.dart and test/query_cli_test.dart
Current verification gap: Owner is correctly lexical, but no structural current-file placement validation exists to distinguish its answer from realized proof.
Failing witness: A lexical future path has an owner; current-file counterparts may be absent, nonregular, unowned or multiply placed. Treat lexical ownership as realized validity or add source reads to owner; the paired expected results/read trace must fail.
Durable and refactor-stable value: Users must not mistake a plan answer for implementation proof; reuse pure-query controls and add only the new contrast case.
Artifact target: Existing Inspection placement and query CLI families

### `protect-realized-directories-and-pure-node-query`: realized directories and pure node query

Covers: `realized-directories-and-pure-node-query`
Impact: `EXTEND_COVERAGE`
Failure family: realized directories and pure node query
Failure mode or stable invariant: The empty placement fails independently; node remains the same complete planned catalogue, including unknown-ID behavior, without source I/O.
Verification owner: Inspection occupancy plus test/query_cli_test.dart node boundary
Current verification gap: The planned node query exists but no multi-placement fullness assessment exists.
Failing witness: A planned node emits several placements, only one of which contains qualifying sources. Use the node's first witness for every placement or stat during node; expected empty finding/query trace must fail.
Durable and refactor-stable value: This protects the explicit realized-versus-planned boundary; extend paired cases rather than duplicate the full query catalogue.
Artifact target: Existing Inspection occupancy and query CLI families

### `protect-complete-configured-structure`: complete configured structure

Covers: `complete-configured-structure`
Impact: `EXTEND_COVERAGE`
Failure family: complete configured structure
Failure mode or stable invariant: The complete positive passes its demanded structural checks; each negative yields its exact attributed finding; genuine unavailable proof remains incomplete and never substitutes for the negative.
Verification owner: Whole configured Inspection route in test/inspection_test.dart
Current verification gap: No single current check can evaluate this configured structural pipeline end to end.
Failing witness: An independent complete configured project covers all structural families, scope/registry bounds, route variants, leaves and conditional files. Omit an extra MAIN/source or replace a required negative by unknown; exact planted inventory and expected finding must fail.
Durable and refactor-stable value: Cross-stage domain loss is not detected by isolated algebra; one coherent end-to-end scenario earns its native setup cost without duplicating each family at every layer.
Artifact target: test/inspection_test.dart

### `protect-required-exact-file-assertions`: required exact file assertions

Covers: `required-exact-file-assertions`
Impact: `EXTEND_COVERAGE`
Failure family: required exact file assertions
Failure mode or stable invariant: A regular exact owned/public file passes; confirmed absence, wrong kind, foreign owner or nonpublic membership fails the corresponding assertion; near-name paths gain no exemption.
Verification owner: Inspection required-entry/native probes in test/inspection_test.dart and test/observations_test.dart
Current verification gap: No generic structural exact-file/public requirement exists.
Failing witness: Configured exact files, including extensionless ones, have optional kind/owner/C/exact-public assertions and exact path exemptions. Accept a directory/nonpublic file or waive a near-name path; the exact assertion/path result must fail.
Durable and refactor-stable value: Required files may lie outside source recognition and need genuine absence proof; reuse safe native probes and existing public predicates instead of a new filesystem layer.
Artifact target: Existing Inspection exact-probe and observation families

### `protect-observation-conflicts-and-replay`: observation conflicts and replay

Covers: `observation-conflicts-and-replay`
Impact: `EXTEND_COVERAGE`
Failure family: observation conflicts and replay
Failure mode or stable invariant: Raw conflicts downgrade their dependent claims before coverage; late changes make the report incomplete, preserve independent findings and do not skip later original replay after an earlier failure.
Verification owner: Actual native ledger and Inspection reconciliation in test/observations_test.dart and test/inspection_test.dart
Current verification gap: The ledger tracks existing originals, but new structural non-project dependencies and kind-only forbidden-link replay are absent.
Failing witness: Actual input rows include discovery-only conflicts with no project ID, forbidden kinds, absences, aliases, delivered cancellation and late mutations. Ignore a non-project raw conflict, skip remaining replay or discard a known negative; exact dependent coverage/changed path/retained finding and remaining-attempt evidence must fail.
Durable and refactor-stable value: Stale or contradictory observations create false confidence; extend the sole ledger's native cases, with no second conflict index or private-name assertions.
Artifact target: Existing observation/reconciliation families

### `protect-legacy-and-report-compatibility`: legacy and report compatibility

Covers: `legacy-and-report-compatibility`
Impact: `EXTEND_COVERAGE`
Failure family: legacy and report compatibility
Failure mode or stable invariant: Absent/empty structure adds no work/findings; JSON2 payload, counts, deterministic diagnostic projection and incomplete-before-negative exit precedence remain; selected structure affects only demanded checks. Source-admission failures retain the original requested scope at or before its boundary and the actual child path after admission.
Verification owner: Existing Plan, Inspection source-admission/report, query and captured CLI compatibility owners in test/plan_test.dart, test/inspection_test.dart, test/query_cli_test.dart and test/cli_test.dart
Current verification gap: The optional key is currently rejected, so selected structural reports cannot be projected under existing JSON2; source-admission diagnostic locations lack their direct Inspection compatibility owner.
Failing witness: Both legacy dialects omit/empty structure, or select it with mixed structural negatives and unknowns. Count metadata probes as sources, add a JSON field, let mutation change verdicts, read source in queries or project linked/nested.dart and linked/ failures as linked; exact projection/count/read/decision and original-scope/descendant-path checks must fail.
Durable and refactor-stable value: Opt-in must preserve established consumers; extend boundary controls with new configuration and diagnostic cases, retaining existing transport/version truth. Native producer-location coverage survives traversal refactoring without duplicating CLI framing or query-purity proof.
Artifact target: Existing Plan/Inspection source-admission-report/query/captured CLI compatibility families

### `protect-optional-policy-schema`: optional policy schema

Covers: `optional-policy-schema`
Impact: `EXTEND_COVERAGE`
Failure family: optional policy schema
Failure mode or stable invariant: Both dialects admit only the bounded optional feature shape and preserve old valid policies and existing path/response schemas.
Verification owner: Existing schema conformance in test/contracts/json_schema_test.dart and loadPlan admission
Current verification gap: A valid new optional structure object currently fails the closed schema.
Failing witness: Both current dialects reject unknown structure configuration and retain existing exact/prefix path grammar. Omit one dialect or leave runtime/schema inconsistent for a concrete new shape; direct conformance/admission must fail.
Durable and refactor-stable value: The public opt-in must remain consumable in both dialects; extend the existing schema owner with literal cases rather than create a schema mirror.
Artifact target: test/contracts/json_schema_test.dart

### `protect-compiler-neutral-fact-handoff`: compiler neutral fact handoff

Covers: `compiler-neutral-fact-handoff`
Impact: `EXTEND_COVERAGE`
Failure family: compiler neutral fact handoff
Failure mode or stable invariant: Identity/roots/native names, actual membership, placement and per-domain completion are reusable without rewalking, Pub/YAML/analyzer objects or fabricated roles/contexts.
Verification owner: Pure fact/assessment boundary in test/inspection_test.dart plus the mandatory future handoff gate
Current verification gap: Current ProjectEvidence has compiler-neutral values but no B package/membership/placement/completion facts.
Failing witness: Qualified package facts describe one package with two owners and separate compiler candidates; later A/C consumers are not implemented here. Require Pub section nodes in common evaluation, merge package/compiler membership or start contradictory dependent A work; pure consumption and the handoff gate must reject it.
Durable and refactor-stable value: Fact conflation would require a later model rewrite; extend current pure evidence cases, with actual TypeScript host implementation and its tests excluded.
Artifact target: Existing Inspection pure-evidence/assessment family

## Verification Gate

| Check | Scope | Future command or evidence | Pass signal |
| --- | --- | --- | --- |
| Prepared inputs | Source/native checks | `dart --suppress-analytics pub get --enforce-lockfile`; use the existing fixture preparation routes in tool/ci/README.md when selected by native/process suites | Exact locked dependencies and required genuine fixtures are prepared outside check; no inspection-time installer/download/project-code execution |
| Dart analysis | Changed Dart owners and direct consumers | `dart --suppress-analytics analyze` | Exit 0 on the final sources |
| Focused owning checks | Actual changed Plan, Inspection/native, observation, query/CLI and module owners | `dart --suppress-analytics test test/plan_test.dart test/inspection_test.dart test/dart_declarations_test.dart test/observations_test.dart test/cli_test.dart test/query_cli_test.dart test/dart_inspection_test.dart test/module_structure_test.dart` | Owning cases directly observe the required outcomes and side conditions; no missing native route represented as a pass |
| Source suite | Repository-wide consumer compatibility, including metrics-runner suite | `dart --suppress-analytics test` | Exit 0 with executed/skipped fixture routes reported; no regressions hidden by focused cases |
| Aggregate contracts | Final normative bytes/inventory, both policy dialects and unchanged public schemas | `dart --suppress-analytics run contracts/run_tests.dart` | Receipt and recursive contract conformance pass; this does not replace actual native/CLI evidence |
| DCM rules | All Dart/configuration concerns | `dcm analyze . --no-analytics` | Rules pass without weakened thresholds, broad exclusions or unowned suppression |
| DCM metrics | One repository-wide complete scan over final unchanged sources | `dart --suppress-analytics run tool/dcm_metrics/check_metrics.dart` | Exit 0 and complete scan with no violations; disclose the runner's inventory-versus-actual-scan limitation; rule analysis alone is insufficient |
| Native/process regression routes | Filesystem identity/refusal, compiler-input faults, cancellation and output transport affected by the slices | With the prepared executable and canonical SDK: `dart --suppress-analytics run test/cli_process_smoke.dart <executable>`; `dart --suppress-analytics run test/dart_check_process_smoke.dart <executable> <sdk>`; `dart --suppress-analytics run test/physical_path_process_smoke.dart <executable> <sdk>`; `dart --suppress-analytics run test/dart_resource_process_smoke.dart <executable> <sdk>`. Preparation and applicable delivered-cancellation routes remain owned by the native/runtime/CI guides | Record actual host/candidate, command, exit/framing and retained-known-finding result; missing preparation or a skipped route is not native/process acceptance. Reuse existing scenarios; new permanent cases require their Matrix admission, not one suite per layer |
| Module directions | Changed private library boundaries | Existing module_structure_test.dart owner within the focused/source routes; inspect direct consumers of every changed seam | Four owners/capabilities remain coherent; common facts and pure assessment have no native/analyzer imports or new I/O owner |
| Canonical authority integrity | I-001 through I-013 and changed links | Compare changed feature sections with owning behavior/schema/native evidence and verify their canonical links/paths, including current assignment and compatibility authorities | No stale renamed route, second semantic norm or mandatory authority transition omitted; receipt follows final normative bytes |
| Future A/C handoff | Only future dependent consumer implementation | Reconcile D-002/D-011 selectors, always/has-current-owned-source, diagnostics and fact-completeness semantics with the lead and A's then-accepted contract before dependent work | An actual agreement exists before that consumer depends on it; disagreement invokes H-001. Absence of A now neither asserts approval nor blocks B's closed standalone semantics |
| Stop disposition | H-001 through H-004 | Record the exact conflicting consumer semantics, unrepresentable predicate/counterexample, measured recurring work/lifetime issue or unproved native/host route and return it to the lead before affected acceptance | Affected claims stop and architecture re-entry resolves the material boundary; no silent narrowing, unknown-only substitute, cache workaround or speculative language implementation |
| Residual work coordination | Cross-unit Plan/acquisition/publication/query/replay/retirement handoffs | Reuse verify-shared-traversal-work-bound, verify-shared-main-role-work-bound, verify-invocation-state-lifetimes and pure-query evidence; inspect the final composition for work displaced across those boundaries | No per-rule rewalk/extra role decode, retained raw cache, cached replay, deferred query I/O or cleanup scan; mandatory actual native proofs and every-original replay remain |
| Finding disposition | Fixed-base final diff, repository standards and acceptance | Apply .agents/rules/verification.md against a fixed base; resolve required findings at their owning layer, identify any exact blockers and report executed checks/skips without invented acceptance | No unresolved required finding/check; documentation–code discrepancies reported, and only evidence-backed unrelated findings use the existing follow-up route |
| Diff hygiene | Whole change | `git diff --check` | Exit 0 |
| Planning routes | Active artifact placement and canonical lifecycle | `python3 .agents/scripts/verify_artifacts.py --root .` | Active dated artifacts and canonical planning routes are valid |
| Lifecycle closure | This contract and its source design | Keep units unchecked until their implementation evidence exists; after all required acceptance and integration, archive this plan under docs/history/plans with its filename; move the source design only when its own lifecycle is complete | No premature completed status or acceptance claim; no active-link registry or implementation report becomes policy truth |
