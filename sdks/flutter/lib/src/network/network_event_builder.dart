import 'dart:io';

import 'package:devlens_protocol/devlens_protocol.dart';

import 'network_capture_config.dart';
import 'network_redactor.dart';

class NetworkEventBuilder {
  NetworkEventBuilder({
    required NetworkCaptureConfig config,
    required String sdkVersion,
    required String platform,
    required String appVersion,
    required String captureAdapter,
  })  : _config = config,
        _sdkVersion = sdkVersion,
        _platform = platform,
        _appVersion = appVersion,
        _captureAdapter = captureAdapter;

  final NetworkCaptureConfig _config;
  final String _sdkVersion;
  final String _platform;
  final String _appVersion;
  final String _captureAdapter;

  NetworkRequestEvent buildRequest({
    required String requestId,
    required String method,
    required Uri uri,
    required Map<String, String> headers,
    String? body,
    required DateTime timestamp,
  }) {
    final redactedHeaders = _config.captureRequestHeaders
        ? NetworkRedactor.redactHeaders(headers, _config.redactedHeaders)
        : const <String, String>{};

    final redactedParams = NetworkRedactor.redactQueryParams(
      uri.queryParameters,
      _config.redactedQueryParams,
    );

    String? capturedBody;
    bool truncated = false;
    int? bodySize;

    if (_config.captureRequestBody && body != null) {
      bodySize = body.length;
      final (tb, t) = NetworkRedactor.truncateBody(body, _config.maxBodyBytes);
      if (!NetworkRedactor.isBinaryBody(tb)) {
        capturedBody = tb;
        truncated = t;
      }
    }

    return NetworkRequestEvent(
      requestId: requestId,
      method: method,
      url: uri.toString(),
      scheme: uri.scheme,
      host: uri.host,
      port: uri.hasPort ? uri.port : (uri.scheme == 'https' ? 443 : 80),
      path: uri.path.isEmpty ? '/' : uri.path,
      queryParameters: redactedParams,
      requestHeaders: redactedHeaders,
      requestBody: capturedBody,
      requestBodyTruncated: truncated,
      requestBodySize: bodySize,
      requestTimestamp: timestamp,
      captureAdapter: _captureAdapter,
      sdkVersion: _sdkVersion,
      platform: _platform,
      appVersion: _appVersion,
    );
  }

  NetworkResponseEvent buildResponse({
    required String requestId,
    required int statusCode,
    required Map<String, String> headers,
    String? body,
    required DateTime requestTimestamp,
    required DateTime responseTimestamp,
  }) {
    final redactedHeaders = _config.captureResponseHeaders
        ? NetworkRedactor.redactHeaders(headers, _config.redactedHeaders)
        : const <String, String>{};

    String? capturedBody;
    bool truncated = false;
    int? bodySize;

    if (_config.captureResponseBody && body != null) {
      bodySize = body.length;
      final (tb, t) = NetworkRedactor.truncateBody(body, _config.maxBodyBytes);
      if (!NetworkRedactor.isBinaryBody(tb)) {
        capturedBody = tb;
        truncated = t;
      }
    }

    return NetworkResponseEvent(
      requestId: requestId,
      statusCode: statusCode,
      responseHeaders: redactedHeaders,
      responseBody: capturedBody,
      responseBodyTruncated: truncated,
      responseBodySize: bodySize,
      responseTimestamp: responseTimestamp,
      durationMs: responseTimestamp.difference(requestTimestamp).inMilliseconds,
    );
  }

  NetworkFailureEvent buildFailure({
    required String requestId,
    required Object error,
    required DateTime requestTimestamp,
  }) {
    final failureTimestamp = DateTime.now();
    return NetworkFailureEvent(
      requestId: requestId,
      failureType: classifyError(error),
      errorMessage: error.toString(),
      failureTimestamp: failureTimestamp,
      durationMs: failureTimestamp.difference(requestTimestamp).inMilliseconds,
    );
  }

  static NetworkFailureType classifyError(Object error) {
    if (error is SocketException) {
      final msg = error.message.toLowerCase();
      if (msg.contains('connection refused')) {
        return NetworkFailureType.connectionRefused;
      }
      if (msg.contains('failed host lookup') ||
          msg.contains('no address associated with hostname')) {
        return NetworkFailureType.dnsFailure;
      }
      return NetworkFailureType.socketError;
    }
    final str = error.toString().toLowerCase();
    if (str.contains('timeout') || str.contains('timed out')) {
      return NetworkFailureType.timeout;
    }
    if (str.contains('handshake') ||
        str.contains('certificate') ||
        str.contains('tls') ||
        str.contains('ssl')) {
      return NetworkFailureType.tlsFailure;
    }
    if (str.contains('cancel')) {
      return NetworkFailureType.cancelled;
    }
    return NetworkFailureType.unknown;
  }
}
