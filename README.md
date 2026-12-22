# Archway

Archway checks Dart imports against rules you define in YAML. You can let
the UI depend on business logic and catch imports that go the other way.

See [Archway’s own rules](architecture.yaml) and [interactive graph](https://greatpika.github.io/archway/).

## Install this checkout

Requires Git and Dart SDK `^3.14.0`.
Run from the repository root of the Git checkout you want to install.

```sh
dart install "archway@{git: {url: '$PWD', ref: '$(git rev-parse HEAD)'}}"
archway --help
```

[Release notes](https://github.com/GreatPika/archway/releases)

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
version: 4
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

## Check a planned import

Even before `page.dart` exists, this query returns `"policy_decision":"allowed"`.

```sh
archway allows --paths lib/app/page.dart lib/core/label.dart
```

## Use Archway in your project

Run `archway init` at the project root to create `architecture.yaml` and
`.agents/skills/archway/SKILL.md`. Commit both files to share the skill.
Use `--no-skill` for policy only. Define the project, scope and modules as above.
The starter declares `app` at `./` with empty scope. Even before adding source
scope, checking it requires a Dart package and prepared dependencies: create
`pubspec.yaml` if needed and run `dart pub get` outside Archway.

For existing projects and upgrades, run `archway skill sync`. It preserves local
edits. Use `archway skill sync --check` in CI to detect missing or stale guidance.
For another skills directory, add `--dir DIR` to either sync command.

Prepare dependencies before running `check`. Archway never installs dependencies
or executes project code.

To explore declared permissions offline, run
`archway export --format html --out architecture.html` and open the file
in a browser with JavaScript enabled.

[Commands](contracts/json/public-contract.md#cli-grammar) ·
[Exit codes](contracts/json/public-contract.md#exact-statusexit-mapping) ·
[Policy schema](contracts/json/policy.schema.json)
