import 'dart:async';

import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:logging/logging.dart';
import 'package:uuid/uuid.dart';

import 'custom/custom_event_capture.dart';
import 'database/database_capture.dart';
import 'database/database_capture_config.dart';
import 'device/device_metadata_collector.dart';
import 'devlens_config.dart';
import 'devlens_exceptions.dart';
import 'device_id_manager.dart';
import 'logging/devlens_logger.dart';
import 'logging/log_capture.dart';
import 'logging/log_capture_config.dart';
import 'network/network_capture.dart';
import 'network/network_capture_config.dart';
import 'performance/performance_monitor.dart';
import 'sdk_connection.dart';

class DevLens {
  DevLens._({required DevLensConfig config, required SdkConnection connection})
      : _config = config,
        _connection = connection;

  static DevLens? _instance;
  static final Logger _log = Logger('DevLens');
  static PerformanceMonitor? _performanceMonitor;
  static DeviceMetadataCollector? _deviceCollector;
  static CustomEventCapture? _customCapture;

  /// Stack-based synchronous correlation context. Does NOT propagate across
  /// async gaps or Isolates. Use [withCorrelationAsync] for async blocks,
  /// noting that it only works correctly when awaited without concurrent
  /// calls on the same correlation stack.
  static String? _activeCorrelationId;

  final DevLensConfig _config;
  final SdkConnection _connection;

  static Future<void> init({
    required DevLensConfig config,
    NetworkCaptureConfig? networkCapture,
    LogCaptureConfig? logCapture,
    DatabaseCaptureConfig? databaseCapture,
  }) async {
    // Release-build safeguard
    const isRelease = bool.fromEnvironment('dart.vm.product');
    if (isRelease && !config.enableInRelease) {
      _log.warning(
          'DevLens SDK is disabled in release builds. Set enableInRelease: true to override.');
      return;
    }

    final errors = config.validate();
    if (errors.isNotEmpty) {
      throw DevLensConfigException(errors.join('; '));
    }

    if (_instance != null) {
      _log.warning('DevLens.init called while already initialized — ignoring');
      return;
    }

    final deviceIdManager = DeviceIdManager(log: _log);
    final deviceId = await deviceIdManager.getOrCreateDeviceId();
    final appId =
        '${config.appName.toLowerCase().replaceAll(' ', '.')}.${const Uuid().v4().substring(0, 8)}';

    final connection = SdkConnection(
      config: config,
      deviceId: deviceId,
      appId: appId,
      log: _log,
    );

    _instance = DevLens._(config: config, connection: connection);

    try {
      await connection.connect();
    } catch (e) {
      _log.warning('DevLens initial connection failed — will retry: $e');
    }

    if (networkCapture != null && networkCapture.enabled) {
      NetworkCapture.initialize(
        config: networkCapture,
        sink: connection,
        sessionId: connection.sessionId ?? '',
        deviceId: deviceId,
        sdkVersion: '0.1.0',
        platform: 'flutter',
        appVersion: config.appVersion,
      );
    }

    final logConfig = logCapture ?? const LogCaptureConfig();
    if (logConfig.enabled) {
      LogCapture.initialize(
        config: logConfig,
        sink: connection,
        sessionId: connection.sessionId ?? '',
        deviceId: deviceId,
      );
    }

    final dbConfig = databaseCapture ?? const DatabaseCaptureConfig();
    DatabaseCapture.initialize(
      config: dbConfig,
      sink: connection,
      sessionId: connection.sessionId ?? '',
      deviceId: deviceId,
      sdkVersion: '0.1.0',
    );

    _customCapture = CustomEventCapture(
      sink: connection,
      sessionId: connection.sessionId ?? '',
      deviceId: deviceId,
      sdkVersion: '0.1.0',
    );

    _deviceCollector = DeviceMetadataCollector(
      sessionId: connection.sessionId ?? '',
      sdkVersion: '0.1.0',
      deviceId: deviceId,
      onEvent: (event) {
        final envelope = EventEnvelope(
          protocolVersion: ProtocolVersion.currentString,
          sessionId: event.sessionId,
          deviceId: event.deviceId,
          eventId: event.eventId,
          correlationId: event.correlationId,
          module: EventModule.device,
          eventType:
              event.sequence == 0 ? DeviceEventType.deviceInfo : DeviceEventType.deviceInfoRefresh,
          timestamp: event.timestamp,
          payload: event.toJson(),
        );
        connection.sendEvent(envelope);
      },
    );
    unawaited(_deviceCollector!.collect());
  }

  static void startPerformance({int targetFps = 60}) {
    final inst = _instance;
    if (inst == null) {
      _log.warning('DevLens not initialized — cannot start performance monitor');
      return;
    }
    _performanceMonitor ??= PerformanceMonitor(
      sink: inst._connection,
      sessionId: inst._connection.sessionId ?? '',
      deviceId: inst._connection.deviceId,
      targetFps: targetFps,
    );
    _performanceMonitor!.start();
  }

  static void stopPerformance() {
    _performanceMonitor?.stop();
  }

  static void markStartup(String label, {DateTime? startedAt}) {
    _performanceMonitor?.markStartup(label, startedAt: startedAt);
  }

  static void dispose() {
    NetworkCapture.dispose();
    LogCapture.dispose();
    DatabaseCapture.dispose();
    _performanceMonitor?.dispose();
    _performanceMonitor = null;
    _deviceCollector = null;
    _customCapture = null;
    _activeCorrelationId = null;
    _instance?._connection.dispose();
    _instance = null;
  }

  static Future<void> refreshDeviceInfo() async {
    await _deviceCollector?.collect();
  }

  /// Runs [fn] with [correlationId] set as the active correlation context.
  /// This is synchronous stack-based — correlation does NOT propagate across
  /// async gaps. Use [withCorrelationAsync] for async blocks (awaited only).
  static T withCorrelation<T>(String correlationId, T Function() fn) {
    final previous = _activeCorrelationId;
    _activeCorrelationId = correlationId;
    try {
      return fn();
    } finally {
      _activeCorrelationId = previous;
    }
  }

  /// Async variant of [withCorrelation]. Correlation is set for the duration
  /// of the awaited future. Does NOT propagate to other concurrent async
  /// operations on the same isolate.
  static Future<T> withCorrelationAsync<T>(String correlationId, Future<T> Function() fn) async {
    final previous = _activeCorrelationId;
    _activeCorrelationId = correlationId;
    try {
      return await fn();
    } finally {
      _activeCorrelationId = previous;
    }
  }

  static String? get activeCorrelationId => _activeCorrelationId;

  static void track(
    String eventName, {
    String? category,
    String? description,
    Map<String, Object?>? attributes,
  }) {
    _customCapture?.track(
      eventName,
      category: category,
      description: description,
      attributes: attributes,
      correlationId: _activeCorrelationId,
    );
  }

  static void breadcrumb(
    String message, {
    String? category,
    Map<String, Object?>? data,
  }) {
    _customCapture?.breadcrumb(
      message,
      category: category,
      data: data,
      correlationId: _activeCorrelationId,
    );
  }

  static DevLensLogger logger(String name) => DevLensLogger(name);

  static Stream<SdkConnectionState>? get connectionState => _instance?._connection.stateStream;

  static SdkConnectionState get currentState =>
      _instance?._connection.currentState ?? SdkConnectionState.disconnected;

  static String? get sessionId => _instance?._connection.sessionId;

  static bool get isInitialized => _instance != null;

  static DevLensConfig? get config => _instance?._config;
}
