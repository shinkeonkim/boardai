import 'package:boardai_contracts/boardai_contracts.dart';

class SessionOrchestrator<S extends GameState, M extends Move> {
  SessionOrchestrator({
    required this.rules,
    required this.aiFactory,
    required this.store,
  });

  final Rules<S, M> rules;
  final AiPlayerFactory<S, M> aiFactory;
  final SessionStore store;
}
