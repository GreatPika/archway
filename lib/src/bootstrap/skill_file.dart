import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

import '../io/file_output.dart';

const defaultSkillDirectory = '.agents/skills/';
const _marker = '<!-- archway:sha256:';

String _stamp(String body) =>
    '$body$_marker${sha256.convert(utf8.encode(body))} -->\n';

/// Only the CLI supplies a normalized root-relative directory with trailing slash.
class SkillFile {
  final String path;
  final String content;

  SkillFile(String body, {String directory = defaultSkillDirectory})
    : path = '${directory}archway/SKILL.md',
      content = _stamp(body);

  File target(String root, {required bool createParents}) {
    var parent = Directory(root);
    for (final name in path.split('/')..removeLast()) {
      parent = Directory('${parent.path}/$name');
      final type = FileSystemEntity.typeSync(parent.path, followLinks: false);
      if (type == FileSystemEntityType.notFound) {
        if (createParents) parent.createSync();
      } else if (type != FileSystemEntityType.directory) {
        throw FileSystemException(
          'Expected an ordinary directory',
          parent.path,
        );
      }
    }
    return File('${parent.path}/SKILL.md');
  }

  bool exists(String root) =>
      FileSystemEntity.typeSync(
        target(root, createParents: false).path,
        followLinks: false,
      ) !=
      FileSystemEntityType.notFound;

  String sync(String root, {required bool check}) {
    final file = target(root, createParents: false);
    final type = FileSystemEntity.typeSync(file.path, followLinks: false);
    if (type == FileSystemEntityType.notFound) {
      if (check) return 'missing';
      target(root, createParents: true).createSync(exclusive: true);
      writeFileOutput(file, content);
      return 'created';
    }
    if (type != FileSystemEntityType.file) {
      throw FileSystemException('Expected an ordinary skill file', path);
    }
    final state = _compare(file);
    if (state != 'outdated' || check) return state;
    _replace(file);
    return 'updated';
  }

  String _compare(File file) {
    // Treat arbitrary or oversized local files as user content. Preserve a
    // UTF-8 BOM as a local change, but accept Git's CRLF checkout conversion.
    if (file.lengthSync() > 65536) return 'modified';
    final bytes = file.readAsBytesSync();
    if (bytes.isEmpty || bytes.first != '-'.codeUnitAt(0)) return 'modified';
    final text = utf8
        .decode(bytes, allowMalformed: true)
        .replaceAll('\r\n', '\n');
    if (text == content) return 'current';
    final marker = text.lastIndexOf(_marker);
    if (marker < 0 || !text.startsWith('---\nname: archway\n')) {
      return 'modified';
    }
    return _stamp(text.replaceRange(marker, text.length, '')) == text
        ? 'outdated'
        : 'modified';
  }

  void _replace(File file) {
    final temporary = file.parent.createTempSync('.archway-');
    try {
      final next = File('${temporary.path}/SKILL.md')
        ..createSync(exclusive: true);
      writeFileOutput(next, content);
      next.renameSync(file.path);
    } finally {
      temporary.deleteSync(recursive: true);
    }
  }
}
