---
schema: architecture-design/v4
date: 2026-11-29
commit: b6e52782d78bbbb1fcc736efad75cff6d63faf38
branch: main
disposition: READY_FOR_CONTRACT
outcome: R-001
---

# Design: Nested subsystems and local layers without HTML

## Basis

### Sources

| ID | Kind | Locator | Use |
| --- | --- | --- | --- |
| S-001 | user | user request | Requested model extension, subsequent exclusion of HTML, protection of concurrent metrics work, engineering constraints, approval of one new JSON response format, and the instruction to finish the recommended design without another blocking interview |
| S-002 | repository | `AGENTS.md` | Repository authority and acceptance boundaries |
| S-003 | repository | `docs/spec/requirements.md` | Existing policy, query, ownership, and export behavior |
| S-004 | repository | `docs/spec/architecture.md` | Plan, Inspection, CLI, and Bootstrap responsibilities |
| S-005 | repository | `docs/spec/acceptance.md` | Direct verification seams and current scope |
| S-006 | repository | `contracts/README.md` | Canonical contract bundle and evidence limits |
| S-007 | repository | `contracts/json/decision.md` | Public versions, predicates, pointers, and transport |
| S-008 | repository | `contracts/json/policy.schema.json` | Current closed policy dialect |
| S-009 | repository | `contracts/json/public-result.schema.json` | Closed public result structure |
| S-010 | repository | `contracts/json/export-diagnostics.schema.json` | Separate Mermaid diagnostic transport |
| S-011 | repository | `lib/src/plan/plan.dart` | Current immutable model and shared dependency predicates |
| S-012 | repository | `lib/src/plan/policy_definition.dart` | Policy values and original module indices |
| S-013 | repository | `lib/src/plan/policy_schema.dart` | Central closed-shape admission |
| S-014 | repository | `lib/src/plan/policy_loader.dart` | Normalization, semantic admission, pointers, cancellation, and publication |
| S-015 | repository | `lib/src/inspection/assessment.dart` | Application of the Plan predicate to acquired facts |
| S-016 | repository | `lib/src/inspection/inspection.dart` | Acquisition, revalidation, and incomplete-report ordering |
| S-017 | repository | `lib/src/cli/cli.dart` | Public query and export composition |
| S-018 | repository | `lib/src/cli/invocation.dart` | Existing centralized argument grammar |
| S-019 | repository | `lib/src/cli/cli_output.dart` | Single CLI envelope and version owner |
| S-020 | repository | `lib/src/cli/mermaid.dart` | Existing declared-only projection |
| S-021 | repository | `README.md` | Current command guidance and pinned release compatibility route |
| S-022 | repository | `docs/planning/README.md` | Active artifact placement |
| S-023 | repository | `docs/planning/FOLLOW_UPS.md` | Existing accepted future-work inventory |
| S-024 | repository | `contracts/compatibility/delivery.md` | Installation authority and its current version and compatibility promises |

### Source Coverage

| Kind | Sources or none |
| --- | --- |
| prior_design | none |
| research | none |
| plan | none |
| user | S-001 |
| repository | S-002, S-003, S-004, S-005, S-006, S-007, S-008, S-009, S-010, S-011, S-012, S-013, S-014, S-015, S-016, S-017, S-018, S-019, S-020, S-021, S-022, S-023, S-024 |
| other | none |

### Evidence

| ID | Source | Locator | Observed fact |
| --- | --- | --- | --- |
| E-001 | S-003 | `lines 11-15` | Policy v1 declares flat modules, rejects unknown fields, and combines direct allows with exact public targets. |
| E-002 | S-004 | `lines 5-10` | Plan owns policy decisions; Inspection owns evidence; CLI owns transport and composition. |
| E-003 | S-004 | `lines 19-26` | The loader alone constructs production Plans from normalized validated values; the query model has no acquisition dependency. |
| E-004 | S-011 | `lines 25-38` | Ownership classifies exclude before scope and returns a module owner from owns. |
| E-005 | S-011 | `lines 100-127` | Module permission is same-owner or a direct allows edge; cross-owner file permission additionally checks exact public membership. |
| E-006 | S-012 | `lines 35-54` | Each module carries an integer policyIndex alongside its immutable policy values. |
| E-007 | S-013 | `lines 6-56` | Root admission is closed and supports only policy version 1. |
| E-008 | S-013 | `lines 137-167` | A module admits only the existing required fields and optional contracts. |
| E-009 | S-014 | `lines 255-271` | The loader builds a private Plan view and completes ownership and public validation before returning it. |
| E-010 | S-014 | `lines 274-349` | Allows, owns, and public diagnostics derive original /nodes/i pointers from policyIndex. |
| E-011 | S-015 | `lines 197-229` | Inspection invokes the shared file predicate and currently reconstructs allows or public diagnostic pointers from module indices. |
| E-012 | S-016 | `lines 110-168` | Assessment precedes input recheck; changed inputs make the report incomplete while previously acquired findings remain. |
| E-013 | S-007 | `lines 7-9` | Public result keys are fixed for schema version 1; incompatible shapes require an independent result version increment. |
| E-014 | S-009 | `lines 238-289` | Module detail has a closed public shape without hierarchy fields. |
| E-015 | S-009 | `lines 496-511` | The current module-query reason vocabulary does not include a layer denial. |
| E-016 | S-008 | `lines 1-115` | The policy schema admits only version 1 with root-level module definitions and no additional properties. |
| E-017 | S-010 | `lines 1-11` | Mermaid diagnostics have their own envelope with schema version 1. |
| E-018 | S-018 | `lines 3-25` | Read commands and their flags are admitted by one existing argument grammar. |
| E-019 | S-017 | `lines 23-64` | CLI completes invocation admission before dispatch and calls Inspection for check. |
| E-020 | S-017 | `lines 193-225` | The allows route projects a shared Plan decision into the command payload. |
| E-021 | S-019 | `lines 130-149` | A single CLI envelope projection currently emits schema version 1. |
| E-022 | S-020 | `lines 3-19` | Mermaid renders module declarations and raw direct allows, using a policy hash and deterministic generated IDs. |
| E-023 | S-006 | `lines 17-30` | Contract amendments require manifest maintenance; finite fixtures do not establish compiler or platform behavior. |
| E-024 | S-002 | `lines 3-6` | Repository specifications and contracts must agree before dependent work. |
| E-025 | S-002 | `lines 23-29` | Behavior changes require TDD, separate standards and acceptance review, and actual acceptance before closure. |
| E-026 | S-005 | `lines 15-22` | Plan, Inspection, and CLI have distinct observable verification seams. |
| E-027 | S-003 | `lines 64-67` | Current compatibility text promises policy and public schema version 1 and separates measured platform acceptance. |
| E-028 | S-004 | `lines 64-73` | Policy loading retains accepted-byte identity and cancellation ordering before and after Plan publication. |
| E-029 | S-003 | `line 50` | Existing export is a flat declared-only Mermaid graph rather than observed use or nested structure. |
| E-030 | S-021 | `lines 21-25` | Users can retain a pinned earlier release instead of upgrading a consumer immediately. |
| E-031 | S-022 | `lines 10-12` | Direct dated files in the active designs directory register themselves without an index edit. |
| E-032 | S-023 | `line 16` | The current follow-up inventory has an Items heading with no accepted entries. |
| E-033 | S-005 | `line 64` | Hierarchy and HTML are outside the existing v1 acceptance scope. |
| E-034 | S-024 | `lines 3-5` | The delivery contract identifies the current preview and policy and result schema versions as 1. |
| E-035 | S-024 | `lines 44-48` | The delivery migration text promises compatible policy and JSON layouts and versions, with no existing-policy migration. |

