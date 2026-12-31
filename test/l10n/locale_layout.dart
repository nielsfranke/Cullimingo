// Lays out the main pages and dialogs in every interface language, at the
// smallest window the app allows, and fails on any overflow. French and
// German run longer than English, and the other widget tests only ever see
// English (in the blocky test font, which says nothing about real widths).
//
// Set CULLIMINGO_SHOTS=/some/folder to also save a PNG per screen, e.g. to
// proofread a translation in place.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cullimingo/app/theme/app_theme.dart';
import 'package:cullimingo/app/window_frame.dart';
import 'package:cullimingo/app/window_size.dart';
import 'package:cullimingo/core/cache/preview_cache.dart';
import 'package:cullimingo/core/db/database.dart';
import 'package:cullimingo/core/files/destination_check.dart';
import 'package:cullimingo/core/files/verified_copy.dart';
import 'package:cullimingo/core/raw/preview_extractor.dart';
import 'package:cullimingo/core/secrets/secret_store.dart';
import 'package:cullimingo/core/settings/app_settings.dart';
import 'package:cullimingo/core/settings/filmstrip_position.dart';
import 'package:cullimingo/core/settings/photo_background.dart';
import 'package:cullimingo/features/cull/presentation/cull_page.dart';
import 'package:cullimingo/features/cull/presentation/cull_providers.dart';
import 'package:cullimingo/features/cull/presentation/widgets/compare_view.dart';
import 'package:cullimingo/features/cull/presentation/widgets/delete_rejects_dialog.dart';
import 'package:cullimingo/features/cull/presentation/widgets/find_similar_dialog.dart';
import 'package:cullimingo/features/cull/presentation/widgets/keyboard_shortcuts_dialog.dart';
import 'package:cullimingo/features/cull/presentation/widgets/keyboard_shortcuts_editor.dart';
import 'package:cullimingo/features/cull/presentation/widgets/orphan_xmp_dialog.dart';
import 'package:cullimingo/features/cull/presentation/widgets/photo_cell.dart';
import 'package:cullimingo/features/delivery/domain/delivery_server.dart';
import 'package:cullimingo/features/delivery/presentation/delivery_server_dialog.dart';
import 'package:cullimingo/features/export/domain/export_plan.dart';
import 'package:cullimingo/features/export/presentation/export_dialog.dart';
import 'package:cullimingo/features/filter/presentation/filter_bar.dart';
import 'package:cullimingo/features/handoff/data/transfer_service.dart'
    show TransferMode;
import 'package:cullimingo/features/handoff/domain/external_editor.dart';
import 'package:cullimingo/features/handoff/presentation/contactsheet_dialog.dart';
import 'package:cullimingo/features/handoff/presentation/editor_command_dialog.dart';
import 'package:cullimingo/features/handoff/presentation/send_to_providers.dart';
import 'package:cullimingo/features/handoff/presentation/transfer_dialog.dart';
import 'package:cullimingo/features/ingest/data/ingest_service.dart';
import 'package:cullimingo/features/ingest/presentation/ingest_dialog.dart';
import 'package:cullimingo/features/library/data/folder_scanner.dart';
import 'package:cullimingo/features/metadata/data/metadata_repository.dart';
import 'package:cullimingo/features/metadata/domain/code_replacements.dart';
import 'package:cullimingo/features/metadata/domain/hot_codes.dart';
import 'package:cullimingo/features/metadata/domain/iptc_core.dart';
import 'package:cullimingo/features/metadata/domain/iptc_template.dart';
import 'package:cullimingo/features/metadata/presentation/code_table_dialog.dart';
import 'package:cullimingo/features/metadata/presentation/hot_codes_dialog.dart';
import 'package:cullimingo/features/metadata/presentation/iptc_editor_dialog.dart';
import 'package:cullimingo/features/metadata/presentation/iptc_template_dialog.dart';
import 'package:cullimingo/features/naming/data/rename_service.dart';
import 'package:cullimingo/features/naming/presentation/rename_dialog.dart';
import 'package:cullimingo/features/settings/presentation/settings_dialog.dart';
import 'package:cullimingo/l10n/l10n.dart';
import 'package:cullimingo/l10n/l10n_helpers.dart';
import 'package:cullimingo/shared/models/cull_marks.dart';
import 'package:cullimingo/shared/widgets/dialog_kit.dart';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
// Test-only transitive deps (via path_provider) for mocking the platform.
// ignore: depend_on_referenced_packages
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
// Test-only transitive dep (via path_provider) for the mock mixin.
// ignore: depend_on_referenced_packages
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:window_manager/window_manager.dart';

