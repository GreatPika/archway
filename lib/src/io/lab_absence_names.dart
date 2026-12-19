import 'dart:ffi';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'lab_linux_library.dart';

final labAbsenceStats = labLinuxStats;
final labAbsenceReader= _NamesLab.create();
final _clock = Stopwatch()..start();
int _standard=0,_native=0,_standardTicks=0,_nativeTicks=0,_nativeResults=0,_declines=0;
typedef _NativeNames=Int32 Function(Pointer<Uint8>,Pointer<Uint8>);
typedef _Names=int Function(Pointer<Uint8>,Pointer<Uint8>);
typedef _Message=Pointer<Uint8> Function(int);
String labAbsenceResult()=>
 'dart=$_standard dart_seconds=${_standardTicks/_clock.frequency} '
 'native=$_native native_seconds=${_nativeTicks/_clock.frequency} results=$_nativeResults declines=$_declines';
T labAbsenceTime<T>(bool useNative,T Function() list) {
 if(!labAbsenceStats)return list();
 final at=_clock.elapsedTicks;
 try{return list();}finally{
  final spent=_clock.elapsedTicks-at;
  if(useNative){_native++;_nativeTicks+=spent;}else{_standard++;_standardTicks+=spent;}
 }
}

class _NamesLab {
 static const _stride=260;
 static const _maximum=256;
 final _Names _read;
 final _Message _message;
 final Pointer<Uint8> _rootAddress;
 final Pointer<Uint8> _outAddress;
 late final Uint8List _root=_rootAddress.asTypedList(1024);
 late final Uint8List _out=_outAddress.asTypedList(_stride*_maximum);
 _NamesLab(this._read,this._message,this._rootAddress):_outAddress=_rootAddress+1024;

 static _NamesLab? create(){
  final library=labLinuxLibrary;
  if(library==null || IOOverrides.current!=null) return null;
  try{
   final f=library.lookupFunction<_NativeNames,_Names>('fused_absence_inventory');
   final libc=DynamicLibrary.process();
   final msg=libc.lookupFunction<Pointer<Uint8> Function(Int32),_Message>('strerror');
   final alloc=libc.lookupFunction<Pointer<Uint8> Function(Size),Pointer<Uint8> Function(int)>('malloc');
   final root=alloc(1024+_maximum*_stride);
   return root==nullptr?null:_NamesLab(f,msg,root);
  }on ArgumentError{return null;}
 }
 List<String>? names(String parent){
  if(IOOverrides.current!=null || parent.length<2 || parent.length>=1024 ||
      parent.codeUnitAt(0)!=47 || parent.endsWith('/'))return null;
  for(var i=0;i<parent.length;i++){
   final c=parent.codeUnitAt(i);
   if(c<32 || c>126)return null;
   _root[i]=c;
  }
  _root[parent.length]=0;
  final count=_read(_rootAddress,_outAddress);
  if(count==-10001){if(labAbsenceStats)_declines++;return null;}
  if(count<0){
   final code=-count;
   final message=_message(code);
   final bytes=<int>[];
   if(message!=nullptr){
    for(var i=0;i<256 && message[i]!=0;i++){bytes.add(message[i]);}
   }
   throw FileSystemException('Directory listing failed',parent,
       OSError(utf8.decode(bytes,allowMalformed:true),code));
  }
  if(labAbsenceStats)_nativeResults++;
  return List.generate(count,(i){
   final row=i*_stride;
   return String.fromCharCodes(_out,row+4,row+4+_out[row]);
  },growable:false);
 }
}
