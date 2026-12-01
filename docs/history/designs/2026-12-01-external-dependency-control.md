---
schema: architecture-design/v5
date: 2026-12-01
commit: 91890bff6dbbba7af1ba43bc9870cfb06c561baa
branch: codex/audit-all-metric-ignores
disposition: READY_FOR_CONTRACT
outcome: R-001
---

# Design: External dependency control

## Basis

### Sources

| ID | Kind | Locator | Use |
| --- | --- | --- | --- |
| S-001 | user | user request | Requested feature, preservation of existing behavior, technical decision delegation and authorization to record the selected design. |
| S-002 | repository | `AGENTS.md` | Repository authority, preparation boundary and acceptance obligations. |
| S-003 | repository | `docs/spec/requirements.md` | Existing policy, inspection and compatibility constraints. |
| S-004 | repository | `docs/spec/architecture.md` | Production owners, allowed directions and observable module seams. |
| S-005 | repository | `contracts/json/decision.md` | Policy admission, diagnostics, evidence admission, public results and revalidation. |
| S-006 | repository | `contracts/json/policy.schema.json` | Existing closed policy shape for both dialects. |
| S-007 | repository | `lib/src/plan/policy_schema.dart` | Runtime closed-shape admission and original diagnostic pointers. |
| S-008 | repository | `lib/src/plan/plan.dart` | Immutable query lifetime and current local permission decisions. |
| S-009 | repository | `lib/src/inspection/dart_packages.dart` | Installed package name and complete origin join. |
| S-010 | repository | `lib/src/inspection/dart_provenance.dart` | Current origin and resolved-target values. |
| S-011 | repository | `lib/src/inspection/dart_target_resolver.dart` | Physical target, SDK proof and public URI projection. |
| S-012 | repository | `lib/src/inspection/dart_flutter.dart` | SDK-package proof and exact embedder lookup. |
| S-013 | repository | `lib/src/inspection/project_evidence.dart` | Request, compiler-neutral facts and project coverage state. |
| S-014 | repository | `lib/src/inspection/dart_adapter.dart` | Project resource lifetime, SDK preparation and terminal evidence return. |
| S-015 | repository | `lib/src/inspection/assessment.dart` | Source ownership, conflict admission, boundary evaluation and repeated evidence. |
| S-016 | repository | `lib/src/inspection/dart_resources.dart` | Traced reads, aliases and listing-only failure history. |
| S-017 | repository | `lib/src/inspection/dart_provenance_inputs.dart` | Existing strict whole-document YAML acquisition. |
| S-018 | repository | `lib/src/inspection/inspection.dart` | Invocation order, ledger merge, final recheck and report publication. |
| S-019 | repository | `lib/src/inspection/observations.dart` | Physical conflict attribution and independent original-row revalidation. |
| S-020 | repository | `contracts/README.md` | Contract authorities, fixture limitations and byte receipt. |
| S-021 | repository | `contracts/compatibility/package-provenance.md` | Local, external and SDK classification obligations. |
| S-022 | repository | `docs/implementation/dart-check.md` | Prepared-project constraints and pinned analyzer integration. |
| S-023 | repository | `docs/implementation/filesystem-io.md` | Supported alias routes and observation-window limitations. |
| S-024 | repository | `docs/spec/acceptance.md` | Direct module, real compiler and process evidence boundaries. |
| S-025 | repository | `contracts/entrypoints/language-notes.md` | Direct references, exports, conditional arms and exclusions. |
| S-026 | repository | `test/dart_package_adversarial_test.dart` | Existing physical-URI alias regression specification. |
| S-027 | repository | `contracts/json/entrypoint_oracle.dart` | Current finite local-edge reference and its boundary. |
| S-028 | repository | `docs/planning/README.md` | Active artifact registration and lifecycle. |
| S-029 | other | `/Users/blackpika/.pub-cache/hosted/pub.dev/analyzer-14.7.0/lib/src/dart/sdk/sdk.dart` | Pinned dependency source for the SDK library mapping algorithm. |

### Source Coverage

| Kind | Sources or none |
| --- | --- |
| prior_design | none |
| research | none |
| plan | none |
| user | S-001 |
| repository | S-002, S-003, S-004, S-005, S-006, S-007, S-008, S-009, S-010, S-011, S-012, S-013, S-014, S-015, S-016, S-017, S-018, S-019, S-020, S-021, S-022, S-023, S-024, S-025, S-026, S-027, S-028 |
| other | S-029 |

### Evidence

