import 'package:devlens_protocol/devlens_protocol.dart';

class LogCaptureConfig {
  const LogCaptureConfig({
    this.enabled = true,
    this.minimumLevel = DevLensLogLevel.verbose,
    this.redactedLoggerNames = const {},
    this.maxMessageLength = 4096,
    this.captureStackTraces = true,
  });

  final bool enabled;
  final DevLensLogLevel minimumLevel;
  final Set<String> redactedLoggerNames;
  final int maxMessageLength;
  final bool captureStackTraces;
}
