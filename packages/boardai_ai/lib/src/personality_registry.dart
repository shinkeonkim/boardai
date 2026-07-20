import 'package:boardai_contracts/boardai_contracts.dart';

class PersonalityRegistry {
  PersonalityRegistry();

  final Map<GameId, Map<String, Object?>> _presets =
      <GameId, Map<String, Object?>>{};

  void register(GameId game, String presetId, Map<String, Object?> params) {
    _presets.putIfAbsent(game, () => <String, Object?>{})[presetId] = params;
  }

  Map<String, Object?>? read(GameId game, String presetId) {
    return _presets[game]?[presetId] as Map<String, Object?>?;
  }
}
