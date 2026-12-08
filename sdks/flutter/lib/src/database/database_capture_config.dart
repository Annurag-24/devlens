/// Configuration for DevLens database inspection capture.
///
/// Safe defaults: query metadata captured, full results disabled,
/// bound parameters NEVER captured (privacy).
class DatabaseCaptureConfig {
  const DatabaseCaptureConfig({
    this.captureQueries = true,
    this.captureSchema = true,
    this.captureQueryText = true,
    this.maxQueryTextLength = 2048,
    this.maxErrorMessageLength = 512,
    this.slowQueryThresholdMs = 100,
    this.verySlowQueryThresholdMs = 1000,
    this.maxQueuedEvents = 500,
    this.batchSize = 50,
    this.batchMaxAgeMs = 500,
    this.captureResultMetadata = false,
  });

  final bool captureQueries;
  final bool captureSchema;

  /// Whether to include the SQL text in captured events.
  /// Normalized (literals replaced) before transmission.
  final bool captureQueryText;

  final int maxQueryTextLength;
  final int maxErrorMessageLength;

  /// Queries exceeding this threshold (ms) are marked slow.
  final int slowQueryThresholdMs;

  /// Queries exceeding this threshold (ms) are marked very slow.
  final int verySlowQueryThresholdMs;

  final int maxQueuedEvents;
  final int batchSize;
  final int batchMaxAgeMs;

  /// When true, row counts are included in captured events.
  final bool captureResultMetadata;

  // captureParameters is intentionally NOT configurable.
  // Bound parameter values are NEVER captured to prevent credential exposure.
}
