import 'dart:io';
import 'dart:typed_data';

import 'package:cullimingo/core/db/database.dart';
import 'package:cullimingo/core/files/exif_reader.dart';
import 'package:cullimingo/core/files/nikon_shutter_count.dart';
import 'package:cullimingo/core/naming/rename_template.dart';
import 'package:cullimingo/features/export/domain/export_plan.dart';
import 'package:cullimingo/features/export/domain/export_preset.dart';
import 'package:cullimingo/features/export/domain/export_sources.dart';
import 'package:cullimingo/features/ingest/data/ingest_service.dart';
import 'package:cullimingo/features/library/data/library_repository.dart';
import 'package:cullimingo/features/naming/data/rename_service.dart';
import 'package:drift/drift.dart' show Migrator, Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

// Nikon type 2 MakerNote with distinct mechanical and total counts.
Uint8List _jpeg({
  String make = 'NIKON CORPORATION',
  int tag = 0xa7,
  int type = 4,
  int length = 1,
  bool truncate = false,
}) {
  final note = [
    ...'Nikon'.codeUnits, 0, 2, 0x11, 0, 0, //
    ...'MM'.codeUnits, 0, 42, 0, 0, 0, 8, //
    0, 2, //
    0, 0x37, 0, 4, 0, 0, 0, 1, 0, 0, 0, 7, //
    0, tag, 0, type, 0, 0, 0, length, 0, 1, 0, 2, //
    0, 0, 0, 0,
  ];
  final image = img.Image(width: 8, height: 8);
  image.exif.imageIfd['Make'] = make;
  image.exif.exifIfd['DateTimeOriginal'] = '2026:09:28 09:16:13';
  image.exif.exifIfd[0x927c] = img.IfdValueUndefined.list(
    truncate ? note.sublist(0, note.length - 5) : note,
  );
  return img.encodeJpg(image);
}

void main() {
  const template = RenameTemplate('{date:compact}_{date:time}_{shuttercount}');

  test('reads the unsigned total from the Nikon MakerNote in a JPEG', () async {
    expect((await readPhotoExifBytes(_jpeg())).shutterCount, 65538);
  });

  test('skips JPEG fill and an unrelated APP1 before EXIF', () async {
    final jpeg = _jpeg();
    final padded = Uint8List.fromList([
      0xff, 0xd8, //
      0xff, 0xe1, 0, 6, ...'XMP!'.codeUnits, //
      0xff, ...jpeg.skip(2),
    ]);
    final data = await readPhotoExifBytes(padded);
    expect(data.shutterCount, 65538);
    expect(data.capturedAt, DateTime(2026, 9, 28, 9, 16, 13));
    expect(nikonShutterCount(jpeg, 0x7fffffffffffffff), isNull);
  });

  test('invalid or absent Nikon count never loses other EXIF data', () async {
    for (final bytes in [
      _jpeg(make: 'Other'),
      _jpeg(tag: 0xa6),
      _jpeg(type: 3),
      _jpeg(length: 2),
      _jpeg(truncate: true),
    ]) {
      final data = await readPhotoExifBytes(bytes);
      expect(data.shutterCount, isNull);
      expect(data.capturedAt, DateTime(2026, 9, 28, 9, 16, 13));
    }
  });

  test(
    'scan, import, database refresh and export use the same count',
    () async {
      final dir = await Directory.systemTemp.createTemp('cullimingo_count');
      addTearDown(() => dir.delete(recursive: true));
      await File(p.join(dir.path, 'DSC0001.JPG')).writeAsBytes(_jpeg());
      final scan = await scanSources(dir.path);
      final plan = buildPlan(sources: scan.sources, template: template);
      expect(plan.items.single.relPath, '20260928_091613_65538.JPG');

      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = LibraryRepository(db);
      final id = await repo.importFolder(dir.path);
      final photo = (await db.photosForImport(id)).single;
      expect(photo.shutterCount, 65538);

      // Simulate the previous schema with one Nikon and one unrelated row.
      await (db.update(db.photos)..where((t) => t.id.equals(photo.id))).write(
        const PhotosCompanion(
          shutterCount: Value(null),
          exposureTime: Value(0.1),
          rating: Value(4),
        ),
      );
      await db.insertPhotos([
        PhotosCompanion.insert(
          path: '/other/example.jpg',
          mtime: DateTime(2026),
          camera: const Value('Sony'),
          exposureTime: const Value(0.5),
        ),
      ]);
      await db.migration.onUpgrade(Migrator(db), 12, db.schemaVersion);
      final rows = await db.select(db.photos).get();
      expect(rows.firstWhere((r) => r.id == photo.id).exposureTime, isNull);
      expect(rows.firstWhere((r) => r.id != photo.id).exposureTime, 0.5);
      await repo.refreshImport(id, dir.path);
      final refreshed = await db.photosForImport(id);
      expect(refreshed.single.rating, 4);
      expect(refreshed.single.exposureTime, 0);
      final exported = buildExportPlan(
        exportSourcesFor(refreshed),
        const ExportPreset(template: template),
      );
      expect(exported.single.relPath, '20260928_091613_65538.jpg');
    },
  );

  test('import and its example borrow only the matching RAW count', () {
    final time = DateTime(2026, 9, 28, 9, 16, 13);
    IngestSource source(String path, [int? count]) =>
        IngestSource(path: path, capturedAt: time, shutterCount: count);
    final plan = buildPlan(
      sources: [
        source('/a/dsc_7416.NEF', 7177),
        source('/b/DSC_7416.JPG'),
        source('/a/DSC_7416.JPG'),
        source('/a/DSC_7416.HIF'),
        source('/a/DSC_7416.MOV'),
        source('/a/DSC_7416.JPEG', 8123),
      ],
      template: template,
    );
    expect(template.pathFor(plan.sampleInput!), '20260928_091613_7177.HIF');
    expect(plan.items.map((i) => i.relPath), [
      '20260928_091613_7177.HIF',
      '20260928_091613_8123.JPEG',
      '20260928_091613_7177.JPG',
      '20260928_091613_.MOV',
      '20260928_091613_7177.NEF',
      '20260928_091613_.JPG',
    ]);
  });

  test('a JPEG listed first shares the count from its paired NEF', () {
    final time = DateTime(2026, 9, 28, 9, 16, 13);
    final plan = planRenames(
      [
        RenameSource(path: '/s/DSC_7416.JPG', id: 1, capturedAt: time),
        RenameSource(
          path: '/s/DSC_7416.NEF',
          id: 2,
          capturedAt: time,
          shutterCount: 7177,
        ),
      ],
      template: template,
      exists: (_) => false,
    );
    expect(plan.map((i) => p.basename(i.target)), [
      '20260928_091613_7177.JPG',
      '20260928_091613_7177.NEF',
    ]);
  });

  test('missing count is blank but never loses the whole filename', () {
    final input = RenameInput(
      capturedAt: DateTime(2026),
      originalName: 'DSC0001.JPG',
      sequence: 1,
    );
    expect(template.unknownTokens(), isEmpty);
    expect(template.pathFor(input), '20260101_000000_.JPG');
    expect(
      const RenameTemplate('out/{shuttercount}').pathFor(input),
      'out/DSC0001.JPG',
    );
    expect(
      const RenameTemplate('{shuttercount}/{origname}').pathFor(input),
      'DSC0001.JPG',
    );
  });
}
