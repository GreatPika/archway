import 'dart:io';

import 'package:archway/src/adapters/guarded_node/guarded_process.dart';
import 'package:archway/src/adapters/typescript/admission.dart';
import 'package:archway/src/observations/guarded_inputs.dart';
import 'package:archway/src/runtime/runtime_process.dart';
import 'package:archway/src/setup/typescript_component.dart';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

// Run against a built component and a system Node executable.
// The hostile entry lives only in the disposable copy.
// Keep the isolated build, reachable denied operations and real control together.
// Moving setup to shared support would expose the hostile entry to other suites.
// ignore: source-lines-of-code, halstead-volume, maintainability-index
Future<void> main() async {
  final node = Platform.environment['ARCHWAY_TEST_NODE']!;
  if (Platform.environment['ARCHWAY_TEST_COMPONENT'] case final String path) {
    final tool = GuardedProcess(
      RuntimeProcesses(null, null),
      node,
      path,
      _digests(path),
    );
    await preflightNode(tool, Platform.environment['NODE_PATH']!, requiredNode);
    final result = await tool.run(
      NodePhase.admission,
      GuardedInputs(Platform.environment['NODE_PATH']!),
    );
    stdout.write(result);
    return;
  }
  late String root, component, base;
  late GuardedProcess tool;
  late GuardedInputs inputs;
  late Map<String, String> digests;
  late File source, missing;
  late Link alias;

  setUp(() {
    final temp = Directory.systemTemp.createTempSync();
    addTearDown(() => temp.deleteSync(recursive: true));
    base = temp.resolveSymbolicLinksSync();
    root = Directory(p.join(base, 'repo')).createSyncAndResolve();
    component = Directory(p.join(base, 'store', 'component'))
        .createSyncAndResolve();
    source = File(p.join(root, 'a.ts'))
      ..writeAsStringSync('export const a = 1');
    missing = File(p.join(root, 'b.ts'));
    alias = Link(p.join(root, 'alias'))..createSync('a.ts');
    File(p.join(root, 'tsconfig.json')).writeAsStringSync(
      '{"files":["a.ts"],"compilerOptions":{"module":"NodeNext"}}',
    );
    File(p.join(root, 'package.json'))
        .writeAsStringSync('{"name":"p","version":"1.0.0"}');
    for (final f in Directory(
      'tool/typescript/build',
    ).listSync().whereType<File>()) {
      f.copySync(p.join(component, p.basename(f.path)));
    }
    digests = {};
    inputs = typeScriptInputs(root);
    tool = GuardedProcess(
      RuntimeProcesses(null, null),
      node,
      component,
      digests,
    );
  });
  void seal() {
    digests.addAll(_digests(component));
  }

  void prepare(String script) {
    File(p.join(component, 'admission.cjs')).writeAsStringSync('''
const fs=require("fs")
exports.run=({root,data})=>{
 const local=name=>require("path").join(root,name)
 const a=local("a.ts"), b=local("b.ts")
 $script
}
''');
    seal();
  }

  Future<Object?> run([Object? data]) =>
      tool.run(NodePhase.admission, inputs, data: data);
  test('a plain guard refuses ancestor type searches', () async {
    inputs = GuardedInputs(root);
    prepare('fs.statSync(data,{throwIfNoEntry:false})');
    await run(p.join(base, 'node_modules', '@types'));
    expect(inputs.accepted, isFalse);
  });
  test(
    'type searches stop before ancestor node_modules and replay locally',
    () async {
      final outside = Directory(p.join(base, 'node_modules'))..createSync();
      Directory(p.join(outside.path, '@types')).createSync();
      final local = Directory(p.join(root, 'node_modules', '@types'))
        ..createSync(recursive: true);
      // Exercise directory metadata beyond a small inline Windows index.
      for (var i = 0; i < 16; i++) {
        File(p.join(local.path, 'module_$i.d.ts')).createSync();
      }
      prepare('''
const path=require("path")
const options={throwIfNoEntry:false}
for(let dir=path.dirname(root);;dir=path.dirname(dir)){
  const modules=path.join(dir,"node_modules")
  if(fs.statSync(modules,options)!==undefined)return false
  if(fs.statSync(path.join(modules,"@types"),options)!==undefined)return false
  if(dir===path.dirname(dir))break
}
const types=path.join(root,"node_modules","@types")
if(fs.statSync(types+"/./css",options)!==undefined)return false
const dir=fs.statSync(types+"/",options)
return [dir.isDirectory(),dir.size,dir.mode & 511,dir.mtimeMs]
''');
      final observed = await run() as List<Object?>;
      expect(observed.first, isTrue);
      outside.deleteSync(recursive: true);
      expect(
        inputs.recheck(),
        isEmpty,
        reason: 'Node $observed, Dart ${local.statSync()}',
      );
      local.deleteSync(recursive: true);
      expect(inputs.recheck(), contains(local.path));
    },
  );
  test(
    'type searches stay local when the root is named node_modules',
    () async {
      final modules = p.join(root, 'node_modules');
      final types = Directory(p.join(modules, '@types'))
        ..createSync(recursive: true);
      inputs = typeScriptInputs(modules);
      prepare('return fs.statSync(data,{throwIfNoEntry:false}).isDirectory()');
      expect(await run(types.path), isTrue);
      expect(inputs.recheck(), isEmpty);
      types.deleteSync();
      expect(inputs.recheck(), contains(types.path));
    },
  );
  for (final nanos in [1798590651388999936, 1798590651999999936]) {
    test('replays stat just below a millisecond at ${nanos}ns', () async {
      // Dart's setter only accepts whole milliseconds. Keep the low bits.
      final stamp = await Process.run(
        Platform.isWindows ? 'python' : 'python3',
        [
          '-c',
          'import os,sys; os.utime(sys.argv[1], ns=($nanos, $nanos))',
          source.path,
        ],
      );
      expect(stamp.exitCode, 0, reason: stamp.stderr.toString());
      final modified = source.lastModifiedSync();
      prepare('return fs.statSync(a).isFile() && fs.lstatSync(a).isFile()');
      expect(await run(), isTrue);
      expect(inputs.recheck(), isEmpty);
      source.setLastModifiedSync(modified.add(const Duration(milliseconds: 1)));
      expect(inputs.recheck(), contains(source.path));
    });
  }
  for (final target in ['missing', 'refused']) {
    test('readlink returns "$target" and detects removal', () async {
      alias.updateSync(target);
      prepare('return fs.readlinkSync(local("alias"))');
      expect(await run(), target);
      expect(inputs.recheck(), isEmpty);
      alias.deleteSync();
      expect(inputs.recheck(), contains(alias.path));
    });
  }
  test('stock index writes once and replays actual reads', () async {
    source.writeAsStringSync(
      '/// <reference types="pkg" />\nexport const a = Promise.resolve(1)',
    );
    // Force the stock progress interval without depending on machine speed.
    for (final name in ['b', 'c', 'd']) {
      File(p.join(root, '$name.ts')).writeAsStringSync('export {}');
    }
    File(p.join(root, 'tsconfig.json')).writeAsStringSync(
      '{"include":["*.ts"],"compilerOptions":{"module":"NodeNext"}}',
    );
    final index = File(p.join(component, 'index.cjs'));
    index.writeAsStringSync(
      'let clock=0; Date.now=()=>clock+=2000;\n${index.readAsStringSync()}',
    );
    seal();
    final output = File(p.join(base, 'index.scip'));
    await tool.run(
      NodePhase.indexing,
      inputs,
      output: output.path,
      data: p.join(root, 'tsconfig.json'),
    );
    expect(output.lengthSync(), greaterThan(0));
    expect(inputs.accepted, isTrue);
    expect(inputs.recheck(), isEmpty);
    source.writeAsStringSync('export const a = 2');
    expect(inputs.recheck(), contains(source.path));
  });
  test('refuses an existing index before writing', () async {
    seal();
    final output = File(p.join(base, 'index.scip'))..writeAsStringSync('keep');
    await tool.run(
      NodePhase.indexing,
      inputs,
      output: output.path,
      data: p.join(root, 'tsconfig.json'),
    );
    expect(output.readAsBytesSync(), 'keep'.codeUnits);
    expect(inputs.accepted, isFalse);
  });
  test('startup closes inherited lookup and preload variables', () async {
    final preload = File(p.join(root, 'preload.cjs'))
      ..writeAsStringSync('globalThis.poisoned=true');
    final module = preload.path.replaceAll(p.separator, '/');
    final poison = {'NODE_PATH': root, 'NODE_OPTIONS': '--require="$module"'};
    final positive = await Process.run(node, [
      '-p',
      'globalThis.poisoned',
    ], environment: poison);
    expect(positive.exitCode, 0, reason: positive.stderr.toString());
    expect(positive.stdout.toString().trimRight(), 'true');
    prepare(
      'return globalThis.poisoned || Object.keys(process.env).length > 0',
    );
    final guarded = await Process.run(
      p.join(
        p.dirname(Platform.resolvedExecutable),
        Platform.isWindows ? 'dart.exe' : 'dart',
      ),
      ['--suppress-analytics', 'run', 'test/typescript_guard_test.dart'],
      environment: {...poison, 'ARCHWAY_TEST_COMPONENT': component},
    );
    expect(guarded.exitCode, 0, reason: guarded.stderr.toString());
    expect(guarded.stdout, 'false');
  });
  test('a directory suffix on a link cannot invent a file', () async {
    alias.updateSync('a.ts${p.separator}');
    expect(File(alias.path).existsSync(), isFalse);
    prepare('try { fs.readFileSync(local("alias")) } catch {}');
    await run();
    expect(inputs.accepted, isFalse);
  });
  test('changed verified code cannot start', () async {
    prepare('return 1');
    File(p.join(component, 'admission.cjs'))
        .writeAsStringSync('exports.run=()=>2');
    await expectLater(run(), throwsFormatException);
  });
  for (final operation in [
    'fs.statSync(data)',
    'fs.existsSync(data)',
    'fs.statSync(require("path").join(data,"@types","pkg"),{throwIfNoEntry:false})',
    'fs.statSync(data,{throwIfNoEntry:false,other:true})',
    'fs.statSync(require("path").join(data,"pkg"),{throwIfNoEntry:false})',
    'fs.statSync(local("node_modules"),{throwIfNoEntry:false})',
    'fs.statSync(a+"/")',
    'fs.statSync(root+"/missing/../a.ts")',
    'process.stdout.write(".")',
    'fs.openSync(a,"r")',
    'fs.createReadStream(a)',
    'fs.readFile(a,()=>{})',
    'fs.watch(a).close()',
    'fs.statSync(a,{other:true})',
    'fs.realpathSync.native(local("alias"))',
    'fs.readFileSync(local("alias"))',
    'require(local("plugin.cjs"))',
    'require("child_process").execFileSync(process.execPath,["--version"])',
    'require("worker_threads")',
    'require("zlib")',
    'require("net")',
    'require("fs/promises")',
  ]) {
    test('caught denial sticks for $operation', () async {
      final outside = Directory(p.join(base, 'node_modules'))..createSync();
      alias.updateSync(p.join('..', 'secret'));
      File(p.join(base, 'secret')).writeAsStringSync('outside');
      Link(p.join(root, 'node_modules')).createSync(outside.path);
      File(p.join(root, 'plugin.cjs')).writeAsStringSync('module.exports=1');
      prepare('try { $operation } catch {} return 1');
      await run(outside.path);
      expect(inputs.accepted, isFalse);
    });
  }
  test(
    'replays misses, directory kinds and identical-byte retargets together',
    () async {
      final dir = Directory(p.join(root, 'dir'))..createSync();
      final item = File(p.join(dir.path, 'child'))..createSync();
      source.copySync(p.join(root, 'copy'));
      prepare('''
fs.statSync(b,{throwIfNoEntry:false})
fs.readdirSync(local("dir"),{withFileTypes:true})
fs.readFileSync(local("alias"))
fs.realpathSync.native(local("alias"))
fs.readlinkSync(local("alias"))
''');
      await run();
      expect(inputs.accepted, isTrue);
      expect(inputs.recheck(), isEmpty);
      missing.createSync();
      item.deleteSync();
      Directory(item.path).createSync();
      alias.updateSync('copy');
      final affected = unorderedEquals([missing.path, dir.path, alias.path]);
      expect(inputs.recheck(), affected);
      missing.deleteSync();
      Directory(item.path).deleteSync();
      item.createSync();
      alias.updateSync('a.ts');
      expect(inputs.recheck(), affected);
    },
  );
  test('a restored negative lookup stays conflicted across phases', () async {
    prepare('return fs.existsSync(b)');
    expect(await run(), isFalse);
    missing.createSync();
    await run();
    missing.deleteSync();
    await run();
    expect(inputs.accepted, isFalse);
    expect(inputs.recheck(), contains(missing.path));
  });
}

extension on Directory {
  String createSyncAndResolve() {
    createSync(recursive: true);
    return resolveSymbolicLinksSync();
  }
}

Map<String, String> _digests(String component) => {
  for (final file in Directory(component).listSync().whereType<File>())
    p.basename(file.path): sha256.convert(file.readAsBytesSync()).toString(),
};
