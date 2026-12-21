// Manual end-to-end check of the ContactSheet "New shoot" flow in the REAL
// app window: open the dialog from the ⋮ menu, build parent / year / shoot /
// Proofs (+ Final), send to a local fake ContactSheet server, then reopen and
// check the folder now points at the created gallery. Not part of CI.
//
// Docker run (Xvfb): see the verify skill. SHOOT_ROOT is a scratch folder,
// SHOTS_DIR receives screenshots.
import 'dart:convert';
import 'dart:io';

import 'package:cullimingo/app/app.dart';
import 'package:cullimingo/core/cache/vips.dart';
import 'package:cullimingo/core/db/database.dart';
import 'package:cullimingo/core/secrets/secret_store.dart';
import 'package:cullimingo/core/settings/app_settings.dart';
import 'package:cullimingo/features/cull/presentation/cull_providers.dart';
import 'package:cullimingo/features/cull/presentation/widgets/photo_cell.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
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

Future<void> tapText(WidgetTester tester, String text, {bool last = false}) {
  final f = last ? find.text(text).last : find.text(text);
  return tester.ensureVisible(f).then((_) async {
    await settle(tester, 300);
    await tester.tap(f);
    await settle(tester, 600);
  });
}

/// A stateful fake ContactSheet: lists its tree, creates galleries (kept in
/// the tree) and accepts uploads.
class FakeContactSheet {
  final List<Map<String, Object?>> roots = [
    {
      'id': 'c1',
      'name': 'Acme',
      'share_token': 'tok-c1',
      'children': <Map<String, Object?>>[],
    },
  ];
  final List<Map<String, dynamic>> created = [];
  final List<String> uploadedInto = [];
  late HttpServer server;

  String get baseUrl => 'http://127.0.0.1:${server.port}';

  Map<String, Object?>? _find(List<Map<String, Object?>> level, String id) {
    for (final g in level) {
      if (g['id'] == id) return g;
      final hit = _find(g['children']! as List<Map<String, Object?>>, id);
      if (hit != null) return hit;
    }
    return null;
  }

  Future<void> start() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((req) async {
      final res = req.response..headers.contentType = ContentType.json;
      final path = req.uri.path;
      if (req.method == 'GET' && path == '/api/galleries') {
        res.write(jsonEncode(roots));
      } else if (req.method == 'POST' && path == '/api/galleries') {
        final body =
            jsonDecode(await utf8.decoder.bind(req).join())
                as Map<String, dynamic>;
        created.add(body);
        final id = 'g${created.length}';
        final gallery = <String, Object?>{
          'id': id,
          'name': body['name'],
          'share_token': 'tok-$id',
          'parent_id': body['parent_id'],
          'children': <Map<String, Object?>>[],
        };
        final parent = body['parent_id'] as String?;
        if (parent == null) {
          roots.add(gallery);
        } else {
          (_find(roots, parent)!['children']! as List<Map<String, Object?>>)
              .add(gallery);
        }
        res
          ..statusCode = 201
          ..write(jsonEncode(gallery));
      } else if (req.method == 'POST' && path.endsWith('/images')) {
        await req.drain<void>();
        uploadedInto.add(path.split('/')[3]);
        res
          ..statusCode = 201
          ..write(
            jsonEncode([
              {
                'id': 'i1',
                'original_filename': 'a.jpg',
                'processing_status': 'done',
              },
            ]),
          );
      } else {
        res.statusCode = 404;
      }
      await res.close();
    });
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('ContactSheet New shoot: build, send, reopen on the gallery', (
    tester,
  ) async {
    Directory(shotsDir).createSync(recursive: true);
    Vips.warmUpProcess();

    final cs = FakeContactSheet();
    await cs.start();
    await (await AppSettings.load()).setContactSheetBaseUrl(cs.baseUrl);

    final shoot = Directory(
      p.join(
        Platform.environment['SHOOT_ROOT'] ?? '/shoots',
        '2026-12-21 Smith_Wedding',
      ),
    )..createSync(recursive: true);
    for (var i = 1; i <= 2; i++) {
      final image = img.Image(width: 640, height: 420);
      img.fill(image, color: img.ColorRgb8(60 * i, 120, 40));
      File(
        p.join(shoot.path, 'DSC_000$i.JPG'),
      ).writeAsBytesSync(img.encodeJpg(image));
    }

    final db = AppDatabase(NativeDatabase.memory());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          secretStoreProvider.overrideWithValue(
            InMemorySecretStore({contactSheetTokenKey: 'cs_pat_test'}),
          ),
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
    await settle(tester);

    Future<void> openDialog() async {
      await tester.tap(find.byTooltip('More'));
      await settle(tester, 600);
      await tapText(tester, 'ContactSheet…');
      await pumpUntil(tester, find.text('New shoot'));
      await settle(tester, 1000);
    }

    // 1. Nothing selected: the dialog warns and offers "Send all 2".
    await openDialog();
    expect(find.text('Send all 2'), findsOneWidget);
    await tapText(tester, 'New shoot');
    await shot(tester, 'cs-1-new-shoot');

    // 2. Parent Acme; shoot name from the folder; Proofs by default.
    await tester.tap(find.byType(DropdownButton<String>));
    await settle(tester, 600);
    await tester.tap(find.text('Acme').last);
    await settle(tester, 600);
    expect(find.text('Smith Wedding  ·  new'), findsOneWidget);
    expect(
      find.text('Proofs  ·  new  ·  upload here · Review'),
      findsOneWidget,
    );
    await shot(tester, 'cs-2-parent-acme');

    // 3. Layout: also create Final.
    await tapText(tester, 'Change', last: true);
    await tester.enterText(
      find.byWidgetPredicate(
        (w) =>
            w is TextField &&
            w.decoration?.hintText == 'Optional, comma-separated, e.g. Final',
      ),
      'Final',
    );
    await settle(tester, 600);
    expect(find.text('Final  ·  new'), findsOneWidget);
    await shot(tester, 'cs-3-layout-open');

    // 4. Send: the levels are created, the upload goes into Proofs.
    await tapText(tester, 'Send all 2');
    await pumpUntil(
      tester,
      find.textContaining('Sent 2 photo(s) to ContactSheet'),
      timeout: const Duration(seconds: 60),
    );
    await shot(tester, 'cs-4-sent');
    final year = '${DateTime.now().year}';
    expect(cs.created, [
      {'name': year, 'parent_id': 'c1'},
      {'name': 'Smith Wedding', 'parent_id': 'g1'},
      {'name': 'Proofs', 'parent_id': 'g2', 'mode': 'collaboration'},
      {'name': 'Final', 'parent_id': 'g2'},
    ]);
    expect(cs.uploadedInto.toSet(), {'g3'});
    expect(find.text('Copy link'), findsOneWidget);

    // 5. Reopen: the folder is linked, so the dialog shows its gallery (and
    // the tree is open down to it); Pull offers the mark filter.
    await settle(tester);
    await openDialog();
    expect(
      find.text('Into: Acme / $year / Smith Wedding / Proofs'),
      findsOneWidget,
    );
    await shot(tester, 'cs-5-reopen-linked');
    await tapText(tester, 'Pull marks');
    expect(
      find.text('From: Acme / $year / Smith Wedding / Proofs'),
      findsOneWidget,
    );
    expect(find.text('All marked'), findsOneWidget);
    await shot(tester, 'cs-6-pull');
    await tapText(tester, 'Cancel');
    await cs.server.close(force: true);
  });
}
