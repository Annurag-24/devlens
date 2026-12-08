class DevLensException implements Exception {
  const DevLensException(this.message);
  final String message;
  @override
  String toString() => 'DevLensException: $message';
}

class DevLensConfigException extends DevLensException {
  const DevLensConfigException(super.message);
  @override
  String toString() => 'DevLensConfigException: $message';
}

class DevLensConnectionException extends DevLensException {
  const DevLensConnectionException(super.message);
  @override
  String toString() => 'DevLensConnectionException: $message';
}
