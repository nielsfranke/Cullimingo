import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cullimingo/core/secrets/secret_store.dart';
import 'package:cullimingo/core/settings/app_settings.dart';
import 'package:cullimingo/features/export/domain/export_plan.dart';
import 'package:cullimingo/features/handoff/data/contactsheet_client.dart';
import 'package:cullimingo/features/handoff/domain/pull_marks.dart';
import 'package:cullimingo/features/handoff/presentation/contactsheet_dialog.dart';
import 'package:flutter/material.dart';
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

class _FakePathProvider extends PathProviderPlatform
    with MockPlatformInterfaceMixin {
  _FakePathProvider(this.dir);
  final String dir;
  @override
  Future<String?> getApplicationSupportPath() async => dir;
}

ExportSource _src(String path) => ExportSource(
  path: path,
  capturedAt: DateTime(2026, 6, 1, 10),
  originalName: path.split('/').last,
);

void main() {
  late Directory tempDir;
  late File settingsFile;
  late InMemorySecretStore secrets;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('cm_cs_dialog');
    settingsFile = File(p.join(tempDir.path, 'settings.json'));
    PathProviderPlatform.instance = _FakePathProvider(tempDir.path);
    secrets = InMemorySecretStore();
    // These tests trigger settings saves inside the test's FakeAsync zone —
    // detach the queue so a previous test's zone can't wedge it.
    AppSettings.resetWriteQueueForTests();
  });
  tearDown(() => tempDir.deleteSync(recursive: true));

  Future<ContactSheetAction? Function()> pumpAndOpen(
    WidgetTester tester, {
    List<ExportSource>? sources,
    bool pullMode = false,
    bool nothingSelected = false,
    String? folder,
    http.Client? httpClient,
  }) async {
    ContactSheetAction? result;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          secretStoreProvider.overrideWithValue(secrets),
          if (httpClient != null)
            contactSheetHttpClientProvider.overrideWithValue(() => httpClient),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async => result = await showContactSheetDialog(
                  context,
                  sources: sources ?? [_src('/s/a.JPG')],
                  initialPullMode: pullMode,
                  nothingSelected: nothingSelected,
                  folder: folder,
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return () => result;
  }

  /// Drives the tester until the dialog's background settings save has
  /// flushed [requiredKey] to disk, returning the settings file's content.
  Future<Map<String, dynamic>> drainSave(
    WidgetTester tester,
    String requiredKey,
  ) async {
    // As in settings_dialog_test, allow real disk I/O on a busy Windows
    // runner to finish. Return as soon as the last key reaches disk.
    final deadline = DateTime.now().add(const Duration(seconds: 20));
    while (DateTime.now().isBefore(deadline)) {
      var queueIdle = false;
      unawaited(AppSettings.pendingWrites.whenComplete(() => queueIdle = true));
      await tester.pump();
      if (queueIdle && settingsFile.existsSync()) {
        try {
          final map =
              jsonDecode(settingsFile.readAsStringSync())
                  as Map<String, dynamic>;
          if (map.containsKey(requiredKey)) return map;
        } on Object {
          // Mid-write — keep polling.
        }
      }
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 2)),
      );
      await tester.pump();
    }
    throw StateError('settings save never completed within 20 s');
  }

  testWidgets('Send returns a request for a new gallery with server + preset', (
    tester,
  ) async {
    final sources = [_src('/s/a.ARW'), _src('/s/b.JPG')];
    final result = await pumpAndOpen(tester, sources: sources);

    expect(find.text('ContactSheet'), findsOneWidget);

    // baseUrl, token, new-gallery-name fields (in form order).
    await tester.enterText(
      find.byType(TextField).at(0),
      'https://cs.example.com',
    );
    await tester.enterText(find.byType(TextField).at(1), 'cs_pat_x');
    await tester.enterText(find.byType(TextField).at(2), 'My Shoot');
    await tester.pump();

    await tester.tap(find.text('Send 2'));
    await tester.pumpAndSettle();

    expect(result(), isA<ContactSheetSend>());
    final request = (result()! as ContactSheetSend).request;
    expect(request.baseUrl, 'https://cs.example.com');
    expect(request.token, 'cs_pat_x');
    expect(request.newGalleryNames, ['My Shoot']);
    expect(request.galleryId, isNull);
    expect(request.sources.length, 2);
    expect(request.preset.longEdge, 2048);

    // The connection is remembered: token in the secret store (never
    // settings.json), base URL + last-used preset in settings.
    final saved = await drainSave(tester, 'lastContactSheet');
    expect(secrets.secrets[contactSheetTokenKey], 'cs_pat_x');
    expect(saved['csBaseUrl'], 'https://cs.example.com');
    expect(saved.containsKey('csToken'), isFalse);
    expect(saved['lastContactSheet'], {
      'size': 2048,
      'quality': 85,
      'importCollections': true,
      'pullFilter': 'all',
      'job': {
        'enabled': false,
        'parentId': null,
        'yearLevel': true,
        'uploadInto': 'Proofs',
        'siblings': '',
        'review': true,
      },
    });
  });

  testWidgets('initialPullMode opens straight into pull mode', (tester) async {
    await pumpAndOpen(tester, pullMode: true);

    // The primary action reads "Pull marks" (not "Send 1") — pull is active
    // from the right-click "Pull marks…" entry, no toggle needed.
    expect(find.widgetWithText(FilledButton, 'Pull marks'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Send 1'), findsNothing);
  });

  testWidgets('Send is disabled until server + gallery are provided', (
    tester,
  ) async {
    await pumpAndOpen(tester);

    final send = tester.widget<FilledButton>(
      find.ancestor(
        of: find.text('Send 1'),
        matching: find.byType(FilledButton),
      ),
    );
    expect(send.onPressed, isNull);
  });

  testWidgets('a configured server collapses to a summary row', (
    tester,
  ) async {
    settingsFile.writeAsStringSync(
      jsonEncode({'csBaseUrl': 'https://cs.example.com'}),
    );
    secrets.secrets[contactSheetTokenKey] = 'cs_pat_x';

    await pumpAndOpen(tester);

    // Collapsed: host summary + Change, no URL/token fields — only the
    // new-gallery-name field remains.
    expect(find.text('cs.example.com'), findsOneWidget);
    expect(find.text('Change'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);

    // Change expands the fields again, prefilled from the stores.
    await tester.tap(find.text('Change'));
    await tester.pump();
    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(3));
    expect(
      tester.widget<TextField>(fields.at(0)).controller!.text,
      'https://cs.example.com',
    );
    expect(tester.widget<TextField>(fields.at(1)).controller!.text, 'cs_pat_x');
  });

  testWidgets('the last-used size and quality seed the next send', (
    tester,
  ) async {
    settingsFile.writeAsStringSync(
      jsonEncode({
        'lastContactSheet': {'size': 3072, 'quality': 70},
      }),
    );

    await pumpAndOpen(tester);

    expect(find.text('3072 px'), findsOneWidget);
    expect(tester.widget<Slider>(find.byType(Slider)).value, 70);
  });

  group('with galleries on the server', () {
    // perfecthome / 2026 / Musterstrasse 12 / unbearbeitet zur Auswahl
    final tree = [
      {
        'id': 'c1',
        'name': 'perfecthome',
        'share_token': 'tok-c1',
        'children': [
          {
            'id': 'y26',
            'name': '2026',
            'share_token': 'tok-y26',
            'children': [
              {
                'id': 'j1',
                'name': 'Musterstrasse 12',
                'share_token': 'tok-j1',
                'children': [
                  {
                    'id': 's1',
                    'name': 'unbearbeitet zur Auswahl',
                    'share_token': 'tok-s1',
                    'image_count': 12,
                  },
                ],
              },
            ],
          },
        ],
      },
      {'id': 'c2', 'name': 'Other', 'share_token': 'tok-c2'},
    ];
    final server = MockClient(
      (req) async => http.Response(jsonEncode(tree), 200),
    );

    void configure([Map<String, Object?> extra = const {}]) {
      settingsFile.writeAsStringSync(
        jsonEncode({'csBaseUrl': 'https://cs.example.com', ...extra}),
      );
      secrets.secrets[contactSheetTokenKey] = 'cs_pat_x';
    }

    testWidgets('New shoot builds the plan from parent, year and folder', (
      tester,
    ) async {
      configure();
      final result = await pumpAndOpen(
        tester,
        sources: [_src('/shoots/2026-12-21 Seeblick_7/a.CR3')],
        folder: '/shoots/2026-12-21 Seeblick_7',
        httpClient: server,
      );

      await tester.tap(find.text('New shoot'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButton<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('perfecthome').last);
      await tester.pumpAndSettle();

      // Year from the capture date, shoot from the folder name; the preview
      // marks what exists and what will be created.
      expect(find.text('2026  ·  exists'), findsOneWidget);
      expect(find.text('Seeblick 7  ·  new'), findsOneWidget);
      expect(
        find.text('Proofs  ·  new  ·  upload here · Review'),
        findsOneWidget,
      );

      await tester.tap(find.text('Send 1'));
      await tester.pumpAndSettle();
      final request = (result()! as ContactSheetSend).request;
      expect(request.folder, '/shoots/2026-12-21 Seeblick_7');
      final job = request.job!;
      expect(job.parentId, 'c1');
      expect(job.year, '2026');
      expect(job.jobName, 'Seeblick 7');
      expect(job.uploadInto, 'Proofs');
      expect(job.siblings, isEmpty);
      expect(job.reviewMode, isTrue);
      final saved = await drainSave(tester, 'lastContactSheet');
      expect(
        (saved['lastContactSheet'] as Map)['job'],
        containsPair('enabled', true),
      );
    });

    testWidgets('top level, no year, straight into the shoot', (tester) async {
      configure();
      final result = await pumpAndOpen(
        tester,
        folder: '/shoots/Smith Wedding',
        httpClient: server,
      );
      await tester.tap(find.text('New shoot'));
      await tester.pumpAndSettle();
      // The layout's Change (the server row has one too).
      await tester.ensureVisible(find.text('Change').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Change').last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Group shoots by year'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Group shoots by year'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byWidgetPredicate(
          (w) =>
              w is TextField &&
              w.decoration?.hintText == 'Blank = straight into the shoot',
        ),
        ' ',
      );
      await tester.pump();

      await tester.enterText(
        find.byWidgetPredicate(
          (w) =>
              w is TextField &&
              w.decoration?.hintText == 'Optional, comma-separated, e.g. Final',
        ),
        'Final, web, final',
      );
      await tester.pumpAndSettle();

      expect(find.text('(Top level)  ·  exists'), findsOneWidget);
      expect(
        find.text('Smith Wedding  ·  new  ·  upload here · Review'),
        findsOneWidget,
      );
      expect(find.text('Final  ·  new'), findsOneWidget);
      expect(find.text('web  ·  new'), findsOneWidget);

      await tester.tap(find.text('Send 1'));
      await tester.pumpAndSettle();
      final job = (result()! as ContactSheetSend).request.job!;
      expect(job.parentId, isNull);
      expect(job.year, isNull);
      expect(job.uploadInto, isNull);
      expect(job.siblings, ['Final', 'web']);
      await drainSave(tester, 'lastContactSheet');
    });

    testWidgets('older settings: client and sibling carry over', (
      tester,
    ) async {
      configure({
        'lastContactSheet': {
          'job': {
            'enabled': true,
            'clientId': 'c1',
            'uploadInto': 'unbearbeitet zur Auswahl',
            'sibling': 'bearbeitet',
          },
        },
      });
      await pumpAndOpen(
        tester,
        folder: '/shoots/Musterstrasse 12',
        httpClient: server,
      );

      expect(
        find.text(
          'unbearbeitet zur Auswahl  ·  exists · 12 photos  ·  upload here',
        ),
        findsOneWidget,
      );
      expect(find.text('bearbeitet  ·  new'), findsOneWidget);
    });

    testWidgets('a linked folder opens on its gallery, keeps New shoot on', (
      tester,
    ) async {
      configure({
        'lastContactSheet': {
          'job': {'enabled': true, 'parentId': 'c1'},
        },
        'contactSheetLinks': {
          '/shoots/Musterstrasse 12': {
            'galleryId': 's1',
            'baseUrl': 'https://cs.example.com',
            'updatedAt': '2026-12-21T10:00:00.000',
          },
        },
      });
      final result = await pumpAndOpen(
        tester,
        folder: '/shoots/Musterstrasse 12',
        httpClient: server,
      );

      // The deep preselection is spelled out and visible in the tree.
      expect(
        find.text(
          'Into: perfecthome / 2026 / Musterstrasse 12 / '
          'unbearbeitet zur Auswahl',
        ),
        findsOneWidget,
      );
      expect(find.text('unbearbeitet zur Auswahl'), findsOneWidget);

      await tester.tap(find.text('Send 1'));
      await tester.pumpAndSettle();
      expect((result()! as ContactSheetSend).request.galleryId, 's1');
      final saved = await drainSave(tester, 'lastContactSheet');
      expect(
        (saved['lastContactSheet'] as Map)['job'],
        containsPair('enabled', true),
      );
    });

    testWidgets("the folder's linked gallery is preselected for a pull", (
      tester,
    ) async {
      configure({
        'lastContactSheet': {'galleryId': 'c2', 'onlyGreen': true},
        'contactSheetLinks': {
          '/shoots/Musterstrasse 12': {
            'galleryId': 's1',
            'baseUrl': 'https://cs.example.com',
            'updatedAt': '2026-12-21T10:00:00.000',
          },
        },
      });
      final result = await pumpAndOpen(
        tester,
        pullMode: true,
        folder: '/shoots/Musterstrasse 12',
        httpClient: server,
      );

      // The old "only green" setting became the Green filter; switch to Liked.
      final menu = find.byType(DropdownButton<PullFilter>);
      await tester.ensureVisible(menu);
      await tester.pumpAndSettle();
      expect(find.text('Green'), findsOneWidget);
      await tester.tap(menu);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Liked').last);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Pull marks'));
      await tester.pumpAndSettle();

      final request = (result()! as ContactSheetPull).request;
      expect(request.galleryId, 's1');
      expect(request.shareToken, 'tok-s1');
      expect(request.filter, PullFilter.liked);
      final saved = await drainSave(tester, 'lastContactSheet');
      expect(
        (saved['lastContactSheet'] as Map)['pullFilter'],
        'liked',
      );
    });
  });

  testWidgets('with nothing selected the dialog says it sends everything', (
    tester,
  ) async {
    await pumpAndOpen(
      tester,
      sources: [_src('/s/a.JPG'), _src('/s/b.JPG')],
      nothingSelected: true,
    );
    expect(find.text('Send all 2'), findsOneWidget);
    expect(find.textContaining('Nothing is selected'), findsOneWidget);
  });
}