| ID | Source | Locator | Observed fact |
| --- | --- | --- | --- |
| E-001 | S-002 | `lines 3-6` | Specifications and contracts are authoritative; preparation and measured acceptance are separate from inspection and implemented behavior. |
| E-002 | S-004 | `lines 5-10` | Plan owns policy predicates; Inspection owns acquisition and reports; the adapter reports facts rather than policy decisions. |
| E-003 | S-004 | `lines 57-64` | Adapter-reachable code can use policy configuration and lexical values but cannot reach policy loading, evaluation, Assessment or Report. |
| E-004 | S-004 | `lines 157-166` | Existing observable seams are loadPlan, Inspection.check, Bootstrap.initialize and CLI.run; the CLI is the supported external interface. |
| E-005 | S-005 | `lines 7-9` | JSON object keys are fixed per schema version, diagnostic codes are extensible, and accepted policy bytes own the exact hash. |
| E-006 | S-005 | `lines 28-37` | Incomplete checks take precedence over violations; invalid policy prevents adapters; post-Plan cancellation retains independently acquired findings. |
| E-007 | S-005 | `lines 49-63` | Source facts, coverage and counts are separate from observed manifests and aliases; all recorded inputs require final revalidation and atomic_snapshot is false. |
| E-008 | S-005 | `lines 96-98` | Both policy dialects reject unknown fields; policy YAML admission rejects duplicate keys and preserves original pointers and lexical path rules. |
| E-009 | S-005 | `lines 153-157` | Diagnostics already carry message, rule_pointer, source_range, project_id and path; fixtures and schemas alone do not establish actual implementation acceptance. |
| E-010 | S-005 | `lines 194-196` | Local boundary precedence is defined independently of source ownership; direct exports and parts share the predicate; unresolved evidence remains incomplete. |
| E-011 | S-005 | `lines 206-218` | Repeated evidence is reconciled before policy admission; named endpoints currently compare kind and identity; physical conflicts invalidate every affected project's facts. |
| E-012 | S-007 | `lines 7-65` | Runtime policy admission currently has no external_dependencies key and reports the original invalid location before publishing Plan. |
| E-013 | S-008 | `lines 29-53` | Plan publishes immutable declarations and invocation-local indexes after loader validation. |
| E-014 | S-008 | `lines 177-245` | Plan owns directed local permission and denial provenance; file checks add ownership and public membership. |
| E-015 | S-009 | `lines 364-405` | One origin classification joins installed target, source and declarations before origin, with a join-local manifest map. |
| E-016 | S-009 | `lines 448-487` | A physical package mapping must agree with the target manifest name; non-package URI spelling does not discard that installed name. |
| E-017 | S-010 | `lines 44-57` | DartProvenance currently retains origin and failure causes but not a proved dependency name. |
| E-018 | S-011 | `lines 80-94` | External and builtin results currently retain URI identity while projecting the proved origin. |
| E-019 | S-011 | `lines 159-182` | SDK builtin proof requires the selected SDK mapping, an existing mapped file and canonical target equality. |
| E-020 | S-012 | `lines 115-133` | Flutter chooses between a proved SDK package and an embedder-mapped Dart library after selected-package and lock checks. |
| E-021 | S-012 | `lines 454-499` | Flutter embedder lookup uses the complete exact Dart identity key and validates target equality and containment; it has no ui-only whitelist. |
| E-022 | S-013 | `lines 34-62` | ProjectRequest carries project configuration and source corpus; direct facts carry a context, directive source and resolved target. |
| E-023 | S-013 | `lines 105-115` | Compiler-neutral named targets currently hold only kind and URI identity. |
| E-024 | S-014 | `lines 46-105` | A project provider exists before SDK preparation; package_roots become compiler includedPaths; evidence and observations are returned after caught preparation failures. |
| E-025 | S-015 | `lines 161-175` | SOURCE_UNOWNED is emitted once per known corpus file independently of dependency policy evaluation. |
| E-026 | S-015 | `lines 196-215` | Affected projects do not admit facts after raw observation conflicts; unaffected project facts remain eligible. |
| E-027 | S-015 | `lines 316-389` | Assessment emits surviving facts and evaluates their boundary; the current boundary returns immediately for nonlocal targets. |
| E-028 | S-015 | `lines 482-518` | Named endpoint comparison and wire projection both currently use kind and identity; wire output has no dependency selector. |
| E-029 | S-016 | `lines 48-67` | The resource provider records actual observations before deduplication and records followed alias routes. |
| E-030 | S-016 | `lines 232-257` | Direct file reads reject nonregular inputs, record accepted bytes or absence and propagate failures without updating the folder-listing failure list. |
| E-031 | S-016 | `lines 285-292` | The compiler listing failure list is appended only by folder child listing. |
| E-032 | S-017 | `lines 12-45` | Existing manifest acquisition reads through DartResources and wraps a strict yaml.loadYaml failure as a typed input failure; it returns no partial parsed document. |
| E-033 | S-018 | `lines 118-184` | Handle retirement precedes project observation merge, conflict-aware assessment and independent recheck; cancellation and unknowns prevent a complete result. |
| E-034 | S-019 | `lines 375-437` | The shared ledger attributes physical and alias conflicts to supplying projects and independently rechecks every original row and hop. |
| E-035 | S-020 | `lines 28-44` | Existing contracts own public shape, assignment and provenance; bundle changes require a refreshed inventory and SHA-256 receipt. |
| E-036 | S-021 | `lines 3-21` | Origins are proven from prepared metadata and actual targets; workspace/path dependencies remain local; SDK spelling alone does not prove builtin origin. |
| E-037 | S-022 | `lines 10-19` | Inspection uses pinned analyzer 14.7.0 and capability admission does not certify arbitrary future SDKs. |
| E-038 | S-023 | `lines 45-60` | Stable distinct routes to the same target are permitted; changes and alias hops require independent revalidation under an observation-window model. |
| E-039 | S-024 | `lines 15-35` | Source, compiler, captured CLI and real process evidence establish different claims; cancellation must be delivered and observed rather than inferred from fixture declarations. |
| E-040 | S-025 | `lines 7-13` | Direct exports and all conditional arms are checked; implicit symbol, transitive API and runtime-loader provenance are outside the existing guarantee. |
| E-041 | S-026 | `lines 620-642` | An existing regression constructs an absolute file URI to an aliased hosted package and expects external classification; this is a test specification, not a recorded run. |
| E-042 | S-027 | `lines 315-338` | The finite edge comparator currently returns no boundary violation for a nonlocal resolution and treats SOURCE_UNOWNED separately. |
| E-043 | S-028 | `lines 8-12` | A direct dated Markdown child of designs is an active artifact without a separately maintained registry entry. |
| E-044 | S-029 | `lines 88-139` | The pinned SDK mapping selects an exact library key from the raw URI prefix before its first slash, then maps any suffix and caches the raw URI mapping. |
| E-045 | S-006 | `lines 1-13` | The policy schema explicitly enumerates dialect versions 1 and 2. |
| E-046 | S-003 | `lines 37-45` | Scope, ownership, reliable origin, partial analysis and project-independent findings are existing bounded inspection requirements. |

### Requirements

| ID | Kind | Statement | Basis | Open shape |
| --- | --- | --- | --- | --- |
| R-001 | outcome | Add module-level permissions and prohibitions for external packages and SDK libraries, exclusive module ownership of an external package, and optional explicitly configured Dart-package pubspec dependency checks; enforce them in check with dependency and rule diagnostics using existing provenance and preserving projects without new rules. | S-001 | Internal type names and file decomposition remain open within the selected owner boundaries. |
| R-002 | user_decision | Record the selected complete solution as an architecture design without weakening the requested outcome; technical implementation choices are delegated to the author. | S-001 | Incidental identifiers, helper count and decomposition are not mandated by the user. |
| R-003 | repository_rule | Keep policy and original denial provenance in Plan, acquisition in the Dart adapter, and admitted-fact evaluation and reporting in Inspection; retain the existing dependency directions and supported seams. | E-002, E-003, E-004 | Private libraries may be organized within those responsibilities without exposing a new embedding interface. |
| R-004 | repository_rule | Preserve actual-target origin proof, including the pinned SDK's successful library mapping semantics, local boundary precedence, project-conflict quarantine, final independent input revalidation, and incomplete-result precedence with independent findings retained. | E-006, E-007, E-010, E-011, E-036, E-044, E-046 | Evidence value representation is open while the factual distinctions and failure boundaries remain fixed. |
| R-005 | constraint | Preserve existing public result shapes, URI identities, CLI grammar and policy-only query projections; support the optional configuration in both current policy dialects without automatic conversion. | S-001, E-005, E-008, E-018, E-045 | Diagnostic wording may vary while exact dependency, selected rule pointer and existing contextual fields remain available. |
| R-006 | exclusion | Do not add symbol or transitive API provenance, dependency-version or source constraints, wildcard or inherited rules, automatic manifest discovery, dependency installation, network work, persistent caches or a new public API. | S-001, E-002, E-004, E-036, E-040 | Future extensions require a separate architecture decision and do not alter this feature's exact-name scope. |
| R-007 | repository_rule | Keep durable product and contract meaning in existing normative owners; update affected authority and its receipt rather than making this active design or fixtures a parallel production authority. | E-001, E-035, E-043 | Existing owner sections and illustrative fixture identifiers may evolve without an additional documentation artifact. |
| R-008 | repository_rule | Verify observable behavior through the owning module seams, independent finite expectations and actual prepared compiler/process routes; a fixture or schema pass does not establish unexecuted implementation or platform behavior. | E-004, E-009, E-039 | Scenario layout and private fault-injection tactics are open if each direct oracle remains effective. |

