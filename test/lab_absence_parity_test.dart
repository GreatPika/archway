import 'dart:io';
import 'package:archway/src/io/physical_paths.dart';
import 'package:test/test.dart';

void main(){
 test('missing evidence remains fresh across creation, Unicode, aliases and refusal',(){
  final scratch=Directory.systemTemp.createTempSync('absent-observed-');
  final root=Directory('${scratch.path}/parent')..createSync();
  final prefixes=PhysicalPathPrefixes();
  final file=File('${root.path}/missing');
  try{
   File('${root.path}/sibling').createSync();
   expect((PhysicalPaths.trace(file.path,prefixes:prefixes) as TerminalAbsent).parentInventory.names,['sibling']);
   file.createSync();
   expect(PhysicalPaths.trace(file.path,prefixes:prefixes).type,FileSystemEntityType.file);
   file.deleteSync();
   final special=File('${root.path}/é')..createSync();
   expect((PhysicalPaths.trace(file.path,prefixes:prefixes) as TerminalAbsent).parentInventory.names,contains('é'));
   special.deleteSync();
   final link=Link('${root.path}/link')..createSync(file.path);
   expect(()=>PhysicalPaths.trace(link.path,prefixes:prefixes),throwsA(isA<InvalidIntermediate>().having((e)=>e.targetFailure,'targetFailure',true)));
   expect(Process.runSync('chmod',['111',root.path]).exitCode,0);
   expect(()=>PhysicalPaths.trace(file.path,prefixes:prefixes),throwsA(isA<UnconfirmedAbsence>().having((e)=>e.osError?.errorCode,'errno',13)));
  }finally{Process.runSync('chmod',['700',root.path]);scratch.deleteSync(recursive:true);}
 });
}
