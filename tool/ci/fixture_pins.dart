import 'dart:ffi';

// Official stable Flutter archives and their bundled Dart SDK.
const fixtureDartVersion = '3.14.3';
const fixtureFlutterVersion = '3.50.3';
const fixtureGitPackageName = 'path';
const fixtureGitUrl = 'https://github.com/dart-lang/core.git';
const fixtureGitPackageSubpath = 'pkgs/path';
const fixtureGitRef = '4d80610a878cdb3f9f10e6a16a2af6631251a3c6';
const fixtureCollectionVersion = '1.19.1';
const fixtureFlutterPins = <String, ({Abi abi, String archive, String sha256})>{
  'linux-x64': (
    abi: Abi.linuxX64,
    archive: 'stable/linux/flutter_linux_$fixtureFlutterVersion-stable.tar.xz',
    sha256: '2e33e549e2dc61593bad95296ca55da2bae072c2d84e9c010d80a982037364ce',
  ),
  'macos-arm64': (
    abi: Abi.macosArm64,
    archive:
        'stable/macos/flutter_macos_arm64_$fixtureFlutterVersion-stable.zip',
    sha256: '2a6c9fef5472d4edf8ca56ac32ba9b09220146c10e07ca219cd4b7d65cb981ae',
  ),
  'windows-x64': (
    abi: Abi.windowsX64,
    archive: 'stable/windows/flutter_windows_$fixtureFlutterVersion-stable.zip',
    sha256: '83e0f5179acbef95a2f01db609753820296834fb7b4e15907a425726fb9963b3',
  ),
};
