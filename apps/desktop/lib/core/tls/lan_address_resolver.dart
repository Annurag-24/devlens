import 'dart:io';

class LanAddressResolver {
  static Future<List<String>> getLocalIpAddresses() async {
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
      );
      return interfaces
          .expand((iface) => iface.addresses)
          .where((addr) => !addr.isLoopback && !addr.isLinkLocal)
          .map((addr) => addr.address)
          .toList();
    } catch (_) {
      return [];
    }
  }
}