## Future Pressures

| ID | Pressure | Basis | Treatment | Closure refs | Accepted cost or risk |
| --- | --- | --- | --- | --- | --- |
| P-001 | File-URI aliases and installed targets inside broad repository ownership can hide a package's name if policy is matched against directive spelling. | E-016, E-018, E-036, E-041 | absorbed | D-004, A-004 | Each named fact retains a proved semantic key alongside its existing public URI identity; the two meanings must remain bound to one proof. |
| P-002 | Multiple explicit project or alias bindings can read identical manifest bytes, while each route still needs fresh observation. | E-024, E-029, E-034, E-038 | absorbed | D-005, D-006, A-008, A-014 | Parse once per active normalized binding and retain every real route observation; accept repeated parsing across distinct bindings instead of adding an invocation AST cache. |
| P-003 | SDK or analyzer changes can change how library identities are selected. | E-019, E-021, E-037, E-044 | deferred | D-004, A-004 | Preserve the pinned mapping algorithms and require renewed evidence when they change; do not certify future SDK nomenclature from the current capability bound. |

## Decision Register

### D-001 — Owners and scope of the extension
- Concerns: `form`, `owner`, `in_scope`, `dependency`, `source_of_truth`
- Lock: This is a behavior extension to check. Plan owns the sole module-use and declaration-name policy predicates, validated immutable rules and denial provenance. The adapter acquires compiler and manifest facts using configuration values only. Assessment evaluates admitted facts and Report retains diagnostic ordering and existing public serialization responsibilities. External dependencies do not become architecture nodes or allows edges. New policy values and evidence remain in their current owning modules; adapter-reachable code gains no policy-evaluation capability. The executable module-direction authority remains the existing repository verifier rather than a copied feature-specific privilege list.
- Open: Private method, value and coherent library decomposition within the existing four owners; no exact helper or class count is required.
- Basis: R-001, R-002, R-003, E-002, E-003, E-004, E-027
- Depends on: none
- Contract targets: `classification`, `owner`, `scope`, `dependency`, `source_of_truth`, `unit_family`, `durable_impact`
- Rationale: The missing boundary is Assessment's current nonlocal early return; moving policy into the adapter would mix proof and permission and duplicate the existing Plan authority.

### D-002 — Closed configuration and immutable rule state
- Concerns: `policy`, `recognition`, `state_data`
- Lock: Add optional root external_dependencies in both dialects with only optional modules, owners and packages fields. modules is a mapping from existing module ID to a closed rule set with optional allow and deny string arrays. owners maps package selectors to one existing module ID. packages is an array of closed bindings containing project, root and at least one of dependencies or dev_dependencies; those two fields contain the same rule-set form with bare names. A policy selector is exactly package:name or dart:library, with a case-sensitive ASCII name or library token matching [A-Za-z_][A-Za-z0-9_]*; owners admits only package selectors. No trimming, coercion, subpath, query, fragment, encoded token or wildcard is recognized. Plan validates shape and references before publication, normalizes root as a repository-relative directory, requires lexical equality or containment in a configured root of the named Dart project, and rejects repeated normalized project/root bindings. Validation does not read manifests or acquire an SDK. List duplicates normalize at the first original occurrence. Primary normalized rule state is a nullable immutable allow index and an immutable deny index, keyed by exact name and retaining the original RFC6901 pointer; module and owner indexes refer to the same immutable policy generation. There is no separately synchronized normalized list, persistent cache or mutable policy update. State is created during one successful load, stays stable across later source/file mutation and ends with that Plan generation. Unrecognized configuration fails closed at its original pointer under existing Plan admission diagnostics.
- Open: Concrete immutable index and pointer value types, validation helper names and local traversal tactics preserving current validation precedence outside the new block.
- Basis: R-001, R-003, R-005, E-008, E-012, E-013, E-045
- Depends on: D-001
- Contract targets: `policy`, `recognition`, `state_data`, `acceptance`, `verification`, `durable_impact`
- Rationale: One optional root block keeps module-use, exclusivity and package declarations together without changing node or project query shapes. Exact indexes combine membership and original provenance rather than copying rule state.

### D-003 — Permission semantics and principal denial
- Concerns: `policy`
- Lock: Omitted allow is unrestricted; a present empty allow permits no matching direct dependency; deny takes precedence over allow. An inactive rule set has omitted allow and empty or omitted deny. For an owned source and proved nonlocal target, Plan first rejects a package whose assigned owner differs from the source module, next an exact deny match, then an absent entry in a present allow. Owner assignment restricts use and never grants permission to its own module. Emit one principal policy diagnostic per admitted direct occurrence before existing exact-value deduplication. Owner mismatch points to its owners mapping entry, explicit deny to its first original deny element, and a closed-allow miss to the allow field, including an empty list. Missing allow causes no denial. Apply module rules only to that module, without subsystem inheritance. Keep SOURCE_UNOWNED as the existing source-level violation without inventing module permissions or an extra module-rule verdict. Proven local dependencies, even with an owner-listed package name, continue through the local predicate; unresolved targets remain unknown. Declaration-name rules use the same allow/deny semantics for the selected manifest section but never use module owners or module-use permissions. Check every supported reliable direct fact, including export, each conditional arm and applicable part relations; implicit language imports and consumer-to-exported-symbol edges are not synthesized.
- Open: Internal decision-reason names and diagnostic sentence wording; the selected principal reason and policy location are fixed.
- Basis: R-001, R-003, R-004, E-010, E-014, E-025, E-036, E-040
- Depends on: D-002
- Contract targets: `policy`, `acceptance`, `evidence`, `durable_impact`
- Rationale: A single predicate prevents owner grants, closed lists and prohibitions from producing conflicting decisions or caller-specific precedence.

