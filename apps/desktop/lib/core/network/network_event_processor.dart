import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:logging/logging.dart';

import '../../features/network/domain/network_record.dart';
import '../../features/network/domain/network_repository.dart';

class NetworkEventProcessor {
  NetworkEventProcessor({required NetworkRepository repository})
      : _repository = repository;

  final NetworkRepository _repository;
  final _log = Logger('NetworkEventProcessor');

  Future<void> process(EventEnvelope envelope) async {
    switch (envelope.eventType) {
      case NetworkEventType.requestStarted:
        await _handleRequest(envelope);
      case NetworkEventType.responseReceived:
        await _handleResponse(envelope);
      case NetworkEventType.requestFailed:
        await _handleFailure(envelope);
      default:
        _log.warning('Unknown network event type: ${envelope.eventType}');
    }
  }

  Future<void> _handleRequest(EventEnvelope envelope) async {
    final event = NetworkRequestEvent.fromJson(envelope.payload);
    final record = NetworkRecord.fromRequest(
      event,
      sessionId: envelope.sessionId,
      deviceId: envelope.deviceId,
    );
    await _repository.upsert(record);
  }

  Future<void> _handleResponse(EventEnvelope envelope) async {
    final event = NetworkResponseEvent.fromJson(envelope.payload);
    final existing = await _getExisting(event.requestId);
    if (existing == null) return;

    await _repository.upsert(existing.copyWith(
      status: _statusFromCode(event.statusCode),
      statusCode: event.statusCode,
      responseHeaders: event.responseHeaders,
      responseBody: event.responseBody,
      responseBodyTruncated: event.responseBodyTruncated,
      responseBodySize: event.responseBodySize,
      responseTimestamp: event.responseTimestamp,
      durationMs: event.durationMs,
    ));
  }

  Future<void> _handleFailure(EventEnvelope envelope) async {
    final event = NetworkFailureEvent.fromJson(envelope.payload);
    final existing = await _getExisting(event.requestId);
    if (existing == null) return;

    await _repository.upsert(existing.copyWith(
      status: NetworkRecordStatus.failure,
      failureType: event.failureType,
      errorMessage: event.errorMessage,
      durationMs: event.durationMs,
    ));
  }

  Future<NetworkRecord?> _getExisting(String requestId) =>
      _repository.getById(requestId);

  NetworkRecordStatus _statusFromCode(int code) {
    if (code < 400) return NetworkRecordStatus.success;
    return NetworkRecordStatus.failure;
  }
}