### Requirements

| ID | Kind | Statement | Basis | Open shape |
| --- | --- | --- | --- | --- |
| R-001 | outcome | Extend the architecture model with nested responsibility-bearing subsystems and local ordered-layer dependency checks while retaining one module owner per owned file; define YAML, Plan behavior, queries, inspection, export posture, compatibility, and direct acceptance for that extension, and provide an effort estimate and an implementation dependency order once the representation is selected. | S-001, E-001, E-002 | The selected containment encoding is owned by D-004; incidental internal identifiers and decomposition are not mandated. |
| R-002 | user_decision | Exclude HTML visualization from the current design scope. | S-001 | A future viewer and its presentation choices remain outside this design. |
| R-003 | user_decision | Use one new public JSON response format in the next release, accepting that existing JSON-consuming scripts may need updates even when their input policy remains v1. | S-001, E-013, E-014, E-015, E-017, E-021, E-030, E-034, E-035 | Internal serializer organization remains free; a second legacy writer is not required. |
| R-004 | user_decision | This authoring session may write only its active design artifact and must not modify the parallel agent's metrics work or any implementation, tests, contracts, configuration, or other documentation. | S-001, E-031 | Future implementation requires its own bounded contract; existing concurrent changes are not repair scope. |
| R-005 | repository_rule | Prefer the smallest complete change at its owning layer and one source of truth; duplicated state requires a concrete need, explicit invariant, and direct validation. | S-001, E-002, E-003 | Local algorithms and file decomposition may vary inside accepted ownership boundaries. |
| R-006 | repository_rule | Keep policy admission and dependency decisions in Plan, factual acquisition and completeness in Inspection, and grammar, envelopes, and rendering in CLI. | E-002, E-003, E-018, E-019 | No new shared model bucket or public embedding interface is required. |
| R-007 | constraint | Preserve v1 policy semantics and existing lexical ownership, exact public, direct-permission, evidence-retention, cancellation, and Mermaid transport behavior except for explicitly versioned response changes under R-003. | E-001, E-004, E-005, E-007, E-008, E-009, E-010, E-012, E-016, E-020, E-022, E-027, E-028, E-029 | The new policy dialect may add hierarchy and local layers; v1 inputs are not silently rewritten. |
| R-008 | repository_rule | Update affected normative authorities coherently before dependent implementation or release and verify behavior through the owning seams; fixtures are not execution evidence. | E-023, E-024, E-025, E-026 | Test implementation and future execution partition remain local tactics. |
| R-009 | user_decision | Complete the recommended design after the containment trade-off has been presented, delegating the remaining representation selection to the author rather than requiring another user interview. | S-001 | The author must preserve the stated trade-off and the accepted scope; this is not a verbatim user mandate for a particular field spelling or internal decomposition. |

## Candidate Analysis

- Comparison: `two_or_three`
- Result: `selected F-001`
- Result basis: F-001, F-002, M-001, M-002, M-003, M-004, M-005, M-006, M-007, M-008, M-009, M-010, M-011, R-009, P-001, P-002

### Forms

| ID | Form | Hard constraints | Main trade-off | Basis |
| --- | --- | --- | --- | --- |
| F-001 | Keep root-level module definitions and add separate subsystem definitions with one parent reference on each entity; normalize both into the existing Plan owner. | pass | Selected by the author under R-009: preserves existing module definitions and /nodes/i consumers, accepting named-parent, wrong-kind-parent, and parent-cycle admission. This is a delegated trade-off, not strict dominance. | R-001, R-005, R-006, R-007, R-009, E-006, E-010, E-011, E-033 |
| F-002 | Encode modules and subsystems as nested definitions and normalize the structural containment into the same Plan owner. | pass | Structural nesting removes invalid named-parent references and cycles but requires nested definition grammar, flattening, and general original-location provenance across existing diagnostics. | R-001, R-005, R-006, R-007, R-009, E-006, E-010, E-011, E-033 |

### Material-Obligation Delta

| ID | Material obligation | F-001 | F-002 | Independent authority |
| --- | --- | --- | --- | --- |
| M-001 | R-001 | yes | yes | R-001 |
| M-002 | Validate named parent references, reject a module used as a parent, and detect containment cycles before interpreting local layer membership. | yes | no | R-009 |
| M-003 | Admit and flatten nested module definitions while retaining the original locations of every definition. | no | yes | none |
| M-004 | Replace module-index-only provenance with general source locations in the loader and its diagnostic consumers for the nested dialect. | no | yes | none |
| M-005 | R-003 | yes | yes | R-003 |
| M-006 | R-006 | yes | yes | R-006 |
| M-007 | R-007 | yes | yes | R-007 |
| M-008 | R-002 | yes | yes | R-002 |
| M-009 | R-004 | yes | yes | R-004 |
| M-010 | R-008 | yes | yes | R-008 |
| M-011 | R-005 | yes | yes | R-005 |

### Future Pressures

| ID | Pressure | Basis | Treatment | Closure refs | Accepted cost or risk |
| --- | --- | --- | --- | --- | --- |
| P-001 | The original request included a future HTML architecture map. | S-001, R-002 | deferred | D-001 | A later viewer needs a separate design; this outcome does not prebuild graphs, public graph APIs, retained assessed edges, or Report snapshots. |
| P-002 | Repeated dependency checks may eventually make hierarchy evaluation cost material. | R-001, E-005, E-011, E-032 | deferred | D-003 | Repeated eligible module pairs could benefit from O(A) memo state, but the selected form accepts O(H) walks per fact. No measured workload budget is supplied; a demonstrated budget reopens that choice. |

## Decision Register