### D-004 — Carry proved semantic identity through existing evidence
- Concerns: `source_of_truth`, `state_data`, `recognition`
- Lock: Every proved external or builtin result carries an internal immutable dependency key in addition to its existing URI identity. Obtain a package key from the installed mapping/manifest name only after the complete existing Pub origin join, or from the validated Flutter SDK-package proof. For an ordinary SDK mapping retain the exact raw library prefix actually selected before the first slash by the successful pinned SDK lookup, after the existing mapped-file and canonical-equality checks. For a Flutter embedder retain the full exact key from its successful embedded_libs lookup, including any already admitted nonstandard Dart identity; dart:ui is not a whitelist. Keep the distinct proof algorithms distinct. Propagate this key through provenance, resolved targets and compiler-neutral named facts without a second origin join, additional classifier reads, or reconstruction from directive spelling in Assessment. The configuration token grammar does not add an origin-admission regex or remove already admissible facts; a proved key that cannot match a configured literal still fails a closed allow. Name and URI are created from the same successful proof, remain immutable and end with their existing invocation evidence. Repeated semantic endpoint comparison includes the key before fact admission, so disagreement is withheld rather than deduplicated as identical public URI evidence. Local and unresolved variants do not acquire a fabricated nonlocal key.
- Open: Internal key representation and constructor organization; identity propagation must not require a new public resolution field or compiler capability in Assessment.
- Basis: R-001, R-003, R-004, R-005, E-011, E-015, E-016, E-017, E-018, E-019, E-020, E-021, E-023, E-028, E-041, E-044
- Depends on: D-001, D-002
- Contract targets: `source_of_truth`, `state_data`, `recognition`, `acceptance`, `evidence`, `verification`, `durable_impact`
- Rationale: URI parsing loses proven names for physical aliases, replacing public identity changes old evidence, and repeating provenance in Assessment violates direction and repeats acquisition. Carrying an already proved value satisfies all three boundaries.

### D-005 — Explicit manifest acquisition and section evidence
- Concerns: `in_scope`, `state_data`, `recognition`
- Lock: An active package binding selects exactly root/pubspec.yaml for its named project, independently of source scope, exclusions, source ownership or compiler context existence. Nested roots are permitted because compiler package_roots can include an entire workspace. Project attribution comes from the explicit binding; overlapping projects or stable aliases do not select an arbitrary winner and each distinct configured binding retains its own constraints and observations. Pass relevant immutable acquisition configuration through ProjectRequest. In DartAdapter admission, read each active binding once before SDK preparation through that project's existing DartResources and the existing strict YAML acquisition path. Do not create a second provider or alter compiler listing-failure history. Decode one whole document before admitting section evidence. A missing or unreadable file, nonmapping document or whole-document syntax/duplicate-key error yields no trusted declaration rows for that manifest. After successful decoding, inspect active dependencies and dev_dependencies independently: absent or null is empty; nonmapping is unknown without suppressing the other section; a non-string or invalid-token entry name is unknown while independently valid names survive. Declaration values do not determine name permission. Record compiler-neutral binding, path, section and dependency-name rows plus independent acquisition unknowns in ProjectEvidence, without fake contexts, SourceCells or source edges. Complete rows survive subsequent runtime failure; SDK completeness requirements for the overall project remain unchanged. Mutable acquisition collections append only completed evidence, Assessment consumes eligible rows, and no manifest bytes or parsed YAML cache is retained beyond that binding's decode. Empty rules and inactive-only bindings perform no extra manifest read. dependency_overrides and pubspec_overrides retain their existing import-provenance role and never grant declaration permission.
- Open: Compiler-neutral row representation, local error descriptions and manifest diagnostic ranges; a null range is permitted while logical path, binding and section attribution remain available.
- Basis: R-001, R-003, R-004, E-007, E-015, E-022, E-024, E-029, E-030, E-031, E-032, E-036, E-038
- Depends on: D-002, D-003
- Contract targets: `scope`, `state_data`, `recognition`, `acceptance`, `evidence`, `verification`, `durable_impact`
- Rationale: Source-driven or per-edge acquisition misses unused declarations and source-empty packages. Explicit nested bindings add no recursive discovery, retain project attribution and reuse the existing read/observation owner.

### D-006 — Cancellation, conflict admission and publication order
- Concerns: `order`, `temporal`, `state_data`
- Lock: Manifest work is a prefix of the existing project provider's emission order, not a second invocation pass. Check cancellation before and after each binding's read, parse and selected-section admission, and yield to the event loop between bindings so delivered cancellation can be observed. Stop issuing later manifest work after cancellation; completed rows remain eligible, and skipped active bindings are represented as unknown work rather than empty sections. Synchronous work already issued is not preempted. Manifest failures are caught as declaration-analysis unknowns without setting the compiler discovery-failure counter. Runtime preparation and extraction keep their existing failure and cancellation guards. After every returned handle's terminal close and detachment, merge providers in existing project order and actual local emission order. Both declaration rows and source facts of raw-conflicted projects are withheld before policy evaluation; unaffected rows and findings remain. Reconcile repeated semantic keys before direct-fact policy admission. Final recheck independently observes every acquired row and alias, including a manifest read followed by parse or SDK failure. A late change or unfinished recheck makes the result incomplete without erasing already retained independent findings. No partial report is exposed at an event-loop yield or callback, no user code is invoked, no policy is mutated, and only the existing terminal report/CLI publication follows final completeness projection.
- Open: Placement of local acquisition-result builders and cancellation diagnostic aggregation; an aggregate must identify all skipped active bindings without inventing successful work.
- Basis: R-003, R-004, E-006, E-011, E-024, E-026, E-029, E-030, E-031, E-033, E-034, E-038
- Depends on: D-004, D-005
- Contract targets: `order`, `temporal`, `state_data`, `acceptance`, `evidence`, `verification`, `durable_impact`
- Rationale: Existing conflict and recheck semantics already own freshness. Keeping manifest observations in that lifetime preserves their failures without introducing synchronization or weakening independent compiler findings.

### D-007 — Public compatibility and durable authority
- Concerns: `compatibility`, `source_of_truth`
- Lock: Keep the current JSON schema version, response fields, source-fact URI identities, CLI grammar and node/allows graph/file projections. Add EXTERNAL_DEPENDENCY_NOT_ALLOWED for module allow/deny failure, EXTERNAL_DEPENDENCY_OWNED_BY_OTHER for owner mismatch, PACKAGE_DEPENDENCY_NOT_ALLOWED for declaration allow/deny failure and PACKAGE_DEPENDENCY_ANALYSIS_FAILED for unknown selected-manifest work. Use the existing diagnostic fields: exact dependency and selected owner/rule or section in message, original policy rule_pointer, source directive path/range or logical manifest path, and project_id. Rule pointers for declaration denial follow the selected package binding's section and the same deny-element or allow-field convention; analysis unknowns identify the affected binding/section. Preserve existing deterministic ordering, deduplication, policy hash and exit precedence. No active new rules means no extra manifest acquisition, changed classification, changed query projection or changed permission result; different policy bytes still have different real hashes. Older binaries reject the new unknown policy field, so document the required binary upgrade for opt-in use, without automatic policy conversion, legacy writer, installation change or data/schema migration. The Impact Register owns the complete future authority updates; current normative owners remain authoritative and this design supplies no competing lasting rule catalogue. There is no existing ADR to supersede in the affected source set and this extension creates no separate ADR authority.
- Open: Diagnostic prose, recovery hints and illustrative examples within existing transport constraints; no new response field is required.
- Basis: R-001, R-005, R-007, E-005, E-006, E-007, E-008, E-009, E-018, E-028, E-035
- Depends on: D-002, D-003, D-004, D-005, D-006
- Contract targets: `compatibility`, `source_of_truth`, `acceptance`, `evidence`, `verification`, `durable_impact`
- Rationale: Existing extensible diagnostics express the requested dependency and rule without client shape migration. Additive policy admission extends the current owners instead of introducing another policy dialect or documentation authority.

