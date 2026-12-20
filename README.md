# Archway

Archway checks Dart imports against rules you define in YAML. You can let
the UI depend on business logic and catch imports that go the other way.

See [Archway’s own rules](architecture.yaml) and [interactive graph](https://greatpika.github.io/archway/).

## Install the preview

Requires Git and Dart SDK `^3.14.0`.

```sh
dart install 'archway@{git: {url: https://github.com/GreatPika/archway.git, ref: v0.4.0}}'
archway --help
```

To upgrade, repeat the command with the desired [release tag](https://github.com/GreatPika/archway/releases).
Use that tag’s README for the matching policy format.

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
version: 3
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
archway check --format text
```

The check exits with code `1` because `core` imports `app`.

```text
  error DEPENDENCY_NOT_ALLOWED: Local dependency violates the declared boundary.
    Path: lib/core/label.dart
    Policy: architecture.yaml#/nodes/1/allows
```

Reverse the dependency so the UI reads the label from `core`.
The check now prints `check: ok` and exits with code `0`.

```sh
echo 'const label = "Demo";' > lib/core/label.dart
echo "import '../core/label.dart';
const title = label;" > lib/app/title.dart
archway check --format text
```

## Check a planned import

Even before `page.dart` exists, this query returns `"policy_decision":"allowed"`.

```sh
archway allows --paths lib/app/page.dart lib/core/label.dart
```

## Use Archway in your project

Run `archway init` at the project root to create `architecture.yaml` without
overwriting an existing file. Define the project, scope and modules as above.
Prepare dependencies before running `check`. Archway never installs dependencies
or executes project code.

To explore declared permissions offline, run
`archway export --format html --out architecture.html` and open the file
in a browser with JavaScript enabled.

[Commands](contracts/json/public-contract.md#cli-grammar) ·
[Exit codes](contracts/json/public-contract.md#exact-statusexit-mapping) ·
[Policy schema](contracts/json/policy.schema.json)
