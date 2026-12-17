# Package target provenance

This finite classifier profile supplements [compatibility decisions](decisions.md). Keep the existing local/external/builtin/unresolved result variants; failure to prove a required join produces an unresolved classification and unknown/incomplete diagnostic for the affected reference, not a new field or category.

Start with the actual compiler final target, observed and canonical package root, selected context's effective metadata and target manifest. Join the exact installed instance, not its name alone. This checks consistency of prepared local metadata, not authenticity of installed bytes. Record classification metadata, alias reads and negative probes in existing input evidence and direct fact input references. Do not run package-manager commands, fetch, evaluate hooks or infer origin from containment, a package-cache directory name or analyzer context membership alone.

## Supported joins

Support only direct Pub workspace members listed by relative path with
`resolution: workspace`. Wildcards and nested workspaces leave origin
unresolved. For each package, a single effective override replaces ordinary
constraints. Multiple overrides conflict. Without an override, every applicable
root and member constraint in `dependencies` and `dev_dependencies` must allow
the installed version. Apply `pub_semver` to scalar constraints and mapping
`version` fields. Invalid or conflicting constraints leave origin unresolved.

| Manager and format | Required instance join | External evidence | Local evidence |
| --- | --- | --- | --- |
| pub package_config formatVersion 2 and selected pubspec.lock | Map actual target via selected rootUri/packageUri; join lock source/version/description with target pubspec and installed instance. | hosted source with agreeing instance; git requires remote URL, resolved-ref and package subpath plus config/instance agreement. | Effective workspace manifests and shared package_config establish workspace members before hosted-looking constraints; otherwise source:path description relative to lock directory plus agreeing config/pubspec. Local-path/file Git is local only when proven, otherwise unknown. |

A confirmed installed external package stays external inside or outside the repository. A workspace/path/repository dependency stays local inside or outside: outside-root local is a known outside_scope violation. Non-link status does not prove external. HTTP(S) artifacts and remote Git origins do not override contradictory effective workspace/local evidence. No Git invocation or fetch is required to classify.

## SDK and Flutter

A verified compiler SDK library target is builtin. Pub source:sdk names an SDK; it does not alone prove a trusted target. source:sdk description:flutter together with the selected verified Flutter installation, selected package_config mapping and matching SDK package path/pubspec (SDK/packages/<name> or SDK/bin/cache/pkg/<name>) establishes builtin for Flutter-distributed SDK packages, including flutter and flutter_test. The stable Flutter/embedded Dart identity and analyzer-language capability predicate in compatibility decisions still applies; exact fixture versions are evidence identities, not a support list. dart:ui uses the verified selected Flutter SDK libraries/summaries. Flutter dependencies obtained from hosted/git sources retain their own external provenance; local overrides remain local. An import named package:flutter does not alone prove builtin. A proven SDK mapping can establish builtin without a lock when independent SDK evidence suffices. Missing or contradictory source metadata affects that reference, not all normal Flutter SDK imports.

## Dependency identity

Keep public URI identity separate from the exact decoded specifier and proved
dependency key. Never normalize or decode again. Local and unresolved targets
have no key. [Ordinary use rules](../json/public-contract.md#external-dependency-use-rules)
and [direct bans](../json/public-contract.md#named-direct-dependency-bans) use
requested files derived from the same proof.

| Origin | Key | File relative to |
| --- | --- | --- |
| Pub or Flutter SDK package | Validated installed package name | Canonical selected packageUri library, including custom namespaces |
| Ordinary SDK | Raw `dart:` prefix before the first slash | Verified SDK root, e.g. `lib/io/io.dart` |
| Flutter embedder | Full exact successful `_embedder.yaml` lookup key, without grammar filtering | Canonical embedder library, e.g. `ui/ui.dart` |

Require canonical target agreement and containment. SDK suffixes retain their
full public URI and require an existing mapped file. Use the actual target
through symlinks. Preserve case, percent and hash characters. A relative path
requiring separator or NFC rewriting makes only the file unavailable.
Disagreement on kind, public identity or key invalidates the endpoint.
Compare file evidence across all compatible proved suppliers before deduplication.
Missing or differing files affect only decisions requiring them. Absent and
unresolved peers do not dissent.

## Incomplete evidence

A missing required join, conflicting version/root/alias/workspace override, or multiple applicable package managers leaves the affected reference unknown/incomplete. Preserve independent known local and SDK facts; never choose external to resolve a conflict. Unsupported lock formats affect classifications requiring that metadata, not unrelated relative imports. Missing required Dart package_config remains the existing project configuration/discovery failure. Recheck every classifier input for mutation under the normal input identity contract.

Apply [native route and absence rules](decisions.md#native-routes-and-absence)
to original joined paths from declarations, locks and workspace members.
Preserve meaningful alias and parent components. Folder admission uses the
canonical path and kind from the same observation and alias transaction.
Raw embedder file mappings require regular-file admission and agreement with
the actual compiler target. A different native destination leaves origin
unknown. Package configuration URIs retain URI resolution semantics.

## Declaration evidence

[Declaration rules](../json/public-contract.md#selected-package-declaration-rules)
use raw names independently of import origin. Preserve the declaring main or
companion directory when resolving relative paths. Only confirmed terminal
absence makes the optional companion empty. Retain canonical main identity
even after YAML failure. Recheck every actual and permitted route, including
failed parses, confirmed absences and old hops.

For FIFO and socket targets record the endpoint parent's inventory and
actual aliases. Recheck the original route, kind and old hops without opening
the leaf or its replacement. A stable refusal violates the constraint.
Unconfirmed kind is unknown. Report kind changes and retargets at baseline
locations.

## Primary sources

- [Flutter SDK package lookup and version metadata](https://raw.githubusercontent.com/dart-lang/pub/master/lib/src/sdk/flutter.dart)
- [pub lock source/version/description](https://raw.githubusercontent.com/dart-lang/pub/master/lib/src/lock_file.dart), [workspace precedence and shared configuration](https://dart.dev/tools/pub/workspaces), [Git revision and subpath](https://raw.githubusercontent.com/dart-lang/pub/master/lib/src/source/git.dart), [SDK identity and package path](https://raw.githubusercontent.com/dart-lang/pub/master/lib/src/source/sdk.dart)
