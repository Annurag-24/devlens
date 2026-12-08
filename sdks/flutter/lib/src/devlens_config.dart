class DevLensConfig {
  const DevLensConfig({
    required this.appName,
    required this.appVersion,
    required this.serverHost,
    this.serverPort = 8765,
    required this.pairingToken,
    this.enableInRelease = false,
    this.maxReconnectAttempts = 10,
    this.initialReconnectDelayMs = 500,
    this.maxReconnectDelayMs = 30000,
    this.enableTls = false,
    this.trustedCertificateFingerprint,
  });

  final String appName;
  final String appVersion;
  final String serverHost;
  final int serverPort;
  final String pairingToken;
  final bool enableInRelease;
  final int maxReconnectAttempts;
  final int initialReconnectDelayMs;
  final int maxReconnectDelayMs;

  /// Enable TLS for LAN connections.
  /// Loopback hosts (127.0.0.1, localhost, ::1) always use ws:// for local dev.
  final bool enableTls;

  /// SHA-256 fingerprint of the trusted server certificate.
  /// Format: "AA:BB:CC:..." (hex bytes, colon-delimited, uppercase).
  /// Required when connecting to a non-loopback host with enableTls=true.
  final String? trustedCertificateFingerprint;

  bool get isLoopback =>
      serverHost == '127.0.0.1' || serverHost == 'localhost' || serverHost == '::1';

  bool get requiresTls => enableTls && !isLoopback;

  List<String> validate() {
    final errors = <String>[];
    if (appName.isEmpty) errors.add('appName is required');
    if (appVersion.isEmpty) errors.add('appVersion is required');
    if (serverHost.isEmpty) errors.add('serverHost is required');
    if (pairingToken.isEmpty) errors.add('pairingToken is required');
    if (serverPort < 1 || serverPort > 65535) {
      errors.add('serverPort must be between 1 and 65535');
    }
    if (initialReconnectDelayMs < 100) {
      errors.add('initialReconnectDelayMs must be >= 100');
    }
    if (maxReconnectDelayMs < initialReconnectDelayMs) {
      errors.add('maxReconnectDelayMs must be >= initialReconnectDelayMs');
    }
    if (requiresTls && trustedCertificateFingerprint == null) {
      errors.add('trustedCertificateFingerprint is required when enableTls=true for non-loopback host');
    }
    return errors;
  }

  String get wsUri {
    final scheme = requiresTls ? 'wss' : 'ws';
    return '$scheme://$serverHost:$serverPort';
  }
}
