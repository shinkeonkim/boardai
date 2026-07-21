import 'package:boardai_protocol/boardai_protocol.dart';
import 'package:test/test.dart';

void main() {
  const handshake = Handshake();
  const challenge = HandshakeChallenge(sessionId: 's-1', nonce: 'abc');

  test('correct HMAC verifies successfully', () {
    final hmac = handshake.signChallenge(challenge, 'secret');
    final ok = handshake.verifyResponse(
      challenge: challenge,
      response: HandshakeResponse(sessionId: 's-1', hmac: hmac),
      sharedSecret: 'secret',
    );

    expect(ok, isTrue);
  });

  test('wrong secret rejects', () {
    final hmac = handshake.signChallenge(challenge, 'secret');
    final ok = handshake.verifyResponse(
      challenge: challenge,
      response: HandshakeResponse(sessionId: 's-1', hmac: hmac),
      sharedSecret: 'other',
    );

    expect(ok, isFalse);
  });

  test('mismatched sessionId rejects', () {
    final hmac = handshake.signChallenge(challenge, 'secret');
    final ok = handshake.verifyResponse(
      challenge: challenge,
      response: HandshakeResponse(sessionId: 's-2', hmac: hmac),
      sharedSecret: 'secret',
    );

    expect(ok, isFalse);
  });
}
