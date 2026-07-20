import 'package:boardai_protocol/boardai_protocol.dart';
import 'package:test/test.dart';

void main() {
  test('PairingPayload serializes', () {
    const payload = PairingPayload(
      host: '192.168.0.10',
      port: 4444,
      sessionId: 's-1',
      sharedSecret: 'topsecret',
    );

    final json = payload.toJson();

    expect(json['host'], '192.168.0.10');
    expect(json['port'], 4444);
  });
}
