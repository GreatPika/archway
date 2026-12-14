# Archway v1 requirements

Exact behavior is defined by [the contracts](../../contracts/README.md).

## Purpose and boundary

A local, offline CLI lets people and coding agents declare modules, subsystem containment, responsibilities, future owned paths, exact public files and direct allowed dependencies before code exists. The same policy answers targeted questions and checks observed Dart module references. A green check establishes this bounded architecture check, not application correctness, complete implementation, symbol access, runtime reachability or architectural quality.

## Policy

Version 2 policies support opt-in current node and original-path occupancy through
`structure: {occupancy: {nodes: [moduleId], owns: [moduleId]}}`. The closed optional
occupancy mapping may be empty. Omission, `{}`, or empty selections preserve
planned empty nodes and add no occupancy findings or native demand. Queries
remain pure policy questions about future paths. Upgrade the CLI before opting
in; older binaries reject `structure`.

Optional `structure.forbidden_paths` selects finite conjunctions over current
source/actual MAIN kind, owner, original profile/binding, native package name,
qualified route/placement and exact/prefix/immediate-directory/basename/suffix
predicates. The first directory below a literal container supports both exact
name tokens and a literal name prefix. Branches combine by OR. Lexical
comparisons are exact or Dart Unicode lowercase; exact exemptions subtract full
paths without usage requirements.
Project-defined retired prefixes reject actual unowned sources and actual MAINs
independently of compiler, document/name or attribution success. Selected gaps
remain unknown and retain independent negatives. No rule expands C or discovery
bounds, grants ownership or scans arbitrary files. The
[configured-path contract](../../contracts/json/decision.md#configured-forbidden-current-paths)
owns fields, reference stages, comparisons and diagnostic attribution.

Optional `structure.required_files` selects exact package-relative files from
existing project/binding references, using either literal paths or the shared
finite template grammar restricted to actual `package.name`. Each active row
requires a regular file, including extensionless files; optional owner,
`in_corpus: true` and `public: true` assertions are independent. False/omitted
boolean selections add no assertion. Exact public requires an explicit module
and its existing exact public membership; presence alone adds no AST/export rule.
Only always or the existing three-valued current-owned-source membership condition
can activate a row. Complete empty owners are inapplicable; unfinished activation,
hidden/unreadable source facets and unavailable routes remain unknown. Confirmed
absence/wrong kind and known owner/public/corpus failures remain negatives.
Probes cannot add C, ownership, permission or compiler contexts. Native name
work is selected before evaluating the condition and shares existing MAIN reads.
Queries remain lexical and do not acquire required entries. See the
[exact required-file contract](../../contracts/json/decision.md#exact-required-files).

A selected module needs one recognized current source in the existing source
corpus, uniquely assigned to that module by Plan ownership. A directory, data
file, or another module's source is insufficient. Complete relevant absence
produces `STRUCTURE_NODE_EMPTY`; unfinished source work, scope gaps, exclusions
or conflicting observations produce `STRUCTURE_UNAVAILABLE` when no independent
admitted witness exists. Sources outside scope are never acquired to satisfy the
selection. Structural proof does not require a compiler context: independent
witnesses and empty-node findings survive SDK failure, while overall compiler
incompleteness still determines check status.

The independent `owns` selection requires a qualifying source under every
original owns occurrence of each selected module, including redundant paths and
repeated declarations. Preserve every normalized original path and pointer before
ownership deduplication/minimization. Only `a/x.dart` leaves each original `a/b/`
empty even when `a/` and the node are occupied. Complete absence produces
`STRUCTURE_OWNS_EMPTY` at each original pointer/path; unavailable relevant work
withholds only dependent absence. Provenance is immutable and grants no ownership.

Each actual placement row optionally selects `occupied: true` (default false),
independently of node/owns selections and every other normal or special row.
It requires its own uniquely matched current C source of the correct owner and
actual package/source root. Another row, a deeper parent-mode file, data or a
special facade cannot fill an ordinary row. Complete relevant emptiness produces
`STRUCTURE_PLACEMENT_EMPTY`; unresolved membership/placement/completion leaves
only dependent obligations unknown. Findings retain the original row pointer,
logical address/profile project and null range. Pending names never guess an
address; invalid rendering retains its principal violation. Node queries remain
the full planned catalogue, including future paths and unknown-ID behavior,
without source/SDK I/O. Exact required-file and finite forbidden-path forms
compose with these selections as independent opt-in obligations.

The independent optional `structure.discovery` mapping selects bounded package
search profiles by project-chosen identifier. Each closed profile requires
`project`, `bindings`, `scope`, `exclude` and nonempty `source_roots`. Bindings
are a finite, possibly empty selection of registered roots in that project;
registration alone remains valid. Scope explicitly selects directory prefixes.
Each profile may set `exclude_directory_basenames` to prune matching native
directories in its own search, including on the route to a selected prefix.
Selected bindings independently authorize their exact expected MAIN/root proofs,
including outside or excluded from the broad search. These endpoint-only proofs
do not grant discovery descent or enter its observed candidate set.
Source roots are literal package-relative directory paths, with no implicit
`lib` or `src`. Static references and paths validate before contract or source
acquisition, retaining original diagnostic pointers.

Within each profile's included search domain, a real no-follow regular native
MAIN (`pubspec.yaml` for Dart/Pub) and any existing configured source-root
endpoint establish a candidate. A file, link or supported special root still makes a candidate,
but only a real directory is valid. Nested roots require their exact endpoint;
a top-level prefix alone is insufficient. Expected roots are checked even if
candidate detection fails. A confirmed missing/wrong-kind root is negative;
a forbidden link is negative and leaves its hidden domain unknown. A stable
noncontainer prefix proves an impossible configured continuation without
inventing terminal absence. Linked MAINs are not regular-file candidates.

Compare exact observed candidate roots with the selected bindings, emitting
`STRUCTURE_PACKAGE_MISSING` and `STRUCTURE_PACKAGE_UNEXPECTED` independently.
Root-kind findings use `STRUCTURE_SOURCE_ROOT_INVALID`. Unfinished relevant
search or conflicting original observations withhold unsupported absence as
`STRUCTURE_UNAVAILABLE`, retaining independent observed negatives. Intentional
exclusions define an empty search region. Profile findings identify their
original rule, logical path and project, with null source range. These searches
share source traversal but cannot enlarge C or compiler candidates. Source and
discovery exclusions remain independent. Cancellation stops later issuance,
retains issued observations and completed independent findings, and always
performs final original-input replay. Each profile also checks actual MAIN document/name validity, native package
identity and name uniqueness within its selected actual/expected roots. Malformed
YAML or a nonmapping MAIN yields `STRUCTURE_PACKAGE_DOCUMENT_INVALID`; missing,
nonstring or invalid native names yield `STRUCTURE_PACKAGE_NAME_INVALID`.
`STRUCTURE_PACKAGE_NAME_DUPLICATE` reports namespace collisions. Optional
`name_format` and `forbidden_names` independently constrain that profile's names;
failures use `STRUCTURE_PACKAGE_NAME_FORMAT` and
`STRUCTURE_PACKAGE_NAME_FORBIDDEN`. Other profiles/projects have separate
namespaces. The finite format declares nonempty `first`/`rest` character token
lists; tokens are literal Unicode scalars or ascending scalar ranges such as
`a-z`. Optional `segments` declares a scalar `separator` and its own nonempty
`first`/`rest` lists for later nonempty segments. Without segments, explicit
underscores in `rest` admit both `a_` and `a__b`. No default project vocabulary is
imposed beyond native name syntax.

Physical identity is the actual canonical package directory and canonical MAIN
pair. Distinct selected logical roots claiming the same pair yield
`STRUCTURE_PACKAGE_IDENTITY_DUPLICATE`; equal bytes, hardlinked MAINs in distinct
canonical roots and a shared MAIN alone do not merge packages. Native acquisition
retains compatible aliases and independent original replay without repairing
no-follow discovery refusal or merging declaration permissions. Unavailable or
conflicting inputs withhold dependent structural proof. Compact MAIN facts are
acquired in the existing pre-SDK transaction and survive SDK failure. Placement
uses the qualified membership relation below.

Profiles optionally enable factual `membership`. Its optional literal `scope`,
`exclude` and selected `source_roots` partition the profile's existing bindings;
without scope, the domain is their configured source-root union. No membership
configuration adds source reads or compiler candidates. Each selected C file
requires exactly one actual admitted package/source-root relation. Nested or
overlapping roots retain every match: two known relations are ambiguous, and a
known relation plus an unfinished competitor remains unknown. Compiler contexts
and nearest-root guesses cannot disambiguate.

Optional `contains_owners: [{root, owner}]` requires a current uniquely owned
source of that module in that exact selected package. A static role or another
package's source is insufficient. Positive witnesses survive unrelated gaps;
negative absence needs finished relevant ordinary coverage with aligned explicit
membership exclusions. Explicit scope proves only its subset. Default many-owner
packages remain valid. `singular: true` first rejects known nonsingular members,
then requires complete membership, then rejects an empty owner set. Only then may
an explicit `non_role` selected binding waive single-owner attribution; otherwise
exactly one distinct owner is required. The exemption grants no declaration role
or permission and does not waive contains-owner. Findings retain original rule
pointers, logical paths/projects and null source ranges. The normative contract
defines the closed shape and diagnostic codes.

Optional `declaration_presence: [{root, owner, main_required}]` composes actual
membership with declarations at an original selected binding. Observed configured
names require actual current source of that owner; complete wrong-owner packages
fail even when their static manifest role matches. Current owner source also
requires each name in the union of the three MAIN sections. A companion or
another root cannot satisfy this condition. Complete no-owner membership makes
absence inapplicable; unfinished membership or MAIN enumeration remains unknown.
A known nonmap section is empty for raw presence while independently selected
native validation keeps its invalid-section unknown. These obligations neither
select a companion nor grant a declaration permission or role, and non-role
exemptions do not waive them. Original name pointers and actual logical paths,
projects and null ranges survive independent SDK or section failure.

Current-file placement is selected by profile membership `placements` groups
over original binding roots. `structure.routes` defines literal relative
directories or finite coordinate/name templates with explicit parent/subtree
matching; each row's owner declares its route. Project-defined formats, forbidden
values, finite tuples and required/optional/absent shapes validate before native
effects. Templates use declared whole coordinate components or the qualified
observed package name, including a bounded prefix/suffix name atom for exact
files. Missing native name withholds only dependent rendering and comparisons;
no selector or directory name substitutes for it. Rendering is total: a known
native name that produces a nonportable address yields a known invalid-row
finding at the selected binding root, preserving independent findings, counts
and final replay. It is not reclassified as unavailable or an invalid native name.
Rows use package bases or
explicitly selected source roots. Duplicate complete assignments and equal
same-owner/package addresses produce one finding at each conflicting original
row pointer, statically or when native name/identity makes comparison decidable.
Distinct overlapping regions remain valid declarations, subject to actual file
cardinality.

A route may explicitly select one existing rendered coordinate as its leaf.
Before inspection, all its rows group by original package/project binding,
selected source root, route and all non-leaf values or absence. Profile and shape
labels do not split groups. One owner has one consistent nullable leaf; a single
owner requires null or an exact declared `leaf_exceptions` assignment, while
several owners require distinct nonempty leaves. Invalid formats and conflicting
assignments reject at original pointers. Special rows follow the same rule when
their route participates. Exceptions reuse canonical assignment admission and
never become placement rows or ownership grants. Only consistent singular groups
consume their exact exceptions; unused exceptions reject from complete static
declarations independently of current source occupancy, failures or later
cancellation. Runtime path exemptions acquire no usage requirement.

Exact special-file rows are subtracted from normal selection before owner and
cardinality checks. Each selected current qualified file needs one row of its
unique owner; unowned files cannot disappear through owner filtering. Empty row
groups still check current files. Unselected future rows assert no presence or
occupancy. Immutable rendered declarations reference the original policy,
qualified package identity and membership facts, independently of compiler
candidates and whether a package has current files. Existing membership
qualification limits dependent matching without suppressing independent
findings. Stage-specific closed forms forbid backward/self-dependent selection;
no generic condition evaluator is introduced. Queries stay lexical and JSON2 is
unchanged. The [normative contract](../../contracts/json/decision.md#literal-current-file-placement)
defines fields, provenance and diagnostics. Required files use the separate
[exact-file contract](../../contracts/json/decision.md#exact-required-files).

- One UTF-8 YAML 1.2 document. Required root keys are `version`, `projects`, `scope`, `exclude`, `nodes` and `subsystems`. The YAML loader requires the integer version 2 and rejects unknown keys and unsupported scalar/parser constructs. The default filename stays `architecture.yaml`.
- A project declares adapter: dart and nonempty package_roots; multiple Dart projects/roots remain supported. Other adapter declarations are rejected. A flat node declares `id`, `responsibility`, `owns`, required `public`, `allows` and optional `contracts`. Modules may declare `parent`. A subsystem requires `id` and nonempty `responsibility`, with optional non-null subsystem `parent`. Omission selects the implicit root; the string ID `root` remains available. Modules and subsystems share a unique namespace; projects remain separate. Validate all parent references and cycles before publication. Only modules own files, count as nodes and declare permissions; containment grants no permission. Empty subsystems are valid; EMPTY_PLAN still depends only on project/module counts.
- Version 2 policies accept optional `external_dependencies.modules`, mapping existing module IDs to closed rules with optional `allow` and `deny` arrays. Selectors are exact case-sensitive `package:<name>` or `dart:<library>` tokens with ASCII `[A-Za-z_][A-Za-z0-9_]*`; duplicates retain their first original pointer. Omitted allow is unrestricted; present empty allow rejects every proved named key. Exact deny wins overlap and points at its first original element; a closed allow miss points at the original allow field. Optional `external_dependencies.owners` maps exact package selectors to existing module IDs, excluding subsystem IDs and SDK-library selectors. A different owner is the principal denial at the original owner entry; a matching owner still obeys deny and closed allow. Assignment also applies to proved Flutter SDK packages. Module rules have no inheritance and grant no local permission. Empty owners and omitted blocks/rules without a closed allow or matching deny leave behavior unchanged. Optional module entrypoints map exact qualified package:/dart: keys to independent specifiers and targets allow/deny roles. Compare exact nonempty decoded strings without URI, dot, separator or Unicode normalization only after owner/name permission; retain first duplicate deny or allow-field pointers and EXTERNAL_DEPENDENCY_NOT_ALLOWED. Local/unresolved spellings create no named key. Empty entry/role mappings are inactive. Package targets use the successful canonical packageUri-relative file, including proved Flutter SDK packages, with portable exact-file normalization and first original normalized-duplicate pointers. Owner/name, targets, then specifiers determine principal denial. A required unavailable/disputed file yields EXTERNAL_DEPENDENCY_ANALYSIS_FAILED before coverage; independent literal denials survive. Empty targets.allow denies without an unused-file unknown, using an agreed exact deny first or its allow field otherwise. All actual compatible proved repeated suppliers agree before wire dedup; base conflicts still withhold the whole slot. File-only disputes preserve key/public facts. Selectively capture only relevant short facets through one shared immutable Plan-generation view, without another native read or long-pair cache. Native backslash/NFD requiring rewrite makes only the requested facet unavailable; percent/hash/case stay exact. Dart-library targets use the verified SDK root for ordinary mapping (`lib/io/io.dart`) and the selected embedder library for Flutter (`ui/ui.dart`), preserving ordinary raw prefix keys, full embedder lookup keys and full public URIs. Both successful native proof branches use the same selective facet path without another mapping/read; the warm Flutter SDK retains no Plan view. Upgrade the CLI before opting in: older binaries reject this optional key; policy versions and JSON2 are unchanged.
- Optional subsystem `layers` is a nonempty ordered list of closed `{id, members}` groups with nonempty members. Local IDs are unique; members partition all immediate children, including empty subsystems, exactly once. Validate the forest before membership, preserving original error positions. An empty subsystem must omit layers.
- Paths are portable root-relative lexical exact files or directory prefixes ending `/`; no glob. Normalize separators, NFC and dot segments while preserving case and rejecting escape. Different owners may not overlap, including planned paths. Same-owner redundancy normalizes away. `exclude` takes priority.
- Version 2 policies accept optional `exclude_directory_basenames` arrays at the policy root and independently in each `structure.discovery` profile. Values are literal portable single components in exact NFC spelling. Empty arrays add no exclusions. A matching real directory on the route to or within a selected scope ends that acquisition purpose at any depth. Files, links and the unnamed repository root keep their existing admission rules. Policy-only ownership and permission queries remain lexical. Upgrade the CLI before opting in because older binaries reject the field.
- Each `public` entry is an exact owned file within scope and outside exclude. Future files and extensionless files are valid without stat. Directories/globs are invalid. `public: []` seals cross-owner file access; omission is invalid.
- Optional `external_dependencies.packages` selects explicit `{project, root}` bindings with independently optional `dependencies`, `dev_dependencies` or `dependency_overrides` rules. Roots normalize lexically within the named Dart project's inclusion roots; nested roots are valid, normalized duplicates and unknown/escaping bindings reject before acquisition. Active section rules check bare declared names independently of imports, source scope, module grants and declaration values, including SDK/path/workspace entries. Omitted allow is open, empty allow is closed, and exact deny wins at its first original pointer. An absent/null section is empty. Whole-document failures yield no trusted occurrences; selected failures are unknown/incomplete, while independent violations survive. Active bindings and separately selected structural factual demands add a traced manifest read before SDK preparation; source/context/edge counts remain unchanged. Conflicts, cancellation and final rechecks use the existing project lifetime. SDK preparation replays only SDK-owned observations, preserving unrelated project findings. All active main-manifest sections share its one read/decode; a bad section or entry retains independently valid names and other-section findings. Without active central placement, unconfigured/inactive sections add no ordinary native-rule diagnostics. Structural declaration_presence independently selects raw MAIN facts and may report structural findings. Raw `dependency_overrides` names in the main `pubspec.yaml` are checked independently with the same name algebra, including null and scalar values; no effective merge erases another occurrence. An active override rule also selects only dependency_overrides in optional `pubspec_overrides.yaml`, after the main file in binding order. Each file has an independent synchronous transaction, actual occurrence paths and section failures; replacement or null never erases a base occurrence. Confirmed missing companion is empty, missing base or unconfirmed/dangling/invalid routes are unknown. Raw text/YAML/bytes are released before each file yield, and cancellation stops later issuance while preserving completed findings. Dependencies/dev_dependencies additionally accept exact bare `required` lists; empty lists add no work. Nonempty lists select their main section without imports, retain first duplicate pointers and reject any required name denied/excluded by that section before Plan publication. Bindings accept optional `owner` referencing an existing module, never a subsystem. Infer only scope-aware Plan.owner(root/pubspec.yaml); exclude/scope cannot reveal hidden owns. A positive lexical contradiction rejects at owner; active required needs an explicit/inferred role, while legacy name-only bindings may remain unresolved. Only successful main mapping decode plus completed section enumeration prove required absence: emit PACKAGE_DEPENDENCY_REQUIRED_MISSING at the first original element with actual main path/project/null range. Another root/section/override cannot satisfy it. Fully enumerated numeric/invalid keys retain unknowns alongside valid missing/present Pub-name proof. Missing/failed/unfinished/cancelled scans stay unknown and never imply absence. Overrides reject required. Registration-only bindings are valid. Optional central declarations map qualified package selectors to exact registered binding references with resolved static roles; a nonempty map selects all three raw sections and the companion at every registered root. Empty allowed lists forbid the slot throughout that registry. Placement precedes section name rules and emits PACKAGE_DEPENDENCY_WRONG_ROOT at the central entry; required absence remains independent. Normalized aliases retain logical binding identity; unregistered manifests stay outside the claim. Static validation rejects impossible required placement before publication. For required or central allowed bindings, admit actual canonical MAIN identity without escape or portable/Unicode rewriting before role evaluation. Lexical owned L requires canonical owned L; lexical known nonowned plus explicit A admits canonical A or known nonowned, while another owner is ambiguous. Eligible suppliers assigning different roles to one physical MAIN make dependent evidence unknown and project coverage partial before projection, preserving independent findings. Legacy name-only bindings demand no new physical role proof; manifest roles never grant source/target privileges or change exclusive external use owners. Only the complete native source:path constraint described below is supported. Other source/profile constraints remain unsupported. Upgrade the CLI before opting in; older binaries reject the new section. No package installation, project execution, recursive discovery or SDK-free completion is implied.
- Each selected native section also accepts closed bare-slot source:path constraints with nonempty exact registered root refs and an exact portable package-relative entrypoint. Source/target refs need resolved static module roles before the immutable Plan is published. Only actual constrained occurrences demand native proof: exact Pub path/version-only source form; original native directory/root equality inside the repository; strict matching target package name; regular contained portable entry; target scope and binding role; shared owner-ID direct/layer/exact-public access. Preserve original path text and observe every actual/permitted route before project-local name reuse. Known stable data-invalid/absent/nonregular/InvalidIntermediate targets violate the corresponding source/root/name/entry stage; operational or unstable evidence stays unknown. Placement and name denials precede dependent detail uncertainty. All actual matched alias roles participate after raw conflicts, with no source-manifest access privilege. These declaration constraints remain independent of module package target-file rules; no solver, dependency execution or automatic discovery is added.
- Same-owner dependencies are allowed. Cross-owner file dependencies require a direct `allows` edge, the local layer gate, and the exact resolved target in the target owner's `public`. The gate compares only immediate branches at the lowest common ancestor: first-to-later, equal and skipped ranks pass; implicit-root or unlayered LCA adds no restriction. Permissions are directed and nontransitive. Declared allows cycles warn; permissions need not form a DAG. `contracts` references explain intent; missing local documents warn and network URLs are never fetched automatically.
- Declared allows use their normalized raw graph, including grants denied by layers and excluding normalized-away self-allows. Each cyclic component emits one `POLICY_CYCLE` warning with a real simple closed directed chain, starting at its least module ID in repository text order. Choose its least internal successor, then a shortest forward return path with the least preceding-level predecessor on ties. The primary pointer is that first module's original `/nodes/i/allows`; the message lists every transition's original allows-list pointer and target. These warnings preserve Plan validity, direct access decisions and policy-only command status, without source or SDK acquisition.
- Exact parser restrictions, path semantics, public diagnostic precedence and policy pointers are defined by [decision.md](../../contracts/json/decision.md) and [compatibility](../../contracts/compatibility/decisions.md).

Experimental current-source version 2 policies accept optional ordered
`examples`: closed `{from, to, expect, reason?}` rows. The exclusive closed targets
are `{path}` and `{dependency, specifier?, target_file?}`. Named keys use the bound
format vocabulary, literals are exact decoded nonempty strings, and target files
normalize within their packageUri, SDK-root or embedder-library namespace. Exact portable files
normalize through the shared lexical grammar without existence checks. Expect
`allowed` or `denied`; only denied may pin a nonempty exact principal reason.
Validate and common check evaluate every row once after base admission and before
contract/source/adapter acquisition. Unknown endpoint ownership is unevaluable,
including excluded, outside-scope and unowned paths. Known verdict/reason mismatch
and unevaluable rows reject as `invalid_policy`/2 with original `/examples/i`,
expected/actual evidence and available governing policy pointer. Passing rows
create no source facts. All load routes reject malformed shape at the original
field, but owner/node/subsystem/allows/export skip assertion comparison. Omission
and `[]` add no row work. Upgrade before adding the key: older loaders reject it.
Named rows use the same foreign-owner/name/file/literal precedence as actual uses,
without resolution or provenance proof. Missing reached facets are unevaluable;
a known independent denial still satisfies bare denied, while unknown priority
makes any reason pin unevaluable. Default actual-use behavior remains unchanged.
Exact semantics are owned by the [examples contract](../../contracts/json/decision.md#policy-examples).

## CLI and results

`archway` exposes `validate`, `owner`, `node`, `subsystem`, `allows`, `check`, `init`, and Mermaid `export`. `--root` selects one existing root without parent search. Read commands accept `--policy`; init rejects it before writes. All other path arguments are root-relative.

- `validate`: policy shape and semantics, including enabled policy examples, without requiring planned source files.
- `owner PATH`: owned, excluded, outside_scope or unowned for an existing or future path, without stat.
- `subsystem`: complete ID-sorted catalogue of all declared subsystems, including empty subsystems, with id/responsibility/nullable parent_id and total. An empty subsystem list produces an empty catalogue. the implicit root is not a record. `subsystem ID` returns id/responsibility/nullable parent_id, outermost-to-parent ancestor_ids, ID-sorted immediate children with id/kind/responsibility (kind module or subsystem), and layers: null if absent, otherwise declared ordered groups with ID-sorted members. No recursive expansion. Unknown or module-kind IDs return UNKNOWN_SUBSYSTEM_ID/error2/null payload. Only global root and read-policy options are accepted; extra operands, path and pagination flags are usage errors before policy acquisition. No source, resolver or SDK acquisition.
- `node`: complete catalogue sorted by id. Only explicit limit/offset paginates; total, omitted and policy hash remain visible. `node ID` or `node --path PATH` returns complete direct context, including responsibility, owns, public, contracts, nullable parent_id, outermost-to-parent ancestor_ids, raw outgoing allows and incoming allowed_dependents, without recursive expansion or source code.
- `allows FROM_ID TO_ID`: module permission only, including a sealed target. `allows --paths FROM TO`: exact-file ownership plus direct permission/layer/public predicate, without resolver or stat. Both are policy-only and distinguish allowed, denied and undetermined; path-mode directory operands are usage errors.
- `check`: freshly loads the policy, evaluates enabled policy examples before acquisition, determines the authoritative source corpus, observes real compiler evidence, applies the same Plan predicate, rechecks inputs, and emits the complete report.
- `--help` and `--version`: standalone text modes. Operational results default to one complete UTF-8 JSON document plus LF, with no streaming or hidden truncation. Only `validate` and `check` accept explicit `--format text` (also `--format=text`) for human-readable operational results on stdout. Text includes status, available selected policy, validate counts or check coverage/count summary, and all envelope and applicable check-channel diagnostics with severity, code, message and original path/pointer/range. Policy pointers are attributed to the selected YAML. Text shares the completed outcome and exit mapping with JSON; usage errors remain JSON. Mermaid export retains its separate transport. Logs never enter result stdout.
- The envelope identifies `tool_versions.archway`, independent schema version, selected root/policy, exact raw policy-byte hash, status, exit code, diagnostics and typed payload. Nullable fields are present; arrays are never omitted. Recovery hints are literal text, never executed.
- Exit codes are 0 for successful/allowed/full-clean results, 1 for denied/unmatched or complete violations, 2 for invalid policy, tool error or incomplete analysis, and 64 for usage error. Incompleteness takes precedence while preserving independently known violations. Warnings alone do not change the exit code.

Exact grammar, envelopes and command-specific status/exit combinations are in [the public machine contract](../../contracts/json/decision.md) and its schemas. The summary above does not replace command-specific distinctions.

## Complete bounded inspection

- Independently enumerate scope minus literal and confirmed directory exclusions, including generated `.dart` source, with the cancelled known-subset qualification owned by [assignment Stage A](../../contracts/assignment/design.md#algorithm-and-evidence). A confirmed ordinary prune withholds source coverage for full-domain assertions and required current-corpus membership. Native required-file probes keep their separate demand. Compiler exclude and gitignore do not shrink the corpus. Directory scopes ignore non-Dart tooling/data. Explicit non-Dart file scopes get UNSUPPORTED_SCOPE_FILE warnings only for unsupported physical classifications actually reached or returned under that authority.
- Every file needs exactly one confirmed project/context candidate after all relevant discovery. Zero, multiple or unfinished discovery is incomplete, with explicit candidates/descriptors. Ownership does not assign compiler context. An empty plan does not hide a nonempty or unreadable corpus; cancelled empty-plan reports retain only known files and their applicable diagnostics under the [check payload contract](../../contracts/json/decision.md#typed-command-payloads), without implying exhaustive coverage.
- Resolution facts distinguish proven local, external, builtin and unresolved targets. Package provenance, not location, specifier spelling, broad ownership or analyzer context membership, determines classification. Installed third-party code can be external inside the root; repository/workspace/path code remains local outside it. Uncertain provenance is incomplete.
- Check local excluded/outside/unowned target violations first, even with an unowned source. Then apply same-owner, direct allows, local layers, exact public in that order. Layer denial uses LAYER_DEPENDENCY_NOT_ALLOWED at the original LCA layers field; missing grants take precedence, and raw declared cycles still warn without an extra layer-conflict warning. One edge never gets both graph-denial and public-denial diagnostics. Facades do not transitively expose private files; every re-export edge is checked separately.
- Confirmed code cycles between distinct owned modules always produce one `MODULE_DEPENDENCY_CYCLE` error per cyclic component. The [qualified Stage F projection](../../contracts/assignment/design.md#qualified-module-dependency-projection) admits only surviving local import/export/forward-part facts, across projects and conditional branches, including `type_only` and denied access. Reverse `part_of` still receives its independent access check and cannot manufacture a cycle. Each finding shows a deterministic real closed chain with JSON-quoted original source paths and complete per-edge spans; the first edge supplies its structured anchor and the policy pointer is null. Existing facts/access findings remain, and incompleteness takes precedence while retaining proved cycles. Declared permissions alone remain advisory.
- Proved ordinary SDK libraries use the successful selected mapping's raw library key before the first slash for the same module allow/deny predicate. Supported suffix URIs keep their full public identity; missing or mismatched mapping/canonical evidence stays unknown. No SDK catalogue or specifier spelling grants proof. Flutter SDK packages use their proved selected package names; embedder libraries retain the full successful lookup key after canonical-target and containment proof. The same module rules consume these keys, including a closed allow rejecting admitted keys outside selector grammar.
- Dart uses analyzer contexts, prepared package configuration, imports, exports, supported conditional URI branches, parts and proven part-of links. Dart library membership does not require common ownership. Unsupported/failed interpretation remains incomplete.
- Included source symlinks/junctions are not traversed. Resolver package aliases retain canonical targets and provenance. Physical identity, case/NFC ambiguity and containment are verified independently of policy-only lexical rules.
- Reports retain policy validity, analysis completeness, violations, unknowns, warnings, tool errors, coverage, reliable facts and input identity separately. Positive reads, absent probes, directory inventories and aliases must reach final independent revalidation. `atomic_snapshot` is always false. Cross-project observation conflict invalidates affected facts/discovery and remains incomplete even if the final bytes match one observation.
- After Plan admission, project diagnostics retain their original unknown/tool-error channel, supplied severity, known source and policy pointer, actual project identity and every literal recovery hint. Hints are display-only and remain attached to their own diagnostic in explicit check text as well as default JSON2. Project-only faults have no source anchor; external or nonportable resources use safe distinguishable display identities and available coordinates with null path/range. Diagnostic publication must exclude credentials, raw source bodies and environment dumps without changing verdicts, retained findings, recovery boundaries or other commands.
- After a valid Plan, explicit check text shows status and known file/analyzed/edge progress, operational tool errors and independent actionable unknowns before failed-assignment consequences, followed by confirmed violations and warnings. Inspection groups only mandatory file-level `ANALYSIS_CONTEXT_DISCOVERY_FAILED` / `Source assignment is failed.` rows with null project/range and an actual final failed coverage row. All non-path fields, including pointer, severity and the exact hint sequence, and the final sorted unresolved-project sets must agree. Repeated rows display their common fields once, count and every ordered path; singletons remain exact. Independent project, pruning, repeated-context, source and policy findings remain separately visible with their channels and all original attribution. JSON retains every original flat row and its order. The global failed-assignment count counts each known final failed path once; project totals count it once per listed unresolved project. These totals describe known assignment uncertainty, never an exhaustive unknown corpus or a claim that each cause prevented extraction. The temporary text view adds no input work, retained cache or verdict calculation.
- Version 2 accepts the optional root Boolean `intra_module_file_cycles`; omission and false disable it, true enables it, and any other value (including null) fails at `/intra_module_file_cycles` before adapter admission. Upgrade older executables before using this key. Enabled checks also report one `INTRA_MODULE_FILE_CYCLE` error per cyclic component of distinct canonical files within the same known owner. Use the same qualified forward facts and deterministic witness/ranking as module cycles; same-file, reverse membership and cross-owner relations do not form file edges. JSON-quote every file vertex and edge-source path, retain complete spans and the first-edge anchor, and use pointer `/intra_module_file_cycles`. The file graph is allocated only while enabled and is released before independent replay. Mandatory module checks, access decisions, policy version 2 and JSON2 remain unchanged.
- Optional version 2 `forbidden_reachability` maps policy identifiers to closed rules with nonempty `from` and `to` OR lists of one-field `module`, `subsystem` or `path` selectors. Omission and `{}` disable it. Structural references require a declared identity of the requested kind; modules use scope-aware ownership and subsystems include all descendant modules through the existing forest. Path selection independently matches canonical repository files, including unowned, excluded and outside-scope vertices supported by confirmed facts. Plain paths retain exact/directory-prefix semantics. Globs normalize separators and NFC, remain case sensitive, and use nonempty portable components: `*` stays within a component and a whole `**` consumes zero or more components. Dot/parent components, trailing separators, other wildcards and adjacent stars outside a whole `**` are invalid. Plan compiles patterns once, with O(P × L) comparison and no filesystem expansion. Invalid shapes, paths and typed references fail at their original pointers before acquisition; only `to` additionally accepts `dependency` with an exact key admitted by the bound project format (Dart `package:<name>` or `dart:<name>`). Named source selectors remain invalid. Existing literal fields and exact exception paths retain their grammar. Published Plan generations retain immutable selections after policy bytes change. Policy-only queries acquire no source or SDK.
- Each named rule optionally accepts a closed `ignore_edges` list of `{from: <exact repository file>, to: {path: <exact repository file>}}` entries. Normalize directed pairs as files and keep the first original pointer for equivalent duplicates. Each exception masks only its exact pair in its own rule, preserving other paths and rules. Check presence against all qualified pairs independently of traversal, including disconnected pairs. Only absent pairs on finally complete checks produce `REACHABILITY_EXCEPTION_UNUSED` warnings. Actual late input changes, recheck errors or delivered cancellation suppress these warnings while retaining known positive proof; even an empty incomplete search returns incomplete/2. A complete warning-only check remains ok/0. A named `to` instead contains exactly `{dependency: <proved key>, uri: <full absolute URI>}`. Preserve the URI string exactly, without normalization or spelling rewrite; local and named pair identities are disjoint. Invalid keys, URI strings or extra fields fail at their original pointers. Wildcard exception syntax is invalid.
- A named ban reports one `REACHABILITY_FORBIDDEN` error for a shortest positive confirmed file chain, even when every direct access is allowed. Distinct files within one module never imply connectivity. Qualified forward imports, exports, conditional arms, type-only and denied facts participate across projects; reverse membership and unresolved operands do not. Canonical unowned files and repository targets outside the acquired corpus remain eligible path vertices; only acquired facts supply outgoing edges. Selectors can overlap, but zero-length paths never violate a rule; real self edges and returns do. Proved named dependencies participate only as terminal targets, using the adapter-issued dependency key and full identity URI independently of the quoted specifier, direct external permission or optional entry-file evidence. Package-looking local and unresolved facts cannot create a named target, and no outgoing edges follow a named endpoint. Equal shortest paths compare the entire vertex sequence from target to source: local before named, local paths in repository text order, then named dependency key and full URI in that same order. Ranked original evidence preserves every step's full range, project and context, with the rule pointer and first edge as the structured anchor. Known findings survive incomplete results; complete violations retain negative/1 and incomplete results incomplete/2. Package-manager traversal remains outside this feature. The [machine contract](../../contracts/json/decision.md#named-local-reachability) owns exact shape and proof grammar; later forms require an enforcing executable upgrade.
- Failed external Dart selection distinguishes an absent SDK (`DART_SDK_NOT_FOUND`), a rejected stable/prerelease/build version (`DART_SDK_VERSION_UNSUPPORTED`) and invalid, missing or contradictory selected metadata (`DART_SDK_METADATA_INVALID`). Causes identify safe known versions, applicable capability bounds and actual resources, with external Dart or selected Flutter repair before check. SDK version remains null until the original preparation is complete. Typed operational causes retain one compatible family summary per project and stage in tool errors; distinct independently delivered unclassified events retain their safe detail and stage. Each newly recorded provider listing event is delivered independently in original delta order before existing exact whole-value normalization within its channel. Generic-only stages have no synthetic summary. Final diagnostic arrays retain their existing sorted order. Preparation success, failure and original input observations are reused only within one invocation, attributed separately to each actual supplier, without another launch or preparation.
- Missing analyzer-selected package configuration is `DART_PACKAGE_CONFIG_MISSING`; a rejected selected document, language or context/manifest mapping is `DART_PACKAGE_CONFIG_INVALID`, alongside one compatible context-admission summary. Attribute the actual selected workspace map, never a guessed child-local path. With no selection, describe the expected package/workspace preparation location without inventing an unknown workspace root. Preserve proven decoded-text coordinates and advise preparation outside check. A native constructor failure before any contexts return retains its actual safe resource/cause as a family-coded event; no selected-map identity or sibling from that unreturned collection is implied. Independently admitted contexts from returned collections and other projects retain their evidence and findings.
- Invalid Dart analysis options publish `DART_OPTIONS_INVALID` for each independent returned native blocker, or the failed YAML shape/plugin/experiment guard, beside one compatible project/stage summary. Preserve the native code, safe reason and exact one-based UTF-16 end-exclusive range when established, including EOF. Actual observed include calls and reads establish one shortest proven chain for each distinct original include anchor and cause, with native-order ties and visible original coordinates for repeated anchors. Use the proven leaf's own typed range; otherwise retain the genuine parent anchor and only known links. `DART_INCLUDE_CYCLE` shows the closing edge, `DART_INCLUDE_UNRESOLVED` requires a null resolution, and `DART_INCLUDE_NOT_FOUND` requires confirmed target absence. Read refusals retain their actual operation, known target separately from the parent anchor, safe available reason and external repair advice; unavailable OS details are never inferred. Capture releases every entry's text and native references on success or failure, and nested capture cannot alter outer state. Reporting-only warnings remain nonblocking; diagnostics add no native read, URI resolution, admission or project action, and accepted context identity remains unchanged.
- SDK version preflight failures identify their actual operation and first cause. Deadline/output causes report the configured bound with units and stream or combined scope, alongside the compatible project-stage summary. Preserve the five-second/65536-byte combined production budgets, exact-bound success, zero-exit plus stdin and both output completion checks, and independent two-second cleanup. Unconfirmed termination retains its own diagnostic and blocks later launches; a late child receives best-effort disposal. Controlled process faults and actual native exits establish separate evidence, without a universal cleanup claim.
- Missing/failing runtime affects its project; independent evidence from other projects survives. No project code, loader, plugin, lifecycle script, build, SDK download, dependency install or network access is executed by Archway.

## Safe initialization and export

Init defaults to Dart and accepts optional --template dart; other templates are usage errors. It creates exactly `architecture.yaml` and `ARCHITECTURE.md`. The Dart template creates a version 2 policy with empty arrays, including `subsystems: []`. Dry-run reports complete contents without writes but still reports conflicts. Both targets are checked and created exclusively. After a write failure, init leaves created paths in place and reports residual files for manual recovery. Crash-atomic two-file writes are not promised. Existing policy/guide recovery requires an explicit user decision; no force, merge or overwrite behavior exists. Init conservatively refuses ASCII-case variants of either fixed output name on every OS before any write, including files, directories and dangling links. This narrow init rule does not change general policy/corpus case identity. Dry-run performs no writes. A legacy ARCHITECTURE_AGENT.md is left untouched; it is not migrated or treated as an output alias. The schema_version 2 init filename enum contains architecture.yaml and ARCHITECTURE.md.

The guide covers selecting/recovering the root/policy, agreeing a plan before code, querying exact context, checking each proposed file dependency, running full check and application tests, and separately approving policy changes. It never weakens policy automatically. The quickstart offers a manual AGENTS.md pointer; init does not change AGENTS.md, CI or editor settings.

Mermaid export renders every declared flat module and only direct declared permissions, with declared-policy labeling and the policy hash. Every export labels declared allows before layer restrictions. It does not render observed use, nested structure or symbol edges. Escape all user text and use deterministic safe identifiers. Successful stdout export is Mermaid plus LF; file export leaves stdout empty and requires explicit overwrite for an existing target. Diagnostics, if any, are exactly one JSON object plus LF on stderr. Error stdout is empty, subject to process/stream-failure limits. No renderer or browser is required.

## Delivery

The root package is installed with the standard Dart SDK Git descriptor command
in [package delivery](../../contracts/compatibility/delivery.md). The package manifest
owns CLI execution constraints. Analysis admits verified stable SDK versions
whose language fits the selected SDK and pinned analyzer 14.7.0's own capability;
prepared-package and file languages share that bound, and per-file overrides
cannot exceed their package language. Capability admission is not certification
of future SDKs or unexecuted platforms. Prepared Flutter compatibility is retained
without a Flutter dependency or new certification claim.

The executable package and test infrastructure use Dart without custom C/FFI
bridges, bundled libraries or build hooks. Dart's filesystem APIs supply entry
types, link target text and canonical paths. Checks assume an ordinary working
copy: type checks, exclusive creation and subsequent opening are separate
operations, with no guarantee against concurrent path replacement or exact raw
OS link-byte interpretation. Tool-version metadata follows the public machine contract above. TS project declarations are unsupported.
Current unreleased sources require manual tag-free syntax conversion for
tag-bearing YAML under the
[parser rules](../../contracts/json/decision.md#policy-shape-and-parser-rules);
the immutable published release is unchanged. All ordinary,
early/error/init and export diagnostic JSON envelopes use schema_version 2,
independently of policy and package release versions. Both allows modes require
nullable rule_pointer. Root modules have null parent_id and empty
ancestor_ids. Strict JSON consumers must update version handling and required-field
validation before upgrading the CLI or retain the previous pinned release.
Target-platform and installation acceptance remain measured
separately from implementation.