### D-001 — Bound the delivery
- Concerns: `out_of_scope`
- Lock: Apply R-002 and R-004. Exclude HTML, hierarchical visualization, graph aggregation, observed-export options, effective-neighbor list APIs, inherited permission rules, new analysis languages, persistent result caches, and edits to concurrent metrics work. Existing Mermaid remains the export surface defined by D-009.
- Open: Internal implementation decomposition and any future separately authorized viewer design remain open.
- Basis: R-002, R-004, R-005, E-029, E-031, E-033
- Form: F-001
- Realizes: M-008, M-009
- Depends on: none
- Contract targets: `scope`, `durable_impact`
- Rationale: Removing HTML removes its data-retention and rendering requirements as well; speculative preparation would enlarge the accepted outcome.

### D-002 — Emit one versioned response format
- Concerns: `compatibility`
- Lock: The new release emits public JSON schema_version 2 for every ordinary response, including policy-v1 queries, init, early failures, and the separate Mermaid diagnostic envelope. Policy version and result version remain independent. Preserve existing statuses, exit mapping, envelope identity, exact accepted-byte hashes, nullable legacy tool-version keys, and streams. D-007 defines the added payloads. Consumers update strict schema and version handling before upgrading the CLI or retain the previous pinned release. No legacy JSON writer or automatic policy migration is introduced.
- Open: Internal serializer decomposition and release identifier remain local decisions; neither may introduce a second response dialect.
- Basis: R-003, R-007, E-013, E-014, E-015, E-017, E-021, E-027, E-030
- Form: F-001
- Realizes: M-005
- Depends on: none
- Contract targets: `compatibility`, `acceptance`, `evidence`, `verification`, `durable_impact`
- Rationale: The user explicitly accepted JSON-consumer migration for one maintained response format. The existing v1 compatibility promise must be amended rather than silently reinterpreted.

### D-003 — Keep owners and invocation-local state
- Concerns: `form`, `owner`, `source_of_truth`, `dependency`, `state_data`
- Lock: Extend the existing Plan, Inspection, and CLI owners. Plan holds normalized immutable modules, subsystems, parent relationships, layer order, and original policy locations. Derive ID, immediate-child, and local-rank indexes once for that Plan; they are read-only views of its declarations, never independently updated truth. All construction precedes publication; queries read without mutation; the Plan and indexes end with their invocation or check. Ancestor and LCA lookup walk parents, without persistent caches, all-pairs permission matrices, or retained per-fact assessments. Inspection keeps factual acquisition and report ownership. CLI owns argument admission, envelopes, and projections. Preserve current import direction; no adapter, shared model bucket, public Dart embedding API, or Report-to-Plan coupling is added.
- Open: Index representation, helper names, file decomposition, and iterative traversal mechanics are implementation tactics within those owners.
- Basis: R-001, R-005, R-006, E-002, E-003, E-005, E-011, E-018, E-019
- Form: F-001
- Realizes: M-006, M-011
- Depends on: none
- Contract targets: `classification`, `owner`, `source_of_truth`, `dependency`, `state_data`, `acceptance`, `evidence`, `verification`, `unit_family`, `durable_impact`
- Rationale: For N entities, L layer memberships, H depth, A direct declarations, F facts, and W owns patterns, added state is O(N+L), with L at most N. Forest and membership validation are linear; an ancestry or applicable layer decision costs O(H), adding at most O(FH) to current ownership work. A bounded pair memo could reduce repeated layer walks to O(AH+F) with O(A) state; it is deferred under P-002, not claimed useless. Ancestor tables alone do not eliminate LCA work and retain O(NH) data. A query should not eagerly evaluate all declared pairs. These are algorithmic bounds, not benchmarks or new runtime guarantees.

### D-004 — Declare a flat, versioned hierarchy
- Concerns: `in_scope`, `policy`
- Lock: Keep closed policy v1 unchanged. Add closed policy v2 with required version, projects, scope, exclude, nodes, and subsystems; version is integer 2 and the five collections are arrays. Existing project and module fields retain their types and meaning. A module may additionally declare parent. A subsystem requires id and nonempty responsibility and may declare parent and layers; owns, public, allows, and contracts are not subsystem fields. Parent, when present, is a non-null identifier naming a subsystem; omission means the implicit root. Module and subsystem IDs share the existing case-sensitive ASCII grammar and unique namespace; project IDs remain separate. Subsystems may contain modules and subsystems and may be empty. Scope and physical ownership remain independent of containment and compiler-project assignment. Only modules own paths and publish exact files. Existing unowned-file reporting remains; no directory inference, ownership inheritance, or subsystem permission expansion occurs. Retain the existing EMPTY_PLAN condition based on project and module counts, even when empty subsystem declarations exist.
- Open: User-chosen entity IDs, hierarchy depth, responsibilities, and internal type names remain free. The public arrays and field semantics are fixed by this decision.
- Basis: R-001, R-007, R-009, E-001, E-004, E-006, E-007, E-008, E-010, E-016, E-033
- Form: F-001
- Realizes: M-001
- Depends on: D-003
- Contract targets: `scope`, `policy`, `acceptance`, `evidence`, `verification`, `durable_impact`
- Rationale: Under the user's instruction to finish, the author selects F-001 to reuse current module definitions and diagnostic addresses. Named-parent admission in M-002 is an acknowledged cost; F-002 would remove it but change grammar and provenance throughout the current loader and assessment consumers. The user delegated completion, rather than literally prescribing the parent spelling.

