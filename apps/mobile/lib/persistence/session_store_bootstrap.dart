import 'package:boardai_contracts/boardai_contracts.dart';

import 'session_store_bootstrap_io.dart'
    if (dart.library.js_interop) 'session_store_bootstrap_web.dart' as impl;

Future<SessionStore> createSessionStore() => impl.createSessionStore();
