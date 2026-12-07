import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app.dart';
import 'core/logging/app_logger.dart';

void main() {
  AppLogger.init();
  runApp(const ProviderScope(child: DevLensApp()));
}
