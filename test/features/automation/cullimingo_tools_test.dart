import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cullimingo/core/cache/preview_cache.dart';
import 'package:cullimingo/core/db/database.dart';
import 'package:cullimingo/core/raw/preview_extractor.dart';
import 'package:cullimingo/core/secrets/secret_store.dart';
import 'package:cullimingo/core/settings/app_settings.dart';
import 'package:cullimingo/features/automation/domain/mcp_protocol.dart';
import 'package:cullimingo/features/automation/presentation/automation_bridge.dart';
import 'package:cullimingo/features/automation/presentation/cullimingo_tools.dart';
import 'package:cullimingo/features/cull/presentation/background_jobs.dart';
import 'package:cullimingo/features/cull/presentation/cull_page.dart';
import 'package:cullimingo/features/cull/presentation/cull_providers.dart';
import 'package:cullimingo/features/filter/domain/photo_filter.dart';
import 'package:cullimingo/features/filter/presentation/filter_providers.dart';
import 'package:cullimingo/features/handoff/data/contactsheet_client.dart';
import 'package:cullimingo/features/metadata/data/metadata_repository.dart';
import 'package:cullimingo/shared/models/cull_marks.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:path/path.dart' as p;
// Test-only transitive deps (via path_provider) for mocking the platform.
// ignore: depend_on_referenced_packages
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
// Test-only transitive dep (via path_provider) for the mock mixin.
// ignore: depend_on_referenced_packages
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import '../../support/temp_dir.dart';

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