### D-005 — Admit the whole forest and local partition before publication
- Concerns: `policy`, `negative_proof_fixture`, `recognition`, `atomicity`
- Lock: Plan's existing YAML and closed-shape boundary owns all hierarchy admission; do not add a second scanner. Parse and type-check first, then validate IDs, parent references and the acyclic parent forest, then semantic layer membership. All v1 diagnostic admission and precedence remain unchanged. In v2, modules are processed before subsystems for shared-ID admission: existing duplicate modules keep DUPLICATE_NODE_ID at the later /nodes/i/id; duplicate or module-colliding subsystem IDs use DUPLICATE_ARCHITECTURE_ID at the later /subsystems/i/id. Unknown parent uses UNKNOWN_SUBSYSTEM_ID and a module used as parent uses PARENT_NOT_SUBSYSTEM, both at the entity's original parent field. A self-parent or longer cycle uses SUBSYSTEM_PARENT_CYCLE at the parent field of the least original subsystem index participating in any cycle. If present, layers is a nonempty ordered array of groups requiring only id and members; layer IDs use the existing identifier grammar and are unique locally. Each members array is nonempty, contains identifier strings, and together the groups partition all immediate children exactly once. Empty layers or members are POLICY_SCHEMA_INVALID at that array. In original subsystem/group/member order, duplicate layer IDs use DUPLICATE_LAYER_ID at the second id; unknown member IDs use UNKNOWN_ARCHITECTURE_ID, known nonchildren including grandchildren use LAYER_MEMBER_NOT_CHILD, and repeated members use DUPLICATE_LAYER_MEMBER, each at its original member position. After valid members in that subsystem, an omitted child uses LAYER_MEMBERSHIP_INCOMPLETE at /subsystems/i/layers. An empty subsystem is valid with layers omitted; it cannot supply a valid nonempty partition. Preserve original positions despite sorting. Invalid admission returns invalid_policy with no exposed Plan and no adapter or export write. Private construction is not publication: all fallible normalization, validation, and existing reference probes finish before the existing final cancellation/publication boundary. Test-only invalid trees remain fixtures and never become production allowlists or identities.
- Open: Cycle-detection and membership algorithms, private validation helpers, and normalization storage are local tactics. No overall ordering between unrelated errors is promised beyond the stated stages and original-order selection.
- Basis: R-001, R-005, R-007, R-009, E-007, E-008, E-009, E-010, E-016, E-028
- Form: F-001
- Realizes: M-002
- Depends on: D-004
- Contract targets: `policy`, `negative_proof_fixture`, `recognition`, `atomicity`, `acceptance`, `evidence`, `verification`, `durable_impact`
- Rationale: Missing rank is rejected rather than silently exempting a child from an ordered scope. A mixed ordered/unrestricted-peer mode would be a new feature; restructuring responsibility is not presented as a free equivalent. Forest validity is required before interpreting membership, and failed admission cannot leak a partially valid policy.

### D-006 — Compose explicit permission, local order, and public targets
- Concerns: `policy`
- Lock: Layers omitted means no local ordering. For distinct modules, find their lowest common ancestor subsystem and the two immediate child branches containing them. If it is the implicit root or has no layers, the layer gate passes; otherwise it passes exactly when the source branch's zero-based layer index is less than or equal to the target's. Thus the inline YAML layers: [{id: upper, members: [A]}, {id: lower, members: [B]}] permits A to depend on B by order, not the reverse. Same-layer and skipped-layer directions pass. Module permission is same owner, or direct allows AND this gate; paths additionally require the exact target public file across owners. Different-owner precedence is missing direct allows, layer denial, then private target. A layer denial has reason layer_not_allowed and check code LAYER_DEPENDENCY_NOT_ALLOWED at the original /subsystems/i/layers of that LCA. Plan supplies the applicable denial pointer, including existing source allows and target public pointers; success and undetermined ownership have null pointers. Contradictory raw allows stays valid conjunctive policy without an extra warning; declared-cycle warnings still inspect the raw declared graph. Permissions are directed and nontransitive, without inherited grants, overrides, or permission expansion. A single layer preserves the previous allows/public predicate. Moves recalculate the governing LCA and require membership updates; moves within the same outer branch preserve that outer comparison. For S with layers [X,Y], X containing layers [x_base,x_detail], and Y containing y, declared/public x_detail to x_base is denied by X, x_detail to y is allowed by S, and y to x_detail is denied by S. Layer names in different subsystems are never compared.
- Open: Parent-walk implementation and diagnostic message prose may vary; direction, scope, reasons, and applicable pointer do not.
- Basis: R-001, R-005, R-007, E-005, E-010, E-011
- Form: F-001
- Realizes: none
- Depends on: D-005
- Contract targets: `policy`, `acceptance`, `evidence`, `verification`, `durable_impact`
- Rationale: Above the LCA both modules occupy one child branch, so any common ancestor ordering compares equal ranks. Below it the target is outside the source frame or vice versa. Evaluating all common frames therefore reduces to the LCA without inheritance. A denial pointer explains the governing scope before code exists without requiring a CLI client to reconstruct this rule.

### D-007 — Expose targeted policy context without new graph APIs
- Concerns: `policy`, `recognition`
- Lock: Keep owner and node counts module-only and preserve existing node catalogue pagination. Add nullable parent_id and ancestor_ids to node details; ancestors run outermost to immediate parent, excluding the implicit root. Existing allows and allowed_dependents remain raw declared neighbors, explicitly documented as such; no effective-neighbor lists are added. allows IDs remains module-only and paths remains policy-only; expose D-006's result and add nullable rule_pointer to both modes. Add subsystem [ID] with existing global root and read-policy options. Without ID return mode catalogue, complete ID-sorted subsystems rows {id,responsibility,parent_id}, and total. With ID return mode id and subsystem {id,responsibility,parent_id,ancestor_ids,children,layers}; children are ID-sorted {id,kind,responsibility} with kind module or subsystem, without recursive expansion. Layers is null when absent or the declared ordered [{id,members}] groups with each members list ID-sorted. Unknown or module-kind subsystem ID returns UNKNOWN_SUBSYSTEM_ID, error/2, null payload. Subsystem path/pagination options, extra operands, and unsupported flags are usage_error/64 in the existing central grammar before side effects. The implicit root has no query ID. For v1, module ancestry is empty, parent is null, and the subsystem catalogue is empty. Queries retain complete JSON plus LF, root/policy/hash identity, stable ordering, and no source, resolver, or SDK acquisition beyond existing policy/reference loading.
- Open: Public help prose and private projection helpers may vary within the fixed fields, kind vocabulary, and transport semantics.
- Basis: R-001, R-003, R-006, R-007, E-014, E-015, E-018, E-019, E-020, E-021
- Form: F-001
- Realizes: none
- Depends on: D-002, D-006
- Contract targets: `policy`, `recognition`, `acceptance`, `evidence`, `verification`, `durable_impact`
- Rationale: A separate subsystem route preserves the meaning of module catalogues and file owners. The single-pair allows route already answers effective permission; duplicating bulk lists or a new graph result is unnecessary without HTML.

### D-008 — Preserve Inspection lifetime and failure precedence
- Concerns: `order`, `temporal`
- Lock: Inspection keeps its current load, discovery, evidence suppression, assessment, input-recheck, and completeness sequence. Use the shared D-006 decision and pointer without a second evaluator. For known local targets retain excluded, outside-scope, and unowned target diagnoses before owned-source policy evaluation; SOURCE_UNOWNED remains independent. Emit one principal boundary diagnosis per retained fact with its source span/project and the chosen pointer. Uniformly apply it to all currently supported reliable edge kinds. Keep fact/report structure and distinct violation, unknown, warning, and tool-error arrays. Incomplete/2 dominates known violations while retaining them; late input changes do not trigger policy reload, a second assessment, or deletion of independently retained findings. Existing cancellation callbacks and accepted-byte hash ordering remain unchanged: before Plan publication cancellation returns the existing load error with no Plan, after publication check remains incomplete with acquired findings. New hierarchy processing is pure synchronous admission, with no new await, callback, external call, guard, or write. Reentrant or interleaved cancellation is observed at existing boundaries; no instantaneous synchronous preemption or atomic filesystem snapshot is promised.
- Open: Internal result mapping and focused test setup may vary; adapter acquisition, timing guarantees, and Report retention do not expand.
- Basis: R-001, R-006, R-007, E-011, E-012, E-019, E-025, E-026, E-028
- Form: F-001
- Realizes: none
- Depends on: D-006
- Contract targets: `order`, `temporal`, `acceptance`, `evidence`, `verification`, `durable_impact`
- Rationale: The change is a policy extension at the existing seam, not a new inspection pipeline or per-edge snapshot service.