### D-008 — Direct proof and fixture quarantine
- Concerns: `negative_proof_fixture`
- Lock: Verify the selected policy and evidence boundaries through the existing module seams with independent finite decision expectations, genuine prepared Dart origins and real CLI/process evidence as applicable. Invalid states include unknown selectors/references, malformed manifests, contradictory proved keys, skipped active bindings and changed input aliases; each must fail at its production-owning boundary without fabricated clean coverage. Fixture names, paths, pins and expected outcomes remain test evidence and cannot create production recognition branches, package privilege allowlists, a copied SDK catalogue or a second policy decision engine used at runtime. Finite contract comparison is an independent specification rather than a call into the production predicate. Preserve current test-only internal module privileges as their own enforcement concern; the new user-policy feature does not replace them or promote their list to product truth.
- Open: Test scenario organization, fixture preparation reuse and private fault-injection tactics; implementation does not gain a new public testing API.
- Basis: R-003, R-007, R-008, E-004, E-009, E-035, E-039, E-041, E-042
- Depends on: D-001, D-002, D-003, D-004, D-005, D-006, D-007
- Contract targets: `negative_proof_fixture`, `acceptance`, `evidence`, `verification`, `durable_impact`
- Rationale: Schema and finite fixtures alone cannot detect bypasses in physical resolution or certify cancellation and executable output. Test-only values must remain consumers of production meaning.

### D-009 — Boundaries of the selected feature
- Concerns: `out_of_scope`
- Lock: Apply R-006 without expanding discovery, compiler capabilities, module grants, installation or the supported public API. The existing explicit direct-reference guarantee remains the boundary; an implicit language dependency or a type re-export does not create a new consumer-to-origin edge. No mutation or irreversible external effect is added and no existing storage format, writer, production owner or public seam is retired.
- Open: A later feature may propose a separately reviewed extension; it cannot be included as a condition for completing this design.
- Basis: R-006, E-002, E-004, E-007, E-036, E-040
- Depends on: D-001
- Contract targets: `scope`
- Rationale: The requested import, exclusivity and declaration controls are complete within existing reliable direct facts and explicit manifests; broader reachability and dependency management solve different outcomes.

## Impact Register

### I-001 — Public normative semantics
- Action: update
- Surface: `contracts/json/decision.md`, policy shape, check evaluation, repeated semantic endpoints, declaration evidence and diagnostic sections.
- Required by: D-002, D-003, D-004, D-005, D-006, D-007
- Resulting authority: D-007
- Contract requirement: Record the selected optional grammar, principal decisions and pointers, internal key equivalence, manifest admission/completeness, unchanged JSON2 shape and opt-in upgrade posture in the existing public contract before treating new check outcomes as accepted behavior.

### I-002 — Policy schema admission
- Action: update
- Surface: `contracts/json/policy.schema.json`, optional external_dependencies and its closed nested values in both existing dialect branches.
- Required by: D-002, D-007
- Resulting authority: D-002
- Contract requirement: Express the coarse selected shape and token admission while retaining existing path authority and all absent-feature policy behavior; semantic reference and normalized-binding checks remain Plan responsibilities.

### I-003 — Product requirement boundary
- Action: update
- Surface: `docs/spec/requirements.md`, policy and bounded check behavior.
- Required by: D-001, D-003, D-005, D-007
- Resulting authority: D-007
- Contract requirement: Describe the three controls and their explicit activation, evidence boundary and compatibility; clarify that existing node/allows projections continue to answer local graph/file questions.

### I-004 — Architecture ownership
- Action: update
- Surface: `docs/spec/architecture.md`, Plan policy, adapter evidence and Assessment ownership descriptions.
- Required by: D-001, D-004, D-005, D-006, D-007
- Resulting authority: D-001
- Contract requirement: Record the semantic key and declaration-evidence lifetimes and their placement within existing acquisition, conflict and report owners, without adding another shared model or I/O authority.

### I-005 — Acceptance coverage
- Action: update
- Surface: `docs/spec/acceptance.md`, module seams and required evidence families.
- Required by: D-007, D-008
- Resulting authority: D-008
- Contract requirement: Require independently observable policy, physical origin, manifest, cancellation, conflict and no-rule preservation evidence while distinguishing actual source/compiler/process/platform runs from finite scenario declarations.

### I-006 — Provenance transport contract
- Action: update
- Surface: `contracts/compatibility/package-provenance.md`, proved package and SDK identity transport.
- Required by: D-004, D-007
- Resulting authority: D-004
- Contract requirement: Explain that existing successful joins also retain the semantic dependency key, without changing origin categories, trusting spelling, adding metadata authenticity claims or changing public URI identity.

### I-007 — Dart integration guidance
- Action: update
- Surface: `docs/implementation/dart-check.md`, prepared origin and selected manifest acquisition guidance.
- Required by: D-004, D-005, D-006, D-007
- Resulting authority: D-007
- Contract requirement: Distinguish optional raw declaration-name checks from effective import provenance and preserve SDK failure, parsing, alias observation and cancellation boundaries.

### I-008 — Contract route documentation
- Action: update
- Surface: `contracts/README.md`, extension overview and verification route descriptions.
- Required by: D-007, D-008
- Resulting authority: D-007
- Contract requirement: Link the extended existing normative owners and their direct verification limits without duplicating selector lists, decisions or a new contract authority.

### I-009 — Independent finite contract evidence
- Action: update
- Surface: `contracts/json/entrypoint_oracle.dart`, `contracts/json/fixtures/` and `contracts/json/fixture-index.json`, finite policy/dependency comparisons and registered illustrative cases.
- Required by: D-003, D-007, D-008
- Resulting authority: D-008
- Contract requirement: Extend independent finite expectations for exact external and declaration-name rules, precedence and pointers, keeping compiler identity proof and physical-URI joins in real Inspection evidence rather than reconstructing them from wire spelling.

### I-010 — Contract bundle receipt
- Action: update
- Surface: `contracts/manifest.json`, contract inventory, artifact revision and byte hashes.
- Required by: D-007, D-008
- Resulting authority: D-007
- Contract requirement: Refresh the existing receipt only after all bundle content changes are final; receipt consistency does not replace semantic or runtime acceptance.

### I-011 — Plan executable policy authority
- Action: update
- Surface: `lib/src/plan/`, existing policy admission, immutable values and pure permission/query owners.
- Required by: D-001, D-002, D-003
- Resulting authority: D-001
- Contract requirement: Implement the selected optional policy and sole pure decisions at Plan's boundaries, retain original pointers and absent-feature semantics, and keep exact-key state within one immutable generation.

