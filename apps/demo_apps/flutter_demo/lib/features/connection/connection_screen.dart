import 'package:devlens_flutter/devlens_flutter.dart';

import '../database/database_demo_screen.dart';
import '../device/device_inspector_screen.dart';
import '../logs/log_test_screen.dart';
import '../network_test/network_test_screen.dart';
import '../performance/performance_test_screen.dart';
import '../timeline/timeline_demo_screen.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'connection_provider.dart';

class ConnectionScreen extends ConsumerStatefulWidget {
  const ConnectionScreen({super.key});

  @override
  ConsumerState<ConnectionScreen> createState() => _ConnectionScreenState();
}

class _ConnectionScreenState extends ConsumerState<ConnectionScreen> {
  final _hostController = TextEditingController(text: '127.0.0.1');
  final _portController = TextEditingController(text: '8765');
  final _tokenController = TextEditingController();
  bool _connecting = false;

  @override
  void dispose() {
    _hostController.dispose();
    _portController.dispose();
    _tokenController.dispose();
    super.dispose();
  }

  Future<void> _connect() async {
    setState(() => _connecting = true);
    try {
      if (DevLens.isInitialized) DevLens.dispose();
      await DevLens.init(
        config: DevLensConfig(
          appName: 'DevLens Demo App',
          appVersion: '1.0.0',
          serverHost: _hostController.text.trim(),
          serverPort: int.tryParse(_portController.text.trim()) ?? 8765,
          pairingToken: _tokenController.text.trim(),
        ),
        networkCapture: const NetworkCaptureConfig(captureResponseBody: true),
      );
      _listenToConnectionState();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Connection error: $e')));
      }
    } finally {
      if (mounted) setState(() => _connecting = false);
    }
  }

  void _listenToConnectionState() {
    DevLens.connectionState?.listen((state) {
      if (mounted) ref.read(connectionStateProvider.notifier).update(state);
    });
  }

  void _disconnect() {
    DevLens.dispose();
    ref.read(connectionStateProvider.notifier).update(SdkConnectionState.disconnected);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final connectionState = ref.watch(connectionStateProvider);
    final state = connectionState.whenOrNull(data: (s) => s);
    final isConnected = state == SdkConnectionState.connected;

    return Scaffold(
      appBar: AppBar(
        title: const Text('DevLens Demo'),
        backgroundColor: const Color(0xFF5B7CF6),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _StatusCard(state: state),
            const SizedBox(height: 24),
            const Text(
              'Desktop Connection',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _hostController,
              decoration: const InputDecoration(
                labelText: 'Server Host',
                hintText: '127.0.0.1',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              enabled: !isConnected,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _portController,
              decoration: const InputDecoration(
                labelText: 'Server Port',
                hintText: '8765',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              keyboardType: TextInputType.number,
              enabled: !isConnected,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _tokenController,
              decoration: const InputDecoration(
                labelText: 'Pairing Token',
                hintText: 'Paste token from DevLens desktop',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              enabled: !isConnected,
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                FilledButton(
                  onPressed: isConnected || _connecting ? null : _connect,
                  child: _connecting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Connect'),
                ),
                const SizedBox(width: 12),
                OutlinedButton(
                  onPressed: isConnected ? _disconnect : null,
                  child: const Text('Disconnect'),
                ),
              ],
            ),
            if (DevLens.sessionId != null) ...[
              const SizedBox(height: 24),
              const Divider(),
              const SizedBox(height: 12),
              Text(
                'Session ID',
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                DevLens.sessionId!,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
              ),
              const SizedBox(height: 24),
              const Divider(),
              const SizedBox(height: 12),
              FilledButton.tonal(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const NetworkTestScreen()),
                ),
                child: const Text('Open Network Test'),
              ),
              const SizedBox(height: 12),
              FilledButton.tonal(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const LogTestScreen()),
                ),
                child: const Text('Open Log Test'),
              ),
              const SizedBox(height: 12),
              FilledButton.tonal(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const PerformanceTestScreen()),
                ),
                child: const Text('Open Performance Test'),
              ),
              const SizedBox(height: 12),
              FilledButton.tonal(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const DeviceInspectorScreen()),
                ),
                child: const Text('Open Device Inspector'),
              ),
              const SizedBox(height: 12),
              FilledButton.tonal(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const TimelineDemoScreen()),
                ),
                child: const Text('Open Timeline Demo'),
              ),
              const SizedBox(height: 12),
              FilledButton.tonal(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const DatabaseDemoScreen()),
                ),
                child: const Text('Open Database Demo'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({this.state});

  final SdkConnectionState? state;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (state) {
      SdkConnectionState.connected => ('Connected', Colors.green),
      SdkConnectionState.connecting => ('Connecting…', Colors.orange),
      SdkConnectionState.handshaking => ('Handshaking…', Colors.orange),
      SdkConnectionState.reconnecting => ('Reconnecting…', Colors.orange),
      SdkConnectionState.error => ('Error', Colors.red),
      _ => ('Disconnected', Colors.grey),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        border: Border.all(color: color.withValues(alpha: 0.3)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          Text(
            label,
            style: TextStyle(fontWeight: FontWeight.w500, color: color.withValues(alpha: 0.9)),
          ),
        ],
      ),
    );
  }
}