### D-009 — Keep declared Mermaid and v1 bootstrap
- Concerns: `compatibility`
- Lock: Mermaid retains flat module declarations and only raw direct allows, without subsystem nodes, effective or observed edges, new flags, or new statuses. Keep v1 Mermaid text stable. For v2 label it as declared allows before layer restrictions so a blocked raw edge is not presented as effective permission. Keep the exact policy hash, deterministic IDs, escaping, stdout/file separation, separate JSON diagnostics, explicit overwrite, and existing write-failure guarantees. D-002 changes the diagnostic envelope version only. Bootstrap continues generating the current valid v1 policy and the same two startup files without automatic migration or changes to filesystem safety.
- Open: The precise v2 caption wording is free if its pre-layer, declared-only meaning is explicit.
- Basis: R-001, R-002, R-007, E-001, E-017, E-022, E-029
- Form: F-001
- Realizes: M-007
- Depends on: D-002, D-006
- Contract targets: `compatibility`, `acceptance`, `evidence`, `verification`, `durable_impact`
- Rationale: The current export contract is declared-only. Hierarchical rendering is a separate visual capability excluded by the bounded delivery; subsystem context is available through D-007.

### D-010 — Sequence durable authority, migration, and acceptance
- Concerns: `migration_retirement`, `order`
- Lock: Carry every transition in I-001 through I-014 into the future contract. Agree the v2 normative dialect, result schema, and migration notice before activating their consumers; establish the shared Plan semantics before CLI and Inspection integration; release only with direct acceptance of the versioned routes. Existing v1 policy support is retained, not retired. Users may manually migrate a v1 document by changing version to 2 and adding subsystems: [], then adding parents and layers; this first conversion preserves policy semantics. Retire schema-version-1 emission in the new CLI only after every ordinary and export response path has moved to D-002 and matching acceptance proves no mixed envelopes. The previous pinned release remains the legacy response route; no duplicate current schema owner or migration daemon is added. Keep contract schemas, reference semantics, fixtures, and the derived manifest coherent; generated inventory certifies bundle identity, not behavior. Preserve the existing bootstrap and installation mechanism.
- Open: Future contract execution partition and calendar scheduling remain free; this design locks dependency and publication order rather than implementation units or commit sequence.
- Basis: R-001, R-003, R-008, E-013, E-023, E-024, E-025, E-027, E-030
- Form: F-001
- Realizes: M-010
- Depends on: D-004, D-005, D-006, D-007, D-008, D-009
- Contract targets: `migration_retirement`, `order`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: With one repository-familiar developer and unchanged Dart adapters, the planning estimate is 5–9 engineer days: 1–2 for contract/version work, 2–3 for Plan and policy queries, 1–2 for Inspection integration, and 1–2 for cross-route acceptance. This is an estimate, not measured execution or a calendar commitment. Fixture migration and real installed-route preparation are the main uncertainties; added analyzer work or visualization reopens scope.

## Impact Register

### I-001 — Product scope and compatibility
- Action: update
- Surface: `docs/spec/requirements.md`
- Required by: D-001, D-002, D-004, D-005, D-006, D-007, D-008, D-009
- Resulting authority: D-001, D-002, D-004, D-005, D-006, D-007, D-008, D-009
- Contract requirement: Replace the current blanket no-hierarchy and schema-1-only promises with explicit v1/v2 policy semantics, the no-HTML boundary, JSON2 migration, declared-only Mermaid, and preserved inspection guarantees.

### I-002 — Owning architecture
- Action: update
- Surface: `docs/spec/architecture.md`
- Required by: D-003, D-005, D-008
- Resulting authority: D-003, D-005, D-008
- Contract requirement: Extend the existing Plan responsibility and query descriptions for hierarchy, admission, and shared rule pointers while preserving dependencies, cancellation publication, Inspection lifetime, and absence of viewer state.

### I-003 — Direct acceptance boundaries
- Action: update
- Surface: `docs/spec/acceptance.md`
- Required by: D-001, D-005, D-006, D-007, D-008, D-009, D-010
- Resulting authority: D-001, D-005, D-006, D-007, D-008, D-009, D-010
- Contract requirement: Add hierarchy/layer and JSON2 acceptance at existing seams, remove only the hierarchy exclusion, keep HTML excluded, and distinguish finite fixtures from real compiler, process, and installed-platform evidence.

### I-004 — Contract route and version summary
- Action: update
- Surface: `contracts/README.md`
- Required by: D-002, D-010
- Resulting authority: D-002, D-010
- Contract requirement: Identify policy-v1/v2 admission and the single JSON2 writer, preserve the bundle route map and evidence limits, and explain the compatibility route without creating a second live result authority.

### I-005 — Exact machine semantics
- Action: update
- Surface: `contracts/json/decision.md`
- Required by: D-002, D-004, D-005, D-006, D-007, D-008, D-009, D-010
- Resulting authority: D-002, D-004, D-005, D-006, D-007, D-008, D-009, D-010
- Contract requirement: Own the exact new YAML dialect, diagnostics, directions and scopes, query payloads and grammar, raw-neighbor meaning, version2 transport, and manual migration while retaining every unchanged v1 policy and check guarantee.

### I-006 — Closed policy dialects
- Action: update
- Surface: `contracts/json/policy.schema.json`
- Required by: D-004, D-005, D-010
- Resulting authority: D-004, D-005, D-010
- Contract requirement: Admit closed v1 and v2 variants without admitting hierarchy keys in v1; keep cross-reference and partition semantics in the normative contract and production loader rather than treating shape validation as sufficient.

### I-007 — JSON2 command results
- Action: update
- Surface: `contracts/json/public-result.schema.json`
- Required by: D-002, D-007, D-008, D-010
- Resulting authority: D-002, D-007, D-008, D-010
- Contract requirement: Describe one result schema version2, the subsystem command, required nullable hierarchy and rule-pointer fields, new layer denial, and preserved status, identity, count, and report structure.

