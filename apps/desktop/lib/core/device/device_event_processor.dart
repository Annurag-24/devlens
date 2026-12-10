import 'dart:async';

import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:logging/logging.dart';

import '../timeline/timeline_processor.dart';

class DeviceEventProcessor {
  DeviceEventProcessor({required TimelineProcessor timelineProcessor})
      : _timelineProcessor = timelineProcessor;

  final TimelineProcessor _timelineProcessor;
  final _log = Logger('DeviceEventProcessor');

  final _deviceInfoController = StreamController<DeviceInfoEvent>.broadcast();
  final _latestBySession = <String, DeviceInfoEvent>{};

  Stream<DeviceInfoEvent> get deviceInfoStream => _deviceInfoController.stream;

  /// Returns a snapshot of the latest device info received per sessionId.
  Map<String, DeviceInfoEvent> get latestMetadata =>
      Map.unmodifiable(_latestBySession);

  Future<void> process(EventEnvelope envelope) async {
    if (envelope.eventType != DeviceEventType.deviceInfo &&
        envelope.eventType != DeviceEventType.deviceInfoRefresh) {
      _log.warning('Unknown device event type: ${envelope.eventType}');
      return;
    }

    try {
      final event = DeviceInfoEvent.fromJson(envelope.payload);
      _latestBySession[event.sessionId] = event;
      _deviceInfoController.add(event);
      await _timelineProcessor.onDeviceInfo(event, envelope.sessionId);
    } catch (e) {
      _log.warning('Failed to process device event: $e');
    }
  }

  void dispose() => _deviceInfoController.close();
}
