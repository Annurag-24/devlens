import 'dart:async';

import 'package:devlens_core/devlens_core.dart';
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
  static _DevLensState? _state;
  static final Logger _log = Logger('DevLens');
  static PerformanceMonitor? _performanceMonitor;
  static DeviceMetadataCollector? _deviceCollector;
  static CustomEventCapture? _customCapture;

  /// Stack-based synchronous correlation context. Does NOT propagate across
  /// async gaps or Isolates. Use [withCorrelationAsync] for async blocks,
  /// noting that it only works correctly when awaited without concurrent
  /// calls on the same correlation stack.
  static String? _activeCorrelationId;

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

    if (_state != null) {
      _log.warning('DevLens.init called while already initialized — ignoring');
      return;
    }

    // Assign state SYNCHRONOUSLY before any await so localSessionId and ingress
    // are non-null immediately — apps that do not await init() can read them.
    final localSessionId = const Uuid().v4();
    final store = InMemoryEventStore(
      maxEvents: config.maxInMemoryEvents,
      maxBytes: config.maxInMemoryBytes,
      maxEventBytes: config.maxEventBytes,
    );
    final pipeline = LocalEventPipeline(
      localSessionId: localSessionId,
      store: store,
      onTransportError: (err, _) => _log.warning('Transport error: $err'),
    );
    _state = _DevLensState(
      config: config,
      pipeline: pipeline,
      store: store,
      localSessionId: localSessionId,
    );

    final deviceIdManager = DeviceIdManager(log: _log);
    final deviceId = await deviceIdManager.getOrCreateDeviceId();

    // Guard: dispose() may have been called while we awaited device-id I/O.
    if (_state?.localSessionId != localSessionId) return;

    _state!.deviceId = deviceId;

    if (config.desktopSyncEnabled) {
      final appId =
          '${config.appName.toLowerCase().replaceAll(' ', '.')}.${const Uuid().v4().substring(0, 8)}';

      final connection = SdkConnection(
        config: config,
        deviceId: deviceId,
        appId: appId,
        log: _log,
      );
      pipeline.addTransport(connection);
      _state!.connection = connection;

      try {
        await connection.connect();
      } catch (e) {
        _log.warning('DevLens initial connection failed — will retry: $e');
      }

      // Guard: dispose() may have been called while we awaited connection.
      if (_state?.localSessionId != localSessionId) {
        await connection.dispose();
        return;
      }
    }

    if (networkCapture != null && networkCapture.enabled) {
      NetworkCapture.initialize(
        config: networkCapture,
        ingress: pipeline,
        sessionId: localSessionId,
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
        ingress: pipeline,
        sessionId: localSessionId,
        deviceId: deviceId,
      );
    }

    final dbConfig = databaseCapture ?? const DatabaseCaptureConfig();
    DatabaseCapture.initialize(
      config: dbConfig,
      ingress: pipeline,
      sessionId: localSessionId,
      deviceId: deviceId,
      sdkVersion: '0.1.0',
    );

    _customCapture = CustomEventCapture(
      ingress: pipeline,
      sessionId: localSessionId,
      deviceId: deviceId,
      sdkVersion: '0.1.0',
    );

    _deviceCollector = DeviceMetadataCollector(
      sessionId: localSessionId,
      sdkVersion: '0.1.0',
      deviceId: deviceId,
      ingress: pipeline,
    );
    unawaited(_deviceCollector!.collect());
  }

  static void startPerformance({int targetFps = 60}) {
    final state = _state;
    if (state == null) {
      _log.warning('DevLens not initialized — cannot start performance monitor');
      return;
    }
    final deviceId = state.deviceId;
    if (deviceId == null) {
      _log.warning('DevLens not ready — deviceId not yet assigned');
      return;
    }
    _performanceMonitor ??= PerformanceMonitor(
      ingress: state.pipeline,
      sessionId: state.localSessionId,
      deviceId: deviceId,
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

  static Future<void> dispose() async {
    NetworkCapture.dispose();
    LogCapture.dispose();
    DatabaseCapture.dispose();
    _performanceMonitor?.dispose();
    _performanceMonitor = null;
    _deviceCollector = null;
    _customCapture = null;
    _activeCorrelationId = null;
    final conn = _state?.connection;
    _state?.store.dispose();
    _state = null;
    await conn?.dispose().timeout(const Duration(seconds: 3), onTimeout: () {});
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

  static Stream<SdkConnectionState>? get connectionState => _state?.connection?.stateStream;

  static SdkConnectionState get currentState =>
      _state?.connection?.currentState ?? SdkConnectionState.disconnected;

  static String? get localSessionId => _state?.localSessionId;

  static String? get sessionId => _state?.localSessionId;

  static EventIngress? get ingress => _state?.pipeline;

  static List<EventEnvelope> get memorySnapshot => _state?.store.snapshot ?? const [];

  static bool get isInitialized => _state != null;

  static DevLensConfig? get config => _state?.config;
}

class _DevLensState {
  _DevLensState({
    required this.config,
    required this.pipeline,
    required this.store,
    required this.localSessionId,
  });

  final DevLensConfig config;
  // connection is null until after the first await in init() completes,
  // and remains null in local-only mode (desktopSyncEnabled=false).
  SdkConnection? connection;
  final LocalEventPipeline pipeline;
  final InMemoryEventStore store;
  final String localSessionId;
  // Set after the deviceId await in init(); null during the brief window
  // before that await completes.
  String? deviceId;
}