### I-008 — JSON2 export diagnostics
- Action: update
- Surface: `contracts/json/export-diagnostics.schema.json`
- Required by: D-002, D-009, D-010
- Resulting authority: D-002, D-009, D-010
- Contract requirement: Change only the result version for the existing Mermaid diagnostic envelope; do not add HTML, observed-export modes, or new content-bearing failure statuses.

### I-009 — Independent reference semantics
- Action: update
- Surface: `contracts/json/entrypoint_oracle.dart`
- Required by: D-005, D-006, D-010
- Resulting authority: D-005, D-006, D-010
- Contract requirement: Extend the finite policy-only reference to the admitted hierarchy and conjunctive rule cases, preserving v1 cases; keep independent expected outcomes instead of deriving expectations from the production predicate.

### I-010 — Public conformance validation
- Action: update
- Surface: `contracts/json/validate_contract.dart`
- Required by: D-002, D-005, D-006, D-007, D-008, D-010
- Resulting authority: D-002, D-005, D-006, D-007, D-008, D-010
- Contract requirement: Validate JSON2 shapes and linked semantic consistency for the new queries and layer diagnostics while preserving deterministic counts, pointers, source context, and incomplete-report distinctions.

### I-011 — Finite conformance examples
- Action: update
- Surface: `contracts/json/fixtures/` and `contracts/json/fixture-index.json`
- Required by: D-002, D-004, D-005, D-006, D-007, D-008, D-010
- Resulting authority: D-002, D-004, D-005, D-006, D-007, D-008, D-010
- Contract requirement: Carry independent valid and invalid hierarchy, truth-table, query, and report examples, migrate expected result envelopes to2, and preserve policy1 semantic cases without copied production-owned value inventories.

### I-012 — Derived bundle identity
- Action: update
- Surface: `contracts/manifest.json`
- Required by: D-010
- Resulting authority: D-010
- Contract requirement: Regenerate the existing bundle inventory and hashes only after the normative and fixture transitions; retain its derived identity role rather than claiming behavioral or execution proof.

### I-013 — User migration and usage
- Action: update
- Surface: `README.md`
- Required by: D-001, D-002, D-004, D-006, D-007, D-009, D-010
- Resulting authority: D-001, D-002, D-004, D-006, D-007, D-009, D-010
- Contract requirement: Explain the new optional workflow, first-to-later layer direction, policy-v1 retention, manual policy2 conversion, subsystem queries, JSON-client migration or release pinning, and unchanged no-HTML Mermaid scope without asserting unexecuted acceptance.

### I-014 — Delivery-version and migration guarantees
- Action: update
- Surface: `contracts/compatibility/delivery.md`
- Required by: D-002, D-004, D-010
- Resulting authority: D-002, D-004, D-010
- Contract requirement: Update the new release's version summary and compatibility guarantees to distinguish retained policy-v1 admission, optional policy-v2 conversion, and the JSON2 consumer migration. Keep the SDK Git installation mechanism, prior-release pinning route, filesystem and platform limits, publication authorization, and required measured acceptance unchanged; do not retain a blanket JSON-layout/version compatibility promise for the new CLI.

## Assurance Register

### A-001 — Single policy owner and immutable lifetime
- Verifies: R-005, R-006, D-003/owner, D-003/source_of_truth, D-003/dependency, D-003/state_data
- Claim: All policy consumers observe one immutable loaded hierarchy and rule owner for their invocation.
- Failure: A query mutates membership, an index diverges from declarations, or CLI, Inspection, or an adapter independently decides layer permission.
- Oracle: Compare repeated queries and real Inspection outcomes against an independent policy table, verify mutations cannot change a published Plan, and inspect changed owners and direct imports for policy/acquisition direction.
- Proxy risk: A helper-count or file-layout assertion can pass while the actual consumers use a second predicate.
- Evidence constraints: Use observable Plan and report results plus actual dependency inspection; do not require private type names, an exact helper count, or a copied inventory as truth.
- Architecture seam: loadPlan and returned Plan queries, Inspection.check, and CLI.run.

### A-002 — Complete hierarchy admission and unchanged ownership
- Verifies: R-001, R-007, D-004/policy, D-005/policy, D-005/negative_proof_fixture, D-005/recognition, D-005/atomicity
- Claim: Invalid forests, memberships, and ownership declarations never publish a Plan; valid future paths preserve module-only ownership.
- Failure: A cycle, wrong-kind parent, grandchild member, duplicate or omitted member, empty layer, or overlapping ownership is accepted or produces a pointer based on sorted rather than original positions.
- Oracle: Submit independently specified valid and invalid policies through loadPlan, assert exact failure codes and original pointers with no Plan, and query future files under valid nested policies including exclude, outside-scope, unowned, empty subsystem, and sealed-module cases.
- Proxy risk: Testing only a finite schema bypasses semantic parent and ownership validation.
- Evidence constraints: Include malformed types and v1 hierarchy-key rejection, multiple possible cycles with deterministic witness selection, and validation before adapter/export effects. Invalid fixture IDs are test data only.
- Architecture seam: Production Plan loader and its published query model.

### A-003 — Conjunctive permission and exact scope
- Verifies: R-001, D-006/policy
- Claim: Module and file decisions obey direct allows, one scoped layer gate, and exact public membership in the specified precedence.
- Failure: A layer grants permission, allows bypasses layer order, a private target is accepted, an outer frame incorrectly constrains one branch, or different local layer names are compared globally.
- Oracle: Independently enumerate all eight direct-allow/layer/public combinations, same-owner and ownership-unknown exceptions, then compute expected sibling, skipped-layer, single-layer, root, and nested-LCA outcomes by hand and compare both query modes and exact governing pointers.
- Proxy risk: Reusing the production traversal to construct expected decisions can reproduce the defect.
- Evidence constraints: Include the three directional nested examples in D-006, moves within and across branches, private targets with both missing allow and layer denial, and no transitive permissions.
- Architecture seam: Returned Plan allows and allowsPaths decisions, exposed through CLI.

### A-004 — Policy-only query transport
- Verifies: R-001, D-007/policy, D-007/recognition
- Claim: Module and subsystem context is complete, deterministic, and available before code exists, without compiler acquisition.
- Failure: A missing SDK prevents a policy query, raw neighbors are labeled effective, root becomes a module owner, a catalogue silently truncates, or invalid subsystem flags reach a source read or write.
- Oracle: Run the actual CLI against future-only policies and absent SDK configuration; compare complete node/subsystem/allows payloads and error modes to independently specified contexts and capture stdout, stderr, and exit code.
- Proxy risk: Calling a private projection function does not establish public grammar or streams.
- Evidence constraints: Cover unknown and wrong-kind IDs, v1 empty ancestry/catalogue, reordered IDs and layers, node pagination, complete JSON plus LF, policy hash, and argument rejection before side effects.
- Architecture seam: CLI.run with temporary roots and captured streams.

