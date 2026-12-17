# Source and context assignment

The [policy schema](../json/policy.schema.json) defines the input. The
[command contract](../json/public-contract.md) defines result semantics.

## Corpus and assignment

C contains all existing regular `.dart` files (case-sensitive) in scope,
including generated sources. Apply literal exclusions and confirmed directory
basename cutoffs even for empty project or node lists. Only literal exclusions
also restrict import targets. Git and analyzer ignores never shrink C.
Directory scopes ignore other extensions. Warn `UNSUPPORTED_SCOPE_FILE` only
when an explicit non-Dart file has actually been classified. Imports alone
do not make assets sources. Unvisited areas remain unknown.

For each file, count distinct proved (project, context) pairs across **all**
projects of the language. Preserve the candidates and their reliable facts
even on failure. Neither declaration order, depth, options nor module ownership
breaks ties.

| Discovery | Candidates | Assignment | Diagnostic |
| --- | --- | --- | --- |
| Uncertain | Any | Failed or unsupported according to cause | `ANALYSIS_CONTEXT_DISCOVERY_FAILED` |
| Complete | None | Missing | `ANALYSIS_CONTEXT_MISSING` |
| Complete | One | Assigned | None |
| Complete | Multiple | Ambiguous | `ANALYSIS_CONTEXT_AMBIGUOUS` |

## Dart

Each declared project uses its distinct absolute package roots, including
nested roots. The analyzer partitions them. Include all actual memberships,
even when separate projects discover identical contexts. An undeclared
nested package can participate through a declared root. Importing a file
outside those roots creates no candidate. Check its scope and owner separately.

