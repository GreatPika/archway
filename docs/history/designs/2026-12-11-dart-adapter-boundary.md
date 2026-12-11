---
schema: architecture-design/v5
date: 2026-12-11
commit: 114b756e848c5913455c9cbbaacc6288f1c43de5
branch: main
disposition: READY_FOR_CONTRACT
outcome: R-001
---

# Design: Isolate Dart analysis behind the adapter

## Basis

### Sources

| ID | Kind | Locator | Use |
| --- | --- | --- | --- |
| S-001 | user | user request | Desired separation, minimum change, file trace, code naming audit and clean internal cutover |
| S-002 | repository | `AGENTS.md` | Authority and evidence boundaries |
| S-003 | repository | `docs/spec/requirements.md` | Product scope, supported language, policy semantics |
| S-004 | repository | `docs/spec/architecture.md` | Current owner map, phase and import contracts |
| S-005 | repository | `docs/porting.md` | Portability and scope of future ports |
| S-006 | prior_design | `docs/planning/designs/2026-12-02-packages-placement-and-occupancy.md` | Existing structural semantics and reconciliation boundary |
| S-007 | prior_design | `docs/history/designs/2026-12-02-dependency-entries-and-declarations.md` | Distinct native dependency identities and future-language constraints |
| S-008 | repository | `contracts/assignment/design.md` | Corpus, context admission, assignment, order and terminal retirement |
| S-009 | repository | `contracts/json/decision.md` | Public policy and result semantics |
| S-010 | repository | `contracts/compatibility/delivery.md` | Dart package and filesystem delivery boundary |
| S-011 | repository | `docs/spec/acceptance.md` | Independent acceptance routes |
| S-012 | repository | `lib/src/cli/cli.dart` | Current command composition |
| S-013 | repository | `lib/src/cli/cli_output.dart` | Public tool-version projection |
| S-014 | repository | `lib/src/plan/policy_loader.dart` | Policy load and publication boundary |
| S-015 | repository | `lib/src/plan/policy_schema.dart` | Existing concrete schema dependencies |
| S-016 | repository | `lib/src/plan/policy_admission.dart` | Binding role and exact declaration checks |
| S-017 | repository | `lib/src/plan/plan.dart` | Concrete section demand and declaration lookup in the policy model |
| S-018 | repository | `lib/src/plan/pub_policy_codec.dart` | Native vocabulary, generic policy forms and raw Pub source decoder |
| S-019 | repository | `lib/src/inspection/inspection.dart` | Concrete assembly, invocation sequencing and replay |
| S-020 | repository | `lib/src/inspection/project_evidence.dart` | Corpus selection, request and context evidence |
| S-021 | repository | `lib/src/inspection/corpus.dart` | Independent source and MAIN acquisition |
| S-022 | repository | `lib/src/inspection/assessment.dart` | Pure assignment and declaration or repeated-evidence assessment |
| S-023 | repository | `lib/src/inspection/placement.dart` | Exact and symbolic structural proof |
| S-024 | repository | `lib/src/inspection/forbidden_paths.dart` | Source and MAIN gap classification |
| S-025 | repository | `lib/src/inspection/source_coverage.dart` | Source domains beyond admitted corpus rows |
| S-026 | repository | `lib/src/inspection/dart_adapter.dart` | Concrete project sessions and retirement |
| S-027 | repository | `lib/src/inspection/dart_runtime.dart` | Invocation-local SDK caching |
| S-028 | repository | `lib/src/inspection/observed_inputs.dart` | Original-route replay |
| S-029 | repository | `test/module_structure_test.dart` | Existing import-direction enforcement |
| S-030 | repository | `lib/src/plan/repository_path.dart` | Portable component rejection |
| S-031 | repository | `lib/src/inspection/dart_context.dart` | Dart context MAIN consumer |
| S-032 | repository | `lib/src/inspection/dart_declarations.dart` | Native declaration consumer and raw source decoder caller |
| S-033 | repository | `lib/src/inspection/dart_packages.dart` | Pub provenance MAIN consumer |
| S-034 | repository | `lib/src/inspection/dart_flutter.dart` | Selected Flutter SDK package MAIN consumer |
| S-035 | repository | `lib/src/inspection/report.dart` | Inspection result boundary |
| S-036 | repository | `.agents/rules/naming.md` | Code naming and established spellings |

### Source Coverage

| Kind | Sources or none |
| --- | --- |
| prior_design | S-006, S-007 |
| research | none |
| plan | none |
| user | S-001 |
| repository | S-002, S-003, S-004, S-005, S-008, S-009, S-010, S-011, S-012, S-013, S-014, S-015, S-016, S-017, S-018, S-019, S-020, S-021, S-022, S-023, S-024, S-025, S-026, S-027, S-028, S-029, S-030, S-031, S-032, S-033, S-034, S-035, S-036 |
| other | none |

### Evidence

