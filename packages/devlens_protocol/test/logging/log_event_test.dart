import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:test/test.dart';

void main() {
  group('DevLensLogLevel', () {
    test('toJson returns level name', () {
      expect(DevLensLogLevel.info.toJson(), 'info');
      expect(DevLensLogLevel.error.toJson(), 'error');
      expect(DevLensLogLevel.verbose.toJson(), 'verbose');
    });

    test('fromJson parses known level', () {
      expect(DevLensLogLevelJson.fromJson('warning'), DevLensLogLevel.warning);
      expect(DevLensLogLevelJson.fromJson('fatal'), DevLensLogLevel.fatal);
    });

    test('fromJson falls back to info on unknown', () {
      expect(DevLensLogLevelJson.fromJson('unknown_xyz'), DevLensLogLevel.info);
    });
  });

  group('LogEvent', () {
    test('round-trips through JSON', () {
      final event = LogEvent(
        logId: 'log-1',
        level: DevLensLogLevel.warning,
        message: 'Test message',
        loggerName: 'TestLogger',
        timestamp: DateTime.utc(2024, 1, 1, 12, 0, 0),
        sequenceNumber: 42,
        errorMessage: 'Something went wrong',
        extra: {'key': 'value'},
      );

      final json = event.toJson();
      final decoded = LogEvent.fromJson(json);

      expect(decoded.logId, event.logId);
      expect(decoded.level, event.level);
      expect(decoded.message, event.message);
      expect(decoded.loggerName, event.loggerName);
      expect(decoded.timestamp, event.timestamp);
      expect(decoded.sequenceNumber, event.sequenceNumber);
      expect(decoded.errorMessage, event.errorMessage);
      expect(decoded.extra, event.extra);
    });

    test('handles null optional fields', () {
      final event = LogEvent(
        logId: 'log-2',
        level: DevLensLogLevel.info,
        message: 'Simple message',
        loggerName: 'Logger',
        timestamp: DateTime.now(),
        sequenceNumber: 1,
      );

      final json = event.toJson();
      expect(json.containsKey('errorMessage'), isFalse);
      expect(json.containsKey('extra'), isFalse);

      final decoded = LogEvent.fromJson(json);
      expect(decoded.errorMessage, isNull);
      expect(decoded.extra, isNull);
    });
  });
}
