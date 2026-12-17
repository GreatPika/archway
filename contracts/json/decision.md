# Archway public machine contract

Use [policy](policy.schema.json), [results](public-result.schema.json) and
[export diagnostics](export-diagnostics.schema.json) for exact shapes. This
contract defines their meaning. The CLI accepts only policy version 2 and writes JSON 2.
Policy, response and package versions advance independently.

## Transport and versioning

Default output is one complete UTF-8 JSON object plus LF on stdout, including
usage and operational failures. No BOM, truncation, streaming, logs, timestamps
or measured durations in results. Diagnostics may quote configured limits.
Use stderr for human logs, except [export](#export-has-a-separate-transport).
Dispatch on the exact integer schema version. Incompatible response shapes
require a new version. Unknown versions cannot be coerced. Diagnostic codes
are extensible uppercase tokens with stable meanings.

Keep nullable fields and empty arrays. Always identify Archway. Report the Dart adapter on valid declared
Dart checks, including failed SDK preparation. Report the SDK only after
admission, retaining it on later failures. Otherwise Dart metadata is null.

Use the absolute canonical root and normalized relative policy path when
selected, null before selection or for an inapplicable policy. Hash the exact
accepted policy bytes as `sha256:` plus 64 lowercase hex digits even for
malformed YAML. Without accepted bytes the hash is null.

Explicit text mode projects the same completed status, exit, selected policy,
counts or coverage and all applicable diagnostics with original attribution.
Usage errors still use JSON. Help, version and export have separate transports.
Use the recognized command even on invalid arguments, null for unknown or missing commands.
Help and version return plain text and exit 0 without loading policy or starting adapters.

## CLI grammar

```text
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
export [--policy PATH] --format mermaid|html [--explorer-dictionary PATH] [--out PATH [--overwrite]]
```

--root may appear before or after the command. All named options accept the separate value form shown; --name=value is also accepted for one-value options, but --paths requires two following operands. -- ends option parsing. No short option aliases. Each option may appear at most once; unknown/repeated flags, extra/missing operands and incompatible modes return usage_error/64 before side effects. Global --help and --version return plain text and exit 0 only when used without an operational command; COMMAND --help returns that command's help without other operational options. --policy defaults architecture.yaml for read commands only. Arguments not defined here (including --json, --human, --force and export formats other than mermaid or html) are usage errors. There is no automatic parent-directory lookup. Explicit --limit and --offset are accepted only by node catalogue; details have neither pagination nor truncation.

## Exact status/exit mapping

- ok / 0: successful query, allowed decision, complete clean check, created init or prepared dry-run.
- negative / 1: owner unmatched; node --path unmatched; allows denied or undetermined; complete check with violations.
- incomplete / 2: check has valid policy but incomplete evidence, including unavailable runtime, partial analyzer failure or changed input. Every known violation remains in violations.
- invalid_policy / 2: reading succeeded but policy parsing, format version, structural validation or policy semantics failed. check has policy_valid false and analysis_complete false; other query payloads are null.
- error / 2: I/O, unknown node ID, init conflict/write failure, or unrecoverable command failure. check carries the available report; init carries its outcome after template/root selection; failures before init can prepare an outcome have null payload (specified below). No reliable facts are discarded by mapping a recoverable analysis failure to error.
- usage_error / 64: wrong arguments, unknown command, invalid --root/--policy syntax, negative/noninteger pagination, incompatible flags, unsupported command option. payload is null and no writes occur. init --policy is always this case.

Reject usage before effects. Missing or non-directory roots are usage errors.
Access failures give error/2. Follow the selected policy through links to
a regular file. Failed type checks or reads give POLICY_READ_FAILED with
error/2 and no hash. A global failure may
prevent validation. Invalid policy stops inspection. A project failure leaves
other projects eligible. Incomplete outranks violations, which outrank success.
Warnings never change the exit code.

Cancellation before policy publication, including before loading or during
reference probes, yields POLICY_LOAD_CANCELLED, error/2. Keep the hash only
if the loader accepted all bytes. Return null query payloads or a check report
with both validity and completeness false. Start no queries, adapters or writes.
Cancellation after publication gives INSPECTION_CANCELLED, incomplete/2,
retaining findings. An issued SDK request may still finish.

Successful policy commands require root, policy path and hash. Errors require
a diagnostic. Use the envelope for queries, init and global check failures.
Keep check findings in their respective payload channels without duplication.
Valid-policy warnings go to the query envelope or check warnings. Validate and
check warn EMPTY_PLAN exactly when both projects and nodes are empty.

## Typed command payloads

- `validate` reports validity and project and module counts.
- `owner` classifies the normalized path. Exclusion precedes scope and ownership.
  Only owned paths have an owner ID.
- `node` sorts by ID. Default offset is zero and limit unlimited. Require
  offset ≥ 0 and explicit limit ≥ 1. Omitted equals total minus returned,
  including both sides of the window. Beyond the end return an empty list.
  Details show normalized owns, sorted unique public files and both directions
  of declared neighbors, without source or recursive expansion. Unknown ID
  gives UNKNOWN_NODE_ID, error/2 and null payload. An unmatched path gives
  a null node with its ownership result.
- `subsystem` lists every declaration by ID, including empty ones, with
  total equal to returned length. Omit the implicit root. Detail includes
  outermost-to-parent ancestors, ID-sorted immediate children and ordered
  layers with ID-sorted members or null when absent. Root declarations have
  null parent and no ancestors. Unknown or module ID gives
  UNKNOWN_SUBSYSTEM_ID, error/2, null payload and loaded identity.
- `allows` is policy-only. Use `ids` for two existing modules (module scope)
  or `paths` for two exact files (file scope). Directory intent,
  including root or final dot segments, gives usage_error/64. File queries
  resolve ownership, then apply [direct bans](#named-direct-dependency-bans).
  Ordinary permissions pass for the same owner (same_owner). Cross-owner
  access needs a direct grant and, for files, exact public membership. Policy
  admission enforces layer order for every grant. Ordinary denials use
  not_allowed or target_not_public with the source allows or target public
  pointer respectively. Grants (declared_allow) and undetermined decisions
  have null pointers. Queries need no physical proof.
  The version 2 response schema continues to accept archived layer_not_allowed
  results and the historical LAYER_DEPENDENCY_NOT_ALLOWED diagnostic. Current
  commands report invalid_policy for the offending declaration.
- `check` counts each [corpus file](../assignment/design.md#corpus-and-assignment)
  once, partial and complete files as analyzed, all reported edges and every
  declared project. Complete requires full traversal, assignment, file and
  project coverage, successful rechecks, no changes, unknowns or tool errors.
  Invalid policy gives empty facts and zero counts. Empty scope can pass
  after recheck. An empty plan with sources retains SOURCE_UNOWNED and the
  context or unsupported-source diagnostic for each affected file.

Identify failed projects individually. For a missing candidate describe actual
discovery and recovery without guessing exclusion. For ambiguity name every
pair in deterministic order, including equal descriptors across projects.
Only actual admission summaries count final failed paths listing that project
as unresolved, including zero. Extraction, disposal and replay are separate.

Dart emits import, export, part and part_of facts. Local via_path records the original resolution alias. Outside-root local has path null and remains a known local outside_scope violation, never external. external/builtin use identity; unresolved uses its kind and a corresponding unknown. Ranges are 1-based UTF-16 line/column, end-exclusive, with ordered endpoints and a path equal to the source when attached to an edge. Diagnostic spans may be zero-width; edge spans must be nonempty. The complete fact list retains reliable edges even if the containing file has partial coverage.

## Input identity and determinism

Identity covers actual read inputs: policy, source, config/options, manifests/lockfiles/package_config, resolution metadata, SDK files and directory inventories. location is either repository + normalized path or external + absolute canonical_file_uri. Input baselines use the admitted canonical endpoint for present entries and the safely expanded missing endpoint for confirmed terminal absence. This distinction is evidence, not permission to own an external path. The external filesystem-root URI file:/// represents a present inventory input only; file inputs, absent probes, edge targets and file aliases cannot use it. changed_inputs may retain this exact root location when a matching present inventory baseline is recorded. Never invent a repository-relative path for an external directory. A present input has SHA256 of its exact bytes; inventory hashes canonical UTF-8 JSON of the sorted immediate entry tuples [name,kind] (kind file/directory/symlink/other), so additions/deletions are observable. An absent resolution probe is presence absent with hash null and is rechecked for continued absence. Entries are unique by kind+location, ordered lexicographically by kind then canonical location. SDK/adapter versions also remain visible in tool_versions. No secrets or file contents appear in identity.

The identity aliases array records each differing observed-to-baseline mapping as observed_file_uri/canonical_file_uri, ordered by observed URI, including safely expanded absent endpoints. Observed URIs preserve native dot segments losslessly and serve as output/conflict keys, never as the authority for replay. Each immutable observation retains its original native absolute route alongside its content identity, baseline endpoint and completed hops, including observations copied during warm SDK preparation. Recheck every original route and every old hop independently, even after another check fails; neither URI reconstruction nor old-hop checks alone can replace original-route replay.

For normalized legacy routes, changed_inputs retains the observed alias location. Its external canonical_file_uri is then an absolute normalized observed URI, which need not be a realpath; this does not change the canonical endpoint meaning of present input baselines. For a native route containing meaningful dot segments, changed_inputs uses the original baseline canonical or safe absent endpoint, never the newly retargeted endpoint or a lexically collapsed route. For example, alias/../core resolving to actual/core reports actual/core on change, and absent actual/missing appearing reports actual/missing. External baselines retain their actual absolute endpoint URI. INPUT_CHANGED uses the same location projection and has no repository path for an external endpoint. An unrepresentable truthful location remains unknown/incomplete; do not fabricate a repository path or invalid JSON. If a raw policy route has no acquired physical baseline, retain its accepted-byte policy hash and explicit observation-failure or policy-rejection diagnostics, but withhold the unproved identity location. Rejected policy starts no additional physical acquisition. Private analyzer metadata may include richer per-fact provenance; it is not silently substituted for missing input evidence.

Acquisition refusals retain detached operation, actual attempted resource or verified failed component, safe reason and recovery action. They do not create native observations or absence. Otherwise indistinct content-read refusals use INPUT_READ_FAILED; known route, kind and listing failures retain their specific classifications. Source and search coverage keep their own logical gap keys, while messages identify the truthful physical resource. Only dependent discovery and exact required unknowns receive those details, preserving each original project, path and pointer. A listing refusal can retain genuine directory-kind proof without claiming a successful inventory. Exact required targets keep their existing deduplication, proof reuse and precedence; skipped cancellation creates no refusal and no retry is issued for diagnostics.

Recheck every recorded input and every traversed corpus inventory before returning. Changed/appeared/disappeared entries are changed_inputs, and INPUT_CHANGED makes analysis incomplete. Every invocation resets rechecked to false. Each failed original row or old hop emits INPUT_RECHECK_FAILED with detached operation, actual safe resource, refusal reason and recovery; continue every remaining original attempt in order without a second pass or diagnostic probe. Any failure leaves rechecked false, including failure after an earlier successful replay, and makes the report incomplete. This is observed consistency, never an atomic snapshot; atomic_snapshot is always false. Tracking only positive reads is insufficient because newly created missing targets and corpus files change the outcome. Hashing uses exact bytes and filesystem names, not reserialized YAML or edited policy normalization.

Normalized output paths use /, no empty/. /.. segments, with ./ as the sole root-prefix exception, in accordance with the path matrix. File source/input positions cannot use a directory prefix. Canonical URI encoding and case/Unicode rules follow the matrix. Module/subsystem catalogues, node neighbors and projects sort by ID, path sets by normalized path, candidate pairs by project then context, facts by source then range then kind/specifier/target, diagnostics by path/range/code/rule_pointer/project/message (null before strings). Ties deduplicate exactly identical values, not distinct edges. Init paths keep fixed architecture.yaml then ARCHITECTURE.md order. Sets in the plan normalize duplicate entries; deterministic ordering does not authorize truncation.

## Stable context IDs

Use the [canonical descriptor and hash](../assignment/design.md#context-identity)
for configuration identity, independent of traversal order and content freshness.
Sort each project's distinct admitted contexts by ID. Each candidate and edge
must reference a descriptor. Failed discovery may leave an empty table.
Use input hashes to detect content changes.

Unrepresentable source paths make analysis incomplete. A valid check must
include a policy input matching the envelope hash. Only a failed physical
baseline permits an absent row with a known hash, incomplete analysis and
INPUT_OBSERVATION_FAILED or INPUT_READ_FAILED at the policy path with no
project, pointer or range. A mismatched row never qualifies. Recheck accepted
kind and digest on the original normalized route without inventing a location,
alias or supplier. Raw-dot routes without a baseline add no location or replay.
Each fact must reference a covered source and an actual candidate pair,
including partial and ambiguous cases. Complete reports have no unresolved facts.

## Safe init, including partial outcomes

Plan `architecture.yaml` then `ARCHITECTURE.md`. Dart is the default template.
Template selection affects comments only. Start with a flat version 2 policy
and empty subsystems. The generated guide covers recovery, querying permissions
before coding, running check and application tests, and approving policy edits
separately. Leave agent, CI and editor settings untouched. Dry-run includes both complete planned contents in order.
Otherwise planned contents are empty.

Check both names against root entries without following child links. Compare
ASCII case-insensitively on every host. Any match including a dangling link
conflicts. Report the planned spelling in paths and the actual spelling in
the message. Leave unrelated entries including ARCHITECTURE_AGENT.md alone.

| Outcome | Meaning |
| --- | --- |
| planned | Dry-run passed without opening outputs. No creations, conflicts or residuals. |
| created | Both exclusive creations succeeded. No residuals. |
| conflict | Preflight found existing targets. No creations or residuals. Dry-run also returns exit 2 with planned contents. |
| rolled_back | Failure left no created paths, including failure before creation. |
| partial | At least one created path remains or cannot be confirmed absent. Report INIT_WRITE_FAILED and INIT_ROLLBACK_FAILED for residuals. |

Never auto-delete. Record every successful creation even if later removed.
Residuals are a subset needing manual inspection for replacement. A race after
the first creation may identify the conflicting target but uses rolled_back or
partial. Before root admission return error/2 with null payload and a diagnostic.
Later operational failures include the outcome. No crash atomicity, protection
against concurrent replacement or output guarantee after forced exit or broken stdout.

## Export has a separate transport

Render all declared modules and only direct declared grants before layer
restrictions. Label that distinction and include the policy hash. Use safe
deterministic IDs and escape user text. Omit observed edges and nested structure.

export --format mermaid|html [--out PATH] [--overwrite] never writes JSON to stdout. --overwrite without --out is usage_error/64. --format is required; choose mermaid or html. Successful stdout export: complete Mermaid text or standalone HTML document plus LF, exit 0. Successful file export: stdout empty, file contains that same text. No analysis runtime/adapters are needed; installation prerequisites remain as specified in compatibility/delivery.md. Existing output is rejected without explicit overwrite; failure is error/2. Before writes, reject intermediate links/non-directories and final links/nonregular files as exposed by dart:io. For an explicitly requested overwrite of an existing ordinary output, compare its filesystem identity with the selected policy after resolving the policy route through links. If they identify the same file or distinct identities cannot be established, refuse before opening the output for writing: error/2, EXPORT_WRITE_FAILED, with normalized out as its diagnostic path and the previously admitted policy identity and warnings retained. A distinct ordinary output is overwritten in place. Exclusive creation, type and identity checks, and opening are separate operations; concurrent path replacement is outside the supported working-copy model. An unreadable or nonregular policy target is a read failure with error/2 and POLICY_READ_FAILED; cancellation during loading is error/2 and POLICY_LOAD_CANCELLED without an output write; policy parsing or validation failures are invalid_policy/2. Argument failure is usage_error/64.

stderr is empty when export has no diagnostics. Otherwise it contains exactly one export-diagnostics schema JSON object plus LF, with no interleaved human logs. This applies to success warnings and errors. On any reported error stdout is empty; render and validate in memory before writing stdout. Identity refusals preserve the selected inputs and existing output bytes under the ordinary-working-copy model. A write failure after admission does not guarantee preservation of the old output. payload has the selected format mermaid or html (null if format not recognized) and out normalized root-relative (null for stdout or unavailable parsing). command is export, warnings status ok/0. Consumers must not expect an ordinary public-result on this channel. These guarantees cannot prevent partial bytes if the OS terminates the process or the output stream itself fails mid-write.

### Explorer interface dictionaries

`--explorer-dictionary PATH` requires HTML and the same lexical root-relative file syntax
as `--policy`. After policy admission, read the UTF-8 regular file through links.
Read failures use `EXPORT_DICTIONARY_READ_FAILED`. Invalid UTF-8, JSON or dictionary
data use `EXPORT_DICTIONARY_INVALID`. Both return error/2 with the dictionary path,
keeping policy identity and warnings. The output identity guard also protects
the selected dictionary.

The JSON object requires exactly `version` (integer 1), `locale` (two or three
letters, optional four-letter script and two-letter or three-digit region,
joined with hyphens) and an `entries` object keyed by the [English dictionary keys](../../tool/explorer/src/english_dictionary.js).
Duplicate JSON properties use the last value. Values are nonblank strings or
plural objects using `zero`, `one`, `two`, `few`, `many`, `other`, with `other`
required. Preserve the English entry kind and exact argument set in each
template. Braces delimit arguments such as `{count}`. Names start with an ASCII
letter and use only ASCII letters and digits. Entries render as text.

HTML embeds the dictionary. Translated plurals use its locale or their `other`
form if the locale or category is unavailable. Missing keys use English with
English plural rules. Version 1 identifies the dictionary format. Keys, entry
kinds and arguments may change between releases. Match the English dictionary
shipped with the exporting CLI and remove obsolete keys such as `source.missing`.

## Policy shape and parser rules

[Policy schema](policy.schema.json) validates parsed data. JSON numbers such
as `2.0` satisfy the schema's integer constraint, but YAML version must parse
as an integer. YAML `2.0` fails at `/version` with POLICY_SCHEMA_INVALID before
semantic validation. Omitted node contracts default to an empty list. A module
can own no paths. IDs are case-sensitive and unique within their namespace.
Unknown allows IDs, overlap between different owners and roots escaping the repository fail semantic validation. Self allows is redundant and normalizes away because ordinary intra-module access is inherent; named direct bans remain independent; duplicate allows/contracts/owns/public normalize without double count. public: [] explicitly closes the module to incoming cross-owner file dependencies; it does not restrict same-owner edges.

Read one UTF-8 YAML 1.2 document only. Reject duplicate mapping keys at every level, non-string keys, every explicit tag (including nonspecific `!`, core, custom and verbatim tags), every `%TAG` directive, aliases/anchors/merge keys, extra documents and non-finite numeric scalars before JSON-shape validation; never coerce a scalar type. Comments and `%YAML 1.2` directives are allowed. Tag-looking text in ordinary quoted or block strings remains literal. Arrays remain arrays. Explicit tags and `%TAG` directives produce POLICY_PARSE_ERROR / invalid_policy / 2 before shape validation. The policy schema's `$defs.path.pattern` governs coarse schema admission. The CLI validates [direct-rule path strings](#named-direct-dependency-bans) during lexical normalization after shape admission. Lexical normalization applies the separate repository-path rules: raw relative . and .. are normalized according to the matrix, rejecting escape above root. package_roots directory paths normalize with trailing /. scope/exclude/owns preserve exact-file vs trailing-slash-directory meaning. public accepts only exact files and follows the normalized path semantics below. Contracts are nonempty local relative paths or absolute http/https URLs; local references stay under root and missing local references warn, never cause network access. All format/schema failures get POLICY_SCHEMA_INVALID, malformed YAML POLICY_PARSE_ERROR, unsupported version POLICY_VERSION_UNSUPPORTED; semantic policy errors retain precise diagnostic codes and pointers.

Subsystems may be empty. Parent is a non-null subsystem ID; omission means the implicit root,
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
nodes and declare allows/public/contracts. Neither grants nor ownership are inherited.
Node ancestors run outermost to parent. Queries use one immutable policy
generation even if the input or returned collections subsequently change.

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

For different modules compare only the immediate branches at their lowest
common ancestor. Implicit root and unlayered boundaries pass. Otherwise require
source rank ≤ target rank. Layers never grant access. After checking all
allow targets, forest references, cycles in the hierarchy and layer partitions,
admission checks the original allows entries in node and item order. The first
nonself grant that violates layer order is invalid_policy/2 with
`POLICY_ALLOW_DENIED_BY_LAYER`. Its rule_pointer identifies the original
`/nodes/i/allows/j` entry. The message identifies the source, target and
governing subsystem's original `/subsystems/k/layers` pointer. This check
precedes ownership overlap, public membership and policy examples. To migrate an older
version 2 policy, remove the offending grant or revise the layer order to
permit the intended dependency.

The normalized allows graph excludes self-allows. For each cyclic component
Plan emits one `POLICY_CYCLE` warning, retaining policy validity, access decisions
and the existing command warning channels and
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
HTML renders the subsystem hierarchy and local layer order, module responsibilities,
ownership, public entries and contract references. The Explorer header omits the
selected policy path.
It includes every normalized declared module edge and supports navigation and
search. Viewing it requires no server or network. Policy text is data and cannot
introduce markup or scripts. External document links require user activation.
The embedded representation is private to the page. Export does not inspect
source files or infer observed dependencies.

Mermaid and node neighbors show the normalized declarations. Mermaid renders
flat modules and direct edges.

## Public file entry points

Each public entry is a nonempty repository-relative exact file path. Reject a trailing separator, root, or final raw . or .. segment with PUBLIC_PATH_NOT_FILE before normalization can erase its directory intent. Portable lexical failures not already rejected by schema are POLICY_PATH_INVALID. Normalize other paths with the existing separator/NFC/dot-segment rules, then deduplicate and sort. Reject excluded entries with PUBLIC_PATH_EXCLUDED, outside-scope entries with PUBLIC_PATH_OUTSIDE_SCOPE, and entries that are unowned or owned by another node with PUBLIC_PATH_NOT_OWNED, in that precedence order. All these entry errors point at /nodes/i/public/j in the original parsed policy. Missing public, nonarray/nonstring values and unknown node keys are POLICY_SCHEMA_INVALID. Never infer public files from naming, exports or language visibility.

Any extension or planned path is valid without a filesystem lookup.
`owner` and `node --path` answer ownership only. For each reliable local
reference check the [direct physical target](../assignment/design.md#language-semantics).
Excluded, outside-scope and unowned targets fail independently of SOURCE_UNOWNED.
With two owners apply the [file permission order](#typed-command-payloads).
For ordinary permissions report the principal error, DEPENDENCY_NOT_ALLOWED or TARGET_NOT_PUBLIC,
at the corresponding original list pointer with source, project and full fact
span. Never infer a private target from unresolved text.

## Named direct dependency bans

Optional `forbidden_dependencies` is a map of rule IDs using the policy identifier
grammar. Omitted and empty maps preserve existing behavior. Each closed rule has
nonempty `from` and `to` unions and optional `except_from` exact path rows.
Sources select `{module: ID}`, `{subsystem: ID}` (including descendant modules),
or `{path: PATH}`. Targets select `{module: ID}`, `{path: PATH}`, a whole
`{dependency: KEY}`, or `{dependency: package:NAME, target_file: FILE}`.
Paths are literal: a trailing slash selects a directory, otherwise an exact file.
Exact package entries are relative to the proved package library namespace.
Each `{path: FILE}` exception skips its rule for that normalized source. Other
rules still apply. Malformed shapes and unknown or wrong-kind IDs use
`POLICY_SCHEMA_INVALID`. The CLI reports lexical path failures, including
directory intent in exact files, as `POLICY_PATH_INVALID`. Both point to the
original offending field. Invalid admission starts no adapter.

For two owned file operands, a matching direct rule precedes ordinary same-owner,
grant and public checks. The first proved rule in policy order gives
`denied/not_allowed` at `/forbidden_dependencies/ID`. If either endpoint is
unowned, excluded or outside scope, file queries return
`undetermined/ownership_unknown` with a null pointer. Two owned endpoints with
no matching direct rule continue through ordinary permissions, which also
govern ID queries and declaration entry permissions.

Inspection evaluates each surviving confirmed direct import, export, conditional
operand, part and part_of occurrence after evidence reconciliation. Each match
adds `DEPENDENCY_FORBIDDEN` to `violations` with the original `rule_pointer`,
source, project and full directive range. The message uses a safe target identity.
Local path selectors work for unowned endpoints. Named selectors match proved
keys and exact entries use the reconciled canonical package file.
An applicable entry selector with unavailable evidence gives one
`EXTERNAL_DEPENDENCY_ANALYSIS_FAILED` per occurrence and partial coverage.
A whole-key match or exception settles its rule. Independent direct and
ordinary violations survive uncertainty. Reachability uses its own witnesses.
See [policy examples](#policy-examples) for hypothetical decisions.

## Policy examples

All commands validate the shape and exact lexical paths of `examples`.
Reject malformed fields at their original pointers. Only validate and check
evaluate assertions, in order after base admission and before local reference
probes. Queries and export remain usable after well-formed assertions fail.
Omission and empty lists disable comparison. No assertion acquires a file,
resolves a URI or creates analysis facts.

- Local paths use `allows --paths`. An excluded, outside-scope or unowned
  endpoint is undetermined/ownership_unknown even for expected denial.
- Named targets require an owned source. Compare decoded specifiers literally
  and normalize hypothetical files in the [applicable namespace](../compatibility/package-provenance.md#dependency-identity).
  Evaluate the facets independently. The first proved
  [direct ban](#named-direct-dependency-bans) gives `denied/not_allowed` with
  its rule pointer, even if an earlier rule lacks entry evidence. Otherwise use
  [ordinary external rules](#external-dependency-use-rules).
- Without a known denial, missing required file evidence gives
  `external_target_unknown`. An omitted required specifier after a passing
  target gives `external_specifier_unknown`. A known ordinary denial with
  unknown file priority satisfies bare `denied` and contradicts `allowed`.
  An asserted reason is unevaluable in that case. Report the denial, reason
  and pointer and explain the unknown priority.

Collect one `POLICY_EXAMPLE_MISMATCH` per known disagreement and one
`POLICY_EXAMPLE_UNEVALUABLE` per row with an undetermined decision or unavailable
asserted priority reason. Each error's `rule_pointer`
is its original `/examples/i`; the message includes expected verdict/optional
reason, actual verdict/reason, the unavailable endpoint and lexical ownership
status when applicable, and the governing decision pointer when known. The
selected YAML is the existing envelope `policy_path`; no source range or project
applies. Report every failed row, then return invalid_policy/2 with a null
validate payload or invalid check report retaining policy identity.

## Structural rules

### Optional current node occupancy

Both `structure.occupancy.nodes` and `structure.occupancy.owns` select existing
module IDs. Subsystem IDs are invalid. Empty objects and empty arrays are valid and inactive. Unknown fields and
malformed values fail `POLICY_SCHEMA_INVALID` at the original field/element
pointer. Unknown module references fail `UNKNOWN_NODE_ID` at
`/structure/occupancy/nodes/N` or `/structure/occupancy/owns/N` before
contract/source/SDK acquisition. Repeated node selections retain their first
original selection pointer; owns selections deduplicate IDs while retaining all
selected original declarations. Published Plan
selection containers are immutable.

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
Omitted or empty structure adds no structural findings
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

### Package discovery

`structure.discovery` is a closed mapping keyed by project-chosen identifier.
`project` selects an existing Dart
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

Retain independent completed prefixes on cancellation. Kind-only evidence
does not establish content. Consistent richer observations refine it, but
conflicts persist even for routes without project IDs. Structural rechecks
stop before newly forbidden links. Keep typed absence in the public baseline.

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
unchanged.

Selected expected roots and discovered candidates require main manifest
(MAIN) facts before SDK preparation, independently of declaration selection.
Retain them through section or SDK failures. This grants no registration,
permission or source membership and never selects a companion file.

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

### Factual package membership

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
actual logical file/root, profile project and null source range.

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
native rule still reports an invalid-section unknown for a nonmap. Structural
selection grants no role, permission or registration and selects neither
a contains-owner assertion nor a companion read.

### Literal current-file placement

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

Leaf errors carry policy pointers only, without physical path, project or range.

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

Reject invalid static addresses at the original field before acquisition.
Render name templates only with the qualified actual package name. Missing
proof leaves dependent addresses pending. A proved name rendering to an
invalid portable address remains valid native evidence. Report
`STRUCTURE_PLACEMENT_INVALID` at the original row, logical binding root,
profile project and null range, without inventing a target. This applies even
to empty packages. Placement cannot change acquisition, membership, compiler
eligibility or permissions. Exact presence is an assertion, never a condition.

### Exact required files

Each `structure.required_files` row selects a registered project/root pair.
Require a regular file even when kind is omitted. Normalize literal paths as
exact files. Apply the shared template grammar with only `{package.name}`
and validate the result as an exact file. Reject invalid static addresses
before acquisition. An unproved native name or identity leaves the address
unknown. If a proved name yields a nonportable address, report
`STRUCTURE_REQUIRED_INVALID` at the original row with selected binding root,
project and null range. Never probe a guessed address.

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

Only active targets may be probed. Check kind without reading bytes or
following interior links. Do not add sources, ownership, candidates, grants
or contexts. An impossible continuation requires actual prefix and route
evidence. A parent listing alone cannot prove a missing descendant.

Active confirmed absence or a proved impossible file/absent/non-directory
continuation yields `STRUCTURE_REQUIRED_MISSING`; an actual nonregular terminal
yields `STRUCTURE_REQUIRED_KIND`. An unavailable route, unknown activation or
unqualified name/address is `STRUCTURE_UNAVAILABLE`. Only a proved regular file
can be checked for selected `STRUCTURE_REQUIRED_OWNER` and
`STRUCTURE_REQUIRED_PUBLIC` assertions. Physical presence alone cannot prove
`in_corpus`. If scope or exclusions hide the facade, or reading or enumerating
it is incomplete, corpus membership remains unknown.
A fully completed selected domain with a proved regular
non-source target yields `STRUCTURE_REQUIRED_CORPUS`; confirmed physical absence
remains negative regardless of source scope. Presence-only extensionless files
pass without owner/public/AST/export requirements. Findings retain each original
row pointer, resolved logical path, selected project and null source range.
Late replay changes keep independent negatives and make the report incomplete.
Required-only corpus demand enables the existing source-completion producer;
omitted/empty selections add no native work, report fields or query I/O.

### Configured forbidden current paths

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
independent observed negatives survive. A complete report requires structural,
compiler and recheck completeness. Absent or empty configuration adds no duties.

## Dependency rules

### External dependency use rules

Use the [selector grammar](policy.schema.json#/$defs/useSelector) exactly.
No trimming or coercion. Validate module and package owner references before
acquisition. Report POLICY_SCHEMA_INVALID for malformed entries and
UNKNOWN_NODE_ID for missing modules or subsystem references at the original
escaped entry. Only package selectors support ownership.

Apply these gates to each reliable direct nonlocal occurrence with an owned
source, including conditional arms and applicable part relations. Use the
[proved key](../compatibility/package-provenance.md#dependency-identity)
even for aliases, Flutter SDK packages or keys outside the selector grammar.

1. Another module's package assignment gives EXTERNAL_DEPENDENCY_OWNED_BY_OTHER
   at the owners entry. Name the dependency and responsible entry and explain
   foreign ownership. Matching ownership grants nothing.
2. Apply only the source module's rule, without inheritance. Exact deny wins
   at the first original element. Omitted allow is open. Present allow rejects
   missing keys at its field pointer, including all keys for an empty list.
3. Apply entry rules below. Report EXTERNAL_DEPENDENCY_NOT_ALLOWED with the
   dependency, governing rule, original pointer, project, source and full span.

Keep local policy, unresolved uncertainty and SOURCE_UNOWNED independent.
Never invent an owner verdict or infer a proof key from spelling.

`modules.<module>.entrypoints` maps those same exact qualified selectors to closed
objects with optional `specifiers` and `targets` for both package and Dart-library selectors.
Each role accepts only optional `allow` and `deny` arrays. Empty entry/role
mappings are inactive. Specifiers are exact nonempty decoded strings without
URI, dot, separator, case or Unicode normalization. Target entries use the current
portable exact-file normalization, reject namespace escape/directories, and
retain the first original pointer after normalized duplicates.

A decisive owner/name denial ends entry evaluation. Targets then precede specifiers;
within each role exact deny precedes closed allow, using the first original deny
pointer or the original allow field. Use the [canonical relative target](../compatibility/package-provenance.md#dependency-identity).
A public symlink to `src/private.dart` compares `src/private.dart`.
Local and unresolved references never gain a key from spelling.

Apply [repeated evidence rules](#repeated-logical-dart-evidence) before
deduplication. A needed but unavailable file gives
EXTERNAL_DEPENDENCY_ANALYSIS_FAILED at the actual project/source/range with
null pointer. Explain the projection failure or disagreement and recovery.
Downgrade affected coverage, preserving compatible base facts and any
independent literal denial. A known file denial ends evaluation. Empty
target allow always denies, using an agreed exact deny if available and the
allow pointer otherwise. Do not manufacture uncertainty for unused evidence.

Ordinary file requirements depend on the source module's active rules.
Inspection also requests files for keys with exact [direct entry bans](#named-direct-dependency-bans).
An occurrence needs the file only when an applicable rule still depends on it.
Inspection evaluates use rules on acquired evidence.

### Selected package declaration rules

Bindings under `external_dependencies.packages` may be registration-only.
Apply deny before allow to exact case-sensitive bare names independently
per section. Values, versions, overrides, SDKs, paths, workspaces, package
owners and module permissions grant no declaration rights. Malformed entries
give POLICY_SCHEMA_INVALID at their original positions.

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

For active required lists or central allowed references, require unambiguous
physical roles. Retain the main manifest's canonical identity through later
YAML failures. Escape or a path requiring separator or NFC rewriting makes
its portable identity unavailable. Exclude raw-conflicted projects, then
reconcile all eligible MAIN suppliers across projects. If lexical ownership is L, canonical ownership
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
survive. Unfinished sections prove no absence.

Only dependencies and dev_dependencies also accept optional `required` arrays
of exact bare Pub names. An empty list adds no work; duplicates retain the first
original element. A required name denied by that section or excluded by its allow
rejects before Plan publication with REQUIRED_DEPENDENCY_CONFLICT at the first
conflicting required element. Module rules and dependency_overrides reject required.
Required is exact to the logical binding and section, independent of imports;
another root, section, main override or companion cannot satisfy it.

A present allow or nonempty deny, required or constraints activates a section.
Select it before SDK work independently of source or compiler admission.
Central placement selects all registered roots as above. Structural
[declaration presence](#factual-package-membership) selects MAIN only.

| Evidence | Ordinary validation and section-specific required names |
| --- | --- |
| Unreadable, nonregular, malformed, duplicate-key or nonmapping document | No occurrences or absence proof from this file. Keep independent files. |
| Confirmed missing optional companion | Empty. Missing MAIN and uncertain routes remain unknown. |
| Absent or null section in a valid mapping | Complete empty section. |
| Nonmapping section | Unknown for this section only. Structural raw presence has separate rules. |
| Invalid or non-string keys | Keep entry unknowns and valid peers. Invalid keys cannot satisfy required names. |
| Failed, skipped, cancelled or unfinished MAIN scan | Never infer absence. |

Keep each raw override occurrence with its actual file even when the companion
repeats, replaces or nulls a name. A companion never proves MAIN completeness.
Only finished enumeration of the selected MAIN section can establish absence.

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

Cancellation stops new work while issued file transactions settle. Preserve
completed rows and recheck observations even on parse or SDK failure. Shared
SDK users inherit exactly the preparation inputs, including previously seen
ones, without another project's unrelated manifest observations.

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

Only actual demands inspect target manifests. Check the original route and
each permitted root. Require a directory and regular, strictly decoded
mapping pubspec with native name equal to the slot. A confirmed root match
allows independent name, entry and scope checks even if other candidates
are unavailable. Defer only dependent role/access judgments. Without a match,
unavailable candidates leave the root unknown and suppress target MAIN reads.
A decoded name survives unrelated section faults. A failed document supplies
no name. Recheck every original route independently.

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
Use [physical route evidence](../compatibility/decisions.md#native-routes-and-absence)
for invalid intermediates and [special-file refusals](../compatibility/package-provenance.md#declaration-evidence)
for FIFO and socket targets. Never infer installation origin from declarations.

## Cycles and reachability

### Confirmed module dependency cycles

Each cyclic component of the [qualified module graph](../assignment/design.md#qualified-module-dependency-projection)
produces one `MODULE_DEPENDENCY_CYCLE` violation. Declared grants alone
cannot establish a cycle. Select a chain as for POLICY_CYCLE, using the
least original representative of each pair. Use error severity, a null
`rule_pointer` and the first
transition's original path, full source range and project ID as structured
anchor. Its message grammar is:
`Module dependency cycle: a → b → a. Edges: "lib/a.dart":1:1-1:17; "lib/b.dart":2:1-2:17.`
The closed chain repeats its start. Module IDs remain plain tokens; every source
path is JSON-encoded, including embedded delimiters. Each transition carries
its full 1-based start and end position in witness order.

### Intra-module file dependency cycles

Only `intra_module_file_cycles: true` enables file cycles. Invalid types
give POLICY_SCHEMA_INVALID at the option. Apply the [file graph criteria](../assignment/design.md#qualified-module-dependency-projection)
independently of mandatory module checks. Each cyclic file component emits `INTRA_MODULE_FILE_CYCLE`
with severity `error`, pointer `/intra_module_file_cycles`, and the first
transition's original source path, complete range and project as its anchor.
Selection and representative ranking follow the module rule using file paths
as vertices. Every vertex and per-edge source token is JSON-quoted:
`Intra-module file cycle: "lib/x.dart" → "lib/y.dart" → "lib/x.dart". Edges: "lib/x.dart":1:1-1:17; "lib/y.dart":2:1-2:17.`

### Named local reachability

Omitted or empty `forbidden_reachability` disables this check.
Each endpoint list is a union. Only targets can select dependencies.
Structural selectors require a declared identity of the requested kind.
Modules match existing scope-aware
ownership; subsystems match their entire descendant module set through the
existing ancestry, never a raw ownership prefix. Path matching independently
selects canonical repository-relative file vertices regardless of ownership.
Plain paths retain existing literal portable exact/directory-prefix normalization.
A path containing `*` is a glob: normalize separators and NFC once at Plan
admission, preserve case, and require nonempty portable components with no dot or
parent component or trailing separator. `*` matches zero or more characters
within one component; a whole `**` consumes zero or more components. Adjacent
stars outside a whole `**`, `?`, character classes and brace expansion are invalid.
Never expand globs on disk. Literal fields and exception endpoints keep
their exact meanings. Reject malformed or wrong-kind selectors and references
at the original property or element before acquisition.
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
`REACHABILITY_EXCEPTION_UNUSED` warnings. Wait for complete analysis,
including final input rechecks. On incompleteness keep positive findings
and suppress unused warnings.

Use the [qualified file graph](../assignment/design.md#qualified-module-dependency-projection).
Files sharing a module do not connect implicitly. A named exception masks
only that exact source, key and complete URI.
Emit one `REACHABILITY_FORBIDDEN` error per violated rule in violations using the
exact message and original-evidence grammar below. Require positive length,
including a real self edge or return when selectors overlap. Minimize edge count,
then compare the entire vertex sequence from target to source: local before
named, canonical local path by repository text order, then named dependency key
and full URI by that same order. Rank parallel edges as in the qualified
graph. Preserve facts, independent access and cycle findings and positive
proofs through late incompleteness.

`REACHABILITY_FORBIDDEN` belongs only to `payload.violations`; its error message is
`Forbidden reachability rule <JSON quoted ID>: <vertex> → <vertex>. Edges: <JSON quoted source>:<start line>:<start col>-<end line>:<end col> (project <JSON quoted project>, context <JSON quoted context>).`
Further vertices use ` → ` and further original edge locations use `; `. A local
vertex is a JSON quoted path; a named vertex is
`dependency(<JSON quoted key>, <JSON quoted exact full URI>)`. The original rule
pointer and first edge's source, project and full range anchor the finding.
`REACHABILITY_EXCEPTION_UNUSED` belongs only to `payload.warnings` with severity
`warning`, original exception pointer, and null path, project and range. Its
message is `Unused reachability exception for rule <JSON quoted ID>: <vertex> → <vertex>.`

## Diagnostic baseline and validation boundary

Inapplicable diagnostic context fields are null. rule_pointer is RFC6901 over the parsed policy. recovery_hints are literal display strings, never executable instructions. Typical stable codes: USAGE_ERROR, UNKNOWN_NODE_ID, POLICY_READ_FAILED, POLICY_PARSE_ERROR, POLICY_SCHEMA_INVALID, POLICY_VERSION_UNSUPPORTED, EMPTY_PLAN, CONTRACT_NOT_FOUND, POLICY_CYCLE, DEPENDENCY_NOT_ALLOWED, POLICY_ALLOW_DENIED_BY_LAYER, TARGET_NOT_PUBLIC, PUBLIC_PATH_NOT_FILE, PUBLIC_PATH_EXCLUDED, PUBLIC_PATH_OUTSIDE_SCOPE, PUBLIC_PATH_NOT_OWNED, POLICY_PATH_INVALID, LOCAL_TARGET_EXCLUDED, LOCAL_TARGET_OUTSIDE_SCOPE, LOCAL_TARGET_UNOWNED, SOURCE_UNOWNED, UNRESOLVED_IMPORT, UNSUPPORTED_SOURCE_KIND, ANALYSIS_CONTEXT_MISSING, ANALYSIS_CONTEXT_AMBIGUOUS, UNSUPPORTED_ANALYSIS_CONFIGURATION, ANALYSIS_CONTEXT_DISCOVERY_FAILED, SOURCE_SYMLINK, INPUT_CHANGED, DART_SDK_UNAVAILABLE, INIT_TARGET_EXISTS, INIT_WRITE_FAILED, INIT_ROLLBACK_FAILED, EXPORT_TARGET_EXISTS, EXPORT_WRITE_FAILED. Later specific codes can be added without deleting these meanings.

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

For text output after policy admission, show status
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
Keep JSON diagnostics flat, in their original channels and order.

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

Use `DART_PACKAGE_CONFIG_MISSING` when the analyzer selected no prepared
map and `DART_PACKAGE_CONFIG_INVALID` for a rejected selected document,
language or context/manifest mapping. A selected map may be at the workspace
root; attribute that actual resource, never a guessed child-local config. With
no selection, distinguish the actual context identity from the explicitly
expected package/workspace preparation location; an unknown workspace root
provides no concrete file anchor. Use available original decoded-text offsets
for one-based UTF-16, end-exclusive ranges; document-shape and mapping failures
without offsets have null ranges. All hints prepare or repair outside check.

Invalid UTF-8 before any returned context or map selection retains the family
code, safe input identity, cause and recovery. A byte offset gives no text
range. A filename alone cannot prove selection. Preserve independent siblings
and projects.

Report `DART_OPTIONS_INVALID` for each independent options blocker, invalid
document or include shape, unsupported plugin or experiment. Include the
actual project, safe reason and external repair action. Use decoded offsets for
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
Reporting-only warnings stay nonblocking.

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
A proved forward target and any
independent `UNRESOLVED_IMPORT` remain; an unproved reverse owner gains no target.

For [SDK preflight](../compatibility/decisions.md#runtime-preflight) report
`RUNTIME_DEADLINE_EXCEEDED` or `RUNTIME_OUTPUT_LIMIT_EXCEEDED` with stage,
actual bound in microseconds or bytes, and stream or combined scope when
applicable. Preserve the first event. A stream limit takes precedence on
simultaneous overflow. Deadlines may identify missing completions.
Spawn, nonzero exit and cancellation retain the family code, operation
and safe reason. Report `RUNTIME_CLEANUP_UNCONFIRMED` separately with stage
and cleanup window. A confirmed exit with stalled disposal does not qualify.

## Incomplete and conflicting evidence

### Repeated logical Dart evidence

Keep [admission diagnostics](../assignment/design.md#algorithm-and-evidence)
separate from file-level failed assignments. Resolve [raw conflicts](#cross-project-observation-conflicts)
first. Suppress repeat judgments for invalidated projects. Otherwise compare
each project/context/file group before admitting facts or evaluating policy.
Identify a slot by original directive occurrence and operand ordinal (zero
for parts). Equal spelling or serialized output cannot identify a slot.

At an exact original occurrence/ordinal, incompatible positive lexical shapes (source, full public range, directive kind, specifier and type_only) withhold the entire slot, including contextual unresolved positives. With compatible shape, competing proved semantic endpoints likewise withhold the entire slot, never falling back to unresolved. Local endpoints compare canonical_file_uri and accepted nullable path, not via_path; external/builtin endpoints compare exact kind, public identity and their proof-bound internal dependency key. Keep every genuine wire alias variant of one compatible proved endpoint. A matching unresolved occurrence is positive shape evidence, not endpoint dissent: compatible proof supersedes its unresolved fact but not its genuine diagnostic; with no proved endpoint, retain one exact compatible unresolved wire fact. Absence never vetoes independent evidence. Other original occurrences and ordinals remain independent, even with identical spelling or wire output.

Before deduplication, require agreement of all compatible proved suppliers
on any requested file. Missing or different file evidence affects file-dependent
[ordinary use](#external-dependency-use-rules) and [direct bans](#named-direct-dependency-bans).
Preserve base facts and independent denials. Unresolved or absent peers do not dissent.

Complete requires all originals complete with equal sets of attributed slots
and wire facts, including aliases. Equal empty sets qualify. Skipped-only
groups are not_attempted. Failed-only attempts are failed. All other mixes
are partial. Preserve compatible positives even beside a complete empty peer.

Incompatible shapes or endpoints, or disagreement between complete inventories,
give one DART_ANALYSIS_FAILED unknown per affected full ID and file. Include
project and path, null range and the exact message
`Dart context <full-ID> has inconsistent repeated evidence.` Cap project
coverage at partial. Keep actual faults and exact alias variants. Never
invent an input conflict or convert unexpected assessment failures to partial
publication.

### Cross-project observation conflicts

Choose output baselines in policy/corpus order, then project ID and original
observation order, including failed projects and settled pending work. Use
one baseline per kind/location and one alias per observed URI. Before
deduplication compare physical and observed locations across roles.
Contradictory type, presence, hash or canonical mapping gives INPUT_CHANGED
and incomplete/2 even if a later recheck agrees with one supplier.

Invalidate **all** facts and discovery of every project depending on that
input, including the baseline supplier. Preserve actual candidates and
descriptors. Mark discovery incomplete and list affected projects as unresolved.
Downgrade assignment to failed even with one unaffected candidate. Analyzed
affected files and affected projects become partial. Keep independent facts,
findings and failed or unattempted progress.

Identify only actual conflict participants. Report recheck changes separately,
even for the same resource. External locations use the encoded absolute URI
in the message and null path. A late change preserves qualified results and
does not trigger reassignment.

### Acquisition coverage and operational faults

A file with no attempted positive cells is not_attempted, including frozen candidates skipped after delivered cancellation. An assigned file uses its selected logical group's [terminal repeated verdict](#repeated-logical-dart-evidence), or its original cell's actual coverage when unrepeated. Otherwise any complete or partial attempted cell yields partial; actual failed attempts with only failed or skipped peers yield failed. An unresolved-target contextual edge with a proved directive identity, context and span is reliable partial evidence, not a proved target; an empty/pre-fact fault is failed. Keep retained independent facts and their boundary findings.

Project status uses its own actual admissions, attempts and evidence, not public aggregate counts. Inherited conflict takes precedence and yields partial even for a no-handle supplier with zero attempts, without granting discovery or facts. Otherwise complete requires finished admission, every eligible cell verified, complete repeated-group verdicts and no project error or unknown; a proved zero-positive project can complete. A project with a proved descriptor or nonmembership but incomplete admission is partial even with no positives and zero counts. Entirely unopened or unproved admission is failed. Admitted work wholly skipped after delivered cancellation is partial. A selected cell with retained reliable evidence and an unresolved unknown is partial even with no tool error. A sole disposal error leaves file assignment and coverage unchanged, makes its project partial (including a proved zero-positive project with zero counts), and the report incomplete/2.

Public project files count distinct aggregate rows containing its candidate. Public analyzed_files counts those same rows whose aggregate analysis is complete or partial. Thus an overlap can legitimately report one analyzed file for each of p and q while actual private progress is p=1, q=0 and the shared file is partial. These public counts do not certify work in each candidate project.

After SDK admission, construction, admission, extraction and recorded listing
faults (even if caught by the compiler) give project DART_ANALYSIS_FAILED
tool errors. Preserve each event in order with directory or resource,
operation, safe detail and stage-specific recovery, including for close
failures. Never fabricate a source span or an observation. A non-parsed
result instead gives a file-level unknown and failed attempt.

Keep DART_PARSE_ERROR per actual diagnostic with native code. Use a range
only for matching source identity and valid offsets, including zero width.
Show actual language, override, package and compatibility bounds. Preserve
per-ID recovery for admission and repeat errors.

## Conformance boundaries

Check semantic invariants independently of schema validation, including
ordering, counts, identities, ranges, decisions, original pointers and
diagnostic multiplicity. [Verification limits](../README.md#verification-limits)
apply to all finite comparisons.

### Linked finite reachability dispatch

A nonempty reachability policy requires independent evidence for every rule,
even on clean reports. Compare exact IDs, original pointers, endpoints,
exceptions, completeness and the entire edge multiset including non-witness
edges. Never infer dependency keys or expected facts from the result.
Reject missing, duplicate, fabricated or misplaced findings. Inactive rules
permit neither reachability code. Standalone reachability permits unowned
sources. Linked checks additionally require owned sources and retain their
independent access, declaration and cycle checks.
