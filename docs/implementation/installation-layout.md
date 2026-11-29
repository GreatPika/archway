# Standard Dart installation

The root pubspec declares the `archway` executable and its CLI execution constraint.
A stable Dart SDK satisfying that constraint owns Git
package resolution, AOT compilation, install/update and uninstall. Use the
pinned installation command in the [README](../../README.md#install).
There is no Archway-specific installer, build hook, bundled library or startup
repair.

Source execution and installed execution use the same Dart implementation.
The installed application works without its source checkout. The SDK owns its
application bundle, whose layout depends on the SDK and host. Acceptance exercises
the installation in place. Filesystem behavior
follows the [Dart filesystem boundary](filesystem-io.md).

Inspection requires an externally prepared stable Dart SDK with verified identity
and language within the bundled analyzer's capability. This analysis admission
is separate from the manifest's CLI execution constraint and actual measured
SDK/platform acceptance. It does not execute
project wrappers, install dependencies, run generators or download an SDK.
Explicit installation is a trusted preparation action, separate from inspection.

On Windows the SDK generates a batch launcher. The installation checks validate
its exact pinned SDK template and existing executable target, then run that
executable through Dart's process API. This establishes bundle execution;
it does not certify arbitrary shell/batch invocation behavior.

## Identify the selected Git installation

Find the command your shell will actually invoke (for example, `command -v
archway` in a POSIX shell, or `Get-Command archway` in PowerShell). If it is a
Dart SDK launcher, follow it to the executable in its installed application
bundle. In the corresponding SDK-managed Git installation directory, read the
root `archway` entry in the installation's `pubspec.lock`. Its Git URL and
`ref` identify the requested source; `resolved-ref` gives the full installed
commit. Check the lock belonging to that launcher, not the working copy's lock
or an unrelated installation. The SDK's paths and launcher format depend on the
SDK and host; they are not an Archway public interface. Version text alone
cannot distinguish a preview from a source build with the same package version.

## Verify a candidate installation

Run `dart run tool/installed_package_smoke.dart --install-git REPOSITORY --ref REF
--expected-commit SHA` from the clean committed candidate and a prepared explicit
`PUB_CACHE`. Local repositories are snapshotted into a disposable installation
source. HTTPS Git URLs retain their exact descriptor; release tags must resolve
to SHA before and after the checks. The SDK bundle's root lock and package
manifest must agree with that descriptor, commit and version.

The smoke and `tool/installation_lifecycle.dart` share one isolated home/cache,
source staging and command probe implementation. The lifecycle installs a private
predecessor, then updates and reinstalls the original candidate commit, uninstalls
and installs it again. It does not substitute a new commit with an equal tree.

Required commands execute through a staged maintenance harness with no product
source mapping. The disposable original checkout, installation source and SDK
resolution cache are unavailable; the SDK-managed application bundle remains in
place. The maintainer's live checkout is never moved. Hosted harness dependencies
use a separate prepared driver cache. Ordinary process suites run separately
with their driver source available, so their evidence has that narrower scope.
Local Git fixtures prove the mechanism, not remote availability or a new release.
