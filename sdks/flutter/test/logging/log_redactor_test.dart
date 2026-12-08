import 'package:devlens_flutter/src/logging/log_capture_config.dart';
import 'package:devlens_flutter/src/logging/log_redactor.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('LogRedactor', () {
    test('truncates messages that exceed maxMessageLength', () {
      const config = LogCaptureConfig(maxMessageLength: 20);
      const redactor = LogRedactor(config);
      const long = 'A very long message that exceeds the limit';
      final result = redactor.redactMessage(long);
      expect(result.length, lessThanOrEqualTo(20 + '[truncated]'.length));
      expect(result.endsWith('[truncated]'), isTrue);
    });

    test('passes through messages within limit', () {
      const config = LogCaptureConfig(maxMessageLength: 100);
      const redactor = LogRedactor(config);
      const msg = 'Short message';
      expect(redactor.redactMessage(msg), msg);
    });

    test('isRedactedLogger returns true for listed loggers', () {
      const config = LogCaptureConfig(
        redactedLoggerNames: {'AuthService', 'SecretLogger'},
      );
      const redactor = LogRedactor(config);
      expect(redactor.isRedactedLogger('AuthService'), isTrue);
      expect(redactor.isRedactedLogger('SecretLogger'), isTrue);
      expect(redactor.isRedactedLogger('SafeLogger'), isFalse);
    });

    test('redactStackTrace returns null when captureStackTraces is false', () {
      const config = LogCaptureConfig(captureStackTraces: false);
      const redactor = LogRedactor(config);
      expect(redactor.redactStackTrace('some trace'), isNull);
    });

    test('redactStackTrace passes through when captureStackTraces is true', () {
      const config = LogCaptureConfig(captureStackTraces: true);
      const redactor = LogRedactor(config);
      expect(redactor.redactStackTrace('some trace'), 'some trace');
    });
  });
}