final _toolsProvider = Provider<List<McpTool>>(cullimingoTools);

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late Directory tempDir;
  late List<int> ids; // 0 EV, +3, −3, single
  final created = <Map<String, dynamic>>[];

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('cm_mcp_tools');
    PathProviderPlatform.instance = _FakePathProvider(tempDir.path);
    AppSettings.resetWriteQueueForTests();
    created.clear();
  });
  tearDown(() => deleteTempDir(tempDir));

  Future<void> pumpPage(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1600, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    // The grid's drag-out plugin has no engine in tests: never answer.
    const dragChannel = MethodChannel('dev.irondash.engine_context');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      dragChannel,
      (_) => Completer<Object?>().future,
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        dragChannel,
        null,
      ),
    );

    final tree = [
      {
        'id': 'c1',
        'name': 'Acme',
        'share_token': 'tok-c1',
        'children': [
          {'id': 'y1', 'name': '2026', 'share_token': 'tok-y1'},
          {'id': 'y2', 'name': '2026 ', 'share_token': 'tok-y2'},
        ],
      },
      {
        'id': 'c2',
        'name': 'Other',
        'share_token': 'tok-c2',
        'children': [
          {'id': 'm1', 'name': 'Müllerstrasse 12', 'share_token': 'tok-m1'},
        ],
      },
    ];

    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        previewCacheProvider.overrideWithValue(
          PreviewCache(extractor: _NullExtractor()),
        ),
        metadataRepositoryProvider.overrideWithValue(_NoopMetadata(db)),
        secretStoreProvider.overrideWithValue(
          InMemorySecretStore({contactSheetTokenKey: 'cs_pat_x'}),
        ),
        contactSheetHttpClientProvider.overrideWithValue(
          () => MockClient((req) async {
            if (req.method == 'GET' &&
                req.url.path.startsWith('/api/public/g/')) {
              return http.Response(
                jsonEncode([
                  {
                    'id': 'i1',
                    'original_filename': 'DSCF0001.jpg',
                    'rating': 4,
                    'color_flag': 'green',
                    'likes': 0,
                  },
                  {
                    'id': 'i2',
                    'original_filename': 'ELSEWHERE.jpg',
                    'rating': 0,
                    'color_flag': 'red',
                    'likes': 0,
                  },
                ]),
                200,
              );
            }
            if (req.method == 'GET') {
              return http.Response(jsonEncode(tree), 200);
            }
            created.add(jsonDecode(req.body) as Map<String, dynamic>);
            return http.Response('{}', 500);
          }),
        ),
      ],
    );
    addTearDown(container.dispose);
    File(
      p.join(tempDir.path, 'settings.json'),
    ).writeAsStringSync(jsonEncode({'csBaseUrl': 'https://cs.example.com'}));

    final importId = await db.createImport(sourcePath: '/shoot');
    DateTime at(int s) =>
        DateTime(2026, 5, 29, 12, 44).add(Duration(seconds: s));
    PhotosCompanion photo(String name, int s, double? ev) =>
        PhotosCompanion.insert(
          importId: Value(importId),
          path: '/shoot/$name',
          mtime: at(s),
          capturedAt: Value(at(s)),
          camera: const Value('Fujifilm X-H2S'),
          exposureBias: Value(ev),
          isRaw: const Value(true),
        );
    await db.insertPhotos([
      photo('DSCF0001.RAF', 0, 0),
      photo('DSCF0002.RAF', 1, 3),
      photo('DSCF0003.RAF', 2, -3),
      // A drone shot an hour later: no bracket.
      PhotosCompanion.insert(
        importId: Value(importId),
        path: '/shoot/DJI_0001.DNG',
        mtime: at(3600),
        capturedAt: Value(at(3600)),
        camera: const Value('DJI Mavic'),
        isRaw: const Value(true),
      ),
    ]);
    container
        .read(workspaceProvider.notifier)
        .openImport(importId: importId, sourcePath: '/shoot', label: 'shoot');

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: CullPage()),
      ),
    );
    await tester.pump();
    await tester.pump();
    final rows = await tester.runAsync(
      () => db.watchPhotosForImport(importId).first,
    );
    final byName = {for (final r in rows!) p.basename(r.path): r.id};
    ids = [
      byName['DSCF0001.RAF']!,
      byName['DSCF0002.RAF']!,
      byName['DSCF0003.RAF']!,
      byName['DJI_0001.DNG']!,
    ];
  }

  Future<Map<Object?, Object?>> call(
    WidgetTester tester,
    String name, [
    Map<String, Object?> args = const {},
  ]) async {
    final tool = container
        .read(_toolsProvider)
        .firstWhere((t) => t.name == name);
    // Run the tool in the fake-async zone, but let real I/O (drift, files)
    // and fake timers both make progress until it settles.
    Object? result;
    Object? error;
    var done = false;
    unawaited(
      Future(() => tool.handler(args))
          .then(
            (v) => result = v,
            onError: (Object e) => error = e,
          )
          .whenComplete(() => done = true),
    );
    for (var i = 0; i < 500 && !done; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump(const Duration(milliseconds: 20));
    }
    if (!done) fail('$name did not finish');
    if (error != null) throw error! as Exception;
    return result is Map ? result! as Map : const {};
  }

  testWidgets('workspace, listing and bracket references', (tester) async {
    await pumpPage(tester);

    final ws = await call(tester, 'get_workspace');
    expect(ws['active_folder'], '/shoot');
    expect(ws['photos'], 4);
    expect(ws['brackets'], 1);

    final all = await call(tester, 'list_photos');
    expect(all['total'], 4);
    final first =
        (all['photos']! as List).firstWhere(
              (e) => (e as Map)['id'] == ids[0],
            )
            as Map;
    expect(first['file'], 'DSCF0001.RAF');
    expect((first['bracket'] as Map)['reference'], isTrue);
    expect((first['bracket'] as Map)['size'], 3);

    final refs = await call(tester, 'list_photos', {
      'bracket_references_only': true,
    });
    expect(
      {for (final e in refs['photos']! as List) (e as Map)['id']},
      {ids[0], ids[3]},
    );
  });

  testWidgets('select references, then whole brackets', (tester) async {
    await pumpPage(tester);

    await call(tester, 'select_photos', {'bracket_references': true});
    expect(
      container.read(cullControllerProvider).selectedIds,
      {ids[0], ids[3]},
    );

    await call(tester, 'select_photos', {
      'photo_ids': [ids[0]],
      'expand_brackets': true,
    });
    expect(
      container.read(cullControllerProvider).selectedIds,
      {ids[0], ids[1], ids[2]},
    );

    await expectLater(
      call(tester, 'select_photos', {
        'photo_ids': [999999],
      }),
      throwsA(isA<McpToolError>()),
    );
  });

  testWidgets('set_marks on the whole bracket', (tester) async {
    await pumpPage(tester);

    final out = await call(tester, 'set_marks', {
      'photo_ids': [ids[0]],
      'color': 'green',
      'flag': 'pick',
      'whole_bracket': true,
    });
    expect(out['updated'], 3);
    final rows = await tester.runAsync(
      () => db.photosByIds(ids),
    );
    final green = {
      for (final r in rows!)
        if (r.colorLabel == ColorLabel.green && r.flag == PickFlag.pick) r.id,
    };
    expect(green, {ids[0], ids[1], ids[2]});

    await expectLater(
      call(tester, 'set_marks', {
        'photo_ids': [ids[3]],
      }),
      throwsA(isA<McpToolError>()),
    );
  });

  testWidgets('send asks in the app; a decline creates nothing', (
    tester,
  ) async {
    await pumpPage(tester);
    ApprovalRequest? asked;
    container.read(automationBridgeProvider).approve = (request) async {
      asked = request;
      return false;
    };

    await expectLater(
      call(tester, 'contactsheet_send', {
        'photo_ids': [ids[0], ids[3]],
        'gallery_path': ['acme', 'Proofs'],
      }),
      throwsA(
        isA<McpToolError>().having(
          (e) => e.message,
          'message',
          contains('declined'),
        ),
      ),
    );
    expect(asked!.lines, contains('To: Acme / Proofs'));
    expect(asked!.lines, contains('New: Proofs (Review)'));
    expect(asked!.confirmLabel, 'Upload 2');
    expect(created, isEmpty);
  });

  testWidgets('send refuses ambiguous paths and an empty selection', (
    tester,
  ) async {
    await pumpPage(tester);
    container.read(automationBridgeProvider).approve = (_) async => true;

    await expectLater(
      call(tester, 'contactsheet_send', {
        'photo_ids': [ids[0]],
        'gallery_path': ['Acme', '2026', 'X'],
      }),
      throwsA(
        isA<McpToolError>().having(
          (e) => e.message,
          'message',
          contains('y1, y2'),
        ),
      ),
    );
    await expectLater(
      call(tester, 'contactsheet_send', {
        'gallery_path': ['Other'],
      }),
      throwsA(
        isA<McpToolError>().having(
          (e) => e.message,
          'message',
          contains('Nothing selected'),
        ),
      ),
    );
    expect(created, isEmpty);
  });

  testWidgets('pull without a linked gallery asks for one', (tester) async {
    await pumpPage(tester);
    await expectLater(
      call(tester, 'contactsheet_pull'),
      throwsA(
        isA<McpToolError>().having(
          (e) => e.message,
          'message',
          contains('No gallery is linked'),
        ),
      ),
    );
  });

  testWidgets('galleries are listed with their paths', (tester) async {
    await pumpPage(tester);
    final out = await call(tester, 'contactsheet_list_galleries', {
      'query': 'acme',
    });
    expect(
      [for (final g in out['galleries']! as List) (g as Map)['path']],
      [
        ['Acme'],
        ['Acme', '2026'],
        ['Acme', '2026 '],
      ],
    );
  });

  testWidgets('tabs report their linked gallery; search is loose', (
    tester,
  ) async {
    await pumpPage(tester);
    File(p.join(tempDir.path, 'settings.json')).writeAsStringSync(
      jsonEncode({
        'csBaseUrl': 'https://cs.example.com',
        'contactSheetLinks': {
          '/shoot': {
            'galleryId': 'c2',
            'baseUrl': 'https://cs.example.com',
            'updatedAt': '2026-12-21T10:00:00.000',
          },
        },
      }),
    );
    final ws = await call(tester, 'get_workspace');
    expect(
      ((ws['tabs']! as List).single as Map)['contactsheet_gallery_id'],
      'c2',
    );

    // Underscores, case and umlaut spellings don't matter…
    final acme = await call(tester, 'contactsheet_list_galleries', {
      'query': 'ACME_2026',
    });
    expect(acme['total'], 2);
    final street = await call(tester, 'contactsheet_list_galleries', {
      'query': 'Muellerstrasse 12',
    });
    expect(
      [for (final g in street['galleries']! as List) (g as Map)['id']],
      ['m1'],
    );
    // …but every word must match, numbers too (the model leaves out dates).
    final dated = await call(tester, 'contactsheet_list_galleries', {
      'query': '2026-12-21_ACME',
    });
    expect(dated['total'], 0);
    // Decomposed umlauts (as in macOS paths) match composed ones.
    final decomposed = await call(tester, 'contactsheet_list_galleries', {
      'query': 'Mu\u0308llerstrasse',
    });
    expect(decomposed['total'], 1);
    // A typo finds nothing but offers similar galleries.
    final typo = await call(tester, 'contactsheet_list_galleries', {
      'query': 'Acmee',
    });
    expect(typo['total'], 0);
    expect(
      [for (final g in typo['similar']! as List) (g as Map)['id']].first,
      'c1',
    );
    // Short words and numbers alone don't make a gallery similar.
    final noise = await call(tester, 'contactsheet_list_galleries', {
      'query': 'zz 12',
    });
    expect(
      [for (final g in noise['similar']! as List) (g as Map)['id']],
      ['m1'],
    );
  });

  testWidgets('wrongly typed arguments are refused, not guessed', (
    tester,
  ) async {
    await pumpPage(tester);
    await expectLater(
      call(tester, 'list_photos', {'selected_only': 'true'}),
      throwsA(isA<McpToolError>()),
    );
    await expectLater(
      call(tester, 'contactsheet_pull', {
        'gallery_id': 'c1',
        'gallery_path': ['Acme'],
        'preview': true,
      }),
      throwsA(isA<McpToolError>()),
    );
  });

  testWidgets('a preview finds the tab by a decomposed or composed path', (
    tester,
  ) async {
    await pumpPage(tester);
    // The tab is "/shoot"; an accented look-alike is a different folder.
    await expectLater(
      call(tester, 'contactsheet_pull', {
        'folder': '/shöot',
        'gallery_id': 'c1',
        'preview': true,
      }),
      throwsA(isA<McpToolError>()),
    );
    final out = await call(tester, 'contactsheet_pull', {
      'folder': '/shoot/',
      'gallery_id': 'c1',
      'preview': true,
    });
    expect(out['folder'], '/shoot');
    expect(out['gallery_photos'], 2);
    expect(out['client_marked'], 2);
    // Parent galleries hint at their sub-galleries only when empty.
    expect(out.containsKey('hint'), isFalse);
    // The red mark is filtered out, so it isn't listed as missing either.
    final green = await call(tester, 'contactsheet_pull', {
      'folder': '/shoot',
      'gallery_id': 'c1',
      'filter': 'green',
      'preview': true,
    });
    expect(green.containsKey('no_local_photo'), isFalse);
  });

  testWidgets('out-of-range numbers are refused, not rounded', (
    tester,
  ) async {
    await pumpPage(tester);
    await expectLater(
      call(tester, 'set_marks', {
        'photo_ids': [ids[0]],
        'rating': 42,
      }),
      throwsA(isA<McpToolError>()),
    );
    await expectLater(
      call(tester, 'set_marks', {
        'photo_ids': [ids[0] + 0.8],
        'rating': 3,
      }),
      throwsA(isA<McpToolError>()),
    );
    final rows = await tester.runAsync(() => db.photosByIds(ids));
    expect([for (final r in rows!) r.rating], everyElement(0));
  });

  testWidgets('without photo_ids only the visible selection is marked', (
    tester,
  ) async {
    await pumpPage(tester);
    container.read(cullControllerProvider.notifier).setSelection({
      ids[0],
      ids[3],
    });
    // A name filter in the app hides the drone shot.
    container
        .read(photoFilterControllerProvider.notifier)
        .restore(const PhotoFilter(query: 'DSCF'));
    await tester.pump();
    final out = await call(tester, 'set_marks', {'rating': 2});
    expect(out['updated'], 1);
    final rows = await tester.runAsync(() => db.photosByIds(ids));
    final rated = {
      for (final r in rows!)
        if (r.rating == 2) r.id,
    };
    expect(rated, {ids[0]});
  });

  testWidgets('a pull preview lists what it would mark, changes nothing', (
    tester,
  ) async {
    await pumpPage(tester);
    container.read(cullControllerProvider.notifier).setSelection({ids[3]});
    final before = await tester.runAsync(() => db.photosByIds(ids));
    final out = await call(tester, 'contactsheet_pull', {
      'folder': '/shoot',
      'gallery_id': 'c1',
      'preview': true,
    });
    expect(out['changed'], 'nothing');
    expect(
      out['client_marked'],
      lessThanOrEqualTo(out['gallery_photos']! as int),
    );
    final would = (out['would_mark']! as List).cast<Map<Object?, Object?>>();
    expect(would.single['id'], ids[0]);
    expect(would.single['rating'], 4);
    expect(would.single['color'], 'green');
    expect(out['no_local_photo'], ['ELSEWHERE.jpg']);
    // Nothing written, selection untouched.
    final after = await tester.runAsync(() => db.photosByIds(ids));
    expect(
      [for (final r in after!) (r.rating, r.colorLabel, r.flag)],
      [for (final r in before!) (r.rating, r.colorLabel, r.flag)],
    );
    expect(container.read(cullControllerProvider).selectedIds, {ids[3]});
  });

  testWidgets('bad list_photos arguments are refused', (tester) async {
    await pumpPage(tester);
    await expectLater(
      call(tester, 'list_photos', {'file_type': 'dng'}),
      throwsA(isA<McpToolError>()),
    );
    await expectLater(
      call(tester, 'list_photos', {'offset': -1}),
      throwsA(isA<McpToolError>()),
    );
  });

  testWidgets('tools read fresh rows, not a lagging grid stream', (
    tester,
  ) async {
    await pumpPage(tester);
    final importId = container.read(workspaceProvider).active!.importId;
    // Rows written after the grid's last emit (a scan finishing, EXIF
    // arriving) are seen by the very next call.
    await tester.runAsync(
      () => db.insertPhotos([
        PhotosCompanion.insert(
          importId: Value(importId),
          path: '/shoot/LATE.RAF',
          mtime: DateTime(2026, 5, 29, 15),
          isRaw: const Value(true),
        ),
      ]),
    );
    final ws = await call(tester, 'get_workspace');
    expect(ws['photos'], 5);
    expect(ws['filter_active'], isFalse);
  });

  testWidgets('photos are selected by a list of file names', (tester) async {
    await pumpPage(tester);
    final out = await call(tester, 'select_photos', {
      'filenames': ['dscf0001.jpg', 'DJI_0001', 'MISSING_9.jpg'],
    });
    expect(out['selected'], 2);
    expect(out['not_found'], ['MISSING_9.jpg']);
    expect(container.read(cullControllerProvider).selectedIds, {
      ids[0],
      ids[3],
    });
  });

  testWidgets('list_photos filters by rating range, camera and time', (
    tester,
  ) async {
    await pumpPage(tester);
    await call(tester, 'set_marks', {
      'photo_ids': [ids[0]],
      'rating': 3,
    });
    final unrated = await call(tester, 'list_photos', {'max_rating': 0});
    expect(unrated['total'], 3);
    final drone = await call(tester, 'list_photos', {'camera': 'dji'});
    expect(drone['total'], 1);
    expect(
      ((drone['photos']! as List).single as Map)['camera'],
      'DJI Mavic',
    );
    final late = await call(tester, 'list_photos', {
      'captured_after': '2026-05-29T13:00:00',
    });
    expect(late['total'], 1);
    await expectLater(
      call(tester, 'list_photos', {'captured_before': 'yesterday'}),
      throwsA(isA<McpToolError>()),
    );
  });

  testWidgets('list_photos finds a keyword by path or by one level (#46)', (
    tester,
  ) async {
    await pumpPage(tester);
    await tester.runAsync(
      () => db.setKeywords(ids[1], ['Animals|Dogs|Chihuahua', 'park']),
    );
    await tester.pumpAndSettle();
    for (final (keyword, total) in [
      ('animals | dogs | chihuahua', 1),
      ('dogs', 1),
      ('Park', 1),
      ('dogs|chihuahua', 0),
      ('dog', 0),
    ]) {
      final found = await call(tester, 'list_photos', {'keyword': keyword});
      expect(found['total'], total, reason: keyword);
    }
  });

  testWidgets('a saved selection can be restored by name', (tester) async {
    await pumpPage(tester);
    await call(tester, 'save_selection', {
      'name': 'Client picks',
      'photo_ids': [ids[1], ids[2]],
    });
    final ws = await call(tester, 'get_workspace');
    expect(ws['saved_selections'], [
      {'name': 'Client picks', 'photos': 2},
    ]);
    container.read(cullControllerProvider.notifier).setSelection({});
    await call(tester, 'select_photos', {'saved_selection': 'Client picks'});
    expect(container.read(cullControllerProvider).selectedIds, {
      ids[1],
      ids[2],
    });
  });

  testWidgets('the view filter changes what the grid shows', (tester) async {
    await pumpPage(tester);
    final out = await call(tester, 'set_view_filter', {
      'name_contains': 'DJI',
    });
    expect(out['filter_active'], isTrue);
    expect(out['shown_in_grid'], 1);
    final ws = await call(tester, 'get_workspace');
    expect(ws['view_filter'], {'name_contains': 'DJI'});
    final cleared = await call(tester, 'set_view_filter');
    expect(cleared['filter_active'], isFalse);
  });

  testWidgets('the workspace preserves an exact star filter', (tester) async {
    await pumpPage(tester);
    const args = {'min_rating': 1, 'rating_comparison': 'exactly'};
    await call(tester, 'set_view_filter', args);
    final ws = await call(tester, 'get_workspace');
    expect(ws['view_filter'], args);
    await expectLater(
      call(tester, 'set_view_filter', {'rating_comparison': 'invalid'}),
      throwsA(isA<McpToolError>()),
    );
  });

  testWidgets('export and transfer ask first and check the destination', (
    tester,
  ) async {
    await pumpPage(tester);
    final asked = <ApprovalRequest>[];
    container.read(automationBridgeProvider).approve = (request) async {
      asked.add(request);
      return false;
    };
    final out = p.join(tempDir.path, 'out');
    await expectLater(
      call(tester, 'export_photos', {
        'destination': out,
        'photo_ids': [ids[0]],
      }),
      throwsA(
        isA<McpToolError>().having(
          (e) => e.message,
          'message',
          contains('declined'),
        ),
      ),
    );
    expect(asked.single.lines.last, 'To: $out');
    await expectLater(
      call(tester, 'transfer_photos', {
        'destination': out,
        'mode': 'move',
        'photo_ids': [ids[0]],
      }),
      throwsA(isA<McpToolError>()),
    );
    expect(asked, hasLength(2));
    expect(asked.last.title, 'Move photos?');
    // Refused before asking: relative path, the photos' own folder.
    for (final dest in ['out', '/shoot']) {
      await expectLater(
        call(tester, 'transfer_photos', {
          'destination': dest,
          'mode': 'copy',
          'photo_ids': [ids[0]],
        }),
        throwsA(isA<McpToolError>()),
      );
    }
    expect(asked, hasLength(2));
    expect(container.read(backgroundJobsProvider).export, isNull);
    expect(container.read(backgroundJobsProvider).transfer, isNull);
  });

  testWidgets('export never overwrites an original and asks before '
      'replacing earlier exports', (tester) async {
    await pumpPage(tester);
    // A real folder with a camera JPEG beside the tab's photos.
    final shoot = Directory(p.join(tempDir.path, 'Shoot'))..createSync();
    final jpg = File(p.join(shoot.path, 'IMG_1.JPG'))..writeAsStringSync('x');
    final importId = await tester.runAsync(
      () => db.createImport(sourcePath: shoot.path),
    );
    await tester.runAsync(
      () => db.insertPhotos([
        PhotosCompanion.insert(
          importId: Value(importId),
          path: jpg.path,
          mtime: DateTime(2026),
        ),
      ]),
    );
    container
        .read(workspaceProvider.notifier)
        .openImport(importId: importId!, sourcePath: shoot.path, label: 's');
    await tester.pump();
    final id = (await tester.runAsync(
      () => db.watchPhotosForImport(importId).first,
    ))!.single.id;
    var asked = 0;
    container.read(automationBridgeProvider).approve = (_) async {
      asked++;
      return false;
    };
    // The same folder, spelled in other case where the disk ignores case.
    final upper = p.join(tempDir.path, 'SHOOT');
    if (Directory(upper).existsSync()) {
      await expectLater(
        call(tester, 'export_photos', {
          'destination': upper,
          'photo_ids': [id],
        }),
        throwsA(isA<McpToolError>()),
      );
    }
    // A folder with an earlier export of the same name: refused unless
    // replace_existing, and then named in the approval.
    final out = Directory(p.join(tempDir.path, 'out'))..createSync();
    File(p.join(out.path, 'IMG_1.jpg')).writeAsStringSync('old');
    await expectLater(
      call(tester, 'export_photos', {
        'destination': out.path,
        'photo_ids': [id],
      }),
      throwsA(
        isA<McpToolError>().having(
          (e) => e.message,
          'message',
          contains('IMG_1.jpg'),
        ),
      ),
    );
    expect(asked, 0);
    await expectLater(
      call(tester, 'export_photos', {
        'destination': out.path,
        'photo_ids': [id],
        'replace_existing': true,
      }),
      throwsA(isA<McpToolError>()), // declined
    );
    expect(asked, 1);
    expect(File(p.join(out.path, 'IMG_1.jpg')).readAsStringSync(), 'old');
    expect(jpg.readAsStringSync(), 'x');
  });

  testWidgets('job_status reports every kind of job', (tester) async {
    await pumpPage(tester);
    final out = await call(tester, 'job_status');
    expect((out['jobs']! as Map).keys, ['contactsheet', 'export', 'transfer']);
    final cancel = await call(tester, 'cancel_job', {'job': 'export'});
    expect(cancel['cancelled'], isFalse);
  });

  testWidgets('export and transfer are marked destructive', (tester) async {
    await pumpPage(tester);
    final tools = container.read(_toolsProvider);
    bool destructive(String name) {
      final json = tools.firstWhere((t) => t.name == name).toJson();
      final hints = json['annotations']! as Map;
      return hints['destructiveHint']! as bool;
    }

    expect(destructive('export_photos'), isTrue);
    expect(destructive('transfer_photos'), isTrue);
    expect(destructive('set_marks'), isFalse);
  });
}
