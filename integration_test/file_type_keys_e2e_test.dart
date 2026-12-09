// Manual end-to-end check of the file-type keys (GitHub #33): U / L / V in
// the REAL app window with real key events, including from the empty
// "No photos match" state, and "JPEG only" while Hide JPEG is on. Not part
// of CI.
//
// Docker run (Xvfb): see the verify skill. SHOOT_ROOT is a scratch folder,
// SHOTS_DIR receives screenshots, CULL_E2E_RAW is a real NEF to copy.
import 'dart:io';

import 'package:cullimingo/app/app.dart';
import 'package:cullimingo/core/cache/vips.dart';
import 'package:cullimingo/core/db/database.dart';
import 'package:cullimingo/features/cull/presentation/cull_providers.dart';
import 'package:cullimingo/features/cull/presentation/widgets/photo_cell.dart';
import 'package:cullimingo/features/filter/presentation/filter_providers.dart';
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as p;

final String shotsDir = Platform.environment['SHOTS_DIR'] ?? '/tmp/shots';

Future<void> shot(WidgetTester tester, String name) async {
  await tester.pump();
  await Future<void>.delayed(const Duration(milliseconds: 300));
  await tester.pump();
  await Process.run('import', [
    '-window',
    'root',
    p.join(shotsDir, '$name.png'),
  ]);
}

Future<void> pumpUntil(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 30),
}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 100));
    if (finder.evaluate().isNotEmpty) return;
  }
  fail('timed out waiting for $finder');
}

Future<void> settle(WidgetTester tester, [int ms = 1500]) async {
  for (var i = 0; i < ms ~/ 100; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> key(WidgetTester tester, LogicalKeyboardKey k) async {
  await tester.sendKeyEvent(k);
  await settle(tester, 500);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('#33 U / L / V file-type keys, also from an empty grid', (
    tester,
  ) async {
    Directory(shotsDir).createSync(recursive: true);
    Vips.warmUpProcess();

    final shoot = Directory(
      p.join(Platform.environment['SHOOT_ROOT'] ?? '/shoots', 'shoot'),
    )..createSync(recursive: true);
    final raw = Platform.environment['CULL_E2E_RAW']!;
    for (var i = 1; i <= 2; i++) {
      File(raw).copySync(p.join(shoot.path, 'DSC_000$i.NEF'));
    }

    final db = AppDatabase(NativeDatabase.memory());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: const CullimingoApp(),
      ),
    );
    await settle(tester, 1000);
    if (find.text('Got it').evaluate().isNotEmpty) {
      await tester.tap(find.text('Got it'));
      await settle(tester, 500);
    }

    final container = ProviderScope.containerOf(
      tester.element(find.byType(CullimingoApp)),
    );
    final repo = container.read(libraryRepositoryProvider);
    final (importId, _) = await repo.findOrCreateImport(shoot.path);
    container
        .read(workspaceProvider.notifier)
        .openImport(
          importId: importId,
          sourcePath: shoot.path,
          label: p.basename(shoot.path),
        );
    await repo.populateImport(importId, shoot.path);
    await pumpUntil(tester, find.byType(PhotoCell));
    expect(find.byType(PhotoCell), findsNWidgets(2));
    await tester.tap(find.byType(PhotoCell).first);
    await settle(tester, 2000);
    await shot(tester, '1-raw-only-shoot');

    // L on a RAW-only shoot: nothing matches.
    await key(tester, LogicalKeyboardKey.keyL);
    expect(find.text('Showing JPEG only'), findsOneWidget);
    expect(find.text('No photos match the current filter'), findsOneWidget);
    expect(find.byType(PhotoCell), findsNothing);
    await shot(tester, '2-jpeg-only-empty');

    // L again from the empty state: back to all.
    await key(tester, LogicalKeyboardKey.keyL);
    expect(find.text('Showing all files'), findsOneWidget);
    expect(find.byType(PhotoCell), findsNWidgets(2));
    await shot(tester, '3-back-to-all');

    // V from the empty state too (JPEG → all).
    await key(tester, LogicalKeyboardKey.keyL);
    expect(find.byType(PhotoCell), findsNothing);
    await key(tester, LogicalKeyboardKey.keyV);
    expect(find.text('Showing all files'), findsOneWidget);
    expect(find.byType(PhotoCell), findsNWidgets(2));

    // U: RAW only keeps both; U again = all.
    await key(tester, LogicalKeyboardKey.keyU);
    expect(find.text('Showing RAW only'), findsOneWidget);
    expect(find.byType(PhotoCell), findsNWidgets(2));
    await key(tester, LogicalKeyboardKey.keyU);
    expect(find.text('Showing all files'), findsOneWidget);

    // Add a JPEG twin, refresh, turn on Hide JPEG: only the RAW shows.
    final jpeg = img.Image(width: 640, height: 420);
    img.fill(jpeg, color: img.ColorRgb8(200, 120, 40));
    File(
      p.join(shoot.path, 'DSC_0001.JPG'),
    ).writeAsBytesSync(img.encodeJpg(jpeg));
    await repo.populateImport(importId, shoot.path);
    await pumpUntil(tester, find.byType(PhotoCell).at(2));
    container
        .read(photoFilterControllerProvider.notifier)
        .toggleHideJpegPairs();
    await settle(tester, 1000);
    expect(find.byType(PhotoCell), findsNWidgets(2));
    await shot(tester, '4-hide-jpeg-on');

    // L with Hide JPEG on: the paired JPEG shows instead of an empty grid.
    await key(tester, LogicalKeyboardKey.keyL);
    expect(find.text('Showing JPEG only'), findsOneWidget);
    expect(find.byType(PhotoCell), findsOneWidget);
    expect(find.text('No photos match the current filter'), findsNothing);
    await shot(tester, '5-jpeg-only-with-hide-jpeg');

    // ignore: avoid_print — the evidence for the report.
    print('E2E-FILE-TYPE-KEYS: ok');
  });
}
