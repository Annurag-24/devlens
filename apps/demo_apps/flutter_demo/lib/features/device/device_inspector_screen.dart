import 'dart:io' show Platform;

import 'package:device_info_plus/device_info_plus.dart';
import 'package:devlens_flutter/devlens_flutter.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

class DeviceInspectorScreen extends StatefulWidget {
  const DeviceInspectorScreen({super.key});

  @override
  State<DeviceInspectorScreen> createState() => _DeviceInspectorScreenState();
}

class _DeviceInspectorScreenState extends State<DeviceInspectorScreen> {
  Map<String, String> _deviceInfo = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _collectInfo();
  }

  Future<void> _collectInfo() async {
    setState(() => _loading = true);
    final info = await _buildInfo();
    if (mounted) {
      setState(() {
        _deviceInfo = info;
        _loading = false;
      });
    }
  }

  Future<Map<String, String>> _buildInfo() async {
    final result = <String, String>{};
    try {
      final pkg = await PackageInfo.fromPlatform();
      result['App Name'] = pkg.appName;
      result['Version'] = pkg.version;
      result['Build Number'] = pkg.buildNumber;
      result['Package ID'] = pkg.packageName;

      final buildMode = kDebugMode ? 'debug' : (kProfileMode ? 'profile' : 'release');
      result['Build Mode'] = buildMode;

      final plugin = DeviceInfoPlugin();
      if (!kIsWeb) {
        if (Platform.isAndroid) {
          final a = await plugin.androidInfo;
          result['Platform'] = 'Android';
          result['OS Version'] = 'Android ${a.version.release} (SDK ${a.version.sdkInt})';
          result['Manufacturer'] = a.manufacturer;
          result['Model'] = a.model;
          result['Device Name'] = a.device;
        } else if (Platform.isIOS) {
          final i = await plugin.iosInfo;
          result['Platform'] = 'iOS';
          result['OS Version'] = 'iOS ${i.systemVersion}';
          result['Model'] = i.model;
          result['Device Name'] = i.name;
        } else if (Platform.isMacOS) {
          final m = await plugin.macOsInfo;
          result['Platform'] = 'macOS';
          result['OS Version'] = 'macOS ${m.osRelease}';
          result['Model'] = m.model;
          result['Computer Name'] = m.computerName;
        }
      }

      final tzOffset = DateTime.now().timeZoneOffset;
      final sign = tzOffset.isNegative ? '-' : '+';
      final h = tzOffset.inHours.abs().toString().padLeft(2, '0');
      final m = (tzOffset.inMinutes.abs() % 60).toString().padLeft(2, '0');
      result['Timezone'] = 'UTC$sign$h:$m';

      final dispatcher = WidgetsBinding.instance.platformDispatcher;
      final locale = dispatcher.locale;
      result['Locale'] = locale.toString();
      result['Language'] = locale.languageCode;
      if (locale.countryCode != null) {
        result['Country'] = locale.countryCode!;
      }
    } catch (e) {
      result['Error'] = e.toString();
    }
    return result;
  }

  Future<void> _refreshAndSend() async {
    await _collectInfo();
    await DevLens.refreshDeviceInfo();
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Device info refreshed and sent')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Device Inspector'),
        backgroundColor: const Color(0xFF5B7CF6),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshAndSend,
            tooltip: 'Refresh & Send',
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                FilledButton.tonal(
                  onPressed: _refreshAndSend,
                  child: const Text('Refresh & Send to DevLens'),
                ),
                const SizedBox(height: 16),
                ..._deviceInfo.entries.map((e) => _InfoRow(label: e.key, value: e.value)),
              ],
            ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: TextStyle(color: Colors.grey[600], fontSize: 13, fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 13))),
        ],
      ),
    );
  }
}
