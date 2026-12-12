# Dart package delivery contract

Archway is a Dart executable package distributed as a preview through Git,
not pub.dev (`publish_to: none`). Current source accepts version 2 policies with
local layers and emits public JSON schema version 2 independently of
the package release version.

## One installation route

The [README installation instructions](../../README.md#install) own the
selected Git descriptor for the immutable v0.2.0 preview. Its historical
installation guidance uses Dart 3.13.3 or 3.14.0; it accepts policy1, emits
JSON1 and has no `subsystem` command.

Current source revisions require a stable Dart SDK satisfying their root pubspec
execution constraint. They admit analysis SDKs by verified stable identity and
the bundled analyzer's language capability under
[compatibility decisions](decisions.md), independently of the manifest's CLI
execution range. Historical release compatibility and finite fixture/platform
measurements are not a current SDK allowlist.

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
See the [export decision](../json/decision.md#export-has-a-separate-transport) for selected-policy
overwrite admission. Distinct ordinary outputs, including unrelated hardlinks,
are still overwritten in place. Created paths are left in place after init
failure and reported for manual recovery.

These checks assume an ordinary working copy. They do not guarantee protection
against concurrent path replacement, handle-relative no-follow writes, exact raw
OS link-byte interpretation or an atomic filesystem snapshot. The previous
private ABI/assets are removed, with no replacement public API or asset override.
Initialization creates a version 2 policy with an empty subsystem list. Current
sources require tag-free YAML under the
[parser rules](../json/decision.md#policy-shape-and-parser-rules). Optional parents
express containment. Ownership and permissions come from module declarations.
Node details expose actual ancestry. Optional layers partition immediate children
with local ordered groups: first-to-later/equal branch rank at the LCA constrains,
but never grants, direct permission; file access also needs exact public.
Layer denial precedes private-target denial, after missing direct grants. Layer
names are local, with no inheritance or transitive expansion. The subsystem
command returns the complete sorted catalogue or immediate ID context, with
typed children and local layer groups. A flat policy has an empty catalogue.
Mermaid remains flat and labels declared allows before layer restrictions,
including an empty subsystem list. The installed-command workflow qualifies the
candidate on the actual installation route.
The current CLI defaults to JSON schema_version 2 for ordinary results, including
early failures and init, and uses JSON2 for export diagnostics. Only validate and
check additionally accept explicit `--format text` for human-readable operational
results on stdout with the same completed status, diagnostics and exit. Usage
errors remain JSON; help/version and Mermaid export stay separate. Source and
captured-stream observations do not establish this installed route: the
installed-command workflow must qualify the actual candidate and host.
Strict JSON consumers must update version handling and field validation to the
[public JSON contract](../json/decision.md#transport-and-versioning) before
upgrading, or stay on the pinned preview for JSON1. Public schema and package
release versions are independent; this change does not publish or authorize a
new release.
There is one current JSON writer, with no compatibility flag or automatic policy
migration. Legacy init outcome and diagnostic names remain; `rolled_back` means no created path remains after
failure, rather than automatic removal. Consumers relying on the retired filesystem guarantees must account for this
behavior change before updating.

## Required evidence

The package workflow runs automated checks on Linux, macOS and Windows CI
runners. Record each run's actual host, passes, failures and skips. Release
acceptance does not require a separate manual matrix of OS versions or
filesystems.

In CI, run actual SDK Git installation, init writes, prepared
link-bearing Dart check, queries and Mermaid export from an unrelated directory
with spaces/Unicode. Make the disposable original checkout, installation
source and resolution cache unavailable during the shared command probe; keep
the maintenance harness and its external hosted dependencies outside them. The
live maintainer checkout is not moved. Remove Node/C compilers from PATH.
Verify update, reinstall and uninstall. Exercise the SDK-managed installation in
place, including linked-policy reads; the SDK owns the bundle layout. Retain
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
The exact installed SDK bundle must retain a root `archway` Git lock record with
matching URL/ref, full resolved commit and package version. Version output and
public JSON tool versions must agree. Release tag checks compare the remote
peeled commit before and after installation. Lifecycle updates and reinstalls
use the original candidate commit, not a synthetic commit with matching files.

Explicit installation trusts the selected SDK and executable. It is not a
sandbox against someone who can modify them.
