import 'dart:async';

import 'package:cullimingo/app/theme/tokens.dart';
import 'package:cullimingo/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:window_manager/window_manager.dart';

/// The toolbar and native macOS buttons share this height.
const double windowBarHeight = 52;
const double _buttonWidth = 46;
const double _resizeEdge = 5;

/// Dialogs and secondary pages have no toolbar of their own to drag.
class WindowRoutes extends NavigatorObserver {
  /// True when the main page is covered by another route.
  final covered = ValueNotifier<bool>(false);

  @override
  void didChangeTop(Route<dynamic> topRoute, Route<dynamic>? previousTopRoute) {
    // A route can be pushed while the Navigator itself is building.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (navigator == null) return;
      // A menu or dropdown leaves the underlying page's bar in place.
      if (topRoute is PageRoute || topRoute is DialogRoute) {
        covered.value = !topRoute.isFirst;
      }
    });
  }
}

/// Keeps window controls outside the Navigator and the scrolling toolbar.
/// A null platform leaves all window decoration to the system.
class WindowFrame extends StatefulWidget {
  /// Wrap the MaterialApp builder's Navigator.
  const WindowFrame({
    required this.platform,
    required this.routes,
    required this.child,
    super.key,
  });

  /// Desktop to integrate, fixed at startup.
  final TargetPlatform? platform;

  /// Observer attached to MaterialApp.
  final WindowRoutes routes;

  /// The application Navigator.
  final Widget child;

  @override
  State<WindowFrame> createState() => _WindowFrameState();
}

class _WindowFrameState extends State<WindowFrame> with WindowListener {
  static const _appearance = MethodChannel('cullimingo/appearance');
  bool _maximized = false;
  bool _fullScreen = false;
  bool _focused = true;

  @override
  void initState() {
    super.initState();
    if (widget.platform == null) return;
    if (widget.platform == TargetPlatform.macOS) {
      _appearance.setMethodCallHandler((call) async {
        if (call.method == 'willExitFullScreen' && mounted) {
          setState(() => _fullScreen = false);
        }
      });
    }
    windowManager.addListener(this);
    unawaited(_refresh());
  }

  @override
  void dispose() {
    if (widget.platform == TargetPlatform.macOS) {
      _appearance.setMethodCallHandler(null);
    }
    windowManager.removeListener(this);
    super.dispose();
  }

  Future<void> _refresh() async {
    final fullScreen = await windowManager.isFullScreen();
    final maximized = await windowManager.isMaximized();
    if (!mounted) return;
    setState(() {
      _fullScreen = fullScreen;
      _maximized = maximized;
    });
  }

  @override
  void onWindowMaximize() => setState(() => _maximized = true);

  @override
  void onWindowUnmaximize() => setState(() => _maximized = false);

  @override
  void onWindowRestore() => unawaited(_refresh());

  @override
  void onWindowFocus() => setState(() => _focused = true);

  @override
  void onWindowBlur() => setState(() => _focused = false);

  @override
  void onWindowEnterFullScreen() => setState(() => _fullScreen = true);

  @override
  void onWindowLeaveFullScreen() => unawaited(_refresh());

