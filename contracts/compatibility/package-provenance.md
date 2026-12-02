# Package target provenance

This finite v1 classifier profile supplements [compatibility decisions](decisions.md). Keep the existing local/external/builtin/unresolved result variants; failure to prove a required join produces an unresolved classification and unknown/incomplete diagnostic for the affected reference, not a new field or category.

Start with the actual compiler final target, observed and canonical package root, selected context's effective metadata and target manifest. Join the exact installed instance, not its name alone. This checks consistency of prepared local metadata, not authenticity of installed bytes. Record classification metadata, alias reads and negative probes in existing input evidence and direct fact input references. Do not run package-manager commands, fetch, evaluate hooks or infer origin from containment, a package-cache directory name or analyzer context membership alone.

## Supported joins

| Manager and format | Required instance join | External evidence | Local evidence |
| --- | --- | --- | --- |
| pub package_config formatVersion 2 and selected pubspec.lock | Map actual target via selected rootUri/packageUri; join lock source/version/description with target pubspec and installed instance. | hosted source with agreeing instance; git requires remote URL, resolved-ref and package subpath plus config/instance agreement. | Effective workspace manifests and shared package_config establish workspace members before hosted-looking constraints; otherwise source:path description relative to lock directory plus agreeing config/pubspec. Local-path/file Git is local only when proven, otherwise unknown. |

A confirmed installed external package stays external inside or outside the repository. A workspace/path/repository dependency stays local inside or outside: outside-root local is a known outside_scope violation. Non-link status does not prove external. HTTP(S) artifacts and remote Git origins do not override contradictory effective workspace/local evidence. No Git invocation or fetch is required to classify.

## SDK and Flutter

A verified compiler SDK library target is builtin. Pub source:sdk names an SDK; it does not alone prove a trusted target. source:sdk description:flutter together with the selected verified Flutter installation, selected package_config mapping and matching SDK package path/pubspec (SDK/packages/<name> or SDK/bin/cache/pkg/<name>) establishes builtin for Flutter-distributed SDK packages, including flutter and flutter_test. The stable Flutter/embedded Dart identity and analyzer-language capability predicate in compatibility decisions still applies; exact fixture versions are evidence identities, not a support list. dart:ui uses the verified selected Flutter SDK libraries/summaries. Flutter dependencies obtained from hosted/git sources retain their own external provenance; local overrides remain local. An import named package:flutter does not alone prove builtin. A proven SDK mapping can establish builtin without a lock when independent SDK evidence suffices. Missing or contradictory source metadata affects that reference, not all normal Flutter SDK imports.

## Internal semantic identity

Every proved external or builtin target retains an immutable internal dependency key alongside its unchanged public URI identity. A package key uses the installed mapping/manifest name after the complete existing origin join; Flutter SDK packages use their validated selected package name. Ordinary SDK mappings retain the exact raw `dart:` prefix selected before the first slash; Flutter embedder mappings retain the full successful lookup key, including already admitted nonstandard identities. Configuration admits exact ordinary `dart:<library>` selectors alongside package selectors; it does not narrow origin admission. The exact package-owner lookup consumes proved package keys, including builtin Flutter SDK packages; a foreign assignment restricts use before module allow/deny without changing origin or granting the assigned module access. Local/unresolved endpoints bypass this lookup. Module allow/deny matching consumes every proved key, including nonstandard keys absent from the literal grammar: a present allow rejects an absent key without changing its origin. Ordinary suffix URIs retain their full public identity and use the selected raw library key only after mapped-file existence and canonical-target equality agree. Missing/mismatched mappings remain unknown. Transport the successful proof value through resolved targets and direct facts without a second join, extra classifier reads or Assessment URI parsing. Local/unresolved results do not receive invented keys. Repeated named endpoints compare kind, public identity and this key before policy admission; disagreement withholds disputed facts while independent findings survive. Keys share the existing invocation evidence lifetime and never add a public resolution field.

