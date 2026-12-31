import 'dart:io';
import 'dart:typed_data';

import 'package:cullimingo/core/db/database.dart';
import 'package:cullimingo/features/export/data/export_encoder.dart';
import 'package:cullimingo/features/library/data/library_repository.dart';
import 'package:cullimingo/features/metadata/data/embedded_xmp.dart';
import 'package:cullimingo/features/metadata/data/iptc_iim.dart';
import 'package:cullimingo/features/metadata/data/jpeg_xmp_writer.dart';
import 'package:cullimingo/features/metadata/data/metadata_repository.dart';
import 'package:cullimingo/features/metadata/data/template_file.dart';
import 'package:cullimingo/features/metadata/data/xmp_codec.dart';
import 'package:cullimingo/features/metadata/data/xmp_merge.dart';
import 'package:cullimingo/features/metadata/data/xmp_sidecar.dart';
import 'package:cullimingo/features/metadata/domain/iptc_core.dart';
import 'package:cullimingo/features/metadata/domain/iptc_template.dart';
import 'package:cullimingo/features/metadata/domain/xmp_data.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

// Keywords with levels, e.g. animals|dogs|chihuahua (GitHub #46).

String _bag(String name, List<String>? values) => values == null
    ? ''
    : '<$name><rdf:Bag>'
          '${values.map((v) => '<rdf:li>$v</rdf:li>').join()}'
          '</rdf:Bag></$name>';

/// A packet as another app writes it.
String _packet({
  List<String>? subject,
  List<String>? hierarchical,
  String extra = '',
  String second = '',
}) =>
    '<x:xmpmeta xmlns:x="adobe:ns:meta/"> '
    '<rdf:RDF xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#"> '
    '<rdf:Description rdf:about="" '
    'xmlns:xmp="http://ns.adobe.com/xap/1.0/" '
    'xmlns:dc="http://purl.org/dc/elements/1.1/" '
    'xmlns:lr="http://ns.adobe.com/lightroom/1.0/" $extra> '
    '${_bag('dc:subject', subject)} '
    '${_bag('lr:hierarchicalSubject', hierarchical)}'
    '</rdf:Description>$second</rdf:RDF></x:xmpmeta>';

const _darktable = 'xmlns:darktable="http://darktable.sf.net/"';

/// The entries of [name] in [packet].
List<String> _entries(String packet, String name) {
  final body = RegExp('<$name>(.*?)</$name>', dotAll: true).firstMatch(packet);
  if (body == null) return const [];
  return [
    for (final li in RegExp(
      '<rdf:li>(.*?)</rdf:li>',
    ).allMatches(body.group(1)!))
      li.group(1)!,
  ];
}

List<String> _subject(String packet) => _entries(packet, 'dc:subject');
List<String> _levels(String packet) =>
    _entries(packet, 'lr:hierarchicalSubject');