### I-012 — Dart proof and acquisition authority
- Action: update
- Surface: `lib/src/inspection/`, existing Dart provenance, target resolution, directive extraction, adapter and compiler-neutral evidence owners.
- Required by: D-001, D-004, D-005, D-006
- Resulting authority: D-001
- Contract requirement: Carry proof-derived dependency keys and acquire explicit manifest rows in the existing project lifetime, preserving all origin admission, compiler capabilities, failure history and observation obligations.

### I-013 — Inspection decision and report integration
- Action: update
- Surface: `lib/src/inspection/assessment.dart` and `lib/src/inspection/inspection.dart`, admitted evidence evaluation and final report projection.
- Required by: D-001, D-003, D-004, D-005, D-006, D-007
- Resulting authority: D-001
- Contract requirement: Apply Plan decisions to admitted source and declaration evidence, include semantic keys in repeated reconciliation, preserve project-conflict withholding and final recheck, and emit the selected diagnostics through the existing report fields.

## Assurance Register

### A-001 — Owner and dependency boundaries
- Verifies: D-001/owner, D-001/dependency, D-001/source_of_truth, I-011, I-012, I-013
- Claim: Policy authority remains in Plan and compiler/manifest acquisition does not gain access to policy evaluation, loading or reporting.
- Failure: The feature implements a second policy predicate in acquisition, sends compiler capabilities into Assessment or bypasses the current owner boundaries.
- Oracle: Inspect the actual production dependency graph and decision/data flow against the existing module-direction authority, and exercise decisions through the current Plan and Inspection seams.
- Proxy risk: Passing policy examples alone cannot show which owner makes the decision; a copied capability list could agree with itself.
- Evidence constraints: Reuse the current canonical graph enforcement without copying its exact privileges; include new and disconnected production libraries and direct consumers. Behavioral evidence remains separately required.
- Architecture seam: Existing Plan loading/query boundary and compiler-neutral ProjectEvidence handoff into Assessment.

### A-002 — Configuration recognition and immutable policy generation
- Verifies: D-002/policy, D-002/recognition, D-002/state_data, I-002, I-011
- Claim: Both dialects admit precisely the selected optional shape, reject invalid new fields/references/paths at original locations and publish stable immutable rule values only after validation.
- Failure: A malformed selector is accepted, an alias-normalized duplicate binding is silently chosen, an invalid module/project reference reaches acquisition, or later collection/file mutation changes a loaded decision.
- Oracle: Independently construct accepted and rejected policy inputs and observe schema admission, loadPlan diagnostics and repeated returned Plan decisions before and after attempted mutation or later file changes.
- Proxy risk: Schema acceptance cannot prove semantic reference/normalization checks; source shape alone cannot prove immutable observable decisions.
- Evidence constraints: Cover both dialects, missing versus empty allow, first duplicate pointers, unknown properties/IDs, escaped pointers, nested lexical roots and normalization-equivalent bindings without stat or SDK acquisition.
- Architecture seam: Existing policy schema and loadPlan returning an immutable Plan.

### A-003 — Module use and exclusive ownership decisions
- Verifies: R-001, D-003/policy, I-011, I-013
- Claim: Every admitted direct nonlocal use receives the selected owner, deny and closed-allow predicate with one principal denial and the exact responsible pointer.
- Failure: Another module directly uses an exclusively assigned package, an owner bypasses its own empty allow or deny, an allow overrides a prohibition, or a local/unresolved target is reinterpreted as an external policy decision.
- Oracle: Compare Plan and actual Inspection outcomes with an independently written finite decision table spanning owner match/mismatch/absence, omitted/empty/matching allow, deny overlap, source ownership and proved target kind.
- Proxy risk: Calling the production predicate to compute expected results would conceal a shared error; an import-only example misses exports and conditional arms.
- Evidence constraints: Include exact pointers and principal code, every supported direct fact kind with a proved nonlocal endpoint, all conditional arms, local same-name workspace/path targets and independent SOURCE_UNOWNED behavior.
- Architecture seam: Plan's pure nonlocal-use predicate consumed by Inspection.check.

### A-004 — Proof-bound semantic identity and repeated evidence
- Verifies: D-004/source_of_truth, D-004/state_data, D-004/recognition, I-012
- Claim: Dependency keys are created by existing successful physical origin proofs, survive the evidence handoff and distinguish contradictory repeated endpoints without changing public identity or origin admission.
- Failure: A physical-URI alias bypasses a package prohibition, SDK suffix handling selects the wrong library, a valid non-ui embedder identity is lost, a missing join becomes permitted, or incompatible keys are published under one matching URI.
- Oracle: Use genuinely prepared hosted/Git/workspace/path/Flutter projects and actual compiler-resolved targets with independently known package/library identities; compare direct-import and physical-alias rule outcomes and exercise repeated compatible/conflicting semantic-key evidence at the existing handoff.
- Proxy risk: URI spelling, cache directory names, schema fixtures and a copied SDK name list do not prove actual target identity.
- Evidence constraints: Retain public URI identities, canonical proofs, missing/contradictory metadata behavior and independent local/SDK facts. Cover ordinary SDK subpaths and exact Flutter embedder keys according to their different mapping algorithms; do not add a token whitelist to provenance.
- Architecture seam: Existing successful provenance-to-target-to-DirectNamedTarget handoff and terminal repeated-evidence admission.

### A-005 — Declaration permissions independent of source use
- Verifies: R-001, D-003/policy, D-005/state_data, D-005/recognition, I-012
- Claim: Selected active manifest sections are checked by declaration name even when no source imports the dependency or no source file exists; declarations neither grant module use nor inherit module owner rules.
- Failure: An unused forbidden declaration is missed, a nested package is skipped, a dev section is checked under the wrong rules, or an override grants permission.
- Oracle: Observe Inspection.check on explicitly selected manifests with controlled declared names, independently known section membership and source presence/absence, comparing actual violations to the finite rule table.
- Proxy risk: Source-edge counts or compiler imports do not certify declaration enumeration; inferred effective dependency origin does not represent the raw selected section.
- Evidence constraints: Include dependencies and dev_dependencies independently, SDK/path/workspace declarations, overlapping explicit projects, absent/null sections and disagreement between allowed declarations and forbidden module use. Preserve empty source and edge counts rather than inventing context facts.
- Architecture seam: Explicit manifest acquisition rows in ProjectEvidence and Plan's pure declaration predicate.

### A-006 — Manifest parse and failure isolation
- Verifies: D-005/state_data, D-005/recognition, I-012
- Claim: Whole-document failures produce no trusted rows for that manifest, while successful parsing permits independent section/entry results and other reliable work survives.
- Failure: A duplicate-key document yields invented trusted declarations, a bad dependencies section hides a valid dev violation, or a missing manifest erases another manifest/source finding.
- Oracle: Observe actual check diagnostics, retained violations and completeness for unreadable/missing/nonregular inputs, document and section failures, invalid keys and independent valid controls in the same invocation.
- Proxy risk: Supplying predecoded maps bypasses the YAML failure boundary; testing only one bad manifest cannot demonstrate independent retention.
- Evidence constraints: Use actual traced file/YAML reads and distinct controls; whole-document syntax/duplicate-key failures must not claim section salvage. Include SDK failure after completed manifest reads without claiming an SDK-free complete overall check.
- Architecture seam: Existing strict YAML reader and adapter return of compiler-neutral evidence after preparation failure.

