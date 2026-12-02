---
schema: architecture-design/v5
date: 2026-12-02
commit: a9ee16b267ff9e8cde27865bcd5aea50f9e3b009
branch: main
disposition: READY_FOR_CONTRACT
outcome: R-001
---

# Design: Dependency entrypoints and package declarations

## Basis

### Sources

| ID | Kind | Locator | Use |
| --- | --- | --- | --- |
| S-001 | user | user request | Remaining declaration and entrypoint requirements, delegated solution development, future-language questions and explicit TypeScript 7 constraint |
| S-002 | repository | `AGENTS.md` | Owning-layer repairs, compatibility, documentation authority and verification rules |
| S-003 | repository | `docs/spec/requirements.md` | Current product boundary and behavior |
| S-004 | repository | `docs/spec/architecture.md` | Current production owners and dependency directions |
| S-005 | repository | `docs/spec/acceptance.md` | Required direct evidence and compiler-host feasibility boundary |
| S-006 | repository | `contracts/json/decision.md` | Current public semantics, declaration rules, identity and conflict admission |
| S-007 | repository | `contracts/json/policy.schema.json` | Existing closed policy shape |
| S-008 | repository | `contracts/compatibility/package-provenance.md` | Proof-bound semantic identity and prepared-origin joins |
| S-009 | repository | `docs/implementation/filesystem-io.md` | Native physical observations and ordinary-working-copy limits |
| S-010 | repository | `contracts/README.md` | Normative contract owners, finite reference and bundle receipt |
| S-011 | prior_design | `docs/history/designs/2026-12-01-external-dependency-control.md` | Historical first extension; its former exclusions are not current product authority |
| S-012 | plan | `docs/history/plans/2026-12-01-external-dependency-control.md` | Historical completed scope and acquisition budgets to preserve where still applicable |
| S-013 | repository | `lib/src/plan/plan.dart` | Current policy predicates, scope-aware ownership and shared file permission |
| S-014 | repository | `lib/src/plan/policy_schema.dart` | Closed selectors, package sections and Dart-only project admission |
| S-015 | repository | `lib/src/plan/policy_loader.dart` | Explicit binding validation and immutable publication |
| S-016 | repository | `lib/src/plan/policy_definition.dart` | Current normalized rule and binding values |
| S-017 | repository | `lib/src/inspection/project_evidence.dart` | Pure request, declaration, named-target and corpus handoff |
| S-018 | repository | `lib/src/inspection/dart_declarations.dart` | Pre-SDK acquisition, strict document boundary and section isolation |
| S-019 | repository | `lib/src/inspection/assessment.dart` | Terminal repeated-evidence admission and coverage projection |
| S-020 | repository | `lib/src/inspection/dart_packages.dart` | Physical package namespace and native path-origin routes |
| S-021 | repository | `lib/src/inspection/dart_provenance_inputs.dart` | Shared read, YAML decoding and folder canonicalization |
| S-022 | repository | `lib/src/inspection/dart_resources.dart` | Existing synchronous observation and alias transaction |
| S-023 | repository | `lib/src/io/physical_paths.dart` | Shared native segment trace |
| S-024 | repository | `lib/src/inspection/observations.dart` | Observation assembly, independent recheck and public location projection |
| S-025 | repository | `lib/src/inspection/input_observation.dart` | Current immutable observation identity |
| S-026 | repository | `lib/src/inspection/physical_paths.dart` | Physical admission and native-to-URI conversion |
| S-027 | repository | `lib/src/inspection/dart_target_resolver.dart` | Successful selected SDK mapping proof |
| S-028 | repository | `lib/src/inspection/dart_flutter.dart` | Selected SDK-package and exact embedder mapping proof |
| S-029 | repository | `lib/src/inspection/corpus.dart` | Current Dart-only corpus recognition |
| S-030 | repository | `lib/src/inspection/inspection.dart` | Current concrete Dart dispatch and terminal lifetime |
| S-031 | other | `/Users/blackpika/.cache/archway-design-evidence/265968360de01b8a3d3a9789f7c9edd0d9cc628b/fsCallbacks.ts` | Immutable source copy fetched from [microsoft/TypeScript at 2659683](https://github.com/microsoft/TypeScript/blob/265968360de01b8a3d3a9789f7c9edd0d9cc628b/packages/typescript/src/api/fsCallbacks.ts); Pinned native TypeScript 7 filesystem callback and fallback surface |
| S-032 | other | `/Users/blackpika/.cache/archway-design-evidence/265968360de01b8a3d3a9789f7c9edd0d9cc628b/options.ts` | Immutable source copy fetched from [microsoft/TypeScript at 2659683](https://github.com/microsoft/TypeScript/blob/265968360de01b8a3d3a9789f7c9edd0d9cc628b/packages/typescript/src/api/options.ts); Pinned native TypeScript 7 host options and external-code opt-in |
| S-033 | other | `/Users/blackpika/.cache/archway-design-evidence/084a431282948787b8fa3d28c3c5ee3e3a4de914/package-spec.md` | Immutable source copy fetched from [npm/cli at 084a431](https://github.com/npm/cli/blob/084a431282948787b8fa3d28c3c5ee3e3a4de914/docs/lib/content/using-npm/package-spec.md); Current scoped names, aliases and distinct directory/archive source forms |
| S-034 | repository | `lib/src/plan/repository_path.dart` | Exact portable file normalization without physical identity rewriting |
| S-035 | repository | `contracts/json/entrypoint_oracle.dart` | Existing independent finite verdict and diagnostic comparator boundary |

### Source Coverage

| Kind | Sources or none |
| --- | --- |
| prior_design | S-011 |
| research | none |
| plan | S-012 |
| user | S-001 |
| repository | S-002, S-003, S-004, S-005, S-006, S-007, S-008, S-009, S-010, S-013, S-014, S-015, S-016, S-017, S-018, S-019, S-020, S-021, S-022, S-023, S-024, S-025, S-026, S-027, S-028, S-029, S-030, S-034, S-035 |
| other | S-031, S-032, S-033 |

### Evidence

| ID | Source | Locator | Observed fact |
| --- | --- | --- | --- |
| E-001 | S-004 | `lines 3-10` | Plan owns policy and shared file permission; Inspection owns evidence and assessment; adapters report facts without policy; Plan cannot depend on Inspection or SDKs. |
| E-002 | S-003 | `lines 11-19` | Existing optional rules cover named uses and raw dependencies/dev_dependencies; project roots are Dart inclusion roots, local file permission uses direct grants, layers and exact public membership. |
| E-003 | S-006 | `lines 198-322` | Public external-use and selected-name rules retain original pointers, raw section independence, no source counts and pre-SDK acquisition; overrides currently do not alter the inspected declaration names. |
| E-004 | S-006 | `lines 55-63` | Input identity includes negative probes, inventories and aliases; independent recheck is mandatory and atomic_snapshot is false; changed aliases are attributed to the observed location. |
| E-005 | S-006 | `lines 328-357` | Terminal repeated admission follows raw conflict detection and precedes coverage/fact admission; affected projects cannot be made clean by selecting surviving suppliers. |
| E-006 | S-008 | `lines 3-25` | Compiler final target and complete instance join establish origin; internal dependency keys accompany unchanged public URI identities, including nonstandard successful embedder keys. |
| E-007 | S-013 | `lines 76-118` | Current predicates distinguish nonlocal use from declaration name permission; selected declarations are an active-section projection of exact project/root bindings. |
| E-008 | S-013 | `lines 123-138` | Plan.owner checks exclude and scope before owns and does not reveal a hidden owner behind those states. |
| E-009 | S-013 | `lines 295-311` | Shared file permission requires source and target owners, composes allows with exact public membership and owns denial provenance. |
| E-010 | S-014 | `lines 104-185` | Current selector grammar is Dart/Pub-specific; external bindings require dependencies or dev_dependencies and reject new fields. |
| E-011 | S-015 | `lines 344-417` | Binding validation normalizes logical roots, requires containment in a named Dart project's inclusion roots and rejects normalized duplicates without manifest acquisition. |
| E-012 | S-016 | `lines 101-159` | Current rules use immutable exact-name indexes while bindings still have two separate nullable native section fields. |
| E-013 | S-017 | `lines 34-55` | ProjectRequest carries acquisition selections and current declarations are flat compact name rows independent of compiler contexts. |
| E-014 | S-017 | `lines 121-128` | Named targets currently contain kind, public identity and dependency key without a physical file facet. |
| E-015 | S-018 | `lines 9-120` | The current synchronous read/decode/admit transaction yields between bindings, retains eager rows only and isolates selected sections after whole-document admission. |
| E-016 | S-019 | `lines 198-233` | Assessment currently reconciles repeated evidence and calculates coverage before admitting declarations and original facts. New file-facet unknowns must therefore be prepared earlier. |
| E-017 | S-020 | `lines 424-494` | Successful package proof has a selected physical package mapping but returns only root/name/version, dropping the selected library namespace. |
| E-018 | S-020 | `lines 554-616` | Package candidates prove canonical root and selected packageUri library containment rather than assuming root/lib. |
| E-019 | S-020 | `lines 810-845` | The current workspace native path check lexically normalizes a declared path before physical observation. |
| E-020 | S-020 | `lines 932-978` | Current lock and declared local-path origin routes normalize native path text before canonical folder acquisition. |
| E-021 | S-021 | `lines 38-66` | Shared YAML decoding catches every Object into a parse failure and folder canonicalization goes through project resources. Typed data-format failures are currently erased. |
| E-022 | S-022 | `lines 49-88` | Resources owns one observe/append/alias transaction with a reentrancy guard and uses the shared native trace before endpoint observation. |
| E-023 | S-023 | `lines 54-113` | Native trace handles dot segments before checking intermediate traversability and discards ordinary segment kinds; notFound or file intermediates can therefore be lexically collapsed. |
| E-024 | S-024 | `lines 123-154` | Observation assembly converts native input to a file URI before retaining it. |
| E-025 | S-024 | `lines 403-486` | Final recheck reconstructs the native route from the observed URI; public changed locations project that observed URI, while present input locations use canonical endpoints. |
| E-026 | S-025 | `lines 3-23` | Immutable observations retain URI, canonical endpoint, hash and hops, but not the original native route. |
| E-027 | S-026 | `lines 34-36` | Native-to-URI conversion uses Dart File.uri, which is a URI representation rather than an original native-walk witness. |
| E-028 | S-009 | `lines 45-61` | Documentation requires filesystem-order dot expansion and independent original observation replay, exposing the shared trace/replay discrepancy in E-023 through E-027. |
| E-029 | S-027 | `lines 166-192` | SDK proof checks selected mapped-file existence and canonical target equality before retaining the selected raw library prefix. |
| E-030 | S-028 | `lines 456-504` | Embedder proof has an exact lookup key, selected library and canonical target; its raw native mapping path currently normalizes before proof. |
| E-031 | S-029 | `lines 103-123` | The current corpus recognizes Dart source only. |
| E-032 | S-030 | `lines 90-121` | Inspection currently composes one concrete Dart adapter rather than a runtime plugin registry. |
| E-033 | S-005 | `lines 5-22` | Real host tracing and existing module seams are acceptance boundaries; finite fixtures cannot establish compiler or platform behavior. |
| E-034 | S-010 | `lines 33-71` | Existing normative owners, independent finite reference and exact bundle byte receipt have distinct purposes and update lifecycles. |
| E-035 | S-011 | `lines 110-129` | The historical design explicitly excluded source constraints and automatic discovery; current requested source/path work extends that completed feature. |
| E-036 | S-012 | `lines 126-147` | The historical contract preserves explicit roots, independent raw sections, compile-atomic value changes, real route observations and compact pre-SDK state. |
| E-037 | S-031 | `lines 9-95` | Native TypeScript filesystem configuration exposes callbacks and OS delegation sentinels; merely providing the API does not prove that every operation is traced. |
| E-038 | S-032 | `lines 19-30` | Native TypeScript exposes filesystem callbacks and an explicit option for executing external content mappers. |
| E-039 | S-032 | `lines 89-98` | The API process receives the external-code flag only when that option is enabled. |
| E-040 | S-033 | `lines 14-71` | npm supports scoped names, installed alias names distinct from registry package names, local package directories and archive sources. |
| E-041 | S-007 | `lines 158-260` | The existing policy schema closes external module, owner and explicit package binding shapes; new entrypoint and declaration fields require an additive schema update. |
| E-042 | S-034 | `lines 6-55` | Portable path normalization changes backslashes/NFD, rejects escape and nonportable components, and can require an exact file; equality admission is needed to preserve native physical identity. |
| E-043 | S-026 | `lines 12-32` | Physical admission already compares normalized spelling for equality or refuses backslash/non-NFC input identity rather than rewriting the actual pathname. |
| E-044 | S-035 | `lines 409-453` | The current independent named-use comparator decides owners and exact module allow/deny without entrypoint file or literal rules. |
| E-045 | S-035 | `lines 651-697` | The current finite declaration comparator consumes explicit binding/section/name rows for dependencies/dev_dependencies allow/deny and original diagnostic attribution. |

### Requirements

| ID | Kind | Statement | Basis | Open shape |
| --- | --- | --- | --- | --- |
| R-001 | outcome | Extend the completed dependency-name feature with exact library entry restrictions, required declarations without imports, allowed declaration roots and architectural owners, raw dependency_overrides checks, declaration source-form constraints and complete local-path validation. | S-001, E-002, E-003 | Internal names, diagnostic prose and coherent private decomposition remain open within the selected semantics. |
| R-002 | user_decision | Develop and record the complete selected solution; account for future TypeScript using current TypeScript 7 evidence and for other future languages. | S-001 | The user mandates no helper count, incidental type name or future adapter implementation route. |
| R-003 | repository_rule | Keep policy and denial provenance in pure Plan, native proof in adapters, admission in Assessment and physical acquisition/recheck in their existing owners; fix shared defects at those owners. | S-002, E-001, E-009, E-022, E-028 | Coherent private extraction may change library boundaries without changing owner capabilities. |
| R-004 | constraint | Preserve both policy dialects, valid existing configurations, JSON2 shape, origin URI identities, policy-only query projections, actual source counts, inactive optional-rule acquisition and incomplete precedence; new optional fields require a binary upgrade before opt-in. | S-001, E-002, E-003, E-004, E-006, E-041 | New diagnostic codes and exact optional policy fields are governed by the selected extension; no automatic conversion is required. |
| R-005 | repository_rule | Preserve exact compiler-target origin proof, known local-boundary precedence, strict whole-document admission, independent valid findings, raw conflict quarantine and independent final recheck with atomic_snapshot false. | E-004, E-005, E-006, E-008, E-015, E-028 | Compact evidence representation may evolve while factual distinctions and failure boundaries remain observable. |
| R-006 | exclusion | Limit declaration coverage to explicitly registered package roots; do not add recursive manifest discovery, effective override merging, version solving, installation, network access, project execution, symbol reachability, synthesized transitive edges or persistent caches. | S-001, E-011, E-035, E-036 | A later feature can extend the boundary through a separate supported-scope decision. |
| R-007 | exclusion | Deliver current Dart behavior and future-compatible boundaries only; TypeScript and other language support, runtime/distribution integration and public descriptor migrations remain separate future work. | S-001, E-031, E-032, E-033, E-037, E-038, E-039, E-040 | A future adapter can add its own pure policy codec, concrete dispatch and evidence capabilities after its feasibility gate. |
| R-008 | repository_rule | Existing normative owners remain durable truth; this design records future changes and must not become a second lasting rule catalogue. | S-002, E-001, E-034 | Existing sections and illustrative examples can evolve without a new documentation authority or ADR. |
| R-009 | repository_rule | Use direct module, prepared compiler, native filesystem and process evidence for their respective claims; finite expectations and fixtures cannot certify unexecuted routes or platforms. | S-002, E-033, E-034, E-044, E-045 | Scenario organization and private fault-injection mechanics remain implementation choices. |
| R-010 | constraint | Preserve bounded rule preparation and compact evidence; do not shift decoding to individual imports, policy queries, final publication or later invocations, and never replace actual route observations or independent recheck with cache hits. | E-012, E-015, E-022, E-036 | No latency target or universal memory superiority is asserted; local data structures can vary within the specified lifecycle and work bounds. |

## Future Pressures

| ID | Pressure | Basis | Treatment | Closure refs | Accepted cost or risk |
| --- | --- | --- | --- | --- | --- |
| P-001 | npm scopes, package aliases, native collections and future repeated declaration selectors do not fit one Pub token grammar or one name-to-single-row model. | R-002, E-040 | absorbed | D-002, D-006, D-015 | Introduce only the collection map and occurrence multiplicity already required by current third-section and companion-file behavior; implement no future npm parser now. |
| P-002 | TypeScript 7 has a different native host boundary with filesystem delegation and external-code options. | R-002, E-037, E-038, E-039 | deferred | D-015 | A future integration must prove complete tracing and packaging; current interface compatibility is not host feasibility or a promise that core code never changes. |
| P-003 | Compiler aliases, custom packageUri roots and public symlinks can make literal import spelling differ from the actual selected file. | E-006, E-017, E-018, E-029, E-030 | absorbed | D-004, D-005 | Retain requested short file facets from the successful proof and keep literal restrictions independent. |
| P-004 | Multiple binding aliases and projects can reach the same target manifest, with differing roles or observations. | E-005, E-011, E-022, E-036 | absorbed | D-008, D-010, D-012, D-014 | Observe every actual route and preserve logical binding identity; only compact target-name metadata is memoized within its requesting project and admitted content identity. |
| P-005 | Real native dot segments can disappear before a final recheck or create a false absent endpoint. | E-019, E-020, E-023, E-024, E-025, E-028, E-030 | absorbed | D-009, D-010 | Repair the shared native walk and replay owner, including existing path/workspace/embedder callers; ordinary-working-copy and SDK text limits remain. |

## Decision Register

### D-001 — Owners and current feature scope
- Concerns: `form`, `owner`, `in_scope`, `dependency`
- Lock: This is a check behavior extension. Plan owns syntax validation, immutable normalized rules, all dependency predicates and original rule pointers. A concrete pure Pub/Dart policy codec belongs inside Plan and cannot call Inspection, adapters, SDKs or filesystem acquisition. The Dart adapter decodes native manifest and compiler evidence without deciding permission. Assessment admits and reconciles pure facts and asks Plan for verdicts. Existing I/O and observation owners acquire and recheck routes; CLI keeps serialization and exits. Extract the existing Plan file predicate below source-file lookup so imports, path queries and declaration-owner access share the same direct/layer/exact-public decision; extract its shared target-status diagnostic mapping in Assessment. Do not invent a pubspec source file owner to call that predicate. Values stay with their existing owners; add no common utilities bucket, runtime profile registry or dynamic plugin framework.
- Open: Names and number of coherent private libraries, value types and helper methods within these owner and direction constraints.
- Basis: R-001, R-003, E-001, E-009, E-032
- Depends on: none
- Contract targets: `classification`, `owner`, `scope`, `dependency`, `unit_family`, `durable_impact`
- Rationale: The feature needs new facts and predicates at current boundaries. Moving YAML interpretation into common permission evaluation or policy into the adapter would duplicate authority and reverse dependencies.

### D-002 — Closed configuration and distinct identities
- Concerns: `policy`, `recognition`, `state_data`
- Lock: Extend optional external_dependencies in both dialects. Existing module allow/deny and owners semantics remain. Add optional modules.<module>.entrypoints as an exact qualified-key map; each entry has optional targets and specifiers, each using the existing closed optional allow/deny list algebra. Empty entry or role objects are inactive. Target list entries normalize with current Plan exact-file path rules, reject namespace escape/directories and preserve first normalized duplicate pointers; specifier entries are exact nonempty strings without normalization. Keep package:<name> permanently in the Dart/Pub namespace, including proved Flutter SDK packages, and dart:<library> for Dart libraries. New central declarations keys are qualified package selectors, while per-binding allow, deny, required and constraints keys are native bare declaration slot names. Current Dart profile rejects npm/node namespaces and applies the existing native token grammar; it never filters successful proof keys through that configuration grammar. Bindings gain optional owner, optional dependency_overrides and permit registration-only {project, root}; dependencies and dev_dependencies gain required and constraints, overrides gain constraints but no required. Replace the two nullable section fields with one immutable native collection-ID-to-rules map. Preserve exact names dependencies, dev_dependencies and dependency_overrides. Normalize logical roots with current Plan path semantics and retain containment/duplicate checks. Store rules in immutable exact indexes with first original pointers, one Plan generation and no mutable update; referenced projections share that generation. Validate all new shape, module/binding references, owner contradictions and impossible required versus allow/deny/placement combinations before Plan publication, without acquiring a manifest or SDK. Unknown fields and unsupported profile forms fail at their original pointers; do not introduce a generic interpreter or runtime codec registration.
- Open: Internal immutable index representation and validation decomposition; native collection IDs and their permitted capabilities are fixed by the concrete pure codec.
- Basis: R-001, R-003, R-004, R-010, E-010, E-011, E-012, E-040
- Depends on: D-001
- Contract targets: `policy`, `recognition`, `state_data`, `acceptance`, `verification`, `durable_impact`
- Rationale: Native collections and qualified new global keys avoid Pub/npm collisions without changing published selectors. A map and occurrence multiplicity solve present overrides behavior without creating an unused language framework.

### D-003 — Compatibility and replacement order
- Concerns: `compatibility`, `migration_retirement`, `source_of_truth`, `order`
- Lock: Preserve R-004 and keep the current CLI writer and policy dialect versions. Older binaries reject new fields; document upgrade before opt-in. New draft fields have no existing persisted migration. Keep existing EXTERNAL_DEPENDENCY_NOT_ALLOWED, EXTERNAL_DEPENDENCY_OWNED_BY_OTHER, PACKAGE_DEPENDENCY_NOT_ALLOWED and PACKAGE_DEPENDENCY_ANALYSIS_FAILED for their current roles. Additional deterministic violations distinguish required absence, foreign-root declaration and source/path constraint failure; exact new code spelling is a contract-local choice, while incomplete evidence remains unknown and incomplete/2. Every finding retains project, actual logical source/manifest path, existing range/null-range convention and the original selected policy pointer; messages identify dependency and violated rule. Replace internal section and evidence representations compile-atomically across current producers, consumers and doubles, then retire superseded flat rows and two-field consumers. Never admit syntax with an unchecked rule; schema, runtime and normative consumers accompany their corresponding behavior. No second public writer, certainty flag, result field, rule inventory or ADR is introduced. I records own the complete future durable transitions.
- Open: Exact new diagnostic code identifiers and prose, internal value migration tactics and illustrative fixture names; they cannot alter finding categories or precedence.
- Basis: R-004, R-008, E-003, E-006, E-012, E-013, E-014, E-034, E-036
- Depends on: D-002
- Contract targets: `compatibility`, `migration_retirement`, `source_of_truth`, `order`, `acceptance`, `evidence`, `durable_impact`
- Rationale: Existing JSON2 diagnostics express the extension without a response migration. Atomic internal replacement prevents old consumers from ignoring new distinctions, while durable meaning remains in existing owners.

### D-004 — Physical entrypoint proof and selective capture
- Concerns: `policy`, `source_of_truth`
- Lock: Module entry rules distinguish targets, exact portable files relative to the successful physical library namespace, from specifiers, exact decoded source URI spelling. Target namespace is the selected canonical packageUri library for Pub, selected verified SDK root for ordinary SDK mapping, or selected embedder library for Flutter. Preserve actual successful key and public URI proof; do not assume package root/lib or derive proof from literal spelling. A public.dart symlink to src/private.dart has the private physical target. Existing successful producers retain the optional short file facet at proof time only for immutable entryFileKeys, a generation-level acquisition view of keys requiring file comparison or exact deny attribution. The adapter receives that factual projection without module predicates. Native relative spelling must already equal its portable normalized/NFC representation; otherwise mark only the requested file facet unavailable without renaming the native file or discarding a proved base key. Compute relative text from native canonical paths, never by parsing a URI: POSIX literal backslash and NFD requiring rewrite are unavailable; literal percent/hash characters and case remain unchanged. For example a packageUri custom/api/ makes its canonical client.dart facet client.dart, SDK-root lib/core/core.dart stays lib/core/core.dart, and embedder-lib ui/ui.dart stays ui/ui.dart. Keep current base endpoint identity, public URI and named proof key unchanged. No extra classification read, URI parsing in Assessment, re-resolution or physical-file projection memo is added.
- Open: Internal representation of requested, available and unavailable file facets and the acquisition view; no extra cached namespace/target table is required.
- Basis: R-001, R-003, R-005, R-010, E-006, E-014, E-017, E-018, E-029, E-030, E-042, E-043
- Depends on: D-001, D-002
- Contract targets: `policy`, `source_of_truth`, `acceptance`, `evidence`, `verification`, `durable_impact`
- Rationale: Carrying the already established physical namespace avoids alias bypasses and a second origin join. Selective short-facet retention avoids paying for unrelated named edges; a projection cache would still hash long fresh inputs and retain additional keys without a measured requirement.

### D-005 — Entrypoint verdicts and repeated file agreement
- Concerns: `policy`, `order`
- Lock: For owned sources, first retain existing package-owner, module deny and module closed-allow precedence; a decisive owner/name denial ends dependent entry evaluation. For an admitted proved nonlocal key, apply its configured targets then specifiers with exact deny before closed allow in each role. Literal comparison performs no separator, dot, URI or Unicode normalization. Local package-looking imports use the local gate; unresolved origins never acquire a key from spelling. If targets are undecidable and the literal rule denies, retain that literal violation alongside the genuine target unknown. A file-dependent targets verdict requires agreement from every actual compatible PROVED named peer for the same original occurrence/ordinal: an unavailable or different positive file makes that facet unknown; absent and unresolved peers are not positive file dissent. First apply the existing lexical and base endpoint compatibility gate; a different proved kind/public identity/key withholds the whole slot under its existing unknown and cannot become a facet-only fallback. Do not change base repeated endpoint identity or remove compatible public facts solely for a file-facet dispute. An empty targets.allow is a universal known denial: use an agreed exact deny first when available, otherwise point at the empty allow field without fabricating a file or adding unknown solely for unused file evidence. Empty allow plus empty deny needs no capture; nonempty exact deny can request capture for attribution without weakening that fallback. Prepare genuine file-facet unknowns and partial flags before file/project coverage projection. Check only observed direct supported references and exports; synthesize no consumer-to-exported-origin edge or runtime reachability claim.
- Open: Pure reconciliation helper organization and exact diagnostic sentences; original occurrence attribution, principal pointers and independent findings remain fixed.
- Basis: R-001, R-004, R-005, E-005, E-006, E-014, E-016
- Depends on: D-004
- Contract targets: `policy`, `order`, `acceptance`, `evidence`, `verification`, `durable_impact`
- Rationale: Base identity proof and optional physical-file evidence answer different questions. Keeping the latter conditional prevents both false clean coverage and a false unknown for an unconditional empty allow.

### D-006 — Explicit registry and central declaration placement
- Concerns: `policy`, `recognition`, `in_scope`
- Lock: external_dependencies.packages is the only declaration registry and may contain roots without local rules. Add declarations as a map from qualified package slot key to a closed allowed list of exact {project, root} binding references; for example declarations: {"package:http": [{project: main, root: packages/infra/}]}. An empty list forbids that slot everywhere in the registry; an empty map is inactive. Validate references and resolve the architectural owner of allowed bindings statically under D-008. Any active declarations map selects dependencies, dev_dependencies and dependency_overrides at EVERY registered root, including registration-only roots, and selects the optional companion override file. Root permission is logical binding identity, not arbitrary physical alias selection. A declared occurrence first checks central placement at the original declarations entry, then its own section's deny/allow, then source/path constraints. An allowed root grants neither a declaration in another section nor source import permission. Do not compare manifest owner with external_dependencies.owners: the latter remains exclusively a nonlocal-use restriction. A package manifest may have role app while only infra source can use the external package. No guarantee is made about unregistered manifests, and broad compiler package_roots are not treated as this registry.
- Open: Compact acquisition projection and internal binding-reference keys; no automatic registry completion or redundant foreign-root deny lists.
- Basis: R-001, R-006, E-002, E-007, E-011, E-040
- Depends on: D-002
- Contract targets: `policy`, `recognition`, `scope`, `acceptance`, `evidence`, `verification`, `durable_impact`
- Rationale: Central allowed roots give one placement authority and catch foreign declarations even at otherwise inactive roots. Import-driven or inclusion-root-only inspection misses unused and nested package manifests.

### D-007 — Required declarations and raw overrides
- Concerns: `policy`, `recognition`
- Lock: required is an exact section-and-binding list supported only in dependencies and dev_dependencies, independent of imports. A matching name in another root, section or override cannot satisfy it. For each selected native section retain separate whole-document, enumeration/name-completeness and detail statuses. Only a completed native scan with a proved complete valid-name set permits absence inference. For current Pub, fully enumerated numeric or otherwise invalid keys cannot equal any required exact accepted ASCII name: a missing required name is a known violation alongside the invalid-key unknown, and a present one satisfies presence alongside that unknown. Malformed, unfinished or cancelled scans cannot establish absence. Missing base pubspec is unknown, never an empty manifest. Apply configured raw dependency_overrides checks independently to pubspec.yaml and optional pubspec_overrides.yaml; missing companion and absent/null/empty sections are empty, bad document/section is unknown, and valid other-file findings survive. Never effective-merge, subtract or replace a forbidden base occurrence because of companion replacement/null. Read the companion only for explicit active overrides rules or active central placement. Constraints are section-specific; controlling a replacement requires closing overrides with allow: [] or configuring its source constraint separately. No blanket rule infers declarations from imports.
- Open: Aggregate unknown wording and native completeness status types; each original file/section and pointer remains attributable.
- Basis: R-001, R-005, R-006, E-003, E-015, E-021
- Depends on: D-006
- Contract targets: `policy`, `recognition`, `acceptance`, `evidence`, `verification`, `durable_impact`
- Rationale: Required absence needs a negative proof, whereas raw override occurrence permission needs no effective solver. Keeping these meanings separate catches source-empty packages and preserves both files' independent evidence.

### D-008 — Manifest roles and physical owner admission
- Concerns: `policy`, `recognition`
- Lock: A binding's optional owner references an existing module. Without it infer only Plan.owner(root/pubspec.yaml); never search hidden owns behind exclude/scope. An explicit owner contradicting a positive lexical owner is invalid configuration. Required/path rules and central allowed references need a resolved static role; legacy name-only and registration-only foreign roots need not. At runtime admit canonical repository-relative physical identity with the existing physical admission convention BEFORE Plan.owner, without lexical or Unicode renaming. If lexical ownership is L, canonical owned L admits; another owner or canonical known nonowned state makes dependent owner evidence ambiguous. If lexical ownership is excluded, outside_scope or unowned, explicit A may fill the declaration role: canonical owned A or a known nonowned state admits; another positive owner is ambiguous. Differences solely among known nonowned source scope states are not contradictions. Canonical escape, unrepresentable identity or the same physical main manifest assigned different module roles makes dependent evidence unknown; distinguish unavailable identity from known unowned. Name, required-presence, form and central-placement findings remain independently eligible. An explicit source role confers no target-file privileges.
- Open: Compact owner-evidence status values and canonical-manifest association tables within the requesting invocation.
- Basis: R-001, R-003, R-005, E-008, E-011, E-022, E-028
- Depends on: D-001, D-002, D-006
- Contract targets: `policy`, `recognition`, `acceptance`, `evidence`, `verification`, `durable_impact`
- Rationale: A pubspec can legitimately be outside source scope or represent several source modules. An explicit declaration role resolves that case without forging source ownership or weakening target admission.

### D-009 — Shared native walk and typed absence
- Concerns: `recognition`, `order`
- Lock: Repair PhysicalPaths.trace itself. Retain the transient type already queried for each component and require a traversable real directory before every subsequent component, including . and ..; propagate that type through recursive symlink expansion and outer continuation. A missing/non-directory intermediate produces typed InvalidIntermediate with completed hops and the first offending prefix/kind, never a collapsed endpoint. A symlink target missing before an outer /../exists or /child is invalid; link-to-file followed by /. or /.. is invalid before dot handling. A final dangling original alias is not reported as an absent leaf. TerminalAbsent is allowed only for the actual missing terminal after every valid parent and continuation. Confirm ambiguous native notFound against a readable traced-parent inventory; inaccessible or indeterminate parents are unknown. Failure evidence retains only completed hops, the first failing prefix and required parent inventory through existing acquisition failure handling, not a full segment ledger or a fabricated full endpoint. Add a route observation operation to existing DartResources, using its observe/append/alias transaction and returning the canonical fact without a redundant full observation or new I/O driver. Shared folder canonicalization handles current declared/lock/workspace native routes and new constraints; a file route handles raw native embedder mappings. Remove premature native normalization at those callers while keeping genuine URI metadata's URI semantics and existing normalized hop-URI decoding. Retain legacy normalized Windows/POSIX behavior and the ordinary-working-copy boundary.
- Open: Typed trace result names, local recursion representation and shared operation naming; raw segment semantics and existing transport ownership are fixed.
- Basis: R-003, R-005, E-019, E-020, E-022, E-023, E-028, E-030
- Depends on: D-001
- Contract targets: `recognition`, `order`, `acceptance`, `evidence`, `verification`, `durable_impact`
- Rationale: Removing one caller's normalization cannot repair invalid intermediates or replay loss. Keeping the existing queried type distinguishes valid terminal absence from missing/../missing even when both endpoints appear absent.

### D-010 — Original-route replay and truthful locations
- Concerns: `state_data`, `temporal`, `compatibility`
- Lock: The observation owner retains each original native absolute route as immutable factual replay input alongside the existing content identity, canonical baseline and completed hops. A lossless observed URI is only an output/conflict key; never parse it to reconstruct the route or derive a normalized repository location. Independent final recheck replays that native route and checks every old hop independently even after another failure. Present inputs use the admitted canonical endpoint; valid terminal-absence inputs retain the actual safely expanded absent endpoint in the existing location slot. For a meaningful raw-dot route, changed_inputs uses its BASELINE canonical endpoint or safe absent endpoint, never a newly observed endpoint or lexical collapse. Thus declaring/alias/../core resolving to actual/core reports repository path actual/core on retarget, with the lossless raw URI to old canonical mapping in aliases; an external baseline reports its actual absolute file URI. Absent actual/missing appearing reports actual/missing. Keep normalized legacy changed-alias attribution at its observed alias location. Clarify existing external normalized changed-alias canonical_file_uri as an absolute normalized observed URI, not necessarily a realpath; actual canonical present-input meaning remains. An unsupported truthful projection is unknown/incomplete rather than invalid JSON. Original observation rows remain live through terminal raw merge and independent recheck, then expire with the invocation. No extra durable location mirror, atomic snapshot, reentrant user callback or intermediate report is introduced.
- Open: Internal storage and lossless URI renderer for supported native platforms; existing public field shapes and old normalized cases are fixed.
- Basis: R-004, R-005, E-004, E-024, E-025, E-026, E-027, E-028
- Depends on: D-003, D-009
- Contract targets: `state_data`, `temporal`, `compatibility`, `acceptance`, `evidence`, `verification`, `durable_impact`
- Rationale: URI conversion can lose native dot segments; old hop checks alone miss newly introduced links. Retaining original native input and the already needed baseline endpoint gives an independent replay without a second freshness authority.

### D-011 — Source constraints and local package access
- Concerns: `policy`, `recognition`
- Lock: Native section constraints use bare slot keys with a closed source requirement; the current shape is constraints: {core: {source: path, roots: [{project: main, root: packages/core/}], entrypoint: lib/core.dart}}. source: path is the current concrete Pub codec's normalized qualified source form, not a universal string protocol. Require a nonempty allowed root-reference list and one exact portable package-relative entrypoint; referenced bindings need resolved roles. The Dart decoder recognizes only {path: nonblank String, version?: String or null}; any other source/unknown key even null, scalar/null value or malformed map violates the configured source form. Preserve original path text: resolve a relative path from the declaring manifest directory, allow a full local absolute path only when its canonical directory equals a permitted bound root inside the repository, and observe both actual and permitted-root routes. Reject NUL/control characters and new constrained Windows drive-relative, root-relative-without-drive, UNC and device forms; POSIX backslash is literal. Do not apply these new spelling bans to unconstrained legacy provenance. Prove target directory, readable strict mapping pubspec and matching codec-provided expected package identity, which equals the slot for current Pub. Confirmed terminal absence or nonregular target directory/manifest/entry, a stable InvalidIntermediate route, and stable target syntax/duplicate/nonmapping/invalid or mismatched name are known violations. Inaccessibility, unconfirmed absence and unexpected operational decoder/I/O/cancellation/unstable failures are unknown; absence is never inferred merely from a failed read. Require a regular entry file canonically inside the proved package and admitted as a portable repository identity. Known excluded/outside_scope/unowned target states deny before owner access; actual entry owner must equal the target binding role. Only then apply the shared Plan predicate from declaration-owner ID through same-owner/direct/layer/exact-public order. Source form, root, target name, entry containment/owner and access are the principal constraint sequence. No package solver, effective override resolution or declaration-based compiler origin proof is added.
- Open: Normalized source-form identifier spelling, typed detail value names and diagnostic identifiers; no native YAML shape or alias-equals-slot assumption enters the generic predicate.
- Basis: R-001, R-003, R-005, R-006, E-008, E-009, E-019, E-020, E-021, E-040
- Depends on: D-001, D-007, D-008, D-009, D-010
- Contract targets: `policy`, `recognition`, `acceptance`, `evidence`, `verification`, `durable_impact`
- Rationale: Source form and actual local target are distinct proofs. Reusing admitted target and owner-level permission prevents a manifest outside source scope from bypassing file boundaries or making valid declarations impossible.

### D-012 — Acquisition phases and occurrence evidence
- Concerns: `state_data`, `temporal`, `recognition`
- Lock: Extend current pre-SDK acquisition through the same project resources and strict YAML decoder. Phase one reads all selected source manifests in existing configuration order and decodes each selected document once for its known native roles; companion reads follow D-007. The primary compact index is native name to occurrence list, replacing flat rows rather than duplicating them with a membership set. Each occurrence retains actual file/native pointer and independent source/detail status; base and companion occurrences of the same name remain distinct. Keep document, full-scan/name-completeness, name and physical-role statuses independent. Acquire source details only for configured constrained occurrences, explicitly distinguishing requested, available, unavailable and inapplicable detail. The native codec supplies expected target identity; a future alias need not equal the slot. After all source transactions, phase two resolves actual demanded local paths and target names. Share compact target-name metadata only under requesting project plus actual canonical manifest URI plus admitted content identity; every raw route is observed before reuse, and raw conflicts invalidate trust at the existing gate. Reuse a known source-manifest name despite unrelated section faults; a failed document cannot supply it. Preserve typed YAML data-format failures in the shared decoder before generic wrapping; source document failure stays unknown with no trusted names, while stable target invalidity follows D-011. Release raw text/YAML/bytes before every yield, reduce and drop temporary raw path demands after use, and retain no cross-project result cache. Cancellation guards bracket read, parse, section admission and each demanded target operation; yield between completed transactions, stop new work after delivered cancellation, retain completed facts and mark skipped demanded work unknown. Issued synchronous work is not preemptible. SDK preparation replays only its own suffix and failure preserves independent declaration evidence; manifest faults do not enter compiler listing-failure history.
- Open: Compact status, occurrence and demand-builder types and the placement of synchronous transactions; no exact class count or native object retention is mandated.
- Basis: R-001, R-003, R-005, R-010, E-013, E-015, E-021, E-022, E-036, E-040
- Depends on: D-002, D-007, D-008, D-009, D-010
- Contract targets: `state_data`, `temporal`, `recognition`, `acceptance`, `evidence`, `verification`, `durable_impact`
- Rationale: Source-first acquisition learns all actual source aliases before target-name demands without a new physical-role scheduler or retained YAML union. It accepts temporary O(D) demands; it does not claim lower peak memory than every complete lazy strategy.

### D-013 — Terminal admission and failure boundaries
- Concerns: `order`, `temporal`
- Lock: After every compiler handle's terminal close attempt and detachment, retain the ordered raw conflict gate before any new declaration or entrypoint policy decision. Raw-invalidated projects supply no declaration or source verdicts. Reconcile optional file facets while actual compatible repeated suppliers and original occurrence attribution remain available, then set genuine unknown/partial flags before existing file and project coverage mappers. Whole-document source failure admits no source-manifest names; section/entry failure preserves completed valid peers; requested detail failure cannot silently pass. Keep one principal policy finding per admitted occurrence and its original pointer while retaining independent failure families and genuine compiler/input unknowns. Final recheck still runs over every actual acquired observation including failed parse/preparation inputs. Late changes make incomplete/2 without erasing independent findings. No assignment rerun, invented context, source cell, edge or progress count is added; named wire facts remain named. The check is read-only and publishes only its terminal report after completeness and independent recheck. Existing stream/write failure contracts remain; no new irreversible mutation or global all-or-nothing rollback is promised.
- Open: Internal preparation/evaluation helper order for independent projects and aggregate diagnostic wording; no report may be exposed at an event-loop yield.
- Basis: R-003, R-004, R-005, E-003, E-004, E-005, E-015, E-016
- Depends on: D-005, D-011, D-012
- Contract targets: `order`, `temporal`, `acceptance`, `evidence`, `verification`, `durable_impact`
- Rationale: Coverage currently precedes fact evaluation. Preparing facet uncertainty at the actual reconciliation boundary prevents a complete project projection paired with an unknown newly added rule.

### D-014 — Work and retained-state bounds
- Concerns: `state_data`
- Lock: Prepare immutable rule indexes and the shared entryFileKeys view once in O(R) configured entries per Plan; keep exact matching O(E + D + Q) for admitted named edges E, declaration occurrences D and required names Q, excluding existing graph walks, native acquisition and compiler work. Optional physical file projection applies only to relevant E_k edges and retains short values without a new long namespace/target memo. Source decoding is once per selected logical binding/document and all active roles together; distinct source alias bindings may still decode separately. Target-name decoding is at most once per requesting project, canonical manifest and admitted content identity after every actual route is observed; do not share results across projects. Compact state is proportional to bindings, occurrences, demanded targets and actual retained facts; temporary demands are O(D), and full native hops/inventories remain governed by actual observation requirements. No whole YAML tree crosses yields. Policy queries, repeated source edges, final freeze/publication and cleanup acquire no new declaration decoder workload. Existing origin reads and final independent rechecks remain mandatory and are not included as cache hits. Indexes expire with Plan, target memo and reduced demands with acquisition, and eager facts/observations with invocation. No speedup, heap target, benchmark result or speculative telemetry/cache is asserted.
- Open: Container allocation and local batching within those actual work units; a future measured repeated-target bottleneck can justify a separately evaluated cache.
- Basis: R-010, E-007, E-012, E-015, E-017, E-022, E-036
- Depends on: D-004, D-012
- Contract targets: `state_data`, `acceptance`, `evidence`, `verification`
- Rationale: One primary occurrence index and bounded target-name memo avoid duplicated membership truth and repeated target YAML decoding. A physical projection memo retains long keys, still hashes fresh pairs and saves no provenance I/O, so it lacks a present performance requirement.

### D-015 — Future-language seam and current exclusions
- Concerns: `out_of_scope`, `dependency`
- Lock: Apply R-006 and R-007. Future support adds a concrete pure policy codec in Plan, a native adapter, corpus/dispatch recognition and any required public descriptor migration as separately accepted work; current adapter: dart remains the only admitted project form. Do not put TypeScript facts into Dart-specific descriptor fields. Common evaluation consumes qualified slot and actual package identity, native collection IDs, occurrence multiplicity, normalized source evidence and optional actual-file facts without Pub YAML or ASCII assumptions outside the concrete codec. For a future alias a -> npm:b, required/placement uses slot npm:a, nonlocal use/target rules use proved package npm:b, and literal rules compare a. A future .js import resolving to .d.ts compares the compiler-selected .d.ts while retaining literal .js, with no claim about JS runtime. Ambient declarations without independently proved package/file targets cannot fabricate them from a successful semantic resolution or specifier; affected architectural proof is unsupported/unresolved and unknown when needed. Node_modules location or an external-library flag alone is not package origin proof. Source details have explicit applicability so a future reference-only selector is not mistaken for a value declaration, and native completeness may differ from current Pub. All compiler API/AST/snapshot/program handles stay adapter-owned; export eager pure facts and retire handles before terminal assessment, with required UTF-16 span conversion. A future TypeScript 7 host must prove positive reads, absent probes, inventories, aliases, no unobserved fallback and independent replay on its actual runtime/distribution route; callbacks in S-031 are only source feasibility evidence. External-code/content-mapper execution stays disabled, and unsupported required interpretation stays unknown. Add no Node helper, Go/FFI integration, dynamic plugins, universal grammar, runtime dependency or new I/O driver now.
- Open: A future language's concrete host and package-manager choices after its own feasibility and compatibility decisions; no zero-core-change promise is made for new semantics.
- Basis: R-002, R-003, R-006, R-007, E-001, E-031, E-032, E-033, E-037, E-038, E-039, E-040
- Depends on: D-001, D-002, D-003, D-012
- Contract targets: `scope`, `dependency`, `durable_impact`
- Rationale: Slot, actual identity, literal and compiler file already have different meanings. Preserving them admits future languages without pretending a current Dart project descriptor or generic adapter interface proves host integration.

### D-016 — Direct proof and fixture quarantine
- Concerns: `negative_proof_fixture`
- Lock: Invalid configuration, malformed or unfinished negative proof, unsupported requested detail, owner ambiguity, invalid native walks and disputed file facets fail at their production-owning boundaries. Verify each through returned Plan decisions or real Inspection/CLI observations with independent expected outcomes, genuine prepared Dart origins and actual native files/links as appropriate. Finite contract expectations consume policy truth independently and never call production predicates to manufacture expected decisions. Varied ordinary names and paths must produce equivalent behavior; fixture pins, fault substitutions, generated inventories and expected values cannot become production recognizers, privilege lists or a second owner. Keep prepared compiler, delivered cancellation, captured CLI, actual standalone/installed process and host/platform claims distinct. A design lint pass, finite fixture or source-level probe is not implementation acceptance.
- Open: Scenario grouping, fixture preparation reuse and private fault-test injection mechanics behind current module seams.
- Basis: R-003, R-008, R-009, E-001, E-033, E-034
- Depends on: D-003, D-005, D-007, D-011, D-010, D-013, D-014
- Contract targets: `negative_proof_fixture`, `acceptance`, `evidence`, `verification`, `durable_impact`
- Rationale: Native aliases, raw overrides, negative completeness and coverage timing can all pass a finite policy model while the actual check is unsound. Direct boundary oracles prevent that substitution.

## Impact Register

### I-001 — Public policy and diagnostic semantics
- Action: update
- Surface: `contracts/json/decision.md`, external dependency rules, selected declaration rules, repeated evidence, identity and changed-input attribution sections.
- Required by: D-003, D-005, D-006, D-007, D-011, D-010, D-013
- Resulting authority: D-003
- Contract requirement: Extend existing normative semantics with the selected optional fields, principal verdicts, known-versus-unknown boundaries and raw-dot baseline attribution; clarify the pre-existing normalized external changed-alias term without changing old output. Keep JSON2 response shape, inactive optional-rule behavior and legacy normalized-route projections; raw native-route correctness changes follow D-009 and D-010.

### I-002 — Policy schema admission
- Action: update
- Surface: `contracts/json/policy.schema.json`, both dialect branches and shared external-dependency definitions.
- Required by: D-002, D-003
- Resulting authority: D-002
- Contract requirement: Admit only the selected closed optional configuration and registration-only bindings, align coarse shapes with pure runtime validation and reject unsupported language/source forms. Existing published configurations remain valid.

### I-003 — Product and architecture documentation
- Action: update
- Surface: `docs/spec/requirements.md` Policy and Complete bounded inspection; `docs/spec/architecture.md` Plan, Inspection, Dart implementation and observation ownership.
- Required by: D-001, D-002, D-003, D-006, D-007, D-011, D-009, D-012, D-013, D-015
- Resulting authority: D-001, D-002, D-015
- Contract requirement: Replace current name-only limits where behavior is extended, retain the explicit registry boundary and Dart-only product scope, and describe the selected pure codec, shared file predicate, evidence admission and original-route replay owners. Keep future host feasibility separate from supported behavior.

### I-004 — Provenance and physical-route guidance
- Action: update
- Surface: `contracts/compatibility/package-provenance.md`; `docs/implementation/dart-check.md`; `docs/implementation/filesystem-io.md` Physical observations.
- Required by: D-003, D-004, D-007, D-011, D-009, D-010, D-012
- Resulting authority: D-004, D-009, D-010
- Contract requirement: Extend proof transport and raw declaration distinctions, document typed native-walk and terminal-absence evidence, remove the documented replay discrepancy when repaired, and retain actual-origin and ordinary-working-copy limits.

### I-005 — Acceptance and independent finite specification
- Action: update
- Surface: `docs/spec/acceptance.md`; `contracts/README.md`; `contracts/json/entrypoint_oracle.dart` and existing linked external-dependency/declaration fixtures and their registrations.
- Required by: D-003, D-016
- Resulting authority: D-016
- Contract requirement: Add independent finite expectations for selected policy results and direct acceptance families from A; document actual route limits. Finite tables do not become runtime truth or certify acquisition, compiler, filesystem, process or installation behavior.

### I-006 — Exact bundle receipt
- Action: update
- Surface: `contracts/manifest.json`, inventory and hashes of the final changed contract bundle.
- Required by: D-003
- Resulting authority: D-003
- Contract requirement: Refresh the existing byte receipt only after corresponding normative, schema and finite-fixture bytes settle; verify exact enumeration and hashes without treating receipt validity as behavioral proof.

### I-007 — Plan executable policy authority
- Action: update
- Surface: `lib/src/plan/plan.dart`, `policy_definition.dart`, `policy_schema.dart`, `policy_loader.dart` and coherent pure Plan codec extractions; existing module-structure enforcement consumers when those extractions require them.
- Required by: D-001, D-002, D-003, D-004, D-005, D-006, D-007, D-008, D-011
- Resulting authority: D-001, D-002
- Contract requirement: Implement the sole selected grammar, immutable normalized state and predicates, sharing owner-level file permission with current modes. Atomically replace old section consumers and preserve module direction enforcement as its own current authority.

### I-008 — Dart factual acquisition authority
- Action: update
- Surface: `lib/src/inspection/project_evidence.dart`, `dart_declarations.dart`, `dart_provenance_inputs.dart`, `dart_packages.dart`, `dart_target_resolver.dart`, `dart_flutter.dart`, their existing named-target producers and adapter request consumers.
- Required by: D-001, D-002, D-003, D-004, D-007, D-008, D-011, D-009, D-012
- Resulting authority: D-004, D-012
- Contract requirement: Transport successful optional file and normalized native declaration facts, typed decode failures and occurrence completeness through the existing project lifetime; retire superseded flat evidence atomically without adding policy capability or source counts.

### I-009 — Shared physical observation authority
- Action: update
- Surface: `lib/src/io/physical_paths.dart`, `lib/src/inspection/dart_resources.dart`, `input_observation.dart`, `observations.dart`, `physical_paths.dart` and their existing native acquisition/recheck consumers.
- Required by: D-001, D-003, D-009, D-010
- Resulting authority: D-009, D-010
- Contract requirement: Fix native segment traversal and original-route replay at the shared owners, preserving all current transports, alias transactions, old normalized projections and truthful raw-dot baseline locations.

### I-010 — Terminal assessment authority
- Action: update
- Surface: `lib/src/inspection/assessment.dart`, existing repeated-evidence, declaration, local-target diagnostic and coverage consumers.
- Required by: D-001, D-003, D-005, D-008, D-011, D-013
- Resulting authority: D-005, D-013
- Contract requirement: Reconcile requested file facets and dependent declaration evidence after raw conflict admission and before coverage, share target-status mapping, and preserve independent findings, actual counts and unchanged named wire facts.

## Assurance Register

### A-001 — Owner and dependency separation
- Verifies: D-001/owner, D-001/dependency, D-015/dependency, I-007
- Claim: Policy, acquisition, evaluation and physical replay remain at their selected owners with valid dependency directions.
- Failure: Adapter-reachable code evaluates policy, Plan acquires runtime evidence, or a declaration has a separate direct/layer/public decision path.
- Oracle: Inspect current import/reachability authority and exercise returned Plan decisions in all three file-access modes against independently chosen shared direct/layer/public cases, together with real Inspection findings from the same policy.
- Proxy risk: Module graph conformance alone cannot detect duplicated semantic decisions; decision examples alone cannot prove direction isolation.
- Evidence constraints: Combine existing module-direction enforcement with module-level behavior and current source ownership inspection; do not lock helper count or copy privilege lists.
- Architecture seam: Pure Plan predicates, Inspection evidence handoff and existing module-structure enforcement.

### A-002 — Closed immutable configuration
- Verifies: D-002/policy, D-002/recognition, D-002/state_data, I-002, I-007
- Claim: Both dialects admit exactly the selected extension before acquisition and publish one immutable rule generation with exact original pointers.
- Failure: Unsupported namespace/form/reference is admitted, impossible required rules publish, caller/file mutation changes returned decisions, or invalid policy starts manifest/SDK work.
- Oracle: Load actual policies with independent positive and invalid shape/reference cases, inspect returned decisions/pointers, mutate original containers and policy files, and observe whether any runtime acquisition was issued on rejected input.
- Proxy risk: Schema acceptance alone cannot establish semantic references, immutability or absence of effects.
- Evidence constraints: Use owning loadPlan results plus real acquisition controls and schema/runtime conformance; include scoped npm-looking names rejected today and qualified Pub central keys admitted.
- Architecture seam: Plan admission and immutable returned query model.

### A-003 — Compatibility and atomic internal replacement
- Verifies: D-003/compatibility, D-003/migration_retirement, D-003/source_of_truth, D-003/order, I-007, I-008
- Claim: Existing configuration admission and no-rule policy behavior remain compatible, with native-route corrections bounded by D-009 and D-010; all supported consumers change together without a second schema or writer authority.
- Failure: Legacy queries/counts/URIs change outside the selected shared native corrections, inactive roots are read, old section consumers ignore new rules, or syntax is exposed before enforcement.
- Oracle: Compare existing and extended policies through loadPlan, actual Inspection and captured/real CLI routes, including known old normalized aliases and legacy-only bindings; inspect every current producer/consumer for retirement of old semantics.
- Proxy risk: Compiling changed signatures or matching fixtures alone cannot prove retained behavior or absence of inactive reads.
- Evidence constraints: Preserve exact actual policy hashes rather than demanding equal hashes across different bytes; process and installed claims require their own executed route.
- Architecture seam: Existing policy loader, check report and CLI JSON2 transport.

### A-004 — Actual library file versus literal spelling
- Verifies: R-001, D-004/policy, D-004/source_of_truth, I-008, I-007
- Claim: Entry rules independently observe the successful physical library file and exact decoded import spelling without changing origin or public identity.
- Failure: A physical alias or public symlink bypasses a private target rule, custom packageUri is treated as root/lib, literal normalization changes permission, or an unresolved/local endpoint receives a fabricated named key.
- Oracle: Inspect genuine prepared hosted and SDK/Flutter references, aliases, custom selected library roots and symlink targets through Inspection; compare real canonical files and exact source spellings with independent target/specifier expectations.
- Proxy risk: Constructed named facts can verify predicates but cannot certify actual namespace or compiler proof.
- Evidence constraints: Include ordinary SDK suffix mapping and exact embedder-key controls, native nonportable facet controls and local/unresolved same-spelling controls; count only actual executed prepared routes.
- Architecture seam: Successful native provenance to pure named-target handoff and Plan entry rules.

### A-005 — Repeated file facets and empty allow
- Verifies: D-005/policy, D-005/order, I-010, I-007
- Claim: Every actual proved peer agrees before a file-dependent verdict, independent literal/name findings survive and an empty target allow always yields a known denial without an invented unknown.
- Failure: A dissenting/unavailable positive file is ignored, an unresolved/absent peer vetoes proof, base facts are dropped solely for facet dissent, or coverage says complete despite a genuine required facet unknown.
- Oracle: Drive current repeated-evidence admission with actual attributed suppliers and independent expected reports for agreement, dissent, unavailable, absent and unresolved peers; inspect final facts, principal pointers, diagnostics and file/project completeness, including empty-allow fallback and exact-deny attribution.
- Proxy risk: Final wire deduplication or an isolated Plan predicate cannot expose lost suppliers or coverage timing.
- Evidence constraints: Exercise owning Assessment reconciliation and genuine adapter extraction separately; preserve unrelated compiler/input unknowns in empty-allow cases.
- Architecture seam: Terminal raw-admitted repeated evidence before coverage projection.

### A-006 — Central placement across the registry
- Verifies: R-001, D-006/policy, D-006/recognition, I-007, I-008, I-010
- Claim: A central allowed-root rule checks every raw occurrence at all registered roots, including roots with no section rules, without granting source permission.
- Failure: A foreign registration-only root escapes inspection, a stable alias chooses another rule, or use-owner assignment is incorrectly forced to equal manifest role.
- Oracle: Run source-empty actual roots with x allowed and required at infra, present only at app, at both, and at a registration-only utility root; inspect the missing/foreign findings, original pointers and actual observation ledger. Include a single package whose app manifest role permits placement while only infra source may use x.
- Proxy risk: A registry parser or finite name table cannot establish selected acquisition and owner separation.
- Evidence constraints: Unregistered roots are explicit controls outside the claim; include base and companion override occurrences and closed empty placement lists.
- Architecture seam: Plan binding registry and central placement joined to raw declaration occurrences.

### A-007 — Required presence and raw override independence
- Verifies: R-001, D-007/policy, D-007/recognition, I-007, I-008, I-010
- Claim: Required absence is established only by complete native name evidence, and both raw override files retain independent permission findings.
- Failure: Imports are needed to trigger checking, another section/root/override satisfies required, malformed or missing base becomes empty, numeric-key faults suppress a valid missing-Pub-name proof, or effective replacement erases a forbidden base.
- Oracle: Inspect actual source-empty manifests and companion files with independent presence expectations, including completed invalid-key scans, cancelled/unfinished scans, syntax/duplicate/nonmapping documents, absent/null sections and companion-only/base-only forbidden entries.
- Proxy risk: A known empty supplied name set cannot certify that a real document was completely enumerated.
- Evidence constraints: Observe actual strict reads and section status through Inspection, preserve independent valid peer findings and verify inactive companion is not read.
- Architecture seam: Native complete-name evidence to required predicate and raw per-file override admission.

### A-008 — Declaration form and target package validity
- Verifies: R-001, D-011/policy, D-011/recognition, I-007, I-008, I-010
- Claim: A constrained Pub path declaration proves its normalized form, permitted physical root, actual package identity and required regular entry before access evaluation.
- Failure: Hosted/scalar/unknown-key/null source passes path, wrong-name or malformed target passes, missing entry is accepted, or operational uncertainty is reported as a known clean or wrong deterministic result.
- Oracle: Inspect actual local packages with independent expectations for every principal stage and distinction, including version optional/null, extra null key, relative/absolute valid routes, invalid source text, target syntax/duplicate/nonmapping/name faults, entry escape/nonregular/missing and injected operational faults.
- Proxy risk: YAML-shape checks alone cannot prove physical root, package existence, containment or failure typing.
- Evidence constraints: Use actual files and project resource observations; fault substitutions certify their specific recovery seam only and must not convert arbitrary exceptions into stable data invalidity.
- Architecture seam: Native declaration decoder and demanded target proof to pure Plan constraint verdict.

### A-009 — Manifest-role ambiguity isolation
- Verifies: R-001, D-008/policy, D-008/recognition, I-007, I-008, I-010
- Claim: Static and physical manifest roles are admitted unambiguously without granting hidden ownership or discarding independent findings.
- Failure: Explicit role contradicts lexical owned module, canonical escape/different owner silently selects one role, excluded source gains hidden owns, or dependent ambiguity suppresses independent required/name/form/placement findings.
- Oracle: Load and inspect real lexical/canonical owner combinations with controlled aliases, including every owned/nonowned rule in D-008 and two bindings of one physical manifest with different roles; compare role-dependent unknowns and independent known findings.
- Proxy risk: Lexical Plan.owner calls cannot prove actual canonical identity or source-manifest association.
- Evidence constraints: Admit real physical identities before owner queries and include non-NFC/unrepresentable cases without renaming; known nonowned states remain distinct from unavailable identity.
- Architecture seam: Physical manifest admission to explicit/static declaration role reconciliation.

### A-010 — Actual entry ownership and shared access
- Verifies: R-001, D-001/owner, D-011/policy, I-007, I-010
- Claim: Local declaration access uses the actual entry owner and the same direct/layer/exact-public permission as existing file modes.
- Failure: Same-role bypass precedes target admission, explicit manifest owner grants entry privileges, entry owner differs from binding, or a private/layer-forbidden target passes.
- Oracle: Use real source manifests outside source scope and actual entry files covering excluded/outside/unowned, mismatched role, same-owner and cross-owner direct/layer/public combinations; compare Plan file-mode and Inspection declaration findings with independent expected principal reasons.
- Proxy risk: Comparing two calls to the same predicate without independent expectations could duplicate the same defect.
- Evidence constraints: Verify both mode parity and independent truth tables; preserve existing denial-pointer ownership and actual source-target attribution.
- Architecture seam: Admitted canonical target plus declaration-owner ID to shared Plan file predicate.

### A-011 — Kernel-order native trace and absence
- Verifies: D-009/recognition, D-009/order, I-009
- Claim: Shared tracing never collapses invalid intermediate walks and admits absence only at a valid actual terminal.
- Failure: noSuchDirectory/../missing or file/../exists is accepted, link-to-file dot continuation passes, dangling alias becomes absent leaf, or inaccessible notFound is treated as confirmed absence.
- Oracle: Compare shared trace and real acquisition outcomes against native operations on actual directories, files and links, including symlink/../core, both-absent valid and invalid routes, recursive target plus outer continuation, parent access faults and terminal appearance.
- Proxy risk: Final endpoint equality/absence or a mocked resolver cannot distinguish the invalid both-absent case.
- Evidence constraints: Execute on each claimed host with actual link/junction capabilities, observe completed hop/prefix/parent evidence and ensure no fictitious collapsed full endpoint is published. Report skips separately.
- Architecture seam: Existing PhysicalPaths trace and concrete async/synchronous observation transports.

### A-012 — Native replay and baseline output identity
- Verifies: D-010/state_data, D-010/temporal, D-010/compatibility, I-009
- Claim: Every original route and old hop is independently rechecked, and meaningful raw-dot changes report truthful baseline locations while old normalized output stays compatible.
- Failure: URI roundtrip loses a native segment, a new alias escapes recheck, retargeting publishes the new or lexically collapsed location, an absent baseline uses a fictitious path, or old normalized external changed aliases change meaning silently.
- Oracle: Acquire and retarget actual raw-dot routes, mutate old hops independently, create valid absent terminals and inspect final inputs/aliases/changed_inputs and incomplete status; contrast normalized legacy aliases and outside-repository baselines against their actual old native endpoints.
- Proxy risk: Hop replay alone misses newly introduced links; valid JSON alone cannot prove location truth or replay of the original route.
- Evidence constraints: Assert actual native baseline and final filesystem state through existing check results; validate truthful platform URI rendering and unchanged JSON2 shape separately from source-level feasibility probes.
- Architecture seam: Immutable original observations, final independent recheck and existing identity projection.

### A-013 — Acquisition isolation, occurrence state and cancellation
- Verifies: D-012/state_data, D-012/temporal, D-012/recognition, I-008
- Claim: Pre-SDK acquisition retains completed compact occurrences with independent statuses, stops later work after delivered cancellation and preserves independent findings under document/SDK faults.
- Failure: One file/section fault erases valid peers, repeated slot occurrences collapse, raw YAML survives a yield, skipped work proves absence, cancelled work continues issuing reads, or warm SDK replay inherits another project's prefix.
- Oracle: Observe actual per-project resource reads and check outcomes across base/companion duplicate slots, malformed independent sections, known source names with bad unrelated sections, SDK failure, warm preparation and delivered cancellation before and between source/target transactions; inspect retained-state lifetime at the owning transaction boundary.
- Proxy risk: A passing report alone cannot prove bounded retained parse state, actual cancellation delivery or which project supplied observations.
- Evidence constraints: Combine real acquisition and delivered signal evidence with bounded owner inspection; distinguish already-issued synchronous work from later issuance and keep fixture failure history separate from compiler listing history.
- Architecture seam: Project admission's source-first and target-demand phases in the existing provider lifetime.

### A-014 — Conflict and terminal projection order
- Verifies: D-013/order, D-013/temporal, I-010
- Claim: Conflicted suppliers cannot produce verdicts, all new unknowns affect coverage before publication and late changes preserve independent findings.
- Failure: A raw-invalidated project contributes a declaration decision, a file-facet unknown appears under complete coverage, a partial report escapes during a callback/yield, or final mutation erases an unrelated known violation.
- Oracle: Use actual multiple suppliers with conflicting bytes/aliases, terminal handle-close faults, repeated target facets and independent violating roots; inspect final project/file status, retained facts, counts, diagnostics and output timing under actual recheck mutation and cancellation.
- Proxy risk: Final diagnostic presence alone does not prove absence of earlier disputed policy evaluation or actual terminal resource retirement.
- Evidence constraints: Observe existing admission/retirement seam and emitted terminal transport in addition to result values; keep source/context/edge conservation truthful and raw baseline order unchanged.
- Architecture seam: Terminal retirement, ordered raw gate, facet preparation, coverage and independent report publication.

### A-015 — Work bounds and memo invariants
- Verifies: D-014/state_data, I-007, I-008
- Claim: Preparation, decoding, matching, observation and retained state obey D-014 without displacing work into later lifecycle phases.
- Failure: An import triggers declaration decoding, distinct actual routes disappear behind a memo, target-name results cross project/content identities, a synchronized membership copy drifts, or long physical projection keys are retained as an unrequired cache.
- Oracle: Trace actual source and target decode attempts separately from provenance/recheck reads on repeated edges, alias bindings, conflicting content and multiple projects; inspect retained compact state and policy-query/publication/cleanup activity against the explicit workload units.
- Proxy risk: Wall time, total read counts or an isolated cache-hit counter can hide route observation work and incorrect attribution.
- Evidence constraints: Bound semantic attempts and lifetimes rather than private container names; retain every mandatory native observation and report actual populations without claiming universal memory superiority.
- Architecture seam: Immutable Plan generation, project-local target-name reuse and eager evidence lifetime.

### A-016 — Negative evidence remains quarantined
- Verifies: D-016/negative_proof_fixture, I-005
- Claim: Independent fixture/reference evidence challenges each invalid state without creating runtime recognition or overstating measured coverage.
- Failure: Expected values call production predicates, fixture-only names gain privileges, a finite table certifies compiler origin, or unexecuted host/process routes are reported as accepted.
- Oracle: Compare independent expected outcomes with actual owning-seam results using varied ordinary inputs and inspect production recognition plus evidence reports for fixture-specific branches and unsupported route claims.
- Proxy risk: A green finite inventory can coexist with incorrect native behavior and cannot certify absence of unrelated special cases by itself.
- Evidence constraints: Retain direct behavioral families A-004 through A-015 and distinguish compiler, native, CLI, installed and platform evidence; no new public test seam or copied runtime inventory.
- Architecture seam: Existing module seams, independent contract reference and actual route acceptance reports.

### A-017 — Durable normative transition agreement
- Verifies: I-001, I-003, I-004, D-003/source_of_truth
- Claim: Existing normative owners express the selected behavior and limits without a conflicting design, history, fixture or copied catalogue becoming durable authority.
- Failure: Current name-only/override limits remain after changed behavior, native replay guidance contradicts implementation, changed-alias wording silently changes old output, or documentation asserts TypeScript support from generic interfaces.
- Oracle: Read each affected normative section against returned module/report/process behavior and the selected boundary, checking policy shape, principal pointers, exact raw scope, native attribution and acceptance limits in both directions.
- Proxy risk: Text matching, duplicate tables or prose parsers can certify synchronized incorrect text without establishing meaning.
- Evidence constraints: Review actual owners and observable behavior directly; historical design/plan remain historical and receive no normative rewrite.
- Architecture seam: Existing product, architecture, public contract and physical/provenance documentation owners.

### A-018 — Bundle receipt is an exact byte projection
- Verifies: I-006
- Claim: The receipt enumerates and hashes the final contract bundle exactly after settled edits.
- Failure: A changed/new/deleted bundle file is omitted, stale or recorded with another file's hash.
- Oracle: Independently enumerate the actual bundle and compare its bytes and SHA-256 values with the existing receipt mechanism's result.
- Proxy risk: Receipt success proves only inventory and bytes, never any behavioral or route acceptance.
- Evidence constraints: Use the existing authoritative bundle boundary and receipt verifier rather than introducing another inventory or generated authority.
- Architecture seam: Existing contract bundle receipt lifecycle.

### A-019 — Independent finite comparator sensitivity
- Verifies: I-005
- Claim: Within the new finite rule-comparison domain, independently specified correct results are accepted and incorrect verdicts, principal pointers and attribution are rejected.
- Failure: The finite reference silently skips an entrypoint, required, placement, override or source/path constraint rule, accepts the wrong allow/deny/unknown outcome or principal pointer, or confuses an occurrence's project, manifest/section or source attribution.
- Oracle: Present independently hand-specified valid result/evidence pairs to the finite comparator, then separately present otherwise valid results with each new decision family deliberately contradicted, omitted or misattributed. Require acceptance of correct pairs and rejection of each incorrect verdict, principal pointer and attribution, including required-absence completeness and unavailable-file versus empty-allow outcomes.
- Proxy risk: Production tests, fixture registration and quarantine inspection can all pass while this comparator is stale or always accepts; rejection due only to unrelated malformed JSON is not sensitivity to the selected semantic error.
- Evidence constraints: Supply proof keys, physical-file/source-form facts, native completeness and occurrence identity independently where needed by the finite claim; never infer native provenance from public URI or call production predicates for expectations. Compare only the declared new policy/result and diagnostic fields of owned-source named references and explicit raw binding/collection occurrences; unrelated compiler, source-discovery and operational diagnostics stay outside this comparator. Finite acceptance establishes the comparator's bounded semantics only, not acquisition, compiler, filesystem, process or host behavior.
- Architecture seam: Existing independent contract reference and linked finite inputs, separate from production evaluation and actual-route acceptance.

## Stop Conditions

### H-001 — Physical proof or source completeness cannot be represented
- Trigger: A supported native source can no longer distinguish stable invalidity, complete name absence, valid terminal absence or actual file/owner identity within the selected evidence boundary.
- Invalidates: D-004, D-007, D-008, D-011, D-009, D-012
- Resolution requires: Obtain exact current native/compiler evidence and resolve the affected proof boundary before continuing dependent work; do not substitute spelling, location heuristics or a clean fallback.

### H-002 — Observation lifetime or output truth cannot be preserved
- Trigger: Original-route replay, truthful baseline location, actual supplier order or pre-coverage uncertainty requires a changed public result shape, untraced fallback, lost independent findings or a new synchronization owner.
- Invalidates: D-003, D-005, D-010, D-013, A-012, A-014
- Resolution requires: Re-enter architecture for the affected compatibility, lifecycle or admission decision with a concrete counterexample; retain known findings and incomplete status until resolved.

### H-003 — Future-language work enters current completion scope
- Trigger: A contract attempts to admit TypeScript/another adapter, execute external content mapping, adopt a runtime bridge or claim host support without actual feasibility and descriptor/distribution decisions.
- Invalidates: D-015, I-003
- Resolution requires: Define and accept that separate language integration, pin current native sources and run its actual compiler-host/packaging acceptance gate before supported-product claims.

### H-004 — A measured cost contradicts the selected bounded route
- Trigger: Actual supported populations demonstrate unacceptable source-first demand retention or repeated file-projection cost that cannot meet a concrete accepted requirement within D-014.
- Invalidates: D-012, D-014, A-015
- Resolution requires: Measure the actual populations and retained ownership costs, then resolve only the affected scheduling/cache decision with explicit lifecycle, observation and invalidation invariants.

## Contract Interface

- Profile: `BEHAVIOR_CHANGE`
- Obligations: `SEAM_MIGRATION`, `PUBLIC_API_CHANGE`, `SEQUENCED_MIGRATION_AND_RETIREMENT`, `NEGATIVE_PROOF_AND_FIXTURE_QUARANTINE`, `TEMPORAL_SURFACE_CLOSURE`, `SOURCE_OF_TRUTH_SINGULARITY`, `WORK_BUDGET_CLOSURE`
- ADR Impact: none
- Sources: S-001, S-002, S-003, S-004, S-005, S-006, S-007, S-008, S-009, S-010, S-011, S-012, S-013, S-014, S-015, S-016, S-017, S-018, S-019, S-020, S-021, S-022, S-023, S-024, S-025, S-026, S-027, S-028, S-029, S-030, S-031, S-032, S-033, S-034, S-035
- Requirements: R-001, R-002, R-003, R-004, R-005, R-006, R-007, R-008, R-009, R-010
- Commitments: D-001, D-002, D-003, D-004, D-005, D-006, D-007, D-008, D-009, D-010, D-011, D-012, D-013, D-014, D-015, D-016
- Assurance: A-001, A-002, A-003, A-004, A-005, A-006, A-007, A-008, A-009, A-010, A-011, A-012, A-013, A-014, A-015, A-016, A-017, A-018, A-019
- Impacts: I-001, I-002, I-003, I-004, I-005, I-006, I-007, I-008, I-009, I-010
- Stops: H-001, H-002, H-003, H-004

## Diagrams

None: D-001 identifies owners and D-009 through D-013 explicitly close native route, acquisition and terminal admission order without an additional diagram-owned interpretation.

## Readiness Matrix

### Architecture Closure

| Concern | Status | Support refs |
| --- | --- | --- |
| owner | closed | D-001 |
| in_scope | closed | D-001, D-006 |
| out_of_scope | closed | D-015 |
| source_of_truth | closed | D-003, D-004 |
| compatibility | closed | D-003, D-010 |
| order | closed | D-003, D-005, D-009, D-013 |
| policy | closed | D-002, D-004, D-005, D-006, D-007, D-008, D-011 |
| dependency | closed | D-001, D-015 |
| state_data | closed | D-002, D-010, D-012, D-014 |
| migration_retirement | closed | D-003 |
| temporal | closed | D-010, D-012, D-013 |
| atomicity | not_applicable | R-006, E-004 |
| negative_proof_fixture | closed | D-016 |
| recognition | closed | D-002, D-006, D-007, D-008, D-011, D-009, D-012 |

### Gate Closure

| Gate | Status | Support refs |
| --- | --- | --- |
| Owner-Level Fix | pass | D-001, R-003, E-009, A-001, A-010 |
| Ownership | pass | D-001, A-001, A-010 |
| Source-Of-Truth Singularity | pass | D-003, D-004, A-003, A-004, A-017 |
| Source-Truth Minimality | pass | D-003, D-004, R-008, A-003, A-004, A-017 |
| Boundary-Owned Policy | pass | D-002, D-004, D-005, D-006, D-007, D-008, D-011, A-002, A-004, A-005, A-006, A-007, A-008, A-009, A-010 |
| Dependency Direction | pass | D-001, D-015, A-001 |
| Outcome-Proof Fit | pass | A-004, A-005, A-006, A-007, A-008, A-009, A-010 |
| Verification | pass | A-001, A-002, A-003, A-004, A-005, A-006, A-007, A-008, A-009, A-010, A-011, A-012, A-013, A-014, A-015, A-016, A-017, A-018, A-019 |
| Future Pressure | pass | P-001, P-002, P-003, P-004, P-005 |
| Handoff Consumability | pass | CONTRACT, H-001, H-002, H-003, H-004 |
| Negative Proof And Fixture Quarantine | pass | D-016, A-016 |
| State/Data Ownership | pass | D-002, D-010, D-012, D-014, A-002, A-012, A-013, A-015 |
| Sequenced Migration And Retirement | pass | D-003, A-003 |
| Temporal Surface Closure | pass | D-010, D-012, D-013, A-012, A-013, A-014 |
| All-Or-Nothing Failure Boundary | not_applicable | R-006, E-004 |
| Bounded Recognition Scope | pass | D-002, D-006, D-007, D-008, D-011, D-009, D-012, A-002, A-006, A-007, A-008, A-009, A-011, A-013 |

## Open Blockers

None
