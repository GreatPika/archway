# Archway

Archway checks **Dart** dependencies against an explicit architecture policy.
Declare module ownership, responsibilities, public files and direct allowed
permissions. Ask about a planned change before writing code; check prepared Dart
projects; export the declared graph as Mermaid.

## Install

For the immutable **v0.2.0 preview** below, install Dart SDK **3.13.3 or 3.14.0**
and Git, then install the tagged Dart CLI package:

```sh
dart install 'archway@{git: {url: https://github.com/GreatPika/archway.git, ref: v0.2.0}}'
archway --help
```

If Dart reports that its installation bin directory is not on PATH, apply the
PATH instruction printed by Dart. The SDK manages installation and the command;
there is no Archway installer, npm wrapper or first-run download.

This is the **0.2.0 preview release**, distributed through Git, not pub.dev.
`publish_to: none` remains set. Repeat the command to reinstall this pinned
version; select a later release tag explicitly to update. Use
`dart uninstall archway` to remove it. The [release](https://github.com/GreatPika/archway/releases/tag/v0.2.0)
contains source archives, not a separate installer.

Package CI runs source tests, contract checks and real Dart installation checks
on Linux, macOS and Windows. Results record the actual runner and fixture skips;
see [automated platform checks](docs/spec/acceptance.md#automated-platform-checks).

Archway uses Dart's filesystem APIs and ships no C code, FFI bindings or native
assets. Installation needs no Node, Flutter SDK or C compiler. Filesystem checks
assume an ordinary working copy; they do not protect against concurrent path
replacement. Installation checks and acceptance limits are in the
[delivery contract](contracts/compatibility/delivery.md).

## First project

With a launcher built from current source, run this from your Dart project
directory:

```sh
archway init
```

To run directly from a source checkout, install the locked dependencies with
`dart pub get --enforce-lockfile` and run
`dart run bin/archway.dart --root /path/to/project init` from that checkout.

This creates `architecture.yaml` and `ARCHITECTURE.md` without overwriting
anything. The initial policy is intentionally empty: agree ownership and allowed
dependencies before filling it in. Replace the contents of `architecture.yaml`
with a policy for your project. This example assumes entry points under `lib/app/`
and a public API at `lib/core/api.dart`. The published v0.2.0 preview uses
`version: 1` with the same example and omits `subsystems`.

```yaml
version: 2
subsystems: []
projects:
  - id: app
    adapter: dart
    package_roots: [./]
scope: [lib/]
exclude: []
nodes:
  - id: app
    responsibility: Application entry points
    owns: [lib/app/]
    allows: [core]
    public: []
  - id: core
    responsibility: Shared domain logic
    owns: [lib/core/]
    allows: []
    public: [lib/core/api.dart]
```

`app` may import `lib/core/api.dart`, not core's private files. Permissions are
explicit, direct and nontransitive. Same-owner references are allowed.

Before `check`, prepare the project's dependencies with its normal workflow
(such as `dart pub get` for a Dart package). Archway does not prepare your project.
Use a new output path for the Mermaid file.

```sh
archway validate
archway owner lib/app/future.dart
archway node core
archway allows --paths lib/app/main.dart lib/core/api.dart
archway check
archway export --format mermaid --out architecture.mmd
```

Use `--root /path/to/project` from another directory. There is no upward policy
search. Exit codes are 0 for success, 1 for a negative result, 2 for
invalid/incomplete/error and 64 for usage. Mermaid export writes the
graph as text and sends JSON diagnostics to stderr.

## Unreleased changes in the current source

This section is for a build from current source, not the published v0.2.0
preview. Use a stable Dart SDK satisfying the
[package's execution constraint](pubspec.yaml).
The preview does not have the `subsystem` command.

### Policy examples

This experimental current-source form needs an upgraded executable before adding
`examples`: older loaders, including the pinned preview, reject the key. Replace
the policy with this runtime-free example to pin future UI/Billing permissions:

```yaml
version: 2
projects: []
scope: [lib/]
exclude: []
subsystems: []
nodes:
  - id: UI
    responsibility: User interface
    owns: [lib/ui/]
    allows: [Billing]
    public: []
  - id: Billing
    responsibility: Billing implementation and API
    owns: [lib/billing/]
    allows: []
    public: [lib/billing/api.dart]
examples:
  - from: lib/ui/future.dart
    to: {path: lib/billing/api.dart}
    expect: allowed
  - from: lib/ui/future.dart
    to: {path: lib/billing/private.dart}
    expect: denied
    reason: target_not_public
```

```sh
archway validate --format text
archway check --format text
```

Both rows pass before any files exist. Removing UI's `allows: [Billing]` fails
the allowed row and the private row's pinned reason. Adding the private file to
Billing's `public` fails the denied row. Omit `reason` to accept any known denial;
excluded, outside-scope or unowned endpoints are always errors. Each failure shows
its original `/examples/i` location and expected/actual decision and rejects the
policy with exit 2. JSON2 is the default; text uses the same result. Passing
examples let normal check continue on prepared projects. `projects: []` above
intentionally needs no analysis runtime and makes no source-inspection claim.

Omit `examples` or use `[]` to disable assertions. Rows are closed
`{from, to: {path}, expect, reason?}` mappings; files use portable exact lexical
paths without a stat or existence requirement. Only denied expectations admit a
nonempty exact `reason`. All commands validate shape, while only validate/check
compare assertions; owner/node/subsystem/allows/export remain usable after a
well-formed assertion fails.

The exclusive other target form is `{dependency, specifier?, target_file?}`.
For example, append these hypothetical rows to the same policy and run the same
commands (with no external rules both are allowed):

```yaml
  - from: lib/ui/future.dart
    to: {dependency: "package:collection", specifier: "package:collection/collection.dart", target_file: collection.dart}
    expect: allowed
  - from: lib/ui/future.dart
    to: {dependency: "dart:io", specifier: "dart:io", target_file: lib/io/io.dart}
    expect: allowed
```

`specifier` preserves the exact decoded string. `target_file` normalizes as an
exact file relative to the selected packageUri library, SDK root or embedder
library; it cannot escape that namespace. These are independent hypothetical
inputs, without resolution or existence proof. Foreign-owner/name/file/literal
rules keep their usual precedence. Supply any reached restricted facet: an
omitted needed file or literal makes the assertion unevaluable. A known literal
denial with an unknown earlier target passes bare denied, contradicts allowed,
and cannot establish a pinned priority reason. See the
[exact examples rules](contracts/json/decision.md#policy-examples).

### Dependency cycles

Current-source `check` fails on confirmed dependency cycles between modules,
even when every access is permitted. This also applies to existing policies;
declared `allows` cycles remain policy warnings.

To additionally reject cycles between files inside one module, add this root
setting to the version 2 policy:

```yaml
intra_module_file_cycles: true
```

Omission or `false` disables file-cycle checking. Use a real Boolean; null and
strings are invalid. Upgrade the executable before adding the key: older
loaders reject it. See the [cycle rules and exact diagnostics](contracts/json/decision.md#intra-module-file-dependency-cycles).

### Named reachability bans

With a current-source build, add the following root block to the version 2
policy in [First project](#first-project), which declares the required `app` and
`core` modules. Upgrade the executable first: older loaders reject the new key.
This bans a confirmed direct or indirect chain from `app` to the declared core
API, even though `app` has a direct permission to access that API:

```yaml
forbidden_reachability:
  app_core:
    from: [{module: app}]
    to: [{path: lib/core/api.dart}]
    ignore_edges:
      - {from: lib/app/legacy.dart, to: {path: lib/core/api.dart}}
```

For example, `lib/app/main.dart` importing `lib/app/bridge.dart`, which exports
`lib/core/api.dart`, violates `app_core`. A direct import from
`lib/app/legacy.dart` to that API is exempt for this rule alone. Exceptions mask
only the exact directed file pair; they do not exempt an entire source, target,
module or another rule. Omit the block or use `{}` to keep reachability bans off.

Selectors can also name declared subsystems, portable path globs or a terminal
Dart dependency such as `{dependency: 'dart:io'}` in `to`. Named dependencies
use confirmed package/SDK identity; checking stops at that dependency and does
not traverse its own imports. A named exception needs both its dependency key
and exact full URI. See the [selector, exception and proof contract](contracts/json/decision.md#named-local-reachability)
for the accepted forms and exact diagnostic grammar.

A complete violation reports `REACHABILITY_FORBIDDEN` in `payload.violations`,
with the shortest original-edge chain and its first source location, and exits 1.
An absent exception pair warns as `REACHABILITY_EXCEPTION_UNUSED` in
`payload.warnings` only after complete analysis; warnings alone keep status `ok`
and exit 0. Incomplete analysis exits 2, retains confirmed violations and
withholds unused-exception warnings. The existing JSON2 fields remain unchanged.

### Policy and JSON response versions

The current source accepts policy version 2 and `archway init` creates a flat
version 2 policy with `subsystems: []`. Policy version 1 is rejected as
`POLICY_VERSION_UNSUPPORTED`.

Current-source launchers emit JSON schema 2 for command results, including early
failures and initialization, and for export diagnostics. The published v0.2.0
preview uses JSON schema 1. Both builds can report the same package version.
For Git installations, [check the resolved revision of the launcher you run](docs/implementation/installation-layout.md#identify-the-selected-git-installation).
Strict consumers select a validator using `schema_version`. See the
[current JSON2 contract](contracts/json/decision.md#transport-and-versioning).

### Policy syntax

The current source requires tag-free YAML. Every
explicit tag, including `!`, `!!str`, custom and verbatim tags, and every `%TAG`
directive fails with `POLICY_PARSE_ERROR` (`invalid_policy`, exit 2). Quoted and
block strings containing tag-looking text, comments and `%YAML 1.2` remain valid.
For manual migration, remove tag directives, write ordinary collections and
numbers, and quote values intended as strings: `!!str 123` becomes `"123"`, while
`!!int 1` becomes `1` and `!!seq []` becomes `[]`. Review intended types instead
of blindly stripping tags; there is no automatic migration or scalar coercion.
This is an incompatible syntax change in unreleased sources; the published
`v0.2.0` tag is unchanged. This YAML restriction does not itself change the
parsed policy shapes or the current JSON2 response shapes.

### Subsystems and local layers

Add subsystem declarations with `id`, `responsibility`, and optional `parent`,
then optional module `parent` references. Only modules own files and declare
permissions. `node ID` reports `parent_id` and outermost-to-parent `ancestor_ids`;
neighbors remain raw declarations. A subsystem may declare nonempty ordered
`layers: [{id: upper, members: [A]}, {id: lower, members: [B]}]` partitioning
all immediate module/subsystem children exactly once. Order permits first to
later (and equal) ranks: A → B passes order, B → A fails. Cross-owner access
still needs a direct `allows` grant, and file access needs the exact public
target. Only the lowest common ancestor's layers govern each pair; layer names
are local and containment grants no inherited permission.

From the same project, with the current-source launcher:

```sh
archway subsystem
```

This produces a JSON2 catalogue with an empty subsystem list for the flat
example. The command returns every declared subsystem, including empty ones, sorted by ID, with each
subsystem's responsibility and nullable parent ID, plus the total. The implicit
root has no record. Global root/read-policy options work.
`archway subsystem ID` returns responsibility, parent and outermost-to-parent
ancestors, ID-sorted immediate children with module/subsystem kinds, and declared
ordered layers with ID-sorted members (`null` when absent). Empty children remain
visible; descendants and source code are not expanded. Unknown or module IDs return
UNKNOWN_SUBSYSTEM_ID/error2. Path/pagination flags and extra operands are usage
errors before policy acquisition. Both queries need no code or SDK.
Mermaid renders flat modules and labels declared allows before layer restrictions.

### Analysis SDKs

Prepare the project's dependencies before running `check` with current source
as well. Archway never runs `pub get`, build scripts, project code or analyzer
plugins. Current source revisions admit stable SDK versions by verified identity
and language capability, with pinned analyzer 14.7.0. Package and file languages
must fit both the selected SDK and the analyzer's own current language ceiling;
file overrides must also fit their prepared package. This ceiling is an admission
bound, not certification of future SDKs or unexecuted platforms. The immutable
tag above retains its [historical compatibility](CHANGELOG.md#020). Existing
prepared Flutter projects can use their matching embedded Dart SDK and package
mappings; Flutter is not an Archway dependency or a newly certified integration.

Directory scopes analyze `.dart` only; incidental JS/TS tooling is ignored.
Explicit non-Dart file scopes receive a warning. Ownership queries remain
language-neutral, including future paths. A clean check means this bounded
architecture check passed, **not** that the application has no bugs.

## Contributing and architecture

Follow the [local verification rules](.agents/rules/verification.md) for dependency
and fixture preparation, Dart and contract checks, and local DCM rules and metrics.

Optionally add a manual pointer in your project's `AGENTS.md`: “Follow ARCHITECTURE.md
and validate dependencies with Archway.” Init never edits AGENTS.md or CI.

The repository has four owners: Plan, Inspection, CLI and Bootstrap. See
[architecture](docs/spec/architecture.md), [contracts](contracts/README.md),
[acceptance](docs/spec/acceptance.md) and [porting](docs/porting.md). The Dart
implementation is the reference; future ports should preserve policy/result
semantics rather than inherit a speculative framework.