void main() {
  group('codec', () {
    test('writes single words to dc:subject and the levels beside it', () {
      const keywords = ['animals|dogs|chihuahua', 'park'];
      final xmp = encodeXmp(const XmpData(keywords: keywords));
      expect(_subject(xmp), ['animals', 'dogs', 'chihuahua', 'park']);
      expect(_levels(xmp), keywords);
      expect(decodeXmp(xmp).keywords, keywords);
    });

    test('plain keywords give the same packet as before', () {
      final xmp = encodeXmp(const XmpData(keywords: ['a', 'b']));
      expect(_subject(xmp), ['a', 'b']);
      expect(xmp, isNot(contains('lightroom')));
    });

    test('reads levels, plus flat words that are no level', () {
      final read = decodeXmp(
        _packet(
          subject: ['animals', 'dogs', 'Dogs', 'park'],
          hierarchical: ['animals|dogs', 'dogs'],
        ),
      );
      expect(read.keywords, ['animals|dogs', 'dogs', 'Dogs', 'park']);
      expect(read.flatKeywords, ['animals', 'dogs', 'Dogs', 'park']);
    });

    test('reads a literal | in dc:subject as levels', () {
      expect(decodeXmp(_packet(subject: ['animals | dogs'])).keywords, [
        'animals|dogs',
      ]);
    });

    test("darktable's own tags never show, a same-named user one does", () {
      final read = decodeXmp(
        _packet(
          subject: ['arw', 'darktable', 'format', 'wedding'],
          hierarchical: ['darktable|format|arw', 'wedding', 'format'],
          extra: _darktable,
        ),
      );
      expect(read.keywords, ['wedding', 'format']);
    });

    test('reads every list a merge would remove', () {
      final packet = _packet(
        hierarchical: ['a|b'],
        second:
            '<rdf:Description rdf:about="" '
            'xmlns:l="http://ns.adobe.com/lightroom/1.0/">'
            '${_bag('l:hierarchicalSubject', ['c|d'])}</rdf:Description>',
      );
      expect(decodeXmp(packet).keywords, ['a|b', 'c|d']);
      final merged = mergeXmp(packet, const XmpData(keywords: ['a|b', 'x']));
      expect(decodeXmp(merged).keywords, ['a|b', 'x']);
      expect(merged, isNot(contains('c|d')));
    });
  });

  group('merge', () {
    final lightroom = _packet(
      subject: ['places', 'zurich'],
      hierarchical: ['places|zurich'],
    );

    test('keepKeywords leaves both fields alone', () {
      final merged = mergeXmp(
        lightroom,
        const XmpData(rating: 3, keywords: ['places', 'zurich']),
        keepKeywords: true,
      );
      expect(_levels(merged), ['places|zurich']);
      expect(_subject(merged), ['places', 'zurich']);
      expect(decodeXmp(merged).rating, 3);
    });

    test('an edit replaces both fields, plain words included', () {
      final merged = mergeXmp(lightroom, const XmpData(keywords: ['zurich']));
      expect(_subject(merged), ['zurich']);
      // darktable reads only this field when it is there.
      expect(_levels(merged), ['zurich']);
    });

    test('removing every keyword leaves no empty field', () {
      for (final packet in [
        lightroom,
        _packet(hierarchical: ['places|zurich']),
      ]) {
        final merged = mergeXmp(packet, const XmpData());
        expect(merged, isNot(contains('<lr:')));
        expect(merged, isNot(contains('<dc:')));
      }
    });

    test("darktable's own tags survive an edit and a removal", () {
      final packet = _packet(
        subject: ['darktable', 'format', 'arw', 'x'],
        hierarchical: ['darktable|format|arw', 'x'],
        extra: _darktable,
      );
      expect(_levels(mergeXmp(packet, const XmpData(keywords: ['a|b']))), [
        'darktable|format|arw',
        'a|b',
      ]);
      expect(_levels(mergeXmp(packet, const XmpData())), [
        'darktable|format|arw',
      ]);
    });

    test('saving an old literal | again takes it out of dc:subject', () {
      final merged = mergeXmp(
        _packet(subject: ['animals | dogs']),
        const XmpData(keywords: ['animals|dogs']),
      );
      expect(_subject(merged), ['animals', 'dogs']);
      expect(_levels(merged), ['animals|dogs']);
    });

    test('writing the same twice changes nothing', () {
      const data = XmpData(
        rating: 2,
        keywords: ['animals|dogs', 'x'],
        iptc: IptcCore(caption: 'c'),
      );
      final once = mergeXmp(lightroom, data);
      expect(mergeXmp(once, data), once);
    });
  });

  test('IIM and templates', () {
    const keywords = ['animals|dogs', 'animals|cats'];
    final iim = String.fromCharCodes(
      buildIptcIim(const XmpData(keywords: keywords)),
    );
    expect(iim, isNot(contains('|')));
    expect('animals'.allMatches(iim), hasLength(1));

    final file = templateToXmpSource(const IptcTemplate(keywords: keywords));
    expect(templateFromXmpSource(file).keywords, keywords);

    // A variable can expand to nothing.
    final out = applyTemplate(
      const IptcCore(),
      const [],
      const IptcTemplate(keywords: ['Kameras | ', 'a | b', '']),
    );
    expect(out.keywords, ['Kameras', 'a|b']);
  });

  test('an export too big for the levels keeps the rest', () {
    final keywords = [
      for (var i = 0; i < 1100; i++) 'group|keyword number ${1000 + i}',
    ];
    final source = Uint8List.fromList(
      img.encodeJpg(img.Image(width: 8, height: 8)),
    );
    final out = renderExportBytes(
      source,
      longEdge: 8,
      quality: 90,
      meta: XmpData(rating: 4, keywords: keywords),
    )!;
    final text = String.fromCharCodes(out);
    expect(text, contains('xmp:Rating="4"'));
    expect(text, contains('keyword number 1000'));
    expect(text, isNot(contains('hierarchicalSubject')));
  });

  group('files and database', () {
    late AppDatabase db;
    late MetadataRepository meta;
    late Directory tmp;
    late int importId;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      meta = MetadataRepository(db);
      tmp = await Directory.systemTemp.createTemp('cullimingo_levels');
      importId = await db.createImport(sourcePath: tmp.path);
    });

    tearDown(() async {
      await db.close();
      await tmp.delete(recursive: true);
    });

    String path(String name) => p.join(tmp.path, name);
    Future<Photo> row(int id) async => (await db.photoById(id))!;
    String sidecar(String name) => File(path(name)).readAsStringSync();

    /// Adds a photo as a version before 1.31 left it, unless [old] is false.
    Future<int> add(
      String name, {
      List<String> keywords = const [],
      bool old = true,
      bool pending = false,
      String? embedded,
      String? xmp,
    }) async {
      var bytes = img.encodeJpg(img.Image(width: 8, height: 8));
      if (embedded != null) bytes = embedXmpInJpeg(bytes, embedded);
      File(path(name)).writeAsBytesSync(bytes);
      if (xmp != null) File(stemSidecarPath(path(name))).writeAsStringSync(xmp);
      await db.insertPhotos([
        PhotosCompanion.insert(
          importId: Value(importId),
          path: path(name),
          mtime: DateTime(2026, 6),
          keywords: Value(keywords),
          keywordsEdited: Value(old ? null : false),
          marksMtime: Value(pending ? DateTime(2026, 6) : null),
          xmpMtime: Value(await readSidecarMtime(path(name))),
        ),
      ]);
      return (await db.photosForImport(
        importId,
      )).singleWhere((ph) => ph.path == path(name)).id;
    }

    test('rating an old row keeps the levels and learns them', () async {
      final id = await add(
        'a.jpg',
        keywords: ['animals', 'dogs'],
        xmp: _packet(
          subject: ['animals', 'dogs'],
          hierarchical: ['animals|dogs'],
        ),
      );
      await db.setRating(id, 4);
      await meta.writeSidecarForPhoto(id);
      expect(_levels(sidecar('a.xmp')), ['animals|dogs']);
      expect((await row(id)).keywords, ['animals|dogs']);
      expect((await readSidecar(path('a.jpg')))!.rating, 4);
    });

    test('levels without any flat words are found by the sync', () async {
      final id = await add(
        'a.jpg',
        xmp: _packet(hierarchical: ['places|zurich']),
      );
      await meta.syncSidecarsFromDisk(importId);
      expect((await row(id)).keywords, ['places|zurich']);
    });

    test('and by the sync inside a JPEG without a sidecar', () async {
      final id = await add(
        'a.jpg',
        keywords: ['animals', 'dogs'],
        embedded: _packet(
          subject: ['animals', 'dogs'],
          hierarchical: ['animals|dogs'],
        ),
      );
      await meta.syncSidecarsFromDisk(importId);
      expect((await row(id)).keywords, ['animals|dogs']);
      expect((await row(id)).keywordsEdited, isFalse);
    });

    test('a flat sidecar from an old version gets them back', () async {
      final id = await add(
        'a.jpg',
        keywords: ['animals', 'dogs'],
        embedded: _packet(
          subject: ['animals', 'dogs'],
          hierarchical: ['animals|dogs'],
        ),
        xmp: encodeXmp(const XmpData(keywords: ['animals', 'dogs'])),
      );
      await meta.syncSidecarsFromDisk(importId);
      expect((await row(id)).keywords, ['animals|dogs']);
      await meta.writeSidecarForPhoto(id);
      expect(_levels(sidecar('a.xmp')), ['animals|dogs']);
      expect((await row(id)).keywordsEdited, isFalse);
    });

    test('an old edit that never reached the file is not lost', () async {
      final id = await add(
        'a.jpg',
        keywords: ['cat'],
        pending: true,
        xmp: _packet(
          subject: ['animals', 'dogs'],
          hierarchical: ['animals|dogs'],
        ),
      );
      await meta.writeSidecarForPhoto(id);
      // Nor is what the file has: who is right can't be told.
      expect((await row(id)).keywords, ['animals|dogs', 'cat']);
      expect((await readSidecar(path('a.jpg')))!.keywords, [
        'animals|dogs',
        'cat',
      ]);
    });

    test('a photo that is not there stays marked for reading', () async {
      final id = await add('a.jpg', keywords: ['animals']);
      File(path('a.jpg')).deleteSync();
      await meta.withKeywordLevels([await row(id)]);
      expect((await row(id)).keywordsEdited == null, isTrue);
      expect((await row(id)).keywords, ['animals']);
    });

    test('removing all keywords, or the levels, reaches the file', () async {
      final id = await add(
        'a.jpg',
        xmp: _packet(hierarchical: ['animals|dogs']),
      );
      await meta.syncSidecarsFromDisk(importId);
      await db.setKeywords(id, ['animals', 'dogs']);
      await meta.writeSidecarForPhoto(id);
      expect(_levels(sidecar('a.xmp')), ['animals', 'dogs']);
      await db.setKeywords(id, []);
      await meta.writeSidecarForPhoto(id);
      expect((await readSidecar(path('a.jpg')))!.keywords, isEmpty);
    });

    test('a failed keyword write is repeated by the next one', () async {
      final id = await add('a.jpg', old: false, xmp: _packet(subject: ['old']));
      await db.setKeywords(id, ['a|b']);
      // A folder in the way of the temp file makes the write fail.
      final block = Directory('${path('a.xmp')}.culltmp')..createSync();
      File(p.join(block.path, 'x')).writeAsStringSync('');
      await meta.writeSidecarForPhoto(id);
      expect((await row(id)).keywordsEdited, isTrue);
      block.deleteSync(recursive: true);

      await db.setRating(id, 2);
      await meta.writeSidecarForPhoto(id);
      expect((await readSidecar(path('a.jpg')))!.keywords, ['a|b']);
      expect((await row(id)).keywordsEdited, isFalse);
    });

    test('a rating adopts keywords another app wrote meanwhile', () async {
      final id = await add(
        'a.jpg',
        old: false,
        keywords: ['x'],
        xmp: _packet(subject: ['a', 'b'], hierarchical: ['a|b']),
      );
      await db.setRating(id, 5);
      await meta.writeSidecarForPhoto(id);
      expect((await readSidecar(path('a.jpg')))!.keywords, ['a|b']);
      expect((await row(id)).keywords, ['a|b']);
      expect((await row(id)).rating, 5);
    });

    test('embedding a rating leaves other keywords in the JPEG', () async {
      final embedding = MetadataRepository(db, embedInJpeg: () => true);
      final id = await add(
        'a.jpg',
        old: false,
        keywords: ['Hund'],
        embedded: _packet(
          subject: ['Tiere', 'Katze'],
          hierarchical: ['Tiere|Katze'],
        ),
        xmp: _packet(subject: ['Hund']),
      );
      await db.setRating(id, 3);
      await embedding.writeSidecarForPhoto(id);
      var image = (await readEmbeddedXmp(path('a.jpg')))!;
      expect(image.keywords, ['Tiere|Katze']);
      expect(image.rating, 3);

      await db.setKeywords(id, ['Hund|Mops']);
      await embedding.writeSidecarForPhoto(id);
      image = (await readEmbeddedXmp(path('a.jpg')))!;
      expect(image.keywords, ['Hund|Mops']);
    });

    test('a JPEG without keywords gets them with the rating', () {
      final bytes = embedXmpInJpeg(
        img.encodeJpg(img.Image(width: 8, height: 8)),
        _packet(),
      );
      const data = XmpData(rating: 1, keywords: ['a|b']);
      final out = setJpegXmp(bytes, data, keepKeywords: true)!;
      expect(String.fromCharCodes(out), contains('a|b'));
      expect(setJpegXmp(out, data, keepKeywords: true), isNull);
    });

    group('found in review', () {
      final levels = _packet(
        subject: ['animals', 'dogs'],
        hierarchical: ['animals|dogs'],
      );

      test('rating an old row spares keywords changed elsewhere', () async {
        final id = await add('a.jpg', keywords: ['alt'], xmp: levels);
        // The sidecar moved on since it was last read.
        File(path('a.xmp')).setLastModifiedSync(DateTime(2026, 7));
        await db.setRating(id, 4);
        await meta.writeSidecarForPhoto(id);
        expect(_levels(sidecar('a.xmp')), ['animals|dogs', 'alt']);
        expect((await row(id)).keywords, ['animals|dogs', 'alt']);
        expect((await row(id)).rating, 4);
      });

      test('a newer unsaved edit survives an outside change', () async {
        final id = await add(
          'a.jpg',
          keywords: ['june'],
          pending: true,
          xmp: levels,
        );
        File(path('a.xmp')).setLastModifiedSync(DateTime(2026, 5));
        expect((await meta.syncSidecarsFromDisk(importId)).conflicts, 0);
        expect((await row(id)).keywords, ['animals|dogs', 'june']);
        expect((await readSidecar(path('a.jpg')))!.keywords, [
          'animals|dogs',
          'june',
        ]);
      });

      test('a rating right after reopening spares a changed JPEG', () async {
        final embedding = MetadataRepository(db, embedInJpeg: () => true);
        final id = await add('a.jpg', keywords: ['alt'], embedded: levels);
        // The folder scan has already stored the new file time.
        final time = File(path('a.jpg')).lastModifiedSync();
        await (db.update(db.photos)..where((t) => t.id.equals(id))).write(
          PhotosCompanion(mtime: Value(time)),
        );
        await db.setRating(id, 4);
        await embedding.writeSidecarForPhoto(id);
        final image = (await readEmbeddedXmp(path('a.jpg')))!;
        expect(image.keywords, contains('animals|dogs'));
        expect(image.rating, 4);
      });

      test('a rating keeps levels only the JPEG has', () async {
        final embedding = MetadataRepository(db, embedInJpeg: () => true);
        final id = await add(
          'a.jpg',
          keywords: ['animals', 'dogs'],
          embedded: _packet(
            subject: ['animals', 'dogs', 'people', 'anna'],
            hierarchical: ['animals|dogs', 'people|anna'],
          ),
          xmp: _packet(
            subject: ['animals', 'cats'],
            hierarchical: ['animals|cats'],
          ),
        );
        // The sidecar moved on since it was last read.
        File(path('a.xmp')).setLastModifiedSync(DateTime(2026, 7));
        await db.setRating(id, 4);
        await embedding.writeSidecarForPhoto(id);
        const all = ['animals|cats', 'animals|dogs', 'people|anna'];
        final image = (await readEmbeddedXmp(path('a.jpg')))!;
        expect(image.keywords, all);
        expect(image.rating, 4);
        expect(_levels(sidecar('a.xmp')), all);
        expect((await row(id)).keywords, all);
      });

      for (final embed in [true, false]) {
        test('a word listed beside its path stays (embed: $embed)', () async {
          final repo = MetadataRepository(db, embedInJpeg: () => embed);
          final both = _packet(
            subject: ['animals', 'dogs'],
            hierarchical: ['animals|dogs', 'dogs'],
          );
          final id = await add(
            'a.jpg',
            keywords: ['animals', 'dogs', 'alt'],
            embedded: embed ? both : null,
            xmp: embed ? _packet(subject: ['cats']) : both,
          );
          await db.setRating(id, 4);
          await repo.writeSidecarForPhoto(id);
          expect(
            _levels(sidecar('a.xmp')),
            containsAll(['animals|dogs', 'dogs', 'alt']),
          );
          if (embed) {
            final image = (await readEmbeddedXmp(path('a.jpg')))!;
            expect(image.keywords, containsAll(['animals|dogs', 'dogs']));
          }
        });
      }

      for (final embed in [true, false]) {
        test(
          'a plain word in the sidecar stays plain (embed: $embed)',
          () async {
            final repo = MetadataRepository(db, embedInJpeg: () => embed);
            final id = await add(
              'a.jpg',
              keywords: ['animals', 'dogs', 'park'],
              embedded: levels,
              xmp: _packet(
                subject: ['animals', 'dogs'],
                hierarchical: ['dogs'],
              ),
            );
            await db.setRating(id, 4);
            await repo.writeSidecarForPhoto(id);
            final written = _levels(sidecar('a.xmp'));
            expect(written, containsAll(['dogs', 'animals', 'park']));
            expect(written.contains('animals|dogs'), embed);
            expect(
              (await readEmbeddedXmp(path('a.jpg')))!.keywords,
              contains('animals|dogs'),
            );
          },
        );
      }

      // Nothing but fill bytes, or nothing but empty segments.
      for (final unit in [
        [0xFF],
        [0xFF, 0xE2, 0x00, 0x02],
      ]) {
        test('a damaged JPEG is read quickly (${unit.length})', () async {
          final bytes = Uint8List(2 * 1024 * 1024);
          for (var i = 0; i < bytes.length; i++) {
            bytes[i] = unit[i % unit.length];
          }
          final file = File(path('bad.jpg'))
            ..writeAsBytesSync([0xFF, 0xD8, ...bytes]);
          final watch = Stopwatch()..start();
          expect(await readEmbeddedXmp(file.path), isNull);
          expect(watch.elapsed, lessThan(const Duration(seconds: 5)));
        });
      }

      for (final far in [true, false]) {
        test('finds the JPEG packet the writer finds (far: $far)', () async {
          final repo = MetadataRepository(db, embedInJpeg: () => true);
          final id = await add(
            'a.jpg',
            keywords: ['animals', 'dogs'],
            xmp: _packet(subject: ['cats']),
          );
          // Another prefix than `x:`, or behind 300 KB of other segments.
          final packet = far
              ? levels
              : levels
                    .replaceAll('x:xmpmeta', 'y:xmpmeta')
                    .replaceAll('xmlns:x=', 'xmlns:y=');
          final payload = [...kJpegXmpSignature.codeUnits, ...packet.codeUnits];
          final size = payload.length + 2;
          final bytes = File(path('a.jpg')).readAsBytesSync();
          File(path('a.jpg')).writeAsBytesSync([
            ...bytes.take(2),
            if (far)
              for (var i = 0; i < 5; i++) ...[
                ...[0xFF, 0xE2, 0xEA, 0x62],
                ...List.filled(60000, 0x20),
              ],
            ...[0xFF, 0xE1, size >> 8, size & 0xFF],
            ...payload,
            ...bytes.skip(2),
          ]);
          expect((await readEmbeddedXmp(path('a.jpg')))!.keywords, [
            'animals|dogs',
          ]);
          await db.setRating(id, 4);
          await repo.writeSidecarForPhoto(id);
          final image = (await readEmbeddedXmp(path('a.jpg')))!;
          expect(image.keywords, containsAll(['animals|dogs', 'cats']));
          expect(image.rating, 4);
        });
      }

      test('levels taken from the JPEG are no edit of ours', () async {
        final id = await add(
          'a.jpg',
          keywords: ['animals', 'dogs'],
          embedded: levels,
          xmp: _packet(subject: ['animals', 'dogs']),
        );
        await meta.syncSidecarsFromDisk(importId);
        File(
          path('a.xmp'),
        ).writeAsStringSync(_packet(subject: ['animals', 'cats']));
        await db.setRating(id, 1);
        await meta.writeSidecarForPhoto(id);
        expect(_subject(sidecar('a.xmp')), ['animals', 'cats']);
        expect((await row(id)).keywords, ['animals', 'cats']);
      });

      test('keywords found while the JPEG fails are remembered', () async {
        final embedding = MetadataRepository(db, embedInJpeg: () => true);
        final id = await add(
          'a.jpg',
          old: false,
          keywords: ['x'],
          xmp: levels,
        );
        Directory('${path('a.jpg')}.cullxmp.tmp').createSync();
        await db.setRating(id, 2);
        await embedding.writeSidecarForPhoto(id);
        expect((await row(id)).keywords, ['animals|dogs']);
        expect((await row(id)).marksMtime == null, isFalse);
      });

      test('jobs that wait in the queue are counted', () async {
        final events = <int>[];
        final counted = MetadataRepository(db, onSync: events.add);
        final id = await add('a.jpg', old: false, keywords: ['x']);
        final import = counted.applySidecarsForImport(importId);
        final embed = counted.embedMarksInJpegs([id]);
        expect(events, [1]);
        await Future.wait([import, embed]);
        expect(events, [1, -1]);
      });

      test('an edit during a batch write is what ends up on disk', () async {
        final ids = [
          for (var i = 0; i < 40; i++)
            await add('p$i.jpg', old: false, keywords: ['dogs']),
        ];
        await db.setKeywordsAll(ids, ['dogs']);
        final batch = meta.writeSidecarsForPhotos(ids);
        // Wait for the first files, then edit the last photo.
        while (!File(path('p0.xmp')).existsSync()) {
          await Future<void>.delayed(Duration.zero);
        }
        await db.setKeywords(ids.last, ['cats']);
        await Future.wait([batch, meta.writeSidecarForPhoto(ids.last)]);
        expect((await readSidecar(path('p39.jpg')))!.keywords, ['cats']);
        expect((await row(ids.last)).keywords, ['cats']);
        expect((await row(ids.last)).marksMtime == null, isTrue);
      });

      test('a sync during a batch write does not undo an edit', () async {
        final ids = [
          for (var i = 0; i < 40; i++)
            await add('p$i.jpg', old: false, keywords: ['dogs']),
        ];
        await db.setKeywordsAll(ids, ['dogs']);
        final batch = meta.writeSidecarsForPhotos(ids);
        while (!File(path('p39.xmp')).existsSync()) {
          await Future<void>.delayed(Duration.zero);
        }
        await db.setKeywords(ids.last, ['cats']);
        final sync = meta.syncSidecarsFromDisk(importId);
        await Future.wait([batch, sync, meta.writeSidecarForPhoto(ids.last)]);
        expect((await sync).isEmpty, isTrue);
        expect((await readSidecar(path('p39.jpg')))!.keywords, ['cats']);
        expect((await row(ids.last)).keywords, ['cats']);
      });

      test('an edit during a write stays pending until written', () async {
        final id = await add('a.jpg', old: false);
        await db.setRating(id, 1);
        // The write asks for this after it has read the rows.
        Future<void>? edit;
        final slow = MetadataRepository(
          db,
          embedInJpeg: () {
            edit ??= db.setKeywords(id, ['cats']);
            return false;
          },
        );
        await slow.writeSidecarForPhoto(id);
        await edit;
        expect((await row(id)).keywords, ['cats']);
        expect((await row(id)).keywordsEdited, isTrue);
        expect((await row(id)).marksMtime == null, isFalse);
      });

      test('a JPEG that could not be written is not forgotten', () async {
        final embedding = MetadataRepository(db, embedInJpeg: () => true);
        final id = await add(
          'a.jpg',
          old: false,
          keywords: ['dogs'],
          embedded: _packet(subject: ['dogs']),
        );
        await db.setKeywords(id, ['cats']);
        final block = Directory('${path('a.jpg')}.cullxmp.tmp')..createSync();
        await embedding.writeSidecarForPhoto(id);
        expect((await readSidecar(path('a.jpg')))!.keywords, ['cats']);
        expect(
          (await embedding.syncSidecarsFromDisk(importId)).isEmpty,
          isTrue,
        );
        expect((await row(id)).keywordsEdited, isTrue);
        block.deleteSync();

        await db.setRating(id, 2);
        await embedding.writeSidecarForPhoto(id);
        expect((await readEmbeddedXmp(path('a.jpg')))!.keywords, ['cats']);
        expect((await row(id)).keywordsEdited, isFalse);
      });

      test('rating during the import keeps levels in the JPEG', () async {
        final id = await add('a.jpg', embedded: levels);
        await db.setRating(id, 3);
        await meta.writeSidecarForPhoto(id);
        await meta.applySidecarsForImport(importId);
        expect((await row(id)).keywords, ['animals|dogs']);
        expect((await row(id)).rating, 3);
        await meta.embedMarksInJpegs([id]);
        final image = (await readEmbeddedXmp(path('a.jpg')))!;
        expect(image.keywords, ['animals|dogs']);
      });

      test('the import leaves a photo alone that was just marked', () async {
        final id = await add('a.jpg', embedded: levels);
        // The import takes its rows first, the edit comes while it reads.
        final import = meta.applySidecarsForImport(importId);
        await db.photosForImport(importId);
        await db.setKeywords(id, ['cats']);
        await import;
        expect((await row(id)).keywords, ['cats']);
        expect((await row(id)).keywordsEdited, isTrue);
      });

      test('imported photos count as unread until their marks are', () async {
        File(path('a.jpg')).writeAsBytesSync(
          img.encodeJpg(img.Image(width: 8, height: 8)),
        );
        await LibraryRepository(db).populateImport(importId, tmp.path);
        final photo = (await db.photosForImport(importId)).single;
        expect(photo.keywordsEdited == null, isTrue);
      });

      test('the import marks photos without keywords as read', () async {
        final id = await add('a.jpg');
        await meta.applySidecarsForImport(importId);
        expect((await row(id)).keywordsEdited, isFalse);
      });

      test('darktable mode keeps RAW and JPEG keywords apart', () async {
        final darktable = MetadataRepository(db, darktableSidecars: () => true);
        final id = await add(
          'A.JPG',
          embedded: _packet(subject: ['cats']),
          xmp: _packet(subject: ['dogs']),
        );
        File(path('A.ARW')).writeAsStringSync('raw');
        await darktable.applySidecarsForImport(importId);
        await db.setRating(id, 2);
        await darktable.writeSidecarForPhoto(id);
        expect(_subject(sidecar('A.JPG.xmp')), ['cats']);
        expect(_subject(sidecar('A.xmp')), ['dogs']);
      });
    });
  });
}
