enum CustomEventType {
  track,
  breadcrumb;

  String toJson() => name;

  static CustomEventType fromJson(String value) {
    return CustomEventType.values.firstWhere(
      (t) => t.name == value,
      orElse: () => throw ArgumentError('Unknown CustomEventType: $value'),
    );
  }
}
