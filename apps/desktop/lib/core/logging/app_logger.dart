import 'package:logging/logging.dart';

abstract final class AppLogger {
  static void init() {
    Logger.root.level = Level.ALL;
    Logger.root.onRecord.listen((record) {
      // ignore: avoid_print
      print(
          '[${record.level.name}] ${record.time} ${record.loggerName}: ${record.message}');
      if (record.error != null) {
        // ignore: avoid_print
        print(record.error);
      }
    });
  }

  static Logger get(String name) => Logger(name);
}
