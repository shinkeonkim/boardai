import 'package:meta/meta.dart';

@immutable
class DiscoveredService {
  const DiscoveredService({
    required this.host,
    required this.port,
    required this.sessionId,
    required this.discoveredAt,
  });

  final String host;
  final int port;
  final String sessionId;
  final DateTime discoveredAt;

  Map<String, Object?> toJson() => <String, Object?>{
        'host': host,
        'port': port,
        'sessionId': sessionId,
        'discoveredAt': discoveredAt.toIso8601String(),
      };
}

abstract class ServiceDiscovery {
  static const String serviceType = '_boardai._tcp';

  Stream<DiscoveredService> observe();

  Future<void> stop();
}

class NoopServiceDiscovery implements ServiceDiscovery {
  const NoopServiceDiscovery();

  @override
  Stream<DiscoveredService> observe() =>
      const Stream<DiscoveredService>.empty();

  @override
  Future<void> stop() async {}
}
