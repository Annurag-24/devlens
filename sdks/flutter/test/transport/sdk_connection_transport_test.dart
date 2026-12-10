import 'package:devlens_core/devlens_core.dart';
import 'package:devlens_flutter/src/devlens_config.dart';
import 'package:devlens_flutter/src/sdk_connection.dart';
import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logging/logging.dart';

void main() {
  group('SdkConnection as EventTransport', () {
    test('implements EventTransport', () {
      final conn = _makeConn();
      expect(conn, isA<EventTransport>());
    });

    test('isConnected returns false before connect()', () {
      final conn = _makeConn();
      expect(conn.isConnected, isFalse);
    });

    test('sendEvent is a no-op while not connected — does not throw', () {
      final conn = _makeConn();
      expect(
        () => conn.sendEvent(_makeEnvelope()),
        returnsNormally,
      );
    });

    test('dispose() returns a Future (is async)', () async {
      final conn = _makeConn();
      final result = conn.dispose();
      expect(result, isA<Future<void>>());
      await result;
    });
  });
}

EventEnvelope _makeEnvelope() => EventEnvelope(
      protocolVersion: '1.0.0',
      sessionId: 'test-session',
      deviceId: 'dev-1',
      eventId: 'evt-1',
      module: EventModule.custom,
      eventType: 'test.event',
      timestamp: DateTime.now(),
      payload: {},
    );

SdkConnection _makeConn() => SdkConnection(
      config: const DevLensConfig(
        appName: 'test',
        appVersion: '1.0',
        serverHost: '127.0.0.1',
        pairingToken: 'tok',
      ),
      deviceId: 'dev-1',
      appId: 'app-1',
      sessionId: 'test-session-id',
      log: Logger('test'),
    );
