import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cullimingo/app/window_size.dart';
import 'package:cullimingo/core/files/directory_picker.dart';
import 'package:cullimingo/core/settings/app_settings.dart';
import 'package:cullimingo/core/settings/photo_background.dart';
import 'package:cullimingo/features/cull/presentation/cull_providers.dart';
import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
// Test-only transitive deps (via path_provider) for mocking the platform.
// ignore: depend_on_referenced_packages
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
// Test-only transitive dep (via path_provider) for the mock mixin.
// ignore: depend_on_referenced_packages
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class _FakePathProvider extends PathProviderPlatform
    with MockPlatformInterfaceMixin {
  _FakePathProvider(this.dir);
  final String dir;
  @override
  Future<String?> getApplicationSupportPath() async => dir;
}

class _DelayedPaths extends _FakePathProvider {
  _DelayedPaths(super.dir);

  final requests = <Completer<String?>>[];

  @override
  Future<String?> getApplicationSupportPath() {
    final request = Completer<String?>();
    requests.add(request);
    return request.future;
  }
}

void main() {
  late Directory tempDir;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('cm_settings');
    PathProviderPlatform.instance = _FakePathProvider(tempDir.path);
  });
  tearDown(() => tempDir.deleteSync(recursive: true));

  test('quitting before debounce preserves the last normal bounds', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    const channel = MethodChannel('window_manager');
    var state = 'normal';
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          ..setMockMethodCallHandler(channel, (call) async {
            if (call.method == 'getBounds') {
              expect(state, 'normal');
              return {'x': -80.0, 'y': 20.0, 'width': 1200.0, 'height': 730.0};
            }
            return call.method == state;
          });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final settings = await AppSettings.load();
    expect(settings.systemTitleBar, isFalse);
    final listener = WindowBoundsPersister(settings)
      ..onWindowMove()
      ..onWindowResize();
    await listener.flush();
    for (final mode in ['isMaximized', 'isFullScreen', 'isMinimized']) {
      state = mode;
      listener.onWindowMaximize();
      await listener.flush();
      final saved = await AppSettings.load();
      expect(saved.windowMaximized, isTrue);
      expect(saved.windowSize, (width: 1200.0, height: 730.0));
      expect(saved.windowPosition, (x: -80.0, y: 20.0));
    }
    state = 'normal';
    listener.onWindowUnmaximize();
    await listener.flush();
    expect((await AppSettings.load()).windowMaximized, isFalse);
  });

  test('theme and photo surround survive restart independently', () async {
    final settings = await AppSettings.load();
    expect(settings.themeMode, ThemeMode.dark);
    expect(settings.photoBackground, PhotoBackground.standard);
    await settings.setThemeMode(ThemeMode.system);
    for (final shade in PhotoBackground.values) {
      await settings.setPhotoBackground(shade);
      final restored = await AppSettings.load();
      expect(restored.themeMode, ThemeMode.system);
      expect(restored.photoBackground, shade);
    }
    await settings.setThemeMode(ThemeMode.light);
    expect((await AppSettings.load()).photoBackground, PhotoBackground.white);
  });

  test('rapid shade changes persist only the last choice', () async {
    final paths = _DelayedPaths(tempDir.path);
    PathProviderPlatform.instance = paths;
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(photoBackgroundSettingProvider.notifier)
      ..set(PhotoBackground.black)
      ..set(PhotoBackground.darkGrey)
      ..set(PhotoBackground.middleGrey);
    expect(paths.requests, hasLength(3));
    // Simulate a slow first lookup finishing after the last save.
    for (final request in paths.requests.reversed) {
      request.complete(paths.dir);
      await Future<void>.delayed(Duration.zero);
      await AppSettings.flushWrites();
    }
    PathProviderPlatform.instance = _FakePathProvider(tempDir.path);
    expect(
      (await AppSettings.load()).photoBackground,
      PhotoBackground.middleGrey,
    );
  });

  test(
    'unknown or malformed appearance settings keep the original look',
    () async {
      File(p.join(tempDir.path, 'settings.json')).writeAsStringSync(
        jsonEncode({'themeMode': 'unknown', 'photoBackground': 12}),
      );
      final settings = await AppSettings.load();
      expect(settings.themeMode, ThemeMode.dark);
      expect(settings.photoBackground, PhotoBackground.standard);
    },
  );

  test(
    'Open Folder remembers the parent only after manual selection',
    () async {
      final parent = await tempDir.createTemp('photos');
      final folder = p.join(parent.path, 'Monday');
      final starts = <String?>[];
      Future<String?> choose({String? initialDirectory}) async {
        starts.add(initialDirectory);
        return starts.length == 1 ? folder : null;
      }

      expect(await pickLibraryFolder(choose: choose), folder);
      await (await AppSettings.load()).setRecentFolders([tempDir.path]);
      expect(await pickLibraryFolder(choose: choose), isNull);
      expect((await AppSettings.load()).openFolderParent, parent.path);
      await parent.delete();
      expect(await pickLibraryFolder(choose: choose), isNull);
      expect(starts, [null, parent.path, null]);
      expect((await AppSettings.load()).openFolderParent, parent.path);
    },
  );

  test(
    "concurrent writers from separate loads keep each other's keys",
    () async {
      // Mirrors the Settings-dialog apply: several independent
      // AppSettings.load().then(setX) at once. None must clobber the others.
      final a = await AppSettings.load();
      final b = await AppSettings.load();
      final c = await AppSettings.load();
      await Future.wait([
        a.setShowTooltips(false),
        b.setReopenLastFolders(true),
        c.setContactSheetBaseUrl('https://x'),
      ]);

      final reloaded = await AppSettings.load();
      expect(reloaded.showTooltips, isFalse);
      expect(reloaded.reopenLastFolders, isTrue);
      expect(reloaded.contactSheetBaseUrl, 'https://x');
    },
  );

  test(
    'lastContactSheet round-trips and the legacy token can be blanked',
    () async {
      File(
        p.join(tempDir.path, 'settings.json'),
      ).writeAsStringSync(jsonEncode({'csToken': 'cs_pat_old'}));

      final settings = await AppSettings.load();
      expect(settings.contactSheetToken, 'cs_pat_old');
      await settings.setLastContactSheet({'size': 3072, 'quality': 70});
      await (await AppSettings.load()).clearLegacyContactSheetToken();

      final reloaded = await AppSettings.load();
      expect(reloaded.lastContactSheet, {'size': 3072, 'quality': 70});
      expect(reloaded.contactSheetToken, isNull);
    },
  );

  test(
    'a setter only flushes its own key, preserving unrelated stored keys',
    () async {
      await (await AppSettings.load()).setLastFolders(['/a', '/b']);
      // A different instance changing one key must not drop lastFolders.
      await (await AppSettings.load()).setReopenLastFolders(true);

      final reloaded = await AppSettings.load();
      expect(reloaded.lastFolders, ['/a', '/b']);
      expect(reloaded.reopenLastFolders, isTrue);
    },
  );

  test('a corrupt settings file still yields a store that can save', () async {
    final file = File(p.join(tempDir.path, 'settings.json'))
      ..writeAsStringSync('{broken json');

    // Data is lost, but the handle isn't — the save must land on disk.
    final settings = await AppSettings.load();
    await settings.setShowTooltips(false);

    expect(
      jsonDecode(file.readAsStringSync()),
      containsPair('showTooltips', false),
    );
  });

  test('saves are atomic: a reader never sees a half-written file', () async {
    // The live failure (2026-07-03): save truncated the file in place, a
    // concurrent load() read broken JSON mid-write, silently became
    // file-less, and its own save vanished. Hammer interleaved load+save
    // cycles; with write-to-temp + rename every load sees complete JSON, so
    // every save must survive.
    await (await AppSettings.load()).setLastDestination('/seed');
    for (var i = 0; i < 25; i++) {
      final writeA = AppSettings.load().then(
        (s) => s.setGridCellWidth(100.0 + i),
      );
      final writeB = AppSettings.load().then((s) => s.setShowTooltips(i.isOdd));
      await Future.wait([writeA, writeB]);

      final check = await AppSettings.load();
      expect(check.lastDestination, '/seed', reason: 'iteration $i');
      expect(check.gridCellWidth, 100.0 + i, reason: 'iteration $i');
      expect(check.showTooltips, i.isOdd, reason: 'iteration $i');
    }
  });

  test('lastFolders + active tab round-trip', () async {
    await (await AppSettings.load()).setLastFoldersWithActive([
      '/a',
      '/b',
      '/c',
    ], 2);
    final reloaded = await AppSettings.load();
    expect(reloaded.lastFolders, ['/a', '/b', '/c']);
    expect(reloaded.lastActiveTab, 2);
  });

  test('template snapshots + apply-on-ingest round-trip', () async {
    final s = await AppSettings.load();
    await s.setMetadataTemplates({
      'active': 'Wire',
      'templates': [
        {
          'name': 'Wire',
          'template': {
            'fields': {'credit': 'AP'},
          },
        },
      ],
    });
    await s.setApplyTemplateOnIngest(true);

    final reloaded = await AppSettings.load();
    expect(reloaded.metadataTemplates!['active'], 'Wire');
    expect(reloaded.applyTemplateOnIngest, isTrue);
  });

  test('legacy single-template key stays readable for migration', () async {
    File(p.join(tempDir.path, 'settings.json')).writeAsStringSync(
      jsonEncode({
        'metadataTemplate': {
          'fields': {'credit': 'AP'},
        },
      }),
    );

    final s = await AppSettings.load();
    expect(s.metadataTemplate!['fields'], {'credit': 'AP'});
  });

  test('name presets round-trip; default is empty', () async {
    final s = await AppSettings.load();
    expect(s.namePresets, isEmpty);

    await s.setNamePresets([
      {
        'name': 'Wire',
        'folder': '{YYYY}',
        'file': '{shoot}_{seq:4}',
        'counterStart': 1,
      },
    ]);

    final reloaded = await AppSettings.load();
    expect(reloaded.namePresets, hasLength(1));
    expect(reloaded.namePresets.first['name'], 'Wire');
    expect(reloaded.namePresets.first['file'], '{shoot}_{seq:4}');
  });

  test('last export/import settings round-trip; default null', () async {
    final s = await AppSettings.load();
    expect(s.lastExport, isNull);
    expect(s.lastImport, isNull);

    await s.setLastExport({'quality': 90, 'format': 'webp'});
    await s.setLastImport({'verify': false});

    final reloaded = await AppSettings.load();
    expect(reloaded.lastExport!['quality'], 90);
    expect(reloaded.lastExport!['format'], 'webp');
    expect(reloaded.lastImport!['verify'], false);
  });

  test(
    'loupe analysis toggles round-trip; default off (sticky overlays)',
    () async {
      final s = await AppSettings.load();
      expect(s.loupeHistogram, isFalse);
      expect(s.loupeClipping, isFalse);
      expect(s.loupeFocusPeaking, isFalse);

      await s.setLoupeHistogram(true);
      await s.setLoupeFocusPeaking(true);

      final reloaded = await AppSettings.load();
      expect(reloaded.loupeHistogram, isTrue);
      expect(reloaded.loupeClipping, isFalse);
      expect(reloaded.loupeFocusPeaking, isTrue);
    },
  );

  test('auto-open Import on card insert round-trips; default on', () async {
    final s = await AppSettings.load();
    expect(s.autoOpenImportOnCardInsert, isTrue);

    await s.setAutoOpenImportOnCardInsert(false);

    final reloaded = await AppSettings.load();
    expect(reloaded.autoOpenImportOnCardInsert, isFalse);
  });

  test('template defaults: null snapshots + legacy, ingest off', () async {
    final s = await AppSettings.load();
    expect(s.metadataTemplates, isNull);
    expect(s.metadataTemplate, isNull);
    expect(s.applyTemplateOnIngest, isFalse);
  });
}
