import 'dart:async';

import 'package:cullimingo/app/window_frame.dart';
import 'package:cullimingo/app/window_size.dart';
import 'package:cullimingo/features/cull/presentation/widgets/cull_top_bar.dart';
import 'package:cullimingo/features/cull/presentation/widgets/grid_zoom_slider.dart';
import 'package:cullimingo/features/settings/presentation/diagnostics.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:window_manager/window_manager.dart';

void main() {
  const channel = MethodChannel('window_manager');
  final calls = <MethodCall>[];
  var maximized = false;
  var fullScreen = false;
  var zoomChanges = 0;
  var inspectorToggles = 0;

  Future<void> pumpFrame(WidgetTester tester, TargetPlatform? platform) async {
    tester.view.physicalSize = kMinimumWindowSize;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    calls.clear();
    zoomChanges = 0;
    inspectorToggles = 0;
    maximized = fullScreen = false;
    final messenger = tester.binding.defaultBinaryMessenger
      ..setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return switch (call.method) {
          'isFullScreen' => fullScreen,
          'isMaximized' => maximized,
          _ => true,
        };
      });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final routes = WindowRoutes();
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          navigatorObservers: [routes],
          builder: (_, child) => WindowFrame(
            platform: platform,
            routes: routes,
            child: child!,
          ),
          home: Builder(
            builder: (context) => MediaQuery.removePadding(
              context: context,
              removeTop: true,
              child: Scaffold(
                body: Focus(
                  autofocus: true,
                  child: CullTopBar(
                    count: 12345,
                    onOpenFolder: () async {},
                    onIngest: () async {},
                    includeSubfolders: false,
                    onIncludeSubfolders: (_) {},
                    onSettings: () async {},
                    onShortcuts: () {},
                    inspectorOpen: false,
                    onToggleInspector: () => inspectorToggles++,
                    cellWidth: 180,
                    onCellWidth: (_) => zoomChanges++,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    calls.clear();
  }

  Iterable<String> methods() => calls.map((call) => call.method);
  for (final platform in [TargetPlatform.linux, TargetPlatform.windows]) {
    testWidgets('$platform buttons keep focus and close normally', (
      tester,
    ) async {
      await pumpFrame(tester, platform);
      final focus = FocusManager.instance.primaryFocus;
      await tester.tap(find.byTooltip('Minimize'));
      await tester.tap(find.byTooltip('Maximize'));
      maximized = true;
      windowManager.listeners.single.onWindowMaximize();
      await tester.pumpAndSettle();
      expect(FocusManager.instance.primaryFocus, same(focus));
      // The top right pixel belongs to Close when maximized.
      await tester.tapAt(const Offset(959, 1));
      await tester.tap(find.byTooltip('Restore'));
      expect(methods(), ['minimize', 'maximize', 'close', 'unmaximize']);
    });

    testWidgets('$platform slider, drag, double-click and resize', (
      tester,
    ) async {
      await pumpFrame(tester, platform);
      await tester.drag(find.byType(GridZoomSlider), const Offset(30, 0));
      await tester.pumpAndSettle();
      expect(zoomChanges, greaterThan(0));
      expect(methods(), isNot(contains('startDragging')));

      const gap = Offset(130, 26);
      await tester.dragFrom(gap, const Offset(80, 0));
      await tester.pumpAndSettle();
      expect(methods(), contains('startDragging'));
      await tester.tapAt(gap);
      await tester.pump(const Duration(milliseconds: 80));
      await tester.tapAt(gap);
      await tester.pumpAndSettle();
      expect(methods(), contains('maximize'));
      maximized = true;
      await tester.tapAt(gap);
      await tester.pump(const Duration(milliseconds: 80));
      await tester.tapAt(gap);
      await tester.pumpAndSettle();
      expect(methods(), contains('unmaximize'));
      maximized = false;
      await tester.dragFrom(const Offset(350, 2), const Offset(0, 40));
      await tester.pumpAndSettle();
      expect(methods(), contains('startResizing'));

      await tester.tapAt(gap, buttons: kSecondaryMouseButton);
      expect(methods(), contains('popUpWindowMenu'));
    });
  }

  testWidgets('full screen removes controls and resize edges', (tester) async {
    await pumpFrame(tester, TargetPlatform.linux);
    final page = tester.element(find.byType(CullTopBar));
    expect(ScrollbarTheme.of(page).crossAxisMargin, greaterThan(5));
    fullScreen = true;
    windowManager.listeners.single.onWindowEnterFullScreen();
    await tester.pumpAndSettle();
    expect(find.byTooltip('Close window'), findsNothing);
    expect(ScrollbarTheme.of(page).crossAxisMargin, isNull);
    await tester.dragFrom(const Offset(350, 2), const Offset(0, 40));
    expect(methods(), isNot(contains('startResizing')));
    fullScreen = false;
    windowManager.listeners.single.onWindowLeaveFullScreen();
    await tester.pumpAndSettle();
    expect(find.byTooltip('Close window'), findsOneWidget);
    expect(tester.element(find.byType(CullTopBar)), same(page));
  });

  testWidgets('macOS reserves the traffic lights only while windowed', (
    tester,
  ) async {
    await pumpFrame(tester, TargetPlatform.macOS);
    const appearance = MethodChannel('cullimingo/appearance');
    final messenger = tester.binding.defaultBinaryMessenger
      ..setMockMethodCallHandler(appearance, (call) async {
        calls.add(call);
        return null;
      });
    addTearDown(() => messenger.setMockMethodCallHandler(appearance, null));
    final row = find
        .descendant(of: find.byType(WindowBar), matching: find.byType(Row))
        .first;
    final before = tester.getTopLeft(row);
    expect(before.dx, greaterThanOrEqualTo(88));
    expect(find.byTooltip('Close window'), findsNothing);
    final info = find.byIcon(Icons.info_outline);
    await tester.tap(info);
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tap(info);
    await tester.pumpAndSettle();
    expect(inspectorToggles, 2);
    expect(methods(), isNot(contains('doubleClickTitleBar')));

    const gap = Offset(202, 26);
    await tester.tapAt(gap);
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tapAt(gap);
    await tester.pumpAndSettle();
    expect(methods(), contains('doubleClickTitleBar'));
    windowManager.listeners.single.onWindowEnterFullScreen();
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(row).dx, lessThan(before.dx));
    await messenger.handlePlatformMessage(
      appearance.name,
      appearance.codec.encodeMethodCall(const MethodCall('willExitFullScreen')),
      null,
    );
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(row), before);
  });

  testWidgets('system frame leaves the toolbar alone', (tester) async {
    await pumpFrame(tester, null);
    expect(find.byTooltip('Close window'), findsNothing);
    expect(find.byType(DragToResizeArea), findsNothing);
    final row = find
        .descendant(of: find.byType(WindowBar), matching: find.byType(Row))
        .first;
    expect(tester.getTopLeft(row).dx, 16);
    await tester.dragFrom(const Offset(130, 26), const Offset(40, 0));
    expect(calls, isEmpty);
  });

  testWidgets('dialogs and secondary pages keep the top strip clear', (
    tester,
  ) async {
    await pumpFrame(tester, TargetPlatform.windows);
    final context = tester.element(find.byType(CullTopBar));
    unawaited(
      showDialog<void>(
        context: context,
        builder: (_) => const Dialog(child: SizedBox.expand()),
      ),
    );
    await tester.pumpAndSettle();
    final title = find.text('Cullimingo');
    expect(title, findsOneWidget);
    expect(tester.getTopLeft(title).dy, lessThan(windowBarHeight));
    final box = find.descendant(
      of: find.byType(Dialog),
      matching: find.byType(Material),
    );
    expect(
      tester.getTopLeft(box.first).dy,
      greaterThanOrEqualTo(windowBarHeight),
    );
    await tester.tap(find.byTooltip('Minimize'));
    expect(methods(), contains('minimize'));
    Navigator.pop(context);
    await tester.pumpAndSettle();
    showLogViewer(context);
    await tester.pumpAndSettle();
    expect(title, findsOneWidget);
    expect(
      tester.getTopLeft(find.byType(BackButton)).dy,
      greaterThanOrEqualTo(windowBarHeight),
    );
    await tester.dragFrom(const Offset(150, 26), const Offset(50, 0));
    expect(methods(), contains('startDragging'));
    await tester.pageBack();
    await tester.pumpAndSettle();
    showLicensePage(context: context);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(
      tester.getTopLeft(find.byType(BackButton).first).dy,
      greaterThanOrEqualTo(windowBarHeight),
    );
  });
}
