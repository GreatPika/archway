import 'resources.dart';
import '../../observations/physical_paths.dart';

DartOperationalFailure sdkMetadataFailure(
  String path,
  String detail, {
  bool flutter = false,
}) => DartOperationalFailure(
  'DART_SDK_METADATA_INVALID',
  'Dart runtime preparation: $detail Resource: ${observedFileUri(path)}.',
  [
    flutter
        ? 'Repair or prepare the selected stable Flutter SDK cache outside check before running check; check never runs Flutter launchers or preparation.'
        : 'Repair or reinstall the selected external Dart SDK before running check; check does not prepare SDK files.',
  ],
);

String readSdkMetadata(
  DartResources resources,
  String path, {
  bool flutter = false,
  String? sdkVersion,
}) {
  try {
    return resources.getFile(path).readAsStringSync();
  } on Object catch (error, stack) {
    if (!isDartInputReadFailure(error)) rethrow;
    Error.throwWithStackTrace(
      sdkMetadataFailure(
        path,
        '${sdkVersion == null ? '' : 'Selected Dart SDK version $sdkVersion. '}'
        '${safeDartFailure(error, 'SDK metadata read')}',
        flutter: flutter,
      ),
      stack,
    );
  }
}
