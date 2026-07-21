import 'package:boardai_protocol/boardai_protocol.dart';
import 'package:test/test.dart';

Future<BridgeClientPhase> _waitForPhase(
    BridgeClient client, BridgeClientPhase target) async {
  if (client.phase == target) return target;
  return client.phaseStream.firstWhere((phase) => phase == target);
}

void main() {
  test('bridge server + client complete WebSocket handshake', () async {
    final server = BridgeServer(
      sessionId: 's-round-trip',
      sharedSecret: 'shared-secret-round-trip',
      host: '127.0.0.1',
    );
    final payload = await server.start();

    final client = BridgeClient(payload);
    await client.connect();

    await _waitForPhase(client, BridgeClientPhase.ready)
        .timeout(const Duration(seconds: 3));

    expect(client.phase, BridgeClientPhase.ready);

    await client.close();
    await server.stop();
  });

  test('bridge server rejects mismatched shared secret', () async {
    final server = BridgeServer(
      sessionId: 's-mismatch',
      sharedSecret: 'right-secret',
      host: '127.0.0.1',
    );
    final payload = await server.start();

    final client = BridgeClient(PairingPayload(
      host: payload.host,
      port: payload.port,
      sessionId: payload.sessionId,
      sharedSecret: 'wrong-secret',
    ));
    await client.connect();

    await _waitForPhase(client, BridgeClientPhase.failed)
        .timeout(const Duration(seconds: 3));

    expect(client.phase, BridgeClientPhase.failed);

    await client.close();
    await server.stop();
  });
}