| ID | Source | Locator | Observed fact |
| --- | --- | --- | --- |
| E-001 | S-002 | `lines 3-5` | Repository specifications and contracts are authoritative and conflicts block dependent work. |
| E-002 | S-003 | `lines 219-221` | Both policy dialects admit only Dart projects and use exact Dart/Pub dependency selectors with original attribution. |
| E-003 | S-003 | `lines 249-256` | The source corpus is independent of compiler participation and the check preserves coverage, uncertainty and physical alias evidence. |
| E-004 | S-004 | `lines 336-343` | CLI, Plan, Inspection and Bootstrap are the four owners, and Inspection directly depends on the concrete Dart adapter today. |
| E-005 | S-004 | `lines 352-372` | Plan separates the loader, pure admission, query model and current Pub rule codec. |
| E-006 | S-004 | `lines 526-554` | Existing direction excludes evaluation from Dart acquisition and preserves a compiler-independent assessment and one invocation-wide phase sequence. |
| E-007 | S-005 | `lines 25-39` | The porting guide separates portable policy, real compiler evidence and future concrete implementations without a framework. |
| E-008 | S-006 | `lines 102-106` | The active structural design keeps native package handling separate and requires reconciliation before dependent A/C semantics. |
| E-009 | S-006 | `lines 746-764` | The structural design reopens its owning boundary for selector disagreements, unrepresentable structural checks, new identity semantics or missing replay. |
| E-010 | S-007 | `lines 268-275` | The prior design separates slot, actual package identity, literal and compiler target and defers concrete support for other languages. |
| E-011 | S-008 | `lines 30-42` | The assignment contract fixes source census, atomic admission, diagnostic text, freeze, extraction, close, projection and independent replay. |
| E-012 | S-009 | `lines 3-9` | Policy dialect and JSON2 versions are independent and Dart metadata has distinct no-project, pre-SDK-failure and successful-SDK cases. |
| E-013 | S-009 | `lines 44-53` | Queries acquire no source or SDK and check exposes corpus, contexts, facts, status and completeness under a closed transport. |
| E-014 | S-009 | `lines 948-994` | Original declaration pointers, logical placement, canonical MAIN roles and scoped required absence are different obligations. |
| E-015 | S-010 | `lines 22-38` | Dart owns installation and AOT, and source aliases and observed resolver aliases have different filesystem treatment. |
| E-016 | S-011 | `lines 346-377` | Real compiler, cancellation, standalone, Flutter and installation claims require separate evidence routes. |
| E-017 | S-012 | `lines 46-64` | CLI calls Inspection for check and uses a distinct policy command path. |
| E-018 | S-012 | `lines 103-109` | The policy command path calls the shared loader. |
| E-019 | S-013 | `lines 123-139` | CLI overlays Report values on fixed JSON2 version keys and nullable defaults. |
| E-020 | S-014 | `lines 26-83` | The policy loader hashes accepted bytes, runs pure admission, checks references and then publishes a result. |
| E-021 | S-015 | `lines 150-260` | Closed external rule admission uses Pub selector and section vocabulary in original-pointer precedence. |
| E-022 | S-015 | `lines 293-309` | Project schema directly compares the adapter field with Dart. |
| E-023 | S-016 | `lines 356-377` | Binding admission derives the lexical MAIN owner from the Pub basename. |
| E-024 | S-016 | `lines 518-534` | Static required placement constructs a package-qualified key before admitting the Plan. |
| E-025 | S-016 | `lines 545-614` | Project binding admission contains the Dart check, label and Pub declaration-rule construction. |
| E-026 | S-017 | `lines 167-218` | Plan constructs ordered declaration demands and uses the package prefix in its runtime declaration-placement lookup. |
| E-027 | S-018 | `lines 5-65` | The Pub codec combines concrete names, collections, MAIN and namespaces with shared closed rule validation. |
| E-028 | S-018 | `lines 197-254` | Declaration normalization shares the file with raw Pub path-source extraction. |
| E-029 | S-019 | `lines 49-105` | Inspection loads Plan, builds the corpus, then creates Dart runtime composition and holds concrete handles. |
| E-030 | S-019 | `lines 160-209` | Inspection admits all projects before assignment and extraction, then closes handles before merging evidence and assigning Dart versions. |
| E-031 | S-019 | `lines 296-341` | Inspection finalizes assessment and independently rechecks inputs before deciding completeness. |
| E-032 | S-020 | `lines 9-57` | The immutable sorted corpus has an additional lazy adapter-specific selection map and first-request scan. |
| E-033 | S-020 | `lines 119-141` | Project requests derive expected files through the corpus adapter filter. |
| E-034 | S-020 | `lines 416-446` | Common context admission compares actual descriptors and membership and spells its messages with a Dart label. |
| E-035 | S-020 | `lines 525-535` | Source recognition uses exact final extension and a separate suffix-possibility predicate. |
| E-036 | S-021 | `lines 348-359` | Independent package discovery compares a directory entry against the concrete MAIN basename. |
| E-037 | S-021 | `lines 431-466` | The source corpus adds a file only after recognition and completed acquisition. |
| E-038 | S-022 | `lines 29-62` | Assignment classifies corpus files again to select participating projects. |
| E-039 | S-022 | `lines 96-109` | Late project conflict qualification also reclassifies admitted paths. |
| E-040 | S-022 | `lines 999-1014` | Repeated evidence disagreement is decided by Assessment and has concrete Dart presentation. |
| E-041 | S-022 | `lines 1117-1128` | Role qualification constructs a lexical MAIN address independently of its physical owner. |
| E-042 | S-023 | `lines 752-776` | The folded suffix proof enumerates possible original name endings before normalization and lowercase. |
| E-043 | S-023 | `lines 974-1017` | Pending names use distinct one-character and longer-name evidence with one fixed final character. |
| E-044 | S-023 | `lines 1191-1204` | An unfixed name witness currently inserts literal starter and continuation characters. |
| E-045 | S-023 | `lines 1346-1366` | A structural special's possible source names depend on exact suffix and native-name admission. |
| E-046 | S-024 | `lines 255-268` | Forbidden source gaps use exact endpoint testing and suffix feasibility separately. |
| E-047 | S-024 | `lines 731-790` | MAIN search and unfinished-coverage proofs use the concrete manifest basename. |
| E-048 | S-025 | `lines 109-118` | Coverage can classify potential source paths outside the already admitted list. |
| E-049 | S-026 | `lines 33-52` | A concrete adapter owns invocation runtime access and prepares per-project admissions. |
| E-050 | S-026 | `lines 105-130` | Admitted evidence holds actual atoms, observations and issues separately from the compiler handle. |
| E-051 | S-026 | `lines 340-378` | The handle owns original contexts and turns close faults into evidence before guaranteed detachment. |
| E-052 | S-027 | `lines 23-45` | SDK preparation caches its result and its own observed inputs for warm project replay. |
| E-053 | S-028 | `lines 92-144` | Replay independently visits original inputs and hop witnesses even after a failure. |
| E-054 | S-029 | `lines 496-518` | The production import graph already enforces concrete-to-evaluation, pure assessment and runtime capability directions. |
| E-055 | S-030 | `lines 4-7` | Reserved device stems are invalid even with a file suffix. |
| E-056 | S-030 | `lines 17-49` | The shared portable normalizer owns Unicode normalization and component admission. |
| E-057 | S-031 | `line 189` | Dart context admission uses the concrete MAIN basename. |
| E-058 | S-032 | `lines 48-85` | Native declarations read ordered selected collections and retain the logical MAIN path. |
| E-059 | S-032 | `lines 497-516` | Native declaration acquisition calls the raw Pub path-source decoder. |
| E-060 | S-033 | `lines 114-122` | Pub provenance acquires the concrete MAIN at the selected package root. |
| E-061 | S-034 | `lines 321-331` | Flutter package proof reads the concrete MAIN of the selected package instance. |
| E-062 | S-035 | `lines 5-18` | The Inspection report currently carries a tool-version map across its private result seam. |
| E-063 | S-036 | `lines 22-45` | Code names use established spelling, actual responsibilities and necessary context at call sites. |
| E-064 | S-036 | `lines 75-103` | Code files are named with their declarations by primary responsibility, and a rename must preserve applicable external contracts and check real references. |
| E-065 | S-020 | `lines 334-355` | A directive operand records a locus, ordinal and direct dependency fact for later reconciliation. |

