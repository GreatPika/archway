# Archway

Archway checks **Dart** dependencies against an explicit architecture policy.
See [Archway’s policy](architecture.yaml) and its
[interactive graph](https://greatpika.github.io/archway/) for a working example.

## Install

See [GitHub Releases](https://github.com/GreatPika/archway/releases) for published versions.

Use Git and a stable Dart SDK satisfying the [package constraint](pubspec.yaml).
Replace `REVISION` with a Git commit or tag.

```sh
dart install 'archway@{git: {url: https://github.com/GreatPika/archway.git, ref: REVISION}}'
archway --help
```

Follow Dart's PATH instructions if needed. Repeat the command to reinstall
this revision. To update, select the new commit in `ref`. Uninstall with
`dart uninstall archway`.

## First project

Run `archway init` in the project root. It creates `architecture.yaml` and
`ARCHITECTURE.md` without overwriting files. Declare modules and direct grants
in the policy. Prepare dependencies with the project's usual tooling before
running `check`. Archway never installs dependencies or runs project code.

```sh
archway validate --format text
archway check --format text
archway export --format html --out architecture.html
```

Open the HTML locally in a browser with JavaScript enabled. It shows declared
permissions offline. Policy queries work even for planned files.
Run `check` to inspect actual dependencies and detect inputs that changed during analysis.

Use `--root PATH` from another directory. See the [command reference](contracts/json/public-contract.md#cli-grammar),
[exit codes](contracts/json/public-contract.md#exact-statusexit-mapping),
and [policy schema](contracts/json/policy.schema.json).

[Contributing to Archway](AGENTS.md)
