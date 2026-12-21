// Manual end-to-end check of AI access (MCP) in the REAL app window: the app
// starts its MCP server from settings, and this test talks to it over HTTP
// like Claude Code would — open two folders, pull client marks into the
// linked one, then upload with the in-app approval against a local fake
// ContactSheet server. Not part of CI.
//
// Docker run (Xvfb): see the verify skill. SHOOT_ROOT is a scratch folder,
// SHOTS_DIR receives screenshots.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cullimingo/app/app.dart';
import 'package:cullimingo/core/cache/vips.dart';
import 'package:cullimingo/core/db/database.dart';
import 'package:cullimingo/core/secrets/secret_store.dart';
import 'package:cullimingo/features/automation/presentation/mcp_controller.dart';
import 'package:cullimingo/features/cull/presentation/cull_providers.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as p;
// Test-only transitive deps (via path_provider) for mocking the platform.
// ignore: depend_on_referenced_packages
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
// Test-only transitive dep (via path_provider) for the mock mixin.
// ignore: depend_on_referenced_packages
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

final String shotsDir = Platform.environment['SHOTS_DIR'] ?? '/tmp/shots';
const int mcpPort = 47391;
const String mcpToken = 'cm_mcp_test_key';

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

Future<void> settle(WidgetTester tester, [int ms = 1500]) async {
  for (var i = 0; i < ms ~/ 100; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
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

/// Points the app's support folder (settings.json, …) at a scratch dir, so
/// the test never touches the real settings of whoever runs it; every other
/// location stays the platform's.
class _ScratchSupportDir extends PathProviderPlatform
    with MockPlatformInterfaceMixin {
  _ScratchSupportDir(this.real, this.dir);
  final PathProviderPlatform real;
  final String dir;
  @override
  Future<String?> getApplicationSupportPath() async => dir;
  @override
  Future<String?> getTemporaryPath() => real.getTemporaryPath();
  @override
  Future<String?> getApplicationCachePath() => real.getApplicationCachePath();
  @override
  Future<String?> getApplicationDocumentsPath() =>
      real.getApplicationDocumentsPath();
  @override
  Future<String?> getLibraryPath() => real.getLibraryPath();
  @override
  Future<String?> getDownloadsPath() => real.getDownloadsPath();
}

/// Fake ContactSheet: a gallery tree, creates, uploads and client marks.
class FakeContactSheet {
  final List<Map<String, Object?>> roots = [
    {
      'id': 'c1',
      'name': 'Acme',
      'share_token': 'tok-c1',
      'children': <Map<String, Object?>>[
        {
          'id': 'y26',
          'name': '2026',
          'share_token': 'tok-y26',
          'children': <Map<String, Object?>>[
            {
              'id': 'p1',
              'name': 'Proofs',
              'share_token': 'tok-p1',
              'children': <Map<String, Object?>>[],
            },
          ],
        },
      ],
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
      } else if (req.method == 'GET' && path == '/api/public/g/tok-p1/images') {
        res.write(
          jsonEncode([
            {
              'id': 'i1',
              'original_filename': 'DSC_0001.JPG',
              'rating': 0,
              'color_flag': 'green',
              'likes': 0,
            },
            {
              'id': 'i2',
              'original_filename': 'DSC_0002.JPG',
              'rating': 0,
              'color_flag': 'none',
              'likes': 0,
            },
          ]),
        );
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
                'id': 'u1',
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

  testWidgets('MCP: tabs, pull into the linked folder, approved upload', (
    tester,
  ) async {
    Directory(shotsDir).createSync(recursive: true);
    Vips.warmUpProcess();
    final cs = FakeContactSheet();
    await cs.start();

    final root = Platform.environment['SHOOT_ROOT'] ?? '/shoots';
    Directory makeShoot(String name) {
      final dir = Directory(p.join(root, name))..createSync(recursive: true);
      for (var i = 1; i <= 2; i++) {
        final image = img.Image(width: 640, height: 420);
        img.fill(image, color: img.ColorRgb8(50 * i, 90, 140));
        File(
          p.join(dir.path, 'DSC_000$i.JPG'),
        ).writeAsBytesSync(img.encodeJpg(image));
      }
      return dir;
    }

    final linked = makeShoot('2026-12-20 Smith_Wedding');
    final other = makeShoot('2026-12-21 Seeblick_7');

    // Settings: ContactSheet configured, AI access on, the first shoot
    // already uploaded to Acme / 2026 / Proofs.
    final support = Directory.systemTemp.createTempSync('cm_mcp_e2e_support');
    addTearDown(() => support.deleteSync(recursive: true));
    PathProviderPlatform.instance = _ScratchSupportDir(
      PathProviderPlatform.instance,
      support.path,
    );
    File(p.join(support.path, 'settings.json')).writeAsStringSync(
      jsonEncode({
        'csBaseUrl': cs.baseUrl,
        'mcpEnabled': true,
        'mcpPort': mcpPort,
        'contactSheetLinks': {
          linked.path: {
            'galleryId': 'p1',
            'baseUrl': cs.baseUrl,
            'updatedAt': '2026-12-21T10:00:00.000',
          },
        },
      }),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(
            AppDatabase(NativeDatabase.memory()),
          ),
          secretStoreProvider.overrideWithValue(
            InMemorySecretStore({
              contactSheetTokenKey: 'cs_pat_test',
              mcpTokenKey: mcpToken,
            }),
          ),
        ],
        child: const CullimingoApp(),
      ),
    );
    await settle(tester);
    if (find.text('Got it').evaluate().isNotEmpty) {
      await tester.tap(find.text('Got it'));
      await settle(tester, 500);
    }
    final container = ProviderScope.containerOf(
      tester.element(find.byType(CullimingoApp)),
    );
    expect(container.read(mcpControllerProvider).running, isTrue);

    final http = HttpClient();
    var nextId = 0;

    /// Sends one JSON-RPC request while the app keeps pumping frames.
    Future<({int status, Map<String, dynamic>? body})> rpc(
      String method, {
      Map<String, Object?>? params,
      String token = mcpToken,
      bool pump = true,
    }) async {
      final future = () async {
        final req = await http.postUrl(
          Uri.parse('http://127.0.0.1:$mcpPort/mcp'),
        );
        req.headers
          ..set(HttpHeaders.authorizationHeader, 'Bearer $token')
          ..contentType = ContentType.json;
        req.write(
          jsonEncode({
            'jsonrpc': '2.0',
            'id': ++nextId,
            'method': method,
            'params': ?params,
          }),
        );
        final res = await req.close();
        final text = await utf8.decoder.bind(res).join();
        return (
          status: res.statusCode,
          body: res.statusCode == 200
              ? jsonDecode(text) as Map<String, dynamic>
              : null,
        );
      }();
      if (!pump) return future;
      var done = false;
      unawaited(future.whenComplete(() => done = true));
      final end = DateTime.now().add(const Duration(seconds: 60));
      while (!done && DateTime.now().isBefore(end)) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      return future;
    }

    /// Calls a tool; returns (isError, decoded text). Without [pump] the
    /// caller pumps frames meanwhile (e.g. while an approval is open).
    Future<({bool error, Object? value})> callTool(
      String name,
      Map<String, Object?> args, {
      bool pump = true,
    }) async {
      final res = await rpc(
        'tools/call',
        params: {'name': name, 'arguments': args},
        pump: pump,
      );
      final result = res.body!['result'] as Map<String, dynamic>;
      final text =
          ((result['content'] as List).single as Map)['text'] as String;
      final isError = result['isError'] as bool;
      return (error: isError, value: isError ? text : jsonDecode(text));
    }

    Future<({bool error, Object? value})> tool(
      String name, [
      Map<String, Object?> args = const {},
    ]) => callTool(name, args);

    // Handshake and listing; a wrong key is refused.
    final init = await rpc(
      'initialize',
      params: {'protocolVersion': '2025-06-18'},
    );
    expect(
      ((init.body!['result'] as Map)['serverInfo'] as Map)['name'],
      'cullimingo',
    );
    final list = await rpc('tools/list');
    expect(((list.body!['result'] as Map)['tools'] as List).length, 11);
    expect((await rpc('tools/list', token: 'wrong')).status, 401);

    // Open both shoots as tabs; the workspace shows which one is linked.
    expect((await tool('open_folder', {'path': other.path})).error, isFalse);
    expect((await tool('open_folder', {'path': linked.path})).error, isFalse);
    await settle(tester);
    final ws = (await tool('get_workspace')).value! as Map;
    final tabs = (ws['tabs'] as List).cast<Map<String, dynamic>>();
    expect(tabs.length, 2);
    expect(
      tabs.firstWhere(
        (t) => t['folder'] == linked.path,
      )['contactsheet_gallery_id'],
      'p1',
    );
    await shot(tester, 'mcp-1-two-tabs');

    // Loose gallery search with a folder-style name: every word must match,
    // so the year leaves out the bare client gallery.
    final found =
        (await tool('contactsheet_list_galleries', {
              'query': '2026_acme',
            })).value!
            as Map;
    expect(found['total'], 2);

    // Pull into the linked tab (switching to it), green only.
    expect((await tool('open_folder', {'path': other.path})).error, isFalse);
    final pulled = await tool('contactsheet_pull', {
      'folder': linked.path,
      'filter': 'green',
    });
    expect(pulled.error, isFalse, reason: '${pulled.value}');
    expect((pulled.value! as Map)['selected'], 1);
    expect(
      container.read(workspaceProvider).active?.sourcePath,
      linked.path,
    );
    await settle(tester);
    await shot(tester, 'mcp-2-pulled');

    // The unlinked tab has no default gallery.
    final unlinked = await tool('contactsheet_pull', {'folder': other.path});
    expect(unlinked.error, isTrue);
    expect('${unlinked.value}', contains('not uploaded anywhere'));

    // Upload both photos of the open tab to a new path: the app asks first.
    final photos =
        ((await tool('list_photos')).value! as Map)['photos'] as List;
    final ids = [for (final e in photos) (e as Map)['id']];
    // Not pumping inside: the test pumps while the approval is open.
    final sendFuture = callTool('contactsheet_send', {
      'photo_ids': ids,
      'gallery_path': ['Acme', '2026', 'Seeblick 7', 'Proofs'],
    }, pump: false);
    await pumpUntil(tester, find.text('Upload 2'));
    expect(find.text('To: Acme / 2026 / Seeblick 7 / Proofs'), findsOneWidget);
    await shot(tester, 'mcp-3-approval');
    await tester.tap(find.text('Upload 2'));
    await settle(tester, 500);
    final sent = await sendFuture;
    expect(sent.error, isFalse, reason: '${sent.value}');
    await pumpUntil(
      tester,
      find.textContaining('Sent 2 photo(s) to ContactSheet'),
      timeout: const Duration(seconds: 60),
    );
    expect(cs.created, [
      {'name': 'Seeblick 7', 'parent_id': 'y26'},
      {'name': 'Proofs', 'parent_id': 'g1', 'mode': 'collaboration'},
    ]);
    expect(cs.uploadedInto.toSet(), {'g2'});
    final status = (await tool('contactsheet_status')).value! as Map;
    expect((status['last_contactsheet_result'] as Map)['ok'], isTrue);
    await shot(tester, 'mcp-4-sent');

    http.close(force: true);
    await cs.server.close(force: true);
  });
}
