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

With the published v0.2.0 preview installed, run this from your Dart project
directory:

```sh
archway init
```

This creates `architecture.yaml` and `ARCHITECTURE.md` without overwriting
anything. The initial policy is intentionally empty: agree ownership and allowed
dependencies before filling it in. Replace the contents of `architecture.yaml`
with a policy for your project. This example assumes entry points under `lib/app/`
and a public API at `lib/core/api.dart`:

```yaml
version: 1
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
search. The preview emits JSON schema 1 for command results (0 success,
1 negative, 2 invalid/incomplete/error, 64 usage). Mermaid export writes the
graph as text and sends JSON diagnostics to stderr.

## Unreleased changes in the current source

This section is for a build from current source, not the published v0.2.0
preview. Use a stable Dart SDK satisfying the
[package's execution constraint](pubspec.yaml).
The preview does not have the `subsystem` command.

### The same policy, a new JSON response

Keep the version 1 `architecture.yaml` from the example above unchanged. From
the same project directory, run this once with the v0.2.0 launcher and once
with a launcher built from current source:

```sh
archway validate
```

Both runs succeed (exit 0). In this comparison the JSON responses showed:

| Executable | Top-level `schema_version` | `tool_versions.archway` | `status` |
| --- | --- | --- | --- |
| Published v0.2.0 | `1` | `"0.2.0"` | `"ok"` |
| Current source | `2` | `"0.2.0"` | `"ok"` |

The policy is still version 1, and `archway --version` can print `archway 0.2.0`
for both builds. For Git installations, [check the resolved revision of the
launcher you actually run](docs/implementation/installation-layout.md#identify-the-selected-git-installation).

Current source uses JSON schema 2 for ordinary responses, including early
failures and init, and for export diagnostics. Its initial unpublished JSON2 shape
omits dormant Node/TypeScript version placeholders; the published JSON1 preview
is unchanged. Strict consumers should select a
validator using `schema_version` and update their field checks against the
[current JSON2 contract](contracts/json/decision.md#transport-and-versioning),
or [stay pinned to the preview](#install) while they still need JSON1. There is
no output compatibility flag or automatic policy migration. An ordinary
tag-free version 1 policy keeps its permission semantics and init still
creates version 1 policies.

### Policy syntax

The current source requires tag-free YAML for both policy1 and policy2. Every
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

The current source also accepts policy2 forests with optional local layers. To
convert manually, change `version` to `2` and add `subsystems: []`; this preserves
permissions.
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

For the unchanged version 1 policy above this produces a JSON2 catalogue
with an empty subsystem list. For a version 2 policy, the command returns
every declared subsystem, including empty ones, sorted by ID, with each
subsystem's responsibility and nullable parent ID, plus the total. The implicit
root has no record. Global root/read-policy options work.
`archway subsystem ID` returns responsibility, parent and outermost-to-parent
ancestors, ID-sorted immediate children with module/subsystem kinds, and declared
ordered layers with ID-sorted members (`null` when absent). Empty children remain
visible; descendants and source code are not expanded. Unknown or module IDs return
UNKNOWN_SUBSYSTEM_ID/error2. Path/pagination flags and extra operands are usage
errors before policy acquisition. Both queries need no code or SDK.
Mermaid stays flat; every policy2 export labels declared allows before layer
restrictions. Init continues producing policy1.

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
