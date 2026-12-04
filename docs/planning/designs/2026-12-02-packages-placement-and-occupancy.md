---
schema: architecture-design/v5
date: 2026-12-02
commit: 467329eead018b3ac264a786c561c8e81abb3934
branch: main
disposition: READY_FOR_CONTRACT
outcome: R-001
---

# Design: Packages, placement and realized structure

## Basis

### Sources

| ID | Kind | Locator | Use |
| --- | --- | --- | --- |
| S-001 | user | user request | Task B and its current documentation constraints |
| S-002 | repository | `AGENTS.md` | Language, ownership, compatibility and repository workflow rules |
| S-003 | repository | `docs/spec/requirements.md` | Current policy, corpus, command and scope boundaries |
| S-004 | repository | `docs/spec/architecture.md` | Four owners and current native/common boundaries |
| S-005 | repository | `docs/spec/acceptance.md` | Evidence classes and acceptance limits |
| S-006 | repository | `contracts/json/decision.md` | Current declaration registry, roles and diagnostic contract |
| S-007 | repository | `lib/src/inspection/corpus.dart` | Independent source acquisition and selection |
| S-008 | repository | `lib/src/inspection/observations.dart` | Observation, conflict and independent replay owner |
| S-009 | repository | `lib/src/inspection/inspection.dart` | Invocation sequencing and report completeness |
| S-010 | repository | `lib/src/inspection/project_evidence.dart` | Corpus and compiler membership values |
| S-011 | repository | `lib/src/inspection/assessment.dart` | Pure assignment, declaration joins and coverage |
| S-012 | repository | `lib/src/plan/plan.dart` | Pure ownership and shared access predicates |
| S-013 | repository | `lib/src/plan/policy_loader.dart` | Normalization, bindings and original pointers |
| S-014 | repository | `lib/src/plan/repository_path.dart` | Portable lexical path normalization |
| S-015 | repository | `lib/src/plan/pub_policy_codec.dart` | Concrete native collection and selector grammar |
| S-016 | repository | `lib/src/inspection/dart_declarations.dart` | Native MAIN/companion acquisition and decode |
| S-017 | repository | `docs/implementation/filesystem-io.md` | Native identity and ordinary working-copy limit |
| S-018 | repository | `contracts/assignment/design.md` | Independent corpus and compiler admission sequence |
| S-019 | repository | `contracts/json/public-result.schema.json` | Closed JSON2 payload and diagnostic shape |
| S-020 | prior_design | `docs/history/designs/2026-12-02-dependency-entries-and-declarations.md` | Accepted future-language decisions checked against current code |
| S-021 | repository | `docs/planning/README.md` | Active artifact lifecycle |
| S-040 | repository | `docs/implementation/dart-check.md` | Concrete pre-SDK acquisition guide requiring opt-in demand documentation |

### Source Coverage

| Kind | Sources or none |
| --- | --- |
| prior_design | S-020 |
| research | none |
| plan | none |
| user | S-001 |
| repository | S-002, S-003, S-004, S-005, S-006, S-007, S-008, S-009, S-010, S-011, S-012, S-013, S-014, S-015, S-016, S-017, S-018, S-019, S-021, S-040 |
| other | none |

### Evidence

| ID | Source | Locator | Observed fact |
| --- | --- | --- | --- |
| E-001 | S-002 | `lines 1-29` | Repository rules require specification/contract consistency, separate preparation and inspection, task-specific authorities, TDD for behavior changes and fixed-base review. |
| E-002 | S-003 | `lines 5-23` | Policies declare future paths; exact/prefix ownership is lexical, same-owner redundancy disappears, and source scope is independent of project roots. |
| E-003 | S-003 | `lines 24-50` | Policy queries do not stat planned files; check alone enumerates sources, assigns contexts and reports separate findings and incompleteness. |
| E-004 | S-004 | `lines 3-11` | Plan owns pure policy and Inspection owns acquisition/evaluation; adapters report facts rather than policy decisions. |
| E-005 | S-007 | `lines 19-182` | Corpus traversal interleaves kind admission, exclusions, inventories and recognized source reads; its returned corpus does not carry prefix completeness. |
| E-006 | S-008 | `lines 413-469` | The sole ledger retains original observations and conflict indexes, not a reusable decoded directory-entry cache; conflicts mark original routes and affected projects. |
| E-007 | S-008 | `lines 475-509` | Replay independently checks every original route and every old hop even after an earlier failure. |
| E-008 | S-009 | `lines 47-226` | Check loads Plan, acquires corpus and project admissions, assigns before extraction, retires handles, merges observations, assesses, then rechecks before reporting. |
| E-009 | S-010 | `lines 10-48` | CanonicalCorpus is the sorted admitted source set; ProjectRequest selects recognized source kinds without assigning compiler membership. |
| E-010 | S-010 | `lines 79-103` | Native declarations retain per-root collections and canonical MAIN identity with independent main-name completeness. |
| E-011 | S-010 | `lines 238-365` | ProjectEvidence reconciles actual compiler admissions and retains sticky gaps, original eligible cells and compiler-neutral membership indexes. |
| E-012 | S-011 | `lines 175-193` | Assignment uses Plan ownership over the independent corpus and diagnoses unowned sources. |
| E-013 | S-011 | `lines 201-268` | Terminal assessment applies raw-conflict admission before roles/declarations and coverage. |
| E-014 | S-011 | `lines 560-588` | Required absence is evaluated only from complete MAIN section names. |
| E-015 | S-012 | `lines 406-445` | Declaration entry access uses the common direct/layer/public file predicate; a manifest role is no grant. |
| E-016 | S-012 | `lines 542-560` | Plan ownership applies exclude, scope and then declared owns, without native I/O. |
| E-017 | S-013 | `lines 253-280` | The loader removes redundant same-owner owns paths; original per-entry occupancy provenance is not retained in the returned ownership list. |
| E-018 | S-013 | `lines 487-631` | Central references resolve against explicit registered project/root bindings; registration does not enumerate actual packages. |
| E-019 | S-014 | `lines 6-48` | Lexical normalization rewrites separators/NFC/dots and rejects escape and nonportable components; this is not native identity proof. |
| E-020 | S-015 | `lines 7-23` | Pub-specific collection identifiers and ASCII package/SDK selector grammar have a concrete Plan owner. |
| E-021 | S-016 | `lines 35-85` | Selected native MAIN and optional override companion acquisitions happen before SDK preparation, and preserve the acquired MAIN identity. |
| E-022 | S-016 | `lines 284-415` | One strict document read/decode feeds active sections; completed independent names survive section faults without retaining raw parse state across yields. |
| E-023 | S-017 | `lines 46-151` | Native source links are refused, absent probes need actual parent evidence, hardlinks remain distinct paths, and replay covers an observation window rather than a transaction. |
| E-024 | S-018 | `lines 29-58` | The corpus, actual compiler admissions, pure assignment, extraction and independent revalidation are distinct stages; discovery cannot invent membership. |
| E-025 | S-019 | `lines 1340-1474` | JSON2 check has a closed payload with existing diagnostics, coverage and counts; it has no structural package table. |
| E-026 | S-020 | `lines 268-275` | The prior design separates qualified slot, actual identity, literal and compiler file, keeps Dart as the only adapter and rejects a speculative universal adapter framework. |
| E-027 | S-021 | `lines 3-25` | A direct dated artifact in planning/designs is active; completed artifacts live in history and do not own current behavior. |
| E-049 | S-005 | `lines 1-24` | Acceptance separates pure module fixtures, actual filesystem/compiler inspection, captured CLI and additional process/platform routes. |
| E-050 | S-006 | `lines 315-392` | Current normative declaration rules define explicit registration, static roles, logical central placement, physical role admission and main-section required presence independently. |
| E-054 | S-040 | `lines 129-158` | The current guide describes pre-SDK native work selected by active declaration bindings, shared MAIN decode and no raw parse state across yields. |

### Requirements

| ID | Kind | Statement | Basis | Open shape |
| --- | --- | --- | --- | --- |
| R-001 | outcome | Design configurable bounded package discovery, observed package/file/owner membership, placement and complete realized-structure checks for Task B, covering every declared structural requirement. | S-001 | Concrete policy key names and private decomposition remain open within D-001 through D-012. |
| R-002 | user_decision | Produce design only. Document architecture in English and communicate in Russian. | S-001, E-001 | Incidental artifact title and internal type names remain open; implementation and commits are excluded. |
| R-003 | user_decision | Every project route, coordinate, role, name format, forbidden value and exception is configuration, including special entry/facade paths. | S-001 | Project vocabularies and cardinalities remain open; no project-specific route or word becomes engine truth. |
| R-004 | constraint | Check declared package relations against actual source membership, support several owners per package, and never guess a singular owner from ambiguous evidence. | S-001 | A project may explicitly require singular attribution for selected bindings. |
| R-005 | constraint | Reuse completed manifest registration, static roles, required/override/declaration-placement and native path/entry/access semantics; registration alone proves neither discovery completeness nor owned package content. | S-001, E-014, E-015, E-018, E-021, E-022, E-050 | Additional factual demands remain independent of declaration permissions. |
| R-006 | constraint | Realized structure is opt-in; absent configuration keeps future files, empty planned nodes and existing policies/queries valid without source reads in policy-only commands. | S-001, E-002, E-003 | The optional configuration spelling is open; default behavior is fixed. |
| R-007 | constraint | owns remains the only file-ownership source. Package discovery grants no permission, assigns no compiler context and does not silently expand source scope. | S-001, E-009, E-015, E-016, E-024 | Explicit scope changes belong to the project; compiler admissions remain adapter facts. |
| R-008 | constraint | Track demanded-domain completeness, errors, aliases, links, cancellation and input changes; final replay must be independent of acquired values and retain independent known findings. | S-001, E-006, E-007, E-023, E-024 | Native identity stays within the documented Dart SDK working-copy boundary. |
| R-009 | constraint | Keep independent occupancy obligations for nodes, each original owns declaration and each placement, including redundant and repeated original owns entries. | S-001, E-017 | Ownership minimization remains unchanged; obligation records retain original pointers. |
| R-010 | constraint | Apply observed corpus, unique-owner, legal-placement and occupied-directory checks through check, without adding source reads to Archway owner/node. | S-001, E-003 | No new observed-query command is required. |
| R-011 | constraint | For every declared structural check provide its predicate, required outcome, covering mechanism and positive/negative/incomplete cases; unavailable proof never counts as successful verification. | S-001 | Adjacent AST/import checks are identified separately under R-013. |
| R-012 | constraint | Expose package identity/roots, factual source membership, placement and completeness to future A/C. Record a proposed common selector/condition/diagnostic contract and reconcile it with A before dependent implementation. | S-001 | No A design or approval is assumed; B is the first task per the user clarification. |
| R-013 | exclusion | Exclude implementation, TypeScript support, a generic rule/plugin/adapter runtime, a new command, symbol/export-surface analysis and additional import/AST policies from B. | S-001, E-026 | Future A/C may consume B facts; their architecture and implementation remain separate work. |
| R-014 | repository_rule | Keep pure policy/normalization in Plan, factual acquisition and assessment in Inspection, native compiler/package semantics in the concrete Dart owners and JSON projection in Report/CLI. | E-004, E-008, E-020, E-025 | Private library boundaries may change coherently inside these owners. |
| R-015 | constraint | Preserve the completed language seam: common facts/selectors/diagnostics cannot assume Pub YAML, Dart names or analyzer handles; current adapter declarations remain Dart-only. | S-001, E-020, E-026 | A future concrete package codec and adapter may add native semantics without a zero-change-core promise. |
| R-016 | constraint | Define independent outcome and completeness oracles and explicit implementation dependency stages; design readiness is not compiler, process, platform or installation acceptance. | S-001, E-007, E-024, E-049 | Test file names, fixture mechanics and local implementation tactics remain open. |

## Future Pressures

| ID | Pressure | Basis | Treatment | Closure refs | Accepted cost or risk |
| --- | --- | --- | --- | --- | --- |
| P-001 | Later TypeScript and package-manager support | R-015, E-026 | absorbed | D-004, D-011 | Concrete codecs and host proof are still required; no Node/runtime/plugin framework is added. |
| P-002 | Future A/C need selectors, conditions, factual membership and diagnostics | R-012 | absorbed | D-011, A-041 | Agreement precedes dependent implementation; no present A approval is claimed. |
| P-003 | Overlapping corpus and package discovery would repeat traversal observations in separate walks | E-005, E-006 | absorbed | D-003, A-033 | Streaming local boundary admission shares current source/discovery/prefix inventories without a cache; native child/route/absence proofs and every actual replay remain independent costs. |

## Decision Register

### D-001 — Opt-in realized inspection at existing owners
- Concerns: `form`, `owner`, `in_scope`, `out_of_scope`, `compatibility`, `dependency`
- Lock: Add an optional structure configuration in both current policy dialects; its presence with selected obligations opts check into realized-structure inspection. An absent or empty configuration adds no discovery reads or new findings. Keep validate, owner, node, subsystem, allows and declared export policy-only, including queries for future files. Keep owns and all existing permissions unchanged. Plan validates immutable structural configuration without stat; Inspection owns factual acquisition and pure assessment; the concrete Dart package owner supplies Pub facts. Retain JSON2 and its existing closed payload, counts, diagnostic fields and exit precedence: structural violations enter violations, unavailable demanded proof enters unknowns, and analysis_complete requires demanded structural completeness as well as existing compiler completeness. Structural files/manifest probes never inflate source, analyzed-file or edge counts. Internal A/C facts are not a new public package table. Older binaries reject the optional key; upgrade before opting in, without automatic policy migration or alternate writers. No new command, TypeScript implementation, AST surface checker or generic engine is introduced.
- Open: The optional key's incidental spelling and coherent private library decomposition; existing public meanings and module dependency directions are fixed.
- Basis: R-001, R-002, R-006, R-007, R-010, R-013, R-014, E-003, E-004, E-025
- Depends on: none
- Contract targets: `classification`, `owner`, `scope`, `compatibility`, `dependency`, `acceptance`, `durable_impact`, `unit_family`
- Rationale: The requested product is observed structure inside check; its owners already separate lexical planning from factual inspection. A new source-reading query would break that boundary.

