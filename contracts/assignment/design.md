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

Use the [canonical descriptor and ID](context-id-fixture.json) verified by
[assignment tests](../../test/contracts/assignment_test.dart). Hash only the
descriptor as compact UTF-8 JSON with sorted keys, standard escapes, literal
Unicode and no BOM or final LF. Use the full lowercase SHA-256 digest.
Inherit project and adapter from the project row. Include all applicable option
mappings. Sort unique path arrays by Unicode scalar value. Use `./` for root,
repository-relative paths without leading `./` or trailing slash elsewhere
and canonical file URIs for external inputs. Recheck contents independently.

## Language semantics

Check direct compiler targets after redirects. Each barrel import or export
has its own owner and visibility check. Grants never propagate through symbols
or re-exports. Check every conditional branch, selected or not. Prefixes,
combinators and deferred loading leave the file target unchanged. An unresolved
branch leaves analysis incomplete without hiding proved violations.

Use physical sources for both part directions. Apply ordinary directed grants
and public visibility across owners. Named part-of requires a unique proved
library. Listing a part as public requires no AST check and cannot establish a
valid standalone import or guarantee symbol privacy.

These guarantees cover explicit file relations only. They exclude runtime
loader tracing, transitive symbol provenance and isolation from global symbol
coupling. [Language cases](../entrypoints/language-acceptance.json) specify
expected behavior. Release acceptance requires real projects on the pinned
analyzer, packages and operating systems. The [assignment reference](assignment_reference.dart)
checks support, discovery and candidate counts.
