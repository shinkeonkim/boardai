import 'ai_player.dart';
import 'game_rules.dart';

class GameManifest {
  const GameManifest({
    required this.id,
    required this.displayNames,
    required this.version,
    required this.minAppVersion,
    required this.minPlayers,
    required this.maxPlayers,
  });

  final String id;
  final Map<String, String> displayNames;
  final String version;
  final String minAppVersion;
  final int minPlayers;
  final int maxPlayers;

  String localizedName(String locale) =>
      displayNames[locale] ?? displayNames['en'] ?? displayNames.values.first;
}

abstract class GamePlugin<S extends GameState, M extends Move> {
  GameManifest get manifest;
  Rules<S, M> get rules;
  AiPlayerFactory<S, M> get aiFactory;

  Future<void> ensureLoaded();
}

class GameRegistry {
  GameRegistry();

  final Map<String, GamePlugin<GameState, Move>> _plugins =
      <String, GamePlugin<GameState, Move>>{};

  Future<void> register(GamePlugin<GameState, Move> plugin) async {
    await plugin.ensureLoaded();
    _plugins[plugin.manifest.id] = plugin;
  }

  List<GamePlugin<GameState, Move>> list() =>
      List<GamePlugin<GameState, Move>>.unmodifiable(_plugins.values);

  GamePlugin<GameState, Move>? read(String gameId) => _plugins[gameId];
}
