import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:logging/logging.dart';

import 'log_record.dart';
import 'log_repository.dart';

class LogEventProcessor {
  LogEventProcessor({required LogRepository repository})
      : _repository = repository;

  final LogRepository _repository;
  final _log = Logger('LogEventProcessor');

  Future<void> process(EventEnvelope envelope) async {
    if (envelope.eventType != LogEventType.logEmitted.toJson()) {
      _log.warning('Unknown log event type: ${envelope.eventType}');
      return;
    }

    final event = LogEvent.fromJson(envelope.payload);
    final record = DevLensLogRecord.fromEvent(
      event,
      sessionId: envelope.sessionId,
      deviceId: envelope.deviceId,
    );
    await _repository.insert(record);
  }
}
