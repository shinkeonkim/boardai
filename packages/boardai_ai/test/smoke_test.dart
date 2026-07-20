import 'package:boardai_ai/boardai_ai.dart';
import 'package:test/test.dart';

void main() {
  test('PersonalityRegistry round trip', () {
    final registry = PersonalityRegistry();
    registry.register(
        'splendor', 'aggressive', const <String, Object?>{'prestige': 1.3});

    final params = registry.read('splendor', 'aggressive');

    expect(params, isNotNull);
    expect(params!['prestige'], 1.3);
  });

  test('MctsBudget stores parameters', () {
    const budget =
        McTsBudget(maxIterations: 3000, deadline: Duration(seconds: 3));

    expect(budget.maxIterations, 3000);
    expect(budget.cPuct, closeTo(1.4, 0.001));
  });
}
