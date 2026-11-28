# Standard Dart installation

The root pubspec declares the `archway` executable. Dart SDK 3.13.3 or 3.14.0 owns Git
package resolution, AOT compilation, install/update and uninstall. Use the
single command in the [delivery contract](../../contracts/compatibility/delivery.md).
There is no Archway-specific installer, build hook, bundled library or startup
repair.

Source execution and installed execution use the same Dart implementation.
The SDK-built executable works without its source checkout or a companion
library. Process fixtures can copy the executable alone. Filesystem behavior
follows the [Dart filesystem boundary](filesystem-io.md).

Inspection requires an externally prepared pinned Dart SDK. It does not execute
project wrappers, install dependencies, run generators or download an SDK.
Explicit installation is a trusted preparation action, separate from inspection.

On Windows the SDK generates a batch launcher. The installation checks validate
its exact pinned SDK template and existing executable target, then run that
executable through Dart's process API. This establishes bundle execution;
it does not certify arbitrary shell/batch invocation behavior.

Run `dart run tool/installed_package_smoke.dart --install-git REPOSITORY --ref REF`
with an isolated installation environment for the actual committed revision.
`tool/installation_lifecycle.dart` additionally exercises update, reinstall and
uninstall with the source checkout and Git cache checkouts unavailable. Local
Git fixtures prove the mechanism, not remote availability or a new release.
