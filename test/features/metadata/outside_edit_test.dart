import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:cullimingo/core/db/database.dart';
import 'package:cullimingo/core/raw/orientation_math.dart';
import 'package:cullimingo/features/export/data/export_encoder.dart';
import 'package:cullimingo/features/library/data/exif_columns.dart';
import 'package:cullimingo/features/library/data/folder_scanner.dart';
import 'package:cullimingo/features/metadata/data/marks_merge.dart';
import 'package:cullimingo/features/metadata/data/metadata_repository.dart';
import 'package:cullimingo/features/metadata/data/xmp_codec.dart';
import 'package:cullimingo/features/metadata/data/xmp_sidecar.dart';
import 'package:cullimingo/features/metadata/domain/iptc_core.dart';
import 'package:cullimingo/features/metadata/domain/xmp_data.dart';
import 'package:cullimingo/shared/models/cull_marks.dart';
import 'package:drift/drift.dart' show Migrator, Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

// Another app changes a sidecar, then the photo is marked here before the
// folder is synced. The write must keep what the other app changed.

void main() {
  late AppDatabase db;
  late MetadataRepository meta;
  late Directory tmp;
  late int importId;
  late int id;
  var clock = DateTime(2026, 6);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    meta = MetadataRepository(db);
    tmp = await Directory.systemTemp.createTemp('cullimingo_outside');
    importId = await db.createImport(sourcePath: tmp.path);
  });

  tearDown(() async {
    await db.close();
    await tmp.delete(recursive: true);
  });

  String path(String name) => p.join(tmp.path, name);
  Future<Photo> row() async => (await db.photoById(id))!;
  Future<XmpData> file() async => (await readSidecar(path('a.nef')))!;

  /// Another app saves [data]. Each time gets its own second.
  void outside(XmpData data) {
    clock = clock.add(const Duration(seconds: 10));
    File(path('a.xmp'))
      ..writeAsStringSync(encodeXmp(data))
      ..setLastModifiedSync(clock);
  }

  Future<void> importNef() async {
    await db.insertPhotos([
      PhotosCompanion.insert(
        importId: Value(importId),
        path: path('a.nef'),
        mtime: DateTime(2026),
        exposureTime: const Value(0),
        keywordsEdited: const Value(null),
      ),
    ]);
    id = (await db.photosForImport(importId)).single.id;
    await meta.applySidecarsForImport(importId);
  }

  Future<void> open(XmpData data) async {
    File(path('a.nef')).writeAsBytesSync([1]);
    outside(data);
    await importNef();
  }

  const before = XmpData(
    rating: 2,
    keywords: ['zoo'],
    iptc: IptcCore(caption: 'Old', city: 'Bern'),
  );
  const after = XmpData(
    rating: 3,
    color: ColorLabel.green,
    flag: PickFlag.pick,
    keywords: ['zoo', 'bear'],
    iptc: IptcCore(caption: 'New', headline: 'Bears'),
    orientation: 6,
    stackId: 's1',
  );

  test('a rating keeps everything else another app wrote', () async {
    await open(before);
    outside(after);
    await db.setRating(id, 5);
    await meta.writeSidecarForPhoto(id);

    final written = await file();
    final photo = await row();
    expect([written.rating, photo.rating], [5, 5]);
    expect([written.color, photo.colorLabel], everyElement(ColorLabel.green));
    expect([written.flag, photo.flag], everyElement(PickFlag.pick));
    expect([written.stackId, photo.stackId], ['s1', 's1']);
    expect(written.keywords, ['zoo', 'bear']);
    expect(photo.keywords, ['zoo', 'bear']);
    for (final iptc in [written.iptc, photo.iptc]) {
      expect(iptc.caption, 'New');
      expect(iptc.headline, 'Bears');
      expect(iptc.city, '', reason: 'removed there');
    }
    expect(written.orientation, 6);
    expect(photo.userRotation, 1);
    expect(photo.marksMtime, isNull);
    expect(photo.marksBase, isNull);
    // Nothing is left for a sync to find.
    expect((await meta.syncSidecarsFromDisk(importId)).updated, 0);
  });

  test('an IPTC edit changes its own field only', () async {
    await open(before);
    outside(after);
    final shown = (await row()).iptc;
    await db.setIptc(id, shown.withOverrides({IptcField.city: 'Basel'}));
    await meta.writeSidecarForPhoto(id);
    final iptc = (await file()).iptc;
    expect([iptc.caption, iptc.headline, iptc.city], ['New', 'Bears', 'Basel']);
  });

  test('keywords of both sides are kept, removed ones go', () async {
    await open(const XmpData(keywords: ['a', 'b', 'c']));
    outside(const XmpData(keywords: ['a', 'c', 'theirs']));
    await db.setKeywords(id, ['b', 'c', 'ours']);
    await meta.writeSidecarForPhoto(id);
    expect((await file()).keywords, ['c', 'theirs', 'ours']);
    expect((await row()).keywords, ['c', 'theirs', 'ours']);
    expect((await row()).keywordsEdited, isFalse);
  });

  test('a mark cleared here stays cleared', () async {
    await open(before);
    outside(after);
    await db.setRating(id, 0);
    await meta.writeSidecarForPhoto(id);
    expect((await file()).rating, 0);
    expect((await file()).iptc.caption, 'New');
  });

  test('a turn made here wins, the rest comes from the file', () async {
    await open(before);
    outside(after);
    await db.rotatePhoto(id, -1);
    await meta.writeSidecarForPhoto(id);
    expect((await file()).orientation, 8);
    expect((await file()).iptc.caption, 'New');
  });

  Uint8List jpegWith(XmpData data) => embedXmpInJpeg(
    Uint8List.fromList(img.encodeJpg(img.Image(width: 8, height: 8))),
    encodeXmp(data),
  );

  test('Lightroom changed a JPEG that has no sidecar yet', () async {
    final photo = File(path('b.jpg'))..writeAsBytesSync(jpegWith(before));
    await db.insertPhotos([
      PhotosCompanion.insert(
        importId: Value(importId),
        path: photo.path,
        mtime: photo.lastModifiedSync(),
        exposureTime: const Value(0),
      ),
    ]);
    id = (await db.photosForImport(importId)).single.id;
    await meta.applySidecarsForImport(importId);
    photo
      ..writeAsBytesSync(jpegWith(after))
      ..setLastModifiedSync(DateTime(2027));
    await db.setRating(id, 5);
    await meta.writeSidecarForPhoto(id);
    final written = (await readSidecar(photo.path))!;
    expect(written.rating, 5);
    expect(written.iptc.caption, 'New');
    expect(written.color, ColorLabel.green);
  });

  Future<File> openJpeg(XmpData data) async {
    final photo = File(path('b.jpg'))..writeAsBytesSync(jpegWith(data));
    await db.insertPhotos([
      PhotosCompanion.insert(
        importId: Value(importId),
        path: photo.path,
        mtime: photo.lastModifiedSync(),
        exposureTime: const Value(0),
        keywordsEdited: const Value(null),
      ),
    ]);
    id = (await db.photosForImport(importId)).single.id;
    await meta.applySidecarsForImport(importId);
    return photo;
  }

  test("a JPEG's first sidecar gets the keywords Lightroom added", () async {
    final photo = await openJpeg(const XmpData(rating: 2, keywords: ['zoo']));
    photo
      ..writeAsBytesSync(
        jpegWith(const XmpData(rating: 2, keywords: ['zoo', 'bear'])),
      )
      ..setLastModifiedSync(DateTime(2027));
    await db.setRating(id, 5);
    await meta.writeSidecarForPhoto(id);
    expect((await readSidecar(photo.path))!.keywords, ['zoo', 'bear']);
    expect((await row()).keywords, ['zoo', 'bear']);
    expect((await row()).keywordsEdited, isFalse);
  });

  test("so does darktable's first sidecar beside Lightroom's", () async {
    await open(const XmpData(rating: 2, keywords: ['zoo']));
    meta = MetadataRepository(db, darktableSidecars: () => true);
    outside(const XmpData(rating: 2, keywords: ['zoo', 'bear']));
    await db.setRating(id, 5);
    await meta.writeSidecarForPhoto(id);
    final written = File(path('a.nef.xmp')).readAsStringSync();
    expect(decodeXmp(written).keywords, ['zoo', 'bear']);
    expect((await row()).keywords, ['zoo', 'bear']);
  });

  test('keywords edited during a write keep those of the other app', () async {
    await open(const XmpData(keywords: ['a']));
    outside(const XmpData(color: ColorLabel.green, keywords: ['a', 'theirs']));
    await db.setRating(id, 5);
    // The edit lands at a different point of the write each time.
    final first = meta.writeSidecarForPhoto(id);
    await Future<void>.delayed(Duration.zero);
    await db.setKeywords(id, ['a', 'ours']);
    await Future.wait([first, meta.writeSidecarForPhoto(id)]);
    expect((await file()).keywords, unorderedEquals(['a', 'theirs', 'ours']));
    expect((await row()).keywords, unorderedEquals(['a', 'theirs', 'ours']));
    expect((await row()).keywordsEdited, isFalse);
  });

  test('a rating during a keyword write leaves no keyword edit', () async {
    await open(const XmpData(keywords: ['a']));
    outside(const XmpData(keywords: ['a', 'theirs']));
    await db.setKeywords(id, ['a', 'ours']);
    final first = meta.writeSidecarForPhoto(id);
    await Future<void>.delayed(Duration.zero);
    await db.setRating(id, 5);
    await first;
    expect((await row()).keywords, ['a', 'theirs', 'ours']);
    expect((await row()).keywordsEdited, isFalse);
    await meta.writeSidecarForPhoto(id);
    expect((await file()).rating, 5);
  });

  test('a keyword removed there stays removed after a failed JPEG', () async {
    meta = MetadataRepository(db, embedInJpeg: () => true);
    final photo = await openJpeg(const XmpData(rating: 2, keywords: ['zoo']));
    void sidecar(List<String> keywords) {
      clock = clock.add(const Duration(seconds: 10));
      File(path('b.xmp'))
        ..writeAsStringSync(encodeXmp(XmpData(rating: 2, keywords: keywords)))
        ..setLastModifiedSync(clock);
    }

    sidecar(['zoo', 'bear']);
    final blocker = Directory('${photo.path}.cullxmp.tmp')..createSync();
    await db.setRating(id, 5);
    await meta.writeSidecarForPhoto(id);
    expect((await row()).marksMtime, isNotNull, reason: 'the JPEG is behind');
    blocker.deleteSync();
    sidecar(['zoo']);
    await db.setKeywords(id, ['zoo', 'bear', 'lion']);
    await meta.writeSidecarForPhoto(id);
    expect((await readSidecar(photo.path))!.keywords, ['zoo', 'lion']);
  });

  test('EXIF read after the first mark is no turn of ours', () async {
    File(path('a.nef')).writeAsBytesSync([1]);
    await db.insertPhotos([
      PhotosCompanion.insert(
        importId: Value(importId),
        path: path('a.nef'),
        mtime: DateTime(2026),
        keywordsEdited: const Value(null),
      ),
    ]);
    id = (await db.photosForImport(importId)).single.id;
    await db.setRating(id, 5);
    await (db.update(db.photos)..where((t) => t.id.equals(id))).write(
      exifColumns(ScannedExif(path: path('a.nef'), orientation: 6)),
    );
    await db.markKeywordsRead([id]);
    outside(const XmpData(orientation: 3));
    await meta.writeSidecarForPhoto(id);
    expect((await file()).orientation, 3);
    expect((await file()).rating, 5);
  });

  group('darktable keeps stars and reject in one field', () {
    late SidecarResolver resolver;
    Future<XmpData> written() async =>
        (await readSidecar(path('a.nef'), resolver: resolver))!;

    void darktable(XmpData data) {
      clock = clock.add(const Duration(seconds: 10));
      File(path('a.nef.xmp'))
        ..writeAsStringSync(encodeXmp(data, darktable: true))
        ..setLastModifiedSync(clock);
      resolver = SidecarResolver(darktable: true);
    }

    setUp(() => meta = MetadataRepository(db, darktableSidecars: () => true));

    test('stars given here beat a reject there', () async {
      darktable(const XmpData(rating: 3));
      await open(const XmpData());
      darktable(const XmpData(flag: PickFlag.reject));
      await db.setRating(id, 5);
      await meta.writeSidecarForPhoto(id);
      expect([(await written()).rating, (await row()).rating], [5, 5]);
      expect((await row()).flag, PickFlag.none);
    });

    test('the stars of a rejected photo survive', () async {
      darktable(const XmpData(rating: 4));
      await open(const XmpData());
      await db.setFlag(id, PickFlag.reject);
      await meta.writeSidecarForPhoto(id);
      darktable(const XmpData(flag: PickFlag.reject, color: ColorLabel.green));
      await db.setFlag(id, PickFlag.none);
      await meta.writeSidecarForPhoto(id);
      expect([(await written()).rating, (await row()).rating], [4, 4]);
      expect((await written()).color, ColorLabel.green);
    });

    test(
      'stars survive a reject there without the darktable setting',
      () async {
        meta = MetadataRepository(db);
        File(path('a.nef')).writeAsBytesSync([1]);
        darktable(const XmpData(rating: 3));
        await importNef();
        darktable(const XmpData(flag: PickFlag.reject));
        await db.setRating(id, 5);
        await meta.writeSidecarForPhoto(id);
        expect((await file()).rating, 5);
        expect([(await row()).rating, (await row()).flag], [5, PickFlag.none]);
      },
    );

    test('newer stars there against a reject here are a conflict', () async {
      darktable(const XmpData(rating: 3));
      await open(const XmpData());
      await db.setFlag(id, PickFlag.reject);
      clock = DateTime.now().add(const Duration(minutes: 5));
      darktable(const XmpData(rating: 5));
      final result = await meta.syncSidecarsFromDisk(importId);
      expect(result.conflicts, 1);
      expect([(await written()).rating, (await row()).rating], [5, 5]);
      expect((await row()).flag, PickFlag.none);
    });

    test('a reject here and a colour there are no conflict', () async {
      darktable(const XmpData(rating: 3));
      await open(const XmpData());
      await db.setFlag(id, PickFlag.reject);
      darktable(const XmpData(rating: 3, color: ColorLabel.green));
      final result = await meta.syncSidecarsFromDisk(importId);
      expect([result.updated, result.conflicts], [1, 0]);
      expect((await written()).flag, PickFlag.reject);
      expect((await written()).color, ColorLabel.green);
    });
  });

  test('stars removed there from a rejected photo stay removed', () async {
    await open(const XmpData(rating: 4, flag: PickFlag.reject));
    outside(const XmpData(flag: PickFlag.reject));
    await db.setColorLabel(id, ColorLabel.green);
    await meta.writeSidecarForPhoto(id);
    expect([(await file()).rating, (await row()).rating], [0, 0]);
    expect((await file()).flag, PickFlag.reject);
  });

  for (final damaged in [
    '<x:xmpmeta xmlns:x="adobe:ns:meta/"/>',
    '<x:xmpmeta xmlns:x="adobe:ns:meta/" x:xmptk="Description"/>',
    '<x:xmpmeta',
  ]) {
    test('a damaged sidecar brings back no old JPEG marks: $damaged', () async {
      void sidecar(String text) {
        clock = clock.add(const Duration(seconds: 10));
        File(path('b.xmp'))
          ..writeAsStringSync(text)
          ..setLastModifiedSync(clock);
      }

      sidecar(
        encodeXmp(
          const XmpData(
            color: ColorLabel.green,
            iptc: IptcCore(caption: 'New'),
          ),
        ),
      );
      final photo = await openJpeg(
        const XmpData(
          color: ColorLabel.red,
          iptc: IptcCore(caption: 'Old'),
        ),
      );
      sidecar(damaged);
      await db.setRating(id, 5);
      await meta.writeSidecarForPhoto(id);
      final written = (await readSidecar(photo.path))!;
      expect([written.rating, written.color], [5, ColorLabel.green]);
      expect(written.iptc.caption, 'New');
      expect((await row()).iptc.caption, 'New');
    });
  }

  test('a JPEG with an empty packet clears nothing', () async {
    final photo = await openJpeg(before);
    photo
      ..writeAsBytesSync(
        embedXmpInJpeg(
          Uint8List.fromList(img.encodeJpg(img.Image(width: 8, height: 8))),
          '<x:xmpmeta xmlns:x="adobe:ns:meta/"></x:xmpmeta>',
        ),
      )
      ..setLastModifiedSync(DateTime(2027));
    await db.setRating(id, 5);
    await meta.writeSidecarForPhoto(id);
    expect((await readSidecar(photo.path))!.iptc.caption, 'Old');
  });

  test('a change there while a big batch is written survives', () async {
    const count = 200;
    void save(int i, XmpData data) {
      clock = clock.add(const Duration(seconds: 10));
      File(path('p$i.xmp'))
        ..writeAsStringSync(encodeXmp(data))
        ..setLastModifiedSync(clock);
    }

    for (var i = 0; i < count; i++) {
      File(path('p$i.nef')).writeAsBytesSync([1]);
      save(i, const XmpData(rating: 2));
    }
    await db.insertPhotos([
      for (var i = 0; i < count; i++)
        PhotosCompanion.insert(
          importId: Value(importId),
          path: path('p$i.nef'),
          mtime: DateTime(2026),
          exposureTime: const Value(0),
        ),
    ]);
    await meta.applySidecarsForImport(importId);
    final photos = await db.photosForImport(importId);
    final last = photos.last;
    final ids = [for (final photo in photos) photo.id];
    await db.setRatingAll(ids, 5);
    final first = File(p.setExtension(photos.first.path, '.xmp'));
    final untouched = first.lastModifiedSync();
    final write = meta.writeSidecarsForPhotos(ids);
    // The first file has been written, so the batch looked at all of them.
    while (first.lastModifiedSync() == untouched) {
      await Future<void>.delayed(Duration.zero);
    }
    final target = File(p.setExtension(last.path, '.xmp'));
    expect(target.readAsStringSync(), contains('Rating="2"'));
    target
      ..writeAsStringSync(
        encodeXmp(const XmpData(rating: 2, color: ColorLabel.green)),
      )
      ..setLastModifiedSync(DateTime(2027));
    await write;
    final written = (await readSidecar(last.path))!;
    expect([written.rating, written.color], [5, ColorLabel.green]);
    expect((await db.photoById(last.id))!.colorLabel, ColorLabel.green);
  });

  /// Runs [change] once the sidecar is written, before the row is updated.
  Future<void> duringWrite(Future<void> Function() change) async {
    final sidecar = File(path('a.xmp'));
    final untouched = sidecar.lastModifiedSync();
    final write = meta.writeSidecarForPhoto(id);
    while (sidecar.lastModifiedSync() == untouched) {
      sleep(const Duration(microseconds: 50));
      await Future<void>.delayed(Duration.zero);
    }
    await change();
    await write;
  }

  for (final stated in [null, 8]) {
    test('EXIF read during a write is no turn of ours ($stated)', () async {
      await open(before);
      await (db.update(db.photos)..where((t) => t.id.equals(id))).write(
        const PhotosCompanion(exposureTime: Value(null)),
      );
      outside(
        XmpData(rating: 2, color: ColorLabel.green, orientation: stated),
      );
      await db.setRating(id, 5);
      await duringWrite(
        () => (db.update(db.photos)..where((t) => t.id.equals(id))).write(
          exifColumns(ScannedExif(path: path('a.nef'), orientation: 6)),
        ),
      );
      final photo = await row();
      expect(photo.orientation, 6);
      expect(
        rotateOrientation(photo.orientation, photo.userRotation),
        stated ?? 6,
      );
      outside(const XmpData(rating: 5, orientation: 3));
      await db.setColorLabel(id, ColorLabel.red);
      await meta.writeSidecarForPhoto(id);
      expect((await file()).orientation, 3);
      expect((await file()).color, ColorLabel.red);
    });
  }

  test('the same keywords set during a write leave no edit', () async {
    await open(const XmpData(keywords: ['a']));
    outside(const XmpData(keywords: ['a', 'theirs']));
    await db.setRating(id, 5);
    await duringWrite(() => db.setKeywords(id, ['a']));
    final photo = await row();
    expect(photo.keywordsEdited, photo.marksMtime != null);
    await meta.writeSidecarForPhoto(id);
    expect((await row()).keywordsEdited, isFalse);
    expect((await row()).keywords, ['a', 'theirs']);
    expect((await file()).keywords, ['a', 'theirs']);
  });

  test('no mix of stars and reject drops a change unnoticed', () async {
    await open(const XmpData());
    final photo = await row();
    final states = [
      for (final rating in [0, 3, 5])
        for (final flag in [PickFlag.none, PickFlag.reject]) (rating, flag),
    ];
    for (final was in states) {
      for (final ours in states) {
        for (final theirs in states) {
          Photo marked((int, PickFlag) state) =>
              photo.copyWith(rating: state.$1, flag: state.$2);
          final base = encodeMarksBase(marked(was));
          final file = decodeXmp(
            encodeXmp(
              XmpData(rating: theirs.$1, flag: theirs.$2),
              darktable: true,
            ),
          );
          if (marksCollide(
            marked(ours),
            file,
            base: base,
            fileIptc: photo.iptc,
          )) {
            continue;
          }
          final merged = mergeMarks(
            marked(ours),
            file,
            base: base,
            fileIptc: photo.iptc,
          );
          final written = decodeXmp(
            encodeXmp(
              XmpData(rating: merged.rating, flag: merged.flag),
              darktable: true,
            ),
          );
          final reason = 'was $was, ours $ours, theirs $theirs';
          final flag = ours.$2 != was.$2 ? ours.$2 : theirs.$2;
          expect(written.flag, flag, reason: reason);
          if (flag == PickFlag.reject) continue;
          final rating = ours.$1 != was.$1 || file.starsUnknown
              ? ours.$1
              : theirs.$1;
          expect(written.rating, rating, reason: reason);
        }
      }
    }
  });

  test('a sync of different fields is no conflict', () async {
    await open(before);
    outside(after);
    await db.setIptc(
      id,
      (await row()).iptc.withOverrides({IptcField.country: 'CH'}),
    );
    final result = await meta.syncSidecarsFromDisk(importId);
    expect([result.updated, result.conflicts], [1, 0]);
    expect((await row()).xmpConflict, isFalse);
    expect((await file()).iptc.country, 'CH');
    expect((await file()).iptc.caption, 'New');
  });

  test('a sidecar without any content clears nothing', () async {
    await open(before);
    clock = clock.add(const Duration(seconds: 10));
    File(path('a.xmp'))
      ..writeAsStringSync('<x:xmpmeta xmlns:x="adobe:ns:meta/"/>')
      ..setLastModifiedSync(clock);
    await db.setRating(id, 5);
    await meta.writeSidecarForPhoto(id);
    expect((await file()).iptc.caption, 'Old');
    expect((await row()).iptc.city, 'Bern');
  });

  test('a change pending since an older version stays ours', () async {
    await open(before);
    await db.setRating(id, 5);
    await (db.update(db.photos)..where((t) => t.id.equals(id))).write(
      const PhotosCompanion(marksBase: Value(null)),
    );
    outside(after);
    await meta.writeSidecarForPhoto(id);
    expect((await file()).rating, 5);
    expect((await file()).iptc.caption, 'Old');
  });

  test('an upgraded database gets the trigger', () async {
    await open(before);
    await db.customStatement('DROP TRIGGER photos_marks_base');
    await db.customStatement('DROP TRIGGER photos_marks_base_exif');
    await db.customStatement('ALTER TABLE photos DROP COLUMN marks_base');
    await db.migration.onUpgrade(Migrator(db), 14, db.schemaVersion);
    await db.setRating(id, 5);
    expect((await row()).marksBase, contains('"rating":2'));
  });

  test('random changes on both sides lose nothing', () async {
    final r = Random(7);
    for (var round = 0; round < 60; round++) {
      await db.delete(db.photos).go();
      var rating = 1;
      var color = ColorLabel.red;
      var caption = 'c';
      var city = 'x';
      var turn = 1;
      var words = {'k'};
      XmpData now() => XmpData(
        rating: rating,
        color: color,
        orientation: turn,
        keywords: words.toList(),
        iptc: IptcCore(caption: caption, city: city),
      );
      await open(now());
      final writes = <Future<void>>[];
      final log = <String>[];
      for (var step = 0; step < 6; step++) {
        final there = r.nextBool();
        // Wait first: the other app would not see a write still going on.
        if (there) await Future.wait(writes);
        var what = r.nextInt(6);
        // Our encoder leaves out a normal orientation, which says nothing.
        if (there && what == 4 && rotateOrientation(turn, 1) == 1) what = 2;
        final shown = await row();
        log.add('${there ? 'there' : 'here'} $what');
        // Setting what is shown already is no change, so it can't win.
        while (what == 0 && (rating = 1 + r.nextInt(5)) == shown.rating) {}
        while (what == 1 &&
            (color = ColorLabel.values[1 + r.nextInt(5)]) ==
                shown.colorLabel) {}
        if (what == 2) caption = 'c$round$step';
        if (what == 3) city = 'x$round$step';
        if (what == 4) turn = rotateOrientation(turn, 1);
        if (what == 5) {
          // An edit builds on the keywords the row shows.
          if (!there) await meta.syncSidecarsFromDisk(importId);
          words = {...words, 'k$step'};
        }
        if (there) {
          outside(now());
          continue;
        }
        final iptc = (await row()).iptc;
        await switch (what) {
          0 => db.setRating(id, rating),
          1 => db.setColorLabel(id, color),
          2 => db.setIptc(
            id,
            iptc.withOverrides({IptcField.caption: caption}),
          ),
          3 => db.setIptc(id, iptc.withOverrides({IptcField.city: city})),
          4 => db.rotatePhoto(id, 1),
          _ => db.setKeywords(id, words.toList()),
        };
        if (what == 4) {
          // A turn starts from what is shown here.
          final photo = await row();
          turn = rotateOrientation(photo.orientation, photo.userRotation);
        }
        writes.add(meta.writeSidecarForPhoto(id));
        if (r.nextBool()) await Future.wait(writes);
      }
      await Future.wait(writes);
      await meta.syncSidecarsFromDisk(importId);
      final photo = await row();
      final written = await file();
      final reason = 'round $round: $log';
      expect(photo.rating, rating, reason: reason);
      expect(photo.colorLabel, color, reason: reason);
      expect(photo.iptc.caption, caption, reason: reason);
      expect(photo.iptc.city, city, reason: reason);
      expect(photo.keywords.toSet(), words, reason: reason);
      expect(
        rotateOrientation(photo.orientation, photo.userRotation),
        turn,
        reason: reason,
      );
      expect(written.rating, rating, reason: reason);
      expect(written.color, color, reason: reason);
      expect(written.iptc.caption, caption, reason: reason);
      expect(written.iptc.city, city, reason: reason);
      expect(written.keywords.toSet(), words, reason: reason);
    }
  });
}
