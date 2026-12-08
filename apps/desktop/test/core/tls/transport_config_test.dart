import 'package:flutter_test/flutter_test.dart';

import 'package:devlens_desktop/core/transport/transport_config.dart';

void main() {
  group('TransportConfig.validate', () {
    test('loopback with TLS disabled is valid', () {
      const config = TransportConfig(bindLoopbackOnly: true, enableTls: false);
      expect(() => config.validate(), returnsNormally);
    });

    test('loopback with TLS enabled and paths is valid', () {
      const config = TransportConfig(
        bindLoopbackOnly: true,
        enableTls: true,
        certificatePemPath: '/tmp/server.crt',
        privateKeyPemPath: '/tmp/server.key',
      );
      expect(() => config.validate(), returnsNormally);
    });

    test('LAN binding without TLS throws ArgumentError', () {
      const config = TransportConfig(bindLoopbackOnly: false, enableTls: false);
      expect(() => config.validate(), throwsArgumentError);
    });

    test('LAN binding with TLS enabled and paths is valid', () {
      const config = TransportConfig(
        bindLoopbackOnly: false,
        enableTls: true,
        certificatePemPath: '/tmp/server.crt',
        privateKeyPemPath: '/tmp/server.key',
      );
      expect(() => config.validate(), returnsNormally);
    });

    test('TLS enabled without cert path throws ArgumentError', () {
      const config = TransportConfig(
        enableTls: true,
        certificatePemPath: null,
        privateKeyPemPath: '/tmp/server.key',
      );
      expect(() => config.validate(), throwsArgumentError);
    });

    test('TLS enabled without key path throws ArgumentError', () {
      const config = TransportConfig(
        enableTls: true,
        certificatePemPath: '/tmp/server.crt',
        privateKeyPemPath: null,
      );
      expect(() => config.validate(), throwsArgumentError);
    });
  });
}
