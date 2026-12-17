# Archway public machine contract

The [policy](policy.schema.json), [result](public-result.schema.json) and
[export](export-diagnostics.schema.json) schemas define shape. Policy and JSON
are both version 3 and evolve independently of each other and the package.

[Commands](#cli-grammar) · [Inputs](#input-identity-and-determinism) ·
[Policy](#policy-shape-and-parser-rules) · [Structure](#structural-rules) ·
[Dependencies](#dependency-rules) · [Graphs](#cycles-and-reachability) ·
[Diagnostics](#diagnostic-baseline-and-validation-boundary) ·
[Coverage](#incomplete-and-conflicting-evidence)

## Transport and versioning

Only policy version 3 is accepted. To migrate a v2 policy, change the root
`version` to 3. Existing exact public lists retain their meaning. Update JSON
consumers to require `schema_version: 3` for every command, including usage
errors, policy failures and export diagnostics. Node detail consumers must
accept either a file array or the string `all` for `public`.

Default to one complete UTF-8 JSON object plus LF on stdout, including failures.
No BOM, truncation, streaming, logs, timestamps or measured durations. Diagnostics
may quote limits. Human logs use stderr except during [export](#export-has-a-separate-transport).
Require the exact integer schema version. Incompatible changes require a new
version. Diagnostic codes are extensible with stable meanings, including
`UNSUPPORTED_SOURCE_KIND`.

Retain nulls and empty arrays. Report the adapter for valid declared Dart checks,
even on SDK failure, and the SDK from admission onward in `tool_versions`.
Otherwise use null.
Preserve recognized commands on argument errors. Unknown or missing commands
give null. Report canonical absolute root and normalized relative `policy_path`
when selected, otherwise null. Hash exact accepted policy bytes with SHA-256
even for malformed YAML. Without accepted bytes use null.

Text mode preserves status, exit, policy, progress and attributed diagnostics.
Usage errors remain JSON. Help and version return plain text and exit 0
without loading policy or adapters.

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

`--root` may precede or follow the command. Allow each option once, with separate
values or `--name=value` for single values. `--paths` requires two following
operands. `--` ends parsing. No short aliases. Read commands default to
`architecture.yaml` without parent lookup.
Allow `--version` and `--help` alone or `COMMAND --help` without operational options.

## Exact status/exit mapping

| Status | Exit | Condition |
| --- | --- | --- |
| `ok` | 0 | Successful operation, including dry-run |
| `negative` | 1 | Unmatched owner or node path, denied or undetermined permission, complete check with violations |
| `incomplete` | 2 | Valid policy with incomplete analysis, including runtime failure or changed inputs. Retain known violations. |
| `invalid_policy` | 2 | Parsing, version, schema or semantic failure. Both `policy_valid` and `analysis_complete` are false. Other query payloads are null. |
| `error` | 2 | I/O, unknown ID, init conflict or unrecoverable failure. Keep available check report or [init outcome](#safe-init-including-partial-outcomes). |
| `usage_error` | 64 | Grammar violation, invalid CLI path or pagination, missing or non-directory root. Null payload, no side effects. |

Reject usage first (`USAGE_ERROR`). Access failures give `error`.
Follow policy links to a regular file. Failed type checks or reads give
`POLICY_READ_FAILED` without a hash. Invalid policy stops inspection.
Continue independent projects after failures. Incomplete outranks violations and success.
Warnings never change exit status.

Before policy publication, cancellation (including reference probes) gives
`POLICY_LOAD_CANCELLED`, `error/2`. Retain only a fully accepted hash.
Return null query payloads or an invalid, incomplete check. Start no queries,
adapters or writes. After publication report `INSPECTION_CANCELLED`,
`incomplete/2` with findings. Issued SDK requests may finish.

Successful policy commands require root, policy path and hash. Errors require
diagnostics. Use the envelope for queries, init and global check failures.
Keep check findings and policy warnings in their payload channels without
duplication. Validate and check warn `EMPTY_PLAN` exactly when projects and modules are both empty.

## Typed command payloads

- `validate` returns validity and project/module counts.
- `owner` applies [lexical ownership](../compatibility/decisions.md#lexical-paths).
- `node` defaults to offset 0 and unlimited results. Require integer offset ≥ 0
  and explicit limit ≥ 1. Omitted equals total minus returned, including both
  sides of the window. Return an empty list beyond the end. Details include
  normalized owns, public visibility (unique files or `all`) and direct declared neighbors in both
  directions without reading sources. An unmatched path returns ownership
  and null node. Unknown ID gives `UNKNOWN_NODE_ID`.
- `subsystem` lists all declarations, including empty ones, without the implicit
  root. Total equals returned length. Details include ancestors, immediate children
  by ID and ordered layers with ID-sorted members or null if absent. Top-level
  declarations have null parent and no ancestors. Unknown or module IDs give
  `UNKNOWN_SUBSYSTEM_ID`.
- `allows` accepts two existing modules (`ids`) or exact files (`paths`).
  Directory intent, including root or final dot segments, gives `usage_error/64`.
  Use [file query precedence](#named-direct-dependency-bans) without filesystem checks.
- `check` counts every declared project, reported edge and [corpus file](../assignment/design.md#corpus-and-assignment)
  once. Complete and partial files count as analyzed. Completion requires full
  traversal, assignment, file and project coverage, successful replay and no
  changes, unknowns or tool errors. Invalid policy gives zero counts and no facts.
  Empty scope may pass after replay. For sources under an empty plan retain
  `SOURCE_UNOWNED` and each context or unsupported-source diagnostic.

Unknown node or subsystem IDs give `error/2` with loaded identity and null payload.

**Ordinary permissions**, in order.

| Condition | Reason | Original pointer |
| --- | --- | --- |
| Same owner | `same_owner` | null |
| No direct grant | `not_allowed` | Source allows list |
| File outside target public list | `target_not_public` | Target public list |
| Otherwise | `declared_allow` | null |

[Layer checks](#policy-shape-and-parser-rules) reject conflicting grants before queries.

**Check evidence.** Identify failed projects. For [missing candidates](../assignment/design.md#corpus-and-assignment) explain
actual discovery and recovery without guessing exclusion. For ambiguity list every pair,
including identical descriptors across projects.

Dart reports import, export, part and part_of. Local `via_path` preserves the resolution alias.
Outside-root local targets
have null path and violate `outside_scope`. Unresolved targets require an unknown.
Use ordered 1-based UTF-16 line/column ranges with exclusive ends. Edge spans
must be nonempty and match the source path. Diagnostics may be zero-width.

## Input identity and determinism

Record actual policy, source, configuration/options, manifest, lock, package_config,
resolution, SDK and inventory inputs. Expose no secrets or content. Sort by kind
then canonical location. Follow [physical identity](../compatibility/decisions.md#physical-paths-and-identity)
for endpoints, observed routes and replay, including warm SDK inputs.
Report reached in-scope source links as `SOURCE_SYMLINK`.

Hash exact file bytes. For inventories hash the canonical UTF-8 JSON of sorted
immediate `[name,kind]` pairs (file, directory, symlink, other). Record confirmed
absent probes. Reserve `file:///` for present inventories and matching changes.
Sort `aliases` by `observed_file_uri`. Include each differing observed and
canonical URI pair, including safely expanded absence. Preserve native dot
segments. Never reconstruct replay routes from URIs.

For `changed_inputs` and `INPUT_CHANGED` retain normalized legacy aliases at their
observed location, even for external URIs differing from realpaths. With meaningful
dot segments use the original baseline even after retargeting or appearance.
External baselines use absolute `canonical_file_uri` with null repository path. Unrepresentable sources or locations
make analysis incomplete. Never substitute private metadata.

Valid-policy checks require a policy row matching the envelope hash. Only
failed physical observation permits omission. Report `INPUT_OBSERVATION_FAILED` or `INPUT_READ_FAILED`
at the policy path without project, pointer or range and mark incomplete. Recheck
accepted kind and digest on the original normalized route. Raw-dot routes without
a baseline add no location or replay. Retain accepted hash and rejection diagnostics
without further acquisition on rejection.

**Refusals.** Apply [diagnostic rules](#diagnostic-baseline-and-validation-boundary)
to the attempted resource or proved failed component. Infer no observation or absence.
Use `INPUT_READ_FAILED` for otherwise indistinct content refusals. Keep route,
kind and listing classifications. Failed listings may leave directory-kind proof.
Preserve logical source/search gaps. Propagate details only to dependent discovery
and exact required unknowns, retaining project, path, pointer, deduplication,
proof reuse and precedence. Cancellation skips generate no refusal.

**Replay.** Reset `rechecked` to false each time. Recheck every input and traversed
inventory before returning. Report changes, appearances and disappearances in
`changed_inputs` with `INPUT_CHANGED` and incomplete analysis. Each failed original
or old hop gives `INPUT_RECHECK_FAILED` with refusal details. Continue in order
without a second pass. Any failure leaves `rechecked` false and analysis incomplete
even after earlier success.

**Ordering.** Apply [lexical rules](../compatibility/decisions.md#lexical-paths)
to output paths and the path matrix to canonical URI encoding. File positions
exclude directory prefixes. Sort catalogues, neighbors and projects by ID,
path sets by normalized path, candidate pairs by project/context, facts by
source/range/kind/specifier/target and diagnostics by path/range/code/rule_pointer/project/message
(null first). Deduplicate only identical values. Never truncate distinct edges.

## Stable context IDs

Sort distinct admitted [context descriptors](../assignment/design.md#context-identity)
by ID per project. Discovery failure may leave none. Every fact references a
covered source and real candidate pair even under partial or ambiguous coverage.
Complete reports have no unresolved facts.

## Safe init, including partial outcomes

Plan `architecture.yaml` then `ARCHITECTURE.md`. Dart is the default template.
Template selection affects comments only. Start with a flat version 3 policy
and empty subsystems. The guide covers recovery, permission queries before
coding, check and application tests, and separate approval of policy edits.
Leave agent, CI and editor settings untouched. Dry-run returns both planned contents in order.
Otherwise `planned_files` is empty.

Check root entries without following child links. Any ASCII case-insensitive
match on any host, including a dangling link, gives `INIT_TARGET_EXISTS`.
Use planned spelling in paths and actual spelling in messages. Preserve unrelated entries.

| Outcome | Meaning |
| --- | --- |
| planned | Dry-run passed without opening outputs. No creations, conflicts or residuals. |
| created | Both exclusive creations succeeded. No residuals. |
| conflict | Existing targets at preflight. No creations or residuals. Dry-run also exits 2 with planned contents. |
| rolled_back | Failure left no created paths, including failure before creation. |
| partial | A created path remains or cannot be confirmed absent. Report `INIT_WRITE_FAILED` and `INIT_ROLLBACK_FAILED` for residuals. |

Never auto-delete. Record every creation even if later removed. Residuals need
manual inspection. A race after first creation may identify the conflict but
uses `rolled_back` or `partial`. Operational failures before root admission
give `error/2` with null payload. Later failures include the outcome.
No crash atomicity, concurrent replacement protection or output guarantee
after forced exit or broken stdout.

## Export has a separate transport

Export all declared modules and normalized direct grants with the policy hash
and safe deterministic IDs. Label the graph as declared. No source inspection
or analysis runtime is needed. Apply [installation prerequisites](../compatibility/delivery.md).

- Mermaid shows flat modules and direct grants.
- Standalone HTML adds searchable hierarchy, layers, responsibilities, ownership,
  public entries and contract references. Omit the policy path from the header.
  Navigation works offline. The embedded format is private. Escape user text
  in both formats. Policy data cannot inject markup or scripts. External links
  require user activation. Local contract links open in a new tab relative to
  the HTML output directory. Save stdout at the project root for these links
  to resolve. Moving the HTML alone can break local links.

Render and validate before writing. On success write the complete document
plus LF to stdout or exclusively to `--out`, exit 0. Errors leave stdout empty.
Never emit JSON there. With diagnostics, stderr contains exactly one
[export response](export-diagnostics.schema.json) plus LF and no logs.
Otherwise stderr is empty. Warnings retain `ok/0`. Set `format` to null if
unrecognized and `out` to the normalized relative path or null for stdout
or failed parsing. Apply [ordinary failure statuses](#exact-statusexit-mapping).

Without `--overwrite`, create exclusively or report `EXPORT_TARGET_EXISTS`
for existing targets. Reject intermediate links or non-directories and final
links or nonregular files exposed by `dart:io`. Before opening an existing
target, prove its filesystem identity differs from the resolved policy.
On equality or uncertainty report `EXPORT_WRITE_FAILED` at normalized `out`
with policy identity and warnings. Leave all bytes intact. Overwrite distinct
files in place. Output failures give `error/2`. Separate checks and opens cannot
protect against concurrent replacement. Failed writes, forced exit or stream
failure may leave partial output.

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

1. Parse one UTF-8 YAML 1.2 document (`POLICY_PARSE_ERROR` on failure).
   Allow comments, `%YAML 1.2` and literal tag text in quoted or block strings.
   Reject duplicate or nonstring keys at any depth, explicit tags including `!`,
   `%TAG`, aliases, anchors, merges and nonfinite numbers. Never coerce types.
2. Enforce the [schema](policy.schema.json) and format (`POLICY_SCHEMA_INVALID`).
   YAML `3.0` fails at `/version` even though JSON Schema considers it integral.
   Unsupported versions give `POLICY_VERSION_UNSUPPORTED`.
3. After coarse `$defs.path.pattern` checks apply [lexical rules](../compatibility/decisions.md#lexical-paths),
   including direct bans. Normalize `package_roots` as directories, preserve
   file/prefix intent in `scope`, `exclude` and `owns`, and require exact
   [public files](#public-file-entry-points). Contracts default to empty.
   Allow nonempty local references under root or absolute HTTP(S) URLs.
   Warn `CONTRACT_NOT_FOUND` on missing local files. Never access the network.

Omitted or empty `examples`, `forbidden_dependencies` and `forbidden_reachability`
are inactive. Queries use one immutable policy generation. Invalid admission
starts no adapter and writes no export. Only modules own paths (possibly none)
and declare grants, public files and contracts. Deduplicate these lists and drop
self-grants. Nothing is inherited. Empty `public` blocks incoming cross-owner
file access only.

**Hierarchy.** IDs are case-sensitive. Projects have a separate namespace.
Empty subsystems are valid. Omitted parents select the implicit root, which
has no ID and leaves `root` available. List ancestors outermost to parent.
Use original positions before sorting.

1. Admit modules first. Report `DUPLICATE_NODE_ID` at the later module ID or
   `DUPLICATE_ARCHITECTURE_ID` at a duplicate or module-colliding subsystem ID.
2. Check parents in node then subsystem order. The first missing or module
   parent gives `UNKNOWN_SUBSYSTEM_ID` or `PARENT_NOT_SUBSYSTEM` at that field.
   Then report `SUBSYSTEM_PARENT_CYCLE` at the parent of the lowest original
   subsystem index in any cycle.
3. Layers partition all immediate children exactly once, including empty
   subsystems, which must themselves omit layers. Empty layers or members give
   `POLICY_SCHEMA_INVALID` at the array. In subsystem/group/member order report
   `DUPLICATE_LAYER_ID` at the second local ID, `UNKNOWN_ARCHITECTURE_ID`,
   `LAYER_MEMBER_NOT_CHILD` or `DUPLICATE_LAYER_MEMBER` at the offending member.
   Only then report missing children as `LAYER_MEMBERSHIP_INCOMPLETE` at
   `/subsystems/i/layers`.

**Grants.** Reject unknown targets. After target and hierarchy validation,
before ownership overlap, public membership or examples, check nonself grants
in original node/item order. Compare immediate branches at the lowest common
ancestor. Implicit root and unlayered boundaries pass. Otherwise require source
rank ≤ target rank. Layers grant nothing. The first violation gives
`POLICY_ALLOW_DENIED_BY_LAYER` at `/nodes/i/allows/j` with source, target and
`/subsystems/k/layers` in the message. Resolve conflicts by removing
the grant or revising layer order.

**Declared cycles.** Warn `POLICY_CYCLE` once per cyclic component of normalized
grants without affecting validity or permissions. No source or SDK evidence is
needed. In repository text order start at the least ID, take its least internal
successor and a shortest directed return path. Break predecessor ties by least
ID at the preceding distance. Order components by start ID. Anchor at the first
module's original allows list. Show the simple closed chain with each original
list pointer and target in order.

`Declared dependency cycle: a → c → b → a. Evidence: a (/nodes/2/allows) → c; c (/nodes/1/allows) → b; b (/nodes/4/allows) → a.`

## Public file entry points

Each node requires `public`. The literal string `all` exposes every file owned
by that module, including future files, without enumerating the filesystem.
Scope, exclusions, direct grants and explicit bans still apply. Queries and
HTML export preserve this mode without expanding it into a list or a count.

An array exposes only the listed files. Accept planned files of any extension without lookup. Never infer visibility.
After schema validation report the first applicable failure at `/nodes/i/public/j`.

1. Root, trailing separator or final raw `.` or `..` before normalization gives
   `PUBLIC_PATH_NOT_FILE`.
2. Other [lexical failures](../compatibility/decisions.md#lexical-paths) give `POLICY_PATH_INVALID`.
3. Check normalized paths for exclusion (`PUBLIC_PATH_EXCLUDED`), then scope
   (`PUBLIC_PATH_OUTSIDE_SCOPE`), then missing or different ownership
   (`PUBLIC_PATH_NOT_OWNED`).

`owner` and `node --path` check ownership only. For reliable local references
check the [direct physical target](../assignment/design.md#language-semantics).
Report `LOCAL_TARGET_EXCLUDED`, `LOCAL_TARGET_OUTSIDE_SCOPE` or
`LOCAL_TARGET_UNOWNED` independently of `SOURCE_UNOWNED`.
With two owners report the first [ordinary denial](#typed-command-payloads),
`DEPENDENCY_NOT_ALLOWED` or `TARGET_NOT_PUBLIC`, with its pointer, source, project
and full span. Unresolved text cannot prove privacy.

## Named direct dependency bans

`forbidden_dependencies` matches unions on each side. Subsystems include descendant
modules. Paths are literal files or trailing-slash prefixes. Match whole
[proved keys](../compatibility/package-provenance.md#dependency-identity)
unless `target_file` selects an exact canonical package library entry.
`except_from` skips only that rule for the exact normalized source. Report malformed
shapes and unknown or wrong-kind IDs as `POLICY_SCHEMA_INVALID`, lexical failures
including directory intent in exact files as `POLICY_PATH_INVALID`, at the field.

- **File queries.** Either endpoint without ownership gives
  `undetermined/ownership_unknown` with null pointer. Otherwise the first proved
  ban in policy order gives `denied/not_allowed` at `/forbidden_dependencies/ID`.
  Without a match use [ordinary permissions](#typed-command-payloads), as for ID queries and declaration entries.
- **Inspection.** After reconciliation report every matching direct import,
  export, conditional operand, part or part_of as `DEPENDENCY_FORBIDDEN` in
  `violations` with rule pointer, source, project, full directive range and safe
  target identity. Path selectors include unowned endpoints. A whole-key match
  or exception settles its rule. Apply [missing file evidence](#external-dependency-use-rules)
  once per occurrence. Retain independent direct and ordinary violations.

## Policy examples

All policy readers validate `examples` shape and lexical paths at original
pointers. Only `validate` and `check` evaluate assertions, in order after
admission and before reference probes, without I/O, URI resolution or new facts.

- Local examples follow [file queries](#named-direct-dependency-bans).
  Unknown ownership cannot satisfy expected denial.
- Named examples require an owned source. Compare decoded specifiers literally
  and normalize hypothetical files in the [target namespace](../compatibility/package-provenance.md#dependency-identity).
  Evaluate file and specifier evidence independently. The first proved direct
  ban wins even after an inconclusive rule.
  Otherwise apply [external rules](#external-dependency-use-rules).
- Without proved denial, missing required file evidence gives `external_target_unknown`,
  then missing required specifier after a passing target gives `external_specifier_unknown`.
  A known ordinary denial with uncertain file priority satisfies bare `denied`,
  contradicts `allowed` and leaves an asserted reason unevaluable. Explain the
  uncertainty while reporting the known denial, reason and pointer.

Report `POLICY_EXAMPLE_MISMATCH` per disagreement and `POLICY_EXAMPLE_UNEVALUABLE`
per undetermined row or unavailable asserted reason. Anchor at `/examples/i`
without project or range. Include expected and actual verdicts and applicable
reasons, unavailable endpoint and lexical ownership when relevant, and governing
pointer when known. Collect all failures before returning `invalid_policy/2`
with policy identity.

## Structural rules

Omitted or empty `structure` adds no work or findings. Validate references,
paths and shapes at their original policy pointers before contract or native reads.
Structural checks grant no ownership, permissions, registration or compiler admission.
They leave policy queries and the [source corpus](../assignment/design.md#corpus-and-assignment) (C) unchanged.

A witness survives unrelated gaps. Absence requires complete relevant coverage.
Unfinished traversal, read or identity failures, exclusions hiding required evidence
and conflicting observations yield `STRUCTURE_UNAVAILABLE` for dependent claims.
Keep independent findings through cancellation and SDK failure. Structural findings have null source ranges except for the directive findings below. Package findings retain the profile project and logical
file or root unless specified otherwise.

### Dependency structure

These optional `structure` fields affect inspection only. File values are exact
repository paths normalized as files. A malformed shape or dependency key gives
`POLICY_SCHEMA_INVALID` and a lexical path error gives `POLICY_PATH_INVALID`.

- `forbid_self_dependencies: true` reports `SELF_DEPENDENCY` for each proved
  local directive targeting its own source, including single-file loops.
- `strict_libraries: true` reports `LIBRARY_PART_FORBIDDEN` for each Dart
  part or part-of directive. Each import or export operand, including every
  conditional arm, must be a single literal with the decoded value spelled
  verbatim. Reject empty strings, backslashes, percent signs, query or fragment
  delimiters, whitespace, empty components and colons inside path components.
  Dart SDK names and package names match `[a-z_][a-z0-9_]*`. Package paths must
  have a file component and no dot segments. Relative paths may use dot
  segments except at the end. Report `NONCANONICAL_DEPENDENCY_URI` per failure.

Both flags default to false. Directive findings retain the flag pointer, project,
source and directive range on reconciled facts even during incomplete analysis.

The following requirements use the same qualified local graph as forbidden
reachability, without any rule-specific exceptions. Publish missing witnesses
only after complete analysis and successful input replay. These findings have
null range and project.

- Each `required_dependencies` row requires a direct edge from `from` to `to`.
  Report `REQUIRED_DEPENDENCY_MISSING` at the row pointer and source path.
- `dependency_roots` maps each external dependency key to a source file.
  Every direct user of that key must be that file or reachable from it.
  Report `DEPENDENCY_USER_UNREACHABLE` once per unreachable source and key,
  at the key pointer and user path. An unused key requires no root witness.

### Optional current node occupancy

`structure.occupancy` selects module IDs only. Report `POLICY_SCHEMA_INVALID`
for malformed fields and `UNKNOWN_NODE_ID` for missing modules or subsystem IDs
at the original selection. Deduplicate selected IDs. A witness is a source in C
with eligible observations and that unique owner, regardless of compiler admission.
Never scan outside scope. An empty domain needs no scan.

| Selection | Required witness | Proven empty | Pointer and path |
| --- | --- | --- | --- |
| `nodes` | Any source of the module | `STRUCTURE_NODE_EMPTY` | First `/structure/occupancy/nodes/N`, null path |
| `owns` | Source matching that exact file or directory prefix | `STRUCTURE_OWNS_EMPTY` | Each original `/nodes/N/owns/M`, normalized path |

Both use null project IDs. Preserve every normalized occurrence before merging
ownership paths. One witness fills all matching prefixes, including duplicates.

### Package discovery

Each `structure.discovery` profile selects a Dart project and registered roots
(possibly none, including registration-only bindings). Search explicit directory
prefixes in `scope` with independent `exclude` rules. Package-relative `source_roots`
have no defaults. Keep the first pointer per normalized root.

Per profile, check expected manifests (`pubspec.yaml`, MAIN) and exact source-root
endpoints even outside search bounds, under exclusions or after failed detection.
These probes authorize no descent and cannot add observed candidates. Before visiting
children, inspect the current inventory. A candidate needs a regular no-follow
MAIN and at least one existing configured endpoint, including files, links and
supported special entries. Verify each route and exact nested endpoint separately.
Only real directories qualify as valid roots. Stable impossible continuations and
forbidden links are invalid. Never follow such links, infer hidden targets or
fabricate terminal absence. Alias admission elsewhere cannot repair discovery.

| Evidence | Finding | Attribution |
| --- | --- | --- |
| Expected only | `STRUCTURE_PACKAGE_MISSING` | Profile, package root |
| Observed only | `STRUCTURE_PACKAGE_UNEXPECTED` | Profile, package root |
| Invalid source root | `STRUCTURE_SOURCE_ROOT_INVALID` | Source-root selection, endpoint or failed prefix |

Excluded discovery regions count as empty. Preserve completed prefixes on cancellation.
Compatible evidence may refine kind to content. Conflicts persist even without project
IDs. Keep typed absence in the baseline and stop replay before newly forbidden links.

Root-level `exclude_directory_basenames` governs source acquisition. Each profile's
list governs only its search and discovered endpoints. Require case-sensitive portable
single components in exact NFC, excluding empty names, `.`, `..` and separators.
Once a parent inventory proves a matching directory on or within a selected route,
stop that purpose before opening it. Other purposes, `./`, files and links are
unaffected. Retain the directory prefix and replay its parent inventory even after
cancellation. This closes discovery or forbidden search there but leaves a gap
for full source coverage.

Acquire MAIN facts for expected and discovered roots before SDK preparation,
regardless of declaration selection. Preserve them through section and SDK failures.
This never selects a companion. Check names within each profile at the actual MAIN
path and profile pointer, subject to the overrides below.

| Evidence | Finding |
| --- | --- |
| Malformed UTF-8/YAML or nonmap | `STRUCTURE_PACKAGE_DOCUMENT_INVALID` |
| Map with absent, nonstring or invalid Pub name | `STRUCTURE_PACKAGE_NAME_INVALID` |
| Repeated valid Pub name, even if architecturally forbidden | `STRUCTURE_PACKAGE_NAME_DUPLICATE` |
| Failed `name_format` | `STRUCTURE_PACKAGE_NAME_FORMAT` at that field |
| Exact `forbidden_names` match | `STRUCTURE_PACKAGE_NAME_FORBIDDEN` at the first matching element |

Apply both optional constraints independently. A format token is one Unicode scalar
or an ascending `x-y` range of three scalars. With `segments`, split on its exact
single-scalar separator into nonempty segments. Apply the primary `first`/`rest`
sets to the first segment and the nested sets to every later one.
Otherwise match the whole name.

Physical identity pairs the actual canonical package directory with canonical MAIN.
Prove each project/logical root once and reuse its MAIN read. Distinct logical roots
in one profile sharing a pair yield `STRUCTURE_PACKAGE_IDENTITY_DUPLICATE` at the
profile and logical root. Neither shared MAIN nor identical bytes or inodes suffice.
Share compatible facts across profiles and projects while preserving permissions,
no-follow refusals, alias routes and replay independently.

### Factual package membership

Omitting `membership` skips this check. An empty object checks unique file membership only.
Default to all configured normalized `source_roots` or select a subset. Use their
union unless explicit `scope` narrows the claim. Subtract `exclude` using literal
repository files or prefixes. Explicit scope cannot prove whole-root coverage.
Ordinary source exclusions leave gaps unless aligned with membership exclusions,
even under a completed ancestor.

After [raw conflicts](#cross-project-observation-conflicts), match C by logical
prefix within the selected project and bindings. Require actual no-follow directory
endpoints and canonical package identity with unchanged native spelling. Neither
compiler context nor name validity determines membership. Keep every relation.

| Relations for a file | Result at `membership` |
| --- | --- |
| Two or more proved | `STRUCTURE_MEMBERSHIP_AMBIGUOUS` regardless of nesting |
| One proved, no possible competitor | Unique |
| None, complete domain | `STRUCTURE_MEMBERSHIP_UNMAPPED` |
| Otherwise | `STRUCTURE_UNAVAILABLE` |

An owner witness requires unique module ownership and unique membership in
that package. Check each `contains_owners` occurrence independently against its
selected binding and module. Proven absence gives `STRUCTURE_OWNER_MISSING` at that occurrence.

Multiple owners are allowed by default. Only `singular: true` uses `non_role`.
For singular attribution apply the first matching rule at `membership/singular`.

1. Any member without one owner gives `STRUCTURE_ATTRIBUTION_OWNER_INVALID`.
2. Incomplete membership gives `STRUCTURE_UNAVAILABLE`.
3. Empty membership gives `STRUCTURE_ATTRIBUTION_UNMAPPED`.
4. A selected `non_role` binding waives only the remaining check.
5. Multiple distinct owners give `STRUCTURE_ATTRIBUTION_AMBIGUOUS`.

For `declaration_presence`, resolve each selected binding and module. Keep the first
pointer per Pub name within each `main_required` list. Nonempty lists demand raw
MAIN facts before evaluating ownership, independently of roles, source or SDK success.
They select neither a companion nor a `contains_owners` assertion.

- Without an owner witness in complete membership, each configured name observed
  in MAIN or an independently selected companion gives `STRUCTURE_DECLARATION_WRONG_OWNER`
  at the name and actual occurrence path. No presence requirement applies.
- With a witness, require each name in that binding's MAIN under `dependencies`,
  `dev_dependencies` or `dependency_overrides`. Proven absence gives
  `PACKAGE_DEPENDENCY_REQUIRED_MISSING` at the name and requested MAIN path.
- Unknown membership, unavailable applicable native role evidence or insufficient
  MAIN proof gives `STRUCTURE_UNAVAILABLE` for the dependent obligation.

Absence needs all three raw sections enumerated. Absent, null and nonmapping sections
count as empty here. Unreadable or unfinished mappings cannot prove absence.
[Native validation](#selected-package-declaration-rules) still reports nonmaps as unknown.

### Literal current-file placement

**Routes.** Literal `path` and `special_path` follow portable path rules without
interpolation. A literal route names a relative directory, including `./`.
Template rows require `shape` and `coordinates`. Literal rows forbid both.
Each shape partitions all coordinates into required, optional and absent.
Enforce that partition on values. If `allowed_tuples` is present, require an
exact listed assignment. Each tuple must fit a shape, omitting absent coordinates.

Coordinates are canonical portable components matching their own [name format](#package-discovery),
outside `forbidden` and within `values` when supplied. Normalize templates at
admission. Reject empty text, repeated separators and every `..`, even after
substitution. Allow one trailing slash and root forms `.` and `./`. Use whole
`{coordinateId}` or `{package.name}` components. Omitted coordinates
remove their component. Only the name permits literal affixes as in `{package.name}.dart`.
Use the same grammar for `special_template`. No other expansion or acquisition is allowed.

**Admission.** Each `placements` group names a selected original binding.
Report duplicate groups at the later root (`POLICY_SCHEMA_INVALID`). The module
must declare the route. Unknown modules, bindings and routes give `UNKNOWN_NODE_ID`,
`UNKNOWN_PACKAGE_BINDING` and `UNKNOWN_ROUTE_ID` respectively. Omitted `source_root`
selects the package base. Invalid static paths or source roots outside the membership
selection give `POLICY_PATH_INVALID`. Route declarations add no query fields.

**Leaves.** A template's `leaf` must occur as a whole coordinate at least once,
in any position. Use its assigned value or null for permitted omission. Before
publication group all rows of such routes, including specials, by original project
and binding, source root (null for package base), route and all normalized non-leaf
values including absence. Ignore profile and shape labels. Native aliases cannot
merge groups. Leaf findings carry only policy pointers.

1. Conflicting nullable leaves for one owner give `STRUCTURE_OWNER_LEAF_CONFLICT`
   at every conflicting row before checking cardinality.
2. One owner requires null or an exact exception. Multiple owners require distinct
   nonempty leaves. Report `STRUCTURE_OWNER_LEAF_INVALID` at offending rows.
3. Each `leaf_exceptions` entry inherits its group's binding and follows row
   admission with a concrete nonempty leaf and no special or occupancy fields.
   Only a consistent single-owner group with identical owner, source selection,
   route and full assignment consumes it. Report `STRUCTURE_LEAF_EXCEPTION_UNUSED`
   at each unused entry. Exceptions create no rows. Source evidence and cancellation
   cannot affect usage.

**Addresses.** Render each row once from its selected base. Only a proved actual
native name fills `{package.name}`. Otherwise leave dependent addresses pending.
A valid name producing a nonportable address gives `STRUCTURE_PLACEMENT_INVALID`
at the row and binding root even in empty packages. Keep the name evidence.

Repeated complete assignments and equal effective addresses for the same owner
and package give `STRUCTURE_PLACEMENT_COLLISION` independently of leaf checks.
Report each conflicting row at its logical address. Compare normalized bases
across profiles sharing a binding, then compare package-relative addresses
across proved physical identities. Preserve logical permissions. Distinguish
directories from exact special files. Overlap at distinct addresses is allowed.

**Matching.** Check every current file in the selected membership domain even
for groups with zero rows. Require one qualified package/source root. Retain
membership failures and defer only dependent matches. Count all exact special
claims before checking ownership. They displace ordinary matches. Otherwise
filter by actual owner before counting, matching immediate parents for `parent`
and descendants for `subtree`.

| Evidence | Finding at original group and file |
| --- | --- |
| No owner | `STRUCTURE_PLACEMENT_UNOWNED` |
| No match or one foreign special | `STRUCTURE_PLACEMENT_UNMAPPED` |
| Multiple matches | `STRUCTURE_PLACEMENT_AMBIGUOUS` |

A possible name-dependent match gives `STRUCTURE_PLACEMENT_UNAVAILABLE` at its
row and actual file. A possible special can displace ordinary ambiguity. It
cannot rescue a foreign special or resolve multiple known special claims.

**Occupancy.** Only `occupied: true` requires a witness for that individual row.
Require a source in C uniquely matched to that row, owner, package and root.
A special fills only itself. Complete traversal, membership and matching without
a witness give `STRUCTURE_PLACEMENT_EMPTY`. Special claims and unmapped deeper
files allow ordinary emptiness. Ambiguous membership, pending names or possible
competing matches give `STRUCTURE_UNAVAILABLE` only where absence depends on them.
Invalid renderings receive only their principal error. Use the row pointer,
resolved address (null if pending) and profile project.

### Exact required files

Each `structure.required_files` row requires a regular file at a registered
project/root. Normalize exact literal files or use the [template grammar](#literal-current-file-placement)
with only `{package.name}`. Use the original row, selected project and resolved path.

Default `when` to `always`. For `has_current_owned_source`, require membership
in a profile selecting the same original binding and project. Apply the
[owner witness](#factual-package-membership) test independently of the file's
optional owner. A witness activates the requirement, complete absence disables
it and incomplete evidence leaves activation unknown.

Probe only active, proved addresses. Check kind without reading content or
following interior links. Require actual route and prefix evidence beyond a
parent listing to prove impossible continuation.

| Evidence | Result |
| --- | --- |
| Proved name renders a nonportable address | `STRUCTURE_REQUIRED_INVALID` at binding root |
| Unknown activation, route, required name or identity | `STRUCTURE_UNAVAILABLE` |
| Confirmed absence or impossible continuation, regardless of scope | `STRUCTURE_REQUIRED_MISSING` |
| Nonregular terminal | `STRUCTURE_REQUIRED_KIND` |

For regular files only, check the selected module (`STRUCTURE_REQUIRED_OWNER`).
`public: true` requires an explicit owner and visibility under that owner’s list or `all`
(`STRUCTURE_REQUIRED_PUBLIC`). Independently, `in_corpus: true` requires source
coverage even without other checks. A proved non-source in a complete domain
gives `STRUCTURE_REQUIRED_CORPUS`. Hidden or incompletely read domains remain
unknown. False or omitted flags add no assertion. Presence alone accepts
extensionless files without parsing or export checks.

### Configured forbidden current paths

A `structure.forbidden_paths` rule matches any `select` branch whose predicates
all hold. A false predicate defeats uncertainty within its branch. One proved
branch gives `STRUCTURE_PATH_FORBIDDEN` at the rule, actual path and applicable
project despite unknown peers. Otherwise unresolved relevant evidence gives
`STRUCTURE_UNAVAILABLE`. Known invalid or absent placements fail the predicate.

A `profile` supplies the project and namespace for selected bindings, exact native
`package_name` values, catalogue routes and original placement-row pointers.
Profiled sources require membership. MAIN branches need none and cannot select
routes or placements. Reject references to later checks such as required files or occupancy.

- Combine all supplied `path` predicates literally, including dots, spaces and
  glob characters. `exact` selects a file and `prefix` respects directory boundaries.
- `immediate_tokens` and `immediate_prefix` require `prefix` and test only the
  first directory beneath it for exact names or a nonempty separator-free prefix.
- `filename_prefix` and `basename_contains` inspect the final basename at any depth.
  `suffix` also applies.
- Default to exact comparison. `unicode_lowercase` applies Dart `String.toLowerCase`
  only to lexical predicates and exact full-path `exempt` subtraction. Exemptions
  have no usage requirement. Native names, IDs, references and identities remain
  unchanged. Pub syntax does not restrict lexical predicates.

After reconciling inputs, membership and placement, check selected C and actual
MAINs independently of compiler results. Include regular manifests discovered
without usable roots or names and successful context, declaration, provenance,
Flutter and extraction reads, even before failed decoding or admission.
Deduplicate only identical original routes for publication. Preserve all reads
and aliases. External routes have no repository path. Confirmed absence and
non-file kinds establish coverage only. Failed reads, registrations and imports
cannot prove absence or presence.

Owner-free bans retain unowned sources and MAINs despite unrelated SDK, name or
attribution failures. Only relevant raw conflicts invalidate existence. Select
profile name demands before SDK preparation independently of owners, names and
placement. Path-only rules add no traversal, manifest reads or decoding.

## Dependency rules

### External dependency use rules

Apply the [selector grammar](policy.schema.json#/$defs/useSelector) without trimming
or coercion. Only packages support ownership. Before acquisition report malformed
entries as `POLICY_SCHEMA_INVALID` and missing modules or subsystem references
as `UNKNOWN_NODE_ID` at the original escaped entry.

For each reliable direct nonlocal occurrence from an owned source, including
conditional arms and applicable part relations, use the [proved key and canonical file](../compatibility/package-provenance.md#dependency-identity)
even outside selector grammar. Keep local, unresolved and `SOURCE_UNOWNED`
findings independent.

1. Foreign package ownership gives `EXTERNAL_DEPENDENCY_OWNED_BY_OTHER` at the
   owners entry. Identify the dependency and responsible entry and explain
   foreign ownership. Matching ownership grants nothing.
2. Check the key against the source module's own rule.
3. Check its `entrypoints` targets, then specifiers. Normalize exact portable
   files within their namespace, rejecting directories and escapes. Compare
   decoded specifiers literally without normalization.

At steps 2 and 3, exact deny wins at its first original element. A present
allow rejects every unlisted value at the field pointer. Omission is open.
Stop at the first decisive denial. Report `EXTERNAL_DEPENDENCY_NOT_ALLOWED`
with dependency, governing rule, original pointer, project, source and full span.

Request files only for active target checks or exact [direct bans](#named-direct-dependency-bans).
After [reconciliation](#repeated-logical-dart-evidence), a still-needed unavailable
file gives `EXTERNAL_DEPENDENCY_ANALYSIS_FAILED` at the project/source/range with
null pointer and partial coverage. Explain failure or disagreement and recovery.
Retain base facts and independent literal denials. Empty target allow always
denies at an agreed exact deny if available, otherwise at the allow field.

### Selected package declaration rules

**Registration.** Validate `external_dependencies.packages` without I/O.
Normalize repository-relative directories. Allow nested and registration-only
bindings within any `package_root` of the named Dart project, even without
manifests. Keep overlapping projects and aliases independent. Use original fields
and project-shape precedence.

| Failure | Diagnostic |
| --- | --- |
| Malformed entry | `POLICY_SCHEMA_INVALID` |
| Unknown project | `UNKNOWN_PROJECT_ID` |
| Escaping path | `POLICY_PATH_INVALID` |
| Root outside project | `PACKAGE_ROOT_OUTSIDE_PROJECT` |
| Duplicate normalized project/root | `DUPLICATE_PACKAGE_BINDING` at later root |
| Missing module or subsystem used as owner | `UNKNOWN_NODE_ID` at owner |
| Explicit module contradicts a positive lexical owner | `MANIFEST_OWNER_CONFLICT` at owner |
| Required list without a role | `MANIFEST_OWNER_REQUIRED` at first required element |

Infer omitted roles only from scope-aware ownership of `root/pubspec.yaml`.
Name-only checks need no role. Manifest roles and declaration rights grant no
file access. Source-use rules, versions, overrides, paths, SDKs and workspaces
grant no declaration rights.

**Selection.** Before SDK work activate each section with a present allow or
nonempty deny, required or constraints list/map. Only `dependencies` and
`dev_dependencies` accept `required`. Keep the first pointer per bare Pub name.
Reject a required name denied or excluded by its section with
`REQUIRED_DEPENDENCY_CONFLICT` at the first conflicting element.

Central `external_dependencies.declarations` accepts only `package:<name>`.
It and [path constraints](#local-path-constraints) require registered project/root
references with resolved module roles. Normalize directories and keep first
duplicate pointers. Attribute unknown references to their fields and unresolved
roles to the reference. Reject impossible central placement at the first affected
required element before acquisition.

An empty central map is inactive. Otherwise select all three sections at every
registered MAIN and only `dependency_overrides` in optional companions, including
registration-only bindings. Empty allowed lists forbid the name registry-wide.

**Physical roles.** Required lists and central allowed references require
unambiguous roles. Apply [declaration evidence](../compatibility/package-provenance.md#declaration-evidence)
after [raw conflicts](#cross-project-observation-conflicts) across all eligible
projects. Escapes or required separator/NFC rewriting make identity unavailable.

| Lexical MAIN ownership | Acceptable canonical ownership |
| --- | --- |
| Module L | Only L |
| Excluded, outside scope or unowned with role A | A or any known nonowned state |

Conflicting roles for one canonical MAIN invalidate every dependent role.
Distinguish competing registrations, incompatible owners and unavailable evidence.
Report `PACKAGE_DEPENDENCY_ANALYSIS_FAILED` at the binding and mark the project
partial. Avoid duplicate role messages for native failures already attributed
to sections. Preserve independent name, placement, presence and source findings.

**Evidence.** Evaluate completed occurrences despite SDK or context failures.
Keep each raw override in its actual file even if the companion replaces or nulls
it. Only complete enumeration of that binding's MAIN section proves absence.

| Evidence | Ordinary result |
| --- | --- |
| Unreadable, nonregular, malformed, duplicate-key or nonmapping document | No occurrences or absence proof from that file |
| Confirmed missing companion | Empty. Missing MAIN or uncertain routes remain unknown. |
| Absent or null section in a valid map | Complete empty section |
| Nonmapping section | Unknown for that section only |
| Invalid or nonstring keys | Unknown entries, retaining valid peers. Invalid keys satisfy nothing. |

**Findings.** Retain actual logical file, project and original pointers.

1. Central placement wins. Report `PACKAGE_DEPENDENCY_WRONG_ROOT` at the
   declarations entry with section identity.
2. Otherwise apply deny before allow per exact case-sensitive bare name and
   section. Report `PACKAGE_DEPENDENCY_NOT_ALLOWED` at the first deny element
   or allow field. Name the dependency and section.
3. Independently report `PACKAGE_DEPENDENCY_REQUIRED_MISSING` at the first
   required element with MAIN path and null range for proved absence.
4. Acquisition or section failures give `PACKAGE_DEPENDENCY_ANALYSIS_FAILED`
   per ordinarily selected section, including whole-file failures. Anchor at
   that section and include its name and pointer. Structural uncertainty uses
   `STRUCTURE_UNAVAILABLE` at the `main_required` element.

Use [diagnostic rules](#diagnostic-baseline-and-validation-boundary). For target
failures retain the source occurrence path and pointer. Put target identity
and coordinates in text, using safe file URIs for nonportable identities.
Manifest faults never count as compiler listing failures.

Settle issued manifest reads on cancellation and replay even after parse or SDK
failure. Shared SDK users inherit all preparation inputs, including previously
seen ones, without unrelated manifest observations.

### Local path constraints

For each constrained bare Pub slot in any native section, require `source: path`,
a resolved source role, registered [roots](#selected-package-declaration-rules) and an exact portable package-relative
entrypoint. Reject invalid forms and escapes without probing targets.

After placement and section-name checks, evaluate actual occurrences in order.

1. **Source.** Accept only `{path: nonblank String, version?: String or null}`.
   Reject extra keys even when null, control characters and NUL. Preserve native
   text. Resolve [relative paths](../compatibility/package-provenance.md#declaration-evidence) from the original declaring directory,
   including file aliases. Windows rejects drive-relative, root-relative, UNC and
   device forms. POSIX backslashes remain literal. These rules apply only here.
2. **Root.** Compare the original directory against every permitted physical
   root inside the repository, including for absolute paths. A match allows
   independent name, entry and scope checks despite unavailable peers. Without
   a match, unavailable candidates leave the result unknown. Read target MAIN
   only on a match.
3. **Name.** Require a regular, strictly decoded mapping pubspec with native
   name equal to the slot. Retain names through unrelated section faults and
   canonical MAIN/path identity through later failures.
4. **Entry.** Require a regular canonical file inside the package with portable
   repository spelling unchanged. Reject excluded, outside-scope or unowned
   targets first. Ownership must match the target role even if the source role
   is unknown.
5. **Access.** Apply [ordinary file permissions](#typed-command-payloads) from
   the declaration owner. Use import denial codes and original pointers without
   inventing a source file or adding a generic constraint error.

Reconcile eligible sources and all physically matched target aliases under
the physical role rules above. Attribute demands to the actual eligible requester.
Cross-project references neither create source obligations nor promote coverage.
Reuse cannot erase independent source obligations. Defer only dependent judgments.

Report `PACKAGE_DEPENDENCY_CONSTRAINT_VIOLATION` at `source`, `roots`, the slot
itself (name) or `entrypoint`. Name the dependency, native collection and stage.
Confirmed absence, nonregular targets, [invalid intermediates](../compatibility/decisions.md#native-routes-and-absence),
stable UTF-8/YAML faults, duplicate keys, nonmaps and invalid or mismatched names
are violations. Apply [special-file rules](../compatibility/package-provenance.md#declaration-evidence)
to FIFOs and sockets. Unconfirmed absence, refusal, unexpected decoder/I/O
failure, cancellation or unstable proof gives `PACKAGE_DEPENDENCY_ANALYSIS_FAILED`
at the needed stage and partial coverage. Stop dependent judgments after a
decisive failure. Keep independent faults and requirements. Declarations never
prove installation origin.

## Cycles and reachability

Use the [qualified graphs and representative edges](../assignment/design.md#qualified-module-dependency-projection).
For each cyclic component report one error using the [declared cycle selection](#policy-shape-and-parser-rules)
on the corresponding vertices. Anchor cycle and reachability errors at the
first edge's original source, full range and project. Quote paths as JSON.
List each edge's full range in witness order.

### Confirmed module dependency cycles

Always report `MODULE_DEPENDENCY_CYCLE` with null pointer and plain module IDs.

`Module dependency cycle: a → b → a. Edges: "lib/a.dart":1:1-1:17; "lib/b.dart":2:1-2:17.`

### Intra-module file dependency cycles

Only `intra_module_file_cycles: true` enables `INTRA_MODULE_FILE_CYCLE` at
`/intra_module_file_cycles`. Invalid types give `POLICY_SCHEMA_INVALID` there.

`Intra-module file cycle: "lib/x.dart" → "lib/y.dart" → "lib/x.dart". Edges: "lib/x.dart":1:1-1:17; "lib/y.dart":2:1-2:17.`

### Named local reachability

Each `forbidden_reachability` endpoint list is a union. Only targets select dependencies. Match modules by ownership, subsystems by descendant membership
and canonical repository paths independently of ownership. Reject malformed
or wrong-kind selectors and references at their original fields before acquisition.

Optional `except_from` is a nonempty list with the same selectors as `from`.
Subtract its union from the starting vertices of this rule only. An excluded
start may still be an intermediate vertex or a target. Exclusions do not mask
edges or produce unused-edge warnings.

Paths without `*` use literal file/prefix rules. For globs normalize separators
and NFC at admission, preserving case. Require nonempty portable components
without `.`, `..` or trailing separators. `*` matches zero or more characters
within a component, whole `**` zero or more components. Reject other adjacent
stars, `?`, classes and brace expansion. Never expand on disk.

`ignore_edges` masks exact directed pairs per rule. Normalize local files,
rejecting directory intent at `/from` or `/to/path`. Named targets require
the bound key and full absolute URI preserved verbatim. Keep the first original
pointer per pair. Check presence across the entire qualified graph, including
disconnected edges. Only after complete replay and analysis warn on absent pairs.
Preserve proved violations, facts and independent checks through incompleteness.

Require a positive-length path even for overlapping endpoints. Shared modules
create no edges. Minimize edge count, then compare full vertex sequences from
target to source, local before named, in repository text order by canonical path
or dependency key then full URI.

Report one `REACHABILITY_FORBIDDEN` error per violated rule in `payload.violations`
at the rule pointer. Use JSON-quoted local paths or `dependency(<JSON quoted key>, <JSON quoted exact full URI>)`.
Separate vertices with ` → ` and edge locations with `; `.

`Forbidden reachability rule <JSON quoted ID>: <vertex> → <vertex>. Edges: <JSON quoted source>:<start line>:<start col>-<end line>:<end col> (project <JSON quoted project>, context <JSON quoted context>).`

Report `REACHABILITY_EXCEPTION_UNUSED` only in `payload.warnings` with severity
`warning`, original exception pointer and null path, project and range.

`Unused reachability exception for rule <JSON quoted ID>: <vertex> → <vertex>.`

## Diagnostic baseline and validation boundary

Inapplicable diagnostic context fields are null. `rule_pointer` is RFC 6901
over the parsed policy. Display `recovery_hints` literally. Never execute them.

**Attribution and safety.** Keep `unknowns` and `tool_errors` separate. Use
the requesting `project_id`, supplied severity (default `error`), code, message,
original pointer and a snapshot of all ordered hints, including duplicates.
Deduplicate exact values only within channels, preserving distinct causes.

Use only exact portable repository paths and [source ranges](#typed-command-payloads)
from the corresponding decoded text, including zero-width EOF. Byte offsets
alone give no range. For external or unrepresentable inputs leave path and range
null and show safe identity and available coordinates in text. Project-only
faults have null `source_range`.

Report the actual operation, safe typed reason, available resource and OS details
and specific external recovery. Opaque exceptions expose operation and type.
Exclude credentials, source, metadata bodies, environment dumps and raw exceptions.
Strip URI userinfo, query and fragment for display only. Recover discarded display
arguments only from exact pinned formatting without affecting classification.
For ambiguous operands use safe code, source and recovery. Identify rejected
declaration keys by section encounter position. Never add reads, resolutions,
retries or parsing for diagnostics.

**Text output after admission.** Show status and file/analyzed/edge progress,
tool errors, independent unknowns, failed assignments, violations and warnings
in order. Preserve channels, project, pointers, spans and hints. Keep JSON flat.

Group only `ANALYSIS_CONTEXT_DISCOVERY_FAILED` with message `Source assignment is failed.`,
null project/range and matching final `assignment: failed`. Require equal non-path
fields and equal sorted `unresolved_project_ids`. Show repeated diagnostics once
with count and all ordered paths. Leave singletons and independent rows intact.
Count distinct failed paths globally. Only admission summaries count them
per listed unresolved project, including zero, without inferring causes or extraction progress.

**Preparation and admission.** For typed causes in `tool_errors`, keep every
specific cause plus one summary per project and stage. Use `DART_SDK_UNAVAILABLE`
for runtime preparation and `DART_ANALYSIS_FAILED` for context admission. Name
the stage, leaving path, range and pointer null. Each independent unclassified
event retains its family code, stage and safe detail. No summary for generic-only
stages. See [listing faults](#acquisition-coverage-and-operational-faults).

| Code | Evidence |
| --- | --- |
| `DART_SDK_NOT_FOUND` | No admitted external executable |
| `DART_SDK_VERSION_UNSUPPORTED` | Established version outside SDK/analyzer bounds |
| `DART_SDK_METADATA_INVALID` | Missing, malformed or contradictory selected SDK or Flutter metadata |
| `DART_PACKAGE_CONFIG_MISSING` | Analyzer selected no prepared map |
| `DART_PACKAGE_CONFIG_INVALID` | Rejected selected document, language or context/manifest mapping |
| `DART_OPTIONS_INVALID` | Each independent options blocker, invalid document or include shape, unsupported plugin or experiment |
| `DART_INCLUDE_CYCLE` | Actual closing edge |
| `DART_INCLUDE_UNRESOLVED` | Null resolver result |
| `DART_INCLUDE_NOT_FOUND` | Resolved target with confirmed native absence |

Show established versions, bounds and installation-specific repair. A launcher
without a proved embedded binary cannot establish Flutter. Attribute selected
maps to their actual location, including workspace roots. Without selection,
distinguish context from expected preparation location. Never guess a file under
an unknown root. Invalid UTF-8 before context or map selection retains the family
code, input identity, cause and recovery. A filename alone cannot prove selection.

Anchor options failures at the parsed value. Use a wrapped leaf range only with
proof of branch and file, otherwise keep the parent span and verified detail.
Show one shortest proven chain per original include anchor and cause, visiting
once and breaking ties in native order. Keep visible coordinates even for shared
leaves. Wrong kind, decoding and read refusals retain `DART_OPTIONS_INVALID`
with known target separate from parent span.

**Directives.** Keep each occurrence's project, source, full directive range,
independent causes and repair actions. Only completed native observations or
`ConfirmedAbsentInput` establish absence. Preserve reliable peers.

- `UNRESOLVED_IMPORT` shows the bounded safe decoded URI and compiler branch
  (primary 0, then conditional arms in authored order). Preserve raw specifiers
  and qualification. Distinguish kind, mapping, encoding, syntax, unexpected
  decoder and access failures. Attribute provenance paths to the actual lock,
  manifest, overrides, Git, SDK or map producer. If unknown, identify the origin
  stage without inventing a file.
- `DART_PART_OWNER_UNPROVEN` is an independent unknown for each part or part-of.
  Distinguish no compatible owner after complete discovery, multiple physical
  owners, incomplete discovery, parse/reciprocity or own-project admission,
  refusal and actual candidate/time exhaustion. Keep the first safe discovery
  gap, preferring observed exhaustion, and fresh listing events from the attempt.
  Preserve proved forward targets and separate unresolved imports. Never infer
  a reverse target without an owner.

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

Withhold the whole slot, including unresolved facts, on disagreement over
source, full range, directive kind, specifier or `type_only`, or competing
proved endpoints. Compare local `canonical_file_uri` and nullable path, ignoring
`via_path`. Compare external/builtin kind, public identity and proved dependency
key. Keep every alias of a compatible endpoint. Matching unresolved evidence
contributes shape only. Retain its diagnostic and, absent proof, one exact
unresolved fact. Missing peers never veto evidence. Slots remain independent.

Reconcile [requested files](../compatibility/package-provenance.md#dependency-identity)
before deduplication for both ordinary use and direct bans.

Complete requires all originals complete with equal sets of attributed slots
and wire facts, including aliases. Equal empty sets qualify. Skipped-only
groups are not_attempted. Failed-only attempts are failed. All other mixes
are partial. Preserve compatible positives even beside a complete empty peer.

Incompatible shapes or endpoints, or disagreement between complete inventories,
give one DART_ANALYSIS_FAILED unknown per affected full ID and file. Include
project and path, null range and the exact message
`Dart context <full-ID> has inconsistent repeated evidence.` Cap project
coverage at partial. Keep actual faults. Never infer an input conflict or publish partial
results for unexpected assessment failures.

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

**File coverage.** No attempted candidate gives `not_attempted`, including
cancellation skips. Assigned files use the selected [group verdict](#repeated-logical-dart-evidence)
or single attempt. Otherwise any complete or partial attempt gives `partial`,
and only failed attempts plus skips give `failed`. An unresolved edge with
proved directive, context and span supplies partial evidence. A fault before
facts gives failed.

**Project coverage.** Apply in order, using actual progress.

1. Inherited conflict gives partial even with zero attempts and no handle.
2. Unopened or wholly unproved admission gives failed.
3. Complete requires finished admission, all eligible attempts verified,
   complete repeated groups and no errors or unknowns. Zero candidates qualify.
4. Otherwise report partial, including incomplete admission with proved descriptor
   or nonmembership, cancelled admitted work or reliable facts with unresolved
   evidence. A disposal failure alone leaves file coverage and assignment intact
   but makes even a zero-candidate project partial and the report incomplete.

Project `files` counts distinct rows containing its candidate. `analyzed_files`
counts those with aggregate complete or partial coverage. Counts may overlap across projects.

After SDK admission, report construction, admission, extraction, close and
recorded listing failures (even if caught by the compiler) as project
`DART_ANALYSIS_FAILED` tool errors in event order with stage-specific recovery.
A non-parsed result instead gives a file-level unknown and failed attempt.

Keep `DART_PARSE_ERROR` per diagnostic with native code. Show actual language,
override, package and compatibility bounds, including for
`UNSUPPORTED_ANALYSIS_CONFIGURATION`. Preserve per-ID recovery for admission and repeat errors.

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
