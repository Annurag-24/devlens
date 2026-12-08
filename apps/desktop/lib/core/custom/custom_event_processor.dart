import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:logging/logging.dart';

import '../timeline/timeline_processor.dart';
import 'custom_event_repository.dart';

class CustomEventProcessor {
  CustomEventProcessor({
    required CustomEventRepository repository,
    required TimelineProcessor timelineProcessor,
    required Logger log,
  })  : _repository = repository,
        _timelineProcessor = timelineProcessor,
        _log = log;

  final CustomEventRepository _repository;
  final TimelineProcessor _timelineProcessor;
  final Logger _log;

  Future<void> process(EventEnvelope envelope) async {
    try {
      final event = CustomEvent.fromJson(envelope.payload);
      await _repository.insertEvent(event, envelope.sessionId);
      await _timelineProcessor.onCustomEvent(event, envelope.sessionId);
    } catch (e) {
      _log.warning('Failed to process custom event: $e');
    }
  }
}
