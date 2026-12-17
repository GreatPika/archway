# Dart package delivery contract

[Git installation](../../README.md#install) uses the selected revision and
[SDK constraint](../../pubspec.yaml). Dart manages resolution, AOT compilation
and the launcher. Installation trusts the SDK and package and may contact hosts.
[Inspection](decisions.md#execution-and-analysis-compatibility) stays offline.

Keep `publish_to: none`. Require no Node, Flutter or C compiler for installation.
Ship no wrapper, archive cache, updater, build hook, native assets, FFI bridge
or asset override. The installed executable must honor the [CLI contract](../json/public-contract.md)
and [filesystem limits](decisions.md#physical-paths-and-identity) without a checkout.

## Required evidence

Run [installed checks](../../tool/installed_package_smoke.dart) and the
[SDK lifecycle](../../tool/installation_lifecycle.dart) on every [CI host](../../.github/workflows/dart-package.yml).
Record skips. Verify actual writes, links, revalidation and residuals from an
unrelated Unicode path with spaces, without source, resolution cache, Node or
C compiler. On Windows verify both launcher and executable. Cleanup covers
direct children only.

Require the installed root `archway` Git lock entry to match URL, ref, full
resolved commit and package version. CLI and JSON versions must agree.
Local Git checks cannot establish remote identity. Verify the published URL
and compare the peeled release tag before and after installation. Updates and
reinstalls must use the original candidate commit.