import '../support/temp_dir.dart';

class _FakePathProvider extends PathProviderPlatform
    with MockPlatformInterfaceMixin {
  _FakePathProvider(this.dir);
  final String dir;
  @override
  Future<String?> getApplicationSupportPath() async => dir;
}

class _NullExtractor implements PreviewExtractor {
  @override
  Future<Uint8List?> thumbnail(
    String path, {
    int longEdge = 512,
    CancelToken? cancel,
    JobPriority priority = JobPriority.visible,
  }) async => null;
}

class _NoopMetadata extends MetadataRepository {
  _NoopMetadata(super.db);

  @override
  Future<void> writeSidecarForPhoto(int photoId) async {}

  @override
  Future<void> writeSidecarsForPhotos(List<int> photoIds) async {}

  @override
  Future<void> applySidecarsForImport(int importId) async {}
}

/// Real glyph widths: the Roboto that ships with the Flutter SDK. Windows and
/// macOS draw their own system fonts, which run about as wide.
Future<bool> _loadRoboto() async {
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root == null) return false;
  final dir = p.join(root, 'bin', 'cache', 'artifacts', 'material_fonts');
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final name in files) {
      final bytes = File(p.join(dir, name)).readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }

  if (!File(p.join(dir, 'Roboto-Regular.ttf')).existsSync()) return false;
  await load('Roboto', [
    'Roboto-Regular.ttf',
    'Roboto-Medium.ttf',
    'Roboto-Bold.ttf',
  ]);
  await load('MaterialIcons', ['MaterialIcons-Regular.otf']);
  return true;
}

/// The app's theme with Roboto named in the styles that leave the family to
/// the platform, which in a test means the blocky test font.
ThemeData _testTheme(Brightness brightness) {
  final theme = brightness == Brightness.dark
      ? buildDarkTheme()
      : buildLightTheme();
  final dialog = theme.dialogTheme;
  final filled = theme.filledButtonTheme.style;
  final filledText = filled?.textStyle?.resolve(const {});
  return theme.copyWith(
    dialogTheme: dialog.copyWith(
      titleTextStyle: dialog.titleTextStyle?.copyWith(fontFamily: 'Roboto'),
      contentTextStyle: dialog.contentTextStyle?.copyWith(fontFamily: 'Roboto'),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: filled?.copyWith(
        textStyle: WidgetStatePropertyAll(
          filledText?.copyWith(fontFamily: 'Roboto'),
        ),
      ),
    ),
  );
}

final String? _shots = Platform.environment['CULLIMINGO_SHOTS'];

/// Registers the layout tests for one interface [locale]. Each language has
/// its own test file, so they run side by side.
void runLocaleLayoutTests(Locale locale) {
  for (final brightness in Brightness.values) {
    group(brightness.name, () => _layouts(locale, brightness));
  }
}

// Include portrait and landscape letterboxing in screenshots without camera
// files or native codecs. Keep a missing preview for checking placeholders.
Uint8List _sample(int width, int height, int grey) {
  final image = img.Image(width: width, height: height);
  img.fill(image, color: img.ColorRgb8(grey, grey, grey));
  return img.encodeJpg(image);
}

final Uint8List _portrait = _sample(100, 150, 20);
final Uint8List _landscape = _sample(150, 100, 240);

Uint8List? _preview(Ref ref, String path) {
  if (path.endsWith('003.ARW') || path.endsWith('.mov')) return null;
  return path.endsWith('.jpg') ? _landscape : _portrait;
}