### D-002 — Plan-owned declarations and bounded selection
- Concerns: `source_of_truth`, `policy`, `state_data`, `recognition`
- Lock: Extend Plan's generation-local immutable policy values with discovery profiles referencing existing project/root manifest bindings, structural source-root definitions, route/coordinate definitions, placements, structural obligations and exact original pointers. Do not create a second admitted-manifest registry. A discovery profile selects a finite subset of the existing registry and an explicit bounded search domain; its admitted set is a projection of that subset, not a copied list. Preserve each original owns occurrence as a normalized path plus its original pointer before minimizing the ownership union, including duplicate occurrences; the obligations list is distinct policy provenance, not a second ownership index. All ownership decisions continue through the existing minimized owns classifier. Structural selectors are finite unions of conjunctions over owner IDs, binding references, package names, route/placement references, recognized file kind and lexical path predicates. Path predicates are exact, prefix, basename-contains and suffix, with an explicit exact or Unicode-lowercase comparison mode (the current Dart String.toLowerCase operation); their finite combinations cover configured forbidden-path checks without arbitrary regex, AST scanning, JSONPath or callbacks. A name/coordinate format uses project-defined first/rest character classes and, when configured, a separator followed by nonempty segments with their own first/rest classes; finite forbidden values apply independently. This bounded segment grammar forbids trailing/repeated separators for a lower-snake profile while a distinct manifest-name profile may admit underscores freely in its rest class; route shape alternatives use explicit required/optional/absent coordinate sets and finite allowed value tuples. Discovery bounds and candidate source-root shapes use only literal or policy-known segments available before traversal. Placement, required-file and special-file templates may additionally substitute the observed package name after acquisition; no name-dependent acquisition mask, second traversal or owner capture is permitted. Unknown references, invalid combinations, path escape and malformed templates reject before Plan publication. Validate selector axes by closed stage-specific forms, with errors at original pointers before acquisition: acquisition masks admit only static policy-known bounds/exclusions and native candidate/root shapes; native MAIN demands admit actual/expected roots, static binding refs and factual roles, not name/owner/placement-dependent conditions; membership uses C paths/kinds, admitted native package/root/name and Plan owner, never placement/occupancy/required-file results; placement definition/matching uses static declared route/coordinate refs, admitted package and current path/kind/owns owner, never resolved-placement or condition results; terminal assertions may consume preceding qualified membership/placement facts. has-current-owned-source specifically reads the fixed C/owner membership view, not later required-file or occupancy results. Route/placement refs select declared catalogue entries or previously derived terminal facts; they cannot recursively define their own selection. Demand MAIN facts upfront even when a later condition may be false; post-name exact required-entry probes may use the acquired name but cannot add C or cause another walk. Invalid backward/self dependencies are unrepresentable in these closed forms and rejected by Plan, without a general dependency-graph evaluator. All data is deeply immutable after validation, ends with the Plan generation and cannot change through caller-container mutation. No structural selector confers ownership or permission.
- Open: The closed serialization and private indexing tactics within the stated finite vocabulary; identifiers, number of routes and coordinate decomposition are project choices.
- Basis: R-003, R-005, R-007, R-009, R-014, R-015, E-016, E-017, E-018, E-019
- Depends on: D-001
- Contract targets: `source_of_truth`, `policy`, `state_data`, `recognition`, `acceptance`, `durable_impact`, `unit_family`
- Rationale: Original declaration identity is required now because minimization destroys subpath occupancy obligations. Bounded selectors cover current path checks without inventing A's future expression engine.

### D-003 — Streaming discovery with local boundary admission
- Concerns: `owner`, `order`, `state_data`, `temporal`
- Lock: Extend the current concrete async Inspection corpus traversal to dispatch independent ordinary-source and configured package-discovery purposes in one root-to-child walk. Freeze all static source/discovery requests, their lexical prefixes, exclusions and original boundary identities before acquisition; qualify each boundary locally before activating its rights rather than completing every boundary admission in a separate upfront pass. A current parent inventory may serve discovery plus spelling/kind admission of every pending child request at that exact native logical route, including shared scope prefixes. Keep actual child no-follow kind, raw-route/endpoint bracket, canonical admission and typed absence/parent-traversal proof at their current physical/observation owners; a parent listing alone never substitutes for those child proofs. Every actually acquired original row/hop independently replays. Pending prefixes permit only the native work necessary to reach and qualify the requested boundary; source bytes/C membership begin only after the entire original source boundary is admitted, and exact-file source scopes never acquire descendant rights. Exclusion/failure/refusal/cancellation is qualified separately for every affected request/domain; another broader purpose cannot heal its failed admission. Share current traversal/admission inventories, not observations by canonical alias or a retained cross-phase cache. Acquire one current traversal/admission inventory per visited logical directory where the same transaction can serve both consumers; required independent native child/absence/provenance acquisitions remain separate. Release decoded entries when the current recursive visit ends; pending request/mask state is transient derivation of Plan, never a second corpus or manifest registry. Only ordinary source scope adds recognized regular files to C. Candidate presence and validation are separate: a configured profile may detect regular no-follow MAIN plus any configured sibling source-root entry, then requires a real source directory. A linked MAIN is skipped when that profile excludes links and an admitted linked MAIN still yields exact-set mismatch; a supported #1 native alias cannot heal discovery. Expected admitted MAINs are checked even when candidate detection fails. Static candidate/source-root shapes are evaluated from the actual current inventory before child ordering matters: an unregistered package MAIN plus a linked source-root entry can yield the real-root/forbidden-link negative without following the link, even if the source-root entry sorts first. Observed package names and candidate facts change no mask or source rights. A confirmed configured forbidden link yields a structural negative while its unvisited target remains incomplete; use a kind-only raw-route refusal witness and truthful parent inventory in the sole existing ledger, with no automatic readLink, fabricated content/target or new public wire kind. Existing acquired prefix/alias hops still replay. Metadata outside ordinary scope is explicitly authorized by discovery bounds but cannot add C files. Full-root obligations need explicit source-scope coverage and aligned structural source exclusions; gaps are unavailable demanded proof rather than empty success, while selected-subset obligations cannot claim whole-root fullness. Completion comes from actual finished request/domain work, not diagnostic absence. Discovery/native identity precedes placement, then occupancy. Request/mask state ends with acquisition, compact immutable facts with assessment and original observations with replay/report. Delivered cancellation stops later native work while retaining independent completed evidence.
- Open: Concrete recursion/stack and request-prefix representation, including a local trie or equivalent grouping; current source/native admission guarantees and distinct domain semantics are fixed.
- Basis: R-001, R-006, R-007, R-008, R-014, E-005, E-006, E-007, E-008, E-023
- Depends on: D-002
- Contract targets: `owner`, `order`, `state_data`, `temporal`, `acceptance`, `evidence`, `durable_impact`, `unit_family`
- Rationale: C alone misses unregistered packages and invalid/empty roots. Compare complete invocation-local choices using S source directories, D discovery directories, O overlap and A required admission-only directory prefixes. Separate source/discovery walks repeat O traversal inventories and maintain two progressions. Dual dispatch with per-boundary upfront admission removes traversal overlap but repeats common prefixes and inventories later used for traversal. A batched prefix trie removes inter-boundary repeats but still retains a separate admission/traversal handoff and repeats common directories across those phases. Fused local boundary admission serves both purposes from current entries with one progression, no cross-phase decoded-entry cache and the same child native proof. Static requests are sufficient; native names arrive later and never control acquisition rights. Overlapping configured source and discovery bounds share their common directories; the gain is fewer actual inventory acquisitions and therefore fewer additional replay rows, not a measured latency claim. Conceptually shared traversal/admission directory work visits the union of S, D and A rather than repeating its intersection. Native raw-route/endpoint/absence proofs, positive source reads, source:path target reads, compiler work and every actually acquired replay remain independently accounted; the union is not a universal I/O count. Disjoint, discovery-only and exact-file-source requests retain their own rights with no union-cache lifetime tax. Fusing the existing per-scope admission and visitor requires direct spelling/kind/no-follow/absence, shared-prefix, opposing-exclusion and cancellation controls, but removes the redundant progression instead of retaining it for a global barrier that current contracts do not require. Per-rule scans multiply work; persistent snapshots add invalidation outside invocation-only reuse. A new SDK-free command adds product scope; completed structure facts already survive SDK failure within check.

### D-004 — Concrete native package acquisition and identity
- Concerns: `owner`, `dependency`, `recognition`, `state_data`
- Lock: Feed factual MAIN demands from discovery into ProjectRequest separately from selected declaration permissions. The current Dart owner extends its pre-SDK strict native MAIN transaction to acquire the requested name/identity facets alongside existing selected collections. Registered, discovered-only and expected-but-missing demands retain their distinct reasons; discovering a MAIN creates no registration or declaration rule. For each requesting project and logical selected MAIN, one actual strict read/decode supplies its combined selected name and declaration roles; this promise does not remove independent source:path target/root/entry acquisitions, repeated actual target routes or #1 alias observations. Target-name memo reuse still follows each mandatory fresh route read and ends with the requesting project acquisition; completed independent facets survive SDK/context failure and independent section faults. A discovered-only MAIN is not subjected to unconfigured dependency rules. Main-only structural collection demand does not select an overrides companion; only an independently active original companion rule does. Retain actual canonical package-directory and MAIN identities, admitted portable logical roots, native name, actual source-root kinds and explicit validity/completeness. Reject known malformed document/mapping/name data as structural violations; inaccessible, unstable or unsupported native observation is unknown. A profile supplies its architectural name format and forbidden-name vocabulary; common evaluation does not import analyzer keyword tables. Package-name uniqueness is evaluated in the profile's declared namespace. Physical identity is canonical directory plus canonical MAIN within the existing SDK model: hardlinks remain distinct paths, content equality is no identity, and case/NFC rewriting cannot repair a native path. Several project references to the same admitted package may reference one factual identity without merging their logical registration permissions; conflicting names, roots, aliases or roles withhold dependent proof. Distinct logical roots claiming the same physical package as different packages cannot satisfy uniqueness. Included package/source links remain refused: a confirmed kind forbidden by the realized profile yields a structural violation as well as uncertainty for unvisited targets; supported demanded manifest aliases retain all original routes and canonical proof under the existing native role contract. Common structures consume qualified identity and native facets, not pubspec filenames, YAML nodes, ASCII selectors or analyzer objects. Drop raw bytes/YAML before every yield; compact factual values live through assessment, and each original actual route is independently observed and replayed. No cross-project content memo or persistent cache is added.
- Open: Private factoring inside the concrete Dart declaration/package owner; future language codecs and native hosts require separate accepted work.
- Basis: R-003, R-005, R-008, R-014, R-015, E-010, E-020, E-021, E-022, E-023, E-026, E-054
- Depends on: D-003
- Contract targets: `owner`, `dependency`, `recognition`, `state_data`, `acceptance`, `evidence`, `durable_impact`, `unit_family`
- Rationale: Package identity and declaration sections need the same native MAIN, so a second YAML reader would duplicate acquisition and failure semantics. Compiler context membership remains unrelated to this package inventory.

### D-005 — Actual many-owner membership and declaration attribution
- Concerns: `owner`, `source_of_truth`, `policy`
- Lock: Build package-to-current-file membership only from admitted source-root identity and C, and derive file owners only through Plan.owner. A selected file must have one proved package/source-root relation; overlapping/nested roots with two applicable relations are ambiguous without an explicit project partition, with no nearest-root heuristic. Emit actual package-to-owner positive membership when a uniquely owned current file is inside that root. A configured expected owner must have at least one such file; other owners' files and a matching manifest role cannot satisfy it. Keep this many-to-many relation separate from #1's static manifest role and external-use package owner. Reuse #1's lexical/canonical role table, raw-conflict gate and native path/entry/access predicates. For a nonexempt selected binding, optional singular attribution requires complete relevant membership with exactly one owner and no unowned/ambiguous member; no sources is unmapped and multiple owners is ambiguous, never first-wins. A root-manifest non-role exemption is explicit profile data and does not waive contains-owner assertions or #1 roles. In the selected singular-attribution mode, apply this order: reject any known nonsingular file owner; if the complete owner set is empty report unmapped; otherwise a matching non-role exemption yields non-role even for several distinct individually valid owners; only a nonexempt package then requires exactly one distinct owner. Unavailable membership cannot jump these prerequisites. For connected declaration checks, observed occurrences must be in roots whose actual membership contains the configured expected owner, and complete native required sections must contain required names when that owner has sources there. Compose with existing central allowed-binding and required predicates: structural eligibility supplies actual-membership preconditions, never declaration permission. Factor the current Plan-owned required-presence decision over original obligation pointer, present and names-complete inputs so existing per-section rules and new structural aggregate obligations use the same engine. For this separately selected source-presence facet, the concrete Pub owner also records a compact actual main-section shape from the same decode. A known nonmapping section contributes an empty set under the selected raw-membership predicate, whereas unfinished/failed mapping enumeration has no absence proof; #1 native invalid-section completeness and unknowns remain unchanged. Both presence facets reference the same primary admitted-name index and never copy a second name set; their different completeness claims are explicit because the selected raw-membership mode treats nonmaps as empty while native validation does not. An explicitly configured main-manifest presence obligation can use the union of main dependencies, dev_dependencies and dependency_overrides: a valid occurrence in any one proves presence, and only completed source-membership proof for all three proves absence (finished maps or known-empty native shapes). This configured aggregate is a distinct conditional structural obligation with its own pointer; it does not add required to the native dependency_overrides grammar, relax #1 static-role validation, or change section-specific requirements. A companion cannot satisfy this main-only union. Demand these selected main facts before SDK work even when the structural condition will be evaluated later. Incomplete membership makes only membership-dependent attribution unknown, retaining independent name, required-presence and wrong-root findings. Fully observed disallowed membership, empty expected owner and singularity violations are negatives. No source file is removed from C because package membership failed.
- Open: Compact derived relation indexing; projects choose which bindings need contains-owner or singular attribution, not a global one-module-per-package rule.
- Basis: R-004, R-005, R-007, R-008, E-012, E-014, E-015, E-016
- Depends on: D-004
- Contract targets: `owner`, `source_of_truth`, `policy`, `acceptance`, `evidence`, `durable_impact`, `unit_family`
- Rationale: Registration and manifest roles cannot establish the presence of the code owner that consumes a dependency. Separate contains-owner and optional singular attribution preserve the selected predicates without imposing a particular package decomposition.

