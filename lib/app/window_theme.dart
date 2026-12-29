import 'dart:io';

import 'package:cullimingo/app/theme/tokens.dart';
import 'package:cullimingo/core/logging/app_logger.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:window_manager/window_manager.dart';

/// Match the first frame before MaterialApp can resolve the theme.
AppPalette windowPalette(ThemeMode mode) {
  final dark = switch (mode) {
    ThemeMode.dark => true,
    ThemeMode.light => false,
    ThemeMode.system =>
      WidgetsBinding.instance.platformDispatcher.platformBrightness ==
          Brightness.dark,
  };
  return dark ? AppPalette.dark : AppPalette.light;
}

/// Only change our window. GTK's brightness switch affects the entire process.
/// On macOS clear an explicit override when returning to system appearance.
Future<void> syncWindowTheme(ThemeMode mode) async {
  const channel = MethodChannel('cullimingo/appearance');
  final palette = windowPalette(mode);
  try {
    await Future.wait([
      // Resizing can expose the native background before Flutter repaints.
      windowManager.setBackgroundColor(palette.bgBase),
      if (Platform.isWindows || Platform.isMacOS)
        channel.invokeMethod<void>(
          'setTheme',
          Platform.isWindows ? palette.brightness.name : mode.name,
        ),
    ]);
  } on MissingPluginException {
    // Widget tests have no desktop runner.
  } on PlatformException catch (e) {
    appTalker.warning('Could not update the window theme: $e');
  }
}
