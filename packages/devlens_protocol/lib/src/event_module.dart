enum EventModule {
  network,
  logs,
  database,
  performance,
  device,
  session,
  system;

  static EventModule fromString(String value) {
    return EventModule.values.firstWhere(
      (m) => m.name == value,
      orElse: () => throw ArgumentError('Unknown event module: $value'),
    );
  }
}
