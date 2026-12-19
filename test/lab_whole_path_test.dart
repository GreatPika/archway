import 'dart:io';

import 'package:archway/src/io/lab_whole_path.dart';
import 'package:archway/src/io/physical_paths.dart';
import 'package:test/test.dart';

void main() {
  test('plus extends ordinary segments only', () {
    const added=['/path/package-1.0.0+1','/+/file','/x/.+'];
    for(final path in added) {
      expect(labWholePathSpelling(path,plus:false),isFalse);
      expect(labWholePathSpelling(path,plus:true),isTrue);
    }
    for(final path in ['/a+/../x','/a+/./x','/a+//x','a+/x','/a+/', '/é+/x']) {
      expect(labWholePathSpelling(path,plus:true),isFalse);
    }
  });
  test('a subsequent absence cannot turn a prior native refusal into success', () {
    const path='/detached/file';
    final missing=TerminalAbsent(path,const [],(path:'/detached',names:const []));
    expect(labCorroborateWholePath(-2,path,missing),same(missing));
    for(final errno in [5,13,20,40]) {
      expect(
        () => labCorroborateWholePath(-errno,path,missing),
        throwsA(isA<FileSystemException>().having(
          (error) => error.osError?.errorCode,'first errno',errno,
        )),
      );
    }
    final exists=PhysicalPathTrace(path,FileSystemEntityType.file,const []);
    expect(() => labCorroborateWholePath(-2,path,exists),throwsA(isA<FileSystemException>()));
  });
  test('facade reads a fresh route and preserves original evidence', () {
    final root=Directory.systemTemp.createTempSync('archway-whole-route-');
    final branch=Directory('${root.path}/original+1')..createSync();
    final alternate=Directory('${root.path}/alternate')..createSync();
    final file=File('${branch.path}/leaf')..writeAsStringSync('x');
    final lab=labWholePath!;
    try {
      void equal(String path) {
        final expected=PhysicalPaths.trace(path,forFileRead:true);
        final actual=lab.inspect(path,forFileRead:true);
        expect(actual.runtimeType,expected.runtimeType);
        expect(actual.path,expected.path);
        expect(actual.type,expected.type);
        expect(actual.hops,expected.hops);
        if(actual is PhysicalFileTrace && expected is PhysicalFileTrace) {
          expect(actual.readPath,expected.readPath);
        }
      }
      equal(branch.path);
      equal(file.path);
      file.deleteSync();
      equal(file.path);
      file.createSync();
      branch.renameSync('${root.path}/moved');
      final link=Link(branch.path)..createSync(alternate.path);
      File('${alternate.path}/leaf').createSync();
      equal(file.path);
      link.deleteSync();
      Directory('${root.path}/moved').renameSync(branch.path);
      equal(file.path);
      expect(Process.runSync('chmod',['000',branch.path]).exitCode,0);
      expect(() => PhysicalPaths.trace(file.path,forFileRead:true),throwsA(isA<FileSystemException>()));
      expect(() => lab.inspect(file.path,forFileRead:true),throwsA(isA<FileSystemException>()));
    } finally {
      Process.runSync('chmod',['700',branch.path]);
      root.deleteSync(recursive:true);
    }
  });
}
