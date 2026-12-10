import 'dart:convert';

import 'package:devlens_protocol/devlens_protocol.dart';

EventEnvelope makeEnvelope(
  Map<String, dynamic> payload, {
  String sessionId = 's1',
  String eventId = 'evt-default',
}) {
  return EventEnvelope(
    protocolVersion: '1.0.0',
    sessionId: sessionId,
    deviceId: 'd1',
    eventId: eventId,
    module: EventModule.logs,
    eventType: 'log',
    timestamp: DateTime.utc(2026),
    payload: payload,
  );
}

/// Builds an envelope whose [byteSize] is as close to [targetBytes] as possible.
/// Uses a string-padded payload field 'pad' to hit the target.
EventEnvelope envelopeWithByteSize(int targetBytes, {String eventId = 'sized'}) {
  // Start with an empty payload and measure the base envelope size
  var base = makeEnvelope({}, eventId: eventId);
  final baseSize = base.byteSize;

  // The JSON encoding of {"pad": ""} adds some overhead; account for it.
  // We'll use a known padding field and binary-search the string length.
  // A simpler approach: measure a known pad size and compute delta.
  const padKey = '"pad":"';
  // Extra bytes in toJson payload for {"pad":"<str>"}: key + quotes + value + closing
  // We know payload: {} adds 2 bytes ("{}"). Adding {"pad":"x"} adds more.
  // Just iteratively adjust:
  var padLen = 0;
  EventEnvelope candidate = makeEnvelope({'pad': ''}, eventId: eventId);
  final baseWithPad = candidate.byteSize;
  final delta = targetBytes - baseWithPad;
  if (delta > 0) {
    padLen = delta;
  }
  return makeEnvelope({'pad': 'x' * padLen}, eventId: eventId);
}

/// Returns the UTF-8 byte length of a JSON-encoded value.
int jsonByteLength(Map<String, dynamic> m) =>
    utf8.encode(jsonEncode(m)).length;
