import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';

import '../../network_capture.dart';
import '../../network_capture_config.dart';
import '../../network_event_builder.dart';

/// A drop-in [http.BaseClient] wrapper that captures HTTP traffic via DevLens.
///
/// Replace your existing [http.Client] with this wrapper:
/// ```dart
/// final client = DevLensHttpClient(http.Client());
/// final response = await client.get(Uri.parse('https://api.example.com'));
/// ```
class DevLensHttpClient extends http.BaseClient {
  DevLensHttpClient(
    this._inner, {
    NetworkCaptureConfig? captureConfig,
  }) : _captureConfig = captureConfig ?? const NetworkCaptureConfig();

  final http.Client _inner;
  final NetworkCaptureConfig _captureConfig;
  static const _uuid = Uuid();

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final capture = NetworkCapture.instance;
    final shouldCapture = capture != null &&
        _captureConfig.enabled &&
        _captureConfig.shouldCaptureDomain(request.url.host);

    final requestId = _uuid.v4();
    final requestTimestamp = DateTime.now();
    NetworkEventBuilder? builder;

    if (shouldCapture) {
      builder = capture.builderFor('http');
      final headers = Map<String, String>.from(request.headers);

      // Read request body without consuming the stream
      String? requestBody;
      if (request is http.Request && _captureConfig.captureRequestBody) {
        requestBody = request.body;
      }

      final reqEvent = builder.buildRequest(
        requestId: requestId,
        method: request.method,
        uri: request.url,
        headers: headers,
        body: requestBody,
        timestamp: requestTimestamp,
      );
      capture.captureRequest(reqEvent);
    }

    try {
      final response = await _inner.send(request);

      if (shouldCapture && builder != null) {
        // Buffer response body
        final bytes = <int>[];
        final bodyStream = response.stream.map((chunk) {
          bytes.addAll(chunk);
          return chunk;
        });

        // Collect body bytes
        final allBytes = await Stream.fromIterable(
          [await _collectStream(bodyStream)],
        ).first;

        String? body;
        if (allBytes.isNotEmpty) {
          try {
            body = String.fromCharCodes(allBytes);
          } catch (_) {
            // binary — skip
          }
        }

        final responseHeaders = response.headers.map((k, v) => MapEntry(k, v));
        final respEvent = builder.buildResponse(
          requestId: requestId,
          statusCode: response.statusCode,
          headers: responseHeaders,
          body: body,
          requestTimestamp: requestTimestamp,
          responseTimestamp: DateTime.now(),
        );
        capture.captureResponse(respEvent);

        // Return the response with replayed body
        return http.StreamedResponse(
          Stream.fromIterable([allBytes]),
          response.statusCode,
          contentLength: response.contentLength,
          request: response.request,
          headers: response.headers,
          isRedirect: response.isRedirect,
          persistentConnection: response.persistentConnection,
          reasonPhrase: response.reasonPhrase,
        );
      }

      return response;
    } catch (e) {
      if (shouldCapture && builder != null) {
        final failEvent = builder.buildFailure(
          requestId: requestId,
          error: e,
          requestTimestamp: requestTimestamp,
        );
        capture.captureFailure(failEvent);
      }
      rethrow;
    }
  }

  static Future<Uint8List> _collectStream(Stream<List<int>> stream) async {
    final bytes = <int>[];
    await for (final chunk in stream) {
      bytes.addAll(chunk);
    }
    return Uint8List.fromList(bytes);
  }

  @override
  void close() => _inner.close();
}
