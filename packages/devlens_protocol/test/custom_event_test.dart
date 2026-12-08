import 'dart:convert';
import 'dart:io';

import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:test/test.dart';

void main() {
  group('CustomEventType', () {
    test('round-trips all values', () {
      for (final t in CustomEventType.values) {
        expect(CustomEventType.fromJson(t.toJson()), t);
      }
    });

    test('throws on unknown value', () {
      expect(() => CustomEventType.fromJson('unknown'), throwsArgumentError);
    });
  });

  group('CustomEvent', () {
    test('toJson/fromJson round-trip preserves all fields', () {
      final event = CustomEvent(
        eventId: 'e1',
        eventName: 'checkout_started',
        eventType: 'track',
        category: 'commerce',
        description: 'User started checkout',
        attributes: {'total': 99.99, 'items': 3},
        correlationId: 'corr-1',
        sdkVersion: '0.1.0',
        timestamp: DateTime.utc(2024, 1, 15, 10, 30),
      );

      final decoded = CustomEvent.fromJson(event.toJson());

      expect(decoded.eventId, event.eventId);
      expect(decoded.eventName, event.eventName);
      expect(decoded.eventType, event.eventType);
      expect(decoded.category, event.category);
      expect(decoded.correlationId, event.correlationId);
      expect(decoded.attributes['total'], event.attributes['total']);
      expect(decoded.attributes['items'], event.attributes['items']);
    });

    test('toJson omits null optional fields', () {
      final event = CustomEvent(
        eventId: 'e2',
        eventName: 'page_view',
        eventType: 'breadcrumb',
        timestamp: DateTime.utc(2024, 1, 15),
      );

      final json = event.toJson();
      expect(json.containsKey('category'), isFalse);
      expect(json.containsKey('correlationId'), isFalse);
      expect(json.containsKey('description'), isFalse);
      expect(json.containsKey('sdkVersion'), isFalse);
    });

    test('golden fixture custom_track_event deserializes correctly', () {
      final file = File('test/fixtures/custom_track_event.json');
      final raw = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
      final envelope = EventEnvelope.fromJson(raw);

      expect(envelope.module, EventModule.custom);
      expect(envelope.eventType, 'custom.track');

      final event = CustomEvent.fromJson(envelope.payload);
      expect(event.eventName, 'checkout_started');
      expect(event.eventType, 'track');
      expect(event.category, 'commerce');
      expect(event.correlationId, 'corr-checkout-001');
      expect(event.attributes['currency'], 'USD');
    });

    test('golden fixture custom_breadcrumb_event deserializes correctly', () {
      final file = File('test/fixtures/custom_breadcrumb_event.json');
      final raw = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
      final envelope = EventEnvelope.fromJson(raw);

      expect(envelope.module, EventModule.custom);
      expect(envelope.eventType, 'custom.breadcrumb');

      final event = CustomEvent.fromJson(envelope.payload);
      expect(event.eventType, 'breadcrumb');
      expect(event.eventName, 'payment_step_reached');
    });
  });

  group('EventModule', () {
    test('custom value exists', () {
      expect(EventModule.values, contains(EventModule.custom));
    });

    test('fromString returns custom', () {
      expect(EventModule.fromString('custom'), EventModule.custom);
    });

    test('fromString still throws on unknown value', () {
      expect(() => EventModule.fromString('bogus'), throwsArgumentError);
    });
  });
}
