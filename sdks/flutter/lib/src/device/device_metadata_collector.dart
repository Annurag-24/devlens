import 'dart:io' show Platform;

import 'package:device_info_plus/device_info_plus.dart';
import 'package:devlens_core/devlens_core.dart';
import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:logging/logging.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:uuid/uuid.dart';

class DeviceMetadataCollector {
  DeviceMetadataCollector({
    required String sessionId,
    required String sdkVersion,
    required String deviceId,
    required EventIngress ingress,
  })  : _sessionId = sessionId,
        _sdkVersion = sdkVersion,
        _deviceId = deviceId,
        _ingress = ingress;

  final String _sessionId;
  final String _sdkVersion;
  final String _deviceId;
  final EventIngress _ingress;
  final _uuid = const Uuid();
  final _log = Logger('DeviceMetadataCollector');
  int _sequence = 0;

  Future<void> collect() async {
    try {
      final event = await _buildEvent();
      final eventType = _sequence == 1
          ? DeviceEventType.deviceInfo
          : DeviceEventType.deviceInfoRefresh;
      final envelope = EventEnvelope(
        protocolVersion: ProtocolVersion.currentString,
        sessionId: event.sessionId,
        deviceId: event.deviceId,
        eventId: event.eventId,
        correlationId: event.correlationId,
        module: EventModule.device,
        eventType: eventType,
        timestamp: event.timestamp,
        payload: event.toJson(),
      );
      _ingress.submit(envelope);
      _log.info('Device metadata collected for session $_sessionId');
    } catch (e, st) {
      _log.warning('Device metadata collection failed: $e', e, st);
    }
  }

  Future<DeviceInfoEvent> _buildEvent() async {
    final packageInfo = await PackageInfo.fromPlatform();
    final devicePlugin = DeviceInfoPlugin();

    String? manufacturer, model, deviceName, osVersion, platform;

    if (!kIsWeb) {
      if (Platform.isAndroid) {
        final info = await devicePlugin.androidInfo;
        manufacturer = info.manufacturer;
        model = info.model;
        deviceName = info.device;
        osVersion = 'Android ${info.version.release} (SDK ${info.version.sdkInt})';
        platform = 'android';
      } else if (Platform.isIOS) {
        final info = await devicePlugin.iosInfo;
        manufacturer = 'Apple';
        model = info.model;
        deviceName = info.name;
        osVersion = 'iOS ${info.systemVersion}';
        platform = 'ios';
      } else if (Platform.isMacOS) {
        final info = await devicePlugin.macOsInfo;
        manufacturer = 'Apple';
        model = info.model;
        deviceName = info.computerName;
        osVersion = 'macOS ${info.osRelease}';
        platform = 'macos';
      } else if (Platform.isWindows) {
        final info = await devicePlugin.windowsInfo;
        manufacturer = null;
        model = null;
        deviceName = info.computerName;
        osVersion = 'Windows ${info.majorVersion}.${info.minorVersion}';
        platform = 'windows';
      } else if (Platform.isLinux) {
        final info = await devicePlugin.linuxInfo;
        manufacturer = null;
        model = null;
        deviceName = info.name;
        osVersion = info.prettyName;
        platform = 'linux';
      }
    }

    final dispatcher = WidgetsBinding.instance.platformDispatcher;
    final view = dispatcher.views.firstOrNull;
    final physicalSize = view?.physicalSize;
    final dpr = view?.devicePixelRatio;

    final locale = dispatcher.locale;

    final tzOffset = DateTime.now().timeZoneOffset;
    final sign = tzOffset.isNegative ? '-' : '+';
    final hours = tzOffset.inHours.abs().toString().padLeft(2, '0');
    final minutes = (tzOffset.inMinutes.abs() % 60).toString().padLeft(2, '0');
    final tzString = 'UTC$sign$hours:$minutes';

    // Build mode detection via assert trick (compile-time constant).
    // kDebugMode and kProfileMode are reliable Flutter constants.
    final buildMode = kDebugMode ? 'debug' : (kProfileMode ? 'profile' : 'release');

    return DeviceInfoEvent(
      eventId: _uuid.v4(),
      sessionId: _sessionId,
      timestamp: DateTime.now().toUtc(),
      deviceId: _deviceId,
      platform: platform,
      osVersion: osVersion,
      manufacturer: manufacturer,
      model: model,
      deviceName: deviceName,
      physicalScreenWidth: physicalSize?.width,
      physicalScreenHeight: physicalSize?.height,
      devicePixelRatio: dpr,
      logicalScreenWidth: (physicalSize != null && dpr != null) ? physicalSize.width / dpr : null,
      logicalScreenHeight: (physicalSize != null && dpr != null) ? physicalSize.height / dpr : null,
      locale: locale.toString(),
      languageCode: locale.languageCode,
      countryCode: locale.countryCode,
      timezone: tzString,
      appName: packageInfo.appName,
      appVersion: packageInfo.version,
      buildNumber: packageInfo.buildNumber.isNotEmpty ? packageInfo.buildNumber : null,
      packageId: packageInfo.packageName.isNotEmpty ? packageInfo.packageName : null,
      buildMode: buildMode,
      // Flutter/Dart version not reliably exposed via stable public API.
      flutterVersion: null,
      dartVersion: null,
      sdkVersion: _sdkVersion,
      sequence: _sequence++,
    );
  }
}
