import 'dart:io';

import 'package:cullimingo/features/cull/presentation/cull_providers.dart';
import 'package:cullimingo/features/ingest/data/ingest_service.dart';
import 'package:cullimingo/features/ingest/presentation/ingest_dialog.dart';
import 'package:cullimingo/shared/widgets/dialog_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  testWidgets('renders the card layout, preset, and footer guidance', (
    tester,
  ) async {
    // A non-existent search root → no volumes and no auto-selected source, and
    // only synchronous existsSync I/O (safe under the widget tester's clock).
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: IngestDialog(volumeSearchRoots: ['/cm-no-root']),
          ),
        ),
      ),
    );
    await tester.pump(); // volume scan (sync) settles

    expect(find.text('Import photos'), findsOneWidget);
    // The three cards of the what → where → named-how flow.
    expect(find.text('SOURCE'), findsOneWidget);
    expect(find.text('DESTINATION'), findsOneWidget);
    expect(find.text('NAMING'), findsOneWidget);
    // The default naming preset is selected in the builder's dropdown.
    expect(find.text('Year / date_shoot / name'), findsWidgets);
    // With no source, the source card says what to do next…
    expect(find.text('Select a card or folder to scan.'), findsOneWidget);
    // …and the footer explains why Import is greyed out.
    expect(find.text('Select a source above'), findsOneWidget);

    // The default preset uses the Job-name element, so its row is visible.
    expect(find.text('Job name'), findsOneWidget);
    // The pattern editor is collapsed behind the disclosure by default.
    expect(find.text('Customise filename & folders'), findsOneWidget);
    expect(find.text('Filename'), findsNothing);

    // With no source/destination chosen, the Import action is disabled.
    final importButton = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Import'),
    );
    expect(importButton.onPressed, isNull);
  });

  group('Only import picks', () {
    final scans = <String>[];

    Future<void> open(
      WidgetTester tester, {
      required IngestPicks picks,
      String? source = '/card',
      String volumes = '/cm-no-root',
      bool saving = false,
    }) async {
      scans.clear();
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final sync = container.read(sidecarSyncProvider.notifier);
      if (saving) sync.add(1);
      tester.view.physicalSize = const Size(1400, 2200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: Scaffold(
              body: IngestDialog(
                initialSource: source,
                volumeSearchRoots: [volumes],
                initialDestination: '/dest',
                volumeProbe: (_) async => null,
                picks: picks,
                scan: (root) async {
                  scans.add(root);
                  return SourceScan([
                    for (final (name, day, bytes) in [
                      ('other.ARW', 1, 100),
                      ('take.JPG', 1, 20),
                      ('pick.ARW', 2, 30),
                      ('clip.MOV', 2, 200),
                    ])
                      IngestSource(
                        path: p.join(root, 'DCIM', name),
                        capturedAt: DateTime(2026, 4, day),
                        sizeBytes: bytes,
                      ),
                  ]);
                },
              ),
            ),
          ),
        ),
      );
      // The settings lookup before the scan needs real I/O to complete.
      for (var i = 0; i < 20 && scans.isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
        if (saving && find.text('Scanning…').evaluate().isNotEmpty) {
          expect(scans, isEmpty);
          sync.add(-1);
        }
        await tester.pumpAndSettle();
      }
      expect(scans, isNotEmpty);
      expect(container.read(sidecarSyncProvider), 0);
    }

    Future<void> toggle(WidgetTester tester, String label) async {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    final option = find.widgetWithText(DialogCheckbox, 'Only import picks');

    testWidgets('waits for pending XMP writes before listing the card', (
      tester,
    ) async {
      await open(
        tester,
        saving: true,
        picks: IngestPicks(
          folder: '/card',
          filterActive: true,
          paths: const ['/card/DCIM/pick.ARW'],
        ),
      );
      expect(find.text('Import 1 photo'), findsOneWidget);
    });

    testWidgets(
      'preselects picks and updates preview, size and days without rescanning',
      (tester) async {
        await open(
          tester,
          picks: IngestPicks(
            folder: '/card/DCIM',
            filterActive: true,
            paths: const ['/card/DCIM/take.JPG', '/card/DCIM/pick.ARW'],
          ),
        );
        expect(tester.widget<DialogCheckbox>(option).value, isTrue);
        expect(find.text('Include videos'), findsNothing);
        expect(find.textContaining('take.JPG'), findsOneWidget);
        expect(
          find.textContaining('2 photos · 50 B', findRichText: true),
          findsOneWidget,
        );
        await toggle(tester, 'None');
        expect(
          tester
              .widget<FilledButton>(find.widgetWithText(FilledButton, 'Import'))
              .onPressed,
          isNull,
        );
        await toggle(tester, 'Include JPEGs');
        // A single excluded day must remain accessible.
        await toggle(tester, 'All');
        expect(find.text('Import 1 photo'), findsOneWidget);
        expect(find.textContaining('pick.ARW'), findsOneWidget);
        expect(
          find.textContaining('1 photo · 30 B', findRichText: true),
          findsOneWidget,
        );
        await toggle(tester, 'Only import picks');
        expect(find.text('Import 3 photos'), findsOneWidget);
        expect(find.text('Include videos'), findsOneWidget);
        await toggle(tester, 'Include JPEGs');
        expect(find.text('Import 4 photos'), findsOneWidget);
        expect(scans, ['/card']);
      },
    );

    testWidgets('an empty Picks filter never falls back to the whole card', (
      tester,
    ) async {
      await open(
        tester,
        picks: IngestPicks(
          folder: '/card',
          filterActive: true,
          paths: const [],
        ),
      );
      expect(tester.widget<DialogCheckbox>(option).value, isTrue);
      expect(find.textContaining('No matching picks'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Import'))
            .onPressed,
        isNull,
      );
      await toggle(tester, 'Only import picks');
      expect(find.text('Import 4 photos'), findsOneWidget);
    });

    testWidgets('without a Picks filter, importing picks is opt-in', (
      tester,
    ) async {
      await open(
        tester,
        picks: IngestPicks(
          folder: '/card',
          filterActive: false,
          paths: const ['/card/DCIM/take.JPG'],
        ),
      );
      expect(tester.widget<DialogCheckbox>(option).value, isFalse);
      expect(find.text('Import 4 photos'), findsOneWidget);
      await toggle(tester, 'Only import picks');
      expect(find.text('Import 1 photo'), findsOneWidget);
      expect(scans, ['/card']);
    });

    testWidgets('prefers the matching card and resets on switching cards', (
      tester,
    ) async {
      final tmp = Directory.systemTemp.createTempSync('picks_cards');
      addTearDown(() => tmp.deleteSync(recursive: true));
      for (final card in ['A', 'B']) {
        Directory(p.join(tmp.path, card, 'DCIM')).createSync(recursive: true);
      }
      final folder = p.join(tmp.path, 'B', 'DCIM');
      await open(
        tester,
        source: null,
        volumes: tmp.path,
        picks: IngestPicks(
          folder: folder,
          filterActive: true,
          paths: [p.join(folder, 'pick.ARW')],
        ),
      );
      expect(find.text('Import 1 photo'), findsOneWidget);
      await toggle(tester, 'B  •  card');
      await tester.tap(find.text('A  •  card').last);
      await tester.pumpAndSettle();
      expect(option, findsNothing);
      expect(find.text('Import 4 photos'), findsOneWidget);
      expect(scans, [p.join(tmp.path, 'B'), p.join(tmp.path, 'A')]);
    });
  });
}
