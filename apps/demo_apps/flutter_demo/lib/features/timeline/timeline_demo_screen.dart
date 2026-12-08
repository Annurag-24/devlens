import 'dart:convert';

import 'package:devlens_flutter/devlens_flutter.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';

class TimelineDemoScreen extends StatefulWidget {
  const TimelineDemoScreen({super.key});

  @override
  State<TimelineDemoScreen> createState() => _TimelineDemoScreenState();
}

class _TimelineDemoScreenState extends State<TimelineDemoScreen> {
  final _log = DevLens.logger('TimelineDemo');
  final _results = <String>[];
  bool _running = false;
  final _uuid = const Uuid();

  late final _httpClient = DevLensHttpClient(
    http.Client(),
    captureConfig: const NetworkCaptureConfig(captureResponseBody: true),
  );

  @override
  void dispose() {
    _httpClient.close();
    super.dispose();
  }

  void _addResult(String msg) {
    if (mounted) setState(() => _results.insert(0, msg));
  }

  Future<void> _scenarioCheckout() async {
    if (_running) return;
    setState(() => _running = true);
    final corrId = 'checkout-${_uuid.v4().substring(0, 8)}';
    try {
      await DevLens.withCorrelationAsync(corrId, () async {
        _log.info('Checkout started', extra: {'cartItems': 3, 'total': 2499.0});
        final response = await _httpClient.post(
          Uri.parse('https://httpbin.org/post'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'orderId': 'ORD-${_uuid.v4().substring(0, 8)}', 'amount': 2499.0}),
        );
        _log.info('Checkout completed', extra: {'status': response.statusCode});
        _addResult('Checkout flow: ${response.statusCode}');
      });
    } catch (e) {
      _log.error('Checkout failed', error: e);
      _addResult('Checkout failed: $e');
    } finally {
      setState(() => _running = false);
    }
  }

  Future<void> _scenarioFailedApi() async {
    if (_running) return;
    setState(() => _running = true);
    final corrId = 'api-fail-${_uuid.v4().substring(0, 8)}';
    try {
      await DevLens.withCorrelationAsync(corrId, () async {
        _log.debug('Initiating request');
        try {
          await _httpClient.get(Uri.parse('https://httpbin.org/status/500'));
        } catch (e) {
          _log.error('Request failed', error: e);
        }
        _log.warning('Falling back to cached data');
        _addResult('Failed API scenario complete');
      });
    } finally {
      setState(() => _running = false);
    }
  }

  Future<void> _scenarioPerformance() async {
    if (_running) return;
    setState(() => _running = true);
    _log.info('Performance scenario started');
    DevLens.startPerformance(targetFps: 60);
    await Future<void>.delayed(const Duration(seconds: 3));
    DevLens.stopPerformance();
    _log.info('Performance scenario ended');
    _addResult('Performance scenario: 3s recorded');
    setState(() => _running = false);
  }

  Future<void> _scenarioDeviceRefresh() async {
    if (_running) return;
    setState(() => _running = true);
    _log.info('Refreshing device metadata');
    await DevLens.refreshDeviceInfo();
    _log.info('Device metadata refreshed');
    _addResult('Device metadata refreshed and sent');
    setState(() => _running = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Timeline Demo'),
        backgroundColor: const Color(0xFF5B7CF6),
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _ScenarioButton(
                  label: 'A: Checkout Flow',
                  description: 'Log + HTTP POST with correlation ID',
                  onTap: _running ? null : _scenarioCheckout,
                ),
                const SizedBox(height: 8),
                _ScenarioButton(
                  label: 'B: Failed API',
                  description: 'HTTP 500 + fallback log with correlation ID',
                  onTap: _running ? null : _scenarioFailedApi,
                ),
                const SizedBox(height: 8),
                _ScenarioButton(
                  label: 'C: Performance Activity',
                  description: 'Start perf monitor for 3s',
                  onTap: _running ? null : _scenarioPerformance,
                ),
                const SizedBox(height: 8),
                _ScenarioButton(
                  label: 'D: Device Metadata Refresh',
                  description: 'Send fresh device info to DevLens',
                  onTap: _running ? null : _scenarioDeviceRefresh,
                ),
              ],
            ),
          ),
          if (_running)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: CircularProgressIndicator(),
            ),
          const Divider(),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _results.length,
              itemBuilder: (context, i) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(
                  _results[i],
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScenarioButton extends StatelessWidget {
  const _ScenarioButton({required this.label, required this.description, required this.onTap});

  final String label;
  final String description;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton.tonal(
        onPressed: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
              Text(description, style: TextStyle(fontSize: 11, color: Colors.grey[600])),
            ],
          ),
        ),
      ),
    );
  }
}
