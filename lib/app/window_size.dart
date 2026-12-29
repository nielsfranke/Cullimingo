import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:cullimingo/core/logging/app_logger.dart';
import 'package:cullimingo/core/settings/app_settings.dart';
import 'package:window_manager/window_manager.dart';

/// The window size Cullimingo opens with before the user has sized it.
const Size kDefaultWindowSize = Size(1280, 800);

/// The smallest window the layout supports.
const Size kMinimumWindowSize = Size(960, 640);

/// Room left around a first-run window for the taskbar / Dock / menu bar and
/// the window's own title bar, in logical pixels.
const double _horizontalMargin = 32;
const double _verticalMargin = 112;

/// The first-run window size for a primary display of [display] logical
/// pixels: [kDefaultWindowSize], shrunk to fit with its title bar on screen
/// (a 1280×800 laptop at 200 % opened the window with its title bar above
/// the top edge), but never below [kMinimumWindowSize]. [display] null
/// (unknown) keeps the default. Pure, for tests.
Size firstRunWindowSize(Size? display) {
  if (display == null || display.isEmpty) return kDefaultWindowSize;
  return Size(
    math.max(
      kMinimumWindowSize.width,
      math.min(kDefaultWindowSize.width, display.width - _horizontalMargin),
    ),
    math.max(
      kMinimumWindowSize.height,
      math.min(kDefaultWindowSize.height, display.height - _verticalMargin),
    ),
  );
}

/// Remembers the window's normal position and size across launches.
class WindowBoundsPersister extends WindowListener {
  /// Attaches to the process-wide settings snapshot used at startup.
  WindowBoundsPersister(this._settings);

  final AppSettings _settings;
  Timer? _debounce;
  Future<void> _pending = Future<void>.value();

  @override
  void onWindowResize() => _schedule();

  @override
  void onWindowMove() => _schedule();

  @override
  void onWindowMaximize() => _schedule();

  @override
  void onWindowUnmaximize() => _schedule();

  @override
  void onWindowLeaveFullScreen() => _schedule();

  @override
  void onWindowMoved() => _schedule();

  void _schedule() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), flush);
  }

  /// Finish even the last resize or maximize just before the user quits.
  Future<void> flush() {
    if (_debounce != null) {
      _debounce!.cancel();
      _debounce = null;
      _pending = _pending.then((_) => _save());
    }
    return _pending;
  }

  // Query after the transition. AppKit also emits "maximize" before
  // zooming back to normal. A full-screen Space has its own geometry.
  Future<void> _save() async {
    try {
      if (await windowManager.isFullScreen() ||
          await windowManager.isMinimized()) {
        return;
      }
      if (await windowManager.isMaximized()) {
        if (!_settings.windowMaximized) {
          await _settings.setWindowMaximized(true);
        }
        return;
      }
      final bounds = await windowManager.getBounds();
      if (bounds.isEmpty) return;
      await _settings.setWindowBounds(
        width: bounds.width,
        height: bounds.height,
        x: bounds.left,
        y: bounds.top,
      );
    } on Object catch (e) {
      // A closing window may no longer answer platform calls.
      appTalker.warning('Saving window bounds failed: $e');
    }
  }
}