### D-006 — Finite package-relative placement grammar
- Concerns: `policy`, `recognition`, `order`
- Lock: A project defines named routes with package/source-root-relative templates, explicit coordinate-shape alternatives, name formats, forbidden values and allowed coordinate tuples. A placement declares owner, package reference, route and concrete coordinates; its owner must declare that route. Optional whole segments render only from the selected explicit shape, never arbitrary substitution code. Validate duplicate complete assignments, undeclared fields/routes, illegal combinations and known rendered collisions before Plan publication; after native package-name interpolation validate any newly decidable collisions without stat in Plan. Rendering uses the existing portable path normalizer and rejects escapes. File matching explicitly chooses exact parent-directory equality or subtree membership; a profile can select parent equality, including an explicitly configured entry route at the source root. For a current file with unique Plan owner and admitted package relation, exactly one matching placement row is required. Two distinct coordinate assignments yielding one applicable rendered directory are a conflict, not one deduplicated success. Statically reject identical complete assignments and identical effective rendered addresses for the same owner/package, retaining original pointers. Mere intersection between distinct direct/subtree regions is checked against selected current files rather than forbidden for all possible future files: zero matching current files is not itself an ambiguity, while any selected current file matching both is a cardinality violation. Different owners' parent sharing remains governed by D-007 and each file's unique owns owner. No global route switch, role enum, forbidden word or lib/src default enters the engine. Unknown package identity/name makes only dependent interpolation/matching unavailable.
- Open: Project route names, coordinate count and template layout; bounded rendering/indexing tactics remain private.
- Basis: R-001, R-003, R-007, R-010, E-019
- Depends on: D-005
- Contract targets: `policy`, `recognition`, `order`, `acceptance`, `durable_impact`, `unit_family`
- Rationale: Finite concrete rendering covers every source route shape while keeping exact-directory semantics visible. Prefix-only matching would incorrectly accept deeper files and fill an empty parent placement.

### D-007 — Shared locations, leaves and explicit exceptions
- Concerns: `policy`, `source_of_truth`
- Lock: Project sharing rules group placements by package/source root, route and all configured non-leaf coordinates. Each owner has one consistent leaf in a group. Validate leaf format and forbidden values using the route's project rules. A singular-owner group requires no leaf unless a declared structural leaf exception permits its exact value; a multi-owner group requires distinct nonempty leaves per owner. Reject conflicting owner assignments, repeated identical placements and leaf reuse. Static structural exceptions are consumed only by a consistent singular-owner declaration group using that leaf; report unused configured exceptions from the complete Plan declarations even when source inspection is cancelled. This is distinct from current occupancy. Special entry/facade placements are explicit exact project paths, optionally using observed package.name. Normal selectors explicitly subtract those same special paths; a special path still requires exactly one special row and a unique owns owner. An exemption cannot bypass the placement cardinality check or supply ordinary-placement occupancy. Configured root main.dart and manifest-named package facades express configured special cases without hardcoded names or project-root assumptions. Runtime prohibited-path exemptions are ordinary exact set subtraction with no usage state or must-be-used requirement; the unused-exception check concerns the static owner-leaf declarations only.
- Open: Which coordinate is a leaf and which routes participate; exception literals and special paths are project data.
- Basis: R-003, R-007, R-008
- Depends on: D-006
- Contract targets: `policy`, `source_of_truth`, `acceptance`, `durable_impact`, `unit_family`
- Rationale: Static leaf exceptions are checked for declaration usage, while runtime exact path exemptions only subtract their configured paths. Keeping these predicates distinct preserves placement cardinality without adding an unsupported runtime usage mechanism.

### D-008 — Three occupancy dimensions without provenance loss
- Concerns: `policy`, `source_of_truth`, `order`
- Lock: Evaluate separate selected obligations after package membership and placement: each node has a uniquely owned recognized current source; each original owns occurrence has such a source under its own normalized exact/prefix path; each concrete placement has a current source uniquely resolved to that placement. The source must belong to the requested package/source-root domain when the obligation names one. A directory's existence, non-source file, another owner's source, deeper file under a direct-directory route or special facade cannot fill an ordinary placement. Preserve one obligation and original diagnostic pointer per source declaration even when owns contains both a/ and a/b/, or duplicate a/b/ entries; ownership minimization is unaffected. An observed qualifying witness proves occupancy; an empty result proves violation only with complete relevant source-root, ownership and placement domains. Unknown competitors prevent uniqueness even when one positive candidate is known. Full-root obligations fail to establish absence across scope gaps or unaligned exclusions; no hidden source reads are added. Default policies have no occupancy obligation. A project may select all nodes, declarations and placements to validate its complete realized structure, including occupied directories.
- Open: Physical aggregation/indexing and which obligations a project selects; all three dimensions and per-original-pointer identity are fixed.
- Basis: R-006, R-007, R-008, R-009, R-010, E-017
- Depends on: D-007
- Contract targets: `policy`, `source_of_truth`, `order`, `acceptance`, `durable_impact`, `unit_family`
- Rationale: Node-level occupancy alone misses empty declared subpaths; minimized owns and ancestor matching cannot preserve these distinct obligations.

### D-009 — Required files, conditional facades and forbidden paths
- Concerns: `policy`, `recognition`
- Lock: Support required exact files rendered relative to a selected package/root, with explicit kind and optional owner, current-corpus and exact-public-membership requirements. Existence may use an observed safe regular-file/absence probe authorized by that rule, including extensionless files; probing a required file does not add it to C or give it ownership. A required public entry must be owned by the configured owner and be in that owner's existing exact public list. Conditional facade presence uses has-current-owned-source over the selected domain: a positive source activates it, complete empty sources make it inapplicable, and unfinished source selection leaves activation unknown. Do not infer publicness from existence or require facade exports/symbols here. A facade-presence rule can select an exact path and current-corpus presence; public-membership assertions are a separately enabled stronger project rule. Retired-path rules independently reject every observed matching current source or discovered/selected MAIN path, including unowned files; they do not wait for owner admission. Retired prefixes are project policy data. Forbidden-path rules select a configured owner/path domain, apply its configured comparison mode, then subtract exact exemptions. A path predicate may combine a container prefix with an immediate directory token, a filename prefix or a descendant basename token plus a configured suffix. Container paths, tokens, suffixes and exemptions are project configuration; no domain-specific operations or directory names are built in. These finite prefix/basename predicates express immediate and nested path rules, including nested descendants and case comparison. A missing or wrong-kind file is negative only when confirmed; a confirmed configured forbidden link is negative while its hidden target/domain remains unknown. Incomplete enumeration and operational failures stay unknown. Required, facade and path findings remain independent of compiler extraction success.
- Open: Required-file lists, condition selections, exact public assertions and forbidden/exempt values are project policy; no AST recognition is introduced.
- Basis: R-001, R-003, R-005, R-007, R-008, R-011, E-023
- Depends on: D-008
- Contract targets: `policy`, `recognition`, `acceptance`, `durable_impact`, `unit_family`
- Rationale: Conditional existence and path grammar need observed structure but no Dart AST. Stronger public-entry checks remain opt-in instead of silently strengthening a facade-presence-only obligation.

### D-010 — Completeness, conflict and temporal integrity
- Concerns: `state_data`, `temporal`, `owner`
- Lock: Inspection owns immutable fact snapshots and per-demand coverage for discovery prefixes, native MAIN identity/name, source-root coverage, membership, placement and occupancy. Coverage is set by actual finished work, not absence of diagnostics; a failure/cancelled prefix blocks only claims that need it. Independent positive facts and violations survive unrelated unknowns. Exact-set absence, no-source condition and uniqueness require complete relevant competing domains; static leaf exception usage needs only the complete Plan declarations. Build structure only after actual native observations join the existing sole ledger and raw-conflict gate; consume that owner's affected original-route information for non-project discovery facts as well as conflictedProjects for native suppliers. Facts retain their actual observation dependencies; no second mutable conflict authority is added. Compatible aliases keep separate original observations and logical permissions; conflicting identities/roles cannot be healed by a later agreeing read. Current raw conflicts downgrade dependent structure before report coverage, without promoting compiler assignment. Later independent replay reobserves every emitted original positive, negative, inventory, refused-kind and alias/hop witness through current observation owners, without rebuilding corpus or caching replay results. A changed inventory detects source/package appearance or disappearance under its original boundary. A late change makes the report incomplete and preserves independently known findings rather than claiming a new atomic snapshot. Complete only when requested structure coverage, existing compiler coverage and final replay all meet their own contracts. Native reobservation proves freshness of emitted inputs only; it cannot prove that traversal omitted no input. Cancellation stops issuance after delivery but does not skip final original-ledger replay or discard completed independent evidence; compiler handles retain their current one-close retirement. Snapshot state ends after report projection; ledger lifetime ends after replay/report, with atomic_snapshot false.
- Open: Pure factual dependency representation and conservative localization inside the owning Inspection libraries; no consumer may reconstruct raw native routes or use cached replay.
- Basis: R-007, R-008, R-014, R-016, E-006, E-007, E-008, E-011, E-013, E-023, E-024
- Depends on: D-009
- Contract targets: `state_data`, `temporal`, `owner`, `acceptance`, `evidence`, `durable_impact`, `unit_family`
- Rationale: Empty observations are not proof of completeness. Reusing the existing raw ledger preserves alias conflicts and final independent replay while making the new structure claims explicitly depend on their actual inputs.

### D-011 — Proposed A/C fact and diagnostic boundary
- Concerns: `dependency`, `compatibility`, `order`
- Lock: B proposes the bounded selectors of D-002 and conditions always and three-valued has-current-owned-source. Always is unconditional; has-current-owned-source is true from a positive admitted source witness, false from complete relevant source absence, and otherwise unknown. Exact-file presence remains a fact/assertion for required files, not another condition form. Export internal immutable facts for qualified package identity, logical registration references, canonical MAIN/root identity, source roots and native name validity, factual package/file/owner membership, placement/special-kind with original rule pointer, and per-domain completion/failure reasons. Keep compiler candidates/context IDs and their coverage as separate ProjectEvidence values; package membership is not compiler membership. Plan supplies predicates and original configuration pointers, concrete native owners supply facts, Assessment evaluates them and Report supplies the existing diagnostic shape, deterministic sorting/deduplication and incomplete-before-negative status. Use stable structural code families for missing/unexpected/invalid/duplicate packages, root/scope/membership/attribution faults, placement cardinality/grammar, leaf/exception faults, the three empty-structure dimensions, required-file/facade/path violations and structural unavailable proof. Every diagnostic retains its original rule pointer, actual logical path/project where applicable and null range for file/root facts; no native path or AST span is invented. Independent failures remain independent diagnostics; report principal placement/name/path findings under #1's existing precedence before dependent uncertainty. A/C consume facts by reference in this invocation, not rewalk/reparse packages or infer identity from paths. Before dependent implementation, the lead must reconcile this proposal with A's accepted selector, condition and diagnostic contracts; conflicts reopen the relevant decisions. Since A does not exist as a supplied input, this is a future integration gate, not claimed present agreement. TypeScript will supply its own concrete package codec, actual package roots/native semantics and host evidence; common placement/occupancy remains package-relative and compiler-neutral, preserving #1's distinctions among slot, actual identity, literal and compiler-selected file. No common fact contains Pub section assumptions, analyzer handles or a guessed TypeScript descriptor.
- Open: Compatible internal type and field names remain open. Future dependent A/C consumers may agree how their diagnostic mappings use the shared contract under H-001. Established public diagnostic code spellings and meanings remain fixed.
- Basis: R-005, R-007, R-010, R-012, R-014, R-015, E-004, E-010, E-011, E-020, E-025, E-026
- Depends on: D-010
- Contract targets: `dependency`, `compatibility`, `order`, `acceptance`, `durable_impact`, `unit_family`
- Rationale: These boundaries are needed for today's distinction between declared roles, observed package content and compiler membership. They avoid a future core rewrite without constructing an unused language framework.

### D-012 — Independent assurance and implementation dependency families
- Concerns: `order`, `negative_proof_fixture`
- Lock: The B contract extends pure Plan configuration/provenance and static validation, then acquires bounded discovery/native package facts, then derives actual membership and placement, then occupancy/required/path conditions, then integrates report completeness and independent replay. These are dependency families, not implementation execution units. The D-011 reconciliation applies before future dependent A/C implementation under H-001. Preserve discovery to placement to occupancy ordering even if pure calculations share a pass. The requirements coverage matrix is the canonical assurance rows A-001 through A-029: each names its structural claim, covering architecture seam and positive/negative/incomplete oracle cases. Additional assurance rows cover generic file obligations, integrity, compatibility, budgets and durable authority transitions. Independently construct real temporary package trees and expected finite outcomes without calling production discovery, ownership minimization, placement matching or completeness code to generate expectations. Challenge an implementation that omits a package/file/declaration obligation, accepts an invalid kind, chooses the wrong owner/placement, fabricates complete or loses a retained finding. Runtime replay is a separate freshness oracle; acceptance must independently challenge completeness using actual unregistered manifests, unreadable/refused subtrees, late file insertion and excluded controls. Pure fixtures alone certify only policy algebra. Actual prepared Dart inspection, captured CLI, standalone/installed command and executed OS routes retain separate evidence classes under acceptance. All invalid/fault fixture values stay in temporary test inputs or isolated test seams; they never become production registries, special tokens or project vocabularies. No implementation tests or compiler/process claims are made by this design.
- Open: Test files, fixture construction and permitted private fault injection mechanics; complete observable failure families and independent expected outcomes are fixed.
- Basis: R-001, R-002, R-008, R-011, R-016, E-007, E-024, E-025, E-027
- Depends on: D-011
- Contract targets: `order`, `negative_proof_fixture`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: An omitted-input bug can replay its incomplete ledger perfectly. Separate completeness and freshness oracles are therefore required, as are per-requirement positive and negative cases rather than an unsupported result labelled migrated.

