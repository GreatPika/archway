import 'dart:convert';
import 'dart:io';

import '../../tool/ci/source_identity.dart';

Future<void> main(List<String> args) async {
  print(jsonEncode(await sourceIdentity(Directory(args.single))));
}
