# Archway

Archway checks Dart and TypeScript imports against rules you define in YAML. You can let
the UI depend on business logic and catch imports that go the other way.

See [Archway’s own rules](architecture.yaml) and [interactive graph](https://greatpika.github.io/archway/).

## Install the preview

Requires Dart SDK `^3.14.0`. Install this checkout from its root.
For offline use, prepare the SDK and dependencies first. Dart needs no Node.js.

```sh
dart install "archway@{path: '$PWD'}"
archway --help
```

[Release notes](https://github.com/GreatPika/archway/releases)

## Upgrade or roll back

This release requires **policy v5** and emits **JSON v7**, including errors
and export diagnostics. Save your policy bytes, prior release and consumers
before installing. Update [readers](contracts/json/public-contract.md) first,
including `priority_unknown` on path queries. In an existing Dart v4 policy,
change only the root version to `5` by hand. Run `archway validate`, prepare
the project, then run `archway check`. Archway never converts policies.
To roll back, restore the saved policy, release and readers together and
rerun both commands. Keep any installed components needed by that release.

## Catch a forbidden import

In an **empty directory**, use a Unix shell to create a Dart package where
`core` imports a title from the UI.

```sh
printf 'name: demo\nenvironment:\n  sdk: ^3.14.0\n' > pubspec.yaml
mkdir -p lib/app lib/core
echo 'const title = "Demo";' > lib/app/title.dart
echo "import '../app/title.dart';
const label = title;" > lib/core/label.dart
dart pub get
```

Save this as `architecture.yaml` beside `pubspec.yaml`. The `allows` lists
let `app` import `core` and forbid the reverse.

```yaml
version: 5
projects:
  - {id: demo, adapter: dart, package_roots: [./]}
scope: [lib/]
exclude: []
subsystems: []
nodes:
  - id: app
    responsibility: Display the user interface
    owns: [lib/app/]
    allows: [core]
    public: all
  - id: core
    responsibility: Define business rules
    owns: [lib/core/]
    allows: []
    public: all
```

```sh
archway check
```

The check exits with code `1` because `core` imports `app`.

The JSON `payload.violations` identifies `DEPENDENCY_NOT_ALLOWED`,
`lib/core/label.dart` and the rule `/nodes/1/allows`.

Reverse the dependency so the UI reads the label from `core`.
The check now returns JSON status `ok` and exits with code `0`.

```sh
echo 'const label = "Demo";' > lib/core/label.dart
echo "import '../core/label.dart';
const title = label;" > lib/app/title.dart
archway check
```

## Check TypeScript

Use `archway init --template typescript` for a new policy. It points to
`tsconfig.json` and leaves scope empty. For a mixed project, keep the Dart
entry and add this item under `projects` with a distinct ID.

```yaml
  - {id: web, adapter: typescript, package_roots: [./], tsconfig: tsconfig.json}
```

Set scope and ownership for your sources. Prepare the project, dependencies
and configuration separately. Run `archway validate` before checking.
Only TypeScript inspection needs system Node.js `26.15.0` on PATH outside
the repository and a matching component. Linux, macOS and Windows are preview
candidates only. No platform is release-qualified. Other hosts are unsupported.
For this repository follow the [mixed self-check](tool/ci/README.md#mixed-self-check).

Run `archway setup typescript` to download the release archive or use
`archway setup typescript --offline FILE` with a matching local archive.
For a source preview, build it in `tool/typescript` with
`npm ci --ignore-scripts` and `npm run build -- --release`, then pass the
resulting `typescript.bin` to the matching CLI. Setup verifies the archive
and stores only the extracted files outside the project. Keep `typescript.bin`
separately for offline reinstallation. Keep earlier digests for rollback.
`archway check` never installs tools. Missing prerequisites leave TypeScript
incomplete and preserve independent Dart findings.

## Check a planned import

Even before `page.dart` exists, this query returns `"policy_decision":"allowed"`.

```sh
archway allows --paths lib/app/page.dart lib/core/label.dart
```

## Use Archway in your project

Run `archway init` at the project root to create `architecture.yaml` and
`.agents/skills/archway/SKILL.md`. Commit both files to share the skill.
Use `--no-skill` for policy only. Define the project, scope and modules as above.
The starter declares `app` at `./` with empty scope. Prepare dependencies before
any `check`, even with empty scope. For a new Dart package, create `pubspec.yaml`
and run `dart pub get`. Archway never installs dependencies or executes project code.

For existing projects and upgrades, run `archway skill sync`. It preserves local
edits. Use `archway skill sync --check` in CI to detect missing or stale guidance.
For another skills directory, add `--dir DIR` to either sync command.

To explore declared permissions offline, run
`archway export --format html --out architecture.html` and open the file
in a browser with JavaScript enabled. For observed dependencies, prepare
the projects and run `archway export --actual --format html --out actual.html`.
Use `--format mermaid` for a flowchart. Both formats retain findings and gaps
on check exits 1 and 2. Read stderr for diagnostics before using a partial map.

[Commands](contracts/json/public-contract.md#cli-grammar) ·
[Exit codes](contracts/json/public-contract.md#exact-statusexit-mapping) ·
[Policy schema](contracts/json/policy.schema.json)