## Impact Register

### I-001 — Product behavior authority
- Action: update
- Surface: docs/spec/requirements.md
- Required by: D-001, D-003, D-005, D-008, D-009, D-011
- Resulting authority: D-001, D-003, D-005, D-008, D-009, D-011
- Contract requirement: Document optional realized structure, full versus selected source domains, actual membership, occupancy dimensions, required/facade/path behavior and unchanged policy-only queries. Describe the D-011 reconciliation as a prerequisite for future dependent A/C implementation.

### I-002 — Architecture and fact lifetime authority
- Action: update
- Surface: docs/spec/architecture.md
- Required by: D-001, D-002, D-003, D-004, D-005, D-010, D-011
- Resulting authority: D-001, D-002, D-003, D-004, D-005, D-010, D-011
- Contract requirement: Record Plan provenance, streaming locally admitted discovery and sole corpus, concrete native MAIN reuse, pure facts/assessment and observation dependencies, shared traversal/admission work with separately accounted native child proof/replay cost and invocation lifetimes without introducing another model or I/O owner.

### I-003 — Normative policy and result semantics
- Action: update
- Surface: contracts/json/decision.md
- Required by: D-001, D-002, D-005, D-006, D-007, D-008, D-009, D-010, D-011
- Resulting authority: D-001, D-002, D-005, D-006, D-007, D-008, D-009, D-010, D-011
- Contract requirement: Specify B's closed optional configuration, provenance pointers, exact matching/cardinality, full-domain coverage, structural rules, diagnostic attribution/status and old-policy behavior. Preserve #1 precedence and JSON2 shape. Describe the future dependent A/C boundary under D-011.

### I-004 — Optional policy shape
- Action: update
- Surface: contracts/json/policy.schema.json
- Required by: D-001, D-002, D-006, D-007, D-009
- Resulting authority: D-001, D-002, D-006, D-007, D-009
- Contract requirement: Admit the optional structure shape in both policy dialects with bounded selectors/templates/conditions and exact references; existing path-pattern semantics and response schema remain unchanged.

### I-005 — Acceptance authority and requirements coverage
- Action: update
- Surface: docs/spec/acceptance.md
- Required by: D-003, D-004, D-006, D-007, D-008, D-009, D-010, D-012
- Resulting authority: D-003, D-004, D-006, D-007, D-008, D-009, D-010, D-012
- Contract requirement: Carry every assurance family and independent complete configured verification route into acceptance, separating fixture algebra, native completeness/freshness, real Dart, CLI, installed delivery and actually executed platform evidence.

### I-006 — Filesystem observation authority
- Action: update
- Surface: docs/implementation/filesystem-io.md
- Required by: D-003, D-004, D-010
- Resulting authority: D-003, D-004, D-010
- Contract requirement: Describe independent discovery/source requests, local boundary admission and bounds/exclusions, actual root/MAIN identity, kind/absence/link refusal and every-original-route replay; retain hardlink/path and ordinary-working-copy limits.

### I-007 — Contract receipt lifecycle
- Action: update
- Surface: contracts/manifest.json
- Required by: D-001, D-002, D-006, D-007, D-009, D-012
- Resulting authority: D-001, D-002, D-006, D-007, D-009, D-012
- Contract requirement: Refresh the existing receipt only after normative policy schema, decision text and accepted fixture amendments are final; a receipt verifies bytes/inventory and never substitutes for the independent assurance routes.

### I-008 — Plan executable configuration and predicates
- Action: update
- Surface: lib/src/plan/policy_definition.dart; lib/src/plan/policy_schema.dart; lib/src/plan/policy_loader.dart; lib/src/plan/plan.dart
- Required by: D-002, D-005, D-006, D-007, D-008, D-009
- Resulting authority: D-002, D-005, D-006, D-007, D-008, D-009
- Contract requirement: Extend immutable policy/provenance, finite segment/route grammar, reference validation and pure structural predicates; preserve minimized ownership and original pointers, and factor one required-presence engine for exact-section and main-union obligations without changing #1 semantics, with native-supplied distinct source-presence completeness for known nonmap sections. New private library names/cardinality remain implementation freedom inside these current owners.

### I-009 — Streaming corpus and pure factual values
- Action: update
- Surface: lib/src/inspection/corpus.dart; lib/src/inspection/project_evidence.dart
- Required by: D-003, D-004, D-005, D-010, D-011
- Resulting authority: D-003, D-004, D-005, D-010, D-011
- Contract requirement: Extend the existing concrete traversal with independent source/discovery masks, kind/candidate and prefix completion facts, and pure request/evidence facets. Preserve sole C, source scope and separate actual compiler admission; retain no decoded-inventory cache or analyzer capabilities in common values. New private library names/cardinality remain implementation freedom inside these current owners.

### I-010 — Concrete native MAIN acquisition
- Action: update
- Surface: lib/src/inspection/dart_adapter.dart; lib/src/inspection/dart_declarations.dart
- Required by: D-004, D-005, D-011
- Resulting authority: D-004, D-005, D-011
- Contract requirement: Carry explicit factual MAIN demands through pre-SDK acquisition and share one strict per-project/logical-document read/decode across selected name/collection roles. Release parse state before yields, preserve actual route proof/role and all #1 override/required/path semantics, and publish compact native facts without registering discovered roots. New private library names/cardinality remain implementation freedom inside these current owners.

### I-011 — Observation and refusal executable authority
- Action: update
- Surface: lib/src/inspection/input_observation.dart; lib/src/inspection/observations.dart
- Required by: D-003, D-004, D-010
- Resulting authority: D-003, D-004, D-010
- Contract requirement: Extend existing pure refusal values and the sole ledger/replay owner for confirmed forbidden-link kind without target reads or new public wire kinds; expose affected original-route facts for structure conflict qualification. Retain every actual original observation, hop and independent replay, with no second mutable conflict index. New private library names/cardinality remain implementation freedom inside these current owners.

### I-012 — Terminal structural assessment and report integration
- Action: update
- Surface: lib/src/inspection/assessment.dart; lib/src/inspection/inspection.dart
- Required by: D-001, D-005, D-006, D-007, D-008, D-009, D-010, D-011
- Resulting authority: D-001, D-005, D-006, D-007, D-008, D-009, D-010, D-011
- Contract requirement: Join actual package membership, placements and all occupancy/required/path conditions after raw observation admission; integrate independent structural negatives/unknowns into existing Report diagnostics/status/count semantics before final replay, without source I/O in Assessment or reassignment of compiler contexts. New private library names/cardinality remain implementation freedom inside these current owners.

### I-013 — Concrete Dart acquisition documentation
- Action: update
- Surface: docs/implementation/dart-check.md
- Required by: D-004, D-005, D-010, D-011
- Resulting authority: D-004, D-005, D-010, D-011
- Contract requirement: Extend the existing pre-SDK guide for explicit realized-package MAIN/name demands and conditional main-collection union presence, preserving native aliases, section-specific #1 rules, companion exclusion from the broad main-only assertion and separate compiler/provenance evidence. New private library names/cardinality remain implementation freedom inside these current owners.

## Assurance Register

### A-001 — Source discovery: bounded walk and exclusions
- Verifies: R-008, D-003/owner, D-003/state_data, D-003/temporal
- Claim: Package search respects explicit bounds, project exclusions and qualified completion.
- Failure: A hidden subtree is called empty, an included link is followed or a later visit starts after delivered cancellation.
- Oracle: Positive: a real root with excluded build/cache trees yields all included candidates and complete boundary. Negative: an included invalid root kind is reported and cannot produce a clean package set. Incomplete: unreadable or linked included subtree and delivered cancellation leave that prefix unfinished while an independent already found wrong package survives. Independently place manifests inside and outside each exclusion.
- Proxy risk: A list of known manifests or successful reads does not prove traversal completion.
- Evidence constraints: Use independently constructed finite expectations and actual filesystem/compiler/command observations where claimed; preserve original pointers, actual project/path, separate positive/negative/unavailable status and executed-route limits. Design cases are future acceptance obligations, not results of unperformed implementation.
- Architecture seam: D-003 streaming metadata discovery and D-010 ledger/completeness.

### A-002 — Source discovery: exact observed versus admitted set
- Verifies: R-001, D-003/order
- Claim: Observed manifest paths match the selected existing-registry projection exactly.
- Failure: Only registered manifests are visited, or an admitted missing package and discovered extra package cancel one another by counts.
- Oracle: Positive: observed {root, packages/a} equals the admitted projection. Negative: with admitted {root,a} and observed {root,b}, report missing a and unexpected b independently, even though counts match. Incomplete: unreadable search subtree cannot prove a absent or global equality; a known unexpected b is retained. Use independent physical tree setup and exact expected paths.
- Proxy risk: Set cardinality and registration counts are insufficient; an incomplete result is not successful verification.
- Evidence constraints: Use independently constructed finite expectations and actual filesystem/compiler/command observations where claimed; preserve original pointers, actual project/path, separate positive/negative/unavailable status and executed-route limits. Design cases are future acceptance obligations, not results of unperformed implementation.
- Architecture seam: D-002 registry projection, D-003 discovery.

### A-003 — Source discovery: candidate kind versus real source root
- Verifies: R-001, D-004/owner
- Claim: Candidate source-root existence is distinguished from the subsequent real-directory requirement.
- Failure: A MAIN with a regular-file or linked lib is silently omitted as no candidate, or treated as a usable package.
- Oracle: Positive: MAIN plus actual lib directory is admitted. Negative: registered or unexpected MAIN plus regular-file lib remains a candidate with an invalid-root violation; expected MAIN with no lib is also invalid, not silently dropped. Negative also: a confirmed lib link/junction violates the configured real-root/no-link requirement. Incomplete: its unvisited target cannot establish source-root fullness; unconfirmed terminal absence differs from confirmed missing. Use actual native kinds and ordinary-working-copy observations.
- Proxy risk: A directory path string, exists boolean or successful manifest parse is not real-directory proof.
- Evidence constraints: Use independently constructed finite expectations and actual filesystem/compiler/command observations where claimed; preserve original pointers, actual project/path, separate positive/negative/unavailable status and executed-route limits. Design cases are future acceptance obligations, not results of unperformed implementation.
- Architecture seam: D-003 candidate/validation split and D-004 native kinds.

### A-004 — Source discovery: strict name, format, forbidden names and uniqueness
- Verifies: R-003, D-004/recognition, D-004/state_data
- Claim: Native manifest decoding, project naming rules, forbidden values and namespace uniqueness are checked independently.
- Failure: Malformed MAIN, nonstring/invalid/reserved name or two physical packages with the same admitted name pass.
- Oracle: Positive: two strict MAIN maps with distinct profile-valid names pass. Negative: scalar YAML, missing name, UpperCase under a lower-case profile, a configured reserved word and duplicate names each yield the corresponding invalid/duplicate finding. Incomplete: inaccessible or changed MAIN does not supply a name or prove uniqueness. Expected names/invalid values come from independent fixtures, including the configured forbidden-name vocabulary; name profiles permitting underscores freely retain a_ and a__b even though the route/leaf profile rejects them.
- Proxy risk: Dependency selector admission or Pub decoding alone does not prove the stronger project naming convention.
- Evidence constraints: Use independently constructed finite expectations and actual filesystem/compiler/command observations where claimed; preserve original pointers, actual project/path, separate positive/negative/unavailable status and executed-route limits. Design cases are future acceptance obligations, not results of unperformed implementation.
- Architecture seam: D-002 format data and D-004 strict native acquisition.

### A-005 — Source discovery: independent current corpus
- Verifies: R-007, D-003/owner
- Claim: Current source membership follows explicit source scope and recognized regular files independently of compiler exclusions.
- Failure: Generated/current files disappear due to compiler/gitignore filters, or metadata search silently expands C.
- Oracle: Positive: explicitly scoped lib roots include generated Dart files even if compiler-excluded. Negative: a confirmed configured forbidden source link is a structural violation with independent hidden-subtree uncertainty; a current source in C with no owner remains a source-unowned violation; arbitrary data cannot fill source occupancy. Incomplete: a demanded full root outside ordinary scope or cut by unaligned exclusions has a coverage gap, not empty success. A full-root profile explicitly selects all its source roots and aligns its exclusions.
- Proxy risk: The whole-repository metadata walk is not a second structural source corpus and cannot certify unselected source content.
- Evidence constraints: Use independently constructed finite expectations and actual filesystem/compiler/command observations where claimed; preserve original pointers, actual project/path, separate positive/negative/unavailable status and executed-route limits. Design cases are future acceptance obligations, not results of unperformed implementation.
- Architecture seam: D-003 source mask and sole C with full-root coverage and D-005 ownership.

### A-006 — Packages: physical identity and aliases
- Verifies: R-008, D-004/dependency
- Claim: Package inventory uses observed native root/MAIN identity and preserves logical permission identities.
- Failure: Equal bytes are merged as one package, two aliases are counted as independent packages, or a conflicting role chooses a winner.
- Oracle: Positive: compatible project references to one proved root share identity while retaining distinct binding permissions. Negative: two package declarations claiming different packages at one proved physical root cannot satisfy identity uniqueness. Incomplete: conflicting aliases, portable/NFC rewrite or unavailable canonical identity withhold dependent proof. Hardlinked MAINs in distinct canonical roots remain distinct paths under the current contract.
- Proxy risk: No inode-level same-file or hostile-race guarantee follows from canonical paths.
- Evidence constraints: Use independently constructed finite expectations and actual filesystem/compiler/command observations where claimed; preserve original pointers, actual project/path, separate positive/negative/unavailable status and executed-route limits. Design cases are future acceptance obligations, not results of unperformed implementation.
- Architecture seam: D-004 identities and D-010 conflict gate.

