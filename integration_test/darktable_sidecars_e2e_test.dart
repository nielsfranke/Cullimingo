// Manual end-to-end verification of GitHub #35 on Linux: with Settings →
// darktable on, cull keys on RAW files write darktable's `IMG.ARW.xmp` in its
// dialect. Launches the REAL app window and drives it with real key events.
// Not part of CI.
//
// Docker run (Xvfb): see the verify skill; RAW_SAMPLE points at a RAW file,
// SHOOT_ROOT at a scratch folder, SHOTS_DIR at a mounted screenshot folder.
import 'dart:io';

import 'package:cullimingo/app/app.dart';
import 'package:cullimingo/core/cache/vips.dart';
import 'package:cullimingo/core/db/database.dart';
import 'package:cullimingo/features/cull/presentation/cull_providers.dart';
import 'package:cullimingo/features/cull/presentation/widgets/photo_cell.dart';
import 'package:cullimingo/features/metadata/data/xmp_codec.dart';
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

  testWidgets('#35 darktable sidecars from real cull keys', (tester) async {
    Directory(shotsDir).createSync(recursive: true);
    Vips.warmUpProcess();

    final shoot = Directory(
      p.join(Platform.environment['SHOOT_ROOT'] ?? '/shoots', 'dtshoot'),
    )..createSync(recursive: true);
    final sample = File(Platform.environment['RAW_SAMPLE']!);
    final a = p.join(shoot.path, 'A.ARW');
    final b = p.join(shoot.path, 'B.ARW');
    sample
      ..copySync(a)
      ..copySync(b);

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
    await settle(tester, 3000);

    // A: 3 stars + green. B: reject.
    await tester.tap(find.byType(PhotoCell).at(0));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.digit3);
    await settle(tester, 300);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit8);
    await settle(tester, 300);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyX);
    await settle(tester, 2500); // sidecar writes are debounced
    await shot(tester, 'dt-1-marked');

    final aXmp = File('$a.xmp');
    final bXmp = File('$b.xmp');
    expect(aXmp.existsSync(), isTrue);
    expect(bXmp.existsSync(), isTrue);
    expect(File(p.join(shoot.path, 'A.xmp')).existsSync(), isFalse);
    final aText = aXmp.readAsStringSync();
    final bText = bXmp.readAsStringSync();
    // Manual run: the packets are the evidence, so show them in the log.
    // ignore: avoid_print
    print('A.ARW.xmp:\n$aText\nB.ARW.xmp:\n$bText');
    expect(aText, contains('xmp:Rating="3"'));
    expect(aText, contains('darktable:colorlabels'));
    expect(aText, isNot(contains('xmp:Label')));
    expect(bText, contains('xmp:Rating="-1"'));
    final aBack = decodeXmp(aText);
    expect(aBack.color, ColorLabel.green);
    expect(decodeXmp(bText).flag, PickFlag.reject);

    // The settings dialog shows the option.
    await tester.tap(find.byTooltip('Settings'));
    await settle(tester, 800);
    final option = find.text('Write sidecars the way darktable reads them');
    await tester.ensureVisible(option);
    await settle(tester, 500);
    await shot(tester, 'dt-2-settings');
    expect(option, findsOneWidget);
  });
}
