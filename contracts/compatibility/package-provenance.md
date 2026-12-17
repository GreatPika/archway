# Package target provenance

Classify the compiler target using its observed and canonical package root,
selected context metadata and target manifest. Verify installed instance
consistency only. Record joins, aliases and negative probes as inputs.
Never infer origin from a name, cache location or context alone. Never fetch,
run package managers or execute hooks.

## Supported joins

Support only direct Pub workspace members listed by relative path with
`resolution: workspace`. Wildcards and nested workspaces leave origin
unresolved. For each package, a single effective override replaces ordinary
constraints. Multiple overrides conflict. Without an override, every applicable
root and member constraint in `dependencies` and `dev_dependencies` must allow
the installed version. Apply `pub_semver` to scalar constraints and mapping
`version` fields. Invalid or conflicting constraints leave origin unresolved.

Match the selected package_config v2 rootUri and packageUri to the installed
manifest and lock source, version and description. Workspace membership takes
precedence. Resolve path sources from the lock directory. Workspace, path and
proved local Git targets stay local even outside the repository (`outside_scope`).
Hosted and remote Git targets stay external even inside it. Remote Git requires
URL, resolved revision and package subpath. Contradictions leave origin unknown.

## SDK and Flutter

Verified SDK libraries are builtin. For Flutter require the [selected installation](decisions.md#execution-and-analysis-compatibility),
matching package_config and package manifest under `packages/<name>` or
`bin/cache/pkg/<name>`. Use verified Flutter libraries and summaries for `dart:ui`.
Independent SDK proof can suffice without a lock. Neither `source: sdk` nor
a package name suffices alone. Hosted, Git and overridden packages retain
their actual origins.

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
