import 'package:devlens_flutter/devlens_flutter.dart';
import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:flutter_test/flutter_test.dart';

const _localConfig = DevLensConfig(
  appName: 'LocalApp',
  appVersion: '1.0.0',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => DevLens.dispose());

  test('local-only config has desktopSyncEnabled=false', () {
    expect(_localConfig.desktopSyncEnabled, isFalse);
  });

  test('local-only config passes validation', () {
    expect(_localConfig.validate(), isEmpty);
  });

  test('DevLens.init() with local-only config succeeds', () async {
    await DevLens.init(config: _localConfig);
    expect(DevLens.isInitialized, isTrue);
  });

  test('local-only init: no SdkConnection created (connection is null)', () async {
    await DevLens.init(config: _localConfig);
    // Connection is null when desktopSyncEnabled is false.
    expect(DevLens.currentState, SdkConnectionState.disconnected);
  });

  test('local-only init: ingress is non-null', () async {
    await DevLens.init(config: _localConfig);
    expect(DevLens.ingress, isNotNull);
  });

  test('local-only init: event submitted through ingress appears in memorySnapshot', () async {
    await DevLens.init(config: _localConfig);
    DevLens.ingress!.submit(EventEnvelope(
      protocolVersion: '1.0.0',
      sessionId: DevLens.localSessionId!,
      deviceId: 'dev-local',
      eventId: 'local-evt-1',
      module: EventModule.custom,
      eventType: 'test.local',
      timestamp: DateTime.now(),
      payload: {'key': 'value'},
    ));
    expect(DevLens.memorySnapshot, hasLength(1));
    expect(DevLens.memorySnapshot.first.eventId, 'local-evt-1');
  });

  test('local-only init: localSessionId is non-null', () async {
    await DevLens.init(config: _localConfig);
    expect(DevLens.localSessionId, isNotNull);
  });

  test('local-only wsUri returns empty string', () {
    expect(_localConfig.wsUri, isEmpty);
  });

  test('startPerformance() does not throw in local-only mode', () async {
    await DevLens.init(config: _localConfig);
    expect(() => DevLens.startPerformance(), returnsNormally);
  });
}