Literal specifier rules consume the existing decoded directive string only after
this nonlocal proof and the owner/name principal gates. Package/physical URI
aliases may therefore share one proved key and receive different exact literal
verdicts. No URI, dot, separator or Unicode normalization, second decode,
classifier read, file projection or provenance capture is added. Local and
unresolved spellings cannot fabricate a proof key. Package entry targets additionally retain only a requested short file facet from
the already successful canonical selected packageUri library and target. Pub keeps
the selected canonical library through its final external proof; the genuine
Flutter SDK-package branch uses the package library already proved by SourceFactory
mapping and containment. Custom namespaces and public-to-private symlinks compare
the actual namespace-relative file, not a URI or root/lib guess. Native relative
spelling must already be portable/NFC: literal backslash or NFD requiring rewrite
makes only the facet unavailable; percent/hash and case stay exact. No additional
native observation or classifier join occurs. One Plan-generation entryFileKeys
view is shared by requests; only nonempty target allow/deny requests capture.
Empty allow alone needs no file, while nonempty deny can request exact attribution.
No long namespace/target pair cache survives the proof. Ordinary SDK success
projects relative to the already verified SDK root (`lib/io/io.dart`), after
one shared regular-file canonical observation agrees with the compiler target.
The raw prefix key before the first slash remains `dart:io` for both base and
suffix URIs; their full public identities remain distinct. Flutter embedder
success projects relative to its selected canonical embedder library
(`ui/ui.dart`), after the existing full exact `_embedder.yaml` lookup, canonical
equality and containment. Full successful keys are neither grammar-filtered nor
truncated. The warm Flutter SDK receives entryFileKeys per call, never retaining
a Plan view. Missing/mismatched mapping proof remains unknown; operational native
path failures retain their existing category. Neither producer adds a catalogue,
lookup, re-resolution, observation or projection cache.

The optional file never enters base endpoint identity. After the existing lexical
and base gate, all actual compatible proved suppliers agree before wire dedup;
unavailable/different positive files make only needed file decisions unknown.
Unresolved/absent peers do not dissent, and base conflict withholds the entire slot.
File-only disputes retain base proof/public identity. Owner/name denial ends entry
work, target denial precedes literal denial, and genuine target unknown can coexist
with literal denial. Empty target allow denies without synthetic unknown, using an
agreed exact deny first or its own field otherwise. Assessment evaluates once and
prepares relevant partial coverage before projecting files/projects.

## Incomplete evidence

A missing required join, conflicting version/root/alias/workspace override, or multiple applicable package managers leaves the affected reference unknown/incomplete. Preserve independent known local and SDK facts; never choose external to resolve a conflict. Unsupported lock formats affect classifications requiring that metadata, not unrelated relative imports. Missing required Dart package_config remains the existing project configuration/discovery failure. Recheck every classifier input for mutation under the normal input identity contract.