### Requirements

| ID | Kind | Statement | Basis | Open shape |
| --- | --- | --- | --- | --- |
| R-001 | outcome | Make Dart an adapter of the analysis core by removing concrete Dart/Pub recognition and analyzer capabilities from common policy and inspection. Use the smallest complete owner-level change. | S-001, E-004, E-021, E-027, E-029, E-037, E-043 | Internal identifiers, library splitting and local algorithms within the selected boundaries remain open. |
| R-002 | user_decision | Adopt the replacement internal boundary directly. Retire old internal paths and signatures in the same change without shims, defaults or parallel compatibility routes. | S-001, E-017, E-025, E-029 | Exact consumer edit order during preparation and local call shapes remain open within one coherent publication. |
| R-003 | constraint | Retain Dart as Archway's implementation and delivery runtime for the analysis boundary change. Keep the single current production Dart selection and current policy and JSON2 routes. | S-001, E-002, E-007, E-012, E-015 | Local CLI transport DTOs and names remain open. |
| R-004 | repository_rule | Respect the current policy, public transport, assignment and physical evidence contracts. Keep policy-only commands free of source, resolver and SDK work. | E-001, E-002, E-011, E-012, E-013, E-014 | Verification mechanics remain open within each required evidence route. |
| R-005 | constraint | Preserve independent structural predicates, declared pointer and file attribution, actual source and MAIN proofs, and native evidence boundaries of admitted structural and dependency work. Reconcile future dependent A/C changes under the active design's stops. | E-008, E-009, E-010, E-014, E-036, E-041, E-046 | Private factual projection shapes remain open under the existing meanings. |
| R-006 | exclusion | Exclude a new supported language, multiple active formats in one invocation, runtime plugins, an embedding API, independent process protocol, new policy or JSON dialect, and new delivery route. | E-002, E-007, E-010, E-012, E-015 | Future concrete hosts and wire changes require their own decisions. |
| R-007 | constraint | Preserve bounded work and lifetimes. One classified corpus, existing native demands and one SDK preparation outcome per check feed the existing ordered assessment and independent replay. Remove repeat adapter classification without displacing work into other phases. | E-003, E-005, E-006, E-011, E-032, E-037, E-052, E-053 | Local indexing and measurement technique remain open within the bound. |
| R-008 | constraint | Limit semantic proof of the alternate format to isolated fixtures. Production recognition remains closed to the current Dart selection and no evidence route may certify a compiler or delivery surface it did not exercise. | E-002, E-007, E-010, E-013, E-016 | Fixture tokens, layouts and staged fault mechanisms remain open if they directly differentiate the required cases. |
| R-009 | constraint | Preserve a file-level trace of the selected refactor for the next contract. Identify the action at each affected current owner and the proposed placement for new responsibilities. | S-001, E-004, E-017, E-020, E-029, E-054 | Proposed names for new private files and local splits describe the current projection. The owning layer and change are binding. |
| R-010 | constraint | Review proposed code and test names against the repository naming rules, using their actual role and consumers. Preserve current wire and policy identifiers under R-004. | S-001, E-063, E-064 | Suggested private names remain contingent on actual declarations and references at cutover. |

## Future Pressures

| ID | Pressure | Basis | Treatment | Closure refs | Accepted cost or risk |
| --- | --- | --- | --- | --- | --- |
| P-001 | A concrete future language may need richer dependency identities, native naming rules, source shapes or MAIN semantics. | R-005, R-006, E-007, E-009, E-010 | deferred | D-002, D-003, I-002 | A hyphenated continuation needs a bounded path and pointer proof. A scoped name containing a separator needs a separate portable name projection or structural proof and may require policy or wire changes. Host integration and mixed-format dispatch remain separate work. |
| P-002 | Future A/C consumers may require different selector, condition or diagnostic meanings. | R-005, E-008, E-009 | deferred | D-001, A-005 | Existing structural meanings remain authoritative until reconciliation settles a dependent change. |

## Decision Register

### D-001 — One composition and four owners
- Concerns: `form`, `owner`, `in_scope`, `out_of_scope`, `dependency`
- Lock: Make this an internal refactor at the existing four owners. CLI explicitly selects one concrete Dart composition for production. Plan owns pure policy shape, admission and verdicts. Inspection owns independent filesystem acquisition, evidence validation, assignment, assessment and replay. The Dart adapter owns native decoder, analyzer, SDK and Flutter effects and supplies factual requests/results through the private Inspection boundary. Concrete producers can import pure configuration, evidence, observation and path primitives but cannot reach Plan evaluation/loading, Assessment or Report. Plan and common Inspection cannot reach the concrete Dart adapter, Dart format or analyzer capabilities directly or transitively. Bootstrap stays within its current boundary. Apply R-006 and carry the owner-local file projections recorded in D-001 through D-007.
- Open: The working file projection adds `lib/src/inspection/inspection_adapter_binding.dart` for `InspectionAdapterBinding`, the value that couples a format with supplier operations and presentation. Update `lib/src/cli/cli.dart` to select `dartAdapterBinding` in `lib/src/inspection/dart_adapter.dart` and pass its format on policy-only routes. Keep the adapter implementation distinct from its binding. Use a short per-project projection of existing evidence and bound operations without exposing native state parameters. Private filenames, type names and local projection layout remain open under R-010.
- Basis: R-001, R-003, R-004, R-005, R-006, R-009, R-010, E-004, E-006, E-017, E-029, E-049, E-051, E-054
- Depends on: none
- Contract targets: `classification`, `owner`, `scope`, `dependency`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: One fixed composition and bound operations preserve the owners and current handles without a capability registry, a second pipeline, or a new package boundary.

