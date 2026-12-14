import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import 'json_values.dart';

// The unreferenced external library is listed synchronously by owner discovery
// after its clock starts. All other native operations are forwarded unchanged.
class PartOwnerInventoryDelay {
  final String path;
  int listings = 0;

  PartOwnerInventoryDelay(Directory external)
    : path = p.normalize(p.join(external.path, 'lib'));

  Future<T> run<T>(Future<T> Function() action) => IOOverrides.runZoned(
    action,
    createDirectory: (requested) {
      final native = Zone.root.run(() => Directory(requested));
      return p.normalize(requested) == path
          ? _DelayedInventoryDirectory(native, this)
          : native;
    },
  );

  void beforeListing() {
    listings++;
    if (listings == 1) sleep(const Duration(seconds: 121));
  }
}

// A native Directory proxy preserves every operation except one sync inventory
// delay. The Directory interface requires these native forwarding methods.
// Keeping them on one proxy preserves the full boundary without dynamic fallback.
// ignore: number-of-methods, response-for-class
class _DelayedInventoryDirectory implements Directory {
  final Directory native;
  final PartOwnerInventoryDelay delay;
  _DelayedInventoryDirectory(this.native, this.delay);

  @override
  String get path => native.path;
  @override
  Uri get uri => native.uri;
  @override
  Directory get parent => native.parent;
  @override
  Directory get absolute => native.absolute;
  @override
  bool get isAbsolute => native.isAbsolute;
  @override
  Future<bool> exists() => native.exists();
  @override
  bool existsSync() => native.existsSync();
  @override
  Future<Directory> create({bool recursive = false}) =>
      native.create(recursive: recursive);
  @override
  void createSync({bool recursive = false}) =>
      native.createSync(recursive: recursive);
  @override
  Future<Directory> createTemp([String? prefix]) => native.createTemp(prefix);
  @override
  Directory createTempSync([String? prefix]) => native.createTempSync(prefix);
  @override
  Future<String> resolveSymbolicLinks() => native.resolveSymbolicLinks();
  @override
  String resolveSymbolicLinksSync() => native.resolveSymbolicLinksSync();
  @override
  Future<Directory> rename(String newPath) => native.rename(newPath);
  @override
  Directory renameSync(String newPath) => native.renameSync(newPath);
  @override
  Future<FileStat> stat() => native.stat();
  @override
  FileStat statSync() => native.statSync();
  @override
  Future<FileSystemEntity> delete({bool recursive = false}) =>
      native.delete(recursive: recursive);
  @override
  void deleteSync({bool recursive = false}) =>
      native.deleteSync(recursive: recursive);
  @override
  Stream<FileSystemEvent> watch({
    int events = FileSystemEvent.all,
    bool recursive = false,
  }) => native.watch(events: events, recursive: recursive);
  @override
  Stream<FileSystemEntity> list({
    bool recursive = false,
    bool followLinks = true,
  }) => native.list(recursive: recursive, followLinks: followLinks);
  @override
  List<FileSystemEntity> listSync({
    bool recursive = false,
    bool followLinks = true,
  }) {
    // Observation hashing uses followLinks: false. Delay only analyzer's actual
    // external package inventory, reached after owner discovery starts.
    if (followLinks) delay.beforeListing();
    return native.listSync(recursive: recursive, followLinks: followLinks);
  }
}

Future<Directory> createExternalBudgetPackage(int fileCount) async {
  final external = await Directory.systemTemp.createTemp('archway-budget-');
  final lib = await Directory('${external.path}/lib').create();
  await File('${external.path}/pubspec.yaml').writeAsString(
    'name: budget_package\nenvironment:\n  sdk: ">=3.13.0 <4.0.0"\n',
  );
  for (var i = 0; i < fileCount; i++) {
    File('${lib.path}/c${i.toString().padLeft(6, '0')}.dart').createSync();
  }
  return external;
}

Future<void> selectBudgetPackage(Directory root, Directory external) async {
  final config = File('${root.path}/.dart_tool/package_config.json');
  final content = jsonObject(jsonDecode(await config.readAsString()));
  jsonObjects(content['packages']).add({
    'name': 'budget_package',
    'rootUri': external.uri.toString(),
    'packageUri': 'lib/',
    'languageVersion': '3.13',
  });
  await config.writeAsString(jsonEncode(content));
}
