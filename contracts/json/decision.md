# Archway public machine contract

Normative with public-result.schema.json, export-diagnostics.schema.json, policy.schema.json and the semantic requirements below. Version 2 is the accepted policy format and supports local layers. The current CLI emits schema_version 2 for every ordinary JSON result and export diagnostic envelope, independently of policy and package release versions. Nodes without the required public field are not accepted.

## Transport and versioning

By default validate, owner, node, subsystem, allows, check and init emit exactly one complete UTF-8 JSON object followed by LF on stdout, including invocation and operational failures. No BOM, streaming records, logging or truncation. stderr may carry human operational logs; consumers use stdout and actual process exit code. Event timestamps and measured elapsed execution time do not enter machine data. Configured time limits may be named in diagnostic messages where the semantic requirements below call for them. Object keys are fixed for each schema_version; consumers dispatch on the integer version before strict validation. A future incompatible shape increments schema_version; policy version is independent. Omitting dormant Node/TypeScript version placeholders is a one-time finalization of the initial unpublished JSON2 shape. Published v0.2.0 emits JSON1 and remains unchanged; an incompatible change after publication still requires a schema increment. Diagnostic codes have an open uppercase vocabulary, whereas existing codes retain their meaning. Unknown version is never silently coerced.

The envelope is command, schema_version, tool_versions, resolved_root, policy_path, policy_hash, status, exit_code, diagnostics, payload. Nullable fields are present as null; optional node policy contracts normalize to []; public is required and never defaults from omission. Arrays are never omitted. tool_versions always identifies Archway; the [canonical versions definition](public-result.schema.json#/$defs/versions) owns its exact fields and value constraints. Plan-only commands, export, checks before a valid Plan and checks without declared Dart projects use null Dart metadata. A valid declared Dart project reports its adapter even when SDK preparation fails; its SDK remains null until successful admission, and admitted observations survive later failure. resolved_root is an absolute native canonical root or null if not resolved. policy_path is normalized root-relative or null before selection and for init. policy_hash is sha256: plus 64 lowercase hexadecimal digits, over the exact raw policy bytes accepted by the loading wait; null when no complete bytes were accepted, including init and early cancellation. A malformed/unreadable policy does not obtain an invented hash. Loaded malformed bytes do retain their real hash.

command is the recognized command even when its arguments are invalid; null only for missing/unrecognized command. Explicit --help and --version are text-only informational modes, exit 0, outside JSON command results; neither loads a policy or starts an adapter. No undocumented JSON flag is required. Only validate and check additionally accept explicit --format text (or --format=text). For an admitted text invocation, operational results, including root-access and policy-read failures, go to stdout as human-readable text. The existing renderer projects the same completed outcome: status, available selected policy, validate project/node counts or check coverage/count summary, envelope diagnostics and all applicable violations, unknowns, warnings and tool_errors. Each diagnostic includes severity, code, message and its original path, rule pointer and source range when applicable; rule pointers are attributed to the selected policy YAML. No extra policy load or alternate status calculation is introduced. The text layout and wording are not a machine schema. Default JSON2 framing, fields and versions remain unchanged. Usage errors remain in their existing JSON channel even when text was requested. Help/version and Mermaid export retain their separate transports.

The public-result and export-diagnostics schemas/reference accept only
schema_version 2. JSON2 requires nullable rule_pointer in both allows modes: a
denial points at the original /nodes/sourceIndex/allows or
/nodes/targetIndex/public location, or /subsystems/lcaIndex/layers; success and undetermined ownership use null.
Full node details require parent_id and ancestor_ids. Root modules have null
parent_id and empty ancestor_ids. Unmatched node remains null. Initialization
creates version 2 policies with an empty subsystem list.
Strict JSON consumers must update their version handling and required-field
validation before upgrading the CLI, or retain the previous pinned release.
There is one current writer and schema owner, with no legacy writer,
compatibility flag or automatic policy migration.

## Exact status/exit mapping

- ok / 0: successful query, allowed decision, complete clean check, created init or prepared dry-run.
- negative / 1: owner unmatched; node --path unmatched; allows denied or undetermined; complete check with violations.
- incomplete / 2: check has valid policy but incomplete evidence, including unavailable runtime, partial analyzer failure or changed input. Every known violation remains in violations.
- invalid_policy / 2: reading succeeded but policy parsing, format version, structural validation or policy semantics failed. check has policy_valid false and analysis_complete false; other query payloads are null.
- error / 2: I/O, unknown node ID, init conflict/write failure, or unrecoverable command failure. check carries the available report; init carries its outcome after template/root selection; failures before init can prepare an outcome have null payload (specified below). No reliable facts are discarded by mapping a recoverable analysis failure to error.
- usage_error / 64: wrong arguments, unknown command, invalid --root/--policy syntax, negative/noninteger pagination, incompatible flags, unsupported command option. payload is null and no writes occur. init --policy is always this case.

Precedence: invocation failure precedes reading/writing; invalid policy prevents adapters; check incomplete dominates violations; a complete check with violations takes precedence over clean success; warnings never change the exit code. Failure to read a syntactically valid policy path is error, not invalid_policy. Missing/non-directory --root is usage_error; permission/I/O while accessing an existing root is error. A check-wide I/O fault can have policy_valid false when validation never completed. A per-project tool error is incomplete, retains other projects, and is not a reason to abandon them. check status error is reserved for a global failure preventing normal orchestration.

Cancellation delivered during policy loading, including its followed-target type check, byte read and local contract-reference probes, is a global error/2 with POLICY_LOAD_CANCELLED and no Plan. The policy hash is null until complete raw bytes are accepted by the loading wait; accepted bytes retain their exact hash even when cancellation arrives before the loader continues or while references are probed. Bytes completed by lower-level I/O but not yet accepted by that wait do not establish a hash. Early cancellation prevents queries, adapters and export writes. Query payloads are null; check retains a report with policy_valid and analysis_complete false, with no fabricated findings. A pre-completed cancellation signal now has this early error result for check instead of the former incomplete result. Cancellation after a valid Plan has loaded remains an incomplete/2 check with INSPECTION_CANCELLED and independently acquired findings retained. Cancellation releases the logical loading result; it does not promise physical interruption of an issued SDK I/O request or instant preemption of synchronous validation.

Successful policy commands require root, policy path and policy hash. Errors require at least one diagnostic. check violations/unknowns/warnings/tool_errors carry distinct diagnostic arrays; envelope diagnostics contains invocation/policy/orchestration diagnostics only, not duplicates of those arrays. init and query diagnostics are in the envelope. Warnings found while loading a valid plan belong in envelope diagnostics for queries, and payload.warnings for check. EMPTY_PLAN appears in validate and check exactly when projects and nodes are both empty. It does not determine the corpus: check enumerates C according to [assignment Stage A](../assignment/design.md#algorithm-and-evidence), even with no projects or nodes. Project and node counts are then zero; observed.files is the actual known |C|. An explicit empty scope, as in the bootstrap scope: [], guarantees a zero-file corpus independently of repository contents. Zero known files after cancellation on nonempty scope does not prove the full corpus empty.

## Typed command payloads

- validate: policy_valid true; projects and nodes counts.
- owner: normalized path, ownership owned/excluded/outside_scope/unowned, owner_id only for owned. Exclusion takes priority.
- node catalogue: mode catalogue; sorted nodes with id/responsibility/owns_count; total, omitted, offset, limit. offset defaults 0; limit defaults null (all). Explicit limit is an integer >= 1; offset is an integer >= 0. omitted = total minus returned length, counting entries before offset and after the returned window. Offset beyond total yields an empty list, not an error. Pagination flags on detail node are usage errors.
- subsystem: mode catalogue, complete ID-sorted subsystems rows with id/responsibility/nullable parent_id, and total equal to returned length. Include every declaration, including empty and root-level subsystems; the implicit root has no record. An empty subsystem list returns [] and total 0. No omitted/offset/limit fields or truncation. With ID: mode id and subsystem {id,responsibility,parent_id,ancestor_ids,children,layers}. Ancestors run outermost to immediate parent, excluding self and implicit root. Children are complete ID-sorted immediate {id,kind,responsibility} records; kind is module or subsystem, including empty declarations, with no recursive expansion or source contents. Layers is null when absent, otherwise declared ordered {id,members} groups; sort each members array by ID, never group order. Unknown or module-kind IDs return UNKNOWN_SUBSYSTEM_ID/error/2/null payload, preserving loaded identity. The implicit root has no query ID; a declared ID root remains valid. Only global root/read-policy options are accepted; extra operands, path/pagination and other unsupported options are usage_error/64 before effects. Queries acquire no source, resolver or SDK.
- node ID: mode id and full node; unknown ID is error/2, null payload, UNKNOWN_NODE_ID. node --path: mode path, full ownership result and node, with node null for unmatched. Detailed node contains id, responsibility, normalized owns, sorted unique public exact-file paths, contract references, allows and allowed_dependents neighbor arrays. No source contents, recursive traversal or hidden truncation.
- allows IDs: mode ids, policy_only true, decision_scope module, from_id/to_id, policy_decision allowed or denied, and reason. Both IDs must exist. Same ID is always allowed (reason same_owner); missing direct allows gives denied/not_allowed; with a direct grant, a failed local layer gate gives denied/layer_not_allowed, otherwise allowed/declared_allow. This is module graph permission only and says nothing about any target file. Paths mode has decision_scope file, replaces IDs with from/to ownership results, and evaluates exact normalized file paths. Directory-prefix, root and syntactically directory operands (final . or ..) are usage_error/64. If either path is not owned, decision is undetermined with reason ownership_unknown. Same owner is allowed/same_owner without public membership. Different owners require a direct allows edge first (otherwise denied/not_allowed), then the local layer gate (otherwise denied/layer_not_allowed), then exact target membership in the target owner public list (otherwise denied/target_not_public); success is allowed/declared_allow. policy_only remains true: no stat, existence, compiler, symbol or runtime claim is made. Denied and undetermined both exit 1 and remain distinguishable.
- check: policy_valid, analysis_complete, violations, unknowns, warnings, tool_errors; observed files/analyzed_files/edges; coverage projects/files; facts.edges; input_identity; scope/exclude; projects/nodes. The corpus is .dart-only; explicit non-Dart scope files produce UNSUPPORTED_SCOPE_FILE warnings only for unsupported physical classifications actually reached or returned under [assignment Stage A](../assignment/design.md#algorithm-and-evidence), and directory scopes ignore other extensions. Every corpus file appears exactly once. analyzed_files counts complete or partial file analyses. edges counts the full facts.edges list (including external/builtin/unresolved evidence), not only violations. Projects are all declared projects, including zero-file projects. Complete implies all files assigned and complete, all project coverage complete, no unknowns/tool_errors, all identity rechecks finished and no observed changes. policy_valid is independent of analysis_complete; malformed policy has empty corpus/facts, zero counts and no adapter launch. An empty bootstrap with scope: [] can be complete with EMPTY_PLAN after all required identity checks. An empty project/node plan with admitted corpus files is incomplete: retain each known corpus file, SOURCE_UNOWNED and the relevant missing-context or unsupported-source diagnostic. The same assignment Stage A qualification applies on cancellation, including an empty retained known set before the first optional acquisition; do not invent files or diagnostics for skipped work. Without cancellation, empty projects/nodes still do not reduce enumeration of the selected source domain. Enumeration gaps make analysis incomplete even when zero files are known.

Coverage assignment is separate from analysis. candidates are explicit project_id/context_id pairs. assigned means exactly one supported known candidate with discovery certain; selected project_id/context_id must equal it. missing means no known candidate, ambiguous means multiple, unsupported or failed records configuration/discovery trouble. Uncertain discovery may retain known candidates without claiming assigned; each file also exposes discovery_complete and sorted unresolved_project_ids, so failed discovery is machine-readable; diagnostic project_id identifies each failed project. A context-discovery failure cannot be hidden because another candidate was found. Completed discovery with no candidate explains that actual inventory, without inferring exclusion, and supplies appropriate project-root/preparation guidance. An ambiguous assignment names every frozen project/context pair in existing deterministic order, retaining equal descriptors across projects. Final conflict qualification preserves failed precedence and the mandatory file-level failed message/null fields. Actual admission-stage summaries are explicitly marked by their producer and report the number of final failed source assignments listing that project as unresolved, including zero. Counts are computed during the existing qualified file pass, once per path/project; a global read-only count derives from finalized unique coverage rows on demand and adds no wire field. Extraction, close and late replay reasons remain independent and receive no admission-impact attribution.

Facts retain project_id and context_id and use source and source_range, kind import/export/import_type/require/dynamic_import/part/part_of (schema-1 vocabulary; this Dart implementation emits import/export/part/part_of), nullable specifier, type_only, and resolution. Local resolution has canonical_file_uri, nullable repository-relative path, and nullable via_path URI recording the original resolution alias. Outside-root local has path null and remains a known local outside_scope violation, never external. external/builtin use identity; unresolved uses its kind and a corresponding unknown. Ranges are 1-based UTF-16 line/column, end-exclusive, with ordered endpoints and a path equal to the source when attached to an edge. Diagnostic spans may be zero-width; edge spans must be nonempty. The complete fact list retains reliable edges even if the containing file has partial coverage.

## Input identity and determinism

Identity covers actual read inputs: policy, source, config/options, manifests/lockfiles/package_config, resolution metadata, SDK files and directory inventories. location is either repository + normalized path or external + absolute canonical_file_uri. Input baselines use the admitted canonical endpoint for present entries and the safely expanded missing endpoint for confirmed terminal absence. This distinction is evidence, not permission to own an external path. The external filesystem-root URI file:/// represents a present inventory input only; file inputs, absent probes, edge targets and file aliases cannot use it. changed_inputs may retain this exact root location when a matching present inventory baseline is recorded. Never invent a repository-relative path for an external directory. A present input has SHA256 of its exact bytes; inventory hashes canonical UTF-8 JSON of the sorted immediate entry tuples [name,kind] (kind file/directory/symlink/other), so additions/deletions are observable. An absent resolution probe is presence absent with hash null and is rechecked for continued absence. Entries are unique by kind+location, ordered lexicographically by kind then canonical location. SDK/adapter versions also remain visible in tool_versions. No secrets or file contents appear in identity.

The identity aliases array records each differing observed-to-baseline mapping as observed_file_uri/canonical_file_uri, ordered by observed URI, including safely expanded absent endpoints. Observed URIs preserve native dot segments losslessly and serve as output/conflict keys, never as the authority for replay. Each immutable observation retains its original native absolute route alongside its content identity, baseline endpoint and completed hops, including observations copied during warm SDK preparation. Recheck every original route and every old hop independently, even after another check fails; neither URI reconstruction nor old-hop checks alone can replace original-route replay.

For normalized legacy routes, changed_inputs retains the observed alias location. Its external canonical_file_uri is then an absolute normalized observed URI, which need not be a realpath; this does not change the canonical endpoint meaning of present input baselines. For a native route containing meaningful dot segments, changed_inputs uses the original baseline canonical or safe absent endpoint, never the newly retargeted endpoint or a lexically collapsed route. For example, alias/../core resolving to actual/core reports actual/core on change, and absent actual/missing appearing reports actual/missing. External baselines retain their actual absolute endpoint URI. INPUT_CHANGED uses the same location projection and has no repository path for an external endpoint. An unrepresentable truthful location remains unknown/incomplete; do not fabricate a repository path or invalid JSON. If a raw policy route has no acquired physical baseline, retain its accepted-byte policy hash and explicit observation-failure or policy-rejection diagnostics, but withhold the unproved identity location. Rejected policy starts no additional physical acquisition. Private analyzer metadata may include richer per-fact provenance; it is not silently substituted for missing input evidence.

Acquisition refusals retain detached operation, actual attempted resource or verified failed component, safe reason and recovery action. They do not create native observations or absence. Otherwise indistinct content-read refusals use INPUT_READ_FAILED; known route, kind and listing failures retain their specific classifications. Source and search coverage keep their own logical gap keys, while messages identify the truthful physical resource. Only dependent discovery and exact required unknowns receive those details, preserving each original project, path and pointer. A listing refusal can retain genuine directory-kind proof without claiming a successful inventory. Exact required targets keep their existing deduplication, proof reuse and precedence; skipped cancellation creates no refusal and no retry is issued for diagnostics.

Recheck every recorded input and every traversed corpus inventory before returning. Changed/appeared/disappeared entries are changed_inputs, and INPUT_CHANGED makes analysis incomplete. Every invocation resets rechecked to false. Each failed original row or old hop emits INPUT_RECHECK_FAILED with detached operation, actual safe resource, refusal reason and recovery; continue every remaining original attempt in order without a second pass or diagnostic probe. An optional fixed Inspection collector appends synchronously and cannot mutate or reenter the ledger; without collection the first original exception and stack propagate after traversal. Any failure leaves rechecked false, including failure after an earlier successful replay, and makes the report incomplete. This is observed consistency, never an atomic snapshot; atomic_snapshot is always false. Tracking only positive reads is insufficient because newly created missing targets and corpus files change the outcome. Hashing uses exact bytes and filesystem names, not reserialized YAML or edited policy normalization.

Normalized output paths use /, no empty/. /.. segments, with ./ as the sole root-prefix exception, in accordance with the path matrix. File source/input positions cannot use a directory prefix. Canonical URI encoding and case/Unicode rules follow the matrix. Module/subsystem catalogues, node neighbors and projects sort by ID, path sets by normalized path, candidate pairs by project then context, facts by source then range then kind/specifier/target, diagnostics by path/range/code/rule_pointer/project/message (null before strings). Ties deduplicate exactly identical values, not distinct edges. Init paths keep fixed architecture.yaml then ARCHITECTURE.md order. Sets in the plan normalize duplicate entries; deterministic ordering does not authorize truncation.

## Safe init, including partial outcomes

Dart is the default; optional --template dart is accepted; other templates are usage errors; --dry-run is a boolean, --policy is forbidden. Other writes/overwrite options are unsupported. planned_paths always lists exactly architecture.yaml then ARCHITECTURE.md. dry-run includes both complete planned_files contents in that order; normal invocation uses an empty planned_files array. The template changes comments, not semantic policy fields.

The schema_version 2 init filename enum contains architecture.yaml and
ARCHITECTURE.md. ARCHITECTURE_AGENT.md is not an output name or alias.

Before writing, list the selected root without following child links and check
both fixed output names using ASCII-case-insensitive comparison on every OS.
Any matching entry (file, directory or link, including a dangling link) is a
conflict. This conservative init-only rule also refuses architecture.md on Linux;
it does not change case-sensitive policy paths or corpus identity. Return the
canonical planned target in conflicting_paths and diagnostic path; identify the
actual existing entry spelling in the diagnostic message. Dry-run performs these
checks without creating or opening output files. Existing ARCHITECTURE_AGENT.md is not
an output alias: leave it untouched, without migration, deletion or merging.

outcome planned: dry-run true, no created/residual/conflicting paths. outcome created: dry-run false, created_paths contains both files, residual_paths empty. created_paths means files whose exclusive creation succeeded during this invocation, even if they were subsequently removed. residual_paths identifies created paths still present, or whose presence cannot be confirmed, after failure; successful output files are not "residual". A path may have been replaced since creation and must be inspected manually.

outcome conflict: an existing target was found before writing; created/residual empty, conflicting_paths names existing targets. A race causing exclusive-create conflict after an earlier successful creation instead returns rolled_back or partial, with conflicting_paths allowed to identify the raced target. The legacy outcome rolled_back means no created path remains after failure, including failure before any creation; it does not imply automatic deletion. outcome partial means at least one created path remains or cannot be confirmed absent; residual is a subset of created. Init never automatically deletes created paths after failure. Report INIT_WRITE_FAILED and INIT_ROLLBACK_FAILED for residual paths, retaining those legacy diagnostic names for compatibility. Dry-run still checks target conflicts and reports conflict/2, with planned contents for inspection. Crash atomicity and protection against concurrent path replacement are not promised; no JSON output is promised after forced termination or broken stdout.

If the root cannot be accessed before a plan can be prepared, init error/2 has null payload and diagnostic, policy_path/hash null. Otherwise all operational init failures return the outcome payload. This explicitly separates pre-operation errors from attempted writes.

## Export has a separate transport

export --format mermaid [--out PATH] [--overwrite] never writes JSON to stdout. --overwrite without --out is usage_error/64. --format is required; only mermaid is supported. Successful stdout export: complete Mermaid text plus LF, exit 0. Successful file export: stdout empty, file contains that same text. No analysis runtime/adapters are needed; installation prerequisites remain as specified in compatibility/delivery.md. Existing output is rejected without explicit overwrite; failure is error/2. Before writes, reject intermediate links/non-directories and final links/nonregular files as exposed by dart:io. For an explicitly requested overwrite of an existing ordinary output, compare its filesystem identity with the selected policy after resolving the policy route through links. If they identify the same file or distinct identities cannot be established, refuse before opening the output for writing: error/2, EXPORT_WRITE_FAILED, with normalized out as its diagnostic path and the previously admitted policy identity and warnings retained. A distinct ordinary output is overwritten in place. Exclusive creation, type and identity checks, and opening are separate operations; concurrent path replacement is outside the supported working-copy model. An unreadable or nonregular policy target is a read failure with error/2 and POLICY_READ_FAILED; cancellation during loading is error/2 and POLICY_LOAD_CANCELLED without an output write; policy parsing or validation failures are invalid_policy/2. Argument failure is usage_error/64.

stderr is empty when export has no diagnostics. Otherwise it contains exactly one export-diagnostics schema JSON object plus LF, with no interleaved human logs. This applies to success warnings and errors. On any reported error stdout is empty; render and validate in memory before writing stdout. Identity refusals preserve the selected policy and existing output bytes under the ordinary-working-copy model. A write failure after admission does not guarantee preservation of the old output. payload has format mermaid (null if format not recognized) and out normalized root-relative (null for stdout or unavailable parsing). command is export, warnings status ok/0. Consumers must not expect an ordinary public-result on this channel. These guarantees cannot prevent partial bytes if the OS terminates the process or the output stream itself fails mid-write.

## Policy examples

Experimental current-source version 2 policies admit an optional ordered
`examples` list. Omission and `[]` perform no example comparisons. Each closed row
requires `from`, `to` and `expect`; its only optional key is `reason`. The local
closed target is exactly `{path: <file>}`. Both files use the existing portable
repository-relative lexical path grammar and exact-file normalization: separators,
NFC and dot segments normalize, case is preserved, directory intent and root
escape reject. No file needs to exist and no example target is acquired.

The exclusive other closed target form is `{dependency, specifier?, target_file?}`.
`dependency` uses the bound format's exact use-selector vocabulary; the shipped Dart
format admits `package:<name>` and `dart:<name>`. The parsed schema shares one
`$defs.useSelector` across equivalent allow/deny, entrypoint and reachability
consumers. `specifier` is an exact nonempty decoded string: whitespace, separators,
dot segments and Unicode spelling are not normalized. `target_file` uses the same
portable exact-file normalization with no escape above its namespace. Its namespace
is the selected package's packageUri library, the selected SDK root (for example
`lib/io/io.dart`), or the selected embedder library (for example `ui/ui.dart`),
as applicable. These independent declared facets assert no resolution, existence,
provenance or compiler fact; Plan never guesses them from a URI.

`expect` is exactly `allowed` or `denied`. Only a denied expectation may include a
nonempty string `reason`, compared exactly to the existing principal decision
reason; there is no additional reason registry. Shape and lexical errors reject on
all load routes with the existing admission diagnostic and original invalid field
pointer. Older loaders reject the new key: upgrade the executable before opting in.
Policy version 2 and public JSON2 remain unchanged.

Only `validate` and common `Inspection.check` enable assertion evaluation. After
successful base semantic admission, one synchronous pass evaluates every row once
against that candidate Plan, before local contract probes and publication. A base
failure retains precedence. Rows and YAML state remain admission-local, without
Plan storage, cache, reread, async boundary or deferred work. Other read commands
admit the same shape and skip comparison, allowing queries and export despite a
failed assertion. Existing byte acceptance, hash, cancellation and check policy
observation boundaries remain in force.

Each local row calls the same exact-file permission operation as `allows --paths`,
consuming its classified endpoints and decision together. Scope and exclusion
precede ownership; same-owner, direct grant, local layers and exact target-public
membership retain their existing order. An excluded, outside-scope or unowned
endpoint is unevaluable as `undetermined/ownership_unknown`, even for an expected
denial. A known decision matches only when its verdict and any asserted reason
match exactly. A denied expectation without a reason accepts any known denial.

For a named row, classify the exact source once through scope-aware Plan ownership.
An unavailable source is `undetermined/ownership_unknown` and is unevaluable even
when the named key would be denied for an owned source. The same shared named
predicate applies foreign ownership, name, target-file and exact literal rules in
that order. An earlier decisive denial needs no later facet. A reached active
literal rule with an omitted specifier after an allowed target is
`undetermined/external_specifier_unknown` in example mode only; earlier file
uncertainty remains `undetermined/external_target_unknown`. Default actual-use
callers retain their existing semantics and independently acquired evidence.

A known independent literal denial with an unavailable earlier file decision is
still denied: bare denied passes and allowed mismatches. A reason pin on that
partial input is unevaluable, including when its text matches the known literal
reason. The message retains actual denied, the independent literal reason and
its policy pointer, and explicitly states that the priority reason is unknown.
Fully determined inputs compare the exact principal reason normally.

Collect one `POLICY_EXAMPLE_MISMATCH` per known disagreement and one
`POLICY_EXAMPLE_UNEVALUABLE` per row with an undetermined decision or unavailable
asserted priority reason. Each error's `rule_pointer`
is its original `/examples/i`; the message includes expected verdict/optional
reason, actual verdict/reason, the unavailable endpoint and lexical ownership
status when applicable, and the governing decision pointer when known. The
selected YAML is the existing envelope `policy_path`; no source range or project
applies. Complete the pass despite earlier failed rows, then reject through the
existing `invalid_policy`/exit 2 boundary with no Plan. Validate retains a null
invalid-policy payload; check retains its invalid-policy report and accepted policy
identity, with no corpus traversal or adapter opening. Passing examples continue
ordinary inspection and never create facts. Default JSON2 and explicit text expose
the same errors through the existing fields and renderer.

## Optional current node occupancy

Version 2 policies admit optional `structure`, a closed object with optional
`occupancy`, `discovery`, `routes`, `required_files` and `forbidden_paths`.
Occupancy is a closed object with optional `nodes` and `owns` arrays. Entries use the
module identifier grammar and must reference existing module IDs, never subsystem
IDs. Empty objects and empty arrays are valid and inactive. Unknown fields and
malformed values fail `POLICY_SCHEMA_INVALID` at the original field/element
pointer. Unknown module references fail `UNKNOWN_NODE_ID` at
`/structure/occupancy/nodes/N` or `/structure/occupancy/owns/N` before
contract/source/SDK acquisition. Repeated node selections retain their first
original selection pointer; owns selections deduplicate IDs while retaining all
selected original declarations. Published Plan
selection containers are immutable. Older binaries require an upgrade before
opting in; policy versions and JSON2 remain unchanged, with no migration writer.

A selected module passes node occupancy when a recognized regular current source
in the existing canonical corpus has that unique Plan owner and its actual
observation dependencies are eligible. Compiler-context admission is independent.
Directories, data files, and sources belonging to another owner do not count.
Without a witness, complete coverage of every relevant owns domain produces a
`STRUCTURE_NODE_EMPTY` violation. Unfinished traversal, read/identity failure,
source-scope gaps, intersecting exclusions or conflicting original observations
withhold absence and produce a `STRUCTURE_UNAVAILABLE` unknown instead. An empty
owns domain has complete absence without a source scan. No source outside scope
is read for this obligation. An independent admitted witness proves occupancy
despite unrelated gaps; completed independent negatives survive sibling failures,
cancellation and SDK preparation failure.

Node diagnostics use the first original selection pointer and null path,
project_id and source_range because the obligation names a module rather than a
particular file or compiler project. Existing diagnostic ordering/deduplication,
source/analyzed/edge counts, replay and incomplete-before-negative status apply.
No JSON2 field is added. Omitted or empty structure adds no structural findings
or native acquisition and leaves ownership, public permissions and pure queries
unchanged. Each ID in `occupancy.owns` selects every original owns occurrence
of that module. The loader normalizes each occurrence once before path-set
sorting, deduplication or same-owner prefix minimization; published provenance
retains its normalized exact-file/directory intent and original `/nodes/N/owns/M`
pointer. Repeated selections of an ID add no obligations, while repeated owns
occurrences each remain independently attributed. This provenance never grants
ownership: the existing minimized Plan owner predicate is the sole classifier.

Each selected original occurrence needs a qualifying current source of its owner
matching its own exact/prefix path. Only `a/x.dart` fills `a/`, leaving both
occurrences of `a/b/` empty. A qualifying `a/b/y.dart` fills all three. Without a
witness, complete relevant source coverage produces `STRUCTURE_OWNS_EMPTY`;
dependent gaps or conflicting observations produce `STRUCTURE_UNAVAILABLE`.
These findings use each original owns pointer, normalized logical path, null
project_id and null source_range. Duplicate normalized paths share witness and
coverage computation without collapsing original pointers. Node and original
obligations remain independent, including positive witnesses under sibling gaps.
These current obligations compose with the opt-in required-file and finite
forbidden-path assertions specified below.

`structure.discovery` is a closed mapping keyed by project-chosen identifier.
Each profile is a closed object requiring `project`, `bindings`, `scope`,
`exclude`, and nonempty `source_roots`. `project` selects an existing Dart
project; `bindings` selects finite normalized registered roots in that project,
possibly none. Registration-only bindings are valid. `scope` contains explicit
directory-prefix paths; `exclude` is independent of ordinary source exclusion.
A profile's optional `exclude_directory_basenames` applies only to its own
search and discovered endpoint purposes. Registered expected probes retain
their independent exact native demand, including inside a pruned region.
`source_roots` contains literal package-relative directory paths without defaults.
Original first normalized source-root pointers are retained. Selected bindings
authorize exact expected MAIN/root endpoint proofs independently of broad
search bounds/exclusions, granting no search or source descent. Frozen endpoint
purposes retain their actual search-admission provenance: expected probes cannot
enter or repair the bounded observed set. Invalid references
fail before local contract/native acquisition at the exact original field or
array element. Profiles reference the actual immutable admitted bindings.

For Dart/Pub, regular no-follow `pubspec.yaml` plus any existing configured
source-root endpoint establishes a candidate. Directory, file, link and supported special entries
all participate in detection; only a real directory is valid. Inspect the current
inventory before child order and prove actual endpoint/route kinds separately.
Nested roots require their exact endpoint. Expected source roots are checked
even when detection fails. Stable typed impossible continuations are known
invalid; no terminal absence is fabricated. Forbidden links are known invalid
and retain unknown hidden targets, without link-target/content reads. Linked
MAINs are not regular candidates; exclusion can therefore leave an exact-set
mismatch even when another native role permits that alias.

Compare selected roots and observed candidate roots as exact sets. Independent
`STRUCTURE_PACKAGE_MISSING` and `STRUCTURE_PACKAGE_UNEXPECTED` violations retain
the original profile pointer, logical package root, project and null range.
`STRUCTURE_SOURCE_ROOT_INVALID` uses the original source-root selection pointer
and actual endpoint or failed-prefix path. Unfinished relevant search or raw
conflicts withhold unsupported absence as `STRUCTURE_UNAVAILABLE`; observed
independent extras and invalid roots remain negatives. Intentional excluded
regions are empty discovery domains, while full-source exclusion gaps cannot
prove source absence. No metadata purpose enlarges C or compiler admission.

Current inventories serve independent source, discovery and pending-prefix
purposes in one progression. Completed-prefix facts come from finished actual
work, preserving independent children through cancellation. Delivered
cancellation stops later issuance, finishes/classifies issued observations and
still performs final replay. A private structural kind witness claims no bytes;
typed absence keeps the existing public absent baseline. The sole ledger admits
consistent kind/content refinement, keeps sticky base/content conflicts and
exposes affected original routes even without project IDs before structural
coverage. Every original and old hop replays independently after handle
retirement, including after an earlier failure. Structural no-follow replay
stops before a new forbidden link target; ordinary native alias rights are
unchanged. No public wire kind or JSON2 field is added.

Version 2 policies accept `exclude_directory_basenames` at the root for
ordinary source acquisition and independently in each discovery profile.
An omitted or empty array adds no work. Each element is a case-sensitive
portable single component in exact NFC spelling. Empty strings, `.` and `..`,
path separators and nonportable components are rejected at the original element
pointer. Once a parent inventory proves a matching directory at or on the route
to a selected scope, that purpose ends before acquiring the directory itself.
The repository root `./`, files and links keep their existing admission rules.
Other purposes can continue through the same directory. A confirmed cutoff
keeps its directory-prefix shape for coverage, withholds ordinary full-domain
source evidence and closes the affected discovery or forbidden search region.
Already reached cutoffs survive cancellation and use the original parent
inventory for independent replay. Policy-only path queries and JSON2 stay
unchanged. Upgrade the CLI before using the field.

A profile's selected expected roots and actual discovered candidates demand MAIN
facts before SDK preparation, independently of selected declaration sections.
They introduce neither registration nor permissions nor compiler/source admission.
The existing strict synchronous reader shares one logical MAIN decode across
these roles, retains compact facts through later section/SDK failures and releases
raw bytes/YAML before its next yield. Structural-only demands select no companion.
The [ordinary declaration selection](#selected-package-declaration-rules), through
an active dependency_overrides rule or central declarations, selects the optional
companion. Independent native target routes remain freshly acquired before
project-local compact name reuse.

Each profile is a separate name namespace over its selected actual/expected roots.
A malformed/unreadable document cannot supply a valid name: malformed UTF-8/YAML
and nonmaps are known `STRUCTURE_PACKAGE_DOCUMENT_INVALID`; a valid map with a
missing, nonstring or native-invalid name is `STRUCTURE_PACKAGE_NAME_INVALID`.
Native Dart/Pub syntax reuses the existing declaration-name codec. Distinct valid
names pass and repeated valid native names yield
`STRUCTURE_PACKAGE_NAME_DUPLICATE`, including names rejected by independent
architectural constraints. Unavailable or raw-conflicted inputs yield
`STRUCTURE_UNAVAILABLE` and supply no dependent name/uniqueness proof. Findings
use the actual logical MAIN path, original profile pointer, project and null range.

Optional `name_format` is a closed object requiring nonempty `first` and `rest`
arrays. A character token is exactly one Unicode scalar or a three-scalar
ascending range whose middle scalar is `-`; surrogate scalars are invalid. Range
ordering is semantic validation beyond the schema's token shape. Optional closed
`segments` requires a single-scalar `separator` and nonempty `first`/`rest` lists.
Split by that exact separator into nonempty segments; primary lists constrain the
first segment and the segment lists constrain each later segment. No separator
means ordinary first/rest matching, so explicitly permitting `_` in rest admits
`a_` and `a__b`. No arbitrary regex or project-specific vocabulary is inferred.
`STRUCTURE_PACKAGE_NAME_FORMAT` points at the original `name_format` field.
Optional `forbidden_names` is a finite list of nonempty exact strings, with first
duplicate pointers retained. Each match independently yields
`STRUCTURE_PACKAGE_NAME_FORBIDDEN` at that original element. Omission of both
fields imposes only native validity and namespace uniqueness. Unrelated profiles
and projects are never compared.

Physical package identity is the actual canonical package directory paired with
canonical MAIN, never dirname(canonical MAIN), bytes, inode or normalized spelling.
Native root proof runs once per requested project/logical root; MAIN proof reuses
its selected document transaction. Distinct logical roots in one profile claiming
one pair yield `STRUCTURE_PACKAGE_IDENTITY_DUPLICATE` at the original profile,
logical package root, project and null range. Repeated compatible references in
other profiles/projects share facts without merging registration permissions.
Equal bytes or hardlinked MAINs in different canonical directories remain distinct;
a shared canonical MAIN alone also does not collapse distinct directories.
Unavailable/conflicting identity withholds dependent proof. Actual no-follow
refusals and ordinary supported aliases retain their own facts and original replay;
native alias admission cannot repair the realized discovery set. Literal placement
consumes the qualified membership relation described below.

## Factual package membership

A discovery profile may additionally select closed `membership: {scope?, exclude?,
source_roots?, contains_owners?, declaration_presence?, placements?, singular?, non_role?}`. Omission adds no membership
sweep, index or findings. An empty object enables only unique file membership.
`scope` and `exclude` are literal repository exact/prefix paths; absent scope
selects the union of the selected configured package source roots. Explicit scope
selects only that subset and cannot establish whole-root fullness. Exclusions
subtract from this domain. `source_roots` is a finite subset of this profile's
already configured normalized root keys, defaulting to all. Each
`contains_owners` entry is exactly `{root, owner}`: root references one of this
profile's selected original binding objects; owner references an existing module.
Original occurrence pointers remain distinct. `singular` defaults to false;
`non_role` is a finite list of selected binding roots, meaningful only with
singular true. Invalid references, escapes and closed-shape errors reject before
acquisition. No option creates a registration, declaration role or permission.

The profile's explicit project/binding/source-root/path selection partitions its
membership domain independently of compiler contexts. Join C only with actual
admitted no-follow directory endpoints and native canonical package-directory/MAIN
identity after the sole raw-conflict gate. Canonical native spelling is not
rewritten. A logical prefix qualifies membership only with these actual facts and
C's existing source admission. Retain all applicable package/source-root relations:
two known relations yield `STRUCTURE_MEMBERSHIP_AMBIGUOUS`, with no nearest-root
winner; no relation in a complete selected domain yields
`STRUCTURE_MEMBERSHIP_UNMAPPED`. One known relation plus an unfinished competitor
is `STRUCTURE_UNAVAILABLE`, not unique. Membership never removes C or alters
compiler candidates. Literal membership does not require a valid native name;
unavailable or invalid name findings remain independent.

Actual owner membership requires a qualifying uniquely owned current source with
one proved package/root relation. A registered static role or a source in another
package cannot satisfy `contains_owners`. A known positive witness survives
unrelated gaps. Complete relevant absence yields `STRUCTURE_OWNER_MISSING` at
that original contains occurrence; incomplete root/source/membership proof yields
`STRUCTURE_UNAVAILABLE`. Full-root absence requires actual ordinary source
coverage. Ordinary Plan exclusions are unobserved gaps unless explicitly aligned
with membership exclusions; a completed ancestor cannot hide them.

Many owners are valid by default. Selected singular attribution first rejects any
known unowned/nonsingular member as `STRUCTURE_ATTRIBUTION_OWNER_INVALID`.
Unfinished relevant membership then remains `STRUCTURE_UNAVAILABLE`; complete
empty membership is `STRUCTURE_ATTRIBUTION_UNMAPPED`. Only after these prerequisites
may a configured `non_role` binding waive attribution, including A+B with
individually valid owners. Otherwise exactly one distinct owner is required;
several owners yield `STRUCTURE_ATTRIBUTION_AMBIGUOUS`. The exemption waives
neither contains-owner nor original declaration roles. Singular findings point to
`membership/singular`, file relation findings to `membership`; all retain the
actual logical file/root, profile project and null source range. Existing JSON2
counts, deterministic sorting/deduplication, independent findings, final replay
and incomplete-before-negative status apply.

The optional `declaration_presence` array contains closed records
`{root, owner, main_required}`. Root resolves to this profile's selected original
normalized binding; owner is an existing module; main_required is a list of native
Pub dependency names, using the existing concrete codec syntax. Names retain
their first original element pointer within each record. Empty lists add no MAIN
section demand. Admission checks all fields and references before native work
and freezes them with the Plan.

Each record with a nonempty `main_required` demands raw MAIN facts upfront,
independently of its later condition, registration role or source/SDK success.
A qualifying unique current source of its owner in this exact package proves the
condition true. Complete relevant membership without that owner proves it false.
Otherwise the condition is unknown.
For each configured name actually observed in MAIN or an independently selected
companion, complete absence of that owner yields
`STRUCTURE_DECLARATION_WRONG_OWNER` at the original main_required element and
actual occurrence path/project/null range. Unavailable membership or an existing
unavailable native role supplier yields `STRUCTURE_UNAVAILABLE`; membership does
not confer native permission. Complete no-owner membership makes only required
absence inapplicable. Non-role exemptions waive neither obligation.

When the condition is true, an actual MAIN occurrence in any of dependencies,
dev_dependencies or dependency_overrides satisfies the conditional required
presence. A companion occurrence or another binding/root never fills it. Absence
requires finished raw membership for all three MAIN sections; known absent/null
or nonmapping sections are empty for this selected raw predicate, while failed,
unreadable or unfinished mappings provide no absence proof. A missing required
name yields `PACKAGE_DEPENDENCY_REQUIRED_MISSING` through the same Plan primitive
as exact-section requirements; unavailable condition or MAIN proof yields
`STRUCTURE_UNAVAILABLE`, at that first original element and requested MAIN path.
The native-validation completeness facet stays independent: a selected original
native rule still reports an invalid-section unknown for a nonmap. Both facets
reference one primary section/name/occurrence index with explicit MAIN/companion
origin. No second union name set is retained. The structural selection adds no
contains-owner assertion, static role, permission, registration or companion read.
Existing section-specific required, override, allowed-binding, role, path and
access decisions keep their precedence and independent findings.

## Literal current-file placement

Version 2 policies admit `structure.routes`, a closed catalogue keyed by route ID.
A literal route is exactly `{path, match}`: `path` is a relative directory,
including explicit `./` for an entry/root route; `match` is `parent` or `subtree`.
The exclusive template alternative is `{template, match, coordinates, shapes,
allowed_tuples?, leaf?}`. `coordinates` maps project-defined IDs to
`{format, forbidden, values?}`. `format` uses the same finite character/segment
vocabulary as discovery `name_format`, but is an independent grammar; `forbidden`
is a finite string list and optional `values` is a finite allowed string list.
Coordinate values must also be canonical portable single components. No project
role, route word, leaf or source directory is built in.

`shapes` is a nonempty map of IDs to `{required, optional, absent}` lists that
partition all declared coordinate IDs exactly once. Template placement rows
supply `shape` and `coordinates` (a map of actual string values). Every required
coordinate is present, absent coordinates are forbidden and optional coordinates
may be omitted. Optional `allowed_tuples` is a finite list of complete permitted
value maps, omitting absent components; each tuple must itself fit an admitted
shape. Supplying fields of the other route form, unknown references, malformed
templates, invalid values/shapes or disallowed tuples fails before acquisition
at the original field/reference pointer.

Templates contain finite portable components normalized once at admission.
Literal `..` components are forbidden in templates, including cancellation of
a substituted component. Empty text and empty interior components/repeated
slashes are rejected; one trailing slash is permitted. Explicit `.` and `./`
remain entry/root forms. Legacy literal paths retain their existing normalization. Template tokens are whole components `{coordinateId}` or `{package.name}`.
Only the native-name atom additionally permits a literal prefix/suffix within
its component, such as `{package.name}.dart`. An omitted admitted coordinate
removes its whole component. Literal `path`/`special_path` fields retain their
existing portable path normalization and never interpolate braces. No escaping,
regular expressions, arbitrary interpolation, callbacks or acquisition templates
are supported. Modules optionally declare `routes: [routeId]`; these references
grant neither ownership nor access and add no query fields. Unknown catalogue
references fail `UNKNOWN_ROUTE_ID` at their original reference.

A profile's membership optionally selects `placements: [{root, rows, leaf_exceptions?}]`.
Each root resolves to that profile's original selected binding, with at most
one group per binding. Each row is closed `{owner, route, source_root?,
special_path?, special_template?, shape?, coordinates?, occupied?}`. Owner must be a module
that explicitly declares the route. Literal-route rows cannot supply shape or
coordinates. `special_template` is exclusive with `special_path` and uses the
same bounded template representation and declared coordinate vocabulary.
An omitted source root uses the package base; a supplied root must belong to the
membership selection's configured source-root keys. Unknown owner/binding
references retain `UNKNOWN_NODE_ID`/`UNKNOWN_PACKAGE_BINDING`; duplicate groups
fail `POLICY_SCHEMA_INVALID` at the later root. Invalid paths or source-root
bounds fail `POLICY_PATH_INVALID` before contract/source/SDK acquisition.

Complete repeated assignments and equal same-owner/package effective addresses
fail `STRUCTURE_PLACEMENT_COLLISION` with one finding at each conflicting original
row pointer. Address comparison normalizes the package/source base first;
normal directory and exact special-file addresses have distinct kinds. Static
comparison spans profiles sharing the original binding. Post-native comparison
also uses qualified canonical package directory together with canonical MAIN
identity and package-relative address, preserving logical paths, projects,
permissions and original rows independently. Unavailable native identity/name
withholds only its dependent comparisons. A parent/subtree intersection at
distinct addresses is permitted and actual files remain the cardinality arbiter.

An optional template-route `leaf` names a declared coordinate that appears as a
whole template component at least once. Its placement value comes only from
`coordinates`; omission is semantic null when the selected shape allows it.
The same coordinate format, forbidden and allowed values apply. No leaf name,
role, terminal position or single-occurrence layout is built in. Routes without
`leaf` retain their existing behavior, including literal routes.

Before Plan publication, group all participating original rows by the original
selected binding (and its project), source-root selection including package-base
null, route catalogue entry and every canonical non-leaf value or absence.
Profile and shape labels are not group dimensions. Special rows participate
when their route declares a leaf. A single owner must have one consistent
nullable leaf in a group; conflicting assignments yield
`STRUCTURE_OWNER_LEAF_CONFLICT` at every original conflicting owner-row pointer.
This check precedes dependent group cardinality; repeated complete placements
retain their separate collision error.

A consistent singular-owner group requires null or an exact declared structural
exception. Several owners require distinct nonempty leaves; an invalid singular
or shared partition yields `STRUCTURE_OWNER_LEAF_INVALID` at the offending rows.
These declarations grant no ownership: actual files still require the unique
existing `Plan.owner` result. Different bindings, source selections, routes or
non-leaf values remain independent; native aliases do not merge static groups.

A placement group optionally declares `leaf_exceptions`, an array of closed
`{owner, route, source_root?, shape?, coordinates?}` assignments. They inherit
the group's selected binding/project and reuse the same owner-route permission,
source-root, shape and coordinate admission as rows. The route must participate
and the assignment must supply its concrete nonempty leaf. Special-file fields,
templates and occupancy conditions are forbidden. Exceptions are policy
references, never placement rows or source-presence/permission grants. Only a
consistent singular declaration group with that exact owner, source selection,
route and complete coordinate assignment consumes an exception. Shared,
conflicting and absent groups cannot consume one; every remaining exception
produces `STRUCTURE_LEAF_EXCEPTION_UNUSED` at its original exception pointer.
Usage depends only on the complete Plan declarations, so current source absence,
source failures or later delivered cancellation cannot change it. Runtime exact
prohibited-path exemptions remain stateless subtraction with no usage duty.

Static grouping and exact exception indexing take O(rows + exceptions + total
coordinate width), with one grouping of each original declaration and no native
work, rendering or owner classification. Mutable validation indexes end before
publication; immutable original exception references remain separate from rows.
Leaf diagnostics use the existing policy/check boundary with no invented native
path, project or source range.

For each current C file in a configured group's selected membership domain,
require one qualified actual package/source root and a unique owns owner.
Known failed membership retains its negative; unavailable membership withholds
dependent matching. Render each original row once from its package or selected
source base. Only the qualified observed native name can fill `package.name`;
an unavailable/invalid name never becomes a binding-selector or dirname guess.
A normal parent route compares the immediate file parent; subtree routes admit
descendants. Exact special addresses are subtracted before normal owner matching.
Special cardinality counts every applicable claim at that exact address before
checking its expected owner; a wrong-owner special cannot fall back to normal.
Normal rows select the actual owner before cardinality.

Emit `STRUCTURE_PLACEMENT_UNOWNED` for an unowned current file,
`STRUCTURE_PLACEMENT_UNMAPPED` for zero matching rows and
`STRUCTURE_PLACEMENT_AMBIGUOUS` for multiple rows. Findings identify the original
group, actual logical file/profile project and null range. A possible unresolved
name-dependent match emits `STRUCTURE_PLACEMENT_UNAVAILABLE` at its original row
and actual file; unrelated known negatives survive. A known exact special claim
of a foreign owner remains `STRUCTURE_PLACEMENT_UNMAPPED` even with an unresolved
competitor: absence or collision of that competitor cannot make the selection
valid. Multiple known exact claims remain ambiguous; a possible special can still
replace a normal ambiguity. Collision findings use each
original row and its logical effective address/project, with null ranges. Empty
row groups still check current files; omitted/empty placement selection adds no
matching work. `occupied` is an optional boolean, default false, selecting only
that canonical row. Any subset of normal and exact special rows may be selected;
there is no group override. Leaf exceptions forbid this placement-only field.
Unselected future rows assert no presence, required file or occupancy.

A selected canonical placement needs its own recognized current source uniquely
matched to that exact rendered row, with the correct owner and actual selected
package/source-root membership. A different row, wrong owner/package/root,
non-source or deeper file under parent matching cannot fill it. An exact special
source fills only its special row, never an ordinary row. Selected specials need
their own C witness; extensionless required files are not implicitly C or selected.
Qualified unique positives survive independent incomplete domains. Without a
witness, complete relevant source-root traversal, membership and placement facts
produce `STRUCTURE_PLACEMENT_EMPTY`. Unavailable or ambiguous membership and
applicable competing placement candidates withhold only dependent absence and
produce `STRUCTURE_UNAVAILABLE`; an independent complete empty row remains
negative. Known special subtraction and known unmapped deeper files do not block
ordinary emptiness. Selected pending-name rows remain unknown without a guessed
address. Known invalid rendering retains its principal `STRUCTURE_PLACEMENT_INVALID`
and adds neither an empty finding nor a fabricated pending result. Occupancy
findings use the original row pointer (not `/occupied`), resolved logical address
or null when pending, selected profile project and null source_range.

Immutable invocation declarations retain original rows, qualified package facts
and one total address result: resolved portable address, pending unavailable name,
or known invalid portable address with reason. A native name remains a native
fact even when its rendered address is nonportable. Plan prepares each
name-independent logical address once at its immutable FilePlacementGroup owner. Static collision validation and runtime declarations
reuse that same typed result. Pending name templates render only after a
qualified actual name is available; their sole actual result belongs to the
invocation. Prepared policy addresses prove no physical identity, presence or
permission. Static invalid addresses reject at their original owning policy
field before publication. After acquisition,
known invalid rows emit `STRUCTURE_PLACEMENT_INVALID` at the original row pointer,
actual selected logical binding root/profile project and null range. No fabricated
nonportable target is reported. Invalid addresses never enter the pending-name
index; they neither abort reporting/replay nor add native probes. File facts refer
to these declarations and the sole MembershipFileFact/root; empty packages still
publish their declarations. Native identity/root/name and per-domain completion
facts are compiler-neutral values: no YAML, Pub-section or analyzer object is
required by placement. Existing compiler membership, grants and counts remain
separate. Always and the existing three-valued has-current-owner predicate are
the only current activation semantics; exact presence is an assertion, not a
condition. Acquisition/native/membership/placement remain closed owning forms:
no name/owner gating of acquisition or native demand, no placement/occupancy/
required-file gating of membership, and no resolved-placement self-selection.

Placement adds no probes, walks, reads, ownership classifications or query I/O.
One invocation binding/identity view and shared path/exact indexes join C once;
unavailable name components share bounded trie branches. Index/build state ends
with construction; compact immutable facts live only through assessment/report.
Future A/C consumers must reconcile their accepted selectors, completion and
diagnostic semantics under H-001 before depending on this handoff. No A approval
or TypeScript platform acceptance is asserted.

## Exact required files

Version 2 policies admit optional `structure.required_files`, a closed list of
`{project, root, path|template, kind?, owner?, in_corpus?, public?, when?}`.
`project` selects an existing project; `root` selects its registered package
binding, preserving that original binding object and every list-row pointer.
Exactly one package-relative literal `path` or finite `template` is required.
Literal paths use exact-file normalization. Templates reuse the existing shared
component grammar (including its optional trailing slash), permit only
`{package.name}`, and validate the rendered output as an exact file. There are no
coordinates, expressions or acquisition masks. `kind` is optional and accepts
only `file`; omission also requires a regular file. Static invalid exact addresses
reject before acquisition. Static addresses are prepared once per distinct admitted
binding/address representation and shared by original rows. Name-dependent
addresses render only from the actual qualified native MAIN name and identity;
unavailable/invalid native names remain unknown. A valid native name whose rendered
address is nonportable yields `STRUCTURE_REQUIRED_INVALID` at its original row,
selected binding root/project and null range, without probing a guessed target.

`owner` optionally selects an existing module. `in_corpus: true` independently
requires exact current C membership. `public: true` requires explicit `owner`
and exact membership in that module's existing public list. `false` and omission
select no additional corpus/public assertion; neither means a negative assertion.
The condition owner and optional file owner are independent. Omitted `when` or
`when: always` is unconditional. The only conditional form is
`when: {has_current_owned_source: {profile, owner}}`: its existing discovery
profile must select membership and the same original project/binding. A unique
qualified current source owned by that module activates the obligation, even
with an unrelated unfinished domain. Complete membership in the selected package
domain makes the obligation inapplicable when it proves that the named owner has
no qualifying current source there, even if another owner has current sources.
Otherwise activation is unknown. Planned roles, public declarations, probe-only
entries and physical existence cannot activate it.

After all existing source/MAIN observations join the sole raw ledger and analyzer
handles retire, conditional obligations prepare the existing pure membership
relation once. Only true/always exact targets are probed. Reuse that same immutable
relation in terminal assessment; rebuild it only if optional probes introduce new
raw path/project qualification. The ledger's monotone changed/conflicted-project
set sizes identify that change; they are not a second version or cache authority.
All terminal consumers share one affected-original-path projection per phase.

One transient group acquires each authorized original exact logical target once,
reusing adequate existing no-follow source/kind proof on that same route. New
kind-only probes read no file bytes, follow no interior links and add no C,
ownership, discovery candidates, grants or compiler contexts. An impossible
continuation needs an actual prefix observation plus its independent refused-route
fact; parent inventories cannot invent child absence. Cancellation stops further
optional probes, retains completed independent facts and never skips final replay.
Every actual original row and old hop replays independently through the same ledger.

Active confirmed absence or a proved impossible file/absent/non-directory
continuation yields `STRUCTURE_REQUIRED_MISSING`; an actual nonregular terminal
yields `STRUCTURE_REQUIRED_KIND`. An unavailable route, unknown activation or
unqualified name/address is `STRUCTURE_UNAVAILABLE`. Only a proved regular file
can be checked for selected `STRUCTURE_REQUIRED_OWNER` and
`STRUCTURE_REQUIRED_PUBLIC` assertions. C targets reuse their existing ownership;
other distinct targets use one pure Plan owner query. A scope-hidden, excluded,
unreadable or unfinished facade remains unknown for the corpus facet even when
physically present. A fully completed selected domain with a proved regular
non-source target yields `STRUCTURE_REQUIRED_CORPUS`; confirmed physical absence
remains negative regardless of source scope. Presence-only extensionless files
pass without owner/public/AST/export requirements. Findings retain each original
row pointer, resolved logical path, selected project and null source range.
Late replay changes keep independent negatives and make the report incomplete.
Required-only corpus demand enables the existing source-completion producer;
omitted/empty selections add no native work, report fields or query I/O.

## Configured forbidden current paths

Version 2 policies admit optional `structure.forbidden_paths`, a closed list of
`{profile?, select, comparison?, exempt?}`. `select` is a nonempty finite OR list.
Each branch is a nonempty conjunction of optional `kind: source|main`, module
`owner`, selected binding `root`, exact native `package_name`, catalogue `route`,
original placement-row pointer `placement`, and `path`. An explicit existing
`profile` supplies the original project/native namespace for root, package name,
route and placement references. Source selections using a profile require its
membership selection. MAIN-only branches need no source membership. Route and
placement axes consume previously qualified source placement facts, so MAIN
branches cannot select them. Unknown references and backward fields, including
required-file/occupancy conditions, reject at their original policy pointers
before acquisition. Vocabulary is project data, without Pub-name restrictions on
common lexical predicates.

`path` is a closed nonempty mapping of optional exact repository file `exact`,
directory container `prefix`, nonempty finite `immediate_tokens`, literal
`immediate_prefix`, basename `filename_prefix`, `basename_contains`, and
`suffix`. All supplied axes are AND. Both immediate directory predicates
require `prefix` and check only the first directory below that container.
`immediate_tokens` checks exact names. `immediate_prefix` checks the start of
the directory name against a nonempty string without slash or backslash.
Dots, spaces and glob characters are literal. A file immediately in the container
or a matching directory deeper under another child cannot satisfy the predicate.
`filename_prefix` and `basename_contains` inspect only the final
basename, including descendants of the container. A supplied suffix is
conjunctive. Directory prefixes include their segment boundary: `retired/` cannot
select `retired_extra/`. No regex, callbacks, AST or implicit project vocabulary
is available.

`comparison` is `exact` by default or `unicode_lowercase`, using Dart
`String.toLowerCase` only for lexical predicate/exemption views. Native package
names, owner IDs, original binding/route/placement references and canonical
identities retain their existing comparison semantics. `exempt` defaults to an
empty list of literal exact repository file paths. Full-path subtraction uses
the configured lexical comparison; near names and descendants receive no waiver.
Runtime exemptions have no usage state or must-be-used requirement. They do not
change static owner-leaf exception validation.

Inspection assesses fixed selected C plus actual discovered/selected MAINs after
the final original-input merge, membership and placement qualification, before
compiler-dependent projection. Discovery supplies MAIN logical paths and actual
regular-file/search proof even when no usable source root or valid document/name
exists. Existing native context, declaration, package-provenance and Flutter
owners mark actual MAIN read purpose on the same successful regular-file read
before UTF8/YAML validation. Compact original-route refs and eager logical paths
remain in a read-only live ProjectEvidence view until B/E retirement, including
later extraction reads and reads preceding failed context/document admission.
Publication deduplicates only original native routes, never canonical aliases,
and cannot suppress native reads or journal originals. Outside-repository actual
routes remain in the ledger without repository-path facts. The same projection
retains already-completed absence/non-file observations for explicitly selected
MAIN reads, without an independent status flag. Their original kinds establish
coverage only; they never become current MAIN candidates. Failed/unavailable
reads cannot invent absence, and common Assessment reconstructs no native route.
Registration and import strings never prove presence. Owner-free bans
retain actual unowned sources and MAINs under unrelated SDK, name or attribution
failures. Profile name demand unions statically into the existing pre-SDK native
root loop; it cannot depend on matching owners, observed names or placement.
No path-only rule adds traversal, MAIN reads/decodes, C, grants or compiler contexts.

A confirmed selected conjunction yields `STRUCTURE_PATH_FORBIDDEN` at the original
rule row, actual logical path, applicable project and null source range. Known
false conjuncts defeat unknowns; a true OR branch proves the violation despite
unknown competitors. Genuine unavailable earlier membership/name/placement or
selected traversal/read/cancellation prevents a clean claim through existing
`STRUCTURE_UNAVAILABLE`; known invalid/no resolved placement is false. Only
path-dependent original raw conflicts withhold owner-free existence claims;
independent observed negatives survive. Every original still receives final
independent replay, and structural, compiler and replay completion are conjunctive.
No public fields, counts, dialect version or policy-only query I/O change.

One invocation-local literal prefix/exact dispatch serves each requested
comparison mode. Candidate path/components/basename and C ownership are shared;
MAIN owner lookup is pure and occurs at most once per distinct logical MAIN path
when selected. Transient qualified membership/placement lookups are built once
only when demanded. Completeness certificates and selected domains prepare one
coverage projection, then actual gaps dispatch to overlapping selectors instead
of rescanning C, inventories or gaps per rule. Admission shares one lazy
profile-binding index between required and forbidden references; it expires
before immutable Plan publication. Absent/empty configuration adds no obligations.

## Policy shape and parser rules

[policy.schema.json](policy.schema.json) validates parsed data, not the YAML text grammar. Required root keys are version, projects, scope, exclude, nodes and subsystems. Unknown keys fail. The schema accepts the integral value 2, including a JSON number written as `2.0`. The YAML loader instead requires the version to parse as an integer: YAML `2.0` fails at `/version` with `POLICY_SCHEMA_INVALID` before semantic validation. Neither route coerces scalar types. A project is exactly id/adapter/package_roots (adapter dart), with nonempty package_roots. Nodes require id/responsibility/owns/allows/public; contracts may be omitted and defaults to []. All projects/nodes/scope/exclude arrays may be empty; an individual module may own no paths. Responsibility is a nonempty string. IDs are ASCII [A-Za-z][A-Za-z0-9_.-]*, case-sensitive; project IDs and module IDs are each unique; project IDs remain separate from architecture IDs. Unknown allows IDs, overlap between different owners and roots escaping the repository fail semantic validation. Self allows is redundant and normalizes away because intra-module access is always allowed; duplicate allows/contracts/owns/public normalize without double count. public: [] explicitly closes the module to incoming cross-owner file dependencies; it does not restrict same-owner edges.

Read one UTF-8 YAML 1.2 document only. Reject duplicate mapping keys at every level, non-string keys, every explicit tag (including nonspecific `!`, core, custom and verbatim tags), every `%TAG` directive, aliases/anchors/merge keys, extra documents and non-finite numeric scalars before JSON-shape validation; never coerce a scalar type. Comments and `%YAML 1.2` directives are allowed. Tag-looking text in ordinary quoted or block strings remains literal. Arrays remain arrays. Explicit tags and `%TAG` directives produce POLICY_PARSE_ERROR / invalid_policy / 2 before shape validation. This unreleased syntax simplification does not redefine the immutable published release. To migrate manually, remove directives, replace tagged collections and numbers with ordinary YAML values, and quote strings whose type matters (for example, `!!str 123` becomes `"123"`, not `123`). No automatic stripping or coercion is performed; parsed policy shapes and public JSON2 are unchanged. The policy schema's `$defs.path.pattern` is the authority for coarse path string admission. Later lexical normalization applies the separate repository-path rules: raw relative . and .. are normalized according to the matrix, rejecting escape above root. package_roots directory paths normalize with trailing /. scope/exclude/owns preserve exact-file vs trailing-slash-directory meaning. public accepts only exact files and follows the normalized path semantics below. Contracts are nonempty local relative paths or absolute http/https URLs; local references stay under root and missing local references warn, never cause network access. All format/schema failures get POLICY_SCHEMA_INVALID, malformed YAML POLICY_PARSE_ERROR, unsupported version POLICY_VERSION_UNSUPPORTED; semantic policy errors retain precise diagnostic codes and pointers.

The required subsystems array may be empty. Each subsystem requires only
id and nonempty responsibility, with optional parent and layers. Modules may also declare
parent. Parent is a non-null subsystem ID; omission means the implicit root,
which has no query ID and does not reserve the string root. Subsystem IDs share
the module namespace; projects remain separate. Modules are admitted first:
duplicate modules retain DUPLICATE_NODE_ID at the later /nodes/i/id; duplicate
or module-colliding subsystems use DUPLICATE_ARCHITECTURE_ID at /subsystems/i/id.
All parent references are validated before cycles, in original nodes order
followed by original subsystems order. The first invalid reference wins, before
ID sorting for publication: unknown parents use UNKNOWN_SUBSYSTEM_ID, module
parents PARENT_NOT_SUBSYSTEM, at the original parent field. Cycles use SUBSYSTEM_PARENT_CYCLE at the parent field of the least original
subsystem index participating in any cycle. Invalid admission publishes no Plan,
starts no adapter and writes no export. Empty subsystems are valid; EMPTY_PLAN
still depends only on project and module counts. Only modules own paths, count as
nodes and declare allows/public/contracts. No grants or ownership are inherited.
Node parent_id is nullable and ancestor_ids runs outermost to immediate parent;
raw allows/allowed_dependents stay declared neighbors. Published Plan queries
remain stable across returned collection mutation and later file changes; only a
fresh load selects a new generation. Existing accepted-byte/cancellation and
Inspection recheck boundaries remain unchanged.

Optional layers is a nonempty ordered array of closed {id,members} groups;
id uses the existing identifier grammar, and members is a nonempty identifier
array. Groups partition every immediate module/subsystem child exactly once,
including empty subsystems; an empty subsystem must omit layers. Forest references
and cycles are validated before semantic membership. In original subsystem/group/
member order, duplicate local group IDs use DUPLICATE_LAYER_ID at the second id;
unknown members use UNKNOWN_ARCHITECTURE_ID, known nonchildren (including
grandchildren) LAYER_MEMBER_NOT_CHILD, and repeated members DUPLICATE_LAYER_MEMBER
at the original member. Only after valid members, missing children use
LAYER_MEMBERSHIP_INCOMPLETE at /subsystems/i/layers. Empty layers/members is
POLICY_SCHEMA_INVALID at that array. Group IDs are local, not shared entity IDs.

For different modules the gate uses only their lowest common ancestor subsystem
and its two immediate child branches. Implicit-root and unlayered LCAs pass;
otherwise source rank <= target rank passes, including equal/skipped ranks.
Thus layers [{id: upper, members: [A]}, {id: lower, members: [B]}] permits A to B
by order, never the reverse. Direct grants remain required and nontransitive;
no containment or layer expands permission. Same-owner always passes. Missing
grant precedes layer denial, which precedes target_not_public. Check maps
layer_not_allowed to LAYER_DEPENDENCY_NOT_ALLOWED at the original LCA layers
pointer; target classification still precedes policy evaluation. For S layers
[X,Y], X layers [base,detail] and y in Y: detail to base is denied by X,
detail to y passes S, and y to detail is denied by S. Moves recalculate the LCA
and require partition updates; moves inside one outer branch preserve its outer
comparison. Raw declared cycles still warn, without a layer-conflict warning.
The normalized raw allows graph excludes self-allows and includes layer-denied
grants. For each cyclic component Plan emits one `POLICY_CYCLE` warning, retaining
policy validity, access decisions and the existing command warning channels and
exit precedence. Its message shows one actual simple closed directed chain,
starting with the least module ID in repository text order, then the least
internal successor and a shortest forward return path. Equal-distance return
predecessors use the least ID at the preceding distance. Components are reported
in their starting-ID order. The primary `rule_pointer` is the first module's
original `/nodes/i/allows`. In chain order, the message also identifies every
source module's original allows-list pointer and target ID, for example
`Declared dependency cycle: a → c → b → a. Evidence: a (/nodes/2/allows) → c; c (/nodes/1/allows) → b; b (/nodes/4/allows) → a.`
Policy-only commands obtain these warnings from the loader without acquiring
source or SDK evidence; declared grants do not prove a code dependency.
Mermaid and node neighbors retain raw declarations, even edges denied by layers.
Every Mermaid export labels declared allows before layer restrictions and renders
flat modules and raw direct edges.

## Diagnostic baseline and validation boundary

Diagnostics always carry code/severity/message/rule_pointer/source_range/project_id/path/recovery_hints; inapplicable contextual fields are null. rule_pointer is RFC6901 over the parsed policy. recovery_hints are literal display strings, never executable instructions. Typical stable codes: USAGE_ERROR, UNKNOWN_NODE_ID, POLICY_READ_FAILED, POLICY_PARSE_ERROR, POLICY_SCHEMA_INVALID, POLICY_VERSION_UNSUPPORTED, EMPTY_PLAN, CONTRACT_NOT_FOUND, POLICY_CYCLE, DEPENDENCY_NOT_ALLOWED, LAYER_DEPENDENCY_NOT_ALLOWED, TARGET_NOT_PUBLIC, PUBLIC_PATH_NOT_FILE, PUBLIC_PATH_EXCLUDED, PUBLIC_PATH_OUTSIDE_SCOPE, PUBLIC_PATH_NOT_OWNED, POLICY_PATH_INVALID, LOCAL_TARGET_EXCLUDED, LOCAL_TARGET_OUTSIDE_SCOPE, LOCAL_TARGET_UNOWNED, SOURCE_UNOWNED, UNRESOLVED_IMPORT, UNSUPPORTED_SOURCE_KIND, ANALYSIS_CONTEXT_MISSING, ANALYSIS_CONTEXT_AMBIGUOUS, UNSUPPORTED_ANALYSIS_CONFIGURATION, ANALYSIS_CONTEXT_DISCOVERY_FAILED, SOURCE_SYMLINK, INPUT_CHANGED, DART_SDK_UNAVAILABLE, INIT_TARGET_EXISTS, INIT_WRITE_FAILED, INIT_ROLLBACK_FAILED, EXPORT_TARGET_EXISTS, EXPORT_WRITE_FAILED. Later specific codes can be added without deleting these meanings.

Project diagnostics supplied after Plan admission use the same eight-field
projection in `unknowns` and `tool_errors`, without moving rows between channels.
The inspecting request supplies `project_id`, overriding any supplied project.
Preserve supplied severity (default `error`), code, message, original policy
pointer and every literal hint in original list order, including repetitions;
copy the hint list before publication. A source range belongs only to its
established source path and uses positive one-based UTF-16 coordinates with an
end-exclusive endpoint. A structured path must already equal Plan's portable
repository file spelling. Do not normalize a different native identity into a
public anchor or attach a span to a project-only fault. For external or
unrepresentable resources, publish null path/range and retain safe distinguishable
identity and available coordinates in the message. Diagnostic enrichment adds
no input reads. Native publication preserves owned fixed detail and available
structured resource/OS evidence, excluding credentials, source bodies and
environment dumps; an opaque exception is identified safely by operation and
type rather than arbitrary formatted text. Exact pinned formatter framing may
recover display operands only where the original arguments were discarded,
without changing classification or admission. URI display removes userinfo,
query and fragments. Ambiguous operands use safe code/source and recovery text.
Unadmitted declaration names use their actual section encounter position instead
of raw key text, preserving separate safe rows without publishing key contents.
Existing whole-value channel ordering and exact deduplication remain unchanged.
Explicit check text after a valid Plan derives a temporary Inspection-owned
view only after text selection, using the existing finalized payload. Show status
and known file/analyzed/edge progress, tool errors and independent unknowns before
mandatory failed-assignment consequences, then confirmed violations and warnings.
Only file-level `ANALYSIS_CONTEXT_DISCOVERY_FAILED` rows with exact message
`Source assignment is failed.`, null project/range and a matching final
`assignment: failed` coverage row are eligible. Group only when every non-path
diagnostic value (including pointer, severity and the complete ordered literal
hint list) and final sorted unresolved_project_ids are equal. Repeated groups
show their common diagnostic once, the count and every ordered path; singletons
retain the original row. Independent project, pruning, repeated-context, source
and policy rows remain separately available. Every row retains channel, actual
project, original pointer/span and all literal hints. The global count includes
each distinct known final failed path once; per-project totals include it once
for each listed unresolved project, without total-cause or extraction claims.
Neither Report nor CLI outcome retains the view or grouping index after rendering.
No diagnostic read, native query, payload mutation, status recomputation or
cross-call cache is introduced. JSON2 retains the original flat channel arrays,
cardinalities, exact-value deduplication and ordering. No hint is executed;
JSON2 shape, versions, status/exit precedence, pre-Plan errors and other command
presentations remain unchanged.

For each project and operational stage with typed causes, retain one compatible
`DART_SDK_UNAVAILABLE` (runtime preparation) or `DART_ANALYSIS_FAILED` (context
admission) summary and every distinct specific cause in `tool_errors`. A summary
names the stage; it has the actual request's project identity and null path,
source_range and rule_pointer. Each distinct independently delivered unclassified
event remains a separate family-coded row with its stage and safe available original detail,
even beside typed causes. Generic-only stages have no synthetic summary. Exact
whole-value deduplication applies only within each channel and never merges
separate causes or required context-specific messages.
Provider listing failure delivery follows
[Acquisition coverage and operational faults](#acquisition-coverage-and-operational-faults).

Runtime selection adds `DART_SDK_NOT_FOUND` for no admitted external executable,
`DART_SDK_VERSION_UNSUPPORTED` for an established version rejected by the existing
SDK/analyzer predicate, and `DART_SDK_METADATA_INVALID` for malformed, missing or
contradictory selected SDK or Flutter metadata. Display only safe established
versions, the actual compatibility bounds and resources, plus repair outside
check appropriate to the selected installation. Do not infer a Flutter
installation from an unproved launcher when its embedded binary is absent.
`tool_versions.dart_sdk` remains null until all original readiness checks finish.
Preparation success or failure and original observations are cached only for
that invocation and replayed under each actual project's identity, without
launching another preflight. Policy/public schema versions and wire shape remain
unchanged; additional codes do not replace the compatible family codes.

Context admission additionally publishes `DART_PACKAGE_CONFIG_MISSING` when
analyzer selected no prepared map and `DART_PACKAGE_CONFIG_INVALID` when its
selected document, language or context/manifest mapping is rejected. Retain
one compatible per-project context-admission `DART_ANALYSIS_FAILED` summary and
each distinct specific in `tool_errors`. A selected map may be at the workspace
root; attribute that actual resource, never a guessed child-local config. With
no selection, distinguish the actual context identity from the explicitly
expected package/workspace preparation location; an unknown workspace root
provides no concrete file anchor. Use available original decoded-text offsets
for one-based UTF-16, end-exclusive ranges; document-shape and mapping failures
without offsets have null ranges. All hints prepare or repair outside check.

The pinned native constructor can fail on invalid UTF-8 before returning any
contexts or selected-map evidence. Such an event retains its family code,
actual safe input identity, known UTF-8 cause and recovery, with null source
range; its byte offset is not a source coordinate and its filename does not
prove package-map selection. There is no returned handle or recoverable sibling
from that collection. Independently admitted siblings from returned collections
and other projects retain their actual descriptors, facts and findings. These
details add no input reads, resolutions, native retries or preparation work and
change no admission, verdict, public shape or policy/schema version.

Options admission additionally publishes `DART_OPTIONS_INVALID` for every
independent returned native blocker before rejecting that entry, and for a
failed document/include shape or unsupported plugin/experiment guard. Retain one
compatible project/stage `DART_ANALYSIS_FAILED` summary in `tool_errors` and each
distinct specific, with the actual project, safe reason and literal external
repair hint. Original decoded-text offsets and lengths establish exact one-based
UTF-16, end-exclusive ranges, including zero-width EOF; positional YAML nodes
from the existing capability parse identify its actual failed value. Wrapped
diagnostics use a proven typed leaf range only when actual resolution/read
evidence establishes its branch and file; otherwise retain the genuine parent
anchor and safely verified detail. Each distinct original include anchor and
cause retains one shortest proven chain, using visited traversal and native
order on ties. Visible chain coordinates preserve repeated anchors under exact
deduplication even when their leaf ranges coincide. `DART_INCLUDE_CYCLE` shows
the actual closing edge. `DART_INCLUDE_UNRESOLVED` requires a null resolver
result; `DART_INCLUDE_NOT_FOUND` requires a resolved target and confirmed native
absence. Wrong-kind, decoding and other read refusals remain
`DART_OPTIONS_INVALID`, carrying the actual operation and safe available reason,
known target separately from the true parent span, and external repair advice.
Do not infer unavailable errno, disk absence, identity, edge or span.
Reporting-only warnings stay nonblocking. Exact verification
uses only observed completed cached nodes in the same entry-local session and
SourceFactory identity, at most once per relevant source, even after an earlier
blocker; it adds no native read, URI resolution, context admission or project
operation. One synchronous entry capture records actual callers, raw URIs,
ordinals, results/failures and read outcomes through the unchanged current
factory semantics. It delegates once per call, uses one factory identity,
rejects nested capture before touching outer state, and releases graph, text,
errors and native references in `finally`. Early throws may project parent YAML
once from captured decoded text when public cached nodes were not returned;
incomplete native caches are never retried. Only compact diagnostic values
escape. Accepted context identity, atomic rejection and generic unsupported
failure paths remain unchanged. Source bodies and credentials are not displayed.

`UNRESOLVED_IMPORT` identifies the original decoded directive URI through a bounded
safe display, its zero-based compiler-branch index (primary 0, then conditional
arms in authored order), and the original full directive range and project.
Each occurrence retains independent typed causes and applicable repair actions,
even when the same literal and span recur. The display omits URI userinfo, query
and fragment; raw fact specifiers and operand qualification are unchanged. A
missing usable compiler state or required URI proof does not establish disk
absence. Only completed native observations or `ConfirmedAbsentInput` establish
absence; wrong native kind, unavailable mapping, strict encoding/syntax failure,
unexpected decoder failure and access refusal retain their own factual meaning.
Messages preserve the actual failed operation and safe structured reason where
available, without publishing native exception bodies or metadata contents.
Known provenance input paths belong to their actual lock, manifest, overrides,
Git, SDK or mapping producer. Unattributed unexpected origin failures identify
the real origin stage with no invented rejected file. These projections add no
reads, resolutions, retries or source re-parsing and preserve reliable peer facts.

`DART_PART_OWNER_UNPROVEN` remains an unknown at each original part or
part-of directive's source, full range and project. Its membership cause is
independent of target provenance: distinguish complete discovery with no
compatible owner, multiple compatible physical owners, incomplete discovery or
parse/reciprocity proof, incomplete own-project admission, observed operation
refusal, and the actual exhausted candidate or elapsed-time measure. Include a
cause-specific literal repair action. Missing logical compiler proof alone does
not establish physical absence. Retain the first safe discovery gap, preferring
actual exhaustion when the existing guard throws; retain freshly delivered
listing events from the actual attempted range without reinterpreting prose.
Keep one cumulative named index, candidate count and construction clock with
unchanged limits and check order. Diagnostics add no compiler calls, reads,
retries, discovery scans or budget restarts. A proved forward target and any
independent `UNRESOLVED_IMPORT` remain; an unproved reverse owner gains no target.

SDK version preflight additionally publishes `RUNTIME_DEADLINE_EXCEEDED` and
`RUNTIME_OUTPUT_LIMIT_EXCEEDED` beside the one per-project
`DART_SDK_UNAVAILABLE` runtime-preparation summary. Specific messages name that
preflight, the actual configured Duration in microseconds or output bound in
bytes, and the affected stream or combined scope. The first triggering event is
retained; a stream limit wins over the combined limit when both are crossed by
that event. Deadline detail may identify the process/pipe completions still
missing at the original guard. Production keeps five seconds, 65536 combined
raw bytes and 65536 bytes per stream; equality at output bounds succeeds when the
original zero-exit, stdin closure and both output EOF conditions finish in time.
Spawn, nonzero exit and cancellation remain compatible family-coded events with
known operation and safe original reason, without invented cause codes.
`RUNTIME_CLEANUP_UNCONFIRMED` is an independent project diagnostic naming the
preflight and two-second cleanup window. It preserves the original fault and
prevents further launches; late children receive best-effort disposal. Confirmed
exit with stalled local disposal does not imply unconfirmed termination. These
codes change no schema, status/exit precedence, framing or project cache lifetime.

JSON Schema validates shape, enums and expressible implications. Cross-field arithmetic, sortedness, uniqueness by key, range ordering, candidate identity, residual subsets and direct policy predicates additionally require semantic conformance checks; the schema alone cannot certify them. `test/contracts/public_contract_test.dart` exercises `validate_contract.dart` with illustrative semantic checks and adversarial fixtures, not a complete validator for Archway implementations. The actual implementation acceptance suite must enforce every normative requirement here, the assignment/path matrix. Passing these contract fixtures closes a design-consistency gate only; it is not evidence that Dart, paths or process handling work on real platforms.

### Confirmed module dependency cycles

`check` always evaluates confirmed module dependencies after the
[qualified Stage F projection](../assignment/design.md#qualified-module-dependency-projection).
Declared allows alone do not supply code edges. Graph eligibility, qualification
and work lifetime belong to that projection; access decisions and reported facts
retain their existing meaning. Each cyclic component produces one
`MODULE_DEPENDENCY_CYCLE` violation independently of permissions and project
boundaries. A complete report with this error is `negative`/1; independently
incomplete evidence retains the finding under `incomplete`/2. Policy and public
schema versions remain 2, with the existing diagnostic fields.

The shared solver selects the least module ID, least internal successor and a
shortest forward return path with the least preceding-level predecessor on ties,
using repository text order. Each pair uses the original representative ranked
by source path, numeric start line/column and end line/column, project ID and
context ID. The finding has severity `error`, a null `rule_pointer`, and the first
transition's original path, full source range and project ID as structured
anchor. Its message grammar is:
`Module dependency cycle: a → b → a. Edges: "lib/a.dart":1:1-1:17; "lib/b.dart":2:1-2:17.`
The closed chain repeats its start. Module IDs remain plain tokens; every source
path is JSON-encoded, including embedded delimiters. Each transition carries
its full 1-based start and end position in witness order.

### Intra-module file dependency cycles

Version 2 admits the optional root Boolean `intra_module_file_cycles`.
Omission and `false` disable this projection; only `true` enables it. Null,
strings, numbers and other types fail `POLICY_SCHEMA_INVALID` at
`/intra_module_file_cycles` before Plan publication or adapter admission.
The root remains closed, the required fields and policy/public schema versions
remain unchanged. Upgrade the executable before using the key: older loaders
reject it.

The [same qualified Stage F visit](../assignment/design.md#qualified-module-dependency-projection)
projects confirmed forward local dependencies between distinct canonical file
paths with the same known module owner. A same-file dependency, reverse
`part_of` or cross-owner dependency cannot supply a file edge. The module rule
remains mandatory. Each file cyclic component emits `INTRA_MODULE_FILE_CYCLE`
with severity `error`, pointer `/intra_module_file_cycles`, and the first
transition's original source path, complete range and project as its anchor.
Selection and representative ranking follow the module rule using file paths
as vertices. Every vertex and per-edge source token is JSON-quoted:
`Intra-module file cycle: "lib/x.dart" → "lib/y.dart" → "lib/x.dart". Edges: "lib/x.dart":1:1-1:17; "lib/y.dart":2:1-2:17.`
A complete finding makes check `negative`/1; independent incompleteness retains
it under `incomplete`/2. Access permission remains independent.

### Finite code-cycle conformance

Cycle-specific linked checks supply `expectedCycleEdges` separately from the
report. Null preserves the existing linked scope, which rejects unexpected cycle
findings. An explicit inventory must deeply match the complete reported edge
multiset before projection, including parallel and non-witness facts; removing a
fact and its finding together cannot establish conformance.

The finite oracle independently computes all-pairs shortest distances and mutual
reachability over eligible local facts, without importing the production solver.
It checks the canonical witness, representative ranking and exact diagnostic
proof defined for [modules](#confirmed-module-dependency-cycles) and
[files](#intra-module-file-dependency-cycles). File expectations exist only when
the parsed Boolean is true; a file finding while disabled is rejected. For a
check report, both dedicated codes are valid only in `payload.violations`. The
linked check rejects them in top-level `diagnostics` and in `payload.warnings`,
`payload.unknowns` and `payload.tool_errors`, even without an explicit inventory.
It compares cycle violations as an exact multiset independently of the existing
access and declaration comparison and the report's fact inventory. It rejects
duplicate, missing, unclosed, fabricated or omitted proofs and incorrect
locations or pointers.

This authored JSON2 route certifies finite result coherence only. It does not
establish production cycle evaluation, compiler provenance, qualification,
replay, executable framing, OS exit or installation acceptance. Those require
their separate owning routes in [acceptance](../../docs/spec/acceptance.md).

### Named local reachability

Version 2 accepts optional root `forbidden_reachability`. Omission or an empty
mapping is inactive. Rule keys use `[A-Za-z][A-Za-z0-9_.-]*`. Each closed rule
requires nonempty OR lists `from` and `to`; each selector is a closed one-field
mapping containing `module`, `subsystem` or `path`; only `to` additionally admits
`dependency`. Dependency selectors use the exact existing bound format vocabulary
(Dart `package:<native name>` or `dart:<native name>`). Structural selectors require
a declared identity of the requested kind. Modules match existing scope-aware
ownership; subsystems match their entire descendant module set through the
existing ancestry, never a raw ownership prefix. Path matching independently
selects canonical repository-relative file vertices regardless of ownership.
Plain paths retain existing literal portable exact/directory-prefix normalization.
A path containing `*` is a glob: normalize separators and NFC once at Plan
admission, preserve case, and require nonempty portable components with no dot or
parent component or trailing separator. `*` matches zero or more characters
within one component; a whole `**` consumes zero or more components. Adjacent
stars outside a whole `**`, `?`, character classes and brace expansion are invalid.
Compiled component matching is bounded by O(P × L) for pattern length P and path
length L, without filesystem expansion or backtracking. Existing literal fields
and exact exception endpoints never acquire glob meaning. Root required fields
remain unchanged. Nulls, unknown fields, malformed paths, missing or wrong-kind
references, unsupported dependency keys and named source selectors are rejected at the original property/list
pointer before Plan publication and adapter admission.
Each rule optionally admits `ignore_edges`, a list of closed
`{from: <exact file>, to: {path: <exact file>}}` mappings. Normalize both paths as
repository files, rejecting directory suffixes at the original `/from` or
`/to/path` pointer. A named `to` instead contains exactly `dependency` and `uri`,
with the same bound key vocabulary and a valid full absolute URI string. Preserve
that exact original URI without case, separator or percent-encoding rewrites.
Empty lists are valid; nulls, extra fields and mixed local/named shapes are
rejected at their original pointers. Deduplicate exact directed pairs within each rule, retaining
the first original entry pointer. Mask only that rule's exact pairs; another
outgoing edge, reverse pair or rule remains eligible. Determine pair presence
once against the entire qualified original projection, including disconnected
pairs, independently of traversal. Only absent pairs can produce
`REACHABILITY_EXCEPTION_UNUSED` warnings with the exact grammar below, null path,
range and project, and the first original entry pointer. Inspection authorizes
these warnings only after its final completeness conjunction, following actual
input replay and delivered cancellation/error checks. Late incompleteness retains
positive findings, omits these warnings and returns incomplete/2, including an
empty search. A complete warning-only result remains ok/0.
One immutable Plan collection owns the normalized selections and exact-pair maps; later source-byte
or caller-value mutation affects only a newly loaded generation. Policy-only
queries retain their existing projections and perform no compiler acquisition.

For example, `forbidden_reachability: {ui_data: {from: [{path: lib/ui/}],
to: [{path: lib/data/store.dart}]}}` rejects an actual qualified static chain from
a UI source to that canonical file even when all direct permissions allow it.
Unrelated files in one module do not stitch a path. Qualified forward local
imports, exports and parts include conditional/type-only and denied-access facts
across projects; raw/repeated conflicts, reverse membership and unresolved facts
cannot create proof. Unowned canonical files participate, and a confirmed target
outside the acquired corpus may be terminal. No outgoing edge is synthesized.
Named targets use only the adapter-proved dependency key and full identity URI,
independently of public specifier spelling, optional entry-file availability or
direct external permission. Local and unresolved lookalikes supply no named
vertex. Named targets are terminal, with no outgoing graph edges or
package-manager dependency traversal. Named exceptions mask only that exact key
and complete URI at their source; another URI in the same key remains eligible.

Emit one `REACHABILITY_FORBIDDEN` error per violated rule in violations using the
exact message and original-evidence grammar below. Require positive length,
including a real self edge or return when selectors overlap. Minimize edge count,
then compare the entire vertex sequence from target to source: local before
named, canonical local path by repository text order, then named dependency key
and full URI by that same order. Retain each exact ordered pair's least original source path, numeric
start/end coordinates, project and context. The rule pointer and first edge's
source, project and full range anchor the finding. All original wire facts and
independent access/cycle decisions remain. Findings are finalized synchronously
before independent replay and survive late incompleteness: complete violations
are negative/1, incomplete results incomplete/2. JSON2 and policy v2 gain no wire
fields or version change. The standalone reference below independently compares
these local and terminal named forms; it does not establish compiler provenance.

### Standalone finite reachability conformance

`oracle/reachability.dart` exposes a standalone JSON2 check comparison through
`verifyReachability(result, inventory)`. This is a test-only reference; runtime
policy admission and the legacy linked comparison are separate routes. Its
`ReachabilityInventory` supplies independently authored complete/partial state,
all expected wire occurrences (including parallel and non-witness rows), optional
proved dependency keys per occurrence, and rules with canonical endpoint sets
and original rule/exception pointers. Selector sets are authored independently;
no runtime matcher or traversal is imported. A local endpoint contains only a
canonical path. A named endpoint contains only its proved key and exact full URI.

The complete wire edge multiset is pinned before judgment. Only confirmed
forward `import`, `export` and `part` facts participate; unresolved facts and
reverse membership do not. Local paths do not require ownership or acquired
target-file membership. Named targets require the separately supplied key and
are terminal. Qualified evidence requires a nonempty source, project and context
and a positive numeric original source range. Exact ordered pairs retain the
least original evidence ranked by source, start/end coordinates, project and
context. Exhaustive simple-prefix enumeration plus a final positive edge yields
one shortest positive proof per rule, including actual returns to a selected
source. Equal-length paths compare their entire vertex sequence from target to
source; local vertices precede named vertices, with repository text order for
paths, then named keys and exact URIs.

Each exception masks only its exact directed endpoint pair for that rule. Its
presence is checked against the entire qualified pair inventory, independently
of traversal. Duplicate pairs retain the first supplied original pointer. Only
independently authored complete state permits unused-exception warnings; partial
state preserves positive findings and requires incomplete/2. Complete reports
retain ok/0 or negative/1 according to all violations, including unrelated ones.

`REACHABILITY_FORBIDDEN` belongs only to `payload.violations`; its error message is
`Forbidden reachability rule <JSON quoted ID>: <vertex> → <vertex>. Edges: <JSON quoted source>:<start line>:<start col>-<end line>:<end col> (project <JSON quoted project>, context <JSON quoted context>).`
Further vertices use ` → ` and further original edge locations use `; `. A local
vertex is a JSON quoted path; a named vertex is
`dependency(<JSON quoted key>, <JSON quoted exact full URI>)`. The original rule
pointer and first edge's source, project and full range anchor the finding.
`REACHABILITY_EXCEPTION_UNUSED` belongs only to `payload.warnings` with severity
`warning`, original exception pointer, and null path, project and range. Its
message is `Unused reachability exception for rule <JSON quoted ID>: <vertex> → <vertex>.`
Both codes are rejected in every other existing diagnostic channel. Their exact
multisets are compared while unrelated diagnostics retain their own owners.

Direct authored tests challenge coherent fact/finding deletion, non-witness and
parallel omission, fabricated or duplicate proofs, wrong key, path, range,
pointer, attribution and channel, incomplete absence warnings, reverse ordering,
positive returns, unowned intermediate files and terminal targets outside the
corpus. This finite result comparison does not establish runtime policy loading,
selector matching, production graph work or qualification, physical compiler
provenance, replay completeness, linked dispatch, executable framing, OS exit or
installation acceptance. These remain separate [acceptance](../../docs/spec/acceptance.md)
routes; serialized facts cannot prove the supplied internal key or completeness.

### Linked finite reachability dispatch

[`verifyLinked`](oracle/linked.dart) accepts optional `reachabilityInventory`
using the standalone `ReachabilityInventory` above. A nonempty parsed
`forbidden_reachability` policy requires this independent inventory even when
the report has no reachability findings. Its authored rule IDs must be unique
and exactly match the active policy keys, with their original escaped rule
pointers. Endpoint sets and exception evidence remain independently authored;
linked dispatch does not rerun production selector matching or reconstruct an
inventory from reported facts.

The standalone comparison runs before reachability rows are removed from the
legacy violation comparison. With no authored rules the policy must be inactive
and neither reachability code may appear in any existing Check channel.
Absent/empty opt-in without an inventory otherwise retains the existing path.
The legacy owned-source precondition and cycle, access and declaration
comparisons still apply. An unowned source is refused by linked comparison even
when the identical report passes standalone reachability conformance.

[`public_contract_test.dart`](../../test/contracts/public_contract_test.dart)
exercises this entrypoint with literal rule endpoints, exact facts, findings and
warnings, coherent fact/finding deletion, misplaced rows while legitimate rows
remain, missing/mismatched rules and the exact owned-source refusal. This
establishes finite linked dispatch only; runtime admission, compiler provenance,
qualification/replay, process transport and installation retain their separate
[acceptance](../../docs/spec/acceptance.md) routes.

## CLI grammar

archway [--root ROOT] COMMAND [OPTIONS] [OPERANDS]

validate [--policy PATH] [--format text]
owner [--policy PATH] PATH
node [--policy PATH] [--limit N] [--offset N]
node [--policy PATH] ID
node [--policy PATH] --path PATH
subsystem [ID] [--policy PATH]
allows [--policy PATH] FROM_ID TO_ID
allows [--policy PATH] --paths FROM TO
check [--policy PATH] [--format text]
init [--template dart] [--dry-run]
export [--policy PATH] --format mermaid [--out PATH [--overwrite]]

--root may appear before or after the command. All named options accept the separate value form shown; --name=value is also accepted for one-value options, but --paths requires two following operands. -- ends option parsing. No short option aliases in v1. Each option may appear at most once; unknown/repeated flags, extra/missing operands and incompatible modes return usage_error/64 before side effects. Global --help and --version return plain text and exit 0 only when used without an operational command; COMMAND --help returns that command's help without other operational options. --policy defaults architecture.yaml for read commands only. Arguments not defined here (including --json, --human, --force and export formats other than mermaid) are usage errors. There is no automatic parent-directory lookup. Explicit --limit and --offset are accepted only by node catalogue; details have neither pagination nor truncation.

## Stable context IDs

Dart context_id is dart:<project_id>:<64 lowercase SHA256 hex of the canonical context descriptor>; the descriptor and UTF-8 canonical JSON serialization are fixed by the assignment contract (root/included_paths/excluded_paths/package_config_path/options_paths/sdk_version; keys sorted, no insignificant whitespace, arrays sorted unique). Context IDs describe configuration identity, not content freshness; input hashes detect content changes. No context ID depends on traversal order or object indices.


Each coverage.projects entry owns one contexts table of distinct admitted logical IDs (the [assignment contract](../assignment/design.md#algorithm-and-evidence) owns logical admission, gaps and quarantine): [{context_id,descriptor}], ordered by context_id. Project and adapter are inherited from the containing project row. Dart descriptor is exactly {root,included_paths,excluded_paths,package_config_path,options_paths,sdk_version}, package_config_path nullable. Path identities in Dart descriptors are normalized repository-relative strings or absolute canonical file URIs when external; collections are sorted unique by Unicode code point. sdk_version is the exact selected SDK version. The Dart hash includes precisely this descriptor, not the surrounding project/adapter/context ID. Every reported candidate and edge context must reference a descriptor row; failed discovery may yield an empty contexts table and must not invent a descriptor. Content freshness is separate in input_identity. The table explains candidate origin without duplicating descriptors per edge.

Physical path identities in context descriptors do not encode policy-prefix predicates: they omit a trailing / except for the repository-root identity ./. The portable path matrix also rejects reserved glob characters in positional path arguments; an actually discovered unrepresentable source path produces incomplete with a diagnostic, never a false clean empty corpus.

Every valid-policy check includes the present policy input whose hash equals envelope.policy_hash when its physical baseline was acquired. The sole exception is a valid Plan with established accepted-byte policy_hash, analysis_complete false, no policy input row and an error-severity INPUT_OBSERVATION_FAILED or INPUT_READ_FAILED tool error attributed to the selected policy path without project, rule or source range. A mismatched present policy row cannot use this exception. For an ordinary normalized route whose physical baseline failed, retain the accepted kind and digest privately on that original mandatory replay route; compare only those established facts during its existing replay. This digest grants no canonical endpoint, alias, conflict supplier or public input location. Raw-dot routes without a physical baseline retain their existing no-location/no-additional-replay behavior; pre-Plan handling is unchanged. Every emitted fact's source must belong to corpus coverage and its project/context pair must be one of that source's explicit candidates, including partial/ambiguous analyses. Complete reports cannot contain unresolved facts. These are conformance invariants, not optional information-quality recommendations.

## Public file entry points

Each public entry is a nonempty repository-relative exact file path. Reject a trailing separator, root, or final raw . or .. segment with PUBLIC_PATH_NOT_FILE before normalization can erase its directory intent. Portable lexical failures not already rejected by schema are POLICY_PATH_INVALID. Normalize other paths with the existing separator/NFC/dot-segment rules, then deduplicate and sort. Reject excluded entries with PUBLIC_PATH_EXCLUDED, outside-scope entries with PUBLIC_PATH_OUTSIDE_SCOPE, and entries that are unowned or owned by another node with PUBLIC_PATH_NOT_OWNED, in that precedence order. All these entry errors point at /nodes/i/public/j in the original parsed policy. Missing public, nonarray/nonstring values and unknown node keys are POLICY_SCHEMA_INVALID. No automatic inference from index.ts, lib/*.dart, package exports, or language visibility exists.

Validation and policy-only queries allow planned nonexistent files and arbitrary file extensions. They perform no filesystem lookup to distinguish extensionless files from directories. This is declaration validity, not proof of supported analysis. Arbitrary file extensions share the same language-independent list; owner some.ts remains a valid policy query, not a claim that TypeScript is analyzed. `owner` and `node --path` retain ownership semantics and do not become public-access checks. Node detail includes public; catalogue remains id/responsibility/owns_count. Check retains its existing nodes integer count rather than adding a node table.

For check, use the final resolved local physical target under the existing alias/canonical identity contract. Classify excluded/outside_scope/unowned target first, retaining its independently known violation even when source ownership is absent. SOURCE_UNOWNED is a separate file-level diagnostic. Only an owned source and owned target can proceed to same-owner/direct-allows/public evaluation. Emit DEPENDENCY_NOT_ALLOWED at /nodes/sourceIndex/allows when the module edge is absent; only if it is present emit TARGET_NOT_PUBLIC at /nodes/targetIndex/public. Never emit both for the same edge. TARGET_NOT_PUBLIC carries the source fact span, source path and project_id. Complete checks with such violations are negative/1; incomplete evidence dominates as incomplete/2 and retains known violations.

The predicate applies uniformly to reliable import/export/import_type/require/dynamic_import/part/part_of facts. A public barrel may re-export same-owner private files; importers must reach the barrel itself. Public is not transitive, and symbol-level visibility, exported names, dataflow, callable APIs or runtime reachability are not verified. Unresolved evidence remains unknown/incomplete, never TARGET_NOT_PUBLIC invented from text. External and builtin classifications are unchanged.

## External dependency use rules

A policy accepts an optional closed `external_dependencies` mapping.
Its optional `modules` field maps existing module IDs to
closed rules with optional string-array `allow` and `deny`, and an optional
`entrypoints` mapping. Selectors are exactly
`package:<name>` or `dart:<library>` with case-sensitive ASCII
`[A-Za-z_][A-Za-z0-9_]*` after the prefix; no trimming,
coercion, wildcard, subpath, query, fragment or encoding syntax is admitted.
Unknown fields, null/wrong types and malformed tokens are POLICY_SCHEMA_INVALID
at their original RFC6901 pointer. Unknown module references are UNKNOWN_NODE_ID
at the escaped original mapping entry, validated before contract probes and Plan
publication without SDK or manifest acquisition. Optional `owners` maps exact
`package:<name>` selectors to existing module IDs. SDK-library selectors and
subsystem IDs cannot be owners. Invalid owner shape uses POLICY_SCHEMA_INVALID;
unknown module/subsystem references use UNKNOWN_NODE_ID at the original owners
entry before acquisition. Empty owners is inactive. The optional selected-package
form is defined below.

For each reliable direct occurrence with an owned source and proved nonlocal
package or SDK library target, Plan first checks the exact package assignment.
A different assigned module produces EXTERNAL_DEPENDENCY_OWNED_BY_OTHER at the
original `owners` mapping entry, even if deny or closed allow also rejects the
use. Its message names the exact dependency and responsible entry and states
that another module owns it. This applies to proved Flutter SDK package keys as
well as external package keys, without changing builtin origin. A matching or
absent owner then follows that source module's exact name rules; ownership never
grants permission or inherits through subsystem containment. Omitted allow is
unrestricted; present empty allow rejects every
proved name. Exact deny wins even when the name is allowed; otherwise a name
absent from a present allow is denied at the original allow-field pointer.
Rules apply only to the named module, with no subsystem inheritance or owner
grant. A proof key outside the configuration literal grammar is still rejected
by a closed allow unless present in it; syntax does not filter proved facts.
EXTERNAL_DEPENDENCY_NOT_ALLOWED includes the exact dependency key and governing
rule in its message, the first original duplicate deny-element or allow-field
rule_pointer, project,
source path and full directive range. Imports, exports, every supported conditional
arm and applicable part relations share this predicate. No implicit/transitive
edge is synthesized. Local targets retain local policy, unresolved targets remain
unknown, and SOURCE_UNOWNED does not receive an invented module verdict. Physical
aliases use the package name already proved by the installed-origin join, never
directive or cache spelling. Ordinary SDK targets use the exact raw library key
selected before the first slash by the successful pinned SDK mapping, after
mapped-file existence and canonical-target equality checks. A supported suffix
such as `dart:io/io.dart` uses key `dart:io` while retaining its full public URI.
Flutter SDK packages use their validated selected package names. Flutter embedder targets use the full successful `embedded_libs` lookup key after mapped-target canonical equality and containment, including admitted nonstandard keys; the ordinary SDK prefix rule does not replace that key. A closed allow rejects any proved key absent from its literal index, even when selector grammar cannot express it. Missing or mismatched mappings stay unknown; selector syntax neither creates
proof nor narrows existing SDK origin admission. Proof-bound names are internal
and preserve existing
public URI identities and JSON2 fields/counts/order/deduplication. Incomplete/2
still dominates known violations. Omitted blocks, empty owners and rules without
a closed allow
or matching deny preserve permissions,
classifications, local query/export projections and acquisition; policy hashes
continue to reflect actual bytes. Rules/indexes are immutable per Plan generation. Each role retains one nullable
allow index and one deny index, mapping exact keys to first original pointers;
the module index refers to these same values. One immutable exact package-owner
index retains each assigned module ID and original entry pointer. Preparation is
O(R), then exact
matching is O(1) per proved fact, without per-query scans or retained rule lists.

`modules.<module>.entrypoints` maps those same exact qualified selectors to closed
objects with optional `specifiers` and `targets` for both package and Dart-library selectors.
Each role accepts only optional `allow` and `deny` arrays. Empty entry/role
mappings are inactive. Specifiers are exact nonempty decoded strings without
URI, dot, separator, case or Unicode normalization. Target entries use the current
portable exact-file normalization, reject namespace escape/directories, and
retain the first original pointer after normalized duplicates.

For owned sources, Plan applies package owner, module deny and closed allow once.
A decisive owner/name denial ends entry evaluation. Targets then precede specifiers;
within each role exact deny precedes closed allow, using the first original deny
pointer or the original allow field. Package targets compare the canonical native
file relative to the successful selected canonical packageUri library namespace,
including proved Flutter SDK packages. A custom `custom/api/` namespace yields
`client.dart`, not `custom/api/client.dart` or a guessed `lib/client.dart`.
Ordinary SDK targets compare the file relative to the verified selected SDK root: `dart:io` and `dart:io/io.dart` use `lib/io/io.dart` under key `dart:io`, preserving each full public URI. Flutter embedder targets compare relative to their selected canonical embedder library: `dart:ui` uses `ui/ui.dart`. Their full successful lookup key remains unchanged, including nonstandard keys; configuration grammar neither filters nor truncates successful proofs. Capture uses exact membership in the shared generation view, passed per call to the shared Flutter SDK object. Both branches project only after the existing successful regular-file/canonical-target proof; the ordinary SDK mapping check uses one shared native record transaction. Missing/mismatched mappings remain unknown and genuine operational path failures retain their disposition. A public symlink to `src/private.dart` compares `src/private.dart`. Public URI,
proof key and literal source spelling remain separate and unchanged. Relative
native spelling must already equal its portable normalized/NFC form: POSIX
literal backslash or decomposed Unicode requiring rewriting makes only that
requested file facet unavailable. Literal percent/hash and case are preserved.
No URI parsing, re-resolution, classifier read or native rename supplies the facet.
Local and unresolved references never gain a key from spelling.

All actual compatible proved named peers at one original occurrence/ordinal must
agree on a needed file before wire deduplication. A different or unavailable
positive file makes the facet unknown; absent and unresolved peers do not dissent.
The existing lexical/base kind/public-identity/key conflict gate still withholds
the whole slot under DART_ANALYSIS_FAILED. File-only disputes retain compatible
base facts and public identities. A genuine needed-file unknown emits
EXTERNAL_DEPENDENCY_ANALYSIS_FAILED with actual project/source/range and null
pointer, downgrading relevant file/project coverage before projection. A demanded lexical entry projection transports its detached unavailable cause
separately from the proved base target. A nonportable canonical name or a proven
namespace-relative projection failure explains only that facet; compatible
repeated suppliers with different file evidence use the existing operand-scoped
dispute decision. The existing unknown channel includes corresponding corrective
guidance. No active demand means no synthetic entry uncertainty, and no new wire
field or native input is introduced. Independent
literal denial remains EXTERNAL_DEPENDENCY_NOT_ALLOWED alongside that unknown.
A known target denial is principal and ends literal evaluation. Empty targets.allow
is a universal known denial: an agreed exact deny wins when available; otherwise
the empty allow field is principal, with no unknown solely for unused file evidence.
Unrelated genuine compiler/input unknowns remain.

One immutable generation-level `entryFileKeys` acquisition view captures keys only
for nonempty target allow or deny indexes; requests share it by reference. Empty
allow alone and literal-only rules need no file capture. A source's own rule,
not another module's capture request, determines file dependence. Producers retain
only relevant short facets from successful proofs, without a long namespace/target
memo or new I/O. O(R) preparation and O(E + D + Q) exact matching exclude existing
native/compiler work; query/freeze/cleanup add no preparation or origin work.
The pure single-decision query projects the same complete verdict; unavailable
needed files yield undetermined unless an independent known denial is available.
Check observed direct supported imports, exports and conditional arms only;
synthesize no transitive consumer-to-exported-origin edge. JSON2 gains no fields.

Upgrade the CLI before enabling this optional key: older binaries reject it.
Use rules do not prepare dependencies, scan declarations
or establish SDK-free complete analysis.

## Selected package declaration rules

Version 2 policies also admit optional `external_dependencies.packages`, an array of
closed bindings with required `project` and `root` and optional
`dependencies`, `dev_dependencies` or `dependency_overrides`. Registration-only bindings are valid. Each section is a
closed rule with optional `allow` and `deny` arrays, and optional bare-slot `constraints`. Name arrays contain bare case-sensitive ASCII names
`[A-Za-z_][A-Za-z0-9_]*`. The same omitted/open, empty/closed and deny-first
algebra applies, independently of module-use rules and package owners. Values,
versions, SDK/path/workspace sources and overrides grant no declaration permission.
Null rules, unknown fields, malformed names and wrong types fail closed
with POLICY_SCHEMA_INVALID at their original positions.

Plan normalizes each root as a repository-relative directory and requires equality
or lexical containment in any configured package_root of the named Dart project.
Those roots are compiler inclusion roots, not a manifest registry; nested bindings
are valid without a physical manifest. Unknown project references produce
UNKNOWN_PROJECT_ID at the binding's project field; unsupported adapter declarations
retain existing project-shape precedence. An escaping lexical path produces
POLICY_PATH_INVALID; a root outside that project's inclusion roots produces
PACKAGE_ROOT_OUTSIDE_PROJECT. Repeated normalized project/root pairs produce
DUPLICATE_PACKAGE_BINDING at the later original root field. An optional `owner`
references an existing module, never a subsystem (UNKNOWN_NODE_ID at owner).
Without it, infer only the scope-aware Plan owner of root/pubspec.yaml; exclude
precedes scope and owns. An explicit owner contradicting a positive lexical
owner rejects with MANIFEST_OWNER_CONFLICT at owner. An active required list
needs an explicit or inferred role; otherwise MANIFEST_OWNER_REQUIRED points to
its first original required element. Legacy name-only bindings may remain
unresolved. Static roles grant no source or target permission. These checks perform
no manifest stat, SDK acquisition or canonical alias selection. Distinct aliases
and overlapping projects retain their explicit binding and original pointers.

Optional `external_dependencies.declarations` maps exact qualified `package:<name>`
selectors to closed lists of `{project, root}` binding references. `dart:` and
other namespaces are rejected here. Normalize reference roots as directories;
require each exact project/root pair in packages, and a resolved static module
role for every allowed reference. Unknown project/root references point at the
original reference field; unresolved roles point at the reference. Duplicate
normalized references retain their first original position. Required declarations
forbidden by placement reject at their first required element before publication.
An empty map is inactive; an empty allowed list forbids the name throughout the
explicit registry. A nonempty map selects all three native sections at every
registered root and only dependency_overrides in each optional companion, including
registration-only bindings. Unregistered manifests remain outside this claim.
For each actual raw occurrence, central placement precedes local section deny/allow;
a foreign root emits PACKAGE_DEPENDENCY_WRONG_ROOT at the original declarations
entry, retaining logical file/project/section identity. Required absence remains
independent. Physical aliases do not merge logical binding permission. Manifest
roles and external_dependencies.owners are distinct: the latter controls only
nonlocal source use; an app-role manifest may declare a package used only by infra.

For active required lists or central allowed references, Assessment also needs
unambiguous physical role evidence. The shared native regular-file read returns
bytes and its admitted canonical observation in one transaction, without an extra
exists/content/canonical observation. The adapter retains canonical MAIN identity
and its nullable repository-relative path only when that physical path already
equals the portable normalized representation. It never renames a literal POSIX
backslash or non-NFC path; escape/unrepresentable identity is unavailable. This
compact fact survives later YAML/section failure; raw content never crosses a yield.
After the project raw-conflict gate and before coverage, associate actual eligible
MAIN suppliers across projects. If lexical ownership is L, canonical ownership
must also be L; another owner or known nonowned state is ambiguous. If lexical
ownership is excluded, outside_scope or unowned and the resolved role is A,
canonical A or any known nonowned state admits; another positive owner is ambiguous.
Known nonowned states are distinct from unavailable identity, and differences only
among nonowned states do not conflict. The same canonical MAIN assigned different
static module roles makes all dependent role evidence unknown, with no winner.
Emit PACKAGE_DEPENDENCY_ANALYSIS_FAILED at the binding entry and mark its project
partial; native acquisition failures already carry section-attributed unknowns.
Name, required-presence and placement findings remain independent. Legacy name-only
and registration-only bindings without a role-dependent rule demand no physical
role proof. An explicit role grants no target-file permission.

Declaration acquisition refusals retain the actual selected main/companion or
actually demanded input, operation and safe typed reason. Raw exception bodies
and source text are not diagnostic content. Original project, section and policy
pointers remain authoritative. Native YAML parser spans and already parsed section
nodes provide one-based UTF-16, end-exclusive ranges only on their exact resource;
no diagnostic rereads or reparses an input. A demanded target refusal keeps the
principal source occurrence path and policy pointer; its distinct safe resource
identity and known target coordinates belong in display text, never in a source
manifest range. Nonportable physical identities use safe file URIs without
inventing a portable path. Recovery names the established repair or rerun action.
Physical role diagnostics distinguish competing registered roles on the same
canonical manifest, incompatible available owner evidence and unavailable portable
identity/owner facets. Conditional decisions consume that same local role table;
native failure with unavailable canonical evidence does not add a duplicate role
message. Independent names, placement, completed presence/absence and source facts
survive. Unfinished sections prove no absence. Same-byte name memoization retains
only canonical reusable format evidence, never a first requester's alias spelling.

Only dependencies and dev_dependencies also accept optional `required` arrays
of exact bare Pub names. An empty list adds no work; duplicates retain the first
original element. A required name denied by that section or excluded by its allow
rejects before Plan publication with REQUIRED_DEPENDENCY_CONFLICT at the first
conflicting required element. Module rules and dependency_overrides reject required.
Required is exact to the logical binding and section, independent of imports;
another root, section, main override or companion cannot satisfy it.

An active rule has a present allow, nonempty deny, nonempty required list or
nonempty constraints map. Ordinary collection selection uses active section
rules or central placement, which selects all three collections at every
registered binding. A nonempty structural `declaration_presence.main_required`
independently selects all three MAIN sections at its binding for raw presence
facts. An empty list adds no section demand. Before SDK preparation, each project
serves these demands with one read/decode of root/pubspec.yaml per selected
normalized binding through its existing traced provider and shared strict YAML
reader. Ordinary selection of dependency_overrides additionally selects
root/pubspec_overrides.yaml, immediately after the main file in binding order, for
dependency_overrides only. Structural MAIN presence adds no companion read.
Each selected file is an independent synchronous read/decode/admit transaction.
A missing main file is unknown. Only confirmed terminal absence makes the
optional companion empty; inaccessible, dangling or
invalid intermediate routes remain unknown. No exists-then-read duplicates a
present file acquisition. A whole-document unreadable/nonregular/nonmapping,
syntax or duplicate-key failure admits no occurrences from that file and never
discards completed other-file facts. After successful decode, each selected
dependencies/dev_dependencies/dependency_overrides section is enumerated
independently. For ordinary validation, an absent/null section is empty and a
nonmapping section is unknown without suppressing the other sections. A section
unselected by both the ordinary and structural demands is skipped. Raw override
names in both selected files are independent occurrences for any value, including
null, scalar, sequence or source mapping.
Repeating, replacing or nulling a name in the companion never erases a base
occurrence. Upgrade
the CLI before opting in: older binaries reject the new optional section.
Only a compact root-to-native-collection-to-name-to-ordered-occurrences index,
one immutable main-manifest identity fact per root, and
attributed unknowns escape the synchronous transaction. Each native collection
also retains explicit main-name completeness, independent of diagnostics.
For exact-section required names, absence requires a successfully decoded MAIN
mapping and completed enumeration of the selected section. Absent/null sections in
a valid MAIN mapping are complete empty scans. Invalid or non-string entry keys
cannot match accepted required ASCII names. Ordinary sections retain those
entry-level unknowns alongside known missing or present names, and valid peers
remain eligible. Structural MAIN presence uses its own raw completeness rules
under package discovery membership, including the complete-empty treatment of
known nonmapping sections. A failed or nonmapping MAIN document supplies no raw
absence proof. Missing, failed, unfinished or cancelled MAIN scans never imply
absence, and a companion never supplies MAIN completeness. Occurrences carry their
actual logical file path; membership is represented solely by the enclosing keys; no manifest bytes, YAML trees, persistent cache or invented source/context cells
are retained. Source observations, actual ownership and compiler membership do not
gate this acquisition.

Assessment evaluates completed occurrences under the same project raw-conflict gate as
source facts, including after SDK/context preparation failure. For ordinary
declaration rules, emit
PACKAGE_DEPENDENCY_NOT_ALLOWED with the exact dependency and section in message,
logical manifest path, explicit project_id, and first deny-element or allow-field
rule_pointer below the original binding/section. Acquisition and section failures
emit PACKAGE_DEPENDENCY_ANALYSIS_FAILED only for sections selected by an active
binding rule or central placement. Use the exact section and original pointer in
the message and at that section's pointer. Whole-file failures attribute each
ordinarily selected section independently to its actual file. Unavailable proof
for an applicable structural MAIN requirement emits STRUCTURE_UNAVAILABLE at its
original main_required element. Null ranges are
permitted. Counts and source-edge projections remain truthful; incomplete/2 retains
independent findings, and an unavailable SDK still prevents complete analysis.
A completed main scan missing an exact-section required name emits
PACKAGE_DEPENDENCY_REQUIRED_MISSING at that name's first original required element,
with the actual main manifest path, project and null source range. Incomplete
scans retain PACKAGE_DEPENDENCY_ANALYSIS_FAILED, without inferring missing names.
Direct manifest faults do not become compiler listing-failure history.

Cancellation guards bracket read, parse and section admission; deliver pending
signals between completed file transactions and before SDK work. Stop new manifest work
after cancellation is observed and retain completed rows. Skipped ordinary
sections are unknown. Skipped structurally selected sections supply no absence
proof for their MAIN union. Issued synchronous work is not preempted. Existing
terminal retirement, ordered raw merge and independent recheck retain all original
observations and aliases, including parse/preparation failures. Conflicted suppliers
are withheld before evaluation; late changes make the report incomplete without
erasing independent findings. SDK preparation caches only observations actually
used during preparation, captured before project-journal deduplication. Warm
projects inherit all those inputs, including inputs already observed by the first
project, without inheriting its unrelated pre-SDK manifest observations.

### Local path constraints

Each native section additionally accepts `constraints: {core: {source: path,
roots: [{project: main, root: packages/core/}], entrypoint: lib/core.dart}}`.
Keys are exact bare Pub slots. The closed requirement has exactly source:path,
a nonempty root-reference list and one exact portable package-relative file.
Normalize root refs as directories, retain first duplicate pointers, and require
exact registered bindings with resolved module roles. The source binding also
needs an explicit/inferred role. Reject malformed forms, unknown sources/fields,
unknown refs, escaping roots and nonexact/escaping/directory entrypoints before
publishing the single immutable Plan; loading never probes those targets.
Static declaration/required impossibility still rejects before acquisition.

Only actual constrained occurrences acquire details. The concrete Pub form is
exactly `{path: nonblank String, version?: String or null}`; any other/unknown key,
even null, scalar/null value, control/NUL or unsupported constrained platform
spelling violates source. Preserve native path text. Resolve relative text from
the original declaring main/companion directory, including file-only manifest
aliases; canonical MAIN is an identity, not a replacement relative base. Full
local absolute paths are allowed only when physically equal to a permitted bound
root inside the repository. Windows constrained paths reject drive-relative,
root-relative, UNC and device forms; POSIX backslash remains a literal native
character. These spelling restrictions do not alter unconstrained origin proof.

Finish all selected source documents in configured main/companion order before
resolving O(D) temporary demands. Each demand observes its original actual route
and permitted root routes; static target registration alone reads no target MAIN.
Prove an actual directory and strict regular mapping pubspec whose valid native
package name equals the current Pub slot. A known matching permitted root proves
root admissibility even if another candidate route is unavailable. Continue
independent target-name, entry and scope proof, retaining candidate incompleteness
only for surviving role/access admission. With no known match and unavailable
candidates, roots remain unknown and no target MAIN is read. The shared native
transaction traces the original route first and obtains its expanded parent plus
original literal terminal component from that same walk, before final-alias
expansion. One analyzer-owned content read uses that normalized read route,
preserving the original leaf-name device safeguard, type-before-open and same-read
bytes/canonical identity. Supplied bytes are not reread; failed reads are not retried
for evidence. Exception paths retain the original request and incoming analyzer
stacks. The derived read route ends synchronously; the ledger and independent final
replay retain the original native route. Read every actual
demand before consulting a project-local canonical-MAIN/content-identity memo.
A successfully decoded source mapping can supply its compact name despite an
unrelated section fault; a failed document supplies no known name. Stable invalid
or unavailable decode results retain only compact validity, never YAML/error-source
objects. Memo reuse saves semantic decode only, not native I/O, route/root/owner
proof or final rechecks. Source text/YAML/bytes end before every yield; consumed
raw demands are dropped, and memo/demands end with project acquisition.

Target entry must be regular, canonical inside the proved package, and exactly
representable as a portable repository file without backslash/Unicode renaming.
Retain demanded canonical MAIN and admitted path identity even through later
name/entry failure. After the raw gate, associate all actual source and demanded
MAIN suppliers, including every physically matched allowed binding alias across
projects. The physical role table above applies with no first-role winner.
Required/central binding uncertainty remains independent; path-only role/access
uncertainty is conditional on the occurrence's surviving stage. Demanded target
roles belong to the actual eligible requester. A static reference to another
project never creates that project's independent source obligation or promotes
its absent/failed/raw-conflicted coverage. Actual eligible source obligations
survive association reuse when a demand supplied the same endpoint first. Known target
excluded/outside_scope/unowned state denies first; actual entry ownership must
agree with its admitted target binding role. A source-role uncertainty cannot
mask this known target mismatch; source role is required only for access, while
independent required/central source-role findings remain. Then one shared Plan file predicate
uses the declaration-owner ID through same-owner, direct grant, layer and exact
public membership. The manifest is never fabricated into a source file, and its
explicit role grants no target privilege. Assessment uses the same local-target
status/reason mapper as import attribution.

Occurrence principal order is placement, section name, source form, permitted
physical root, target name, entry containment/role, then file access. Source/root/
entry constraint failures emit PACKAGE_DEPENDENCY_CONSTRAINT_VIOLATION at source,
roots or entrypoint; target-name failure points at that slot's constraints entry.
Messages name dependency, native collection and stage. Admitted scope/direct/layer/
public denial reuses existing local-target codes and original Plan pointers,
without a second generic constraint finding. Confirmed terminal absence,
nonregular targets, stable InvalidIntermediate and stable UTF-8/YAML syntax,
duplicate/nonmapping/invalid/mismatched name are known violations. Unconfirmed
absence, inaccessibility, unexpected decoder/I/O failure, cancellation or unstable
proof is unknown: PACKAGE_DEPENDENCY_ANALYSIS_FAILED at the needed stage. Prepare
these genuine partial flags before project coverage. Earlier decisive placement,
name or source findings do not acquire a synthetic dependent unknown; independent
source-document/section/compiler/input failures and required findings survive.
Invalid-intermediate certainty first admits actual failed-prefix evidence plus a
compact private negative-route fact referencing that observation in the same
ledger. The prefix is a regular file, confirmed absence or supported native-kind
refusal; the requested unresolved full route has no fabricated endpoint or alias.
Prefix content is acquired/rechecked once through its own row. Independent original
negative-route and every-old-hop replay detect changed first prefixes and new hops
bypassing unchanged prefixes, with changed attribution at the actual original
failed-prefix baseline. Raw route/hop conflict admission and warm supplier copying
preserve this mode. Unstable/unavailable prefix or route proof stays operational
unknown; optional existence probes reuse this admission without duplicate work.
FIFO and Unix-domain socket refusal retains a compact private route/kind/endpoint/
old-hop fact in the same authoritative observation ledger. It opens no special
leaf and invents no file/absent content input or hash. One actual endpoint-parent
inventory supplies the public input evidence; truthful original-to-canonical
aliases remain public in the existing shape. The private fact participates in raw
conflict quarantine and independently replays the full original native route and
every old hop, even after another failure. Stable refusal rechecks cleanly; kind
replacement, appearance/disappearance or alias retarget marks the original/baseline
leaf changed, without opening its replacement. Warm copies preserve this factual
mode and supplier attribution. Unavailable/unstable kind or parent evidence stays
unknown. No solver, discovery, effective override merge, project execution or declaration-
based compiler-origin inference is added. Upgrade before opting into these fields.

## Executable coverage of the extension

[`entrypoint_oracle.dart`](entrypoint_oracle.dart) is a finite policy-only reference exercised by the
[public contract](../../test/contracts/public_contract_test.dart),
[public boundary](../../test/contracts/public_boundary_test.dart),
[package declarations](../../test/contracts/package_declarations_contract_test.dart), and
[external dependencies](../../test/contracts/external_dependencies_contract_test.dart) tests.

Linked fixtures bind an allows result or owned-source resolved-edge report to a policy, validating decisions and boundary diagnostic evidence. Its check comparison covers owned-source edges and independently supplied finite raw declaration names bound to explicit project/root/section and actual file inputs; repeated names in different files remain distinct. It compares original central-placement/deny/allow/required and path-stage/access pointers, code, path, project, null range and dependency/section message tokens. Constrained rows supply independent source-form, physical root/name/entry validity, matched binding, portable entry and role-admission facts; they do not derive native proof from URI spelling. Required comparisons additionally receive independent main-file section completeness facts in declaration_scans; occurrence files remain separate inputs. These finite facts do not establish that any real native enumeration completed. File-level source ownership and compiler/discovery diagnostics remain outside that comparator. Literal-entry cases additionally compare independently supplied decoded spellings, with correct and omitted/wrong verdict, first-pointer, project and source/range challenges. Package and SDK/embedder target examples additionally supply independent occurrence-scoped file/null facts keyed by exact project/context/source/range/kind/specifier/type/resolution selector; one index is prepared per finite comparison. Two distinct occurrences may share a public identity/key yet select different files. This bounded supplied wire projection does not reconcile indistinguishable actual compiler positives; Assessment owns that admission. Correct/wrong verdict, target-before-literal pointer, project/source/range, missing unknown and empty-allow challenges remain otherwise valid reports. Named endpoint examples supply explicit independent identity-to-key inputs in fixture registration; the finite oracle never derives a proof key from a public URI or certifies its physical origin. Dedicated unit tests verify target classification is retained with an unowned source. This suite neither implements Archway nor certifies compiler extraction, CLI argument parsing, filesystem behavior or platform compatibility.

## Repeated logical Dart evidence

Assignment freezes one candidate per admitted logical project/context pair, not per original compiler object. B's project-only discovery reasons reach the ordinary project diagnostic exporter; D generates no new discovery diagnostic. F retains its separate file-level ANALYSIS_CONTEXT_DISCOVERY_FAILED after a failed assignment, with null project/range and the existing failed-assignment message.

After terminal retirement, the [ordered raw observation merge](#cross-project-observation-conflicts) determines affected project IDs before Assessment decides each representable repeated project/context/file group. For each group, a raw-invalidated project discards its repeat scope without adjudication or derived repeat messages; otherwise Assessment reconciles the group once. This does not impose a relative order between discarding a group and reconciling an unrelated group. All group decisions precede per-file unresolved-project IDs, monotonic conflict downgrade and coverage projection, before original fact/policy admission. For an eligible group, associate each real append with its original cell, actual directive occurrence in that parsed source and actual per-directive operand ordinal. A single part or part_of has ordinal zero. Preserve full public range endpoints as lexical shape; neither final wire equality nor spelling reconstructs occurrence identity. Attribution is repeat-only, uses the original emission without additional source/line-map snapshots or compiler/provider work, and is consumed before independent G/report.

At an exact original occurrence/ordinal, incompatible positive lexical shapes (source, full public range, directive kind, specifier and type_only) withhold the entire slot, including contextual unresolved positives. With compatible shape, competing proved semantic endpoints likewise withhold the entire slot, never falling back to unresolved. Local endpoints compare canonical_file_uri and accepted nullable path, not via_path; external/builtin endpoints compare exact kind, public identity and their proof-bound internal dependency key. Keep every genuine wire alias variant of one compatible proved endpoint. A matching unresolved occurrence is positive shape evidence, not endpoint dissent: compatible proof supersedes its unresolved fact but not its genuine diagnostic; with no proved endpoint, retain one exact compatible unresolved wire fact. Absence never vetoes independent evidence. Other original occurrences and ordinals remain independent, even with identical spelling or wire output.

After that lexical/base gate, every actual compatible proved named supplier contributes its optional file facet before wire deduplication. Unavailable or differing positive files make only file-dependent target decisions unknown; absent/unresolved peers do not dissent. The optional file is never part of base endpoint identity or public JSON2. Empty target allow remains known, preferring an agreed exact deny when available and otherwise its allow field. Once-only policy evaluation and genuine file uncertainty precede coverage projection, preserving failed/not-attempted/partial cell outcomes and unrelated unknowns.

Coverage uses original terminal cell outcomes and exact attributed slot-and-wire inventories, as sets, not multisets. All eligible originals complete with concordant inventories, including authentic empty, gives complete. Different genuinely complete inventories, including presence/empty, original location/ordinal or actual wire alias differences, give partial without removing compatible positives. All skipped gives not_attempted; only failures among attempts gives failed; any other genuinely useful complete/partial work gives partial, even with no surviving fact. A partial peer's reliable fact survives a complete-empty peer. Original cell outcomes and actual once-per-project file/analyzed counts remain unchanged. A repeated group with incompatible shape/targets or differing complete inventories emits exactly one F-owned DART_ANALYSIS_FAILED unknown, scoped to project and file, null range, with message `Dart context <full-ID> has inconsistent repeated evidence.` Distinct affected full IDs remain distinct under final diagnostic normalization. No fabricated raw observation or operational error accompanies it; genuine faults/unknowns survive. The owning project is at most partial.

The full verdict precedes original fact and policy admission: neither a disputed nor raw-invalidated original is evaluated then erased. Surviving aliases retain their exact public facts and existing exact policy-finding deduplication. Final exact-value normalization and G's independent recheck remain unchanged. Unexpected F exceptions are not caught or converted to partial publication.

## Cross-project observation conflicts

Consume the frozen admissions and single pre-extraction semantic assignment defined by the [assignment contract](../assignment/design.md#algorithm-and-evidence). After every returned handle's terminal close attempt and detachment, merge the unchanged parent Plan/corpus observation prefix first, then all project providers sorted by project_id, including failed and empty projects. Preserve each provider's literal local emission order across admission, extraction and any already pending work that settled by close; do not merge all admissions ahead of all extraction rows or deduplicate before conflict detection. Actual cleanup outcomes are separate from observation rows: closing need not read or create any input. Retain one baseline per kind+location and one alias baseline per observed URI for output representation. Detect conflicts by underlying physical/observed location independently of semantic input role: a source/config/resolution/sdk role difference cannot hide incompatible observations of the same location. File/directory type changes also conflict. Presence, hash or canonical-mapping disagreement marks the location in changed_inputs and emits INPUT_CHANGED with incomplete/2, even if final revalidation matches one observation. INPUT_CHANGED identifies earlier conflicts with only the actual incompatible bucket participants and separately identifies changes detected during final replay; both phases can apply to one resource. Distinct external resources use their encoded absolute URI in the message and a null repository path. Late replay changes preserve qualified facts and findings without reassignment or project requalification. Never silently overwrite. Baseline order selects a deterministic representation, not privileged truth. Revalidate all recorded observations and aliases independently; the merged baseline must not erase checks of conflicting evidence.

Invalidate facts from every project whose inherited input manifest depends on a conflicting key or mapping, including the baseline supplier. Facts inherit the entire project manifest, so this removes all facts of each affected project. Keep unaffected project facts and independently established violation diagnostics under the incomplete result and change diagnostics. Do not recompute a clean result from only surviving facts.

A conflicting inherited input also invalidates that project's discovery. Preserve historical candidates and descriptors, mark discovery_complete false and include the affected project in unresolved_project_ids for the relevant language. Uncertain uniqueness prevents assigned: use failed even with one unaffected positive candidate. Previously analyzed affected files become partial; other files use failed/not_attempted as applicable. This is a monotonic downgrade of the existing assignment, never a rerun of candidate cardinality, selection or discovery. Affected project coverage is partial, never complete. Retained unaffected facts stay context-marked; do not invent a selected ambiguous context.


## Acquisition coverage and operational faults

A file with no attempted positive cells is not_attempted, including frozen candidates skipped after delivered cancellation. An assigned file uses its selected logical group's [terminal repeated verdict](#repeated-logical-dart-evidence), or its original cell's actual coverage when unrepeated. Otherwise any complete or partial attempted cell yields partial; actual failed attempts with only failed or skipped peers yield failed. An unresolved-target contextual edge with a proved directive identity, context and span is reliable partial evidence, not a proved target; an empty/pre-fact fault is failed. Keep retained independent facts and their boundary findings.

Project status uses its own actual admissions, attempts and evidence, not public aggregate counts. Inherited conflict takes precedence and yields partial even for a no-handle supplier with zero attempts, without granting discovery or facts. Otherwise complete requires finished admission, every eligible cell verified, complete repeated-group verdicts and no project error or unknown; a proved zero-positive project can complete. A project with a proved descriptor or nonmembership but incomplete admission is partial even with no positives and zero counts. Entirely unopened or unproved admission is failed. Admitted work wholly skipped after delivered cancellation is partial. A selected cell with retained reliable evidence and an unresolved unknown is partial even with no tool error. A sole disposal error leaves file assignment and coverage unchanged, makes its project partial (including a proved zero-positive project with zero counts), and the report incomplete/2.

Public project files count distinct aggregate rows containing its candidate. Public analyzed_files counts those same rows whose aggregate analysis is complete or partial. Thus an overlap can legitimately report one analyzed file for each of p and q while actual private progress is p=1, q=0 and the shared file is partial. These public counts do not certify work in each candidate project.

After SDK admission, actual constructor/admission/extraction throws and newly recorded provider getChildren failures use owning-project DART_ANALYSIS_FAILED in tool_errors, including compiler-handled failures with a recorded delta. Do not invent a source path/span for these operational project errors. A normal defensive non-ParsedUnitResult is instead the existing file-attributed DART_ANALYSIS_FAILED unknown with failed attempted coverage, not an operational tool error. DART_PART_OWNER_UNPROVEN remains a directive-attributed unknown with its actual source/span; independent forward target evidence may survive it. Preserve original provider failure history separately from the actual input rows. Each actual provider catch retains one detached listing event with attempted directory display identity, operation and safe available detail; consume every newly delivered event independently in original delta order at admission or current-cell extraction. These events are not observations. Include stage-specific literal recovery for generic admission, extraction, listing and close failures, without adding a summary to generic-only stages. Each actual parsed-unit diagnostic retains file-level DART_PARSE_ERROR, the native diagnostic code and a source range only when matching native source identity and bounded offset/length prove it through that unit's line map; valid zero-width ranges remain valid. Report actual effective/override/package language facts and the existing SDK/analyzer bounds without reinterpreting the admission predicates. Repeated B descriptor/membership and F evidence rows keep their exact mandatory messages and per-ID cardinalities; add recovery at the actual disagreement stage without combining them or altering eligible facts. Final independent recheck reobserves the actual ledger without acquisition, reassignment or corpus rediscovery.