### D-002 — Shared immutable format and policy admission
- Concerns: `source_of_truth`, `policy`, `state_data`, `recognition`
- Lock: The concrete composition supplies one immutable analyzed-project format to both policy-only loading and check. Plan holds the same format for the published generation. It describes the adapter ID and display label, source suffix vocabulary, exact portable MAIN basename, ordered declaration section IDs and required capabilities, one native token alphabet and namespaces. Schema uses the composed adapter ID for all projects, including validation of dialect blocks when the project list is empty. The package namespace qualifies both declaration placement and exclusive-owner selectors and is included in the use vocabulary by construction. Additional use namespaces are separate. Section and namespace components are nonempty lowercase ASCII identifier tokens beginning with a letter, continuing with letters, digits or underscore. Section IDs are unique and disjoint from project, root and owner. Native names use nonempty case-closed ASCII starter and continuation sets, with the starter set a subset of continuation, letters and underscore as possible starters and digits additionally as continuation. This finite input grammar keeps direct pointer segments exact. Keep closed rule validation, selection order, exact-byte load identity, original-pointer precedence and normalization in Plan. Use the same package qualification for the static required-versus-placement check and the published verdict. Keep raw Pub source decoding with native declarations. Concrete proof identities are supplied by the adapter, including opaque successful SDK keys, and are never relitigated as selector spelling.
- Open: The working projection adds `lib/src/plan/project_format.dart` for the pure `ProjectFormat` and `lib/src/inspection/dart_project_format.dart` for its concrete `dartProjectFormat` value. Update `lib/src/plan/policy_loader.dart`, `policy_schema.dart`, `policy_admission.dart` and `plan.dart` to pass and consume the format. Replace `lib/src/plan/pub_policy_codec.dart` with `lib/src/plan/dependency_rule_admission.dart`. The working names `validateDependencyRules` and `decodeDeclarationRules` distinguish closed validation from normalized value construction. Move raw Pub path decoding to the sole native caller's library `lib/src/inspection/dart_declarations.dart` as a private `_parsePathSource`. Route manifest consumers in `dart_context.dart`, `dart_declarations.dart`, `dart_packages.dart` and `dart_flutter.dart` to the concrete format. Private names remain open under R-010. User name-format predicates keep their existing role.
- Basis: R-001, R-003, R-004, R-005, E-002, E-020, E-021, E-022, E-023, E-024, E-025, E-026, E-027, E-028, E-058, E-059
- Depends on: D-001
- Contract targets: `source_of_truth`, `policy`, `state_data`, `recognition`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: One vocabulary feeds admission, native demand and the existing verdict algebra without repeated normalization or an independently editable registry.

### D-003 — Source and structural domain proof
- Concerns: `state_data`, `recognition`
- Lock: Inspect source paths using exact final extensions from D-002, drawn from a finite set of simple lowercase ASCII extensions. Check suffix compatibility only as a possibility in incomplete domains. Inspect MAIN with the exact configured basename. Preserve exact versus folded comparison, exclusions and no-follow admission. Keep intended logical MAIN address, admitted canonical identity and original observed route distinct, with logical diagnostic fallback derived from the format only where the required address is unavailable. No report path or name implies physical membership or reads. Stage A owns classification once for admitted source, freezes one sorted immutable corpus and shares it with all requests. Common assessment uses that corpus directly for same-format assignment and late project-conflict qualification. Discard the per-adapter selection scan/cache. Still classify physical or symbolic source candidates outside the admitted corpus. For pending placement use D-002's bounded native alphabet in both literal constraints and folded witnesses, choose the final original character before NFC and folding, and keep permitted original case families and absence proof. For free names construct an admissible witness long enough to avoid reserved dynamic stems while satisfying the same finite prefix, contains and suffix conditions. Exact names retain the existing portable renderer and invalid-address result. No witness invents a package name, source, owner, physical MAIN or coverage.
- Open: Update `lib/src/inspection/corpus.dart` for source and MAIN recognition, `project_evidence.dart` to remove adapter-specific corpus selection and `assessment.dart` for common assignment, conflict and logical MAIN handling. Route remaining physical and symbolic domain checks in `source_coverage.dart`, `placement.dart` and `forbidden_paths.dart` through the format. At these boundaries `mainManifestBasename` describes the value used for exact matching, and `isSourcePath` describes lexical recognition without claiming a physical file. Replace `DartOperand` with `DirectiveOperand` for common reconciliation while retaining its source fact and occurrence position. Name suggestions and index layout remain local to the existing owners.
- Basis: R-001, R-004, R-005, R-007, E-003, E-008, E-014, E-023, E-032, E-033, E-035, E-036, E-037, E-038, E-039, E-041, E-042, E-043, E-044, E-045, E-046, E-047, E-048, E-055, E-056, E-057, E-060, E-061, E-065
- Depends on: D-002
- Contract targets: `state_data`, `recognition`, `acceptance`, `evidence`, `verification`, `unit_family`
- Rationale: The shared classifier keeps actual and possible domains aligned, ungates structural proof from Pub literals and removes repeat work from the project handoff.

### D-004 — Invocation and native session lifetime
- Concerns: `order`, `state_data`, `temporal`, `atomicity`
- Lock: Preserve E-011 throughout the existing Inspection invocation. Use the existing cancellation latch and runtime guard. Only an accepted check with at least one declared project opens the inert concrete adapter, once after independent corpus acquisition. Opening does no SDK or compiler work. Before-project dispatch callbacks keep their current position, even on cancellation. They cannot publish, add or reopen a compiler admission, and the native cancellation guard prevents fresh preparations and eligible cells after delivered cancellation. Compiler admission stages the full descriptor, inventory and corpus-membership atom privately, then publishes it after all its fallible checks. Unsuccessful construction exposes no handle. An atom that fails publishes neither descriptor nor memberships, retaining honest observations, attributed failure and eligible siblings. Finalize actual context groups and one pure assignment before any extraction. Acquire on each original eligible admitted session in canonical project, original context and corpus order. The Dart owner keeps one invocation-local SDK preparation result and its actual preparation inputs, separated from each project's native observations. It owns compiler objects and part-limit mechanics until terminal detachment. After the last acquisition unit, the orchestrator awaits one terminal close per returned collection, including collections with zero positives. Expected close failure is attributed evidence and detaches in the adapter before the remaining closes. After retirement, release session projections and merge original observations in order, assess without reassignment and independently replay every original and hop without rebuilding C. Retain independent findings on cancellation, native failure and late input change. Release parse state at the existing native transaction boundary and do not retain project or SDK snapshots beyond the invocation.
- Open: Update `lib/src/inspection/inspection.dart` to open the supplied adapter and drive bound operations. Update `dart_adapter.dart` to project its existing sessions and own the part-limit hook. Local callable and handle shapes, failure capture and neutral result representation remain open. Preserve the existing observation and capability primitives.
- Basis: R-001, R-004, R-005, R-007, E-006, E-011, E-013, E-016, E-029, E-030, E-031, E-034, E-049, E-050, E-051, E-052, E-053
- Depends on: D-003
- Contract targets: `order`, `state_data`, `temporal`, `atomicity`, `acceptance`, `evidence`, `verification`, `unit_family`
- Rationale: An invocation boundary is sufficient to keep the actual admission, cache, failure and original-route witnesses together.