void _layouts(Locale locale, Brightness brightness) {
  late Directory tempDir;
  late AppDatabase db;
  late ProviderContainer container;
  var hasFont = false;
  var desktop = TargetPlatform.linux;

  // Layout errors of the current test: the screen, what overflowed and where.
  final problems = <String>[];
  var screenName = '';

  setUpAll(() async {
    // One in-memory database per dialog, on purpose.
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    hasFont = await _loadRoboto();
  });

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('cm_locale_layout');
    File(p.join(tempDir.path, 'settings.json')).writeAsStringSync(
      jsonEncode({'lastDestination': '/exports/out'}),
    );
    PathProviderPlatform.instance = _FakePathProvider(tempDir.path);
    AppSettings.resetWriteQueueForTests();
  });
  tearDown(() => deleteTempDir(tempDir));

  final sources = [
    for (var i = 1; i <= 12; i++)
      ExportSource(
        path: '/shoot/DSC_00$i.ARW',
        capturedAt: DateTime(2026, 6, 1, 10, i),
        originalName: 'DSC_00$i.ARW',
      ),
  ];

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 400));
    }
  }

  Future<void> pumpHost(
    WidgetTester tester,
    Locale locale,
    Widget home, {
    Size size = kMinimumWindowSize,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        if (brightness == Brightness.light)
          themeModeSeedProvider.overrideWithValue(ThemeMode.light),
        thumbnailProvider.overrideWith(_preview),
        loupePreviewProvider.overrideWith(_preview),
        previewCacheProvider.overrideWithValue(
          PreviewCache(extractor: _NullExtractor()),
        ),
        metadataRepositoryProvider.overrideWithValue(_NoopMetadata(db)),
        secretStoreProvider.overrideWithValue(InMemorySecretStore()),
        sendToEditorsProvider.overrideWith(
          (_) async => const [
            ExternalEditor(
              label: 'Capture One',
              path: '/Applications/Capture One.app',
            ),
            ExternalEditor(
              label: 'Affinity Photo 2',
              path: '/Applications/Affinity Photo 2.app',
            ),
          ],
        ),
      ],
    );
    addTearDown(container.dispose);
    final routes = WindowRoutes();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: RepaintBoundary(
          key: const ValueKey('shot'),
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: _testTheme(brightness),
            locale: locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            navigatorObservers: [routes],
            builder: (_, child) => WindowFrame(
              platform: desktop,
              routes: routes,
              child: child!,
            ),
            home: Builder(
              builder: (context) => MediaQuery.removePadding(
                context: context,
                removeTop: true,
                child: home,
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Books layout errors from here on under [name], and photographs it.
  Future<void> check(WidgetTester tester, Locale locale, String name) async {
    final screen = desktop == TargetPlatform.linux
        ? name
        : '${desktop.name}-$name';
    screenName = screen;
    final shots = _shots;
    if (shots != null) {
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const ValueKey('shot')),
      );
      await tester.runAsync(() async {
        final image = await boundary.toImage();
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        final folder = brightness == Brightness.light
            ? p.join(shots, 'light')
            : shots;
        File(p.join(folder, '${locale.languageCode}_$screen.png'))
          ..createSync(recursive: true)
          ..writeAsBytesSync(png!.buffer.asUint8List());
      });
      // Text cut off with an ellipsis is no error, but worth a look.
      for (final object in tester.allRenderObjects) {
        if (object is RenderParagraph && object.didExceedMaxLines) {
          final text = object.text.toPlainText().replaceAll('\n', ' ');
          debugPrint('CUT ${locale.languageCode} $screen: $text');
        }
      }
    }
  }

  // Exercise all shades with the live shortcut, retaining the current view.
  Future<void> checkSurrounds(WidgetTester tester, String screen) async {
    await check(tester, locale, screen);
    if (_shots == null ||
        locale.languageCode != 'en' ||
        desktop != TargetPlatform.linux) {
      return;
    }
    // Standard is already black in the full-screen viewers.
    for (final shade in PhotoBackground.values.skip(screen == 'grid' ? 1 : 2)) {
      await tester.sendKeyEvent(LogicalKeyboardKey.keyN);
      await settle(tester);
      expect(container.read(photoBackgroundSettingProvider), shade);
      await check(tester, locale, '$screen-${shade.name}');
    }
    await tester.sendKeyEvent(LogicalKeyboardKey.keyN);
    await settle(tester);
    expect(
      container.read(photoBackgroundSettingProvider),
      PhotoBackground.standard,
    );
  }

  /// Opens a dialog the way the app does, and checks it.
  Future<void> checkDialog(
    WidgetTester tester,
    Locale locale,
    String screen,
    void Function(BuildContext context) open, {
    Future<void> Function()? then,
  }) async {
    await pumpHost(
      tester,
      locale,
      Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            key: const ValueKey('open'),
            onPressed: () => open(context),
            child: const SizedBox(),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('open')));
    await settle(tester);
    await check(tester, locale, screen);
    if (then != null) await then();
    // Unmount before the next dialog, so nothing carries over.
    await tester.pumpWidget(const SizedBox());
  }

  /// Taps through a dialog's left navigation, checking every section.
  Future<void> eachSection(
    WidgetTester tester,
    Locale locale,
    String screen,
  ) async {
    final count = find.byType(DialogNavItem).evaluate().length;
    expect(count, greaterThan(1));
    for (var i = 1; i < count; i++) {
      await tester.tap(find.byType(DialogNavItem).at(i));
      await settle(tester);
      await check(tester, locale, '$screen-$i');
    }
  }

  final lang = locale.languageCode;

  void layoutTest(String name, Future<void> Function(WidgetTester) body) {
    testWidgets('$lang: $name', (tester) async {
      if (!hasFont) {
        markTestSkipped('No Roboto in this Flutter SDK.');
        return;
      }
      // The drag-and-drop plugin asks for its engine; there is none here.
      const frameChannel = MethodChannel('window_manager');
      const dragChannel = MethodChannel('dev.irondash.engine_context');
      final messenger = tester.binding.defaultBinaryMessenger
        ..setMockMethodCallHandler(frameChannel, (call) async => false)
        ..setMockMethodCallHandler(
          dragChannel,
          (_) => Completer<Object?>().future,
        );
      addTearDown(
        () => messenger.setMockMethodCallHandler(dragChannel, null),
      );
      addTearDown(() => messenger.setMockMethodCallHandler(frameChannel, null));
      problems.clear();
      screenName = 'start';
      // Desktop sizes: phones pad every button to a bigger touch target.
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      final report = FlutterError.onError;
      FlutterError.onError = (details) {
        final message = details.exceptionAsString();
        if (!message.contains('overflowed')) return report?.call(details);
        final where = RegExp(r'lib/\S+:\d+').firstMatch('$details')?.group(0);
        problems.add('after $screenName: ${message.split('\n').first} $where');
      };
      try {
        await body(tester);
      } finally {
        FlutterError.onError = report;
        debugDefaultTargetPlatformOverride = null;
      }
      expect(problems, isEmpty);
    });
  }

  for (final platform in [
    TargetPlatform.linux,
    TargetPlatform.windows,
    TargetPlatform.macOS,
  ]) {
    layoutTest('${platform.name} cull page, menus, loupe and compare', (
      tester,
    ) async {
      desktop = platform;
      addTearDown(() => desktop = TargetPlatform.linux);
      await pumpHost(tester, locale, const CullPage());
      await settle(tester);
      await check(tester, locale, 'empty');
      final l10n = await AppLocalizations.delegate.load(locale);
      Future<void> checkViewerBar(String backTooltip, double height) async {
        final back = find.byTooltip(backTooltip).hitTestable();
        final bar = find.ancestor(of: back, matching: find.byType(WindowBar));
        final close = find.byTooltip(l10n.windowClose);
        expect(tester.getSize(bar).height, windowBarHeight);
        if (platform != TargetPlatform.macOS) {
          expect(close.hitTestable(), findsOneWidget);
        }
        windowManager.listeners.single.onWindowEnterFullScreen();
        await settle(tester);
        expect(close, findsNothing);
        expect(tester.getSize(bar).height, height);
        windowManager.listeners.single.onWindowLeaveFullScreen();
        await settle(tester);
        expect(tester.getSize(bar).height, windowBarHeight);
      }

      if (platform == TargetPlatform.macOS) {
        expect(tester.getTopLeft(find.text(l10n.topBarLibrary)).dx, 88);
        expect(find.byTooltip(l10n.windowClose), findsNothing);
      } else {
        expect(tester.getTopRight(find.byTooltip(l10n.windowClose)).dx, 960);
      }

      final importId = await db.createImport(sourcePath: '/shoot');
      await db.insertPhotos([
        for (var i = 1; i <= 12; i++)
          PhotosCompanion.insert(
            importId: Value(importId),
            path: i == 6
                ? '/shoot/DSC_006.mov'
                : '/shoot/DSC_00$i.${i.isEven ? 'jpg' : 'ARW'}',
            mtime: DateTime(2026, 6, 1, 10, i),
            capturedAt: Value(DateTime(2026, 6, 1, 10, i)),
            flag: Value(i < 5 ? PickFlag.pick : PickFlag.reject),
            rating: Value(i % 6),
            hasCrop: Value(i == 4),
            iptc: Value(IptcCore(caption: i == 4 ? 'First dance' : '')),
            xmpConflict: Value(i == 4),
            colorLabel: Value(i == 4 ? ColorLabel.yellow : ColorLabel.none),
            isRaw: Value(i.isOdd),
          ),
      ]);
      container
          .read(workspaceProvider.notifier)
          .openImport(importId: importId, sourcePath: '/shoot', label: 'shoot');
      await settle(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await settle(tester);
      expect(find.byType(PhotoCell), findsWidgets);
      await checkSurrounds(tester, 'grid');
      // All actions fit with two external editors. Also exercise each
      // intermediate width when a label reappears beside its icon.
      for (final width in [
        // Windows counts the side borders in the minimum window width.
        if (platform == TargetPlatform.windows) 944,
        960, 1100, 1204, 1242, 1280, 1324, 1392, 1440, 1492, 1702,
      ]) {
        tester.view.physicalSize = Size(width.toDouble(), 800);
        await tester.pumpAndSettle();
        final scroll = find
            .descendant(
              of: find.byType(WindowBar),
              matching: find.byType(Scrollable),
            )
            .first;
        final position = tester.state<ScrollableState>(scroll).position;
        expect(position.maxScrollExtent, 0, reason: 'toolbar at $width');
        if (width == 1280) {
          expect(
            find.text(l10n.topBarOpenFolder).hitTestable(),
            findsOneWidget,
          );
          // The colour dots fit without scrolling, clear of the edge fade.
          final purple = find.byTooltip(
            l10n.filterColorInactiveTooltip(
              ColorLabel.purple.localizedName(l10n),
            ),
          );
          expect(purple, findsOneWidget);
          expect(tester.getRect(purple).right, lessThan(width - 24));
          await check(tester, locale, 'grid-default');
        }
        if (width == 1440) await check(tester, locale, 'grid-wide');
      }
      tester.view.physicalSize = kMinimumWindowSize;
      await settle(tester);

      for (final (name, finder) in [
        ('menu-more', find.byTooltip(l10n.topBarMoreTooltip)),
        ('menu-rating', find.text('≥')),
        ('menu-metadata', find.text(l10n.filterMetadataMenu)),
        ('menu-grouping', find.text(l10n.filterGroupingMenu)),
        (
          'menu-sort',
          find.byTooltip('${l10n.sortByTooltip} ${l10n.sortCaptureTime}'),
        ),
        ('menu-send', find.byTooltip(l10n.sendToAnotherEditorTooltip)),
      ]) {
        // The filter bar scrolls, and builds only what is near its viewport.
        if (finder.evaluate().isEmpty) {
          await tester.dragUntilVisible(
            finder,
            find.byType(FilterBar),
            const Offset(-200, 0),
          );
        }
        await tester.ensureVisible(finder);
        await settle(tester);
        await tester.tap(finder);
        await settle(tester);
        if (name == 'menu-more' || name == 'menu-send') {
          final panel = find
              .ancestor(
                of: find.byType(MenuItemButton).first,
                matching: find.byType(Material),
              )
              .first;
          final rect = tester.getRect(panel);
          expect(rect.top, greaterThanOrEqualTo(windowBarHeight), reason: name);
          expect(
            rect.bottom,
            lessThanOrEqualTo(kMinimumWindowSize.height),
            reason: name,
          );
        }
        await check(tester, locale, name);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await settle(tester);
      }

      await tester.tap(
        find.byType(PhotoCell).first,
        buttons: kSecondaryMouseButton,
      );
      await settle(tester);
      await check(tester, locale, 'menu-context');
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settle(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.keyI);
      await settle(tester);
      await check(tester, locale, 'inspector');
      await tester.sendKeyEvent(LogicalKeyboardKey.keyI);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await settle(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
      await settle(tester);
      expect(find.byType(CompareView), findsOneWidget);
      await checkSurrounds(tester, 'compare');
      await checkViewerBar(l10n.compareCloseTooltip, 44);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settle(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await settle(tester);
      await checkSurrounds(tester, 'loupe');
      await checkViewerBar(l10n.loupeCloseTooltip, 32);

      // Check the controls on a white surround, including dimmed filmstrip
      // images and the histogram on the inspector's interface surface.
      container
          .read(photoBackgroundSettingProvider.notifier)
          .set(PhotoBackground.white);
      container.read(filmstripVisibleProvider.notifier).set(true);
      container
          .read(filmstripPositionSettingProvider.notifier)
          .set(
            platform == TargetPlatform.macOS
                ? FilmstripPosition.left
                : platform == TargetPlatform.windows
                ? FilmstripPosition.right
                : FilmstripPosition.bottom,
          );
      await tester.sendKeyEvent(LogicalKeyboardKey.keyI);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyH);
      await settle(tester);
      await check(tester, locale, 'loupe-inspector');

      // The keyword editor with a suggestion, then its question about
      // keywords that arrived while it was open.
      container.read(cullControllerProvider.notifier).lastKeywords = [
        'animals|dogs|chihuahua',
        'places|europe|germany',
      ];
      await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
      await settle(tester);
      expect(find.text(l10n.keywordsLastUsed), findsOneWidget);
      await check(tester, locale, 'keywords');
      final focused = container.read(cullControllerProvider).focusedId!;
      await tester.runAsync(
        () => db.setKeywords(focused, [
          for (var i = 0; i < 60; i++) 'keyword number $i',
        ]),
      );
      await settle(tester);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await settle(tester);
      expect(find.text(l10n.keywordsReplaceTitle), findsOneWidget);
      await check(tester, locale, 'keywords-question');

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 10));
    });
  }

  layoutTest('settings', (tester) async {
    await tester.runAsync(
      () async => (await AppSettings.load()).setSendToEditors([
        const ExternalEditor(
          label: 'darktable',
          path: 'darktable',
          args: ['--library', ':memory:'],
        ).toJson(),
        ExternalEditor(
          label: 'Affinity Photo 2 ' * 5,
          path: '/opt/Affinity Photo 2/${'photo' * 20}',
        ).toJson(),
      ]),
    );
    await checkDialog(
      tester,
      locale,
      'settings',
      (context) => unawaited(
        showSettingsDialog(
          context,
          secrets: InMemorySecretStore(),
          onClearCache: () async {},
          editorCommands: true,
        ),
      ),
      then: () async {
        final l10n = await AppLocalizations.delegate.load(locale);
        for (final (name, label) in [
          ('metadata', l10n.settingsTabMetadata),
          ('delivery', l10n.settingsTabDelivery),
          ('ai', l10n.settingsTabAi),
          ('about', l10n.settingsTabAbout),
        ]) {
          await tester.tap(find.text(label).first);
          await settle(tester);
          await check(tester, locale, 'settings-$name');
        }
      },
    );
  });

  layoutTest('shortcuts and confirmations', (tester) async {
    Future<void> dialog(String name, void Function(BuildContext) open) =>
        checkDialog(tester, locale, name, open);
    await dialog('shortcuts', showKeyboardShortcuts);
    await dialog('welcome', (c) => showKeyboardShortcuts(c, firstRun: true));
    await dialog('shortcut-editor', showShortcutEditor);
    await checkDialog(
      tester,
      locale,
      'editor-command',
      (c) => unawaited(showEditorCommandDialog(c, windows: true)),
      then: () async {
        await tester.enterText(
          find.byKey(const ValueKey('editor-command')),
          'edit.bat',
        );
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await settle(tester);
        await check(tester, locale, 'editor-command-error');
      },
    );
    await dialog(
      'find-similar',
      (c) => unawaited(
        showFindSimilarDialog(c),
      ),
    );
    await dialog(
      'delete-rejects',
      (c) => unawaited(showDeleteRejectsDialog(c, count: 12)),
    );
    await dialog(
      'trash-unavailable',
      (c) => unawaited(showTrashUnavailableDialog(c, count: 12)),
    );
    await dialog(
      'orphan-xmp',
      (c) => unawaited(
        showDialog<void>(
          context: c,
          builder: (_) => OrphanXmpDialog(
            root: '/shoot',
            recursive: true,
            scan: Future.value((
              paths: ['/shoot/IMG_0001_01.CR2.xmp'],
              unreadable: <ScanProblem>[],
            )),
          ),
        ),
      ),
    );
  });

  layoutTest('import', (tester) async {
    // Hold the last copy to exercise the partially filled Material track.
    final finishCopy = Completer<void>();
    await checkDialog(
      tester,
      locale,
      'import',
      (context) => unawaited(
        showDialog<String>(
          context: context,
          builder: (_) => IngestDialog(
            initialSource: '/fake/card',
            initialDestination: '/fake/dest',
            volumeSearchRoots: const ['/cm-no-root'],
            scan: (_) async => SourceScan(
              [
                for (var i = 1; i <= 3; i++)
                  IngestSource(
                    path: '/fake/card/DCIM/A00$i.ARW',
                    capturedAt: DateTime(2026, 9, i, 12),
                    sizeBytes: 10,
                  ),
              ],
              unreadable: const [
                ScanProblem(
                  '/fake/card/DCIM',
                  'stalled',
                  kind: ScanProblemKind.stalled,
                ),
              ],
            ),
            destinationChecker:
                ({
                  required roots,
                  required files,
                  rememberedMounts = const {},
                }) async => const DestinationCheck(),
            copier:
                ({
                  required source,
                  required destinations,
                  verify = true,
                  alwaysVerify = const {},
                }) async {
                  if (source.endsWith('A003.ARW')) await finishCopy.future;
                  return CopyResult(
                    source: source,
                    outcome: CopyOutcome.conflict,
                    issue: CopyIssue.differs,
                    issuePath: destinations.first,
                  );
                },
          ),
        ),
      ),
      then: () async {
        expect(
          tester.getTopLeft(find.byType(IngestDialog)).dy,
          greaterThanOrEqualTo(windowBarHeight),
        );
        await tester.ensureVisible(find.byType(DialogDisclosure).first);
        await settle(tester);
        await tester.tap(find.byType(DialogDisclosure).first);
        await settle(tester);
        await check(tester, locale, 'import-naming');
        await tester.tap(find.byType(FilledButton).last);
        await settle(tester);
        expect(find.byType(LinearProgressIndicator), findsOneWidget);
        await check(tester, locale, 'import-progress');
        finishCopy.complete();
        await settle(tester);
        await check(tester, locale, 'import-summary');
      },
    );
  });

  layoutTest('export, rename, transfer and delivery', (tester) async {
    Future<void> dialog(
      String name,
      void Function(BuildContext) open, {
      Future<void> Function()? then,
    }) => checkDialog(tester, locale, name, open, then: then);
    await dialog(
      'export',
      (c) => unawaited(showExportDialog(c, sources: sources)),
      then: () async {
        await tester.tap(find.byType(DialogDisclosure).first);
        await settle(tester);
        await check(tester, locale, 'export-naming');
      },
    );
    await dialog(
      'rename',
      (c) => unawaited(
        showRenameDialog(
          c,
          sources: [
            for (var i = 1; i <= 6; i++)
              RenameSource(
                id: i,
                path: '/s/a$i.JPG',
                capturedAt: DateTime(2026, 6, 1, 10),
              ),
          ],
        ),
      ),
    );
    for (final mode in TransferMode.values) {
      await dialog(
        'transfer-${mode.name}',
        (c) => unawaited(
          showTransferDialog(c, sources: ['/s/a.JPG'], mode: mode),
        ),
      );
    }
    for (final protocol in DeliveryProtocol.values) {
      await dialog(
        'delivery-${protocol.name}',
        (c) => unawaited(
          showDeliveryServerDialog(
            c,
            initial: DeliveryServer(
              id: 'a',
              name: 'Agency',
              protocol: protocol,
              host: 'ftp.example.com',
              port: protocol.defaultPort,
              username: '',
            ),
          ),
        ),
      );
    }
  });

  layoutTest('ContactSheet', (tester) async {
    for (final pull in [false, true]) {
      await checkDialog(
        tester,
        locale,
        pull ? 'contactsheet-pull' : 'contactsheet-send',
        (c) => unawaited(
          showContactSheetDialog(
            c,
            sources: sources,
            initialPullMode: pull,
            nothingSelected: true,
          ),
        ),
        then: pull
            ? null
            : () async {
                final l10n = await AppLocalizations.delegate.load(locale);
                await tester.ensureVisible(find.text(l10n.csNewShoot));
                await tester.tap(find.text(l10n.csNewShoot));
                await settle(tester);
                await check(tester, locale, 'contactsheet-shoot');
              },
      );
    }
  });

  layoutTest('metadata editors', (tester) async {
    await checkDialog(
      tester,
      locale,
      'metadata-time',
      (context) => unawaited(
        showTimePicker(
          context: context,
          initialTime: const TimeOfDay(hour: 10, minute: 30),
        ),
      ),
    );
    Future<void> dialog(String name, Widget child, {bool sections = false}) =>
        checkDialog(
          tester,
          locale,
          name,
          (c) => unawaited(
            showDialog<void>(context: c, builder: (_) => child),
          ),
          then: sections ? () => eachSection(tester, locale, name) : null,
        );
    await dialog(
      'metadata-batch',
      IptcEditorDialog(
        targets: const [
          IptcCore(caption: 'A'),
          IptcCore(caption: 'B'),
        ],
        count: 2,
        onSaveTemplate: (_, _) async {},
        pickTemplatePath: () async => null,
      ),
      sections: true,
    );
    await dialog(
      'metadata-serial',
      IptcEditorDialog(
        targets: const [IptcCore()],
        count: 1,
        onSaveTemplate: (_, _) async {},
        pickTemplatePath: () async => null,
        serial: SerialCaptioning(
          iptcs: const [IptcCore(), IptcCore(), IptcCore()],
          filenames: const ['DSC_0001.ARW', 'DSC_0002.ARW', 'DSC_0003.ARW'],
          initialIndex: 1,
          onApply: (_, _, _) async => const IptcCore(),
          hasGps: const [true, true, true],
          onGeocode: (_) async => null,
        ),
      ),
      sections: true,
    );
    await dialog(
      'template',
      const IptcTemplateDialog(initial: IptcTemplate()),
      sections: true,
    );
    await dialog(
      'hot-codes',
      const HotCodesDialog(
        initial: HotCodes(
          codes: {
            'arena': {IptcField.city: 'Bern', IptcField.creatorPhone: '0'},
          },
        ),
      ),
    );
    await dialog(
      'code-table',
      const CodeTableDialog(
        initial: CodeReplacements(
          codes: {
            'ff': ['First', 'Second'],
          },
        ),
      ),
    );
  });
}
