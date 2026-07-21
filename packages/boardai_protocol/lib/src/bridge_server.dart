import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_web_socket/shelf_web_socket.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import 'handshake.dart';
import 'pairing.dart';

class BridgeServer {
  BridgeServer(
      {required this.sessionId,
      required this.sharedSecret,
      this.host = '0.0.0.0'});

  final String sessionId;
  final String sharedSecret;
  final String host;

  final _handshake = const Handshake();
  final _rng = Random.secure();

  HttpServer? _http;
  final Set<WebSocketChannel> _channels = <WebSocketChannel>{};

  Future<PairingPayload> start({int port = 0}) async {
    final handler = webSocketHandler(
        (WebSocketChannel channel, String? _) => _onConnection(channel));
    _http = await shelf_io.serve(handler, host, port);
    return PairingPayload(
      host: host,
      port: _http!.port,
      sessionId: sessionId,
      sharedSecret: sharedSecret,
    );
  }

  Future<void> stop() async {
    for (final channel in _channels.toList()) {
      await channel.sink.close();
    }
    _channels.clear();
    await _http?.close(force: true);
    _http = null;
  }

  void _onConnection(WebSocketChannel channel) {
    final nonce = _generateNonce();
    final challenge = HandshakeChallenge(sessionId: sessionId, nonce: nonce);
    channel.sink.add(jsonEncode(challenge.toJson()));

    channel.stream.listen(
      (message) {
        final data = jsonDecode(message as String) as Map<String, Object?>;
        if (data['type'] == 'response') {
          final response = HandshakeResponse.fromJson(data);
          final ok = _handshake.verifyResponse(
            challenge: challenge,
            response: response,
            sharedSecret: sharedSecret,
          );
          if (!ok) {
            channel.sink.add(jsonEncode(
                <String, Object?>{'type': 'error', 'code': 'auth_failed'}));
            channel.sink.close();
            return;
          }
          channel.sink.add(jsonEncode(
              <String, Object?>{'type': 'welcome', 'sessionId': sessionId}));
          _channels.add(channel);
        }
      },
      onDone: () => _channels.remove(channel),
      onError: (_) => _channels.remove(channel),
    );
  }

  String _generateNonce() {
    final bytes = List<int>.generate(16, (_) => _rng.nextInt(256));
    return base64UrlEncode(bytes);
  }
}