### D-005 — Public compatibility and diagnostic ownership
- Concerns: `compatibility`
- Lock: Preserve the existing policy v1/v2, command and JSON2 contracts, existing Dart-only descriptors, fact vocabulary, status/exit precedence and streams. Keep a single current wire route and no public migration. Inspection reports typed adapter and runtime version values and CLI alone maps them to the current named version keys. Apply E-012's null and presence rules including failed SDK preparation and a later incomplete check. Use D-002's display label in Plan and supply it through the explicit project request for both existing context discovery messages and repeated-evidence text. Carry the existing repeated-evidence presentation code with the composition while common Assessment owns disagreement, attribution and sorting. Keep native operational diagnostics with the adapter. Maintain the delivery contract and exact distinct acceptance routes in R-004.
- Open: Update `lib/src/inspection/report.dart` to carry typed versions and `lib/src/cli/cli_output.dart` to project them. The working names `adapterVersion` and `analysisRuntimeVersion` distinguish the adapter release from the external runtime selected for analysis, and `adapterLabel` denotes human presentation rather than an ID. Update request and diagnostic consumers in `lib/src/inspection/project_evidence.dart` and `assessment.dart` to use these inputs explicitly. The representation remains open within the current field and sorting contract.
- Basis: R-002, R-003, R-004, E-002, E-011, E-012, E-013, E-015, E-019, E-025, E-034, E-040, E-062
- Depends on: D-002, D-004
- Contract targets: `compatibility`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: The public envelope already belongs to CLI, so concrete keys need no second owner or compatibility path.

### D-006 — Direct internal cutover
- Concerns: `migration_retirement`
- Lock: Prepare explicit format and adapter inputs and replace their production and direct-test callers together. Publish one coherent graph with mandatory dependencies only. Retire the old unparameterized internal signatures, hardcoded language recognition and redundant selection path at that boundary after every consumer is converted. A consumer that omits the current dependencies, uses the retired shape or acquires a concrete default through a neutral import is rejected. The active production paths are exactly the composed paths of D-001 and D-005.
- Open: Convert direct module callers of loading, Plan construction, inspection and project requests, including the owning fixtures in `test/inspection/`, `test/plan/`, `test/contracts/policy_structure_schema_test.dart` and the top-level Dart, Plan and runtime suites. Update private Report version assertions in `test/dart_inspection_test.dart`, `test/dart_only_test.dart`, `test/runtime_failure_test.dart` and `test/inspection/report_integration_test.dart`. Determine the exact changed fixture subset by actual references. Local edit order remains open. A test helper cannot preserve the retired call shape.
- Basis: R-001, R-002, E-017, E-018, E-020, E-029, E-032
- Depends on: D-004, D-005
- Contract targets: `migration_retirement`, `acceptance`, `evidence`, `verification`, `unit_family`
- Rationale: All consumers are internal seams, so direct conversion removes duplication without a compatibility release or a public migration.

### D-007 — Alternate fixture isolation and direct evidence
- Concerns: `negative_proof_fixture`
- Lock: Exercise a different bounded format through the real loader, independent filesystem corpus, Inspection and Plan verdicts using controlled compiler facts. Production CLI with the current closed selection rejects the alternate project at the original adapter pointer before acquisition and never sees fixture vocabularies, callbacks or injected facts. Different extensions, MAIN names, sections, namespaces and name alphabets must make residual Dart classification produce a different observable result. All independent current compiler, captured CLI, standalone, Flutter and installation claims remain on their owning routes.
- Open: The working projection adds `test/inspection/adapter_boundary_test.dart` for the cross-format path and extends `test/inspection/placement_case_domain_test.dart` for the bounded witness cases. Exact test organization, alternate tokens and representative faults remain open. Cases distinguish adapter-only isolation from full policy, structural, observation and lifecycle substitution. Tests may inject decision inputs rather than verdicts.
- Basis: R-001, R-004, R-008, E-002, E-007, E-010, E-013, E-016, E-022, E-054
- Depends on: D-001, D-003, D-004, D-005
- Contract targets: `negative_proof_fixture`, `acceptance`, `evidence`, `verification`, `unit_family`
- Rationale: A successful Dart check alone could leave its semantics hardcoded in the common path.

## Impact Register

### I-001 — Current internal ownership map
- Action: update
- Surface: `docs/spec/architecture.md`
- Required by: D-001
- Resulting authority: D-001
- Contract requirement: Replace the direct concrete Inspection dependency and Pub codec ownership in the internal map with D-001 and its format, corpus and lifecycle trace in D-002 through D-004. Record CLI metadata projection per D-005 and keep existing public/physical meanings with their owners. Publish the owner update together with the coherent cutover in D-006.

### I-002 — Porting boundary
- Action: update
- Surface: `docs/porting.md`
- Required by: D-001
- Resulting authority: D-001
- Contract requirement: Describe the existing private composition and bounded native format/structural proof as the portability boundary. Preserve R-006 and direct future host or vocabulary claims to their own proof and decisions under H-001. Keep the internal owner map in I-001 authoritative.

### I-003 — Enforced import direction
- Action: update
- Surface: `test/module_structure_test.dart`
- Required by: D-001
- Resulting authority: D-001
- Contract requirement: Enforce D-001 against direct and transitive production edges using the existing graph verifier. Preserve independent adapter-to-evaluation, runtime and acyclic checks. Grant shared types only their actual owner privileges and quarantine synthetic edge graphs. Verify the architecture rule rather than maintaining a second vocabulary inventory.

