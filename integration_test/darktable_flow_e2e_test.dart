// Manual end-to-end verification of the full Cullimingo ⇄ darktable flow for
// GitHub #35, driven together with a real darktable in a second container
// (see /tmp/dtcheck/dtflow.sh during the session). Not part of CI.
//
// FLOW_DIR: the shared shoot (darktable already imported it). The drive turns
// the darktable option on in the Settings dialog, culls, then writes
// `.step-cull-done` and waits for `.step-darktable-done` before pressing
// Ctrl+R and checking that darktable's changes arrived.
import 'dart:io';

import 'package:cullimingo/app/app.dart';
import 'package:cullimingo/core/cache/vips.dart';
import 'package:cullimingo/core/db/database.dart';
import 'package:cullimingo/core/settings/app_settings.dart';
import 'package:cullimingo/features/cull/presentation/cull_providers.dart';
import 'package:cullimingo/features/cull/presentation/widgets/photo_cell.dart';
import 'package:cullimingo/shared/models/cull_marks.dart';
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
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

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('#35 Cullimingo ⇄ darktable flow', (tester) async {
    Directory(shotsDir).createSync(recursive: true);
    Vips.warmUpProcess();
    final flow = Platform.environment['FLOW_DIR'] ?? '/flow';
    final before = {
      for (final f in Directory(flow).listSync())
        if (f.path.endsWith('.xmp'))
          p.basename(f.path): (f as File).lastModifiedSync(),
    };

    // Open the folder the way the app does it (`_importFolder`), via its own
    // "reopen last folders" startup — not around it, or Refresh has no folder.
    // The darktable option was turned on in an earlier session; main() seeds
    // it from the settings file, which this harness does by hand.
    final settings = await AppSettings.load();
    await settings.setReopenLastFolders(true);
    await settings.setLastFolders([flow]);
    await settings.setDarktableSidecars(true);

    final db = AppDatabase(NativeDatabase.memory());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          darktableSidecarsSeedProvider.overrideWithValue(true),
        ],
        child: const CullimingoApp(),
      ),
    );
    await settle(tester, 1000);
    if (find.text('Got it').evaluate().isNotEmpty) {
      await tester.tap(find.text('Got it'));
      await settle(tester, 500);
    }
    await pumpUntil(tester, find.byType(PhotoCell));
    await settle(tester, 3000);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(CullimingoApp)),
    );
    final importId = container.read(currentImportProvider)!;

    Future<Photo> row(String name) async => (await db.photosForImport(
      importId,
    )).firstWhere((r) => p.basename(r.path) == name);
    Future<String> marks(String name) async {
      final r = await row(name);
      return '$name: ${r.rating}* ${r.flag.name} ${r.colorLabel.name}';
    }

    final names = ['J1.jpg', 'J2.jpg', 'J3.jpg', 'R1.ARW'];
    Future<void> report(String step) async {
      final all = [for (final n in names) await marks(n)];
      // The log is the evidence of this manual run.
      // ignore: avoid_print
      print('CULLIMINGO $step: $all');
    }

    await report('OPENED');
    await shot(tester, 'cm-1-opened');

    Future<void> mark(String name, List<LogicalKeyboardKey> keys) async {
      await tester.tap(find.text(name));
      await tester.pump();
      for (final k in keys) {
        await tester.sendKeyEvent(k);
        await settle(tester, 300);
      }
    }

    await mark('J1.jpg', [LogicalKeyboardKey.digit3]);
    await mark('J2.jpg', [LogicalKeyboardKey.keyX]);
    await mark('J3.jpg', [
      LogicalKeyboardKey.digit5,
      LogicalKeyboardKey.digit6,
    ]);
    await mark('R1.ARW', [
      LogicalKeyboardKey.digit2,
      LogicalKeyboardKey.digit8,
    ]);
    await settle(tester, 3000); // sidecar writes are debounced
    await shot(tester, 'cm-2-culled');
    await report('CULLED');

    // No Lightroom-form sidecar may be written or touched with the option on.
    for (final stem in ['J1.xmp', 'J2.xmp', 'J3.xmp', 'R1.xmp']) {
      final f = File(p.join(flow, stem));
      if (before.containsKey(stem)) {
        expect(f.lastModifiedSync(), before[stem], reason: '$stem touched');
      } else {
        expect(f.existsSync(), isFalse, reason: '$stem created');
      }
    }

    File(p.join(flow, '.step-cull-done')).writeAsStringSync('ok');
    final done = File(p.join(flow, '.step-darktable-done'));
    final end = DateTime.now().add(const Duration(minutes: 25));
    while (!done.existsSync()) {
      if (DateTime.now().isAfter(end)) fail('darktable step never finished');
      await settle(tester, 2000);
    }

    // darktable changed J1 → 4*, un-rejected J2 (1*), J3 red → blue and
    // rejected R1.
    await tester.tap(find.text('J1.jpg'));
    await tester.pump();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyR);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyR);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await pumpUntil(tester, find.textContaining('mark(s) from disk'));
    await shot(tester, 'cm-3-after-refresh');
    await report('AFTER CTRL+R');

    expect((await row('J1.jpg')).rating, 4);
    expect((await row('J2.jpg')).flag, PickFlag.none);
    expect((await row('J2.jpg')).rating, 1);
    expect((await row('J3.jpg')).colorLabel, ColorLabel.blue);
    expect((await row('R1.ARW')).flag, PickFlag.reject);
  });
}
