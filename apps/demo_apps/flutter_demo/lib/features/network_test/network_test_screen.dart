import 'package:devlens_flutter/devlens_flutter.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class NetworkTestScreen extends StatefulWidget {
  const NetworkTestScreen({super.key});

  @override
  State<NetworkTestScreen> createState() => _NetworkTestScreenState();
}

class _NetworkTestScreenState extends State<NetworkTestScreen> {
  final _results = <_TestResult>[];
  bool _running = false;

  final _httpClient = DevLensHttpClient(
    http.Client(),
    captureConfig: NetworkCaptureConfig(captureResponseBody: true),
  );

  late final Dio _dio = Dio()
    ..interceptors.add(
      const DevLensDioInterceptor(captureConfig: NetworkCaptureConfig(captureResponseBody: true)),
    );

  @override
  void dispose() {
    _httpClient.close();
    _dio.close();
    super.dispose();
  }

  Future<void> _runAll() async {
    setState(() {
      _results.clear();
      _running = true;
    });
    await _runTest('GET /get (http)', _testHttpGet);
    await _runTest('POST /post (http)', _testHttpPost);
    await _runTest('GET /status/404 (dio)', _testDio404);
    await _runTest('GET /delay/2 timeout (dio)', _testDioTimeout);
    await _runTest('GET /status/500 (http)', _testHttp500);
    setState(() => _running = false);
  }

  Future<void> _runTest(String name, Future<void> Function() fn) async {
    try {
      await fn();
      _addResult(name, true, 'OK');
    } catch (e) {
      _addResult(name, false, e.toString());
    }
  }

  void _addResult(String name, bool success, String detail) {
    setState(() => _results.add(_TestResult(name: name, success: success, detail: detail)));
  }

  Future<void> _testHttpGet() async {
    final res = await _httpClient.get(Uri.parse('https://httpbin.org/get'));
    if (res.statusCode != 200) throw Exception('Status ${res.statusCode}');
  }

  Future<void> _testHttpPost() async {
    final res = await _httpClient.post(
      Uri.parse('https://httpbin.org/post'),
      body: '{"test": "value"}',
      headers: {'content-type': 'application/json'},
    );
    if (res.statusCode != 200) throw Exception('Status ${res.statusCode}');
  }

  Future<void> _testDio404() async {
    try {
      await _dio.get('https://httpbin.org/status/404');
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return;
      rethrow;
    }
  }

  Future<void> _testDioTimeout() async {
    final dioTimeout = Dio(
      BaseOptions(
        connectTimeout: const Duration(milliseconds: 500),
        receiveTimeout: const Duration(milliseconds: 500),
      ),
    )..interceptors.add(const DevLensDioInterceptor());
    try {
      await dioTimeout.get('https://httpbin.org/delay/2');
      throw Exception('Expected timeout');
    } on DioException catch (e) {
      if (e.type == DioExceptionType.receiveTimeout ||
          e.type == DioExceptionType.connectionTimeout) {
        return;
      }
      rethrow;
    } finally {
      dioTimeout.close();
    }
  }

  Future<void> _testHttp500() async {
    final res = await _httpClient.get(Uri.parse('https://httpbin.org/status/500'));
    if (res.statusCode != 500) throw Exception('Expected 500, got ${res.statusCode}');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Network Test')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton(
              onPressed: _running ? null : _runAll,
              child: _running
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Run All Tests'),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: _results.length,
              itemBuilder: (context, i) {
                final r = _results[i];
                return ListTile(
                  leading: Icon(
                    r.success ? Icons.check_circle : Icons.error,
                    color: r.success ? Colors.green : Colors.red,
                  ),
                  title: Text(r.name),
                  subtitle: Text(r.detail, maxLines: 2, overflow: TextOverflow.ellipsis),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _TestResult {
  const _TestResult({required this.name, required this.success, required this.detail});

  final String name;
  final bool success;
  final String detail;
}
