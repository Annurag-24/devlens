import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../tls/certificate_manager.dart';

final certificateManagerProvider =
    FutureProvider<CertificateManager>((ref) async {
  final appSupport = await getApplicationSupportDirectory();
  final tlsDir = '${appSupport.path}/devlens/tls';
  return CertificateManager(tlsDirectory: tlsDir);
});

final serverCertificateProvider =
    FutureProvider<ServerCertificate?>((ref) async {
  final managerAsync = await ref.watch(certificateManagerProvider.future);
  try {
    return await managerAsync.getOrCreate();
  } catch (_) {
    return null;
  }
});

final certificateStatusProvider =
    FutureProvider<CertificateStatus>((ref) async {
  final managerAsync = await ref.watch(certificateManagerProvider.future);
  return managerAsync.getStatus();
});
