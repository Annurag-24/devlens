import 'package:devlens_flutter/devlens_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';

import 'app.dart';

void main() {
  Logger.root.level = Level.ALL;
  Logger.root.onRecord.listen((r) {
    // ignore: avoid_print
    print('[${r.loggerName}] ${r.level.name}: ${r.message}${r.error != null ? ' — ${r.error}' : ''}');
  });
  if (DevLens.isInitialized) DevLens.dispose();
  runApp(const ProviderScope(child: DemoApp()));
}
