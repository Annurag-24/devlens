import 'package:dio/dio.dart';
import 'package:uuid/uuid.dart';

import '../../network_capture.dart';
import '../../network_capture_config.dart';

const _kRequestId = 'devlens_request_id';
const _kRequestTimestamp = 'devlens_request_timestamp';
const _uuid = Uuid();

/// Attach to a [Dio] instance to capture HTTP traffic via DevLens.
///
/// ```dart
/// final dio = Dio();
/// dio.interceptors.add(const DevLensDioInterceptor());
/// ```
class DevLensDioInterceptor extends Interceptor {
  const DevLensDioInterceptor({NetworkCaptureConfig? captureConfig})
      : _captureConfig = captureConfig ?? const NetworkCaptureConfig();

  final NetworkCaptureConfig _captureConfig;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final capture = NetworkCapture.instance;
    if (capture == null ||
        !_captureConfig.enabled ||
        !_captureConfig.shouldCaptureDomain(options.uri.host)) {
      handler.next(options);
      return;
    }

    final requestId = _uuid.v4();
    final requestTimestamp = DateTime.now();
    options.extra[_kRequestId] = requestId;
    options.extra[_kRequestTimestamp] = requestTimestamp;

    final builder = capture.builderFor('dio');
    final headers = options.headers.map((k, v) => MapEntry(k.toString(), v.toString()));

    String? body;
    if (_captureConfig.captureRequestBody && options.data != null) {
      body = options.data.toString();
    }

    final reqEvent = builder.buildRequest(
      requestId: requestId,
      method: options.method,
      uri: options.uri,
      headers: headers,
      body: body,
      timestamp: requestTimestamp,
    );
    capture.captureRequest(reqEvent);

    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    final capture = NetworkCapture.instance;
    final requestId = response.requestOptions.extra[_kRequestId] as String?;
    final requestTimestamp = response.requestOptions.extra[_kRequestTimestamp] as DateTime?;

    if (capture != null && requestId != null && requestTimestamp != null) {
      final builder = capture.builderFor('dio');
      final headers = response.headers.map.map((k, v) => MapEntry(k, v.join(', ')));

      String? body;
      if (_captureConfig.captureResponseBody && response.data != null) {
        body = response.data.toString();
      }

      final respEvent = builder.buildResponse(
        requestId: requestId,
        statusCode: response.statusCode ?? 0,
        headers: headers,
        body: body,
        requestTimestamp: requestTimestamp,
        responseTimestamp: DateTime.now(),
      );
      capture.captureResponse(respEvent);
    }

    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final capture = NetworkCapture.instance;
    final requestId = err.requestOptions.extra[_kRequestId] as String?;
    final requestTimestamp = err.requestOptions.extra[_kRequestTimestamp] as DateTime?;

    if (capture != null && requestId != null && requestTimestamp != null) {
      final builder = capture.builderFor('dio');
      final failEvent = builder.buildFailure(
        requestId: requestId,
        error: err,
        requestTimestamp: requestTimestamp,
      );
      capture.captureFailure(failEvent);
    }

    handler.next(err);
  }
}
