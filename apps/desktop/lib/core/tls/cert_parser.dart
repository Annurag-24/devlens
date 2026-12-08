import 'dart:io';

import 'cert_generator.dart';

class CertParser {
  // Returns (notBefore, notAfter) parsed from openssl x509 -noout -dates
  static Future<(DateTime, DateTime)> parseDates(String certPath) async {
    final opensslPath = await CertGenerator.findOpenSsl();
    if (opensslPath == null) {
      throw const DevLensCertificateException(
        'OpenSSL not found — required to read certificate dates.',
      );
    }
    final result = await Process.run(opensslPath, [
      'x509',
      '-noout',
      '-dates',
      '-in',
      certPath,
    ]);

    if (result.exitCode != 0) {
      throw StateError('Failed to parse cert dates: ${result.stderr}');
    }

    final stdout = result.stdout as String;
    DateTime? notBefore;
    DateTime? notAfter;

    for (final line in stdout.split('\n')) {
      if (line.startsWith('notBefore=')) {
        notBefore =
            _parseOpenSslDate(line.substring('notBefore='.length).trim());
      } else if (line.startsWith('notAfter=')) {
        notAfter = _parseOpenSslDate(line.substring('notAfter='.length).trim());
      }
    }

    if (notBefore == null || notAfter == null) {
      throw StateError('Could not parse cert validity dates from: $stdout');
    }

    return (notBefore, notAfter);
  }

  // Parses: "Jan  1 00:00:00 2024 GMT"
  static DateTime _parseOpenSslDate(String s) {
    const months = {
      'Jan': 1,
      'Feb': 2,
      'Mar': 3,
      'Apr': 4,
      'May': 5,
      'Jun': 6,
      'Jul': 7,
      'Aug': 8,
      'Sep': 9,
      'Oct': 10,
      'Nov': 11,
      'Dec': 12,
    };
    final parts = s.split(RegExp(r'\s+'));
    // Format: Month Day HH:MM:SS Year GMT
    final month = months[parts[0]] ?? 1;
    final day = int.parse(parts[1]);
    final timeParts = parts[2].split(':');
    final hour = int.parse(timeParts[0]);
    final minute = int.parse(timeParts[1]);
    final second = int.parse(timeParts[2]);
    final year = int.parse(parts[3]);
    return DateTime.utc(year, month, day, hour, minute, second);
  }
}
