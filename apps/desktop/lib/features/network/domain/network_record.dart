import 'package:devlens_protocol/devlens_protocol.dart';

enum NetworkRecordStatus { pending, success, failure }

class NetworkRecord {
  const NetworkRecord({
    required this.requestId,
    required this.sessionId,
    required this.deviceId,
    required this.method,
    required this.url,
    required this.scheme,
    required this.host,
    required this.port,
    required this.path,
    required this.queryParameters,
    required this.requestHeaders,
    this.requestBody,
    required this.requestBodyTruncated,
    this.requestBodySize,
    required this.requestTimestamp,
    required this.captureAdapter,
    required this.sdkVersion,
    required this.platform,
    required this.appVersion,
    required this.status,
    this.statusCode,
    this.responseHeaders,
    this.responseBody,
    required this.responseBodyTruncated,
    this.responseBodySize,
    this.responseTimestamp,
    this.durationMs,
    this.failureType,
    this.errorMessage,
  });

  final String requestId;
  final String sessionId;
  final String deviceId;
  final String method;
  final String url;
  final String scheme;
  final String host;
  final int port;
  final String path;
  final Map<String, String> queryParameters;
  final Map<String, String> requestHeaders;
  final String? requestBody;
  final bool requestBodyTruncated;
  final int? requestBodySize;
  final DateTime requestTimestamp;
  final String captureAdapter;
  final String sdkVersion;
  final String platform;
  final String appVersion;

  final NetworkRecordStatus status;
  final int? statusCode;
  final Map<String, String>? responseHeaders;
  final String? responseBody;
  final bool responseBodyTruncated;
  final int? responseBodySize;
  final DateTime? responseTimestamp;
  final int? durationMs;

  final NetworkFailureType? failureType;
  final String? errorMessage;

  NetworkRecord copyWith({
    NetworkRecordStatus? status,
    int? statusCode,
    Map<String, String>? responseHeaders,
    String? responseBody,
    bool? responseBodyTruncated,
    int? responseBodySize,
    DateTime? responseTimestamp,
    int? durationMs,
    NetworkFailureType? failureType,
    String? errorMessage,
  }) {
    return NetworkRecord(
      requestId: requestId,
      sessionId: sessionId,
      deviceId: deviceId,
      method: method,
      url: url,
      scheme: scheme,
      host: host,
      port: port,
      path: path,
      queryParameters: queryParameters,
      requestHeaders: requestHeaders,
      requestBody: requestBody,
      requestBodyTruncated: requestBodyTruncated,
      requestBodySize: requestBodySize,
      requestTimestamp: requestTimestamp,
      captureAdapter: captureAdapter,
      sdkVersion: sdkVersion,
      platform: platform,
      appVersion: appVersion,
      status: status ?? this.status,
      statusCode: statusCode ?? this.statusCode,
      responseHeaders: responseHeaders ?? this.responseHeaders,
      responseBody: responseBody ?? this.responseBody,
      responseBodyTruncated:
          responseBodyTruncated ?? this.responseBodyTruncated,
      responseBodySize: responseBodySize ?? this.responseBodySize,
      responseTimestamp: responseTimestamp ?? this.responseTimestamp,
      durationMs: durationMs ?? this.durationMs,
      failureType: failureType ?? this.failureType,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  static NetworkRecord fromRequest(
    NetworkRequestEvent req, {
    required String sessionId,
    required String deviceId,
  }) {
    return NetworkRecord(
      requestId: req.requestId,
      sessionId: sessionId,
      deviceId: deviceId,
      method: req.method,
      url: req.url,
      scheme: req.scheme,
      host: req.host,
      port: req.port,
      path: req.path,
      queryParameters: req.queryParameters,
      requestHeaders: req.requestHeaders,
      requestBody: req.requestBody,
      requestBodyTruncated: req.requestBodyTruncated,
      requestBodySize: req.requestBodySize,
      requestTimestamp: req.requestTimestamp,
      captureAdapter: req.captureAdapter,
      sdkVersion: req.sdkVersion,
      platform: req.platform,
      appVersion: req.appVersion,
      status: NetworkRecordStatus.pending,
      responseBodyTruncated: false,
    );
  }
}