### A-005 — Uniform JSON2 compatibility
- Verifies: R-003, D-002/compatibility
- Claim: All JSON response routes use version2 with preserved status, identity, and stream rules independently of policy version.
- Failure: An early failure, init, policy-v1 result, or Mermaid warning emits a legacy envelope or a new mixed-version field shape.
- Oracle: Exercise real ordinary, initialization, invalid-argument, invalid-policy, read/cancellation-error, and export-warning routes and validate complete emitted objects against the new contract with the expected exit code and channel.
- Proxy risk: Checking one version constant does not establish every response producer.
- Evidence constraints: Include both input dialects and errors before policy version is known; inspect old-client migration instructions against those observed responses.
- Architecture seam: CLI.run and its separate export diagnostics.

### A-006 — Real compiler integration and retained findings
- Verifies: R-001, R-007, D-008/order, D-008/temporal
- Claim: Supported reliable Dart dependencies receive the same layer verdict and retain independent violations when discovery or input identity is incomplete.
- Failure: An import/export/part reference bypasses layers, a target-classification violation disappears with an unowned source, or an unresolved/input-changed result erases a known layer finding or becomes clean.
- Oracle: Inspect real prepared Dart projects with public and private cross-layer targets and independent unsupported or unresolved evidence; change a recorded input at the existing recheck boundary and inspect the full returned facts, findings, completeness, and status.
- Proxy risk: Fabricated adapter facts or a policy oracle do not establish real compiler extraction, provenance, or revalidation.
- Evidence constraints: Preserve all currently supported edge-kind acceptance without new language claims; name actual preparations, host, executed cases, and skips. No atomic snapshot or per-edge freshness is inferred.
- Architecture seam: Inspection.check on prepared projects with existing recheck and failure seams.

### A-007 — Cancellation and publication continuity
- Verifies: R-007, D-005/atomicity, D-008/temporal
- Claim: Hierarchy validation cannot expose a partial Plan or bypass existing cancellation and accepted-byte identity rules.
- Failure: Early cancellation returns usable queries or triggers an export write, a cancelled accepted read loses its hash, or cancellation after Plan publication drops acquired findings.
- Oracle: Exercise the existing actual load and check cancellation seams at pre-publication waits and post-publication inspection boundaries; assert Plan availability, exact-byte hash, findings, status, and absence of later adapters or writes as applicable.
- Proxy risk: A pre-completed signal alone does not cover a signal interleaving with a real read or reference probe.
- Evidence constraints: Keep current asynchronous behavior and physical-I/O limits; no instantaneous synchronous validation preemption is claimed.
- Architecture seam: loadPlan with cancellation, Inspection.check, and CLI.run.

### A-008 — Existing export and bootstrap behavior
- Verifies: R-007, D-009/compatibility
- Claim: Model expansion preserves the declared-flat Mermaid and existing initialization safety contracts.
- Failure: A subsystem or effective edge replaces a declared module edge, v1 text changes unexpectedly, v2 labels raw allows as effective, or an export/init overwrites without authorization.
- Oracle: Compare actual Mermaid output for v1 and v2 with independently listed module/direct-edge sets and labels; exercise stdout and file routes, escaping, hash identity, existing target conflicts, and init/dry-run files.
- Proxy risk: Rendering to a string does not establish filesystem or process behavior.
- Evidence constraints: Keep existing regular-file/link and ordinary-working-copy limits; report any partial writes or skipped platform cases honestly.
- Architecture seam: CLI.run and actual export/bootstrap filesystem outcomes.

### A-009 — Schema and semantic contract coherence
- Verifies: I-006, I-007, I-008, I-009, I-010, I-011, I-012
- Claim: The contract bundle describes and validates exactly the selected dialects, response version, and rule semantics, with a current derived inventory.
- Failure: Shape fixtures pass while an invalid forest or incorrect layer verdict is accepted, policy1 admits new keys, a JSON route remains version1, or the manifest certifies stale bytes.
- Oracle: Compare bundle schema and reference results against the independent admission and eight-case semantic examples in A-002/A-003, validate actual CLI outputs, and recompute the existing inventory from its files after all amendments.
- Proxy risk: Schema conformance, manifest hashes, and reference agreement can all pass while production behavior is wrong.
- Evidence constraints: Require both independent expected examples and production module/CLI results; neither generated inventories nor duplicated production constants own semantics.
- Architecture seam: Existing contract runner and actual Plan/CLI conformance routes.

### A-010 — Durable product and migration guidance
- Verifies: I-001, I-004, I-005, I-013
- Claim: Product requirements, canonical machine semantics, route summary, and user guidance agree on retained policy1, the new policy2, JSON2, layer direction, and no-HTML scope.
- Failure: Any current authority still promises only flat policies or JSON1, contradicts layer direction, or describes a viewer or automatic migration that the selected form excludes.
- Oracle: Independently read each changed authority against the selected decisions and observed CLI examples, including manual v1-to-v2 conversion and the previous-release route for old JSON consumers.
- Proxy risk: Link checks or prose-token searches cannot establish semantic agreement.
- Evidence constraints: Inspect the whole affected meaning, including the current compatibility promise; no successful implementation or release claim may be inferred from document edits.
- Architecture seam: Canonical requirements and machine contract with actual CLI behavior as the comparison boundary.

### A-011 — Durable owner and acceptance map
- Verifies: I-002, I-003
- Claim: The architecture and acceptance owners preserve the four-module boundaries and distinguish finite design checks from measured compiler, process, and installed evidence.
- Failure: Documentation assigns the predicate to an adapter, adds an unimplemented graph seam, or treats contract fixtures as proof of real Inspection or platform acceptance.
- Oracle: Compare the updated owner map with changed production dependencies and compare every acceptance claim with its direct seam, preparation, and actual evidence class.
- Proxy risk: A passing documentation lint does not prove owner placement or execution coverage.
- Evidence constraints: Keep unspecified platforms and unexecuted scenarios explicit rather than counted as successful acceptance.
- Architecture seam: Existing module boundaries and published acceptance definitions.

### A-012 — Migration order and installed delivery
- Verifies: R-008, D-010/migration_retirement, D-010/order
- Claim: The new release supports unchanged v1 policies, consistent JSON2, and the same installation route after all consumers and authorities migrate coherently.
- Failure: New consumers activate against stale semantics, old-policy decisions change unintentionally, an installed binary mixes response versions, or only source-tree tests establish delivery.
- Oracle: Exercise an actually installed candidate from a foreign working directory with unchanged v1 and migrated v2 policies, subsystem/node/allows queries, prepared check, and stdout/file Mermaid export; compare observable behavior with the selected contract and independently inspect authority/consumer transition order.
- Proxy risk: Source tests or successful AOT compilation do not establish the installed route; a commit sequence alone does not prove semantic readiness.
- Evidence constraints: Preserve current installation and platform coverage requirements; state the candidate revision, host, executed route, and skips without inferring remote publication or unsupported-platform success.
- Architecture seam: Existing installed CLI and package delivery acceptance.