Use the analyzer-selected package configuration, including a shared workspace
configuration when confirmed for every participating package. Missing, corrupt
or incompatible configurations leave analysis incomplete. Options mappings
do not necessarily split contexts. See [SDK and workspace limits](../compatibility/decisions.md#execution-and-analysis-compatibility).
Report custom workspaces and plugin-dependent virtual sources as unsupported.

Without exclude globs, require the context's own analysis membership.
With globs, require proof that the locator discovered the configuration along
a genuinely included route, respecting strict-child directory pruning. Use
exact native inventory membership or recover a directly excluded regular
file only when path and kind agree in both committed physical inventory and
the successful native listing. Keep the original globs and options. A hidden,
structurally excluded or pruned directory cannot establish configuration.
Report a discovery gap unless another included route proves the file.

For named parts include proved file exclusions in the owner search, even
outside C. Unproved pruned branches, multiple libraries, unresolved owners
or missing generated inputs leave dependent facts unknown.

## Algorithm and evidence

A. **Corpus.** Observe the accepted policy even on cancellation. Keep completed
source observations with their paths in repository order. Retain gaps.
Cancellation ends new optional work. Settle issued work and classify returned
results. An empty retained subset cannot establish an empty domain.

B. **Admission.** Visit projects in ID order. Cancelled or unopened projects
retain their status without invented contexts. Publish a context only after
descriptor, inventory and membership checks all succeed. A listing gap during
construction makes discovery uncertain. During admission it rejects the
affected context. Retain admitted siblings and all actual observations.

Group by project and full context ID, including contexts without positive files.
Compare all six descriptor fields by value. Equal descriptors contribute one
descriptor and the union of their positive memberships over the same C.
Use one project-only `ANALYSIS_CONTEXT_DISCOVERY_FAILED` unknown per inconsistent
ID, without path, range or synthetic operational error. Later agreement cannot
repair either condition.

- Different memberships give incomplete discovery and
  `Dart context <ID> has inconsistent admitted membership.`
- Different descriptors take precedence. Suppress the entire ID, its candidates,
  extraction and analyzed contributions. Report
  `Dart context <ID> has conflicting admitted descriptors.`

C. **Candidates.** Freeze actual memberships and gaps from B.

D. **Assignment.** Apply the [cardinality rules](#corpus-and-assignment)
once before extraction. Preserve separate eligible originals even when
assignment is ambiguous or repeated.

E. **Extraction.** Use the original admitted contexts in project, returned
context and corpus path order. A scoped fault affects only dependent evidence.
Continue independent work unless cancelled. Active owner lookup can finish its
file. Earlier search gaps remain relevant to the proof they affected.
Both URI and named part membership require complete own-project admission.
Keep independently proved forward targets even when membership is uncertain.

F. **Assessment.** After all close attempts, apply [conflict rules](../json/public-contract.md#cross-project-observation-conflicts)
before evaluating repeated evidence. Only downgrade assignments. Report every
path in C once, with analyzed count bounded by corpus size.

G. **Recheck.** Reobserve all inputs, inventories and alias hops independently.
Preserve findings on late changes. Never rebuild C or reassess membership.

### Qualified module dependency projection

Use surviving forward import, export and part facts, including conditional,
type-only, cross-project and denied edges. Exclude reverse membership,
unresolved endpoints and disputed facts. Access judgments remain independent.

| Consumer | Eligible pair |
| --- | --- |
| Module cycles | Two distinct owned modules joined by a local edge |
| File cycles | Distinct canonical files with the same known owner |
| Reachability | Any canonical repository target, including unowned, excluded, outside C or same-file targets, or a proved dependency key and full identity URI |

Only observed sources have outgoing edges. Named targets are terminal even
if their file facet is unavailable. Never infer a key from the specifier.
Structural selectors require scope-aware ownership and declared ancestry.

For each directed pair use the least original source path, numeric start
and end coordinates, project ID and context ID, in that order. Equal ranks
are interchangeable. See [cycle and reachability findings](../json/public-contract.md#cycles-and-reachability).

## Context identity

The [result schema](../json/public-result.schema.json) defines coverage fields.
Report each file's actual candidates and reasons for incomplete discovery.
`unresolved_project_ids` lists the language's projects whose discovery remains
unproven, sorted without duplicates. Assigned files identify the sole confirmed
pair. Otherwise both selection fields are null. Keep the project and context
on each edge to distinguish partial facts. Assignment cannot change ownership.

Dart context_id = "dart:" + project_id + ":" + hex(SHA-256(descriptor)). Descriptor is a JSON object with keys root, included_paths, excluded_paths, package_config_path (string|null), options_paths, sdk_version (exact version string); paths follow the same path contract, the repository root is replaced by repository-relative identity, and external inputs use absolute canonical file:/// URIs. Use "./" for the repository root itself; other repo-relative paths have no ./ prefix or trailing / and use / separators. included_paths/excluded_paths/options_paths are arrays of unique strings sorted by Unicode scalar values. options_paths contains actually applicable option sources/mappings, not only the nearest file. Sort JSON keys lexicographically; use compact UTF-8 JSON, no ASCII-escaping of Unicode, no whitespace/BOM, standard JSON escapes, and no trailing LF. SHA-256 is lowercase hex, all 64 characters. No object address, process id, or collection index. Full descriptors are in coverage.projects[].contexts, input-content hashes in input_identity; the ID does not replace freshness checks. Changing options mappings may change Dart context_id.

Emit one contexts table per project. Inherit project and adapter from the
project row and exclude both from the hashed descriptor. Include the selected
SDK version in the hash. Every candidate and edge must reference an admitted
context. Keep detailed runtime provenance in the shared identity.

## Language semantics

A confirmed relation belongs to the physical source file and the directly specified module/library target after standard compiler file/reference redirect. The final declaration file of an imported symbol is a different entity: following symbol aliases does not replace the direct target. A public barrel exporting a private file of the same owner remains a valid entrypoint. Check each of its imports/re-exports separately; a foreign-private re-export violates the rule on its own relation. A chain A → B/public → C/public creates no synthetic A → C relation and requires no transitive allows. The contract does not restrict the origin of symbols, types, and values behind an allowed API.

Dart preserves the physical source and its owner for part/part_of rather than substituting the containing library. Confirmed local part/part_of relations use the same directed allows + exact public target rule; there is no new single-owner requirement for the whole library. Resolve named part of only through a proven unique containing library, not as a path. Public remains a lexical file list: a part file may be listed without AST checks in plan/query, but this does not make an invalid standalone import valid Dart; unreliable interpretation yields incomplete while preserving independently proven facts. Symbol privacy inside an allowed cross-owner library is not an Archway guarantee.

For Dart import/export, check every default/conditional URI branch conservatively, including branches not selected by the current platform. Do not substitute selected importedLibrary for each branch's target. An unresolved branch yields incomplete without erasing a violation in another proven branch; show/hide/as/deferred do not change the file-level target.

These guarantees cover explicit file relations only. They exclude runtime
loader tracing, transitive symbol provenance and isolation from global symbol
coupling. [Language cases](../entrypoints/language-acceptance.json) specify
expected behavior. Release acceptance requires real projects on the pinned
analyzer, packages and operating systems. The [assignment reference](assignment_reference.dart)
checks cardinality, discovery and descriptor encoding only.

## Primary sources

- AnalysisContextCollection: https://pub.dev/documentation/analyzer/latest/dart_analysis_analysis_context_collection/AnalysisContextCollection-class.html — a collection contains multiple contexts; contextFor may throw StateError when none exists.
- ContextRoot: https://pub.dev/documentation/analyzer/latest/dart_analysis_context_root/ContextRoot-class.html — isAnalyzed accounts for included/excluded; the context carries packages/options.
- Analyzer source: https://raw.githubusercontent.com/dart-lang/sdk/main/pkg/analyzer/lib/src/dart/analysis/context_locator.dart — the locator partitions package/workspace contexts and supports local options mappings; this explains behavior rather than replacing pinned-version tests. Moving main and latest docs do not prove compatibility of a particular release archive.
- [Dart package organization, exports, parts, and conditional imports/exports](https://dart.dev/tools/pub/create-packages)
- [Dart import_of_non_library diagnostic](https://dart.dev/tools/diagnostics/import_of_non_library)
- [Dart part_of_different_library diagnostic](https://dart.dev/tools/diagnostics/part_of_different_library)
- [Analyzer LibraryImport API](https://pub.dev/documentation/analyzer/latest/dart_element_element/LibraryImport-class.html): distinguishes imported library/URI from contributed namespace.
- [Analyzer Configuration API](https://pub.dev/documentation/analyzer/latest/dart_ast_ast/Configuration-class.html): exposes each conditional URI and its nullable resolved URI.
