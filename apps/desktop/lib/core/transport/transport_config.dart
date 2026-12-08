class TransportConfig {
  const TransportConfig({
    this.port = 8765,
    this.bindLoopbackOnly = true,
    this.idleTimeoutSeconds = 120,
    this.connectionTimeoutSeconds = 30,
    this.maxPayloadBytes = 10 * 1024 * 1024,
    this.pairingTokenExpirySeconds = 300,
    this.enableTls = false,
    this.certificatePemPath,
    this.privateKeyPemPath,
  });

  final int port;
  final bool bindLoopbackOnly;
  final int idleTimeoutSeconds;
  final int connectionTimeoutSeconds;
  final int maxPayloadBytes;
  final int pairingTokenExpirySeconds;
  final bool enableTls;
  final String? certificatePemPath;
  final String? privateKeyPemPath;

  String get bindAddress => bindLoopbackOnly ? '127.0.0.1' : '0.0.0.0';

  void validate() {
    if (!bindLoopbackOnly && !enableTls) {
      throw ArgumentError(
        'LAN connections require TLS. '
        'Set enableTls=true with certificatePemPath and privateKeyPemPath, '
        'or use bindLoopbackOnly=true for local dev mode.',
      );
    }
    if (enableTls) {
      if (certificatePemPath == null) {
        throw ArgumentError('TLS requires certificatePemPath.');
      }
      if (privateKeyPemPath == null) {
        throw ArgumentError('TLS requires privateKeyPemPath.');
      }
    }
  }
}
