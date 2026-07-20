import 'dart:convert';

import 'package:boardai_contracts/boardai_contracts.dart';
import 'package:boardai_mobile/game/session_coordinator.dart';
import 'package:boardai_persistence/boardai_persistence.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:splendor/splendor.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  Future<SplendorPlugin> loadedPlugin() async {
    binding.defaultBinaryMessenger.setMockMessageHandler(
      'flutter/assets',
      (message) async {
        final key = utf8.decode(message!.buffer.asUint8List());
        if (key.endsWith('splendor/manifest.json')) {
          const payload =
              '{"id":"splendor","name":{"ko":"스","en":"S"},"version":"0.1.0","minAppVersion":"0.1.0","playerRange":{"min":2,"max":4}}';
          return ByteData.view(Uint8List.fromList(utf8.encode(payload)).buffer);
        }
        return null;
      },
    );
    final plugin = SplendorPlugin();
    await plugin.ensureLoaded();
    return plugin;
  }

  test('AI-only session advances turns and persists to the store', () async {
    final plugin = await loadedPlugin();
    final store = InMemorySessionStore();
    final coord = SessionCoordinator(
      plugin: plugin,
      config: const SessionConfig(
        gameId: 'splendor',
        gameVersion: '0.1.0',
        seed: 1,
        seats: <SeatAssignment>[
          SeatAssignment(
              seat: 'N',
              kind: playerAi,
              personality: 'balanced',
              difficulty: 'easy'),
          SeatAssignment(
              seat: 'E',
              kind: playerAi,
              personality: 'balanced',
              difficulty: 'easy'),
        ],
      ),
      store: store,
      sessionId: 's-test',
    );
    await coord.init();

    expect(coord.pendingHint, isNotNull);
    expect(coord.pendingHint!.drive, SeatDrive.ai);

    for (var i = 0; i < 3; i++) {
      await coord.advanceAi();
      await coord.confirmAiMove();
    }

    final active = await store.listActive();
    expect(active.single.id, 's-test');
    expect(active.single.snapshotSeq, 3);

    coord.dispose();
  });
}
