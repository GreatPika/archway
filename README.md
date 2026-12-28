# Archway

Archway checks Dart and TypeScript dependencies against rules you define in YAML. You can let
the UI depend on business logic and catch imports that go the other way.

See [Archway’s own rules](architecture.yaml) and [interactive graph](https://greatpika.github.io/archway/).

## Install the preview

For TypeScript and mixed projects, use the authenticated platform ZIP for Linux
x64, macOS arm64 or Windows x64 from the release channel. It contains the Archway
command and its matching pinned TypeScript 7.1.2 compiler with standard libraries.
Verify the archive SHA-256 against an independently authenticated release value,
extract into a fresh directory and add that directory to PATH. No Node, Go or
TypeScript toolchain is required. Dart inspection still requires an external
Dart SDK `^3.14.0`.

Update the entire extracted directory as one unit; keep the previous directory
until the new pair works. Never copy only a launcher or compiler between versions.
Remove the directory and its PATH entry to uninstall. The
[installation guide](tool/ci/README.md#paired-archive-candidates) also documents the
verifying installer and its rollback behavior.

For Dart and all policy-only commands, the Git route requires Git and Dart SDK
`^3.14.0`. From the repository root of a local checkout of this revision, run in
a Unix shell:

```sh
dart install "archway@{git: {url: '$(pwd -P)', ref: $(git rev-parse HEAD)}}"
```

Add the directory containing the reported `Installed:` launcher to PATH, then run
`archway --help`. The older `v0.7.1` tag uses policy 4 and JSON result 6; follow
that tag's README when installing it.

[Release notes](https://github.com/GreatPika/archway/releases)

Current policies use version 5 and JSON results use version 7. Upgrade a Dart
policy by changing its version alone; update result readers together. A Git
installation without the trusted helper reports incomplete TypeScript evidence
with recovery advice and retains independent Dart results.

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
and run `dart pub get`. For TypeScript, use
`archway init --template typescript`, create `tsconfig.json` and `package.json`,
and prepare dependencies with npm or pnpm before checking. Supported lock formats
are npm schema 3 and pnpm schema 9, including workspaces. Yarn, alternate compilers,
a Go adapter and implicit framework edges are unsupported. Missing or unsupported
proof yields incomplete evidence. See the
[command reference](contracts/json/public-contract.md#prepared-inspection-and-recovery)
for supported sources, package identity, failures and recovery. Archway never
installs dependencies or executes project code.

For existing projects and upgrades, run `archway skill sync`. It preserves local
edits. Use `archway skill sync --check` in CI to detect missing or stale guidance.
For another skills directory, add `--dir DIR` to either sync command.

To explore declared permissions offline, run
`archway export --format html --out architecture.html` and open the file
in a browser with JavaScript enabled.

[Commands](contracts/json/public-contract.md#cli-grammar) ·
[Exit codes](contracts/json/public-contract.md#exact-statusexit-mapping) ·
[Policy schema](contracts/json/policy.schema.json)
