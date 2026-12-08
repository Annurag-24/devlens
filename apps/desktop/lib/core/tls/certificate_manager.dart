import 'dart:io';

import 'cert_generator.dart';
import 'cert_parser.dart';
import 'fingerprint_calculator.dart';
import 'lan_address_resolver.dart';

class CertificateManager {
  CertificateManager({required String tlsDirectory})
      : _tlsDirectory = tlsDirectory;

  final String _tlsDirectory;

  static const _certFileName = 'server.crt';
  static const _keyFileName = 'server.key';

  String get certPath => '$_tlsDirectory/$_certFileName';
  String get keyPath => '$_tlsDirectory/$_keyFileName';

  Future<ServerCertificate> getOrCreate() async {
    await _ensureDirectory();
    if (await _hasValidCert()) {
      return _loadExisting();
    }
    return _generate();
  }

  Future<ServerCertificate> rotate() async {
    await _ensureDirectory();
    _deleteExisting();
    return _generate();
  }

  Future<CertificateStatus> getStatus() async {
    if (!File(certPath).existsSync() || !File(keyPath).existsSync()) {
      return CertificateStatus.missing;
    }
    try {
      final cert = await _loadExisting();
      if (cert.isExpired) return CertificateStatus.expired;
      return CertificateStatus.valid;
    } catch (_) {
      return CertificateStatus.invalid;
    }
  }

  Future<bool> _hasValidCert() async {
    if (!File(certPath).existsSync() || !File(keyPath).existsSync()) {
      return false;
    }
    try {
      final (_, notAfter) = await CertParser.parseDates(certPath);
      return DateTime.now().isBefore(notAfter);
    } catch (_) {
      return false;
    }
  }

  Future<ServerCertificate> _loadExisting() async {
    final (notBefore, notAfter) = await CertParser.parseDates(certPath);
    final fingerprint = await FingerprintCalculator.fromPemFile(certPath);
    return ServerCertificate(
      fingerprint: fingerprint,
      validFrom: notBefore,
      validUntil: notAfter,
      certPath: certPath,
      keyPath: keyPath,
    );
  }

  Future<ServerCertificate> _generate() async {
    final ipSans = await LanAddressResolver.getLocalIpAddresses();
    await CertGenerator().generate(
      certPath: certPath,
      keyPath: keyPath,
      ipSans: ipSans,
    );
    return _loadExisting();
  }

  void _deleteExisting() {
    final cert = File(certPath);
    final key = File(keyPath);
    if (cert.existsSync()) cert.deleteSync();
    if (key.existsSync()) key.deleteSync();
  }

  Future<void> _ensureDirectory() async {
    final dir = Directory(_tlsDirectory);
    if (!dir.existsSync()) {
      await dir.create(recursive: true);
      // Restrict directory to owner-only where supported.
      // On Windows, icacls provides best-effort ACL restriction.
      // On Unix, chmod 700 is authoritative.
      if (Platform.isWindows) {
        final username =
            Platform.environment['USERNAME'] ?? Platform.environment['USER'];
        if (username != null) {
          await Process.run('icacls', [_tlsDirectory, '/inheritance:r']);
          await Process.run(
              'icacls', [_tlsDirectory, '/grant:r', '$username:F']);
        }
      } else {
        await Process.run('chmod', ['700', _tlsDirectory]);
      }
    }
  }
}

class ServerCertificate {
  const ServerCertificate({
    required this.fingerprint,
    required this.validFrom,
    required this.validUntil,
    required this.certPath,
    required this.keyPath,
  });

  final String fingerprint;
  final DateTime validFrom;
  final DateTime validUntil;
  final String certPath;
  final String keyPath;

  bool get isExpired => DateTime.now().isAfter(validUntil);
}

enum CertificateStatus { valid, expired, missing, invalid }
