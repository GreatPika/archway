import 'dart:io';

import 'package:archway/src/observations/observations.dart';
import 'package:archway/src/adapters/dart/lab_fused_inventory.dart';
import 'package:test/test.dart';

void main(){
  test('packed comparison uses a fresh complete scan on hits and misses', () {
    final root = Directory.systemTemp.createTempSync('packed-memo-');
    addTearDown(() => root.deleteSync(recursive: true));
    final f = File('${root.path}/entry')..createSync();
    final memo = LabPackedDirectoryMemo();
    ({bool filled,String? hash}) sample(ObservationInventory inv) =>
        labFused!.fillAndCompare(root.path,inv,memo);
    final first = ObservationInventory(root.path);
    final a = sample(first);
    expect(first.length,1);
    expect(a.hash,isNotNull);
    final repeated = ObservationInventory(root.path);
    expect(sample(repeated).hash,a.hash);
    expect(repeated.length,0,reason:'fresh identical native facts need no wrapping');
    f.deleteSync();
    Link(f.path).createSync('${root.path}/absent');
    final changed = ObservationInventory(root.path);
    expect(sample(changed).hash,isNot(a.hash));
    expect(changed.length,1);
    File('${root.path}/a-different-name').createSync();
    final added = ObservationInventory(root.path);
    expect(sample(added).filled,isTrue);
    expect(added.length,2);
  });
  test('native listing retains fresh path, kind and directory order',(){
    final root=Directory.systemTemp.createTempSync('archway-fused-pair-');
    final closed=Directory('${root.path}/closed')..createSync();
    ObservationInventory old(String dir){
      final a=ObservationInventory(dir);
      for(final entry in Directory(dir).listSync(followLinks:false)){
        a.add(entry,FileSystemEntity.typeSync(entry.path,followLinks:false));
      }
      return a;
    }
    ObservationInventory fast(String dir){
      final b=ObservationInventory(dir);
      if(!labFused!.fill(dir,b)) throw StateError('fixture must be eligible');
      return b;
    }
    void same(String path){
      final a=old(path), b=fast(path);
      expect(b.snapshot,a.snapshot);
      expect(b.completeHash(),a.completeHash());
    }
    try{
      final file=File('${closed.path}/x')..createSync();
      Directory('${closed.path}/d').createSync();
      Link('${closed.path}/other').createSync('${closed.path}/none');
      if(Process.runSync('mkfifo',['${closed.path}/pipe']).exitCode!=0){
        throw StateError('mkfifo refused');
      }
      same(closed.path);
      file.deleteSync();
      Link(file.path).createSync('${closed.path}/d');
      same(closed.path);
      File('${closed.path}/é').createSync();
      expect(labFused!.fill(closed.path,ObservationInventory(closed.path)),isFalse);
      for(final failure in [(path:'${root.path}/gone',errno:2)]){
        final matcher=throwsA(isA<FileSystemException>().having((e)=>e.osError?.errorCode,'errno',failure.errno));
        expect(()=>old(failure.path),matcher);
        expect(()=>fast(failure.path),matcher);
      }
      expect(Process.runSync('chmod',['000',closed.path]).exitCode,0);
      final denied=throwsA(isA<FileSystemException>().having((e)=>e.osError?.errorCode,'errno',13));
      expect(()=>old(closed.path),denied);
      expect(()=>fast(closed.path),denied);
    }finally{
      Process.runSync('chmod',['700',closed.path]);
      root.deleteSync(recursive:true);
    }
  });
}
