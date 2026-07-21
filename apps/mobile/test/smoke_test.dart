import 'package:boardai_contracts/boardai_contracts.dart';
import 'package:boardai_mobile/main.dart';
import 'package:boardai_persistence/boardai_persistence.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakePlugin implements GamePlugin<GameState, Move> {
  _FakePlugin();

  @override
  GameManifest get manifest => const GameManifest(
        id: 'fake',
        displayNames: {'en': 'Fake game', 'ko': '테스트 게임'},
        version: '0.0.1',
        minAppVersion: '0.1.0',
        minPlayers: 2,
        maxPlayers: 4,
      );

  @override
  Rules<GameState, Move> get rules => throw UnimplementedError();

  @override
  AiPlayerFactory<GameState, Move> get aiFactory => throw UnimplementedError();

  @override
  Future<void> ensureLoaded() async {}
}

void main() {
  testWidgets('Home screen lists registered games', (tester) async {
    final registry = GameRegistry();
    await registry.register(_FakePlugin());
    final store = InMemorySessionStore();

    await tester.pumpWidget(BoardAiApp(registry: registry, store: store));
    await tester.pump();

    expect(find.text('BoardAI'), findsWidgets);
    expect(find.text('테스트 게임'), findsOneWidget);
    expect(find.textContaining('2-4 players'), findsOneWidget);
    expect(find.textContaining('진행 중 세션'), findsOneWidget);
  });
}