### A-007 — Delivered cancellation and safe continuation
- Verifies: D-006/order, D-006/temporal, D-006/state_data, I-012
- Claim: Delivered cancellation stops later configured work without losing completed evidence or exposing a clean intermediate result; manifest failures do not poison compiler discovery history.
- Failure: A skipped active binding is treated as empty, work resumes after the signal is observed, a completed declaration finding disappears on SDK failure, or a manifest read fault becomes a compiler listing gap.
- Oracle: Deliver cancellation at actual observable acquisition boundaries, then examine the real attempted-work trace, final retained findings, unknown binding attribution and incomplete result alongside an independent compiler control.
- Proxy risk: A precompleted signal or source-only synthetic fixture cannot certify delivery during active acquisition; waiting on a counter unrelated to the actual read can misattribute the boundary.
- Evidence constraints: Include cancellation before, between and after completed binding work, failure before SDK admission, zero-source projects and existing post-Plan cancellation behavior. Synchronous in-progress reads/parses are not claimed to be preemptible; actual evidence must distinguish source/private faults from real process signal coverage.
- Architecture seam: Existing invocation cancellation signal, adapter admission and terminal Inspection report.

### A-008 — Conflict withholding and independent recheck
- Verifies: D-006/order, D-006/temporal, D-006/state_data, I-013
- Claim: Manifest input conflicts join the existing project quarantine before evaluation, and every acquired manifest/alias remains subject to final independent recheck including failed acquisition paths.
- Failure: A conflicted project's declarations are evaluated, an alias row is dropped as duplicate, a change that later reverts is hidden, or failed parsing/preparation omits an acquired input from revalidation.
- Oracle: Cause controlled manifest-byte and alias-route changes within real observation windows and observe the actual raw supplier/route rechecks, withheld affected-project findings, retained unaffected controls and incomplete report.
- Proxy risk: Final hash equality alone misses intermediate conflicts; a deduplicated public input table does not prove every original row was rechecked.
- Evidence constraints: Include distinct stable aliases with compatible bytes, contradictory aliases/projects, post-assessment changes and recheck failure. Use actual raw observation/recheck evidence rather than requiring atomic snapshot semantics or recomputing a clean surviving subset.
- Architecture seam: Existing ordered ObservedInputs merge, Assessment conflict gate and terminal recheck.

### A-009 — Existing transport and no-rule preservation
- Verifies: D-007/compatibility, R-005, I-013
- Claim: New violations use the existing diagnostic envelope and precedence, while absent or inactive rules preserve old acquisition, classification and query/result shapes.
- Failure: The feature changes JSON schema_version, adds required response fields, alters URI identities or node/allows results, reads an unselected manifest, changes no-rule permissions, or emits clean/negative instead of incomplete under simultaneous unknown evidence.
- Oracle: Compare actual captured CLI responses and process exits for matched prepared projects with no new rules, inactive blocks and active rule violations; independently check schemas, rule pointers, spans, identity hashes and status precedence.
- Proxy risk: Schema validity alone cannot certify the correct dependency/rule or no-extra-read behavior; different policy bytes legitimately produce different hashes.
- Evidence constraints: Preserve both dialects and public counts, include exact source and manifest attribution, clean stdout/stderr, active violations with simultaneous unknowns and old-tool rejection of the new opt-in key as a documented compatibility boundary. Report actual process/host coverage separately.
- Architecture seam: CLI.run and the installed check command consuming the existing Report writer.

### A-010 — Negative cases remain fixture-only evidence
- Verifies: D-008/negative_proof_fixture
- Claim: Invalid states are rejected at their owning production boundary and test-specific names or paths never become production recognition or privilege rules.
- Failure: Only a blessed fixture package is recognized, a test constant becomes a production SDK allowlist, or a finite expected result overrides actual provenance.
- Oracle: Exercise equivalent accepted/rejected cases under independently varied ordinary package/module/path names and review actual production decisions and dependencies against their normative owners.
- Proxy risk: A passing copied inventory or parser of fixture prose can merely certify the same duplicated truth.
- Evidence constraints: Keep preparation pins and fault substitutions outside production semantics; actual origin proof and direct predicate outcomes are the oracle, not a specific internal helper shape or scenario filename.
- Architecture seam: Existing production configuration/provenance boundaries and externally observable module tests.

### A-011 — Durable normative agreement
- Verifies: D-007/source_of_truth, I-001, I-003, I-004, I-005, I-006, I-007, I-008
- Claim: Each affected durable document describes its owning part of the same selected behavior and leaves policy meaning at the existing normative owners.
- Failure: The contract and requirements disagree on closed allow or overrides, architecture assigns policy to the adapter, guidance promises source/SDK-independent complete checks, or the design remains a required second rule catalogue.
- Oracle: Compare every affected normative statement with its owning contract, actual implemented module boundary and direct behavior evidence, resolving concrete discrepancies at the appropriate owner.
- Proxy risk: Link validation, prose parsers and textual equality do not establish semantic agreement or implemented behavior.
- Evidence constraints: Treat schema as coarse admission, decision text as semantic authority, source/compiler/process acceptance as measured evidence and this design as temporary architecture input; do not manufacture implementation claims during documentation updates.
- Architecture seam: Existing specification and contract authority boundaries.

### A-012 — Independent finite reference remains bounded
- Verifies: I-009
- Claim: Finite contract expectations independently cover the selected name-rule algebra and diagnostic provenance without claiming compiler or physical-origin proof.
- Failure: Expected outcomes call production decisions, a wrong owner/deny/allow pointer passes the finite comparator, or a file-URI name is guessed from wire spelling.
- Oracle: Challenge the independent table/comparator with deliberately incorrect principal outcomes and original pointers and compare it with separately derived valid cases; reserve physical joins for actual compiler checks.
- Proxy risk: Production and oracle implementations can share the same mistake if expected values are computed from production helpers.
- Evidence constraints: Keep table expectations independent, cover positive and negative cases, register fixture coverage and identify the comparator's exact owned-evidence scope. Finite examples do not certify compiler, CLI or host behavior.
- Architecture seam: Existing independent contract oracle and linked fixture validation.