### A-007 — Packages: single actual source-root membership
- Verifies: R-007, D-005/owner
- Claim: Each selected file has exactly one applicable package/source-root relation before placement is determined.
- Failure: A longest-prefix guess picks a package from overlapping roots or removes an unassigned file from C.
- Oracle: Positive: disjoint package source roots assign each current file once. Negative: two fully proved applicable source roots make membership ambiguous and block placement uniqueness. Incomplete: an uninspected competing root prevents a singular claim despite one positive root. C and compiler candidates remain independently unchanged in all three cases.
- Proxy risk: Canonical containment alone grants neither a compiler context nor ownership.
- Evidence constraints: Use independently constructed finite expectations and actual filesystem/compiler/command observations where claimed; preserve original pointers, actual project/path, separate positive/negative/unavailable status and executed-route limits. Design cases are future acceptance obligations, not results of unperformed implementation.
- Architecture seam: D-005 membership and D-011 separate compiler facts.

### A-008 — Manifest attribution: actual contains-owner evidence
- Verifies: R-004, D-005/policy, D-005/source_of_truth
- Claim: Expected owner membership requires an actual uniquely owned source under the corresponding root.
- Failure: A registered owner role, code in another package, or another owner's file satisfies expected-owner presence.
- Oracle: Positive: one package contains source files of owners A and B and both positive membership assertions pass. Negative: the role says A but the complete root contains only B sources; A membership fails. Incomplete: unreadable selected source subtree cannot prove A absent; a known A witness can prove contains without inventing singular attribution. Test empty roots and source moved to another package.
- Proxy risk: Static roles and external-use owners are intentionally different meanings, not occupancy evidence.
- Evidence constraints: Use independently constructed finite expectations and actual filesystem/compiler/command observations where claimed; preserve original pointers, actual project/path, separate positive/negative/unavailable status and executed-route limits. Design cases are future acceptance obligations, not results of unperformed implementation.
- Architecture seam: D-005 many-owner membership.

### A-009 — Manifest attribution: optional singular mode and root exemption
- Verifies: R-004, D-005/owner
- Claim: Optional singular attribution has explicit unmapped, ambiguous and configured non-role outcomes.
- Failure: All projects are forced to one module per package, or the first observed owner wins.
- Oracle: Positive: selected nested package with complete uniquely owned A sources has singular A; a configured root exemption with individually valid A+B sources yields non-role without waiving contains. A root exemption with no sources remains unmapped and with a known unowned/ambiguous member still fails before exemption. Negative: an empty selected package is unmapped, known unowned/ambiguous source members fail singular attribution, and A+B makes it ambiguous, while the same A+B package is valid in general many-owner mode. Incomplete: unavailable membership prevents singular attribution even if A has a positive witness.
- Proxy risk: A static explicit role cannot replace actual content aggregation.
- Evidence constraints: Use independently constructed finite expectations and actual filesystem/compiler/command observations where claimed; preserve original pointers, actual project/path, separate positive/negative/unavailable status and executed-route limits. Design cases are future acceptance obligations, not results of unperformed implementation.
- Architecture seam: D-005 optional singular attribution.

### A-010 — Manifest attribution: declarations join actual membership and existing required rules
- Verifies: R-005, D-004/owner, D-005/policy
- Claim: Declaration placement and presence compose actual owner membership with the existing name, placement and required predicates.
- Failure: A dependency declaration is accepted in a registered root without the expected owner's source, or another root/override fills main-only required absence.
- Oracle: Positive: actual A sources plus a required main declaration in the selected allowed root pass. Negative: declaration in a root containing only B fails actual membership; missing declaration in a complete main collection for an actual A root is required-missing. Incomplete: unfinished membership or main scan cannot prove the corresponding absence; independent wrong-root/deny findings survive. Require dependencies-only, dev-only and main-overrides-only witnesses to each satisfy the broad main union, while only a companion override cannot. Absence requires source-membership proof for all three main collections. A known nonmap/list section contributes empty source membership and can retain a source-required missing negative, while an independently active #1 rule keeps its native invalid-section unknown; unreadable/unfinished maps cannot prove absence. Separately test unchanged section-specific #1 required/override and role controls.
- Proxy risk: Reimplementing required presence from structural counts would duplicate #1 and lose its native completeness.
- Evidence constraints: Use independently constructed finite expectations and actual filesystem/compiler/command observations where claimed; preserve original pointers, actual project/path, separate positive/negative/unavailable status and executed-route limits. Design cases are future acceptance obligations, not results of unperformed implementation.
- Architecture seam: D-004 shared acquisition and D-005 factual eligibility into existing #1 predicates.

### A-011 — Route grammar: field alternatives and owner route admission
- Verifies: R-003, D-002/policy, D-006/recognition
- Claim: Route declarations obey project-defined coordinate shapes and owner route admission.
- Failure: A forbidden field or undeclared route renders a plausible path and passes.
- Oracle: Positive: independent table cases reproduce all configured route field combinations, including a route with an optional component and an entry route without coordinates. Negative: a route missing a required role or supplying a forbidden coordinate, owner not declaring the route, a placement definition selecting its own resolved placement, or a native demand conditioned on not-yet-known package name rejects at original policy pointers before any acquisition. Incomplete: an invalid Plan stops all dependent acquisition; unavailable output does not establish valid configuration.
- Proxy risk: A single configured route cannot certify the finite required/optional/absent matrix.
- Evidence constraints: Use independently constructed finite expectations and actual filesystem/compiler/command observations where claimed; preserve original pointers, actual project/path, separate positive/negative/unavailable status and executed-route limits. Design cases are future acceptance obligations, not results of unperformed implementation.
- Architecture seam: D-002 finite shape and D-006 route grammar.

### A-012 — Route grammar: coordinate names, forbidden values and role tuples
- Verifies: R-003, D-006/policy
- Claim: Coordinate formats, forbidden values and allowed role combinations are independently configurable.
- Failure: A syntactically valid forbidden value or illegal role combination is admitted.
- Oracle: Positive: configured lower-snake a_b and an allowed configured role pass. Negative: trailing a_, repeated a__b, bad first/rest characters, a configured forbidden value and a role outside its configured allowed-value set reject. Distinguish a manifest-name profile that permits a_ and a__b from the stricter route/leaf profile. Incomplete: native package name needed by a template is unavailable without being replaced by a guessed selector name. Use different project vocabularies as controls.
- Proxy risk: Hardcoded project words or role values would appear correct for one configuration only.
- Evidence constraints: Use independently constructed finite expectations and actual filesystem/compiler/command observations where claimed; preserve original pointers, actual project/path, separate positive/negative/unavailable status and executed-route limits. Design cases are future acceptance obligations, not results of unperformed implementation.
- Architecture seam: D-002 project name/tuple data and D-006 validation.

### A-013 — Placement: package-relative canonical rendering and exact directory
- Verifies: R-001, D-006/order
- Claim: Package-relative rendering and explicit parent-directory comparison determine canonical placement.
- Failure: A descendant file fills its ancestor direct-directory route or a package-relative path is rendered at repository root.
- Oracle: Positive: independently expected paths cover every configured route tail and optional segment form, including an explicitly configured entry route at the source root. Negative: src/area/deeper/a.dart does not match direct src/area, and traversal coordinates cannot escape package root. Incomplete: unproved root/name blocks only dependent rendering. Compare actual file parent against independently authored expected directories.
- Proxy risk: Invoking the production renderer to generate expected directories would miss identical renderer errors.
- Evidence constraints: Use independently constructed finite expectations and actual filesystem/compiler/command observations where claimed; preserve original pointers, actual project/path, separate positive/negative/unavailable status and executed-route limits. Design cases are future acceptance obligations, not results of unperformed implementation.
- Architecture seam: D-006 finite render/direct-directory membership.

### A-014 — Placement: repeated assignments and rendering collisions
- Verifies: R-003, D-006/policy
- Claim: Duplicate declarations and equal effective rendered addresses are rejected with original pointers.
- Failure: Deduplication hides a repeated claim or optional segments alias two placements.
- Oracle: Positive: two explicit shape variants rendering different directories coexist. Negative: identical placement declared twice rejects; route A with optional component absent and route B with fixed equivalent tail for the same owner/package collide; two declared tuples producing the same directory also reject. Incomplete: only collision checks dependent on unavailable package.name wait for native proof; known static duplicates still fail policy validation.
- Proxy risk: Distinct IDs and tuple values do not establish distinct placements.
- Evidence constraints: Use independently constructed finite expectations and actual filesystem/compiler/command observations where claimed; preserve original pointers, actual project/path, separate positive/negative/unavailable status and executed-route limits. Design cases are future acceptance obligations, not results of unperformed implementation.
- Architecture seam: D-006 duplicate/collision validation.

### A-015 — Placement: exactly one current placement and explicit entry exceptions
- Verifies: R-001, D-007/policy
- Claim: Normal and special file selectors form an explicit partition with exactly one placement per selected current owned file.
- Failure: A facade bypasses matching, overlaps a normal row or fills ordinary occupancy.
- Oracle: Positive: normal direct src/domain/a.dart and configured exact lib/main.dart or lib/{package.name}.dart each resolve once after special subtraction. Negative: zero normal matches, two normal matches or two special rows for one facade fail; a deeper file is not an ancestor direct match. Incomplete: unavailable package name leaves the facade-dependent result unknown without erasing normal independent findings. Shared parents for distinct owners remain valid when owns and leaves partition files.
- Proxy risk: Normal/special priority without exact set subtraction could silently hide an ambiguity.
- Evidence constraints: Use independently constructed finite expectations and actual filesystem/compiler/command observations where claimed; preserve original pointers, actual project/path, separate positive/negative/unavailable status and executed-route limits. Design cases are future acceptance obligations, not results of unperformed implementation.
- Architecture seam: D-006 matching and D-007 explicit partition.

### A-016 — Owner leaves: canonical leaf values
- Verifies: R-003, D-007/policy
- Claim: Leaf formats and forbidden values follow project coordinate rules.
- Failure: An invalid/forbidden leaf becomes an arbitrary subdirectory bypass.
- Oracle: Positive: null leaf or canonical a_b is syntactically admitted under the configured profile. Negative: trailing a_, repeated a__b, other noncanonical or configured-forbidden leaf rejects before observed occupancy. Incomplete: source cancellation cannot turn static invalid leaf data into a valid declaration; dependent inspection does not start for an invalid Plan.
- Proxy risk: A real directory with that spelling is no authority for leaf syntax.
- Evidence constraints: Use independently constructed finite expectations and actual filesystem/compiler/command observations where claimed; preserve original pointers, actual project/path, separate positive/negative/unavailable status and executed-route limits. Design cases are future acceptance obligations, not results of unperformed implementation.
- Architecture seam: D-007 static leaf validation.

### A-017 — Owner leaves: one consistent assignment per owner/coordinate
- Verifies: R-003, D-007/source_of_truth
- Claim: One owner cannot declare inconsistent leaves for the same non-leaf coordinate.
- Failure: One owner claims the same non-leaf coordinate both with null and with a leaf, or with two different leaves.
- Oracle: Positive: one owner has one coherent leaf for each group. Negative: null versus leaf_a or leaf_b versus leaf_a in one group rejects even if files exist below both paths. Incomplete: unreadable sources do not defer this complete static check. Duplicate identical placements are separately rejected by A-014.
- Proxy risk: A set of observed occupied directories cannot replace declaration consistency.
- Evidence constraints: Use independently constructed finite expectations and actual filesystem/compiler/command observations where claimed; preserve original pointers, actual project/path, separate positive/negative/unavailable status and executed-route limits. Design cases are future acceptance obligations, not results of unperformed implementation.
- Architecture seam: D-007 group key excludes leaf.

### A-018 — Owner leaves: singular-owner null or structural exception
- Verifies: R-003, D-007/policy
- Claim: Single-owner groups admit no leaf or a configured exact structural exception.
- Failure: A gratuitous singular-owner subdirectory is accepted because it is occupied.
- Oracle: Positive: singular group with null or declared leaf_a exception passes. Negative: singular group with undeclared leaf_b leaf fails. Incomplete: lack of source data cannot hide a static singular-leaf violation, while runtime occupancy remains independently unknown.
- Proxy risk: A structural exception's static use is unrelated to source occupancy.
- Evidence constraints: Use independently constructed finite expectations and actual filesystem/compiler/command observations where claimed; preserve original pointers, actual project/path, separate positive/negative/unavailable status and executed-route limits. Design cases are future acceptance obligations, not results of unperformed implementation.
- Architecture seam: D-007 singular-owner rule.

### A-019 — Owner leaves: shared-parent partition
- Verifies: R-004, D-007/policy
- Claim: Shared groups require distinct nonempty owner leaves without forcing one owner per package.
- Failure: Two owners share a null/reused leaf or package ownership replaces the partition.
- Oracle: Positive: A/leaf_b and B/leaf_a in one parent group pass and their files each resolve through the unique owns owner. Negative: A/null+B/leaf_a or A/leaf_a+B/leaf_a reject. Incomplete: actual file membership/occupancy may be unknown independently of this complete declaration check.
- Proxy risk: Different owner IDs do not establish disjoint leaf paths.
- Evidence constraints: Use independently constructed finite expectations and actual filesystem/compiler/command observations where claimed; preserve original pointers, actual project/path, separate positive/negative/unavailable status and executed-route limits. Design cases are future acceptance obligations, not results of unperformed implementation.
- Architecture seam: D-007 shared group cardinality and D-005 many-owner membership.