### I-004 — Executable Dart project vocabulary
- Action: update
- Surface: The concrete production vocabulary in `lib/src/plan/pub_policy_codec.dart`, `policy_schema.dart`, `policy_admission.dart` and `plan.dart`, and in `lib/src/inspection/project_evidence.dart` and `placement.dart`. Its destination is the concrete Dart format projected at `lib/src/inspection/dart_project_format.dart` in D-002.
- Required by: D-002
- Resulting authority: D-002
- Contract requirement: Supply the complete Dart adapter identity, label, source extensions, MAIN basename, native sections and capabilities, token alphabet and namespaces from the concrete Dart format. Convert Plan admission, common Inspection and native producers to consume their respective values there. Retire displaced concrete vocabulary with the consumer cutover in D-006. Plan continues owning closed rules and verdicts. Use the working placement in D-002 without locking incidental filenames.

### I-005 — Executable JSON2 version-key projection
- Action: update
- Surface: `lib/src/cli/cli_output.dart` for named JSON2 version fields, replacing the named values currently carried from `lib/src/inspection/inspection.dart` through `lib/src/inspection/report.dart`.
- Required by: D-005
- Resulting authority: D-005
- Contract requirement: Put the complete named JSON2 version projection at the current CLI transport boundary, taking typed values from Inspection. Move consumers before retiring the old report map shape in the coherent change of D-006. Keep adapter release and successfully admitted runtime values distinct and apply the current null rules at the output boundary.

## Assurance Register

### A-001 — Concrete dependency direction
- Verifies: D-001/owner, D-001/dependency, I-003
- Claim: Only the composition crosses from a neutral application owner into concrete acquisition and format owners, and common Plan and Inspection have no concrete-language capabilities.
- Failure: A direct or indirect concrete edge is reachable from Plan/common Inspection, concrete acquisition reaches evaluation, or a shared pure value is mistaken for a compiler capability.
- Oracle: Inspect the complete production import graph and admission verdicts for direct and mediated neutral-to-concrete edges, concrete-to-evaluation edges, the intended CLI entry and the shared neutral types in both allowed reach directions. Each prohibited route fails at its boundary, allowed routes remain usable and cycles remain refused.
- Proxy risk: An absent literal import cannot rule out transitive reachability. A synthetic edge result without the production inventory cannot rule out a real bridge.
- Evidence constraints: Use the real repository graph and independently known control edges, including a permitted intermediate library. Keep mutation graphs out of production authority and distinguish neutral data from concrete implementation targets.
- Architecture seam: The production import graph and the composition edge in D-001.

### A-002 — Profile-driven policy decisions
- Verifies: R-001, D-002/source_of_truth, D-002/policy, D-002/state_data, D-002/recognition, I-004
- Claim: One supplied format governs admission, demand selection and applicable verdicts through the real Plan.
- Failure: A mixed, default or hardcoded namespace or section admits the wrong rule, loses the principal original pointer or changes an approved Plan after caller mutation.
- Oracle: Load both dialects with the composed production format and separately exercise the alternate fixture format. Observe ordered native demand, eligibility of required and ordinary sections, exact namespace rejection/acceptance, required-versus-placement conflict before opening, wrong-root and owner denials at their principal original pointers, required absence at the actual section and logical path, and independent allowed/miss controls. Attempt to mutate caller-held inputs and reload different bytes while using the original Plan. Observe that its retained format still gives the original recognition, ordered demand and verdicts. Exercise a policy with no projects under the same vocabulary. Trace each concrete production format value from the Dart format to its actual policy, corpus, structural or native acquisition consumer and verify that former concrete owners no longer supply independent syntax or defaults.
- Proxy risk: A schema-only pass, a recognized synthetic key or an adapter-provided verdict could hide a hardcoded lookup downstream.
- Evidence constraints: Expected names, pointer positions, order, role facts and verdicts must be specified independently of the implementation. Use real loader and Plan entry points. Finite proofs do not establish compiler origin.
- Architecture seam: One immutable format shared by the accepted admission and published Plan.

### A-003 — Physical and symbolic structural proof
- Verifies: R-001, D-003/state_data, D-003/recognition
- Claim: The same format determines actual, possible and unavailable source and MAIN domains without inventing ownership or coverage.
- Failure: Residual Dart extension, suffix, basename or native alphabet changes a file, gap, blocker, witness or MAIN result. An observed physical route overrides logical binding identity or a guessed native name passes as a fact.
- Oracle: Enumerate real alternate and decoy source/manifest files, including exact final suffix, hidden basename, case, unrelated tail and unread domains. Observe actual alternate source and MAIN classification and the scope-specific exclusion of decoys. Compare actual logical MAIN path, distinct alias endpoint and original observed route, including a no-follow search control and explicit-native-read role control. For unresolved structural names, use an alternate alphabet without the Dart witness literals, distinguish valid free witnesses from invalid reserved exact stems, exercise NFC/fold boundaries, and test all versus only some admitted original blockers. Observe the correct known invalid, ruled out, unresolved and independently retained findings at their owning paths.
- Proxy risk: A successful exact case does not exercise incomplete-domain recognition, and a physical MAIN identity alone cannot prove lexical binding or a compiler candidate.
- Evidence constraints: Obtain source inventory and alias observations through the real filesystem path on applicable hosts. Expected candidate sets, blocked originals, valid name language and verdicts must come from the fixture specification. Pure name controls cover the bounded proof only.
- Architecture seam: Independent corpus admission and common placement, forbidden-path and coverage proofs.

### A-004 — Admission barrier and session retirement
- Verifies: D-004/order, D-004/atomicity
- Claim: Each actual compiler admission is published once at the complete boundary, extraction uses original sessions only after assignment, and every returned collection receives terminal close.
- Failure: Acquisition opens before policy/corpus, sees a partly admitted atom, recreates or reorders an original context, or leaves a returned collection or reference alive across consolidation after failure.
- Oracle: Observe real phased admission and original context identity from two projects through the single assignment, extraction, close and consolidation. Include incomplete policy and zero-project controls, constructor without returned collection, failed descriptor/inventory before and after an eligible sibling, repeated or clashing descriptors, extraction failure, zero-positive collection and close failure. Observe exact eligible order, complete atoms only, approved diagnostics, one awaited close per returned collection and detachment before merge. A close fault retains independent admitted evidence and remaining closes.
- Proxy risk: Final row counts or callback names cannot establish publication atomicity, identity, retirement or absence of transient exposure.
- Evidence constraints: Combine native compiler observations for actual admission with controlled substitutions for rare failure paths. Observe publication and return boundaries during execution. Controlled faults establish their path, not spontaneous platform reachability.
- Architecture seam: Accepted corpus, frozen admissions, original sessions and the ordered terminal boundary.

