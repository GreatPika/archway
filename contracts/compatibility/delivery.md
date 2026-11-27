# Dart package delivery contract

Archway 0.1.0 is a Dart executable package distributed as a qualified preview.
Policy and public schema versions remain 1. The package is not published to
pub.dev (`publish_to: none`).

## One installation route

With Dart SDK 3.13.3, install the root package through the SDK:

```sh
dart install 'archway@{git: {url: https://github.com/GreatPika/archway.git, ref: v0.1.0}}'
archway --help
```

The SDK accepts a pubspec Git descriptor. Dart owns dependency resolution,
AOT compilation, installation location and the generated command. Follow its
printed PATH instruction if needed. Repeating the command reinstalls the pinned
version; select a later authorized revision explicitly to update.
`dart uninstall archway` removes it. Installation may access Git/package hosts;
inspection never downloads dependencies or prepares a project.

There is no custom archive acquisition/cache protocol, npm/pub wrapper,
self-updater, Archway build hook, bundled filesystem library or C compiler step.
Git branch publication and registry publication are separate actions.

## Filesystem boundary and migration

The executable and repository test infrastructure use Dart without custom C/FFI
bridges. File operations use `dart:io`; root/package aliases use the SDK's decoded
link-target text and canonical paths. Stable included source aliases are refused,
while supported root and resolver aliases retain observation/revalidation rules.

Init reserves targets with `File.create(exclusive: true)` and subsequently opens
them for writing. Export requires explicit overwrite for existing outputs and
checks intermediate directory entries and final regular files before opening.
Ordinary hardlink overwrite semantics remain. Created paths are left in place
after init failure and reported for manual recovery.

These checks assume an ordinary working copy. They do not guarantee protection
against concurrent path replacement, handle-relative no-follow writes, exact raw
OS link-byte interpretation or an atomic filesystem snapshot. The previous
private ABI/assets are removed, with no replacement public API or asset override.
Policy and public JSON layouts/versions stay compatible. Legacy init outcome and
diagnostic names remain; `rolled_back` means no created path remains after
failure, rather than automatic removal. Existing policies need no migration;
consumers relying on the retired filesystem guarantees must account for this
behavior change before updating.

## Required evidence

Target cells remain Linux x64 Ubuntu 24.04/glibc, macOS arm64 macOS 15/APFS,
and Windows x64 Windows 11 24H2/NTFS. Other architectures and filesystems are
outside the measured envelope, even though no private ABI restricts execution.
A CI result identifies its actual OS; Windows Server is not Windows 11 evidence.

Before claiming a cell, run actual SDK Git installation, init writes, prepared
link-bearing Dart check, queries and Mermaid export from an unrelated directory
with spaces/Unicode. Hide the source checkout and remove Node/C compilers from
PATH. Verify update, reinstall and uninstall. Copy only the executable and verify
init, linked-policy reads, check and export without a companion library. Retain
exclusive-create conflicts, stable link/nonregular rejection, input revalidation
and partial/residual outcomes. Report skipped cases separately.

Windows checks validate the SDK batch launcher and its referenced executable,
then exercise that executable with the Dart process API. They do not claim
arbitrary batch/shell invocation acceptance. Test process cleanup owns direct
children, without custom Job Object or process-group guarantees.

Dart/Flutter contexts, no project-code execution, runtime absence/failure,
canonical paths and evidence revalidation retain separate gates. Local Git
installation proves the mechanism, not public hosted availability. After an
authorized publication, test the exact remote descriptor before claiming remote
install acceptance. No test authorizes a release, merge or registry publication.

Explicit installation trusts the selected SDK and executable. It is not a
sandbox against someone who can modify them.
