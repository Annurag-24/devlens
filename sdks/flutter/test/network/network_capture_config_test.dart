import 'package:flutter_test/flutter_test.dart';

import 'package:devlens_flutter/src/network/network_capture_config.dart';

void main() {
  group('NetworkCaptureConfig', () {
    test('defaults to enabled with no body capture', () {
      const config = NetworkCaptureConfig();
      expect(config.enabled, isTrue);
      expect(config.captureRequestBody, isFalse);
      expect(config.captureResponseBody, isTrue);
    });

    test('shouldCaptureDomain — no filters allows all', () {
      const config = NetworkCaptureConfig();
      expect(config.shouldCaptureDomain('api.example.com'), isTrue);
    });

    test('shouldCaptureDomain — blocklist excludes domain', () {
      const config =
          NetworkCaptureConfig(domainBlocklist: ['analytics.example.com']);
      expect(
          config.shouldCaptureDomain('analytics.example.com'), isFalse);
      expect(config.shouldCaptureDomain('api.example.com'), isTrue);
    });

    test('shouldCaptureDomain — allowlist restricts to listed domains', () {
      const config =
          NetworkCaptureConfig(domainAllowlist: ['api.example.com']);
      expect(config.shouldCaptureDomain('api.example.com'), isTrue);
      expect(config.shouldCaptureDomain('other.example.com'), isFalse);
    });

    test('blocklist takes precedence over allowlist', () {
      const config = NetworkCaptureConfig(
        domainAllowlist: ['api.example.com'],
        domainBlocklist: ['api.example.com'],
      );
      expect(config.shouldCaptureDomain('api.example.com'), isFalse);
    });
  });
}