### A-013 — Delivery authority agrees with the release contract
- Verifies: I-014
- Claim: The delivery contract accurately describes the selected policy and response compatibility of the new release without changing its installation or acceptance boundary.
- Failure: Delivery still promises schema1 or unchanged JSON layouts and versions while the installed candidate emits JSON2, or the migration wording weakens installation/platform requirements.
- Oracle: Independently read the updated version and migration sections against D-002, D-004, D-010 and the observed ordinary/export responses and policy1/policy2 outcomes from A-005 and A-012; check the preserved SDK route and evidence limits against their existing owner.
- Proxy risk: Updating a version token or passing a link check can leave a contradictory migration promise elsewhere in the same contract.
- Evidence constraints: Review the complete affected guarantees, not token parity; distinguish the pinned previous release from the new candidate, and do not claim installation or publication evidence from document changes.
- Architecture seam: Delivery contract and actual installed CLI compatibility behavior.

## Stop Conditions

### H-001 — Ownership or compatibility expansion
- Trigger: Implementation would make a subsystem a file owner, expand or inherit permissions, mix response formats, change v1 policy meaning, or add any excluded viewer/adapter mechanism.
- Invalidates: D-001, D-002, D-004, D-006, D-009
- Resolution requires: Re-enter the affected architecture branch with the actual proposed scope and compatibility delta; do not repair it through a caller workaround or weakened acceptance.

### H-002 — Lifecycle or proof gap
- Trigger: Real compiler, cancellation, recheck, or installed evidence cannot support an assurance, or integration needs a new state/async seam beyond the preserved pipeline.
- Invalidates: D-003, D-005, D-008, D-010, A-006, A-007, A-012
- Resolution requires: Identify the exact evidence or lifecycle conflict and resolve it architecturally before treating the implementation as accepted.

### H-003 — Measured hierarchy work exceeds an accepted budget
- Trigger: A concrete supported workload or profiling result establishes that repeated local-rule walks violate a newly accepted runtime or memory requirement.
- Invalidates: D-003
- Resolution requires: Compare bounded per-pair memoization and other reductions against the measured lifetime and state costs; close ownership and acceptance before adding a cache.

### H-004 — Authority or concurrent-source drift
- Trigger: Changed current owners invalidate an E locator or premise, a normative amendment conflicts with the selected model, or implementation would overwrite parallel metrics work.
- Invalidates: D-003, D-005, D-008, D-010, I-001, I-002, I-005
- Resolution requires: Refresh the affected evidence and integrate the existing owner changes without broadening this design's write authority or silently changing accepted behavior.

## Contract Interface

- Profile: `BEHAVIOR_CHANGE`
- Obligations: `PUBLIC_API_CHANGE`, `SOURCE_OF_TRUTH_SINGULARITY`, `SEQUENCED_MIGRATION_AND_RETIREMENT`, `NEGATIVE_PROOF_AND_FIXTURE_QUARANTINE`, `TEMPORAL_SURFACE_CLOSURE`, `ALL_OR_NOTHING_FAILURE_BOUNDARY`
- ADR Impact: none
- Sources: S-001, S-002, S-003, S-004, S-005, S-006, S-007, S-008, S-009, S-010, S-011, S-012, S-013, S-014, S-015, S-016, S-017, S-018, S-019, S-020, S-021, S-022, S-023, S-024
- Requirements: R-001, R-002, R-003, R-004, R-005, R-006, R-007, R-008, R-009
- Commitments: D-001, D-002, D-003, D-004, D-005, D-006, D-007, D-008, D-009, D-010
- Assurance: A-001, A-002, A-003, A-004, A-005, A-006, A-007, A-008, A-009, A-010, A-011, A-012, A-013
- Impacts: I-001, I-002, I-003, I-004, I-005, I-006, I-007, I-008, I-009, I-010, I-011, I-012, I-013, I-014
- Stops: H-001, H-002, H-003, H-004

## Diagrams

None: D-004 through D-008 state the parent, local-layer, and consumer boundaries directly; a diagram would duplicate those rules without resolving another material question.

## Readiness Matrix

### Architecture Closure

| Concern | Status | Support refs |
| --- | --- | --- |
| owner | closed | D-003 |
| in_scope | closed | D-004 |
| out_of_scope | closed | D-001 |
| source_of_truth | closed | D-003 |
| compatibility | closed | D-002, D-009 |
| order | closed | D-008, D-010 |
| policy | closed | D-004, D-005, D-006, D-007 |
| dependency | closed | D-003 |
| state_data | closed | D-003 |
| migration_retirement | closed | D-010 |
| temporal | closed | D-008 |
| atomicity | closed | D-005 |
| negative_proof_fixture | closed | D-005 |
| recognition | closed | D-005, D-007 |

### Gate Closure

| Gate | Status | Support refs |
| --- | --- | --- |
| Owner-Level Fix | pass | D-003, R-006, E-002, A-001 |
| Ownership | pass | D-003, A-001 |
| Source-Of-Truth Singularity | pass | D-003, A-001 |
| Source-Truth Minimality | pass | D-003, F-001, M-011, A-001 |
| Boundary-Owned Policy | pass | D-004, D-005, D-006, D-007, A-002, A-003, A-004 |
| Dependency Direction | pass | D-003, A-001 |
| Solution Proportionality | pass | F-001, F-002, M-001, M-002, M-003, M-004, M-005, M-006, M-007, M-008, M-009, M-010, M-011, R-001, R-009, R-003, R-006, R-007, R-002, R-004, R-008, R-005 |
| Outcome-Proof Fit | pass | A-002, A-003, A-004, A-006, A-008, A-012 |
| Verification | pass | A-001, A-002, A-003, A-004, A-005, A-006, A-007, A-008, A-009, A-010, A-011, A-012, A-013 |
| Future Pressure | pass | P-001, P-002, H-003 |
| Handoff Consumability | pass | CONTRACT, D-010, H-001, H-002, H-003, H-004 |
| Negative Proof And Fixture Quarantine | pass | D-005, A-002 |
| State/Data Ownership | pass | D-003, A-001 |
| Sequenced Migration And Retirement | pass | D-010, A-012 |
| Temporal Surface Closure | pass | D-008, A-006, A-007 |
| All-Or-Nothing Failure Boundary | pass | D-005, A-002, A-007 |
| Bounded Recognition Scope | pass | D-005, D-007, A-002, A-004 |

## Open Blockers

None
