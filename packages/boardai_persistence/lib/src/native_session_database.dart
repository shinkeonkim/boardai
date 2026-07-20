import 'dart:io';

import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'drift_session_database.dart';

Future<SessionDatabase> openNativeSessionDatabase(
    {String fileName = 'boardai_sessions.sqlite'}) async {
  final dir = await getApplicationSupportDirectory();
  final file = File(p.join(dir.path, fileName));
  return SessionDatabase(NativeDatabase.createInBackground(file));
}
