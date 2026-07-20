import 'dart:convert';

import 'package:boardai_contracts/boardai_contracts.dart';
import 'package:flutter/services.dart' show rootBundle;

import 'contract/splendor_move.dart';
import 'contract/splendor_state.dart';
import 'decision/ai/splendor_ai.dart';
import 'decision/rules/splendor_rules.dart';

class SplendorPlugin implements GamePlugin<SplendorState, SplendorMove> {
  SplendorPlugin();

  GameManifest? _manifest;
  final SplendorRules _rules = const SplendorRules();
  final SplendorAiFactory _aiFactory = const SplendorAiFactory();

  static const String _manifestAssetPath = 'packages/splendor/manifest.json';

  @override
  GameManifest get manifest {
    final loaded = _manifest;
    if (loaded == null) {
      throw StateError(
          'SplendorPlugin.ensureLoaded() must be awaited before reading manifest.');
    }
    return loaded;
  }

  @override
  Rules<SplendorState, SplendorMove> get rules => _rules;

  @override
  AiPlayerFactory<SplendorState, SplendorMove> get aiFactory => _aiFactory;

  @override
  Future<void> ensureLoaded() async {
    if (_manifest != null) return;
    final raw = await rootBundle.loadString(_manifestAssetPath);
    _manifest = _parseManifest(raw);
  }

  static GameManifest _parseManifest(String raw) {
    final json = jsonDecode(raw) as Map<String, dynamic>;
    final names = (json['name'] as Map<String, dynamic>).map(
      (k, v) => MapEntry(k, v.toString()),
    );
    final range = json['playerRange'] as Map<String, dynamic>;
    return GameManifest(
      id: json['id']! as String,
      displayNames: names,
      version: json['version']! as String,
      minAppVersion: json['minAppVersion']! as String,
      minPlayers: range['min']! as int,
      maxPlayers: range['max']! as int,
    );
  }
}
