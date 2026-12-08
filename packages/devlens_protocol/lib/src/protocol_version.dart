class ProtocolVersion {
  const ProtocolVersion({
    required this.major,
    required this.minor,
    required this.patch,
  });

  factory ProtocolVersion.parse(String version) {
    final parts = version.split('.');
    if (parts.length != 3) {
      throw FormatException('Invalid protocol version: $version');
    }
    return ProtocolVersion(
      major: int.parse(parts[0]),
      minor: int.parse(parts[1]),
      patch: int.parse(parts[2]),
    );
  }

  factory ProtocolVersion.fromJson(Map<String, dynamic> json) {
    return ProtocolVersion.parse(json['protocolVersion'] as String);
  }

  final int major;
  final int minor;
  final int patch;

  static const ProtocolVersion current =
      ProtocolVersion(major: 1, minor: 0, patch: 0);
  static const String currentString = '1.0.0';

  bool isCompatibleWith(ProtocolVersion other) => major == other.major;

  @override
  String toString() => '$major.$minor.$patch';

  @override
  bool operator ==(Object other) =>
      other is ProtocolVersion &&
      major == other.major &&
      minor == other.minor &&
      patch == other.patch;

  @override
  int get hashCode => Object.hash(major, minor, patch);
}
