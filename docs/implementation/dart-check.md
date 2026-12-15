# Dart inspection

Use this guide for analyzer integration, prepared pub origins, and Flutter fixtures.
Product behavior remains governed by the [requirements](../spec/requirements.md) and
[contracts](../../contracts/README.md). Inspection reads prepared projects; dependency
resolution, generators, plugins, builds and Git execution belong to preparation.

## Compiler and ownership

The package manifest owns CLI execution compatibility. Analysis uses pinned
analyzer 14.7.0, package_config 2.2.0 and pub_semver 2.2.1. Stable SDK metadata
is parsed as a three-component numeric version without prerelease/build suffixes.
SDK, prepared-package and file language admission share the selected SDK bound
and the analyzer dependency's numeric `ExperimentStatus.currentVersion` ceiling;
no SDK patch list or copied maximum defines support. The analyzer ceiling may
name a language under development: it bounds admission, without certifying a
future SDK or an unexecuted platform. Check selects an external SDK once, verifies metadata and the
executable version, and reads SDK libraries. Project-local runtimes and aliases
to them are rejected. Each project that actually reaches collection creation under
[assignment Stage B](../../contracts/assignment/design.md#algorithm-and-evidence)
owns one original analyzer collection; only genuinely returned original contexts
supply membership and options. A project stopped before preparation has no
collection or fabricated context. The pinned DriverBasedAnalysisContext,
optionsFileMap, AnalysisOptionsParseSession and FileState routes are intentional
version-specific implementation APIs. Unsupported package/file language versions
and experimental flags remain incomplete; stable Dart 2 overrides are limited to
2.12–2.19. Independent policy violations survive unsupported interpretation.

SDK preparation retains typed selection, compatibility and metadata refusals
before generic formatting. `DART_SDK_NOT_FOUND`,
`DART_SDK_VERSION_UNSUPPORTED` and `DART_SDK_METADATA_INVALID` accompany one
project/stage `DART_SDK_UNAVAILABLE` summary. Known versions and displayed bounds
come from the same compatibility authority as admission; no copied maximum or
extra probe is allowed. Physical/text decoding refusals name the actual attempted
metadata resource safely, while unexpected provider exceptions remain generic.
The selected embedded layout permits Flutter repair guidance even when later
cache reads fail. Missing embedded binaries do not by themselves prove Flutter:
the existing fallback and actual observed metadata remain authoritative. Check
never runs a Flutter wrapper or prepares its cache, and publishes the SDK version
only after all original metadata/library/Flutter checks complete.

The invocation-local preparation cache stores its success or failure and captures
only preparation-owned original observations before journal deduplication. Warm
project suppliers reuse that outcome and replay the original identities under
their own project attribution, without repeated preflight. The next independent
invocation prepares again; failed or successful outcomes never cross invocations.
Project-local operational publication retains distinct specifics and safe generic
peers for each independently delivered event, with one family summary per stage
only when typed causes exist. This does not alter context admission, listing work or the final exact-value normalization.
Each actual provider `getChildren` catch retains one detached listing event with
its attempted directory display identity, operation and safe available detail.
Admission publishes each newly recorded event in original delta order, including
failures swallowed by the native compiler. During extraction, the adapter captures
provider failures from first cell access in a cell-local sink and appends them to
project listing history at ordered publication. The
[architecture](../spec/architecture.md) owns the context window limit and lifetime.
Clean namespace-only and empty units may overlap, with each operand scheduling its
ordinary resolver acquisition independently; facts and diagnostics publish in
admission and directive order after settlement. Actual input observations remain
immediate in the project journal. Parse gaps, language refusals, parts, context
observers and I/O overrides drain predecessors and retain serial semantics with
original context observer arguments. Canonical directory and eligible missing-manifest requests may join
while queued, under the exact spelling, provenance-owner and context rules owned
by the architecture. Membership closes before provider entry, and every waiter
receives that full operation's endpoint or attributed failure. Reentrant and later
requests acquire independently; configured libraries still receive separate
physical admission. Every missing-manifest caller first checks its own native
terminal and literal parent-dot eligibility. The sealed existence operation then
records complete fresh absence proof; qualification alone cannot promote an
enclosing owner. Source and target provenance stay separate, and each successful
lookup retains a fresh YAML content read within its original classification scope.
Delivered
cancellation closes new cell admission and optional operand dispatch, while issued
cells and an active part transaction settle before retirement and independent
recheck. Queued physical work cancelled before dispatch performs no native read;
started work settles, and resumed proofs check stop before further optional native
operations. Fully acquired outcomes may finish pure reduction and publication. Window publication releases compiler and buffered references and yields
between windows.
The original input ledger remains independent; a listing failure is not an
input observation. Operational events remain project-only `DART_ANALYSIS_FAILED`
tool errors with stage-specific recovery, without invented source coordinates.
A normal defensive non-parsed result remains a failed file unknown. The pinned
analyzer returns that result only for a nonabsolute path; valid admitted paths
cannot naturally reach it. Temporary captured-result verification must identify
that boundary limit separately from real valid-input acquisition.

Each diagnostic already returned with a parsed unit produces one file-level
`DART_PARSE_ERROR` retaining its native diagnostic code. Coordinates use that
same unit's line map only when native source identity and bounded offset/length
prove the source range, including valid zero-width ranges. Source tokens and
native message bodies are not displayed, and no source is reread or reparsed.
Language refusals retain the parsed effective, override and package versions and
the compatibility owner's actual SDK/analyzer envelope without changing admission
predicates. Returned native collections are disposed once and their context and
collection references detach in `finally`; close-only errors leave source
assignment and attempted coverage intact, including zero-positive projects.
Repeated descriptor/membership and terminal evidence disagreements retain their
original per-ID messages and cardinalities, with recovery attached at the stage
that established the disagreement.

Package configuration diagnostics use only the map selected by
`contextRoot.packagesFile` in a genuinely returned native context. Missing
selection emits `DART_PACKAGE_CONFIG_MISSING`; JSON, document-version, language
or context/manifest mapping rejection emits `DART_PACKAGE_CONFIG_INVALID`, beside
one compatible `DART_ANALYSIS_FAILED` context-admission summary. The selected
map may belong to an enclosing pub workspace. A declared child package root
never substitutes its plausible local config path for that actual selection.
If no map was selected, name the actual context and describe the expected
package/workspace preparation location explicitly as expected; when the
workspace root is unknown, do not invent its path or a source span. Recovery
prepares dependencies outside check.

Parsing diagnostics reuse the selected text already read by the admission
operation. Only an offset known to refer to that decoded string supplies
one-based UTF-16, end-exclusive coordinates; structural and mapping predicates
without source offsets retain null ranges. No explanation rereads, resolves or
retries native admission. Invalid UTF-8 can instead abort the pinned collection
constructor before it returns any context or selected-map fact. Preserve that
constructor failure as a family-coded event with the actual attempted input
identity, known UTF-8 cause and external repair, without turning a byte offset
into a source span or a basename into proof of package-map selection. A failed
constructor has no returned collection or recoverable sibling context; other
projects and independently admitted siblings within returned collections retain
their original evidence under the assignment contract.

A direct analyzer exclude glob can omit a file from native enumeration without
preventing extraction in its original context. Admission requires a confirmed
directory route and agreement on the exact regular child between the committed
physical inventory and the native listing. This reuses the current directory
walk and ledger. Simple nonmembership proves no exclusion. For a strict-child
directory actually pruned by the existing route predicate, retain its first
matching native `LocatedGlob` without another match. Only successful existing
options replay can associate that exact anchor and normalized spelling with
`analysisOptions.excludePatterns2`; analyzer 14.7.0 anchors patterns to the
including options file's parent, uses POSIX split/join, and also emits the
terminal `/**` pattern's directory form. The declaring file may therefore be a
shared included document rather than the including file or context root.
One unique effective authored pattern/declaration pair permits its authored
pattern and declaring file in the gap message. Multiple origins or normalized
spellings retain the actual effective native pattern and omit the declaring
file. No local YAML guess, new read, parse, resolution or match supplies this
explanation. Directory, pattern and nullable proven source detach before native
state is released; only complete context atoms publish them. Failed or recovered
routes retain no exclusion accusation. An independently admitted overlapping
included root can remove the gap only through its actual positive membership.
Coverage retains the affected source and the precisely skipped directory;
ordinary direct-file exclusion recovery keeps dependency and part evidence.

Assignment diagnostics consume the frozen candidate pairs after the existing
conflict downgrade. Completed discovery with no candidate explains that actual
inventory and points to declared roots and prepared project prerequisites;
competing assignments enumerate every project/context pair in deterministic
order, even when descriptors coincide across projects. Failed assignment keeps
its mandatory original message and null project/range. Relevant admission-stage
summaries identify their role at production and report each project's distinct
failed assignments after final qualification, including zero. Each listed
unresolved project counts a path once; overlapping projects do not multiply the
global count derived on demand from finalized unique file coverage. Extraction,
close and late replay failures retain their independent reasons and never gain
an admission-impact claim or change an already known assignment.

Import/export branches retain their direct physical compiler targets. Parts use
the same directed Plan predicate. URI parts need a parsed library container and
reciprocal include in every declared context; conflicting mappings cannot pick the
first owner. Named parts need a unique compatible owner found by inventorying
analyzed files, proved file exclusions and selected package libraries, then following reachable directives
to a fixed point. Discovery does not scan arbitrary disk. During construction of
one index for one project collection, unique context-path candidates and elapsed work use the sole bounds in [DartParts](../../lib/src/inspection/dart_parts.dart); this guide does not define separate numerical limits. Repeated paths in one context are free and the allowance is cumulative across contexts. Admission covers analyzed and selected-package inventory, direct seed loading, pending and directive targets, and final owner extraction. Elapsed checks run at those boundaries and after synchronous operations; an operation already in progress is not interrupted. Analyzer-internal transitive work and filesystem operations are opaque to these limits. Upstream project inventory and later resolved-library queries are outside construction. Gaps and exhaustion remain incomplete while independent facts survive.

Part membership failures keep `DART_PART_OWNER_UNPROVEN` in unknowns on each
original directive. Detached ownership results distinguish complete zero-owner
and competing-owner discovery from incomplete inventory, parse or reciprocal
proof, rejected own-project admission and observed resource refusal. The named
index retains one first safe relevant gap, with actual typed budget exhaustion
preferred. Its legacy exhaustion display derives from that same cause. Fresh
provider listing failures use their captured event, operation and directory;
no message parsing or retry infers absence. Each cause supplies its own repair
hint. URI proof reports the actual existing parse/kind/reciprocity boundary in
its original order, independently of forward target classification. No new
native work, compiler call, scope scan or second ownership state is introduced.

Selected declaration diagnostics reduce native read/decode/YAML and section
refusals inside the existing synchronous file transaction. The YAML owner exposes
only coordinates from the original exception or already parsed value node;
no extra native acquisition, decode or parse supplies explanation. Each issue
retains its actual main/companion, selected section, project and original pointer,
with safe operation/reason and repair. Demand details carry detached safe resource
and refusal evidence; canonical/content name reuse cannot leak a first caller's
alias. Target coordinates, when distinct from the principal source occurrence,
appear only in display text. Assessment's one transient supplier table explains
competing canonical roles, incompatible physical owners and missing portable
facets to both independent source and surviving conditional demands. Existing
native failures suppress duplicate unavailable-canonical role messages; completed
peers and unfinished-scan absence rules are unchanged.

The [assignment owner](../../contracts/assignment/design.md#algorithm-and-evidence) defines the global admission barrier and compiler execution order. Descriptor, inventory and memberships are staged atomically for each actual context; rejected siblings cannot erase independent namespace facts. Both named and URI ownership require complete admission of the current project, never a reduced surviving context set. A separately proved forward part target remains usable when membership is unknown; a reverse part_of has no target without proved ownership. Execution follows canonical projects, original collection context ordinal and corpus paths, not context hash rank. A recorded provider failure predating first lazy named-index creation remains a fail-closed historic gap in that index. A later unrelated failure stays in the separate provider failure history without invalidating an already established index or fact; a fresh failed operand still cannot prove its own claim. Each newly recorded failure event is reported from its original admission or extraction delta, while actual input observations proceed through the raw ledger to ordered consolidation and independent recheck.

Actual options mappings and a fresh include-graph replay through the same
SourceFactory determine context identities. Invalid graphs have no context ID.
Archway admits standard lint configurations without registering or running lint
rules. The pinned parser's undefined-lint and unrecognized diagnostic-code
messages affect only diagnostic reporting. For an included-file warning,
admission requires an exact match to a typed diagnostic from the reported
source before treating it as nonblocking. The same entry-local parse session
reuses the loaded graph and reruns native validation only for observed reported
sources, at most once per source, with the unchanged SourceFactory identity.
This cached computation also classifies later returned warnings after an earlier
blocker; it performs no new read, URI resolution, context admission or project
operation. Never treat a reporting-only warning as a blocking cause.
When changing the analyzer pin, run the nested lint and invalid-exclude cases
in the [Dart context tests](../../test/dart_context_test.dart) to verify the
native diagnostic wrapping format. Collect every independent returned native
blocker before rejecting that entry, publishing `DART_OPTIONS_INVALID` beside
one compatible project/stage `DART_ANALYSIS_FAILED` summary. Use each returned
diagnostic's original source, offset and length with the entry's already indexed
text for one-based UTF-16, end-exclusive ranges, including zero-width EOF spans.
A wrapped diagnostic uses a proven leaf's own typed range when available;
otherwise it retains the original parent anchor and safely verified detail.
Each options entry captures actual `resolveUri` callers, raw URIs, per-caller
ordinals, original results or failures, and synchronous text-read outcomes. One
delegating factory wraps the context's current factory for the whole entry;
every actual call delegates exactly once and returns the original Source or
throws the original error. Capture starts before parsing, rejects nested capture
before changing outer state, and releases graph, text, errors, file handles,
cached results, parse session and delegate in `finally` on every exit.

The binding projects real YAML include nodes onto traced ordinals and selects
the branch with the original diagnostic's exact include span. Native-order
adjacency and visited breadth-first traversal select one shortest proven chain
per distinct original anchor and cause; equal-length paths retain native order.
For a nested cycle, the wrapped span identifies the repeated file's departing
include. Disjoint shortest prefix and cycle paths establish the shortest complete
route directly. If those paths overlap, iterative deepening considers complete
anchored routes in native order, stops at earlier repeated files and is bounded
by the number of observed callers. It uses no recursive call stack or additional
native operations.
Visible chain coordinates preserve repeated anchors even when their leaf ranges
coincide. `DART_INCLUDE_CYCLE` identifies the actual closing edge. Missing or
ambiguous evidence never establishes an edge or moves an offset to another file.
Native warning and cause classification keep their existing parse-result path.
Coordinate projection reuses YAML and line indexes from completed retained
results. A required observed source without such a result uses captured decoded
text. It receives at most one fallback YAML projection and one lazy line index
per entry. This also applies when the root parse succeeds. Coordinate projection
never invokes native parsing or acquires another input. It never retries an
incomplete native node. Binding state and fallback line indexes are released on
every exit.

`DART_INCLUDE_UNRESOLVED` requires an actual null resolver result.
`DART_INCLUDE_NOT_FOUND` requires a resolved target and the read owner's
`ConfirmedAbsentInput` proof. A non-null resolver result alone proves no disk
presence or absence. Other read refusals remain `DART_OPTIONS_INVALID` with the
actual `readAsStringSync` operation, known target identity, true parent span,
safe available reason and advice to check regularity, UTF-8 and readability or
permissions. The pinned physical provider discards `osError` when wrapping
filesystem failures; a chmod refusal can therefore retain only the actual
filesystem failure category, never an inferred errno or permission-denied claim.
Constructor failures before any context is returned keep their existing boundary.
These explanations add no provider read, resolution, admission or project action.
Invalid document/include shapes and unsupported
plugin or experimental options also block admission: retain positional YAML
nodes from the existing capability parse and attribute its actual failing value.
Diagnostics retain fixed safe reasons and external repair hints without source
bodies or credentials. These additions do not change warning admission, accepted
context descriptors or atomic context rejection.
Reads, absence, inventories and aliases join common independent revalidation.
Nonregular resources are rejected before synchronous byte reads; this prevents a
stable FIFO hang, not concurrent replacement. See [filesystem safety](filesystem-io.md).

## Prepared pub origins

The classifier joins the final physical target, selected package_config v2 and
SourceFactory mappings to target pubspec, effective workspace/override manifests
and lock evidence. The most specific library cannot borrow an enclosing self
identity. Self identity needs no ordinary dependency lock. Proven path/workspace
targets stay local outside root; proven hosted/Git targets remain external inside
broad ownership, including physical URI imports and aliases.

Declared paths, lock paths and workspace members retain their joined native
spelling until the shared trace, including alias/parent routes whose actual and
lexical endpoints differ. Folder proof uses the canonical path and directory kind
already acquired by the complete resource observation and alias transaction.
The provider's positive library existence receipt supplies that lookup's endpoint
before containment filtering, as defined by [architecture](../spec/architecture.md).
Every foreign library and inventory child is still validated. Existence refusals
keep Folder.exists attribution; receipt kind/identity refusals keep canonical-folder
attribution. Selected package roots and compiler/manifest agreements remain
independent. Target files likewise use their own completed ordinary recording
admission, including part, SDK and Flutter consumers and expected-target equality.
The original route remains available for independent final replay. Package-config
URI metadata keeps URI resolution semantics; spelling never overrides a
compiler-target or installed-instance disagreement.

Explicit direct workspace members are supported. Nested or wildcard membership,
nonstandard Git HEAD/ref/config-include layouts, and file/local Git remain
incomplete. Selected overrides replace ordinary constraints; otherwise relevant
root/member dependencies and dev_dependencies must allow the installed version.
Scalar and mapping-form constraints use the locked pub_semver implementation.
Missing or contradictory metadata cannot establish an external origin.

For an owned source, a proved external package or ordinary SDK library key is
checked by Plan against exact package ownership first, then its module's optional
exact allow/deny rules, qualified package-target restrictions and exact specifier restrictions. A foreign package owner is the principal denial at its
original mapping entry; the matching owner still obeys its own rules, without
subsystem inheritance. Local same-name packages remain local; unknown origins
never gain a key from assignment. Omitted
allow is open; present empty allow rejects proved names. Deny wins overlap at
its first original element; otherwise a closed miss points at the allow field. Direct exports, every supported
conditional arm and applicable part relations use the same decision. Physical
URI aliases keep the joined package name; local workspace/path dependencies and
unresolved targets keep their existing behavior. SOURCE_UNOWNED remains a
source-level finding. No declaration-name scan, dependency preparation or new
classifier read is performed by these rules. Name and literal rules add no acquisition; a present empty allow still restricts proved uses.
After decisive owner/name permission, entrypoints.specifiers compares the adapter's
already decoded exact string, without URI/dot/separator/NFC normalization. Exact
deny precedes closed allow and keeps the first original pointer. Actual compiler
package/physical aliases, conditional exports and decoded escape controls retain
one proved key while local/unresolved references never gain one from text.
Literal-only rules add no native reads, provenance capture, decoder or file work;
compiler input-ledger comparisons and finite semantic challenges prove different
boundaries from actual AOT and the standalone command probe. The standalone probe
alone does not establish SDK-managed installation or unexecuted platforms.
Explicit [selected declaration rules](../../contracts/json/decision.md#selected-package-declaration-rules)
independently inspect raw names in configured root/pubspec.yaml dependencies,
dev_dependencies and dependency_overrides with separate optional rules. Raw
override values, including null/scalars, never decide name permission. No
effective merge is performed. Active override rules also select only the raw
dependency_overrides section in optional pubspec_overrides.yaml; repeats,
replacement and null remain distinct actual-file occurrences. Confirmed terminal
absence makes the optional companion empty; missing base, dangling aliases and
unconfirmed/invalid routes stay unknown. Upgrade before opting into the new section. Dependencies/dev_dependencies also support exact required lists, and bindings
support optional module owners admitted statically with scope-aware Plan ownership.
Only completed main name enumeration proves missing required names; invalid numeric
keys retain their unknowns alongside known presence/absence. Failed, missing or
cancelled main scans stay unknown; another section/root/override never satisfies
required. Empty required lists add no acquisition. Native source:path/roots/entrypoint constraints are supported. Module package targets
use the already successful canonical packageUri library and selected file, including
Flutter SDK packages. Pub retains selected.lib only until final external proof;
Flutter reuses its proved package lib/target. Capture a short relative file only
for keys in the once-prepared immutable Plan entryFileKeys view, shared into
requests without copying. Nonempty target allow or deny requests capture; empty
allow alone needs none. No root/lib guess, URI parse, additional native read,
classifier rejoin or long namespace/target cache is added. Native spelling must
already equal portable normalized/NFC text: POSIX backslash and NFD requiring
rewrite make only the requested file unavailable, preserving base proof; literal
percent/hash and case remain. Real hosted/Git custom namespaces and public-to-
private symlinks exercise physical versus literal decisions and unchanged native
ledgers/rechecks. Genuine Flutter SDK-package cases exercise its separate producer.
After lexical/base conflict admission, all actual compatible proved peers agree
before wire dedup; unavailable/different positive files make needed targets unknown,
while absent/unresolved peers do not dissent. One policy pass precedes coverage.
Known target deny is principal; target unknown retains independent literal deny;
empty target allow uses agreed exact deny or its field without synthetic unknown.
Ordinary SDK file facets use the verified selected SDK root (`lib/io/io.dart`),
not the library dirname. They preserve the exact raw prefix before the first slash
and the full public URI. Flutter embedder facets use the selected canonical
embedder library (`ui/ui.dart`) after the existing full-key lookup, canonical
target equality and containment. Neither proof filters or truncates successful
keys. The warm Flutter SDK receives the shared generation capture view per call
without storing it; projection adds no read, mapping or cache. Ordinary SDK
mapping admission uses one shared regular-file canonical observation; other
origin and final independent recheck reads remain mandatory. Central declarations
select all three sections plus optional overrides companions at every registered
root, including registration-only bindings; an empty allowed list closes the slot
throughout that explicit registry. Allowed references need a resolved static role.
The same shared regular-file read yields compact canonical MAIN identity and its
already-admitted portable repository path, preserving identity through YAML faults
without another observation. After raw conflicts, Assessment reconciles actual
eligible physical role suppliers before coverage. Escape, unrepresentable paths,
lexical/canonical owner contradiction or same-MAIN differing roles yield dependent
unknowns while required/name/placement findings survive; legacy role-inactive rules
need no physical role proof. Manifest roles grant no target access and do not
change external source use owners.
Active declaration bindings and opt-in discovery profiles add work before SDK
preparation through the existing project provider; nested roots need no source or
compiler context. A profile demands strict MAIN/name facts for its actual
candidates and selected expected binding roots. Inspection groups these factual
roots per project; the existing reader joins them with selected declaration roles
once per logical root. Identity-only structural roots have no selected sections. Separately selected
`membership.declaration_presence` records with a nonempty `main_required` list
demand all three raw MAIN sections for their exact selected binding, before SDK
work and before evaluating actual owner presence, even when that later condition
is false. Empty lists add no section demand. One strict MAIN read/decode
and one enumeration per demanded section feed both original declaration roles
and selected factual roles. Original permission selection alone controls native
section rules, source-role obligations and optional overrides companions; raw
union work never activates them. Structural-only work grants no registration,
declaration permissions or compiler admission. The same strict MAIN decode publishes compact document/native-name
validity alongside existing collection facts. Compact original selection provenance
keeps structural-only roots out of declaration source-role obligations, even when
they reference an already registered binding; selected declaration roots retain
that provenance through document failure. Malformed YAML/nonmaps are known
structural document faults, while unreadable or conflicting MAINs cannot supply
name proof; legacy section unknowns remain independent. Optional pure Plan name
formats and forbidden names apply only within each selected profile namespace.

Exact required-file templates needing `package.name` union their selected
binding roots into that same structural native demand before SDK admission,
even when a later current-source condition is false. Required-only policies need
no discovery profile for this demand. The existing strict native MAIN fact owns
name validity and identity; a computed qualified-name projection adds neither
validation nor a second decoded name store. Common exact assessment consumes
that fact and the native owner's actual MAIN path, without filename/section
inference. Static required literals need no name read. Neither path rendering
nor kind-only required probes can select compiler contexts or expand source scope.

The conditional MAIN union accepts an actual occurrence in dependencies,
dev_dependencies or dependency_overrides. Only finished raw proof for all three
can establish absence. Native-invalid nonmap sections are known empty for raw
presence; failed/unfinished mapping acquisition remains unknown. The same primary
collection/name index supplies both predicates with separate completeness facets
and explicit MAIN/companion origin. A companion occurrence remains subject to
actual-owner attribution when independently acquired, but cannot satisfy MAIN
presence. Another root cannot satisfy it either. Completed facts survive SDK
failure; raw-only failed/cancelled work leaves dependent structural obligations
unavailable unless actual owner presence already proves them inapplicable. It
does not invent original native section issues. The requested logical MAIN path
remains available even when cancellation stops its read.

Native package identity pairs the actual canonical package directory with the
canonical MAIN from that read, independently of YAML validity. Acquire the native
directory once per requesting logical root; never infer it from canonical MAIN's
parent or compare file bytes/inodes. Equal bytes and hardlinked MAINs in distinct
canonical directories remain distinct. Compatible references share factual
identity without merging original binding permissions. Ordinary supported aliases
keep their actual root/MAIN/hop proof and every original replay, while no-follow
discovery link refusal retains its negative/unknown result. Source-root facts
preserve already-acquired canonical endpoint proof without a second tree walk.

Values and provenance overrides do not grant declaration permission. Whole-document failures
produce section-attributed unknowns without compiler listing history; completed
names survive runtime failure. The bounded synchronous reader releases YAML/text
before yielding for cancellation, and skipped active work stays unknown. The SDK
preparation cache retains only facts actually used during preparation, capturing
them before project-journal deduplication and replaying through that same owner
without reacquiring routes or aliases. Unrelated manifest observations keep their
original project suppliers. Existing ordered
conflict admission and final independent rechecks apply to every acquired route.
All active main-manifest sections share one strict decode; each selected file
completes a separate read/decode/admit transaction in binding order and drops
raw parse state before yielding. The companion is read once without an
exists-then-read probe, and faults preserve completed other-file findings. A malformed section or invalid entry
retains valid peers and other-section names; absent/null manifest sections are
empty, and unconfigured/inactive sections produce no section diagnostics.

Constrained occurrences add a second pre-SDK demand phase after all selected source
documents. The shared native transaction traces original raw routes first,
retaining the expanded native parent plus original literal terminal component
from that same walk. One analyzer-owned read uses this normalized read route,
preserving leaf-name device handling, type-before-open, attributed analyzer
exceptions and same-read bytes/canonical observation. It never lexically collapses
an untraced parent, repeats a parent walk, or retries failed content acquisition
for evidence; original native routes remain the ledger and final replay inputs. Observe actual/permitted roots and each demanded MAIN before compact
name reuse keyed by this project/canonical MAIN/content. Source name facts survive
unrelated section faults, not failed whole documents; stable invalid/unavailable
memo entries retain no YAML/errors/source text. Raw demands end after consumption,
memo ends with acquisition, and every route remains in final independent replay.
Only actual demand facts supply target-only registered MAIN role evidence. A definite
root match continues independent name/entry/scope proof through unavailable other
candidates, retaining that uncertainty only for needed role/access. References
never create another project's independent source obligations or promote its
failed/raw-conflicted coverage. All
matched aliases and eligible suppliers join the existing physical-role table after
raw conflicts. Target regularity/containment/portable identity precedes scope and
binding role, then Assessment asks the one owner-ID/file predicate for direct/
layer/exact-public access without fabricating a pubspec source. Typed stable target
data invalidity or confirmed absence/nonregularity violates; unexpected I/O/parser,
unconfirmed absence, cancellation and instability remain unknown. Earlier name/
placement/source denial does not retain unused dependent uncertainty. Actual raw-dot
baseline mutation tests, independent finite facts and AOT/probe framing retain their
separate acquisition, semantic and delivery evidence claims.

SDK/Flutter proof keys are transported without imposing a new name whitelist.
Ordinary `dart:<library>` selectors match the exact raw library prefix selected
before the first slash by the pinned SDK mapping, after mapped-file existence
and canonical-target equality. For example, real `dart:io/io.dart` and `dart:io`
targets share key `dart:io`, while their public URIs remain distinct. Missing or
mismatched mappings stay unknown; no URI spelling establishes provenance.

Directive diagnostics use the decoded AST operand and original full directive
span while compiler branch evidence is already available. Their visible index is
zero-based: primary 0, then conditional arms in authored order; a single part URI
uses 0. Safe display removes userinfo, query and fragment while retaining the
actual allowed scheme and path. Facts keep the original decoded specifier and
existing occurrence/qualification rules. Repeated same-span literals therefore
remain distinct diagnostics without another source read or occurrence cache.
The lack of a usable compiler target does not establish filesystem absence.
Native kind refusals carry the actual kind from their already completed
observation, preserving confirmed absence separately without another probe.
Provenance failures
retain the real input, exact available operation and safe typed reason, including
checked-input refusal before text reading, strict UTF-8/YAML errors and unexpected
origin-stage failure without a guessed file. SDK rejection detail survives only
when the original SDK/Flutter fallback remains unresolved.

The optional demanded entry path and its unavailable reason are projected once
from the verified namespace and endpoint in the Dart provenance layer. Neutral
transport keeps the base target and existing policy decision independent; the
existing external-dependency unknown explains nonportable names or actual
qualified repeated-file disagreement. No demand adds no projection or unknown,
and none of this diagnostic work adds native operations.

Tests prepare hosted/path/workspace fixtures with the real offline pub resolver.
The hosted cache must already contain the selected `collection` version and its
archive hash. The Git fixture selected
by ARCHWAY_PUB_GIT_FIXTURE contains genuine generated lock/config, a pinned checkout,
and an evidence directory with preparation commands/logs and artifact hashes.
Preparation disables hooks and analytics and runs pub get separately. Check reads
detached HEAD/origin and pub's bare-cache origin without invoking Git. SSH/git/scp
metadata derivatives test URL consistency, not additional fetched transports.
Hosted copies preserve symlinks. The source and AOT provenance controls that
copy the complete `collection` package into the inspected root replace its
development lint options with an empty mapping and preserve library bytes.

### Fixture provenance

- [Fixture pins](../../tool/ci/fixture_pins.dart) select the hosted collection
  version and the Git URL, ref and package subpath. Follow the
  [CI guide](../../tool/ci/README.md#optional-genuine-dart-and-flutter-fixtures)
  for preparation.
- Read the hosted archive checksum from the prepared hosted lock and matching
  Pub cache hash, and hash the actual selected cached pubspec for its byte
  digest. Read the Git pubspec hash from the preparation receipt and the
  version from that verified checkout's selected package pubspec.
- Historical BSD-3-Clause LICENSE evidence (not current pin inputs): hosted
  collection `ff15faa32a2e638107b7789592b14426162a75ba620044ee2340a20ec6ce5e73`;
  Git path `3c32b53167c7dae9190c38dab5dd9fe1789c53623ebc7d1babcb29914c5b3f16`.

- pub_semver 2.2.1 archive SHA-256: `261236774e8b1d69cfc6b9eabbc96c40f25e7a2d6b171f3385d4f65d5734fb24`.

## Prepared Flutter

Select Flutter's embedded Dart SDK bin on external PATH; this route is supported
on Windows too. The ordinary Flutter bin route is unsupported on Windows. On
Linux it also selects that binary directly; check runs neither launcher nor
Flutter CLI. Runtime must report a capability-admitted stable Dart version matching stable Flutter metadata,
valid framework version/revision and engine stamp. Observed flutter.version.json
bytes/hash bind private parsed metadata; public input_identity exposes manifest
identities/hashes. This proves installation consistency, not byte authenticity.

Builtin packages must join the selected map to SDK/packages/<name>/lib or
SDK/bin/cache/pkg/<name>/lib, matching pubspec and no contradictory lock row.
Independent SDK evidence can suffice without a lock. Selected SDK packages, including flutter and flutter_test, pass their proved package names to the same owner-before-deny-before-allow predicate. Embedder libraries, including dart:ui and other successfully admitted keys, require the selected sky_engine `embedded_libs` entry with canonical-target equality and containment. They retain its full exact lookup key; the ordinary SDK prefix algorithm does not replace it. Closed allow rejects every proved key absent from its literal index, even a key outside selector grammar. Ordinary dart: targets use the selected FolderBasedDartSdk mapping. Raw embedder file mappings retain native dot components through the same
resource transaction and require a regular file matching the actual compiler
target. The pinned analyzer may select a lexical mapping target; if native
traversal reaches another file, builtin proof remains unknown. Other packages
inherit no builtin origin.

The [reviewed fixture pins](../../tool/ci/fixture_pins.dart) own the stable
Flutter and embedded Dart versions and each target's archive locator and
checksum. Read the framework revision from the current preparation receipt's
official release record rather than from a fixed example.
The fixture pubspec names flutter_fixture, requires >=3.13.0 <4.0.0, depends on
flutter from the SDK and dev-depends on flutter_test from the SDK. Prepare with
dedicated HOME/PUB_CACHE and disabled analytics before inspection.

URI parts and ordinary generated imports are covered by the prepared fixture.
Named-part discovery remains incomplete when the SDK archive omits required
internal URI or patch sources, including dart:_vm, dart:_js_helper and
sky_engine's http_profiling.dart. Plugin-dependent options remain incomplete
because inspection does not execute plugins.

## Reproduction

Run from the repository root with a compatible stable Dart on PATH and prepared PUB_CACHE.
Use the same SDK for the test driver and the external Dart selected on PATH.
Set DART_SDK to the SDK root, EXE to the actual SDK-installed Archway executable,
and ARCHWAY_PUB_GIT_FIXTURE to the genuine prepared Git fixture when exercising
that optional provenance family. Flutter fixtures require their existing prepared
SDK/cache; no installation is performed by Archway.

```sh
dart --suppress-analytics test test/dart*_test.dart
dart --suppress-analytics analyze
dart --suppress-analytics run test/dart_check_process_smoke.dart "$EXE" "$DART_SDK"
```


The [maintainer release evidence route](../../tool/ci/README.md#selected-local-release-evidence)
requires actual source and installed Flutter probes. For the optional development
process check, set both FLUTTER_SDK to the prepared SDK root and ARCHWAY_FLUTTER_FIXTURE
to its prepared project, then run:

```sh
dart --suppress-analytics run test/dart_flutter_process_smoke.dart "$EXE" "$FLUTTER_SDK" "$ARCHWAY_FLUTTER_FIXTURE"
```

The Flutter process fixture creates an independent Dart filesystem copy,
leaving the installed SDK unchanged. It exercises genuine selected SDK packages and a non-ui embedder key under module rules. A bounded full-key mapping and distinct target copied from the prepared SDK test exact-key transport and closed-allow rejection only; they do not establish another fetched origin, archive authenticity or an unexecuted host. The compiler's suffix-to-file mapping and Flutter's full-key proof lookup are distinct checks. A raw native mapping substitution separately verifies refusal when its physical
endpoint differs from the compiler-selected lexical target. The existing Pub
outside-path AOT case exercises actual native acquisition, original-route aliases,
actual baselines and stable final replay; source mutation suites own mutation
proof. These process cases add no deterministic inner-phase mutation or signal
claim. Process fixtures
check raw main-manifest override attribution and incomplete precedence through
the existing declaration representative, public JSON/schema, exit/streams,
foreign working directories, runtime
failures and retained independent violations. Source tests also cover per-file language versions,
workspace overrides, origin metadata mutations and part ambiguity.

These commands provide evidence for their actual development host and executed
cases. CI records other runner hosts and installation routes separately. Socket
cases may skip when host binding is prohibited. ARCHWAY_SYSCALL_TRACE=1 requests Linux syscall assertions;
only a successful trace establishes those assertions for that run. See the
[CI guide](../../tool/ci/README.md) for current coverage.

### Actual selected MAIN path facts

Concrete declaration, context/prepared-mapping, package-provenance and Flutter
MAIN reads mark a narrowly typed purpose on the existing native read transaction.
Only successful regular-file reads supply MAIN presence, before UTF8/YAML/name
validation. Already-completed absence and non-file observations share that same
projection for selected-route coverage; they never become current MAINs. Failed
reads cannot invent negative facts. Companion/options/lock/embedder files retain
their distinct purposes.
When configured forbidden-path selectors can consume MAINs, the native resource
owner projects repository-logical paths from the completed observations. Ordinary
routes retain their logical alias spelling. If a POSIX parent component follows an
alias, the projection uses the expanded parent and original terminal filename
from the completed read because lexical folding can refer to a different path.
With that same traversal, already classified absence and non-file routes use
their proved endpoints.
Physically external endpoints remain ordinary ledger inputs.
One invocation map retains compact references per original native
route. All reads, parsing, ledger originals and independent alias replay retain
their existing behavior. ProjectEvidence borrows its read-only live values until
all B/E handles retire, so E-stage package reads remain visible to final pure
assessment. Report consumes the acquired evidence, and policy-only queries
remain pure.

During project extraction, Pub provenance may reuse a successful immutable YAML
or JSON decode only after the current caller's fresh recorded read returns the
same exact native path and complete text. The
[architecture](../spec/architecture.md) owns the independent format limits and
extraction lifetime. Failed decoding, overflow and uncertain reads keep ordinary
recovery and owner-specific diagnostics. Effective override values are derived
separately; neither existence observations nor a previous classification supply
read bytes. The extraction-local resolver releases retained decodes when its
future ends, including cancellation and failure, before retirement and replay.
Preparation, declaration transactions, SDK evidence and part discovery retain
their existing independent acquisition and parsing lifetimes.