### A-005 — Cancellation, conflict and late replay
- Verifies: R-004, R-005, D-004/temporal
- Claim: Delivered cancellation and observation contradictions respect acquisition boundaries while independent reports and replay remain truthful.
- Failure: The wrapper hides early or late cancellation, starts new optional work after delivery, retroactively reassigns, equates alias evidence with content alone, or skips a remaining recheck after one error.
- Oracle: Observe cancellation before accepted bytes, immediately before project dispatch and during eligible native work. Observe dispatch position, delivered cancellation and allowed already-issued evidence with no fresh optional operation afterwards. In noncancelled and cancelled runs mutate an original source, absent input or alias during the final replay window, including contradictory project reads and one recheck failure. Observe unchanged frozen candidate authority, affected coverage downgrade, original route identity, remaining rechecks and preserved unrelated known findings.
- Proxy risk: A returned incomplete status alone cannot establish delivered cancellation, absence of extra work or independent original replay.
- Evidence constraints: Match each native and process scenario to E-016's route and observe timing independently. Controlled source seams prove their particular delivery/failure boundary only. Capture actual original routes and unrelated evidence, without treating a precomputed expected final ledger as acquisition proof.
- Architecture seam: The existing latch, before-project boundary, ordered merge and independent original-input replay.

### A-006 — Work and retention boundary
- Verifies: R-007, D-003/state_data, D-004/state_data
- Claim: The composition neither duplicates nor displaces acquisition, projection or cleanup work, and its invocation state ends at its owning boundary.
- Failure: An added corpus reclassification or secondary selection cache, repeated SDK or MAIN work, extra contextual scan, retained parse or compiler state, or delayed work in ordinary queries, finalization or cleanup.
- Oracle: Trace a valid source-empty check, a check with multiple projects and overlapping participating files, policy-only/invalid routes and operative/empty declaration selections. Observe one admitted ordered corpus shared with requests, no subsequent adapter classification of those admitted paths, one invocation SDK preparation result including a warm failure, independent replay of the actual preparation observations, only existing selected manifest work, no extra source/provider pass and terminal native state detachment. Compare event and retained-state boundaries through loading, acquisition, projection, replay and return against E-005, E-006, E-011 and E-052.
- Proxy risk: Equal report counts and elapsed time can hide work moved to another phase, repeated filtered lists or references retained after successful closure.
- Evidence constraints: Observe actual distinct routes and read/witness reasons rather than matching helper names. Distinguish native preparation, structural demand, projection and final replay. No platform-specific timing threshold is needed for this structural work bound.
- Architecture seam: Corpus-to-request handoff, invocation SDK owner and terminal detachment/replay.

### A-007 — Public command and version parity
- Verifies: R-003, R-004, D-005/compatibility, I-005
- Claim: Current policy and JSON2 callers observe the existing single public route with correct attribution and metadata.
- Failure: A field, key, code/message, pointer, status/exit, ordering, stream, policy projection or identity changes owing to the internal cutover, or policy-only routes start acquisition.
- Oracle: Run captured CLI cases for current v1/v2 policy-only commands, declared export, invalid and cancelled policy, zero-project checks, valid Dart projects with failed SDK and successful SDK with a later incomplete check. Independently check E-012 through E-014's exact fields/values, current codes/text and nulls, input identity, output ordering and exit/status precedence, and observed absence of source or SDK acquisition on policy-only paths. Trace the typed value pairs from the Inspection result into the CLI envelope in the same cases and confirm all named version keys and their public projection are owned only by CLI. Verify genuine source, standalone, Flutter and installed results separately against their respective contract conditions.
- Proxy risk: Shape-only validation or finite fixtures cannot establish semantic equivalence, absence of acquisition, actual SDK selection, process delivery or installation.
- Evidence constraints: Use published contract expectations independent of the new formatter and the route-specific evidence boundaries of E-016. Record actual failures and skips separately.
- Architecture seam: Typed Inspection metadata and the one CLI JSON2 projection.

### A-008 — Cutover and retired internal routes
- Verifies: R-002, R-009, R-010, D-006/migration_retirement
- Claim: Every current consumer uses the mandatory composition or format and the retired route is unavailable at publication.
- Failure: A production or direct test caller still depends on an implicit Dart default, old signature, inherited helper route or duplicate source classifier, even if its happy path works.
- Oracle: Inspect actual references and execute the normal entry points against the single current boundary. An old unparameterized internal call cannot be resolved, and a neutral bridge to the concrete selection is rejected by A-001. Confirm direct consumers in loader, corpus, common assessment, concrete Dart producers and test callers against E-017 through E-062. Verify affected routes with A-002 through A-007 before accepting retirement.
- Proxy risk: Renaming a private symbol or grepping for a legacy spelling cannot rule out a surviving transitive route.
- Evidence constraints: Trace actual compiler/reference edges and command entry points, using invalid old-shape controls outside production. Require hard retirement rather than a deprecated routing layer. Check chosen filenames and declarations together against S-036 at their actual uses, including planned renames and current published identifier spellings.
- Architecture seam: Private module and evidence APIs rebuilt in a single coherent graph.

### A-009 — Fixture quarantine and outcome witness
- Verifies: R-001, R-008, D-007/negative_proof_fixture
- Claim: The common end-to-end analysis consumes the explicit format while the shipped entry accepts only Dart.
- Failure: Production accepts a fixture adapter or latent fallback, or the supposed alternate analysis bypasses owner or placement decisions, real source acquisition, two-project sequencing or actual replay.
- Oracle: Use one alternate profile with distinguishable source, MAIN, section, namespace and native name rules in a real repository selection. Supply actual acquired observations and independently selected compiler facts. Observe source and manifest controls, a specific nonlocal or declaration denial with its original pointer, an independent violation surviving another incomplete project, one open with all admits preceding acquire and retire preceding replay, and the actual late input change. Submit the alternate project through the unmodified production choice and observe rejection at the adapter pointer before acquiring SDK or corpus evidence. Use the different-namespace controls in A-002 and the physical/finite name controls in A-003.
- Proxy risk: A fake that provides decisions, an alternate helper path, or a report that ignores one of the substituted dimensions could pass without proving the real boundary.
- Evidence constraints: Use the actual loader, filesystem census, designation of native facts, Plan predicates and Assessment. The alternate vocabulary and event controls are confined to fixtures and never prove actual alternative compiler support or installation.
- Architecture seam: Explicit private composition as the same structural path used by the production Dart binding.

