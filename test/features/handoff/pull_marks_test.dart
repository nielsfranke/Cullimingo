import 'package:cullimingo/features/handoff/domain/cs_models.dart';
import 'package:cullimingo/features/handoff/domain/pull_marks.dart';
import 'package:cullimingo/shared/models/cull_marks.dart';
import 'package:flutter_test/flutter_test.dart';

CsImageMark _mark(
  String filename, {
  int rating = 0,
  String color = 'none',
  int likes = 0,
}) => CsImageMark(
  id: filename,
  filename: filename,
  rating: rating,
  colorFlag: color,
  likes: likes,
);

void main() {
  const photos = [
    (id: 1, path: '/shoot/_AIV9551.ARW'),
    (id: 2, path: '/shoot/_AIV9552.ARW'),
    (id: 3, path: '/shoot/_AIV9553.ARW'),
  ];

  group('csColorToLabel', () {
    test('maps the four client colours', () {
      expect(csColorToLabel('red'), ColorLabel.red);
      expect(csColorToLabel('yellow'), ColorLabel.yellow);
      expect(csColorToLabel('green'), ColorLabel.green);
      expect(csColorToLabel('blue'), ColorLabel.blue);
    });
    test('none/unknown → null', () {
      expect(csColorToLabel('none'), isNull);
      expect(csColorToLabel('purple'), isNull);
    });
  });

  group('resolvePulledMarks', () {
    test('matches by basename ignoring extension (JPEG proof → RAW)', () {
      final out = resolvePulledMarks([
        _mark('_AIV9551.jpg', rating: 5),
      ], photos);
      expect(out, hasLength(1));
      expect(out.single.photoId, 1);
      expect(out.single.rating, 5);
      expect(out.single.color, isNull);
    });

    test('rating 0 does not clobber (null), colour maps', () {
      final out = resolvePulledMarks([
        _mark('_AIV9552.ARW', color: 'green'),
      ], photos);
      expect(out.single.photoId, 2);
      expect(out.single.rating, isNull);
      expect(out.single.color, ColorLabel.green);
    });

    test('a like alone still resolves (for selection) with no marks', () {
      final out = resolvePulledMarks([_mark('_AIV9553.ARW', likes: 1)], photos);
      expect(out.single.photoId, 3);
      expect(out.single.rating, isNull);
      expect(out.single.color, isNull);
    });

    test('untouched photos (no rating/colour/like) are skipped', () {
      final out = resolvePulledMarks([_mark('_AIV9551.ARW')], photos);
      expect(out, isEmpty);
    });

    test('unmatched filenames are ignored', () {
      final out = resolvePulledMarks([
        _mark('_OTHER0001.jpg', rating: 4),
      ], photos);
      expect(out, isEmpty);
    });

    test('clamps an out-of-range rating', () {
      final out = resolvePulledMarks([
        _mark('_AIV9551.ARW', rating: 9),
      ], photos);
      expect(out.single.rating, 5);
    });

    test('a colour filter keeps just that colour', () {
      final out = resolvePulledMarks(
        [
          _mark('_AIV9551.ARW', color: 'green', rating: 3),
          _mark('_AIV9552.ARW', color: 'red'),
          _mark('_AIV9553.ARW', rating: 5),
        ],
        photos,
        filter: PullFilter.green,
      );
      expect(out.single.photoId, 1);
      expect(out.single.rating, 3);
    });

    test('liked and rated filters', () {
      final marks = [
        _mark('_AIV9551.ARW', color: 'green'),
        _mark('_AIV9552.ARW', likes: 1),
        _mark('_AIV9553.ARW', rating: 4),
      ];
      expect(
        resolvePulledMarks(
          marks,
          photos,
          filter: PullFilter.liked,
        ).map((m) => m.photoId),
        [2],
      );
      expect(
        resolvePulledMarks(
          marks,
          photos,
          filter: PullFilter.rated,
        ).map((m) => m.photoId),
        [3],
      );
      expect(PullFilter.parse('blue'), PullFilter.blue);
      expect(PullFilter.parse('nope'), PullFilter.all);
    });

    test('uploaded paths narrow a name shared across sub-folders', () {
      const nested = [
        (id: 1, path: '/shoot/a/DSC_0001.CR3'),
        (id: 2, path: '/shoot/a/DSC_0001.JPG'),
        (id: 3, path: '/shoot/b/DSC_0001.CR3'),
      ];
      final marks = [_mark('DSC_0001.jpg', color: 'green')];
      // Without a record every same-named photo gets it (as before).
      expect(resolvePulledMarks(marks, nested), hasLength(3));
      // With one, only the uploaded folder — RAW+JPEG twins there both.
      final out = resolvePulledMarks(
        marks,
        nested,
        uploadedPaths: {'/shoot/a/DSC_0001.CR3'},
      );
      expect([for (final m in out) m.photoId], [1, 2]);
      // A record that points elsewhere is a contradiction: skipped, and said.
      final skipped = <String>[];
      expect(
        resolvePulledMarks(
          marks,
          nested,
          uploadedPaths: {'/elsewhere/DSC_0001.CR3'},
          skipped: skipped,
        ),
        isEmpty,
      );
      expect(skipped, ['DSC_0001.jpg']);
    });

    test('a single same-named photo in another folder is not marked', () {
      // Only /shoot/a was uploaded; the b tab has its own DSC_0001.
      const onlyB = [(id: 3, path: '/shoot/b/DSC_0001.CR3')];
      final skipped = <String>[];
      expect(
        resolvePulledMarks(
          [_mark('DSC_0001.jpg', rating: 4)],
          onlyB,
          uploadedPaths: {'/shoot/a/DSC_0001.CR3'},
          skipped: skipped,
        ),
        isEmpty,
      );
      expect(skipped, hasLength(1));
      // A name the record doesn't know still matches by name.
      expect(
        resolvePulledMarks(
          [_mark('DSC_0002.jpg', rating: 4)],
          [(id: 4, path: '/shoot/b/DSC_0002.CR3')],
          uploadedPaths: {'/shoot/a/DSC_0001.CR3'},
        ),
        hasLength(1),
      );
    });
  });

  test('a tab spelled composed matches uploads from the decomposed path', () {
    const decomposed = '/Shoots/Mu\u0308ller';
    const composed = '/Shoots/M\u00fcller';
    final skipped = <String>[];
    final resolved = resolvePulledMarks(
      const [
        CsImageMark(
          id: 'i1',
          filename: 'DSC_0001.jpg',
          rating: 4,
          colorFlag: 'none',
          likes: 0,
        ),
      ],
      [(id: 1, path: '$composed/DSC_0001.NEF')],
      uploadedPaths: {'$decomposed/DSC_0001.NEF'},
      skipped: skipped,
    );
    expect(skipped, isEmpty);
    expect(resolved, hasLength(1));
  });
}
