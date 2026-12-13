# Source-to-project and context assignment: decision v1

Normative assignment contract. The [policy contract](../json/decision.md) owns
YAML fields.

## Normative rule

Inspection independently enumerates corpus C: existing regular files with recognized code extensions in scope minus literal `exclude` and confirmed ordinary `exclude_directory_basenames` cutoffs. For a cancelled invocation, C is only the retained known subset fixed by [Stage A](#algorithm-and-evidence), not evidence of exhaustive coverage. Compiler directories, .gitignore, analyzer exclude, and generated markers do not reduce C. Literal `exclude` also governs confirmed local relation targets. Basename exclusion acts only during source acquisition. An area missed because traversal failed yields incomplete, not a zero-sized corpus. Symlinks and aliases follow the separate physical-path contract.

Empty projects and nodes do not cancel enumeration of C; the same Stage A cancellation boundary applies regardless of those counts. json/decision.md defines EMPTY_PLAN and status for an empty or unknown corpus; combined policy/corpus acceptance cases are in empty-corpus-acceptance.json.

The Dart-only corpus contains .dart files (case-sensitive), including generated .dart sources. Directory scopes ignore non-Dart files, including JS/TS tooling. An explicit non-Dart file scope receives UNSUPPORTED_SCOPE_FILE as a warning when its physical classification actually reaches or returns that unsupported result under Stage A. Ordinary data/assets are not classified as code merely because they are imported. v1 does not promise to recognize unknown extensions as languages; an explicitly requested scope-file of unknown type receives the UNSUPPORTED_SCOPE_FILE warning when that unsupported physical classification is actually reached or returned, but ordinary data files do not automatically become unknown.

For every f in C, construct candidate set K(f) from (project_id, context_id) pairs rather than module ownership. A context can be assigned only when exactly one supported candidate is confirmed and discovery has completed for all projects of that language. Zero candidates yields ANALYSIS_CONTEXT_MISSING; multiple candidates yield ANALYSIS_CONTEXT_AMBIGUOUS. YAML order, nearest configuration, deepest directory, and identical effective analyzer/context options do not resolve ambiguity. If discovery fails for another project of the same language, uniqueness is unproven: ANALYSIS_CONTEXT_DISCOVERY_FAILED; retain positive candidates.

Incompleteness does not erase reliable observations and violations from successfully read contexts. Context-tagged facts for an ambiguous file may be retained as partial evidence; that file does not count as fully analyzed. Resolutions from two contexts must not be combined into a supposedly complete interpretation.

## Dart

1. A YAML project that actually reaches collection creation under [Stage B](#algorithm-and-evidence) creates one original AnalysisContextCollection with includedPaths equal to normalized absolute package_roots and the pinned SDK. A project stopped before preparation creates no collection or fabricated context. Normalize duplicate roots within a project. Retain nested roots in the declaration; analyzer performs the actual partitioning. Do not assume one package root equals one context.
2. For every C file under one of the project's declared package_roots, enumerate all genuinely returned original collection.contexts with proved membership, subject to Stage B's actual admission boundary. A context without analyzer exclude globs uses contextRoot.isAnalyzed(f). With globs, membership requires either an exact native inventory result or the file-exclusion proof in rule 4. For an inventory result, the directory route must also establish that analyzer discovered its configuration. Do not rely on the first contextFor: it can hide multiple candidates. Each distinct admitted logical project/context pair contributes one candidate, even when multiple original contexts prove it. Identify a context by its project and a stable description of root/includedPaths/excludedPaths/package-config/options inputs/SDK, not an object address or ordinal.
3. Ordinary prepared pub packages are supported; a shared package_config for a pub workspace is allowed if analyzer selected it and every declared package/path has confirmed configuration. package_roots defines project participation, not necessarily the location of package_config: that file may be at the workspace root. Missing, corrupt, or selected-SDK-incompatible package_config yields incomplete. No automatic pub get.
4. Nested packages and local analysis_options within one YAML project are supported exactly through discovered analyzer context/options mappings. New analysis_options do not necessarily mean a new context. A direct analyzer exclude glob can suppress native enumeration of a regular file in a directory with proved configuration. That file can be admitted to the original context when the exact path and file kind agree in the committed physical inventory and the successful native listing. Prove the route from a genuine included folder using the locator's strict-child directory pruning rules. Structural exclusions and hidden paths cannot supply this recovery. A directory skipped by a glob may conceal nested configuration; report the resulting discovery gap unless a genuinely included route independently proves the file within that directory. Preserve actual positive candidates. Original options and globs remain effective for the analyzer.
5. Different YAML Dart projects with overlapping areas receive no depth-based priority: even an identical discovered analyzer context belongs to different project_id values and yields ambiguity. Repeating a root across projects also yields ambiguity for included files.
6. Analyzer may discover an undeclared nested package under a declared root; it remains in that YAML project. A file outside all declared roots does not become a project source merely because it is imported. A resolved local target is still checked for scope/owner; its own C entry requires its own assignment.
7. .g.dart and other generated .dart files are ordinary sources; do not run build_runner. Ordinary parts with a single confirmed containing library are supported; multiple-library parts, unresolved part of, and generator/augmentation requiring missing inputs yield unknown/incomplete. Named owner discovery includes proved file exclusions in its existing search area, including candidates outside C. A pruned branch with unproved inventory leaves uniqueness unknown. Account conservatively for all conditional import/export branches in context, without executing code.

Bazel/GN/custom workspaces and plugin-dependent/generated virtual sources are not ordinary pub contexts and yield explicit unsupported configuration. Flutter depends on a separate SDK matrix row; analyzer alone cannot establish confirmed support. The contract does not run user analyzer plugins to supply missing semantics.

## Algorithm and evidence

A. Fix the independent corpus C once before adapters, in stable repository-relative path order, retaining enumeration gaps. After a valid Plan, attach the existing invocation latch before mandatory accepted-policy provenance; cancellation does not cancel that provenance. Finish whole already-issued observations and classify already-returned results, retaining their evidence and findings. Once the latch observes cancellation, start no fresh optional scope, prefix segment, visit or kind-specific acquisition; after a traversal inventory, do not copy or sort unused children. Publish only the retained known corpus, including a completed source observation and its admitted path together. A cancelled C may be empty, but does not establish that the full selected corpus is empty or completely inspected. Mandatory final G recheck remains independent. B. Dispatch every declared project in canonical project_id order, with the invocation-local before-project callback immediately before each dispatch, not necessarily actual admission or preparation. The existing cancellation gate prevents new actual preparation and collection creation once latched; preserve declared-project failed/unattempted records without fabricating contexts. Retain every actually returned original analyzer collection. Within each returned collection, stage each context's descriptor, real inventory and all corpus membership checks privately. Publish that complete atom only after all fallible checks succeed; a rejected context publishes neither descriptor nor memberships. Preserve independently admitted siblings and all actual observations, including those from failed preparation or construction. A constructor throw has no returned handle. A recorded constructor listing gap makes discovery uncertain; an admission listing gap rejects that atom. Neither absent positives nor an unobserved context proves nonmembership.

At the completed B evidence boundary, group the frozen actual atoms by owning project and full context ID. Compare all six descriptor fields by value, including ordered arrays and nullable package configuration. Equal descriptors publish one immutable logical descriptor and the union of proved positive file memberships, once per pair. Compare ordered positive memberships over the same exhaustive known corpus; unequal memberships make owning discovery sticky incomplete, without erasing any proved positive. Unequal descriptors under one supplied ID quarantine that entire ID before D/E: publish no descriptor, candidate, direct extraction or analyzed contribution for it. Retain every original atom, observation and handle, and independently eligible work. A later agreeing peer cannot heal either gap; a descriptor clash supersedes membership disagreement. B records exactly one project-only ANALYSIS_CONTEXT_DISCOVERY_FAILED unknown per affected full ID, with no file/range or operational error. Its message is `Dart context <ID> has inconsistent admitted membership.` or the stronger `Dart context <ID> has conflicting admitted descriptors.` This also applies with no positive files. Logical projection reads only frozen evidence, with no added inventory, membership or provider call.

C. Freeze K(f) and the actual known gaps from those admissions, without another compiler pass or independently mutable candidate authority. D. Pure compiler-independent Assessment assigns each corpus file exactly once using the candidate/discovery rule above, before any dependency extraction. Logical assignment is not an extraction filter for representable admitted IDs. Original cells of a quarantined ID are ineligible; compatible repeated originals remain independently eligible. E. Acquire every eligible frozen positive cell using its original context, in canonical project order, original analyzer-returned context ordinal, then stable corpus path order. Public ID sorting does not reorder compiler work. A scoped extraction fault changes only actual cell coverage, not frozen admission or assignment. Retain independently established facts and continue later eligible work unless cancellation has already been delivered. A pending named-owner lookup may finish its active file; no next eligible unit starts after delivered cancellation.

Both named and URI part membership require complete own-project admission as well as their existing compiler proof. An independently proved forward target remains usable, with membership uncertainty, even when owner proof fails; a reverse part_of cannot invent an owner. A fresh operational fault affects only claims depending on its failed input. Historical gaps at lazy named-index construction remain part of that index's proof; later unrelated faults do not retroactively change a previously established index or fact.

After acquisition ends, attempt one awaited terminal close per actually returned collection, including zero-positive collections. Detach collection and context references even if close throws, preserve actual evidence and attempt remaining closes; do not retry or promise vendor release on a throw. No B/E work remains once retirement begins. F. Project the already computed D decisions and reconcile repeated original acquisition once at the existing compiler-neutral Assessment owner, with the monotonic contradiction overlay and ordered observation merge owned by [the report contract](../json/decision.md#cross-project-observation-conflicts). Do not reassign, reconstruct K or promote a decision after conflict. Reconcile coverage strictly against C: one record per path, expected = |C| and analyzed <= expected, with all contexts/projects referenced. Unknown traversal areas still prevent completeness. G. Independently reobserve every actually emitted input and alias, including the original corpus inventory, to detect input changes and source appearance/disappearance. Do not rebuild the corpus or compiler admission; late changes retain independently established findings.

### Qualified module dependency projection

After raw supplier invalidation and repeated-operand withholding, Stage F visits
surviving direct facts once for wire publication and existing access evaluation.
Only confirmed local `import`, `export` and forward `part` facts with two distinct
owned modules supply directed module edges. Reverse `part_of` remains subject to
its independent access decision but supplies no cycle edge. Same-owner,
unresolved, external, builtin, outside-scope, excluded and unowned endpoints
cannot close a module cycle. Confirmed conditional branches and `type_only`
facts count, regardless of project boundaries or an access denial. Original
facts and access findings are preserved.

Reuse the target-first Plan local permission result, including its already
resolved source ownership; do not classify again. The terminal local collector
created by `InspectionAssessment._admitQualifiedFacts` retains one original fact
and project per unique ordered pair, ranked by
repository-text source path, numeric start line/column and end line/column, then
repository-text project and context IDs. Equal ranks are indistinguishable.
Its map keys supply adjacency directly to the shared pure Plan solver. Graph
construction adds no I/O or acquisition, no second surviving-fact pass, reverse
graph or adjacency copy. Apart from text comparisons, traversal is linear in
vertices and unique pairs, with vertex-linear scratch. The collector is released
when synchronous `_admitQualifiedFacts` returns, before the pre-recheck hook
and independent G replay; only findings survive. Subsequent checks build their
own projection. No replay,
retirement, assignment or compiler-extraction work changes.

The same visit allocates `code_file_dependencies.dart` only when the file-cycle
or named reachability consumer is active. It owns distinct canonical-file pairs
within one known owner and, only with reachability active, all remaining eligible
local pairs and proved named terminal pairs. File cycles borrow that exact first map. Reachability reads both
partitions; same-file edges belong to the remaining partition. No pair is copied
between file maps, and no per-module mirror or reverse adjacency is retained.
The module cycle projection retains its existing two-owned-distinct-module domain.
No ownership lookup, qualification or native read repeats.

For named path reachability, every surviving forward local fact with a non-null
canonical repository-relative target path qualifies, independently of source or
target ownership, scope, access verdict or acquired target membership. Only actual
surviving source facts give outgoing edges; a repository target outside the corpus
is terminal. Reverse `part_of`, unresolved and outside-repository local targets supply
no reachability pair. Surviving forward `DirectNamedTarget` facts supply the
adapter-proved dependency key and exact full identity URI before the independent
direct-use verdict, regardless of optional entry-file availability or dispute.
Neither specifier text nor a local/unresolved lookalike supplies that key. Named
vertices never become sources or frontier entries; there is no package-manager
continuation. Retain their rows in the remaining partition only if a dependency
selector or named exact exception consumes them. Conditional arms, type-only facts, independently denied
access and conservative cross-context/project positive facts remain eligible.
Raw-conflicted suppliers and repeated-disputed operands are withheld before both
wire publication and any graph write. The common original-evidence rank above
selects one representative for each exact pair. Structural selectors reuse
`_assignFiles` ownership for acquired files and existing Plan ancestry for
subsystems. When a structural rule is active, retain only scope-owned terminal
metadata outside the corpus, obtained from the same existing target permission
classification; path-only rules allocate no such metadata. Do not call ownership
classification again for matching or infer ownership from raw `owns` claims.
Plan compiles path patterns once; component/segment dynamic programming compares
canonical files in O(P × L) with no IO or regex backtracking. Literal selectors
and exact exception paths retain their existing semantics.

`dependency_reachability.dart` evaluates immutable Plan rules synchronously in
Stage F with one multi-source breadth-first traversal per rule, no per-rule graph
copy or edge sort, and O(V) scratch. Source membership is evaluated once per
vertex and target membership lazily once per reached vertex/rule. Complete each
winning layer before selecting the least reverse vertex sequence; final positive
edges remain eligible even when returning to a previously visited source. Emit
one attributed shortest positive finding per violated rule and reconstruct once.
Compare endpoints local before named, then canonical path or proved dependency
key followed by full URI. Each rule masks only its own exact directed pairs,
with normalized local paths and separate typed named key/full-URI identities.
Named URI spelling is never rewritten, including percent encodings. Check every
configured pair once against the original qualified projection by exact lookup
across both shared partitions, independently of traversal or source selection.
A disconnected present pair is used; equivalent absent duplicates retain their
first original entry pointer. No per-rule adjacency or delayed search is added.
The graph and traversal scratch expire before the pre-recheck hook and G replay;
only findings and compact typed unmatched entries (rule, exact pair, original
pointer) survive. Inspection alone publishes unused-exception warnings after
its final completeness conjunction. Actual replay changes/errors and delivered
cancellation suppress warnings; complete warning-only results remain ok/0 and
incomplete empty searches remain incomplete/2. Independent replay can make the result incomplete without
erasing known positive proof. Subsequent invocations build fresh state. Exact
proof grammar and first-edge attribution belong to the [machine contract](../json/decision.md#named-local-reachability).

Each cyclic component contributes one mandatory `MODULE_DEPENDENCY_CYCLE` error
through the existing report channel. The [machine contract](../json/decision.md#confirmed-module-dependency-cycles)
owns its exact chain, per-edge locations, structured anchor and status, plus
the opt-in `INTRA_MODULE_FILE_CYCLE` error and its option pointer. Late
input changes or cancellation may make the report incomplete while retaining
independently established cycles.

Public coverage requires file path, assignment status, all discovered project/context candidates, discovery completeness, and reasons for incompleteness; exact field names/enums belong to the shared JSON Schema. Failed discovery must not invent unknown candidates: list actual positive candidates and unresolved project ids. Diagnostics have nullable rule_pointer/source_range and recovery_hints. Emit context descriptors once in coverage.projects[].contexts; versions and hashes of actually read configurations remain in input_identity and runtime metadata. A context does not change the owner.

## API sources

- AnalysisContextCollection: https://pub.dev/documentation/analyzer/latest/dart_analysis_analysis_context_collection/AnalysisContextCollection-class.html — a collection contains multiple contexts; contextFor may throw StateError when none exists.
- ContextRoot: https://pub.dev/documentation/analyzer/latest/dart_analysis_context_root/ContextRoot-class.html — isAnalyzed accounts for included/excluded; the context carries packages/options.
- Analyzer source: https://raw.githubusercontent.com/dart-lang/sdk/main/pkg/analyzer/lib/src/dart/analysis/context_locator.dart — the locator partitions package/workspace contexts and supports local options mappings; this explains behavior rather than replacing pinned-version tests. Moving main and latest docs do not prove compatibility of a particular release archive.

## Verify this decision

fixtures.json contains 26 adversarial decision fixtures. From the repository root, `dart test test/contracts/assignment_test.dart` checks assignment_reference.dart's pure cardinality/discovery function and context descriptor encoding; `dart test test/inspection/corpus_test.dart` checks the corpus-preservation invariant. This is an executable reference for the assignment model, not Dart analyzer. Release acceptance also requires real fixtures on pinned versions, packages, and operating systems.

### Exact public assignment fields and context_id

Aligned with JSON Schema: coverage.files[] contains path, nullable project_id/context_id, candidates:[{project_id,context_id}], assignment (assigned/missing/ambiguous/unsupported/failed), analysis (complete/partial/failed/not_attempted), discovery_complete:boolean, unresolved_project_ids:string[]. The last list names declared projects of this language whose discovery has not been proven complete; it is sorted and duplicate-free. project_id/context_id are non-null only for assigned. facts.edges[] carries both project_id and context_id so partial contextual facts are not mixed.

Dart context_id = "dart:" + project_id + ":" + hex(SHA-256(descriptor)). Descriptor is a JSON object with keys root, included_paths, excluded_paths, package_config_path (string|null), options_paths, sdk_version (exact version string); paths follow the same path contract, the repository root is replaced by repository-relative identity, and external inputs use absolute canonical file:/// URIs. Use "./" for the repository root itself; other repo-relative paths have no ./ prefix or trailing / and use / separators. included_paths/excluded_paths/options_paths are arrays of unique strings sorted by Unicode scalar values. options_paths contains actually applicable option sources/mappings, not only the nearest file. Sort JSON keys lexicographically; use compact UTF-8 JSON, no ASCII-escaping of Unicode, no whitespace/BOM, standard JSON escapes, and no trailing LF. SHA-256 is lowercase hex, all 64 characters. No object address, process id, or collection index. Full descriptors are in coverage.projects[].contexts, input-content hashes in input_identity; the ID does not replace freshness checks. Changing options mappings may change Dart context_id.

The contexts table appears exactly once in each coverage.projects[]: [{context_id, descriptor}]. project_id and adapter come from the project row and are not duplicated inside descriptor. Dart descriptor has exactly the six listed fields; adapter/project_id are absent from the hashed object. SDK is included in the Dart descriptor/hash as the explicitly selected execution context, while detailed SDK/adapter/runtime provenance remains in the shared identity. All candidates and facts reference declared contexts of existing projects; dangling references are forbidden.


## File-level public entrypoints: v1 language details

A confirmed relation belongs to the physical source file and the directly specified module/library target after standard compiler file/reference redirect. The final declaration file of an imported symbol is a different entity: following symbol aliases does not replace the direct target. A public barrel exporting a private file of the same owner remains a valid entrypoint. Check each of its imports/re-exports separately; a foreign-private re-export violates the rule on its own relation. A chain A → B/public → C/public creates no synthetic A → C relation and requires no transitive allows. The contract does not restrict the origin of symbols, types, and values behind an allowed API.

Dart preserves the physical source and its owner for part/part_of rather than substituting the containing library. Confirmed local part/part_of relations use the same directed allows + exact public target rule; there is no new single-owner requirement for the whole library. Resolve named part of only through a proven unique containing library, not as a path. Public remains a lexical file list: a part file may be listed without AST checks in plan/query, but this does not make an invalid standalone import valid Dart; unreliable interpretation yields incomplete while preserving independently proven facts. Symbol privacy inside an allowed cross-owner library is not an Archway guarantee.

For Dart import/export, check every default/conditional URI branch conservatively, including branches not selected by the current platform. Do not substitute selected importedLibrary for each branch's target. An unresolved branch yields incomplete without erasing a violation in another proven branch; show/hide/as/deferred do not change the file-level target.

Language acceptance specifications require verification against the pinned Dart analyzer.



## Reuse within an invocation

Within one check, create each discovered Dart analyzer context once and use them for both membership and fact extraction. Read data may be reused only within this invocation; there is no persistent cache. Do not overwrite repeated contradictory observations. Final independent reobservation of the recorded inputs and original corpus inventories is mandatory; it is not a second corpus traversal.
