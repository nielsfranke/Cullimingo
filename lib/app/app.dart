import 'dart:async';
import 'dart:ui' show AppExitResponse;

import 'package:cullimingo/app/theme/app_theme.dart';
import 'package:cullimingo/app/window_frame.dart';
import 'package:cullimingo/app/window_theme.dart';
import 'package:cullimingo/core/logging/app_logger.dart';
import 'package:cullimingo/core/settings/app_language.dart';
import 'package:cullimingo/core/settings/app_settings.dart';
import 'package:cullimingo/features/cull/presentation/cull_page.dart';
import 'package:cullimingo/features/cull/presentation/cull_providers.dart';
import 'package:cullimingo/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Root widget for Cullimingo. A single-window desktop app, so no router yet
/// (see `BUILD_PLAN.md` §2 — go_router only when real multi-screen nav lands).
class CullimingoApp extends ConsumerStatefulWidget {
  /// Creates the root application widget.
  const CullimingoApp({this.windowPlatform, this.flushWindowBounds, super.key});

  /// The desktop sharing the toolbar, or null for the system title bar.
  final TargetPlatform? windowPlatform;

  /// Completes any pending change before the settings queue is drained.
  final Future<void> Function()? flushWindowBounds;

  @override
  ConsumerState<CullimingoApp> createState() => _CullimingoAppState();
}

class _CullimingoAppState extends ConsumerState<CullimingoApp>
    with WidgetsBindingObserver {
  final _routes = WindowRoutes();
  final ThemeData _light = buildLightTheme();
  final ThemeData _dark = buildDarkTheme();
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Drain-on-quit guard: hold the exit until pending XMP-sidecar writes
    // flush, so a ⌘Q right after a batch of marks can't quit before disk.
    _lifecycle = AppLifecycleListener(onExitRequested: _onExitRequested);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _lifecycle.dispose();
    _routes.covered.dispose();
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() {
    if (ref.read(themeModeSettingProvider) == ThemeMode.system) {
      unawaited(syncWindowTheme(ThemeMode.system));
    }
  }

  // One shutdown, however often the close button is pressed meanwhile.
  Future<AppExitResponse>? _exit;

  Future<AppExitResponse> _onExitRequested() => _exit ??= _shutDown();

  Future<AppExitResponse> _shutDown() async {
    final bounds = widget.flushWindowBounds?.call();
    await _finishMarks();
    await bounds?.timeout(const Duration(seconds: 1), onTimeout: () {});
    await AppSettings.flushWrites().timeout(
      const Duration(seconds: 2),
      onTimeout: () {},
    );
    // Then close the database. Left open, the engine tears its background
    // isolate down with prepared statements still alive, and their finalizers
    // crashed in sqlite3_finalize while the app was quitting (GitHub #41).
    try {
      await ref
          .read(appDatabaseProvider)
          .close()
          .timeout(const Duration(seconds: 3));
    } on Object catch (e) {
      appTalker.warning('Closing the database on exit failed: $e');
    }
    await flushFileLogging();
    return AppExitResponse.exit;
  }

  /// Waits until marks made just before quitting are in their sidecars.
  ///
  /// The in-flight count only rises once a mark has gone through the database
  /// (write, then read back), so right after a keypress it still says 0. An
  /// empty query queues behind those steps; a few rounds let the mark reach the
  /// point where it is counted.
  Future<void> _finishMarks() async {
    final db = ref.read(appDatabaseProvider);
    final sync = ref.read(sidecarSyncProvider.notifier);
    try {
      for (var round = 0; round < 5; round++) {
        await db
            .customSelect('SELECT 1')
            .get()
            .timeout(const Duration(seconds: 5));
        await sync.drain();
      }
    } on Object catch (e) {
      appTalker.warning('Waiting for pending marks on exit failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final tooltips = ref.watch(tooltipsEnabledProvider);
    final language = ref.watch(appLanguageSettingProvider);
    ref.listen(
      themeModeSettingProvider,
      (_, mode) => unawaited(syncWindowTheme(mode)),
    );
    return MaterialApp(
      onGenerateTitle: (context) => context.l10n.appTitle,
      debugShowCheckedModeBanner: false,
      theme: _light,
      darkTheme: _dark,
      themeMode: ref.watch(themeModeSettingProvider),
      themeAnimationStyle: AnimationStyle.noAnimation,
      locale: language.locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      localeListResolutionCallback: resolveAppLocale,
      navigatorObservers: [_routes],
      // Wrap above the Navigator so the toggle reaches dialog/overlay routes.
      builder: (context, child) => TooltipVisibility(
        visible: tooltips,
        child: WindowFrame(
          platform: widget.windowPlatform,
          routes: _routes,
          child: MenuBarLanguage(child: child ?? const SizedBox.shrink()),
        ),
      ),
      // The main page supplies its own toolbar inside the safe area.
      home: Builder(
        builder: (context) => MediaQuery.removePadding(
          context: context,
          removeTop: true,
          child: const CullPage(),
        ),
      ),
    );
  }
}
