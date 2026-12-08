enum DevLensLogLevel { verbose, debug, info, warning, error, fatal }

extension DevLensLogLevelJson on DevLensLogLevel {
  String toJson() => name;

  static DevLensLogLevel fromJson(String value) {
    return DevLensLogLevel.values.firstWhere(
      (e) => e.name == value,
      orElse: () => DevLensLogLevel.info,
    );
  }
}
