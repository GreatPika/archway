import 'package:pub_semver/pub_semver.dart';
// The locked analyzer owns the language capability of its bundled parser.
// ignore: implementation_imports
import 'package:analyzer/src/dart/analysis/experiments.dart';

const _minimumDart2Minor = 12;
const _maximumDart2Minor = 19;

String get dartSdkSupportDescription =>
    'stable Dart 2.$_minimumDart2Minor–2.$_maximumDart2Minor or Dart 3 '
    'with language at most ${ExperimentStatus.currentVersion}';

String dartLanguageSupportDescription(String sdkVersion) =>
    '$dartSdkSupportDescription; selected SDK $sdkVersion';

bool supportsDartSdkVersion(String version) {
  final sdk = Version.parse(version);
  return sdk.preRelease.isEmpty &&
      sdk.build.isEmpty &&
      supportsDartLanguageVersion(sdk.major, sdk.minor, version);
}

bool supportsDartLanguageVersion(int major, int minor, String sdkVersion) {
  final language = Version(major, minor, 0);
  return ((major == 2 &&
              minor >= _minimumDart2Minor &&
              minor <= _maximumDart2Minor) ||
          major == 3) &&
      language <= Version.parse(sdkVersion) &&
      language <= ExperimentStatus.currentVersion;
}
