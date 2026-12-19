import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

import '../../observations/observations.dart';

const _width=260;
const _cap=256;
typedef _Read=int Function(Pointer<Uint8>,Pointer<Uint8>);
typedef _NativeRead=Int32 Function(Pointer<Uint8>,Pointer<Uint8>);
final labFused = _LabFused.create();
final _stats = Platform.environment['ARCHWAY_LAB_FUSED_STATS']=='1';

class _LabFused {
  final _Read read;
  final Pointer<Uint8> raw;
  final Pointer<Uint8> packed;
  late final Uint8List _bytes=raw.asTypedList(1024);
  late final Uint8List _list=packed.asTypedList(_cap*_width);
  _LabFused(this.read,this.raw,this.packed);
  int positives=0, entries=0, declined=0;
  String get counts => 'positive=$positives entries=$entries declined=$declined';

  static _LabFused? create() {
    final env=Platform.environment;
    if(!Platform.isLinux || env['ARCHWAY_LAB_FUSED']!='1' ||
       env['ARCHWAY_LAB_FUSED_LIB']==null || IOOverrides.current!=null ||
       (env['DART_VM_OPTIONS']??'').isNotEmpty) return null;
    try {
      final r=DynamicLibrary.open(env['ARCHWAY_LAB_FUSED_LIB']!)
          .lookupFunction<_NativeRead,_Read>('fused_inventory');
      final calloc=DynamicLibrary.process().lookupFunction<
          Pointer<Uint8> Function(IntPtr,IntPtr),
          Pointer<Uint8> Function(int,int)>('calloc');
      final arena=calloc(1,1024+_cap*_width);
      if (arena==nullptr) return null;
      return _LabFused(r,arena,arena+1024);
    } on ArgumentError {
      return null;
    }
  }

  bool fill(String parent,ObservationInventory inventory) {
    if(IOOverrides.current!=null || parent.length<2 || parent.length>=1024 ||
       parent.codeUnitAt(0)!=47 || parent.endsWith('/')) return false;
    for(var i=0;i<parent.length;i++) {
      final c=parent.codeUnitAt(i);
      if(c<32 || c>126) return false;
      _bytes[i]=c;
    }
    _bytes[parent.length]=0;
    final count=read(raw,packed);
    if(count==-10001) {if(_stats)declined++;return false;}
    if(count<0) {
      throw FileSystemException('Directory listing failed',parent,
          OSError('Directory listing failed',-count));
    }
    if(_stats){positives++;entries+=count;}
    for(var i=0;i<count;i++) {
      final off=i*_width;
      final name=String.fromCharCodes(_list,off+4,off+4+_list[off]);
      final path='$parent/$name';
      final entry=switch(_list[off+1]) {
        2=>Directory(path),3=>Link(path),_=>File(path),
      };
      final type=switch(_list[off+2]) {
        2=>FileSystemEntityType.directory,3=>FileSystemEntityType.link,
        4=>FileSystemEntityType.file,5=>FileSystemEntityType.pipe,
        6=>FileSystemEntityType.unixDomainSock,_=>FileSystemEntityType.notFound,
      };
      inventory.add(entry,type);
    }
    return true;
  }
}
