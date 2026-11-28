const supportedDartSdkVersions = {'3.13.3', '3.14.0'};

bool supportsDartLanguageVersion(int major, int minor, String sdkVersion) =>
    (major == 2 && minor >= 12 && minor <= 19) ||
    (major == 3 && minor <= int.parse(sdkVersion.split('.')[1]));
