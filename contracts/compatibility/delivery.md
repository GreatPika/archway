# Dart package delivery contract

## Installation model

The [installation command](../../README.md#install) selects the Git revision.
The [root manifest](../../pubspec.yaml) sets the executable's SDK constraint.
Dart resolves dependencies, compiles AOT on the host and manages the launcher,
installation location, updates and removal. Installation trusts the selected
SDK and executable and may contact Git and package hosts. Inspection uses a
[prepared analysis SDK](decisions.md#execution-and-analysis-compatibility)
and never downloads dependencies or prepares a project.

## Distribution constraints

The Git package keeps `publish_to: none`. Ordinary installation requires no
Node, Flutter or C compiler. Archway ships no npm or Pub wrapper, custom
archive cache, updater, build hook, native assets, FFI bridge or asset override.

## Installed execution

The SDK-managed application must work in place without its source checkout.
Apply the same [command contract](../json/public-contract.md) and
[ordinary working-copy limits](decisions.md#physical-paths-and-identity)
as source execution. Preserve [exclusive initialization and residual paths](../json/public-contract.md#safe-init-including-partial-outcomes)
and [export overwrite checks](../json/public-contract.md#export-has-a-separate-transport)
in the installed executable. Captured streams alone cannot qualify this route.

## Required evidence

On Linux, macOS and Windows exercise Git install, update, reinstall and
uninstall. Run installed init, queries, prepared link-bearing check and
export with linked-policy reads and no Node or C compiler on PATH.
Record results and skips per host. Local installation proves only the
mechanism. Verify the exact remote descriptor after authorized publication.
Run from an unrelated path with spaces and Unicode while the disposable checkout,
installation source and resolution cache are unavailable. Verify exclusive
creation, link and nonregular rejection, revalidation and partial writes.
Windows evidence covers the launcher and referenced executable. Cleanup covers
direct children only. See the [CI procedure](../../tool/ci/README.md).

Require the installed root `archway` Git lock entry to match URL, ref, full
resolved commit and package version. CLI and JSON versions must agree.
Compare the peeled release tag before and after installation. Updates and
reinstalls must use the original candidate commit.
