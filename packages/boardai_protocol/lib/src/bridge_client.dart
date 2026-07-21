import 'dart:async';
import 'dart:convert';

import 'package:web_socket_channel/web_socket_channel.dart';

import 'handshake.dart';
import 'pairing.dart';

enum BridgeClientPhase {
  connecting,
  awaitingChallenge,
  authenticating,
  ready,
  failed
}

class BridgeClient {
  BridgeClient(this.payload) : _handshake = const Handshake();

  final PairingPayload payload;
  final Handshake _handshake;

  WebSocketChannel? _channel;
  BridgeClientPhase _phase = BridgeClientPhase.connecting;
  final _phaseController = StreamController<BridgeClientPhase>.broadcast();
  final _messages = StreamController<Map<String, Object?>>.broadcast();

  Stream<BridgeClientPhase> get phaseStream => _phaseController.stream;
  Stream<Map<String, Object?>> get messages => _messages.stream;
  BridgeClientPhase get phase => _phase;

  Future<void> connect({Uri Function(PairingPayload)? uriBuilder}) async {
    final uri = (uriBuilder ?? _defaultUri)(payload);
    final channel = WebSocketChannel.connect(uri);
    _channel = channel;
    _updatePhase(BridgeClientPhase.awaitingChallenge);

    channel.stream.listen(
      _onMessage,
      onError: (_) => _updatePhase(BridgeClientPhase.failed),
      onDone: () {
        if (_phase != BridgeClientPhase.ready) {
          _updatePhase(BridgeClientPhase.failed);
        }
      },
    );
  }

  Future<void> close() async {
    await _channel?.sink.close();
    await _phaseController.close();
    await _messages.close();
  }

  void _onMessage(dynamic frame) {
    final data = jsonDecode(frame as String) as Map<String, Object?>;
    switch (data['type']) {
      case 'challenge':
        _updatePhase(BridgeClientPhase.authenticating);
        final challenge = HandshakeChallenge.fromJson(data);
        final hmac = _handshake.signChallenge(challenge, payload.sharedSecret);
        _channel?.sink.add(
          jsonEncode(
              HandshakeResponse(sessionId: challenge.sessionId, hmac: hmac)
                  .toJson()),
        );
      case 'welcome':
        _updatePhase(BridgeClientPhase.ready);
      case 'error':
        _updatePhase(BridgeClientPhase.failed);
      default:
        _messages.add(data);
    }
  }

  void _updatePhase(BridgeClientPhase next) {
    _phase = next;
    _phaseController.add(next);
  }

  static Uri _defaultUri(PairingPayload p) =>
      Uri.parse('ws://${p.host}:${p.port}');
}