### A-020 — Owner leaves: unused static structural exceptions
- Verifies: R-003, D-007/source_of_truth
- Claim: Static exception usage is determined from consistent singular-owner declarations, independently of current occupancy.
- Failure: A shared group or empty exception registry marks every exception used.
- Oracle: Positive: a consistent singular group declaring leaf_a consumes its exact configured exception even if runtime occupancy later fails. Negative: leaf_a configured but present only in shared groups, conflicting claims or no declarations is unused. Incomplete: source cancellation does not change this static result; no filesystem completeness gate is needed for declaration usage.
- Proxy risk: Static exception usage is distinct from current occupancy and cannot be inferred from it.
- Evidence constraints: Use independently constructed finite expectations and actual filesystem/compiler/command observations where claimed; preserve original pointers, actual project/path, separate positive/negative/unavailable status and executed-route limits. Design cases are future acceptance obligations, not results of unperformed implementation.
- Architecture seam: D-007 static usage distinct from runtime exemptions.

### A-021 — Structural occupancy: every selected node
- Verifies: R-001, D-008/policy
- Claim: Every selected node has an actual uniquely owned current source witness.
- Failure: An empty node passes because its directory, manifest or another owner's file exists.
- Oracle: Positive: selected A node has one current A source. Negative: complete empty A node, data-only directory or B-only root fails. Incomplete: unreadable selected A region or whole-root scope gap cannot establish empty. Other already occupied nodes keep their positives.
- Proxy risk: Directory existence is not structural occupancy.
- Evidence constraints: Use independently constructed finite expectations and actual filesystem/compiler/command observations where claimed; preserve original pointers, actual project/path, separate positive/negative/unavailable status and executed-route limits. Design cases are future acceptance obligations, not results of unperformed implementation.
- Architecture seam: D-008 node obligations.

### A-022 — Structural occupancy: every ORIGINAL path declaration
- Verifies: R-009, D-002/source_of_truth, D-002/state_data, D-008/source_of_truth
- Claim: Every original owns occurrence retains its own occupancy obligation after ownership normalization.
- Failure: owns [a/, a/b/] minimizes to a/ and loses the empty b obligation.
- Oracle: Positive: independent current files at a/x.dart and a/b/y.dart fill both original declarations. Negative: only a/x.dart fills the node and a/ but must fail a/b/ at its original pointer; duplicate a/b/ source declarations each retain their own obligation and failure pointer. Incomplete: unreadable a/b leaves only that absence unknown. Query ownership remains the same minimized union in every case.
- Proxy risk: Testing only returned node.owns would repeat the information loss.
- Evidence constraints: Use independently constructed finite expectations and actual filesystem/compiler/command observations where claimed; preserve original pointers, actual project/path, separate positive/negative/unavailable status and executed-route limits. Design cases are future acceptance obligations, not results of unperformed implementation.
- Architecture seam: D-002 original provenance and D-008 separate declaration occupancy.

### A-023 — Structural occupancy: every concrete canonical placement
- Verifies: R-009, D-008/order
- Claim: Every selected placement has an actual source that resolves to that exact placement.
- Failure: A special facade, descendant under direct mode or another placement's file fills the empty slot.
- Oracle: Positive: every selected concrete placement has its own uniquely matched current file. Negative: one of two placements empty fails independently of occupied node/path obligations; only facade or deeper file does not fill it. Incomplete: unavailable membership or competing placement prevents claimed uniqueness/emptiness.
- Proxy risk: An aggregate owner/file count is not per-placement occupancy.
- Evidence constraints: Use independently constructed finite expectations and actual filesystem/compiler/command observations where claimed; preserve original pointers, actual project/path, separate positive/negative/unavailable status and executed-route limits. Design cases are future acceptance obligations, not results of unperformed implementation.
- Architecture seam: D-008 placement obligation after D-006 matching.

### A-024 — Configurable forbidden-path predicates
- Verifies: R-011, D-002/recognition, D-009/recognition
- Claim: Configured owner/path predicates support finite immediate-prefix and nested-basename rules with exact exemptions.
- Failure: A configured immediate token rule is evaluated as a recursive token rule, a nested basename rule is missed, or the configured owner filter is ignored.
- Oracle: Configure container P, immediate tokens blocked and denied, a basename token blocked, suffix .dart and explicit exact exemptions. Positive: P/other/blocked/plain.dart remains allowed by the immediate-token rule; exact exemptions and files outside the selected owner/path domain remain allowed. Negative: P/blocked/plain.dart, P/denied/plain.dart, P/blocked_plain.dart and P/other/name_blocked.dart match their configured rules unless exactly exempt. Incomplete: unfinished selected traversal prevents a clean-domain claim while observed prohibited paths retain their violations. Repeat using different project-defined tokens, suffixes and comparison modes; no operation name is an engine constant.
- Proxy risk: Basename-only matching and recursive directory-token matching have different meanings from the configured immediate-prefix rule.
- Evidence constraints: Use independently constructed finite expectations and actual filesystem/compiler/command observations where claimed; preserve original pointers, actual project/path, separate positive/negative/unavailable status and executed-route limits. Design cases are future acceptance obligations, not results of unperformed implementation.
- Architecture seam: D-009 finite path branches and D-002 project selectors.

### A-025 — Retired paths: sources and MAINs, independent of owner
- Verifies: R-011, D-009/policy
- Claim: Forbidden observed path rules apply to current sources and discovered or selected MAINs independently of ownership.
- Failure: Unowned retired code or a retired manifest escapes because owner attribution stops first.
- Oracle: Positive: configured replacement package path is allowed by this retired-prefix rule. Negative: current src/retired/a.dart and a selected MAIN under the configured retired prefix violate even if unowned; merely similar retired_extra path is a negative control. Incomplete: unreadable unvisited retired subtree cannot be declared empty; an observed violation survives independent compiler failure.
- Proxy risk: Only forbidding imports to a retired location misses current sources and manifests.
- Evidence constraints: Use independently constructed finite expectations and actual filesystem/compiler/command observations where claimed; preserve original pointers, actual project/path, separate positive/negative/unavailable status and executed-route limits. Design cases are future acceptance obligations, not results of unperformed implementation.
- Architecture seam: D-009 retired prefix with owner-independent evaluation.

### A-026 — Conditional exact facade presence
- Verifies: R-001, D-009/policy
- Claim: If an owner has current source in the selected domain, its configured exact facade is present in that current corpus.
- Failure: Any facade name or a role declaration satisfies the condition, or an empty planned owner is forced to materialize.
- Oracle: Positive: current source owned by the selected module plus its exact configured facade in C passes; complete empty owner makes this obligation inapplicable. Negative: current owner source with confirmed absent facade fails. Incomplete: unfinished source selection leaves activation unknown, and a scope-hidden or unreadable facade does not prove presence/absence. The facade-presence-only profile adds no AST/export or exact-public requirement; those are separate opt-in checks.
- Proxy risk: Plan.public and native exists alone do not prove the requirement that the facade belongs to the observed corpus.
- Evidence constraints: Use independently constructed finite expectations and actual filesystem/compiler/command observations where claimed; preserve original pointers, actual project/path, separate positive/negative/unavailable status and executed-route limits. Design cases are future acceptance obligations, not results of unperformed implementation.
- Architecture seam: D-009 has-current-owned-source and exact current presence.

### A-027 — Current-file physical, corpus, owner and placement checks
- Verifies: R-010, D-001/compatibility
- Claim: Realized current-file validation checks physical input, corpus membership, unique ownership and placement while owner remains lexical.
- Failure: A physically absent/non-source/unowned/ambiguously placed current file is treated as a valid realized source because the policy query returns an owner.
- Oracle: Positive: a real no-link current file in C, uniquely owned and placed, passes realized predicates. Negative: current unowned or illegally placed file fails its corresponding check; explicit realized required-file absence/nonregular input fails without changing lexical owner. Negative also: a confirmed forbidden source link is rejected by the realized kind rule. Incomplete: its unvisited target or unfinished corpus cannot supply observed membership. Verify that owner PATH for the same future path still performs no source stat and returns its lexical result.
- Proxy risk: Adding source I/O to owner would violate its existing lexical-query contract.
- Evidence constraints: Use independently constructed finite expectations and actual filesystem/compiler/command observations where claimed; preserve original pointers, actual project/path, separate positive/negative/unavailable status and executed-route limits. Design cases are future acceptance obligations, not results of unperformed implementation.
- Architecture seam: D-001 query boundary plus D-003 C, D-005 owner and D-006 placement.

### A-028 — Every selected placement directory is occupied
- Verifies: R-010, D-008/policy
- Claim: Realized node validation checks every selected placement directory while node remains a planned catalogue.
- Failure: A node's first occupied placement is used to certify all emitted placements.
- Oracle: Positive: node with several direct placements has a distinct qualifying witness for each. Negative: one empty placement fails even when the node has many files elsewhere. Incomplete: failed selected root prevents empty proof. Existing Archway node remains a complete planned catalogue without source I/O, including unknown-ID behavior.
- Proxy risk: A populated node catalogue or expected total is not occupied-directory evidence.
- Evidence constraints: Use independently constructed finite expectations and actual filesystem/compiler/command observations where claimed; preserve original pointers, actual project/path, separate positive/negative/unavailable status and executed-route limits. Design cases are future acceptance obligations, not results of unperformed implementation.
- Architecture seam: D-008 exact placement occupancy with D-001 query compatibility.

### A-029 — Complete configured coverage and fixture quarantine
- Verifies: R-001, R-011, D-012/negative_proof_fixture, D-012/order
- Claim: Every declared structural family has a complete configurable positive and negative route, with failures and unavailable proof kept distinct.
- Failure: A structural family is claimed covered solely by unavailable output, or fixture-specific values enter production defaults.
- Oracle: Construct an independent complete configured project with explicit registry/search bounds, source scope for all selected real source roots, exclusions, every route field alternative/tail, leaf data, forbidden-path predicates and a conditional facade obligation. Positive: complete independent expected structure passes. Use the existing exact-file and directory-prefix owns grammar; do not infer support for arbitrary ownership globs. Negative: mutate each structural failure family independently and require its exact attributed finding. Incomplete: inject a real traversal/read/cancellation gap and require unavailable proof plus surviving independent negative; this does not count as that family's positive/negative acceptance. Keep invalid fixtures and fault seams quarantined; additional AST/import/export-surface policies remain out of scope.
- Proxy risk: A green finite policy fixture certifies neither actual discovery nor the complete source corpus.
- Evidence constraints: Use independently constructed finite expectations and actual filesystem/compiler/command observations where claimed; preserve original pointers, actual project/path, separate positive/negative/unavailable status and executed-route limits. Design cases are future acceptance obligations, not results of unperformed implementation.
- Architecture seam: D-012 end-to-end requirements coverage with D-003 through D-009.

### A-030 — Required exact files, public entries and exact path exemptions
- Verifies: R-001, D-009/policy, D-007/policy
- Claim: Generic required file/public obligations and exact path subtraction are observed independently of the configured facade-presence check.
- Failure: A directory or another owner's file supplies an exact public entry, or a broad implicit exception waives paths beyond its exact configured set.
- Oracle: Positive: regular exact entry has configured owner and exact existing public membership; an exactly exempt prohibited candidate is waived. Negative: confirmed absence/wrong kind/foreign owner/nonpublic entry fails the corresponding selected assertion; a similarly named path outside the exact exemption set remains prohibited. Unused static leaf exceptions are independently checked by A-020; no runtime usage obligation is introduced. Incomplete: unavailable exact route or unfinished source enumeration cannot establish required absence or a clean source domain. A facade-only file does not satisfy unrelated placement occupancy.
- Proxy risk: Existence, public policy and actual source presence are three separate assertions.
- Evidence constraints: Use independently constructed finite expectations and actual filesystem/compiler/command observations where claimed; preserve original pointers, actual project/path, separate positive/negative/unavailable status and executed-route limits. Design cases are future acceptance obligations, not results of unperformed implementation.
- Architecture seam: D-009 required files and D-007 exact path subtraction.

### A-031 — Observation completeness, conflicts, cancellation and independent replay
- Verifies: R-008, R-016, D-010/state_data, D-010/temporal, D-010/owner, D-004/state_data
- Claim: Every demanded fact has actual coverage and ledger dependencies; freshness and algorithm completeness are independently challenged.
- Failure: An omitted directory or conflicting non-project observation is called complete, replay reuses cached rows or cancellation erases a known violation.
- Oracle: Positive: stable tree yields all expected facts and each original native route/hop is independently reobserved. Negative: independent completeness fixtures detect omitted extra MAIN, source, original owns obligation, wrong owner/placement or fabricated coverage; mutation of original directory, absent facade, MAIN or alias produces incomplete/changed-input while retaining an unrelated known violation. Negative also: confirmed configured forbidden-link kind is reported independently of its unvisited target. Incomplete: delivered cancellation/read failure, unknown descendants, cross-project or discovery-only conflict blocks affected claims; every remaining original replay still occurs after an earlier error. Test a discovery-only raw conflict with no project ID.
- Proxy risk: A perfect replay of an incomplete ledger cannot prove omitted-input completeness; fixture expectations must not use production traversal/matchers.
- Evidence constraints: Use independently constructed finite expectations and actual filesystem/compiler/command observations where claimed; preserve original pointers, actual project/path, separate positive/negative/unavailable status and executed-route limits. Design cases are future acceptance obligations, not results of unperformed implementation.
- Architecture seam: D-010 observation/coverage owner and D-012 independent completeness oracle; E-006, E-007, E-023, E-024.

