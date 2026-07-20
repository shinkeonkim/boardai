import 'package:meta/meta.dart';

@immutable
class PairingPayload {
  const PairingPayload({
    required this.host,
    required this.port,
    required this.sessionId,
    required this.sharedSecret,
  });

  final String host;
  final int port;
  final String sessionId;
  final String sharedSecret;

  Map<String, Object?> toJson() => <String, Object?>{
        'host': host,
        'port': port,
        'sessionId': sessionId,
        'sharedSecret': sharedSecret,
      };
}
