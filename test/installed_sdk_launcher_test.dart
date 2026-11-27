import 'package:test/test.dart';

import '../tool/installed_package_smoke.dart';

void main() {
  test('SDK batch template yields only its exact native target', () {
    const target = r'C:\owned café\bundle\bin\archway.exe';
    const script =
        '@ECHO OFF\nREM target_file_path_marker\n"$target" %*\nEXIT /B %ERRORLEVEL%\n';
    expect(sdkWindowsBundleTarget(script), target);
    expect(sdkWindowsBundleTarget(script.replaceAll('\n', '\r\n')), target);
    for (final bad in [
      script + 'echo extra\n',
      script + '\n',
      script.replaceFirst('REM', 'CALL'),
      script.replaceFirst(target, 'relative.exe'),
    ]) {
      expect(() => sdkWindowsBundleTarget(bad), throwsFormatException);
    }
  });
}
