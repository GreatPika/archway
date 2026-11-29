import 'package:pub_semver/pub_semver.dart';
// The locked analyzer owns the language capability of its bundled parser.
// ignore: implementation_imports
import 'package:analyzer/src/dart/analysis/experiments.dart';

bool supportsDartSdkVersion(String version) {
  final sdk = Version.parse(version);
  return sdk.preRelease.isEmpty &&
      sdk.build.isEmpty &&
      supportsDartLanguageVersion(sdk.major, sdk.minor, version);
}

bool supportsDartLanguageVersion(int major, int minor, String sdkVersion) {
  final language = Version(major, minor, 0);
  return ((major == 2 && minor >= 12 && minor <= 19) || major == 3) &&
      language <= Version.parse(sdkVersion) &&
      language <= ExperimentStatus.currentVersion;
}
