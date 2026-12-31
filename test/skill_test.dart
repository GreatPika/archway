import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:archway/src/cli/cli.dart';
import 'package:test/test.dart';
import 'package:crypto/crypto.dart';

import '../tool/validation/json_schema.dart';
import 'support/json_values.dart';

// These CLI scenarios share one temporary project lifecycle and envelope
// validator. Keep their independent filesystem assertions in the callbacks.
// ignore: source-lines-of-code, halstead-volume, maintainability-index
void main() {
  final schema = ContractSchema(
    jsonObject(
      jsonDecode(
        File('contracts/json/public-result.schema.json').readAsStringSync(),
      ),
    ),
  );
  late Directory root;
  late File skill;
  setUp(() {
    root = Directory.systemTemp.createTempSync('archway-skill-');
    skill = File('${root.path}/.agents/skills/archway/SKILL.md');
  });
  tearDown(() => root.deleteSync(recursive: true));

  Future<Map<String, Object?>> run(List<String> args, int expected) async {
    final out = StringBuffer(), err = StringBuffer();
    final code = await CLI().run([
      '--root',
      root.path,
      ...args,
    ], CliStreams(out, err));
    expect(code, expected, reason: out.toString());
    expect(err.toString(), isEmpty);
    final value = jsonObject(jsonDecode(out.toString()));
    expect(schema.errors(value), isEmpty);
    expect(value['policy_path'], isNull);
    expect(value['policy_hash'], isNull);
    return value;
  }

  test('sync installs guidance without reading or rewriting policy', () async {
    final policy = File('${root.path}/architecture.yaml')
      ..writeAsStringSync('keep');
    await run(['skill', 'sync', '--check'], 1);
    expect(skill.parent.existsSync(), isFalse);
    await run(['skill', 'sync'], 0);
    final content = skill.readAsStringSync();
    expect(content, startsWith('---\nname: archway\n'));
    expect(content, contains('allows [--policy PATH] --paths FROM TO'));
    expect(
      content,
      isNot(
        matches(
          RegExp(r'\b(dart|typescript|tsconfig)\b', caseSensitive: false),
        ),
      ),
    );
    await run(['skill', 'sync', '--check'], 0);
    await run(['skill', 'sync'], 0);
    expect(policy.readAsStringSync(), 'keep');
  });

  test(
    'init previews both files and refuses existing skill before writing',
    () async {
      final preview = await run(['init', '--dry-run'], 0);
      final files = jsonObjects(
        jsonObject(preview['payload'])['planned_files'],
      );
      expect(files.map((f) => f['path']), [
        'architecture.yaml',
        '.agents/skills/archway/SKILL.md',
      ]);
      expect(root.listSync(), isEmpty);
      await run(['init'], 0);
      expect(skill.readAsStringSync(), files.last['content']);
      await run(['skill', 'sync', '--check'], 0);
      final policy = File('${root.path}/architecture.yaml')..deleteSync();
      skill.writeAsStringSync('mine');
      await run(['init'], 2);
      expect(policy.existsSync(), isFalse);
      await run(['init', '--no-skill'], 0);
      expect(skill.readAsStringSync(), 'mine');
    },
  );

  test('sync protects edits and replaces only intact stale content', () async {
    await run(['skill', 'sync'], 0);
    final current = skill.readAsStringSync();
    skill.writeAsStringSync(current.replaceFirst('Run from', 'User edit'));
    await run(['skill', 'sync', '--check'], 1);
    await run(['skill', 'sync'], 1);
    expect(skill.readAsStringSync(), contains('User edit'));
    const old = '---\nname: archway\ndescription: Old skill\n---\n';
    final previous =
        '$old<!-- archway:sha256:${sha256.convert(utf8.encode(old))} -->\n';
    skill.writeAsStringSync(previous);
    await run(['skill', 'sync', '--check'], 1);
    expect(skill.readAsStringSync(), previous);
    await run(['skill', 'sync'], 0);
    expect(skill.readAsStringSync(), current);
    skill.writeAsStringSync(current.replaceAll('\n', '\r\n'));
    await run(['skill', 'sync', '--check'], 0);
  });

  test('custom skills directory stays inside the project', () async {
    for (final args in [
      ['skill', 'sync', '--dir', '../escape'],
      ['skill', 'sync', '--policy', 'other.yaml'],
      ['skill', 'delete'],
      ['init', '--check'],
      ['skill', 'sync', '--no-skill'],
    ]) {
      await run(args, 64);
    }
    await run(['skill', 'sync', '--dir', 'tools/skills'], 0);
    expect(skill.existsSync(), isFalse);
    expect(
      File('${root.path}/tools/skills/archway/SKILL.md').existsSync(),
      isTrue,
    );
    await run(['skill', 'sync', '--dir', '.'], 0);
    expect(File('${root.path}/archway/SKILL.md').existsSync(), isTrue);
  });

  test('linked skill parents and targets cannot redirect writes', () async {
    final other = Directory('${root.path}/other')..createSync();
    final link = Link('${root.path}/.agents')..createSync(other.path);
    await run(['init'], 2);
    expect(File('${root.path}/architecture.yaml').existsSync(), isFalse);
    await run(['skill', 'sync'], 2);
    expect(other.listSync(), isEmpty);
    link.deleteSync();
    skill.parent.createSync(recursive: true);
    Link(skill.path).createSync('${other.path}/absent');
    await run(['skill', 'sync'], 2);
    expect(other.listSync(), isEmpty);
  });

  test(
    'second write failure reports policy and failed skill for recovery',
    () async {
      final result = await runZoned(
        () => run(['init'], 2),
        zoneValues: {
          #archwayBootstrapFault: (String stage, String path) {
            if (stage == 'beforeWrite' && path.endsWith('SKILL.md')) {
              throw FileSystemException('skill failure', path);
            }
          },
        },
      );
      final payload = jsonObject(result['payload']);
      expect(payload['outcome'], 'partial');
      expect(payload['residual_paths'], [
        'architecture.yaml',
        '.agents/skills/archway/SKILL.md',
      ]);
      expect(skill.lengthSync(), 0);
    },
  );
}
