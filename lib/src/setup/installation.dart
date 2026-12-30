import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import 'component.dart';

Future<void> installComponent(
  Component release,
  Directory store,
  String root, {
  File? offline,
}) async {
  final target = release.destination(store, root);
  if (release.installed(target)) return;
  final bytes = offline == null
      ? await _download(release)
      : await _local(offline, release.size);
  if (sha256.convert(bytes).toString() != release.digest) {
    throw const FormatException('component digest mismatch');
  }
  store.createSync(recursive: true);
  final stage = store.createTempSync('.stage-');
  try {
    _extract(release, bytes, stage);
    if (!release.installed(stage)) throw const FormatException('missing stage');
    _publish(release, target, stage);
  } finally {
    if (stage.existsSync()) stage.deleteSync(recursive: true);
  }
}

Future<Uint8List> _local(File file, int size) {
  if (FileSystemEntity.typeSync(file.path, followLinks: false) !=
          FileSystemEntityType.file ||
      file.lengthSync() != size) {
    throw const FormatException('invalid local archive');
  }
  return _receive(file.openRead(), size);
}

Future<Uint8List> _download(Component release) async {
  final client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 30)
    ..autoUncompress = false;
  try {
    final uri = Uri.https(
      'github.com',
      '/GreatPika/archway/releases/download/${release.name}-${release.digest}/${release.name}.bin',
    );
    var response = await _get(client, uri);
    if (response.isRedirect) {
      final next = Uri.parse(
        response.headers.value(HttpHeaders.locationHeader) ?? '',
      );
      if (next.scheme != 'https' ||
          next.host != 'release-assets.githubusercontent.com' ||
          next.port != 443) {
        throw const FormatException('unexpected asset origin');
      }
      response = await _get(client, next);
    }
    if (response.statusCode != HttpStatus.ok) {
      throw HttpException('release HTTP ${response.statusCode}');
    }
    return await _receive(response, release.size);
  } finally {
    client.close(force: true);
  }
}

Future<HttpClientResponse> _get(HttpClient client, Uri uri) async {
  final request = await client.getUrl(uri);
  request.followRedirects = false;
  return request.close().timeout(const Duration(seconds: 30));
}

Future<Uint8List> _receive(Stream<List<int>> input, int size) async {
  final bytes = Uint8List(size);
  var offset = 0;
  await for (final chunk in input.timeout(const Duration(seconds: 30))) {
    if (chunk.length > size - offset) {
      throw const FormatException('oversized archive');
    }
    bytes.setAll(offset, chunk);
    offset += chunk.length;
  }
  if (offset != size) throw const FormatException('short archive');
  return bytes;
}

// Flat concatenation. Only the CLI can supply names, offsets and sizes.
void _extract(Component release, Uint8List bytes, Directory stage) {
  var offset = 0;
  for (final entry in release.files.entries) {
    final end = offset + entry.value.$1;
    if (!RegExp(r'^[A-Za-z0-9_-][A-Za-z0-9._-]*$').hasMatch(entry.key) ||
        end < offset ||
        end > bytes.length) {
      throw const FormatException('invalid component entry');
    }
    File(p.join(stage.path, entry.key))
      ..createSync(exclusive: true)
      ..writeAsBytesSync(Uint8List.sublistView(bytes, offset, end));
    offset = end;
  }
  if (offset != bytes.length) {
    throw const FormatException('trailing archive bytes');
  }
}

void _publish(Component release, Directory target, Directory stage) {
  final file = File('${target.path}.lock');
  final type = FileSystemEntity.typeSync(file.path, followLinks: false);
  if (type != FileSystemEntityType.notFound &&
      type != FileSystemEntityType.file) {
    throw const FormatException('unsafe component lock');
  }
  final lock = file.openSync(mode: FileMode.append);
  try {
    lock.lockSync(FileLock.blockingExclusive);
    if (release.installed(target)) return;
    try {
      stage.renameSync(target.path);
    } on FileSystemException {
      // POSIX record locks are process-wide. A sibling isolate can win.
      if (!release.installed(target)) rethrow;
    }
  } finally {
    lock.closeSync();
  }
}
