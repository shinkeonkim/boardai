import 'package:boardai_contracts/boardai_contracts.dart';
import 'package:test/test.dart';

void main() {
  test('SessionConfig serializes seats', () {
    const config = SessionConfig(
      gameId: 'splendor',
      gameVersion: '0.1.0',
      seats: [
        SeatAssignment(seat: 'N', kind: playerHuman),
        SeatAssignment(
            seat: 'E',
            kind: playerAi,
            personality: 'balanced',
            difficulty: 'medium'),
      ],
    );

    final json = config.toJson();

    expect(json['gameId'], 'splendor');
    expect((json['seats']! as List<dynamic>).length, 2);
  });
}
