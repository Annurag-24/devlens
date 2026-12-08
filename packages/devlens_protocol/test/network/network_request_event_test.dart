import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:test/test.dart';

void main() {
  group('NetworkRequestEvent', () {
    late NetworkRequestEvent event;

    setUp(() {
      event = NetworkRequestEvent(
        requestId: 'req-001',
        method: 'GET',
        url: 'https://api.example.com/users?page=1',
        scheme: 'https',
        host: 'api.example.com',
        port: 443,
        path: '/users',
        queryParameters: {'page': '1'},
        requestHeaders: {
          'content-type': 'application/json',
          'authorization': '[REDACTED]'
        },
        requestTimestamp: DateTime.utc(2024, 6, 1, 10, 0, 0),
        captureAdapter: 'http',
        sdkVersion: '0.1.0',
        platform: 'flutter',
        appVersion: '1.0.0',
      );
    });

    test('serializes all fields to JSON', () {
      final json = event.toJson();
      expect(json['requestId'], equals('req-001'));
      expect(json['method'], equals('GET'));
      expect(json['url'], equals('https://api.example.com/users?page=1'));
      expect(json['scheme'], equals('https'));
      expect(json['host'], equals('api.example.com'));
      expect(json['port'], equals(443));
      expect(json['path'], equals('/users'));
      expect(json['queryParameters'], equals({'page': '1'}));
      expect(json['captureAdapter'], equals('http'));
      expect(json['requestBodyTruncated'], isFalse);
    });

    test('round-trips through JSON', () {
      final json = event.toJson();
      final restored = NetworkRequestEvent.fromJson(json);
      expect(restored.requestId, equals(event.requestId));
      expect(restored.method, equals(event.method));
      expect(restored.host, equals(event.host));
      expect(restored.port, equals(event.port));
      expect(restored.queryParameters['page'], equals('1'));
      expect(restored.requestHeaders['authorization'], equals('[REDACTED]'));
    });

    test('omits null body from JSON', () {
      final json = event.toJson();
      expect(json.containsKey('requestBody'), isFalse);
    });

    test('includes body when present', () {
      final withBody = NetworkRequestEvent(
        requestId: 'req-002',
        method: 'POST',
        url: 'https://api.example.com/items',
        scheme: 'https',
        host: 'api.example.com',
        port: 443,
        path: '/items',
        requestBody: '{"name":"test"}',
        requestBodyTruncated: false,
        requestBodySize: 15,
        requestTimestamp: DateTime.now(),
        captureAdapter: 'dio',
      );
      final json = withBody.toJson();
      expect(json['requestBody'], equals('{"name":"test"}'));
      expect(json['requestBodySize'], equals(15));
    });

    test('defaults to empty maps when missing from JSON', () {
      final minimal = NetworkRequestEvent.fromJson({
        'requestId': 'req-003',
        'method': 'GET',
        'url': 'https://x.com/',
        'scheme': 'https',
        'host': 'x.com',
        'port': 443,
        'path': '/',
        'requestTimestamp': DateTime.now().toUtc().toIso8601String(),
        'captureAdapter': 'http',
      });
      expect(minimal.queryParameters, isEmpty);
      expect(minimal.requestHeaders, isEmpty);
      expect(minimal.requestBody, isNull);
    });
  });
}
