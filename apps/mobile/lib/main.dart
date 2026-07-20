import 'package:boardai_contracts/boardai_contracts.dart';
import 'package:boardai_persistence/boardai_persistence.dart';
import 'package:flutter/material.dart';
import 'package:splendor/splendor.dart';

import 'game/session_coordinator.dart';
import 'screens/in_game_screen.dart';
import 'screens/setup_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final registry = GameRegistry();
  registry.register(SplendorPlugin());
  for (final plugin in registry.list()) {
    await plugin.ensureLoaded();
  }
  final db = await openNativeSessionDatabase();
  final store = DriftSessionStore(db);
  runApp(BoardAiApp(registry: registry, store: store));
}

class BoardAiApp extends StatelessWidget {
  const BoardAiApp({required this.registry, required this.store, super.key});

  final GameRegistry registry;
  final SessionStore store;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BoardAI',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: HomeScreen(registry: registry, store: store),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({required this.registry, required this.store, super.key});

  final GameRegistry registry;
  final SessionStore store;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<SessionRecord> _activeSessions = <SessionRecord>[];

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final list = await widget.store.listActive();
    if (!mounted) return;
    setState(() => _activeSessions = list);
  }

  Future<void> _openSetup(GamePlugin<GameState, Move> plugin) async {
    if (plugin is! SplendorPlugin) return;
    final config = await Navigator.of(context).push<SessionConfig>(
      MaterialPageRoute<SessionConfig>(
          builder: (_) => SetupScreen(plugin: plugin)),
    );
    if (config == null || !mounted) return;
    await _startSession(plugin, config);
  }

  Future<void> _startSession(
      SplendorPlugin plugin, SessionConfig config) async {
    final id = 's_${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}';
    final coord = SessionCoordinator(
      plugin: plugin,
      config: config,
      store: widget.store,
      sessionId: id,
    );
    await coord.init();
    if (!mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => InGameScreen(coordinator: coord)),
    );
    coord.dispose();
    if (!mounted) return;
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final plugins = widget.registry.list();
    return Scaffold(
      appBar: AppBar(title: const Text('BoardAI')),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            Text('진행 중 세션 (${_activeSessions.length})',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            if (_activeSessions.isEmpty)
              const Card(
                child: ListTile(
                  title: Text('진행 중인 세션이 없습니다'),
                  subtitle: Text('아래에서 새 세션을 시작하세요'),
                ),
              ),
            for (final s in _activeSessions)
              Card(
                child: ListTile(
                  title: Text('${s.config.gameId} · seq=${s.snapshotSeq ?? 0}'),
                  subtitle: Text('업데이트 ${_formatDate(s.updatedAt)}'),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      await widget.store.delete(s.id);
                      await _refresh();
                    },
                  ),
                ),
              ),
            const SizedBox(height: 24),
            Text('새 세션', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final plugin in plugins)
              Card(
                child: ListTile(
                  title: Text(plugin.manifest.localizedName('ko')),
                  subtitle: Text(
                    '${plugin.manifest.id} · v${plugin.manifest.version} · '
                    '${plugin.manifest.minPlayers}-${plugin.manifest.maxPlayers} players',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _openSetup(plugin),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime dt) =>
      dt.toIso8601String().substring(0, 19).replaceAll('T', ' ');
}
