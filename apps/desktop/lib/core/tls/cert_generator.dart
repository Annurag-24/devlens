import 'dart:io';

class DevLensCertificateException implements Exception {
  const DevLensCertificateException(this.message);
  final String message;
  @override
  String toString() => 'DevLensCertificateException: $message';
}

class CertGenerator {
  Future<void> generate({
    required String certPath,
    required String keyPath,
    required List<String> ipSans,
  }) async {
    final opensslPath = await findOpenSsl();
    if (opensslPath == null) {
      throw const DevLensCertificateException(
        'OpenSSL not found. '
        'On Windows, install Git for Windows (https://git-scm.com/download/win) '
        'or add OpenSSL to your PATH. '
        'On macOS, install via Homebrew: brew install openssl',
      );
    }

    final allIps = ['127.0.0.1', ...ipSans.where((ip) => ip != '127.0.0.1')];
    final sanValue = allIps.map((ip) => 'IP:$ip').join(',');

    final result = await Process.run(opensslPath, [
      'req',
      '-x509',
      '-newkey',
      'rsa:4096',
      '-keyout',
      keyPath,
      '-out',
      certPath,
      '-days',
      '365',
      '-nodes',
      '-subj',
      '/CN=DevLens Desktop/O=DevLens',
      '-addext',
      'subjectAltName=$sanValue',
    ]);

    if (result.exitCode != 0) {
      throw DevLensCertificateException(
        'OpenSSL cert generation failed: ${result.stderr}',
      );
    }

    await _restrictKeyPermissions(keyPath);
  }

  // Public so cert_parser.dart can use the same discovery logic.
  static Future<String?> findOpenSsl() async {
    if (Platform.isWindows) {
      const candidates = [
        r'C:\Program Files\Git\usr\bin\openssl.exe',
        r'C:\Program Files (x86)\Git\usr\bin\openssl.exe',
      ];
      for (final candidate in candidates) {
        if (File(candidate).existsSync()) return candidate;
      }
      final result = await Process.run('where', ['openssl']);
      if (result.exitCode == 0) {
        final first = (result.stdout as String).trim().split('\n').first.trim();
        if (first.isNotEmpty) return first;
      }
      return null;
    } else {
      final result = await Process.run('which', ['openssl']);
      if (result.exitCode == 0) return (result.stdout as String).trim();
      return null;
    }
  }

  static Future<void> _restrictKeyPermissions(String keyPath) async {
    if (Platform.isWindows) {
      // Best-effort ACL restriction on Windows: remove inherited permissions
      // and grant only the current user full control.
      // This is not equivalent to Unix chmod 600 but is the standard approach.
      final username =
          Platform.environment['USERNAME'] ?? Platform.environment['USER'];
      if (username != null) {
        await Process.run('icacls', [keyPath, '/inheritance:r']);
        await Process.run('icacls', [keyPath, '/grant:r', '$username:F']);
      }
    } else {
      await Process.run('chmod', ['600', keyPath]);
    }
  }
}
