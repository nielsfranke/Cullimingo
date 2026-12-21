import 'package:cullimingo/features/handoff/domain/cs_models.dart';
import 'package:cullimingo/features/handoff/domain/gallery_path.dart';
import 'package:flutter_test/flutter_test.dart';

CsGallery _g(
  String id,
  String name, {
  List<CsGallery> children = const [],
  int images = 0,
}) => CsGallery(
  id: id,
  name: name,
  shareToken: 'tok-$id',
  imageCount: images,
  children: children,
);

void main() {
  // perfecthome / 2026 / Musterstrasse 12 / {unbearbeitet zur Auswahl}
  final tree = [
    _g(
      'c1',
      'perfecthome',
      children: [
        _g(
          'y26',
          '2026',
          children: [
            _g(
              'j1',
              'Musterstrasse 12',
              children: [_g('s1', 'unbearbeitet zur Auswahl', images: 40)],
            ),
          ],
        ),
      ],
    ),
    _g('c2', 'Other client'),
  ];

  group('resolveGalleryPath', () {
    test('finds existing levels case- and space-insensitively', () {
      final steps = resolveGalleryPath(tree, [
        ' 2026',
        'musterstrasse  12',
      ], parentId: 'c1');
      expect(steps, hasLength(2));
      expect((steps[0] as ExistingStep).gallery.id, 'y26');
      expect((steps[1] as ExistingStep).gallery.id, 'j1');
    });

    test('everything below a missing level is missing', () {
      final steps = resolveGalleryPath(tree, [
        '2027',
        'Musterstrasse 12',
      ], parentId: 'c1');
      expect(steps[0], isA<MissingStep>());
      expect(steps[1], isA<MissingStep>());
      expect(steps[1].name, 'Musterstrasse 12');
    });

    test('matches only among the siblings of each level', () {
      // "Musterstrasse 12" exists, but not directly under the client.
      final steps = resolveGalleryPath(tree, [
        'Musterstrasse 12',
      ], parentId: 'c1');
      expect(steps.single, isA<MissingStep>());
    });

    test('stops at an ambiguous level instead of guessing', () {
      final dup = [
        _g('a', 'perfecthome'),
        _g('b', 'PerfectHome'),
      ];
      final steps = resolveGalleryPath(dup, ['perfecthome', '2026']);
      expect(steps, hasLength(1));
      expect((steps.single as AmbiguousStep).matches, hasLength(2));
    });

    test('an unknown parent makes every level missing', () {
      final steps = resolveGalleryPath(tree, ['2026'], parentId: 'gone');
      expect(steps.single, isA<MissingStep>());
    });
  });

  test('findGallery and galleryPathNames search the whole tree', () {
    expect(findGallery(tree, 's1')!.imageCount, 40);
    expect(findGallery(tree, 'nope'), isNull);
    expect(galleryPathNames(tree, 's1'), [
      'perfecthome',
      '2026',
      'Musterstrasse 12',
      'unbearbeitet zur Auswahl',
    ]);
  });

  group('suggestJobYear', () {
    test('takes the most common capture year', () {
      final year = suggestJobYear([
        DateTime(2025, 12, 30),
        DateTime(2025, 12, 30),
        DateTime(2026, 1, 2),
        null,
      ], DateTime(2026, 1, 10));
      expect(year, 2025);
    });

    test('falls back to now without dates', () {
      expect(suggestJobYear([null], DateTime(2026, 5)), 2026);
    });
  });

  test('suggestJobName drops a leading date and separators', () {
    expect(suggestJobName('2026-12-21 Musterstrasse_12'), 'Musterstrasse 12');
    expect(suggestJobName('20261221_Hauptweg 3'), 'Hauptweg 3');
    expect(suggestJobName('Seeblick 7'), 'Seeblick 7');
  });
}
