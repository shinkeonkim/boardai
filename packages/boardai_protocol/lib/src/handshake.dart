import 'dart:convert';

import 'package:crypto/crypto.dart';

class HandshakeChallenge {
  const HandshakeChallenge({required this.sessionId, required this.nonce});

  final String sessionId;
  final String nonce;

  Map<String, Object?> toJson() => <String, Object?>{
        'type': 'challenge',
        'sessionId': sessionId,
        'nonce': nonce,
      };

  static HandshakeChallenge fromJson(Map<String, Object?> json) {
    return HandshakeChallenge(
      sessionId: json['sessionId']! as String,
      nonce: json['nonce']! as String,
    );
  }
}

class HandshakeResponse {
  const HandshakeResponse({required this.sessionId, required this.hmac});

  final String sessionId;
  final String hmac;

  Map<String, Object?> toJson() => <String, Object?>{
        'type': 'response',
        'sessionId': sessionId,
        'hmac': hmac,
      };

  static HandshakeResponse fromJson(Map<String, Object?> json) {
    return HandshakeResponse(
      sessionId: json['sessionId']! as String,
      hmac: json['hmac']! as String,
    );
  }
}

class Handshake {
  const Handshake();

  String signChallenge(HandshakeChallenge challenge, String sharedSecret) {
    final hmac = Hmac(sha256, utf8.encode(sharedSecret));
    final input = utf8.encode('${challenge.sessionId}:${challenge.nonce}');
    return hmac
        .convert(input)
        .bytes
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();
  }

  bool verifyResponse({
    required HandshakeChallenge challenge,
    required HandshakeResponse response,
    required String sharedSecret,
  }) {
    if (challenge.sessionId != response.sessionId) return false;
    final expected = signChallenge(challenge, sharedSecret);
    if (expected.length != response.hmac.length) return false;
    var diff = 0;
    for (var i = 0; i < expected.length; i++) {
      diff |= expected.codeUnitAt(i) ^ response.hmac.codeUnitAt(i);
    }
    return diff == 0;
  }
}
