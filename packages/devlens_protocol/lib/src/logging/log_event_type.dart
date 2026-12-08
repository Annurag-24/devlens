enum LogEventType { logEmitted }

extension LogEventTypeJson on LogEventType {
  String toJson() => name;

  static LogEventType fromJson(String value) {
    return LogEventType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => LogEventType.logEmitted,
    );
  }
}