### A-032 — Compatibility, owners and immutable policy state
- Verifies: R-002, R-006, R-007, R-013, R-014, D-001/owner, D-001/compatibility, D-001/dependency, D-002/state_data
- Claim: Old policies retain planned behavior and pure query acquisition boundaries; new structural values cannot mutate ownership or compiler admissions.
- Failure: Opt-in facts leak into legacy permissions/query results or mutable policy containers alter published predicates.
- Oracle: Positive: absent/empty structure preserves exact legacy query/check projections and acquisition roles; present structure changes only demanded checks. Negative: caller mutation cannot alter Plan/provenance and discovered packages cannot create allows, public entries or context candidates. Incomplete: missing SDK can leave native structural findings usable while full check stays incomplete. Verify real captured CLI JSON2 streams/exit precedence and separate standalone/installed routes before their claims; no such runs are claimed here.
- Proxy risk: A schema-only pass does not prove no source I/O, immutable ownership or command transport.
- Evidence constraints: Use independently constructed finite expectations and actual filesystem/compiler/command observations where claimed; preserve original pointers, actual project/path, separate positive/negative/unavailable status and executed-route limits. Design cases are future acceptance obligations, not results of unperformed implementation.
- Architecture seam: D-001 owners and JSON compatibility with D-002 immutable generation and D-011 fact boundary.

### A-033 — Bounded repeated work and state lifetime
- Verifies: R-016, D-003/state_data, D-004/state_data
- Claim: One streaming traversal serves both domains and all B rules, C is reused, and selected native MAIN roles share a project-local transaction.
- Failure: Each rule rescans/reparses, a cross-project cache drops route proof, or raw inventories/YAML persist beyond their required lifetime.
- Oracle: Positive: temporary observation/semantic-decode instrumentation distinguishes one streaming traversal/admission inventory per shared logical directory, with independently qualified source/discovery/pending-prefix purposes and separately accounted native child/absence proof, each project/logical MAIN decode and mandatory independent replay. Compare one versus many B obligations over the same boundaries: no additional source reads or traversal visits and no extra MAIN decode for added roles. Compare overlapping and disjoint bounds, several scopes sharing the same root/packages prefixes, discovery-only exclusions with source inclusion, source-only exclusions with discovery inclusion, exact-file source scope inside a broad discovery root, and failure/cancellation localized independently in each purpose. Require no separate prefix-inventory pass for directories already served by the current visit, while actual child endpoint/absence and source:path proof remains acquired and replayed. Negative: a version that rescans per rule, repeats role decode or suppresses actual alias reads is detected. Incomplete: failed/cancelled work must report attempted/completed observations honestly, never fabricate a count target. Inspect lifetime release of raw entries per visit and bytes/YAML before yields; compact facts and original ledgers retain their documented distinct lifetimes.
- Proxy risk: This bounds shared corpus traversal/admission inventory and semantic decode work only; native child/absence/provider/SDK operations, each actual alias/target read and every emitted replay remain separately accounted, never hidden by a universal I/O count.
- Evidence constraints: Use independently constructed finite expectations and actual filesystem/compiler/command observations where claimed; preserve original pointers, actual project/path, separate positive/negative/unavailable status and executed-route limits. Design cases are future acceptance obligations, not results of unperformed implementation.
- Architecture seam: D-003 selected streaming local admission and D-004 shared native transaction; E-005, E-006, E-021, E-022.

### A-034 — Durable authority: docs/spec/requirements.md
- Verifies: I-001
- Claim: The product authority describes exactly the new optional behavior and preserves future-file and source-scope boundaries.
- Failure: The future durable owner contradicts the selected architecture or retains a second conflicting norm.
- Oracle: Positive: independently review the final target against its requiring decisions and direct observed policy/inspection outcomes. Negative: remove or weaken a required semantic transition and require a mismatch at that exact authority; for the schema use actual old/new valid/invalid policies, and for the receipt compare actual final bytes/inventory. Incomplete: unavailable target/evidence cannot certify the transition; hashes or prose parity never replace behavior acceptance.
- Proxy risk: Document existence and a copied inventory are proxies for semantic agreement.
- Evidence constraints: Use independently constructed finite expectations and actual filesystem/compiler/command observations where claimed; preserve original pointers, actual project/path, separate positive/negative/unavailable status and executed-route limits. Design cases are future acceptance obligations, not results of unperformed implementation.
- Architecture seam: I-001 exact target docs/spec/requirements.md; transition follows D-001 through D-012 as specified in that I record.

### A-035 — Durable authority: docs/spec/architecture.md
- Verifies: I-002
- Claim: The durable architecture describes the selected owners, concrete native boundary, factual lifetime and bounded repeated directory work.
- Failure: The future durable owner contradicts the selected architecture or retains a second conflicting norm.
- Oracle: Positive: independently review the final target against its requiring decisions and direct observed policy/inspection outcomes. Negative: remove or weaken a required semantic transition and require a mismatch at that exact authority; for the schema use actual old/new valid/invalid policies, and for the receipt compare actual final bytes/inventory. Incomplete: unavailable target/evidence cannot certify the transition; hashes or prose parity never replace behavior acceptance.
- Proxy risk: Document existence and a copied inventory are proxies for semantic agreement.
- Evidence constraints: Use independently constructed finite expectations and actual filesystem/compiler/command observations where claimed; preserve original pointers, actual project/path, separate positive/negative/unavailable status and executed-route limits. Design cases are future acceptance obligations, not results of unperformed implementation.
- Architecture seam: I-002 exact target docs/spec/architecture.md; transition follows D-001 through D-012 as specified in that I record.

### A-036 — Durable authority: contracts/json/decision.md
- Verifies: I-003
- Claim: Normative structure semantics preserve per-configured predicates, pointers, precedence and unchanged JSON2 projection.
- Failure: The future durable owner contradicts the selected architecture or retains a second conflicting norm.
- Oracle: Positive: independently review the final target against its requiring decisions and direct observed policy/inspection outcomes. Negative: remove or weaken a required semantic transition and require a mismatch at that exact authority; for the schema use actual old/new valid/invalid policies, and for the receipt compare actual final bytes/inventory. Incomplete: unavailable target/evidence cannot certify the transition; hashes or prose parity never replace behavior acceptance.
- Proxy risk: Document existence and a copied inventory are proxies for semantic agreement.
- Evidence constraints: Use independently constructed finite expectations and actual filesystem/compiler/command observations where claimed; preserve original pointers, actual project/path, separate positive/negative/unavailable status and executed-route limits. Design cases are future acceptance obligations, not results of unperformed implementation.
- Architecture seam: I-003 exact target contracts/json/decision.md; transition follows D-001 through D-012 as specified in that I record.

### A-037 — Durable authority: contracts/json/policy.schema.json
- Verifies: I-004
- Claim: Both dialects accept only the bounded optional configuration while admitting all existing valid policy shapes.
- Failure: The future durable owner contradicts the selected architecture or retains a second conflicting norm.
- Oracle: Positive: independently review the final target against its requiring decisions and direct observed policy/inspection outcomes. Negative: remove or weaken a required semantic transition and require a mismatch at that exact authority; for the schema use actual old/new valid/invalid policies, and for the receipt compare actual final bytes/inventory. Incomplete: unavailable target/evidence cannot certify the transition; hashes or prose parity never replace behavior acceptance.
- Proxy risk: Document existence and a copied inventory are proxies for semantic agreement.
- Evidence constraints: Use independently constructed finite expectations and actual filesystem/compiler/command observations where claimed; preserve original pointers, actual project/path, separate positive/negative/unavailable status and executed-route limits. Design cases are future acceptance obligations, not results of unperformed implementation.
- Architecture seam: I-004 exact target contracts/json/policy.schema.json; transition follows D-001 through D-012 as specified in that I record.

### A-038 — Durable authority: docs/spec/acceptance.md
- Verifies: I-005
- Claim: Acceptance carries independent behavior for every rule family and completeness/freshness oracles with evidence-class limits.
- Failure: The future durable owner contradicts the selected architecture or retains a second conflicting norm.
- Oracle: Positive: independently review the final target against its requiring decisions and direct observed policy/inspection outcomes. Negative: remove or weaken a required semantic transition and require a mismatch at that exact authority; for the schema use actual old/new valid/invalid policies, and for the receipt compare actual final bytes/inventory. Incomplete: unavailable target/evidence cannot certify the transition; hashes or prose parity never replace behavior acceptance.
- Proxy risk: Document existence and a copied inventory are proxies for semantic agreement.
- Evidence constraints: Use independently constructed finite expectations and actual filesystem/compiler/command observations where claimed; preserve original pointers, actual project/path, separate positive/negative/unavailable status and executed-route limits. Design cases are future acceptance obligations, not results of unperformed implementation.
- Architecture seam: I-005 exact target docs/spec/acceptance.md; transition follows D-001 through D-012 as specified in that I record.

### A-039 — Durable authority: docs/implementation/filesystem-io.md
- Verifies: I-006
- Claim: Filesystem authority preserves kind/alias/absence and every-original-route replay boundaries for new discovery demands.
- Failure: The future durable owner contradicts the selected architecture or retains a second conflicting norm.
- Oracle: Positive: independently review the final target against its requiring decisions and direct observed policy/inspection outcomes. Negative: remove or weaken a required semantic transition and require a mismatch at that exact authority; for the schema use actual old/new valid/invalid policies, and for the receipt compare actual final bytes/inventory. Incomplete: unavailable target/evidence cannot certify the transition; hashes or prose parity never replace behavior acceptance.
- Proxy risk: Document existence and a copied inventory are proxies for semantic agreement.
- Evidence constraints: Use independently constructed finite expectations and actual filesystem/compiler/command observations where claimed; preserve original pointers, actual project/path, separate positive/negative/unavailable status and executed-route limits. Design cases are future acceptance obligations, not results of unperformed implementation.
- Architecture seam: I-006 exact target docs/implementation/filesystem-io.md; transition follows D-001 through D-012 as specified in that I record.

### A-040 — Durable authority: contracts/manifest.json
- Verifies: I-007
- Claim: The contract receipt matches final authoritative bundle bytes and inventory without claiming behavioral acceptance.
- Failure: The future durable owner contradicts the selected architecture or retains a second conflicting norm.
- Oracle: Positive: independently review the final target against its requiring decisions and direct observed policy/inspection outcomes. Negative: remove or weaken a required semantic transition and require a mismatch at that exact authority; for the schema use actual old/new valid/invalid policies, and for the receipt compare actual final bytes/inventory. Incomplete: unavailable target/evidence cannot certify the transition; hashes or prose parity never replace behavior acceptance.
- Proxy risk: Document existence and a copied inventory are proxies for semantic agreement.
- Evidence constraints: Use independently constructed finite expectations and actual filesystem/compiler/command observations where claimed; preserve original pointers, actual project/path, separate positive/negative/unavailable status and executed-route limits. Design cases are future acceptance obligations, not results of unperformed implementation.
- Architecture seam: I-007 exact target contracts/manifest.json; transition follows D-001 through D-012 as specified in that I record.

### A-041 — A/C handoff, language seam and whole outcome
- Verifies: R-001, R-012, R-015, R-016, D-011/dependency, D-011/compatibility, D-011/order, D-012/order
- Claim: The architecture can feed future A/C without conflating packages, ownership and compiler contexts or leaving B architecture for implementation to invent.
- Failure: A consumer rewalks packages, assumes Pub/Dart internals in common predicates, invents an owner or begins dependent implementation before A/B reconciliation.
- Oracle: Positive: independently consume pure example facts for one package with two owners and separate compiler candidates; derive package-relative placements/occupancy and existing diagnostic projections without native or analyzer APIs. Negative: backward/self-referential selector axes fail loadPlan before acquisition, has-source cannot read required-file/occupancy results, and a contradictory A selector/condition/diagnostic proposal triggers H-001 rather than silent divergence; native YAML/section/handle requirements in a common consumer violate the boundary. Incomplete: unavailable native facts remain explicitly qualified and cannot grant roles or contexts. Mentally author the implementation contract preserving each stage, impact and assurance without selecting new architecture; TypeScript host acceptance remains separate future work.
- Proxy risk: This is a design consumption check, not present agreement with an absent A design or proof of TypeScript support.
- Evidence constraints: Use independently constructed finite expectations and actual filesystem/compiler/command observations where claimed; preserve original pointers, actual project/path, separate positive/negative/unavailable status and executed-route limits. Design cases are future acceptance obligations, not results of unperformed implementation.
- Architecture seam: D-011 proposed shared contract, D-012 dependency order and H-001 reconciliation gate.

### A-042 — Executable/guide transition: Plan executable configuration and predicates
- Verifies: I-008
- Claim: The Plan executable owner validates and freezes the new policy while preserving existing ownership and required semantics.
- Failure: The named authority remains unchanged, duplicates policy/facts elsewhere or violates its requiring decisions despite documentation/schema changes.
- Oracle: Positive/negative: Use real loadPlan and returned predicates with valid/invalid segment grammar, original a/ plus a/b/ provenance, immutable caller mutation and main-union versus exact-section presence. Reject implementations that omit an original obligation or admit a__b as a route coordinate. Incomplete: genuine native/cancellation/coverage failures preserve independent negatives and cannot certify the transition. Required evidence is observed boundary behavior; a source diff or helper-call assertion alone cannot establish it.
- Proxy risk: A listed file or passing parity receipt does not prove the executable or native behavior claimed.
- Evidence constraints: Observe the owning loadPlan/Inspection/native/CLI boundary on real configured inputs with independent expected results; retain exact pointers and source/path/project attribution and separate unexecuted routes. New internal library shape is not an oracle.
- Architecture seam: I-008 exact current owner surfaces: lib/src/plan/policy_definition.dart; lib/src/plan/policy_schema.dart; lib/src/plan/policy_loader.dart; lib/src/plan/plan.dart.