At the physical acquisition boundary, the shared native trace follows host path
semantics. Windows normalizes dot segments before following links in the original
route and each expanded link target; POSIX expands links before subsequent dot
segments. Every remaining continuation requires a real directory, including `.`
and `..` on Linux and macOS, with component kinds retained through recursive link
expansion and outer continuation. Original native routes retain their spelling for
independent replay on both platforms. Invalid intermediates retain completed hops and
the first failing prefix/kind without a fabricated endpoint. A missing actual
terminal is admitted only after its traced parent is traversable, its inventory
is readable and it does not contain the terminal name; dangling aliases and unconfirmed native notFound remain
acquisition failures. Analyzer negative existence probes may return native false
after shared admission of the actual first failed prefix and a compact private
negative-route fact referencing that acquired prefix. It owns original-route,
failure-mode and completed-hop proof, without copying content or inventing an
endpoint/alias. Stable prefix and route agreement is required for typed invalidity;
unavailable proof stays operational unknown. Prefix content, the negative route
and every old hop recheck independently, including new-hop bypass of unchanged
prefixes. Changed locations retain the actual first-prefix baseline and warm
copies preserve the mode. Probes never fabricate an absent deep leaf, repeat
prefix work after shared admission, or relax direct acquisition/read failure.
See the [filesystem guide](../../docs/implementation/filesystem-io.md#physical-observations)
for typed evidence and original-route replay. Both observation transports retain
original native absolute routes and safe absent endpoints; warm SDK copies keep
these facts while changing only supplier attribution. Final replay checks every
original route and old hop independently, and changed raw-dot locations retain
the baseline endpoint. Native declared paths, lock paths and workspace members
reach that trace with their original joined native text, including meaningful
alias/parent components. Folder admission consumes the canonical path and kind
from the same complete resource observe/append/alias transaction. Raw embedder
file mappings use that transaction with regular-file admission. They must agree
with the actual compiler target: if the compiler selects a lexical target while
the native route reaches another file, the origin remains unknown. Genuine
package-config URI metadata retains URI resolution semantics. These facts
establish working-copy consistency, not an atomic snapshot or raw OS-byte identity.

## Acceptance cases

For pub, run real prepared-package fixtures for registry inside root, workspace inside root, local path outside root, supported remote Git, missing required lock and conflicting alias/version. Include missing config and workspace membership despite hosted-looking constraints. Ordinary SDK base/suffix cases additionally compare independently chosen SDK-root files, preserving native ledgers and final rechecks. Genuine embedder target cases compare library-relative files and exact first deny/allow pointers through source and actual AOT routes. Flutter cases cover selected SDK package imports (flutter and another genuine SDK package), dart:ui and another successful embedder key under the same module rules, plus misleading SDK metadata pointing outside the selected SDK. A bounded private embedder mapping with a distinct physical target tests full-key preservation and rejection by an allow containing only its ordinary prefix; it establishes that mapping seam, not another fetched origin, archive authenticity or unexecuted host support. Prepared path/workspace origin cases preserve native alias/parent routes whose actual and lexical endpoints differ. The existing AOT outside-path case checks stock-command acquisition, original-route aliases, actual input baselines and stable final recheck; module mutation cases separately prove changed-route detection. The isolated Flutter SDK copy also exercises a raw native mapping that disagrees with the compiler-selected lexical target and must remain unresolved. Change each classifier input during observation and verify incomplete while retaining independent facts. These requirements need measured results from real compiler runs; the scenarios alone are not evidence of execution.

## Primary sources

- [Flutter SDK package lookup and version metadata](https://raw.githubusercontent.com/dart-lang/pub/master/lib/src/sdk/flutter.dart)
- [pub lock source/version/description](https://raw.githubusercontent.com/dart-lang/pub/master/lib/src/lock_file.dart), [workspace precedence and shared configuration](https://dart.dev/tools/pub/workspaces), [Git revision and subpath](https://raw.githubusercontent.com/dart-lang/pub/master/lib/src/source/git.dart), [SDK identity and package path](https://raw.githubusercontent.com/dart-lang/pub/master/lib/src/source/sdk.dart)

## Explicit declaration-name inspection

Selected package declarations are a separate raw-name policy input under the
[public rules](../json/decision.md#selected-package-declaration-rules). An SDK,
path or workspace value neither changes the declared name nor proves an import
origin. Module grants, owners, effective overrides and installed locks do not
supply declaration permission. This opt-in acquisition uses the existing traced
provider and strict YAML decoder before SDK preparation, without repeating origin
joins or changing classifier reads. Whole-document failures supply no trusted
occurrences; after successful decode, independently selected dependencies,
dev_dependencies and dependency_overrides sections share that decode, and
section/entry faults preserve valid peers. Raw override names from the main manifest and optional pubspec_overrides.yaml
use their own name rules for every value, including null; effective replacement
never erases a base occurrence or proves an import origin. An active override
rule selects only the companion override section. Active central declarations
also select all three main sections and the companion override section at every
explicitly registered root, including registration-only bindings; unregistered
manifests remain outside this declaration claim. Both files complete independent
synchronous transactions in binding order and release raw parse state before
yielding; failure in one file/section retains completed peers. The companion is
empty only after the single native read confirms and records terminal absence;
missing base, dangling aliases and unconfirmed or invalid routes stay unknown.
Each occurrence keeps its actual file and original rule pointer. Upgrade before opting into new fields. Main dependencies/dev_dependencies required
lists use completed native main-name scans, never imported names or effective
overrides. Numeric/invalid keys preserve valid missing/present Pub-name proof
alongside their unknowns; missing/failed/cancelled scans never imply absence.
Bindings admit optional explicit module roles or infer only scope-aware Plan
ownership, rejecting positive contradictions and unresolved active required roles
before acquisition. Central placement uses exact logical project/root references
and validates their resolved roles before publication; it does not merge aliases
or grant imports. The shared regular-file source read supplies canonical MAIN
identity and its already-admitted portable repository path without an extra content
observation. That compact fact survives later YAML failure. After raw-conflicted
projects are excluded, Assessment reconciles actual eligible MAIN suppliers before
coverage: lexical/canonical owner contradiction, escape/unrepresentable identity
or different roles for the same physical MAIN make dependent role evidence unknown.
Independent names, required presence and placement findings survive. Legacy
role-inactive rules need no physical role proof. Manifest roles are separate from
nonlocal-origin proof and external source use-owner assignments, and grant no
target-file privileges. Complete native source:path constraints are a separate declaration input, never an import-origin shortcut. Completed names, failed-parse
observations and original aliases remain in
the existing conflict/recheck lifetime, independently of compiler-context success.

Constrained declarations first finish all selected source documents, then observe
actual demanded package paths and every permitted root route through the same
native resource owner. Preserve original relative/absolute text, including raw
alias/parent components and the original declaring main/companion directory.
The exact Pub path/version-only source form, strict matching target MAIN and
regular contained portable entry are factual admissions; stable data-invalid or
confirmed missing/nonregular/invalid-intermediate targets differ from operational
uncertainty. The shared decoder preserves typed YAML data faults before generic
wrapping, while failed source documents still supply no names. Every actual MAIN
read precedes project/canonical/content name memo lookup; only compact name/typed
validity survives a yield. Source-name facts can seed that memo through unrelated
section faults. Every actual/permitted route and old hop still reaches independent
replay, including safe absence and failed parse inputs. Target-only registration
creates no demand by itself. Actual demanded MAIN facts, all matched binding refs
and source MAIN facts join the physical-role gate after raw-conflicted suppliers
are excluded; no first alias role wins. Source/root/name/entry/access principal
ordering and the shared owner-ID/file predicate preserve existing local boundary
codes, without effective override merge, solving or dependency execution.

FIFO/socket target refusal uses a compact private fact in the same native ledger,
not an unsupported public input row or second replay cache. One acquired endpoint-
parent inventory supplies public input evidence, while actual original/canonical
aliases remain truthful. Independent original route/kind and every old-hop replay
run without opening the special leaf or its replacement; native-kind changes and
retargets retain baseline changed locations. Stable supported refusals are known
constraint violations; failed/unstable kind proof remains unknown. Warm SDK copies
preserve the refusal mode and supplier attribution.

A definite permitted-root match keeps target-name, entry and scope checks active
when another candidate route is operationally unavailable. Candidate coverage is
compact factual detail and withholds only surviving role/access proof; no known
match plus unavailable candidates remains root uncertainty. Demanded role facts
belong to their actual eligible requester. A referenced project gains no source
obligation or partial coverage from another project's demand; independent source
obligations require that project's own eligible MAIN acquisition.
