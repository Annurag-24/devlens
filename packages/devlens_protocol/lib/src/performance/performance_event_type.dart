enum PerformanceEventType {
  frameBatch,
  memorySample,
  startupTiming;

  String toJson() => name;

  static PerformanceEventType fromString(String value) {
    return PerformanceEventType.values.firstWhere(
      (e) => e.name == value,
      orElse: () =>
          throw ArgumentError('Unknown performance event type: $value'),
    );
  }
}
