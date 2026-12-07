import 'event_envelope.dart';
import 'protocol_version.dart';

sealed class ValidationResult {
  const ValidationResult();
}

final class ValidationSuccess extends ValidationResult {
  const ValidationSuccess();
}

final class ValidationFailure extends ValidationResult {
  const ValidationFailure(this.reason);
  final String reason;
}

abstract final class EventValidator {
  static ValidationResult validate(EventEnvelope envelope) {
    if (envelope.protocolVersion.isEmpty) {
      return const ValidationFailure('protocolVersion is required');
    }

    try {
      final version = ProtocolVersion.parse(envelope.protocolVersion);
      if (!ProtocolVersion.current.isCompatibleWith(version)) {
        return ValidationFailure(
          'Protocol version ${envelope.protocolVersion} is incompatible with ${ProtocolVersion.currentString}',
        );
      }
    } on FormatException catch (e) {
      return ValidationFailure('Invalid protocolVersion: ${e.message}');
    }

    if (envelope.sessionId.isEmpty) {
      return const ValidationFailure('sessionId is required');
    }
    if (envelope.deviceId.isEmpty) {
      return const ValidationFailure('deviceId is required');
    }
    if (envelope.eventId.isEmpty) {
      return const ValidationFailure('eventId is required');
    }
    if (envelope.eventType.isEmpty) {
      return const ValidationFailure('eventType is required');
    }

    return const ValidationSuccess();
  }
}
