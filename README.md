# Archway

Archway checks **Dart** dependencies against an explicit architecture policy.
Declare module ownership, responsibilities, public files and direct allowed
permissions. Ask about a planned change before writing code; check prepared Dart
projects; export the declared graph as Mermaid or interactive HTML.

[Explore Archway’s own architecture](https://greatpika.github.io/archway/)
to see the modules, allowed dependencies and linked contracts.

## Install

See [GitHub Releases](https://github.com/GreatPika/archway/releases) for published versions and migration notes.

Use Git and a stable Dart SDK satisfying the [package constraint](pubspec.yaml).
Replace `REVISION` with a Git commit or tag supporting policy v3. For an
unreleased checkout, use the [source command](#contributing).

```sh
dart install 'archway@{git: {url: https://github.com/GreatPika/archway.git, ref: REVISION}}'
archway --help
```

Follow Dart's PATH instructions if needed. Repeat the command to reinstall
this revision. To update, select the new commit in `ref`. Uninstall with
`dart uninstall archway`.

## First project

Run `archway init` in your Dart project. It creates an empty policy and
`ARCHITECTURE.md` without overwriting files. Replace `architecture.yaml` with
this example for an app under `lib/app/` and a core API at `lib/core/api.dart`.

<a id="policy-and-json-response-versions"></a>

Archway requires policy version 3 and emits [JSON schema 3](contracts/json/public-contract.md#transport-and-versioning).
For a v2 project, update `version` to 3 and update JSON consumers before running checks.

```yaml
version: 3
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

`app` may import `lib/core/api.dart`, not core's private files. Grants are
explicit, direct and nontransitive. This policy allows same-owner references.
Use `public: all` to expose every owned file to modules with a direct grant.

Before `check`, prepare the project's dependencies with its normal workflow
(such as `dart pub get` for a Dart package). Archway does not prepare your project.
Use new output paths for the exports.

```sh
archway validate
archway owner lib/app/future.dart
archway node core
archway allows --paths lib/app/main.dart lib/core/api.dart
archway check
archway export --format html --out architecture.html
archway export --format mermaid --out architecture.mmd
```

Use `--root /path/to/project` from another directory. There is no upward policy
search. Exit codes are 0 for success, 1 for a negative result, 2 for
invalid/incomplete/error and 64 for usage. Both exports send JSON diagnostics
to stderr. Omit `--out` for stdout or add `--overwrite` to replace a report.

Open `architecture.html` directly in a modern browser with JavaScript enabled.
Search modules, expand subsystems and select arrows to inspect declared
dependencies. The page works offline and contains policy
details, including paths and contract references. Regenerate it after policy
changes. Use `archway check` to inspect actual imports.

If validation reports `POLICY_ALLOW_DENIED_BY_LAYER`, remove the reported
`allows` entry or change the layer order to permit the intended dependency.

Use `archway validate --format text` or `archway check --format text` for
human-readable results.

## Optional checks

- [Policy examples](contracts/json/public-contract.md#policy-examples) test permissions before files exist.
- [Module cycles](contracts/json/public-contract.md#confirmed-module-dependency-cycles)
  fail `check` even when each access is allowed. Enable
  [file cycles](contracts/json/public-contract.md#intra-module-file-dependency-cycles)
  inside modules with `intra_module_file_cycles: true`.
- [Reachability rules](contracts/json/public-contract.md#named-local-reachability)
  forbid direct or indirect paths to selected targets. Use `except_from` to
  exclude starting files while keeping paths through them visible.
- [Named direct bans](contracts/json/public-contract.md#named-direct-dependency-bans)
  cover local files, packages, package entries and SDK libraries.
  Use a build that includes `a502a1c`.
- [Subsystems and layers](contracts/json/public-contract.md#policy-shape-and-parser-rules)
  group modules and restrict direct grants. Run `archway subsystem` to list
  groups or `archway subsystem ID` to inspect one.

## Analysis SDKs

Archway never runs project code, plugins, generators or package installation
during `check`. Use a [compatible stable SDK](contracts/compatibility/decisions.md#execution-and-analysis-compatibility).
Prepared Flutter projects can use their embedded Dart SDK and package mappings.

Directory scopes inspect `.dart` files only. Explicit non-Dart file scopes can
produce warnings. Ownership queries also work for future paths. A clean check
covers the declared architecture rules only.

## Contributing

To run from a checkout, run `dart pub get --enforce-lockfile` in the repository
root, then `dart run bin/archway.dart --root /path/to/project init`.

See [AGENTS.md](AGENTS.md) for architecture, contracts and verification.