  @override
  Widget build(BuildContext context) {
    final platform = widget.platform;
    if (platform == null) return widget.child;
    final mac = platform == TargetPlatform.macOS;
    final resize = !mac && !_maximized && !_fullScreen;
    final media = MediaQuery.of(context);
    final top = _fullScreen ? 0.0 : windowBarHeight;
    return _FrameScope(
      platform: _fullScreen ? null : platform,
      maximized: _maximized,
      focused: _focused,
      child: DragToResizeArea(
        resizeEdgeSize: _resizeEdge,
        enableResizeEdges: !resize
            ? const []
            : platform == TargetPlatform.linux
            ? ResizeEdge.values
            : const [ResizeEdge.topLeft, ResizeEdge.top, ResizeEdge.topRight],
        child: Stack(
          fit: StackFit.expand,
          children: [
            // SafeArea keeps even the widest dialogs and the standard AppBars
            // of the log and licence pages below the native traffic lights.
            MediaQuery(
              data: media.copyWith(
                padding: media.padding.copyWith(top: top),
                viewPadding: media.viewPadding.copyWith(top: top),
              ),
              // Keep the grid and inspector thumbs clear of the resize edge.
              child: ScrollbarTheme(
                data: ScrollbarTheme.of(context).copyWith(
                  crossAxisMargin: resize && platform == TargetPlatform.linux
                      ? _resizeEdge + 1
                      : null,
                ),
                child: widget.child,
              ),
            ),
            if (!_fullScreen)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: windowBarHeight,
                child: ValueListenableBuilder(
                  valueListenable: widget.routes.covered,
                  builder: (context, covered, _) => covered
                      ? WindowBar(
                          child: IgnorePointer(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                context.l10n.appTitle,
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(
                                      color: context.palette.textSecondary,
                                    ),
                              ),
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ),
            if (!_fullScreen && !mac)
              // Tooltips need an Overlay. This one only hits the three
              // buttons and leaves the rest of the Navigator alone.
              Overlay(
                initialEntries: [
                  OverlayEntry(
                    builder: (_) => const Positioned(
                      top: 0,
                      right: 0,
                      height: windowBarHeight,
                      child: _WindowButtons(),
                    ),
                  ),
                ],
              ),
            if (resize && platform == TargetPlatform.linux)
              IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(color: context.palette.border),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FrameScope extends InheritedWidget {
  const _FrameScope({
    required this.platform,
    required this.maximized,
    required this.focused,
    required super.child,
  });

  final TargetPlatform? platform;
  final bool maximized;
  final bool focused;

  static _FrameScope? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_FrameScope>();

  @override
  bool updateShouldNotify(_FrameScope oldWidget) =>
      oldWidget.platform != platform ||
      oldWidget.maximized != maximized ||
      oldWidget.focused != focused;
}

/// A single toolbar row shared by the grid, loupe and comparison.
class WindowBar extends StatelessWidget {
  /// Places [child] between the window controls.
  const WindowBar({
    required this.child,
    this.heightWithoutControls = windowBarHeight,
    super.key,
  });

  /// A viewer can reclaim space in full screen or with a system title bar.
  final double heightWithoutControls;

  /// Limit even a long menu to the space below the window controls.
  static const menuInsets = EdgeInsets.fromLTRB(8, windowBarHeight, 8, 8);

  /// Toolbar contents. Non-interactive labels can use [IgnorePointer].
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final platform = _FrameScope.of(context)?.platform;
    final mac = platform == TargetPlatform.macOS;
    final buttons = platform != null && !mac;
    return Container(
      height: platform == null ? heightWithoutControls : windowBarHeight,
      decoration: BoxDecoration(
        color: context.palette.surface,
        border: Border(bottom: BorderSide(color: context.palette.border)),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (platform != null) const _DragSurface(),
          Padding(
            padding: EdgeInsets.only(
              left: mac ? 88 : AppSpacing.lg,
              right: buttons ? 3 * _buttonWidth + AppSpacing.sm : AppSpacing.lg,
            ),
            child: child,
          ),
          if (buttons)
            Positioned(
              top: 15,
              bottom: 15,
              right: 3 * _buttonWidth,
              child: VerticalDivider(width: 1, color: context.palette.border),
            ),
        ],
      ),
    );
  }
}

// Behind the controls, never an ancestor: double-tap recognition must not
// delay a toolbar click or compete with a slider or scroll gesture.
class _DragSurface extends StatelessWidget {
  const _DragSurface();

  @override
  Widget build(BuildContext context) {
    final platform = _FrameScope.of(context)!.platform;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onPanStart: (_) => unawaited(windowManager.startDragging()),
      onDoubleTap: () async {
        if (platform == TargetPlatform.macOS) {
          await const MethodChannel(
            'cullimingo/appearance',
          ).invokeMethod<void>('doubleClickTitleBar');
        } else if (await windowManager.isMaximized()) {
          await windowManager.unmaximize();
        } else {
          await windowManager.maximize();
        }
      },
      onSecondaryTapUp:
          platform == TargetPlatform.windows || platform == TargetPlatform.linux
          ? (_) => unawaited(windowManager.popUpWindowMenu())
          : null,
    );
  }
}

class _WindowButtons extends StatelessWidget {
  const _WindowButtons();

  @override
  Widget build(BuildContext context) {
    final frame = _FrameScope.of(context)!;
    final palette = context.palette;
    final l10n = context.l10n;
    Widget button(
      String label,
      IconData icon,
      VoidCallback action, {
      bool close = false,
    }) {
      return SizedBox(
        width: _buttonWidth,
        height: windowBarHeight,
        child: IconButton(
          tooltip: label,
          onPressed: action,
          icon: Icon(icon, size: 16),
          style: ButtonStyle(
            shape: const WidgetStatePropertyAll(RoundedRectangleBorder()),
            foregroundColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.hovered) ||
                  states.contains(WidgetState.pressed)) {
                return close ? Colors.white : palette.textPrimary;
              }
              return frame.focused
                  ? palette.textPrimary
                  : palette.textSecondary;
            }),
            overlayColor: WidgetStateProperty.resolveWith((states) {
              final pressed = states.contains(WidgetState.pressed);
              if (!pressed && !states.contains(WidgetState.hovered)) {
                return null;
              }
              if (close) return const Color(0xFFC42B1C);
              return palette.textPrimary.withValues(
                alpha: pressed ? 0.14 : 0.08,
              );
            }),
          ),
        ),
      );
    }

    return ExcludeFocus(
      child: Material(
        type: MaterialType.transparency,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            button(l10n.windowMinimize, Icons.remove, windowManager.minimize),
            if (frame.maximized)
              button(
                l10n.windowRestore,
                Icons.filter_none,
                windowManager.unmaximize,
              )
            else
              button(
                l10n.windowMaximize,
                Icons.crop_square,
                windowManager.maximize,
              ),
            // Keep the same cancellable quit path as Alt+F4, including #41.
            button(
              l10n.windowClose,
              Icons.close,
              windowManager.close,
              close: true,
            ),
          ],
        ),
      ),
    );
  }
}
