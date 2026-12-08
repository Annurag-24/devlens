enum EventModule {
  network,
  logs,
  database,
  performance,
  device,
  session,
  system,
  custom;

  static EventModule fromString(String value) {
    return EventModule.values.firstWhere(
      (m) => m.name == value,
      orElse: () => throw ArgumentError('Unknown event module: $value'),
    );
  }
}
