import 'dart:convert';
import 'dart:io';

import '../support/json_values.dart';

Map<String, Object?> readContractJson(Directory directory, String file) =>
    jsonObject(jsonDecode(File('${directory.path}/$file').readAsStringSync()));
