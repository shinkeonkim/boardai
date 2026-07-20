import 'package:boardai_contracts/boardai_contracts.dart';
import 'package:boardai_persistence/boardai_persistence.dart';

Future<SessionStore> createSessionStore() async {
  final db = await openNativeSessionDatabase();
  return DriftSessionStore(db);
}
