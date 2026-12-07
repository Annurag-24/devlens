class AppConfig {
  const AppConfig._();

  static const String appName = 'DevLens';
  static const String version = '0.1.0';
  static const String protocolVersion = '1.0.0';
  static const int defaultWebSocketPort = 8765;
  static const Duration connectionTimeout = Duration(seconds: 30);
  static const int maxPayloadBytes = 10 * 1024 * 1024;
}
