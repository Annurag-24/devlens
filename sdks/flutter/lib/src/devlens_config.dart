class DevLensConfig {
  const DevLensConfig({
    required this.appName,
    required this.appVersion,
    this.serverHost = '',
    this.serverPort = 8765,
    this.pairingToken = '',
    this.enableInRelease = false,
    this.maxReconnectAttempts = 10,
    this.initialReconnectDelayMs = 500,
    this.maxReconnectDelayMs = 30000,
    this.enableTls = false,
    this.trustedCertificateFingerprint,
    this.maxInMemoryEvents = 1000,
    this.maxInMemoryBytes = 8 * 1024 * 1024,
    this.maxEventBytes = 256 * 1024,
    this.sqlitePersistence = false,
    this.sqliteRetentionDays = 7,
    this.sqliteMaxRowsPerModule = 50000,
    this.enableDesktopSync,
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

  /// Maximum number of events retained in the in-memory event store.
  final int maxInMemoryEvents;

  /// Maximum total byte size of the in-memory event store.
  final int maxInMemoryBytes;

  /// Maximum byte size of a single event. Events exceeding this are truncated.
  final int maxEventBytes;

  /// Reserved for future use. Setting this to true does not activate SQLite
  /// persistence in M4 — it is stored and validated only.
  final bool sqlitePersistence;

  /// Reserved for future use. Number of days to retain SQLite events.
  /// Must be > 0.
  final int sqliteRetentionDays;

  /// Reserved for future use. Maximum rows stored per module in SQLite.
  /// Must be > 0.
  final int sqliteMaxRowsPerModule;

  /// Controls whether desktop synchronization is attempted.
  ///
  /// - `null` (default): automatically enable when [serverHost] is non-empty.
  /// - `false`: disable desktop sync even when [serverHost] is configured.
  /// - `true`: explicitly request desktop sync; requires [serverHost] and
  ///   [pairingToken] to be set.
  final bool? enableDesktopSync;

  /// Whether desktop sync should be enabled for this configuration.
  ///
  /// Resolves [enableDesktopSync]: auto-enabled when [serverHost] is non-empty
  /// and [enableDesktopSync] is null.
  bool get desktopSyncEnabled =>
      enableDesktopSync ?? (serverHost.isNotEmpty && pairingToken.isNotEmpty);

  bool get isLoopback =>
      serverHost == '127.0.0.1' || serverHost == 'localhost' || serverHost == '::1';

  bool get requiresTls => enableTls && !isLoopback;

  List<String> validate() {
    final errors = <String>[];
    if (appName.isEmpty) errors.add('appName is required');
    if (appVersion.isEmpty) errors.add('appVersion is required');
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
      errors.add(
          'trustedCertificateFingerprint is required when enableTls=true for non-loopback host');
    }
    // Desktop-sync credential validation
    if (enableDesktopSync == true && serverHost.isEmpty) {
      errors.add('serverHost is required when enableDesktopSync is true');
    }
    if (enableDesktopSync == true && pairingToken.isEmpty) {
      errors.add('pairingToken is required when enableDesktopSync is true');
    }
    if (enableDesktopSync == null && serverHost.isNotEmpty && !isLoopback && pairingToken.isEmpty) {
      errors.add('pairingToken is required when serverHost is set');
    }
    if (enableDesktopSync == null && serverHost.isEmpty && pairingToken.isNotEmpty) {
      errors.add('serverHost is required when pairingToken is set');
    }
    // Memory limits
    if (maxInMemoryEvents <= 0) errors.add('maxInMemoryEvents must be > 0');
    if (maxInMemoryBytes <= 0) errors.add('maxInMemoryBytes must be > 0');
    if (maxEventBytes <= 0) errors.add('maxEventBytes must be > 0');
    if (maxEventBytes > maxInMemoryBytes) {
      errors.add('maxEventBytes must not exceed maxInMemoryBytes');
    }
    // SQLite limits (fields are inert in M4 but still validated for correctness)
    if (sqliteRetentionDays <= 0) errors.add('sqliteRetentionDays must be > 0');
    if (sqliteMaxRowsPerModule <= 0) errors.add('sqliteMaxRowsPerModule must be > 0');
    return errors;
  }

  /// WebSocket URI for the desktop host.
  ///
  /// Returns an empty string when [serverHost] is empty. Only call this
  /// when [desktopSyncEnabled] is true.
  String get wsUri {
    if (serverHost.isEmpty) return '';
    final scheme = requiresTls ? 'wss' : 'ws';
    return '$scheme://$serverHost:$serverPort';
  }
}