### A-010 — Current owner documentation
- Verifies: I-001
- Claim: The repository architecture document describes the deployed dependency and ownership direction at handoff.
- Failure: The owner map still assigns direct concrete acquisition or Pub vocabulary to a neutral owner, or claims more runtime behavior than the published path provides.
- Oracle: Compare the revised owner and library sections with the actual production import graph, current policy/CLI entry points and phased inspection lifetime, using D-001 and A-001 through A-007 as the reference for affected meanings.
- Proxy risk: A matching new filename or a prose assertion proves neither authority nor implemented reachability.
- Evidence constraints: Review semantic claims after the coherent cutover. Keep the owner map authoritative for repository documentation without copying decision predicates into prose.
- Architecture seam: The internal ownership and direction documentation owner.

### A-011 — Porting documentation
- Verifies: I-002
- Claim: The porting guide makes the actual extension boundary and supported scope discoverable.
- Failure: It promises a general alternate compiler, new runtime or unrestricted name calculus, or still advertises a concrete dependency from the common check path.
- Oracle: Compare the affected guide statements against the explicitly composed production path, bounded format evidence in A-002/A-003, the graph in A-001 and current delivery contract. Check that readers can identify separately the current analysis adapter and the work a later port still owns.
- Proxy risk: A diagram, new name or sample alternate fixture is not proof of host support.
- Evidence constraints: Verify scope and owner references against current authorities. Keep future hypothetical behavior out of statements about the delivered runtime.
- Architecture seam: The existing porting guide's scope and owner references.

## Stop Conditions

### H-001 — Concrete format no longer fits the boundary
- Trigger: A required analyzed language, native name, descriptor, manifest route, package proof or delivery requirement cannot be represented with the selected bounded format and current evidence without fabricating a result or changing published semantics.
- Invalidates: D-002, D-003, D-005, A-002, A-003, A-007, I-002, I-004, I-005
- Resolution requires: Trace the actual host, name or identity counterexample and reconcile the owning recognition, public contract and acceptance route before dependent work. Apply the active structure design's relevant stops under R-005.

### H-002 — Changed structural fact or invocation contract
- Trigger: A dependent A/C consumer disagrees with the existing selector, condition or diagnostic contract, or a traced retirement, cancellation, budget or replay counterexample cannot preserve the current phase rules and independent known findings.
- Invalidates: D-001, D-004, D-007, A-004, A-005, A-006, A-009, I-001
- Resolution requires: Preserve independent verified facts and reopen the affected owner boundary with concrete trace evidence. Reconcile the dependent structural decision under R-005 if it changes that authority.

## Contract Interface

- Profile: `REFACTOR`
- Obligations: `SEAM_MIGRATION`, `SEQUENCED_MIGRATION_AND_RETIREMENT`, `NEGATIVE_PROOF_AND_FIXTURE_QUARANTINE`, `TEMPORAL_SURFACE_CLOSURE`, `ALL_OR_NOTHING_FAILURE_BOUNDARY`, `SOURCE_OF_TRUTH_SINGULARITY`, `WORK_BUDGET_CLOSURE`
- ADR Impact: none
- Sources: S-001, S-002, S-003, S-004, S-005, S-006, S-007, S-008, S-009, S-010, S-011, S-012, S-013, S-014, S-015, S-016, S-017, S-018, S-019, S-020, S-021, S-022, S-023, S-024, S-025, S-026, S-027, S-028, S-029, S-030, S-031, S-032, S-033, S-034, S-035, S-036
- Requirements: R-001, R-002, R-003, R-004, R-005, R-006, R-007, R-008, R-009, R-010
- Commitments: D-001, D-002, D-003, D-004, D-005, D-006, D-007
- Assurance: A-001, A-002, A-003, A-004, A-005, A-006, A-007, A-008, A-009, A-010, A-011
- Impacts: I-001, I-002, I-003, I-004, I-005
- Stops: H-001, H-002

## Diagrams

None: D-001 states both dependency directions and D-004 states the complete check lifetime.

## Readiness Matrix

### Architecture Closure

| Concern | Status | Support refs |
| --- | --- | --- |
| owner | closed | D-001 |
| in_scope | closed | D-001 |
| out_of_scope | closed | D-001 |
| source_of_truth | closed | D-002 |
| compatibility | closed | D-005 |
| order | closed | D-004 |
| policy | closed | D-002 |
| dependency | closed | D-001 |
| state_data | closed | D-002, D-003, D-004 |
| migration_retirement | closed | D-006 |
| temporal | closed | D-004 |
| atomicity | closed | D-004 |
| negative_proof_fixture | closed | D-007 |
| recognition | closed | D-002, D-003 |

### Gate Closure

| Gate | Status | Support refs |
| --- | --- | --- |
| Owner-Level Fix | pass | D-001, R-001, E-029, A-001 |
| Ownership | pass | D-001, A-001 |
| Source-Of-Truth Singularity | pass | D-002, A-002 |
| Source-Truth Minimality | pass | D-002, R-001, E-027, A-002 |
| Boundary-Owned Policy | pass | D-002, A-002 |
| Dependency Direction | pass | D-001, A-001 |
| Outcome-Proof Fit | pass | A-001, A-002, A-003, A-004, A-005, A-006, A-007, A-008, A-009, A-010, A-011 |
| Verification | pass | A-001, A-002, A-003, A-004, A-005, A-006, A-007, A-008, A-009, A-010, A-011 |
| Future Pressure | pass | P-001, P-002 |
| Handoff Consumability | pass | CONTRACT, H-001, H-002 |
| Negative Proof And Fixture Quarantine | pass | D-007, A-009 |
| State/Data Ownership | pass | D-002, D-003, D-004, A-002, A-003, A-006 |
| Sequenced Migration And Retirement | pass | D-006, A-008 |
| Temporal Surface Closure | pass | D-004, A-005 |
| All-Or-Nothing Failure Boundary | pass | D-004, A-004 |
| Bounded Recognition Scope | pass | D-002, D-003, A-002, A-003 |

## Open Blockers

None