### A-013 — Receipt represents final bundle bytes
- Verifies: I-010
- Claim: The bundle receipt inventories and hashes the final contract contents and advances the applicable artifact revision without changing response or policy dialect versions.
- Failure: A changed normative/schema/fixture file retains a stale hash, an entry is missing, or a receipt refresh is reported as behavioral acceptance.
- Oracle: Independently enumerate final contract bundle inputs and compare exact file hashes and revision metadata with the receipt under its existing verifier.
- Proxy risk: Receipt equality proves only inventory and bytes, not policy or runtime correctness.
- Evidence constraints: Acquire after all bundle edits and report semantic/compiler/process evidence separately; do not refresh the receipt before content is settled.
- Architecture seam: Existing contract bundle receipt and validator.

### A-014 — Invocation work and retained-state bounds
- Verifies: D-002/state_data, D-004/state_data, D-005/state_data
- Claim: Rule matching uses an exact index built once per Plan; proof-name transport does not repeat origin analysis; declaration acquisition decodes once per active normalized binding and has no persistent or invocation AST cache.
- Failure: Every source edge rereads a selected declaration manifest, key extraction reruns provenance, inactive bindings cause reads, matching scans all rule entries, or parsed bytes/trees survive as a second freshness authority.
- Oracle: Trace actual production data access and retained state over one invocation and inspect real acquisition attempts with repeated edges, unrelated added rules, inactive sections and distinct alias bindings; compare the attempts to the stated work units.
- Proxy risk: Wall-clock timing, final deduplicated input counts or a configured cache flag do not reveal repeated acquisition or retention.
- Evidence constraints: Count actual attempts rather than report rows; permit the existing provenance inputs and fresh alias observations. Exact rule matching has O(R) preparation and O(E + D) matching for R rule entries, E admitted source facts and D declaration rows; this is not a bound on existing compiler, ownership lookup or filesystem costs. Repeated alias bindings may repeat decode; no latency claim is implied.
- Architecture seam: Plan generation lifetime, existing traced project resource acquisition and terminal evidence retirement.

## Stop Conditions

### H-001 — Proved dependency identity no longer fits the selected mapping
- Trigger: A changed analyzer, SDK or supported origin route cannot supply the selected proof-bound semantic key while retaining existing admitted facts and public identity.
- Invalidates: D-004, A-004, I-006
- Resolution requires: Re-establish the exact successful target/name mapping and compatibility at its owner; do not add a spelling heuristic or silently skip closed-list enforcement.

### H-002 — New evidence cannot use the existing observation lifetime
- Trigger: Manifest acquisition would bypass an original alias/recheck, cannot return completed evidence after SDK failure, or requires policy decisions inside adapter-reachable code.
- Invalidates: D-001, D-005, D-006, A-001, A-007, A-008
- Resolution requires: Resolve the owning acquisition/evidence boundary before downstream work; retain the declared independent-finding and cancellation semantics rather than weakening them.

### H-003 — Scope or compatibility must expand
- Trigger: A downstream implementation requires a new public field/dialect, implicit or transitive dependency checks, dependency preparation, recursive manifest discovery or an additional durable rule authority to meet the accepted outcome.
- Invalidates: D-007, D-009, A-009, A-011
- Resolution requires: Return the exact incompatibility or missing architecture choice for resolution; do not let a Change Contract invent a migration, new source of truth or reduced acceptance boundary.

## Contract Interface

- Profile: `BEHAVIOR_CHANGE`
- Obligations: `PUBLIC_API_CHANGE`, `SOURCE_OF_TRUTH_SINGULARITY`, `NEGATIVE_PROOF_AND_FIXTURE_QUARANTINE`, `TEMPORAL_SURFACE_CLOSURE`, `WORK_BUDGET_CLOSURE`
- ADR Impact: none
- Sources: S-001, S-002, S-003, S-004, S-005, S-006, S-007, S-008, S-009, S-010, S-011, S-012, S-013, S-014, S-015, S-016, S-017, S-018, S-019, S-020, S-021, S-022, S-023, S-024, S-025, S-026, S-027, S-028, S-029
- Requirements: R-001, R-002, R-003, R-004, R-005, R-006, R-007, R-008
- Commitments: D-001, D-002, D-003, D-004, D-005, D-006, D-007, D-008, D-009
- Assurance: A-001, A-002, A-003, A-004, A-005, A-006, A-007, A-008, A-009, A-010, A-011, A-012, A-013, A-014
- Impacts: I-001, I-002, I-003, I-004, I-005, I-006, I-007, I-008, I-009, I-010, I-011, I-012, I-013
- Stops: H-001, H-002, H-003

## Diagrams

None: D-001, D-004, D-005 and D-006 state the ownership, evidence handoffs and publication order directly without introducing another explanatory representation.

## Readiness Matrix

### Architecture Closure

| Concern | Status | Support refs |
| --- | --- | --- |
| owner | closed | D-001 |
| in_scope | closed | D-001, D-005 |
| out_of_scope | closed | D-009 |
| source_of_truth | closed | D-001, D-004, D-007 |
| compatibility | closed | D-007 |
| order | closed | D-006 |
| policy | closed | D-002, D-003 |
| dependency | closed | D-001 |
| state_data | closed | D-002, D-004, D-005, D-006 |
| migration_retirement | not_applicable | R-005, R-006, E-005, E-008 |
| temporal | closed | D-006 |
| atomicity | not_applicable | R-004, R-006, E-007, E-038 |
| negative_proof_fixture | closed | D-008 |
| recognition | closed | D-002, D-004, D-005 |

### Gate Closure

| Gate | Status | Support refs |
| --- | --- | --- |
| Owner-Level Fix | pass | D-001, D-004, E-017, E-027, A-001, A-004 |
| Ownership | pass | D-001, A-001 |
| Source-Of-Truth Singularity | pass | D-001, D-004, D-007, A-001, A-004, A-011 |
| Source-Truth Minimality | pass | D-001, D-004, D-007, R-007, E-002, A-001, A-004, A-011 |
| Boundary-Owned Policy | pass | D-002, D-003, A-002, A-003, A-005 |
| Dependency Direction | pass | D-001, A-001 |
| Outcome-Proof Fit | pass | A-002, A-003, A-004, A-005, A-006, A-007, A-008, A-009, A-010, A-011, A-012, A-013, A-014 |
| Verification | pass | A-001, A-002, A-003, A-004, A-005, A-006, A-007, A-008, A-009, A-010, A-011, A-012, A-013, A-014 |
| Future Pressure | pass | P-001, P-002, P-003 |
| Handoff Consumability | pass | CONTRACT, H-001, H-002, H-003 |
| Negative Proof And Fixture Quarantine | pass | D-008, A-010 |
| State/Data Ownership | pass | D-002, D-004, D-005, D-006, A-002, A-004, A-005, A-006, A-007, A-008, A-014 |
| Sequenced Migration And Retirement | not_applicable | R-005, R-006, E-005, E-008 |
| Temporal Surface Closure | pass | D-006, A-007, A-008 |
| All-Or-Nothing Failure Boundary | not_applicable | R-004, R-006, E-007, E-038 |
| Bounded Recognition Scope | pass | D-002, D-004, D-005, A-002, A-004, A-005, A-006 |

## Open Blockers

None