### A-043 — Executable/guide transition: Streaming corpus and pure factual values
- Verifies: I-009
- Claim: The existing traversal emits complete qualified source/discovery facts with one actual traversal visit per logical route and separate compiler membership.
- Failure: The named authority remains unchanged, duplicates policy/facts elsewhere or violates its requiring decisions despite documentation/schema changes.
- Oracle: Positive/negative: Use an independent real tree with overlapping/disjoint bounds, opposing domain exclusions, exact-file scope inside discovery, generated files, invalid sibling kinds and delivered cancellation. Reject omitted extra packages, leaked C files or fabricated complete prefixes. Incomplete: genuine native/cancellation/coverage failures preserve independent negatives and cannot certify the transition. Required evidence is observed boundary behavior; a source diff or helper-call assertion alone cannot establish it.
- Proxy risk: A listed file or passing parity receipt does not prove the executable or native behavior claimed.
- Evidence constraints: Observe the owning loadPlan/Inspection/native/CLI boundary on real configured inputs with independent expected results; retain exact pointers and source/path/project attribution and separate unexecuted routes. New internal library shape is not an oracle.
- Architecture seam: I-009 exact current owner surfaces: lib/src/inspection/corpus.dart; lib/src/inspection/project_evidence.dart.

### A-044 — Executable/guide transition: Concrete native MAIN acquisition
- Verifies: I-010
- Claim: The native executable owner acquires all actual demanded MAIN facets in its existing pre-SDK transaction without extra role decodes or lost route proof.
- Failure: The named authority remains unchanged, duplicates policy/facts elsewhere or violates its requiring decisions despite documentation/schema changes.
- Oracle: Positive/negative: Use actual MAINs with dependencies-only, dev-only and main-overrides-only presence, a companion-only control, discovered-only and registered-only demands, aliases, invalid YAML and SDK failure. Verify actual per-project logical decode and independent route/replay observations rather than counts alone. Incomplete: genuine native/cancellation/coverage failures preserve independent negatives and cannot certify the transition. Required evidence is observed boundary behavior; a source diff or helper-call assertion alone cannot establish it.
- Proxy risk: A listed file or passing parity receipt does not prove the executable or native behavior claimed.
- Evidence constraints: Observe the owning loadPlan/Inspection/native/CLI boundary on real configured inputs with independent expected results; retain exact pointers and source/path/project attribution and separate unexecuted routes. New internal library shape is not an oracle.
- Architecture seam: I-010 exact current owner surfaces: lib/src/inspection/dart_adapter.dart; lib/src/inspection/dart_declarations.dart.

### A-045 — Executable/guide transition: Observation and refusal executable authority
- Verifies: I-011
- Claim: The observation owner independently detects refusal-kind/route changes and raw conflicts without fabricated content or a second ledger.
- Failure: The named authority remains unchanged, duplicates policy/facts elsewhere or violates its requiring decisions despite documentation/schema changes.
- Oracle: Positive/negative: Use actual configured forbidden links, absence/parent inventories, discovery-only raw conflicts and late kind replacement, plus unchanged existing alias/old-hop cases. A known forbidden kind must be negative while hidden descendants remain unavailable; replays must be fresh after an earlier failed row. Incomplete: genuine native/cancellation/coverage failures preserve independent negatives and cannot certify the transition. Required evidence is observed boundary behavior; a source diff or helper-call assertion alone cannot establish it.
- Proxy risk: A listed file or passing parity receipt does not prove the executable or native behavior claimed.
- Evidence constraints: Observe the owning loadPlan/Inspection/native/CLI boundary on real configured inputs with independent expected results; retain exact pointers and source/path/project attribution and separate unexecuted routes. New internal library shape is not an oracle.
- Architecture seam: I-011 exact current owner surfaces: lib/src/inspection/input_observation.dart; lib/src/inspection/observations.dart.

### A-046 — Executable/guide transition: Terminal structural assessment and report integration
- Verifies: I-012
- Claim: The terminal executable owner evaluates every selected structural obligation and projects trustworthy existing Report results without source I/O or compiler reassignment.
- Failure: The named authority remains unchanged, duplicates policy/facts elsewhere or violates its requiring decisions despite documentation/schema changes.
- Oracle: Positive/negative: Use complete and failing configured package trees through Inspection.check and captured CLI: distinguish all three occupancy dimensions, exact placement, mixed known negatives/unknowns and unchanged counts/JSON2/query behavior; challenge omitted/wrong attribution and scope/context leakage. Incomplete: genuine native/cancellation/coverage failures preserve independent negatives and cannot certify the transition. Required evidence is observed boundary behavior; a source diff or helper-call assertion alone cannot establish it.
- Proxy risk: A listed file or passing parity receipt does not prove the executable or native behavior claimed.
- Evidence constraints: Observe the owning loadPlan/Inspection/native/CLI boundary on real configured inputs with independent expected results; retain exact pointers and source/path/project attribution and separate unexecuted routes. New internal library shape is not an oracle.
- Architecture seam: I-012 exact current owner surfaces: lib/src/inspection/assessment.dart; lib/src/inspection/inspection.dart.

### A-047 — Executable/guide transition: Concrete Dart acquisition documentation
- Verifies: I-013
- Claim: The concrete native guide describes opt-in discovery demands and exact main-only aggregate presence without broadening compiler or declaration permissions.
- Failure: The named authority remains unchanged, duplicates policy/facts elsewhere or violates its requiring decisions despite documentation/schema changes.
- Oracle: Independently compare the updated native guide with actual pre-SDK observations and aggregate/section/companion controls from A-010, and check absence of discovery work with no opt-in rules. A retained only-active-bindings statement or companion-as-main claim is a negative. Unexecuted native routes remain unverified.
- Proxy risk: A listed file or passing parity receipt does not prove the executable or native behavior claimed.
- Evidence constraints: Observe the owning loadPlan/Inspection/native/CLI boundary on real configured inputs with independent expected results; retain exact pointers and source/path/project attribution and separate unexecuted routes. New internal library shape is not an oracle.
- Architecture seam: I-013 exact current owner surfaces: docs/implementation/dart-check.md.

## Stop Conditions

### H-001 — A/B contract disagreement
- Trigger: A's later accepted selector, condition or diagnostic contract disagrees with the proposed D-002/D-011 semantics, or a consumer requires a new material fact/permission.
- Invalidates: D-002, D-005, D-011, A-041, I-003, I-004
- Resolution requires: Reconcile the common contract with the lead before dependent implementation, retain distinct ownership/package/compiler meanings, and reopen only the affected architecture branch; do not claim present A agreement.

### H-002 — Unrepresentable structural-check semantics
- Trigger: A configured structural predicate or newly found required route/exception cannot be represented losslessly by the finite configuration and actual fact boundary, or a negative is replaced solely by unsupported/incomplete.
- Invalidates: D-002, D-006, D-009, D-012, A-029
- Resolution requires: Return the exact unclosed structural predicate and counterexample to the lead before accepting the affected design; resolve the bounded mechanism without hardcoding project-specific policy or silently narrowing scope.

### H-003 — Material recurring traversal or retention cost
- Trigger: Actual workload shows streaming dual-domain dispatch or compact fact retention materially dominates a check, or its independent pruning cannot preserve source admission without a new architecture boundary.
- Invalidates: D-003, A-033
- Resolution requires: Recompare complete streaming and separate-domain acquisition alternatives with actual workload and lifetime evidence; preserve independent source scope, every actual route and final replay instead of adding an unproved cache.

### H-004 — Native evidence or future-language boundary changes
- Trigger: Package/source identity cannot be admitted through the current SDK working-copy model, a native read/alias lacks independent replay, or a new language requires a different native identity/source-root/completeness meaning.
- Invalidates: D-004, D-010, D-011, A-006, A-031, A-041, I-006
- Resolution requires: Stop dependent claims, retain independent known findings, establish the concrete host/codec evidence and decide any compatibility changes before extending the common facts. Do not infer origin/context from directory names or introduce a speculative adapter runtime.

## Contract Interface

- Profile: `BEHAVIOR_CHANGE`
- Obligations: `SOURCE_OF_TRUTH_SINGULARITY`, `TEMPORAL_SURFACE_CLOSURE`, `NEGATIVE_PROOF_AND_FIXTURE_QUARANTINE`, `WORK_BUDGET_CLOSURE`
- ADR Impact: none
- Sources: S-001, S-002, S-003, S-004, S-005, S-006, S-007, S-008, S-009, S-010, S-011, S-012, S-013, S-014, S-015, S-016, S-017, S-018, S-019, S-020, S-021, S-040
- Requirements: R-001, R-002, R-003, R-004, R-005, R-006, R-007, R-008, R-009, R-010, R-011, R-012, R-013, R-014, R-015, R-016
- Commitments: D-001, D-002, D-003, D-004, D-005, D-006, D-007, D-008, D-009, D-010, D-011, D-012
- Assurance: A-001, A-002, A-003, A-004, A-005, A-006, A-007, A-008, A-009, A-010, A-011, A-012, A-013, A-014, A-015, A-016, A-017, A-018, A-019, A-020, A-021, A-022, A-023, A-024, A-025, A-026, A-027, A-028, A-029, A-030, A-031, A-032, A-033, A-034, A-035, A-036, A-037, A-038, A-039, A-040, A-041, A-042, A-043, A-044, A-045, A-046, A-047
- Impacts: I-001, I-002, I-003, I-004, I-005, I-006, I-007, I-008, I-009, I-010, I-011, I-012, I-013
- Stops: H-001, H-002, H-003, H-004

## Diagrams

### DG-001 — Fact flow and the two different memberships
- Type: `data_flow`
- Question: How do discovery, placement and occupancy share facts without assigning compiler contexts or expanding the source corpus?
- Supports: D-001, D-003, D-004, D-005, D-006, D-008, D-010, D-011

```mermaid
flowchart TD
    P[Plan: policy and original declaration provenance] --> V[One streaming visit with local boundary admission]
    V --> C[Ordinary source mask: C and prefix completion]
    V --> B[Discovery mask: bounded metadata and completion]
    B --> N[Concrete native MAIN and source-root facts]
    C --> M[Observed package / file / owns-owner membership]
    N --> M
    P --> M
    M --> L[Exactly one configured placement per selected owned file]
    L --> O[Node / original declaration / placement occupancy]
    O --> R[Structural assessment and existing Report diagnostics]
    C --> A[Actual compiler admissions and pure assignment]
    A --> R
    V --> J[Sole original observation ledger]
    N --> J
    A --> J
    J --> G[Independent native replay of original routes and inventories]
    R --> F[Final report preserves findings and qualifies completeness]
    G --> F
```

## Readiness Matrix

### Architecture Closure

| Concern | Status | Support refs |
| --- | --- | --- |
| owner | closed | D-001, D-003, D-004, D-005, D-010 |
| in_scope | closed | D-001 |
| out_of_scope | closed | D-001 |
| source_of_truth | closed | D-002, D-005, D-007, D-008 |
| compatibility | closed | D-001, D-011 |
| order | closed | D-003, D-006, D-008, D-011, D-012 |
| policy | closed | D-002, D-005, D-006, D-007, D-008, D-009 |
| dependency | closed | D-001, D-004, D-011 |
| state_data | closed | D-002, D-003, D-004, D-010 |
| migration_retirement | not_applicable | R-005, R-006, E-018 |
| temporal | closed | D-003, D-010 |
| atomicity | not_applicable | R-002, R-013 |
| negative_proof_fixture | closed | D-012 |
| recognition | closed | D-002, D-004, D-006, D-009 |

### Gate Closure

| Gate | Status | Support refs |
| --- | --- | --- |
| Owner-Level Fix | pass | D-001, D-002, D-003, D-004, D-005, D-008, D-010, R-004, R-009, E-017, E-018, A-001, A-003, A-007, A-008, A-022, A-031, A-032 |
| Ownership | pass | D-001, D-003, D-004, D-005, D-010, A-001, A-003, A-007, A-009, A-010, A-031, A-032 |
| Source-Of-Truth Singularity | pass | D-002, D-005, D-007, D-008, A-008, A-017, A-020, A-022 |
| Source-Truth Minimality | pass | D-002, D-005, D-007, D-008, R-005, R-007, E-017, E-018, A-008, A-017, A-020, A-022 |
| Boundary-Owned Policy | pass | D-002, D-005, D-006, D-007, D-008, D-009, A-008, A-010, A-011, A-012, A-014, A-015, A-016, A-018, A-019, A-021, A-024, A-025, A-026, A-028, A-030 |
| Dependency Direction | pass | D-001, D-004, D-011, A-006, A-032, A-041 |
| Outcome-Proof Fit | pass | A-001, A-002, A-003, A-004, A-005, A-006, A-007, A-008, A-009, A-010, A-011, A-012, A-013, A-014, A-015, A-016, A-017, A-018, A-019, A-020, A-021, A-022, A-023, A-024, A-025, A-026, A-027, A-028, A-029, A-030, A-031, A-032, A-033, A-034, A-035, A-036, A-037, A-038, A-039, A-040, A-041, A-042, A-043, A-044, A-045, A-046, A-047 |
| Verification | pass | A-001, A-002, A-003, A-004, A-005, A-006, A-007, A-008, A-009, A-010, A-011, A-012, A-013, A-014, A-015, A-016, A-017, A-018, A-019, A-020, A-021, A-022, A-023, A-024, A-025, A-026, A-027, A-028, A-029, A-030, A-031, A-032, A-033, A-034, A-035, A-036, A-037, A-038, A-039, A-040, A-041, A-042, A-043, A-044, A-045, A-046, A-047 |
| Future Pressure | pass | P-001, P-002, P-003, A-033, A-041 |
| Handoff Consumability | pass | CONTRACT, D-011, D-012, A-029, A-041, H-001, H-002, H-003, H-004 |
| Negative Proof And Fixture Quarantine | pass | D-012, A-029 |
| State/Data Ownership | pass | D-002, D-003, D-004, D-010, A-001, A-004, A-022, A-031, A-032, A-033 |
| Sequenced Migration And Retirement | not_applicable | R-005, R-006, E-018 |
| Temporal Surface Closure | pass | D-003, D-010, A-001, A-031 |
| All-Or-Nothing Failure Boundary | not_applicable | R-002, R-013 |
| Bounded Recognition Scope | pass | D-002, D-004, D-006, D-009, A-004, A-011, A-024 |

## Open Blockers

None
