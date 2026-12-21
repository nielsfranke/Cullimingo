import 'dart:convert';

import 'package:cullimingo/features/handoff/data/contactsheet_client.dart';
import 'package:cullimingo/features/handoff/data/gallery_job.dart';
import 'package:cullimingo/features/handoff/domain/gallery_path.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, Object?> _g(
  String id,
  String name, [
  List<Map<String, Object?>> children = const [],
]) => {'id': id, 'name': name, 'share_token': 'tok-$id', 'children': children};

/// A fake ContactSheet: serves [tree] and records every create.
({ContactSheetClient client, List<Map<String, dynamic>> created}) _server(
  List<Map<String, Object?>> tree,
) {
  final created = <Map<String, dynamic>>[];
  final client = ContactSheetClient(
    baseUrl: 'https://cs.example.com',
    token: 't',
    client: MockClient((req) async {
      if (req.method == 'GET') return http.Response(jsonEncode(tree), 200);
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      created.add(body);
      final id = 'new${created.length}';
      return http.Response(
        jsonEncode({
          'id': id,
          'name': body['name'],
          'share_token': 'tok-$id',
          'parent_id': body['parent_id'],
        }),
        201,
      );
    }),
  );
  return (client: client, created: created);
}

const _plan = GalleryJobPlan(
  parentId: 'c1',
  year: '2026',
  jobName: 'Musterstrasse 12',
  uploadInto: 'unbearbeitet zur Auswahl',
  siblings: ['bearbeitet'],
);

void main() {
  test(
    'creates the missing levels; the upload target in Review mode',
    () async {
      final s = _server([
        _g('c1', 'perfecthome', [_g('y26', '2026')]),
      ]);

      final target = await ensureJobGalleries(s.client, _plan);

      expect(s.created, [
        {'name': 'Musterstrasse 12', 'parent_id': 'y26'},
        {
          'name': 'unbearbeitet zur Auswahl',
          'parent_id': 'new1',
          'mode': 'collaboration',
        },
        {'name': 'bearbeitet', 'parent_id': 'new1'},
      ]);
      expect(target.id, 'new2');
      expect(target.shareToken, 'tok-new2');
    },
  );

  test('reuses an existing job and only adds what is missing', () async {
    final s = _server([
      _g('c1', 'perfecthome', [
        _g('y26', '2026', [
          _g('j1', 'musterstrasse 12', [
            _g('s1', 'Unbearbeitet zur Auswahl'),
          ]),
        ]),
      ]),
    ]);

    final target = await ensureJobGalleries(s.client, _plan);

    expect(target.id, 's1');
    expect(s.created, [
      {'name': 'bearbeitet', 'parent_id': 'j1'},
    ]);
  });

  test('an ambiguous level fails before anything is created', () async {
    final s = _server([
      _g('c1', 'perfecthome', [_g('a', '2026'), _g('b', '2026 ')]),
    ]);

    await expectLater(
      ensureJobGalleries(s.client, _plan),
      throwsA(isA<ContactSheetException>()),
    );
    expect(s.created, isEmpty);
  });

  test('a vanished parent gallery is an error', () async {
    final s = _server([_g('other', 'Other')]);
    await expectLater(
      ensureJobGalleries(s.client, _plan),
      throwsA(isA<ContactSheetException>()),
    );
    expect(s.created, isEmpty);
  });

  test('top level, no year, upload straight into the shoot', () async {
    final s = _server([_g('x', 'Other')]);

    final target = await ensureJobGalleries(
      s.client,
      const GalleryJobPlan(jobName: 'Smith Wedding', siblings: ['Final']),
    );

    expect(s.created, [
      {'name': 'Smith Wedding', 'mode': 'collaboration'},
      {'name': 'Final', 'parent_id': 'new1'},
    ]);
    expect(target.id, 'new1');
  });

  test('without review mode the upload gallery inherits its mode', () async {
    final s = _server([_g('c1', 'Acme')]);

    await ensureJobGalleries(
      s.client,
      const GalleryJobPlan(
        parentId: 'c1',
        year: '2026',
        jobName: 'Spring',
        uploadInto: 'Proofs',
        reviewMode: false,
      ),
    );

    expect(s.created, [
      {'name': '2026', 'parent_id': 'c1'},
      {'name': 'Spring', 'parent_id': 'new1'},
      {'name': 'Proofs', 'parent_id': 'new2'},
    ]);
  });
}
