class NetworkCaptureConfig {
  const NetworkCaptureConfig({
    this.enabled = true,
    this.captureRequestHeaders = true,
    this.captureResponseHeaders = true,
    this.captureRequestBody = false,
    this.captureResponseBody = true,
    this.maxBodyBytes = 100 * 1024,
    this.redactedHeaders = _defaultRedactedHeaders,
    this.redactedQueryParams = const [],
    this.domainAllowlist = const [],
    this.domainBlocklist = const [],
  });

  final bool enabled;
  final bool captureRequestHeaders;
  final bool captureResponseHeaders;
  final bool captureRequestBody;
  final bool captureResponseBody;
  final int maxBodyBytes;
  final List<String> redactedHeaders;
  final List<String> redactedQueryParams;
  final List<String> domainAllowlist;
  final List<String> domainBlocklist;

  static const List<String> _defaultRedactedHeaders = [
    'authorization',
    'cookie',
    'set-cookie',
    'x-api-key',
    'x-auth-token',
    'x-access-token',
    'x-refresh-token',
    'api-key',
    'api_key',
    'token',
    'password',
    'x-csrf-token',
  ];

  bool shouldCaptureDomain(String host) {
    if (domainBlocklist.any((d) => host.contains(d))) return false;
    if (domainAllowlist.isEmpty) return true;
    return domainAllowlist.any((d) => host.contains(d));
  }
}
