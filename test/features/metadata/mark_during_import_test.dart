import 'dart:io';
import 'dart:typed_data';

import 'package:cullimingo/core/cache/preview_cache.dart';
import 'package:cullimingo/core/db/database.dart';
import 'package:cullimingo/core/files/exif_reader.dart';
import 'package:cullimingo/core/raw/jpeg_orientation_writer.dart';
import 'package:cullimingo/core/raw/orientation_math.dart';
import 'package:cullimingo/core/raw/preview_extractor.dart';
import 'package:cullimingo/features/cull/presentation/cull_providers.dart';
import 'package:cullimingo/features/export/data/export_encoder.dart';
import 'package:cullimingo/features/library/data/library_repository.dart';
import 'package:cullimingo/features/metadata/data/embedded_xmp.dart';
import 'package:cullimingo/features/metadata/data/metadata_repository.dart';
import 'package:cullimingo/features/metadata/data/xmp_codec.dart';
import 'package:cullimingo/features/metadata/data/xmp_sidecar.dart';
import 'package:cullimingo/features/metadata/domain/iptc_core.dart';
import 'package:cullimingo/features/metadata/domain/xmp_data.dart';
import 'package:cullimingo/shared/models/cull_marks.dart';
import 'package:drift/drift.dart' show BooleanExpressionOperators, Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

// The grid is live while an import still reads EXIF and marks. A photo marked
// in that time must keep what its files say about everything else.

/// A packet as Lightroom writes it.
const _packet =
    '<x:xmpmeta xmlns:x="adobe:ns:meta/"> '
    '<rdf:RDF xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#"> '
    '<rdf:Description rdf:about="" '
    'xmlns:xmp="http://ns.adobe.com/xap/1.0/" '
    'xmlns:tiff="http://ns.adobe.com/tiff/1.0/" '
    'xmlns:photoshop="http://ns.adobe.com/photoshop/1.0/" '
    'xmlns:dc="http://purl.org/dc/elements/1.1/" '
    'xmp:Rating="2" xmp:Label="Red" tiff:Orientation="6" '
    'photoshop:City="Bern"> '
    '<dc:description><rdf:Alt><rdf:li xml:lang="x-default">Bears</rdf:li> '
    '</rdf:Alt></dc:description> '
    '<dc:subject><rdf:Bag><rdf:li>zoo</rdf:li></rdf:Bag></dc:subject>'
    '</rdf:Description></rdf:RDF></x:xmpmeta>';

/// An image whose EXIF says [orientation]. Its name can still end in `.nef`.
Uint8List _image(int orientation, {String? xmp}) {
  final bytes = Uint8List.fromList(
    img.encodeJpg(img.Image(width: 8, height: 8)),
  );
  final turned = setJpegOrientation(bytes, orientation)!;
  return xmp == null ? turned : embedXmpInJpeg(turned, xmp);
}

class _NoPreviews implements PreviewExtractor {
  @override
  Future<Uint8List?> thumbnail(
    String path, {
    int longEdge = 512,
    CancelToken? cancel,
    JobPriority priority = JobPriority.visible,
  }) async => null;
}

void main() {
  late AppDatabase db;
  late MetadataRepository meta;
  late Directory tmp;
  late int importId;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    meta = MetadataRepository(db);
    tmp = await Directory.systemTemp.createTemp('cullimingo_import');
    importId = await db.createImport(sourcePath: tmp.path);
  });

  tearDown(() async {
    await db.close();
    await tmp.delete(recursive: true);
  });

  String path(String name) => p.join(tmp.path, name);

  /// A photo as the first pass of an import inserts it.
  Future<int> scanned(String name) async {
    await db.insertPhotos([
      PhotosCompanion.insert(
        importId: Value(importId),
        path: path(name),
        mtime: DateTime(2026, 6),
        keywordsEdited: const Value(null),
      ),
    ]);
    return (await db.photosForImport(importId)).single.id;
  }

  Future<int> raw({int orientation = 1}) {
    File(path('a.nef')).writeAsBytesSync(_image(orientation));
    File(path('a.xmp')).writeAsStringSync(_packet);
    return scanned('a.nef');
  }

  /// What the EXIF pass stores for a photo with [orientation]. Like the import
  /// it leaves photos alone whose EXIF was read when they were marked.
  Future<void> exif(int id, {int orientation = 1}) =>
      (db.update(
        db.photos,
      )..where((t) => t.id.equals(id) & t.exposureTime.isNull())).write(
        PhotosCompanion(
          orientation: Value(orientation),
          exposureTime: const Value(0),
        ),
      );

  Future<Photo> row(int id) async => (await db.photoById(id))!;

  void expectRest(XmpData data, {int? orientation = 6}) {
    expect(data.iptc.caption, 'Bears');
    expect(data.iptc.city, 'Bern');
    expect(data.keywords, ['zoo']);
    expect(data.orientation, orientation);
  }

  for (final exifFirst in [true, false]) {
    test('a rating keeps the rest (EXIF first: $exifFirst)', () async {
      final id = await raw();
      if (exifFirst) await exif(id);
      await db.setRating(id, 4);
      await meta.writeSidecarForPhoto(id);
      final written = (await readSidecar(path('a.nef')))!;
      expectRest(written);
      expect(written.rating, 4);
      expect(written.color, ColorLabel.red);

      if (!exifFirst) await exif(id);
      await meta.applySidecarsForImport(importId);
      final photo = await row(id);
      expect(photo.rating, 4);
      expect(photo.colorLabel, ColorLabel.red);
      expect(photo.iptc.caption, 'Bears');
      expect(photo.userRotation, 1);
    });
  }

  test('a rating while the import reads the marks keeps the rest', () async {
    final id = await raw();
    await exif(id);
    final import = meta.applySidecarsForImport(importId);
    await db.photosForImport(importId);
    await db.setRating(id, 4);
    await Future.wait([import, meta.writeSidecarForPhoto(id)]);
    expectRest((await readSidecar(path('a.nef')))!);
    expect((await row(id)).rating, 4);
    expect((await row(id)).userRotation, 1);
  });

  test('marked before and after the EXIF, the rotation survives', () async {
    final id = await raw();
    await db.setRating(id, 4);
    await meta.writeSidecarForPhoto(id);
    await exif(id);
    await db.setRating(id, 5);
    await meta.applySidecarsForImport(importId);
    await meta.writeSidecarForPhoto(id);
    final written = (await readSidecar(path('a.nef')))!;
    expectRest(written);
    expect(written.rating, 5);
    expect((await row(id)).userRotation, 1);
  });

  test('no rotation is made up for a portrait photo', () async {
    final id = await raw(orientation: 6);
    // The sidecar only repeats what the EXIF says.
    await db.setRating(id, 4);
    await meta.writeSidecarForPhoto(id);
    await exif(id, orientation: 6);
    await meta.applySidecarsForImport(importId);
    expect((await row(id)).userRotation, 0);
  });

  test('what was changed here wins, field by field', () async {
    final id = await raw();
    await db.setColorLabel(id, ColorLabel.green);
    await db.setIptc(id, const IptcCore(caption: 'Mine'));
    await meta.writeSidecarForPhoto(id);
    final written = (await readSidecar(path('a.nef')))!;
    expect(written.color, ColorLabel.green);
    expect(written.rating, 2);
    expect(written.iptc.caption, 'Mine');
    expect(written.iptc.city, 'Bern');
  });

  test('a mark removed after the photo was read stays removed', () async {
    final id = await raw();
    await db.setFlag(id, PickFlag.pick);
    await meta.writeSidecarForPhoto(id);
    await db.setColorLabel(id, ColorLabel.none);
    await meta.writeSidecarForPhoto(id);
    await meta.applySidecarsForImport(importId);
    expect((await row(id)).colorLabel, ColorLabel.none);
    expect((await readSidecar(path('a.nef')))!.color, ColorLabel.none);
  });

  test('a JPEG with everything inside keeps it', () async {
    final embedding = MetadataRepository(db, embedInJpeg: () => true);
    final bytes = img.encodeJpg(img.Image(width: 8, height: 8));
    File(path('a.jpg')).writeAsBytesSync(
      embedXmpInJpeg(Uint8List.fromList(bytes), _packet),
    );
    final id = await scanned('a.jpg');
    await exif(id);
    await db.setRating(id, 4);
    await embedding.writeSidecarForPhoto(id);
    await embedding.applySidecarsForImport(importId);
    expectRest((await readSidecar(path('a.jpg')))!);
    final inside = (await readEmbeddedXmp(path('a.jpg')))!;
    expectRest(inside);
    expect(inside.color, ColorLabel.red);
    expect(inside.rating, 4);
    expect((await row(id)).iptc.caption, 'Bears');
  });

  test('a new sidecar gets the rotation from inside the JPEG', () async {
    File(path('a.jpg')).writeAsBytesSync(_image(1, xmp: _packet));
    final id = await scanned('a.jpg');
    await db.setRating(id, 4);
    await meta.writeSidecarForPhoto(id);
    expectRest((await readSidecar(path('a.jpg')))!);
  });

  test("a new darktable sidecar gets the other sidecar's rotation", () async {
    final darktable = MetadataRepository(db, darktableSidecars: () => true);
    final id = await raw();
    await db.setRating(id, 4);
    await darktable.writeSidecarForPhoto(id);
    expect(File(path('a.nef.xmp')).existsSync(), isTrue);
    final written = await readSidecar(
      path('a.nef'),
      resolver: SidecarResolver(darktable: true),
    );
    expect(written!.orientation, 6);
  });

  test('the import does not read back our own darktable sidecar', () async {
    final darktable = MetadataRepository(db, darktableSidecars: () => true);
    final id = await raw();
    await db.setRating(id, 4);
    await db.setFlag(id, PickFlag.reject);
    await darktable.writeSidecarForPhoto(id);
    await darktable.applySidecarsForImport(importId);
    // The file has no stars for a rejected photo, but we still know them.
    expect((await row(id)).rating, 4);
  });

  test('marked, quit before the EXIF was read, marked again', () async {
    final id = await raw();
    await db.setRating(id, 4);
    await meta.writeSidecarForPhoto(id);

    final restarted = MetadataRepository(db);
    final library = LibraryRepository(db, metadata: restarted);
    await library.refreshImport(importId, tmp.path);
    await restarted.syncSidecarsFromDisk(importId);
    await db.setRating(id, 5);
    await restarted.writeSidecarForPhoto(id);
    expectRest((await readSidecar(path('a.nef')))!);
  });

  test('an import that was cut short catches up on the EXIF', () async {
    File(path('a.nef')).writeAsBytesSync(_image(6));
    final id = await scanned('a.nef');
    await LibraryRepository(
      db,
      metadata: meta,
    ).refreshImport(importId, tmp.path);
    expect((await row(id)).orientation, 6);
    expect((await row(id)).width, 8);
  });

  test('two rewrites of one JPEG run one after the other', () async {
    final log = <String>[];
    Future<void> rewrite(String name) => meta.rewriteJpeg('a.jpg', () async {
      log.add('$name starts');
      await Future<void>.delayed(const Duration(milliseconds: 5));
      log.add('$name ends');
    });
    await Future.wait([rewrite('1'), rewrite('2')]);
    expect(log, ['1 starts', '1 ends', '2 starts', '2 ends']);
  });

  group('opening the folder above', () {
    late File photo;
    late LibraryRepository library;

    setUp(() async {
      Directory(path('sub')).createSync();
      photo = File(p.join(path('sub'), 'a.jpg'))..writeAsBytesSync(_image(1));
      library = LibraryRepository(db, metadata: meta);
      await photo.setLastModified(DateTime(2026, 6));
    });

    test('a photo turned by another app is not turned twice', () async {
      final sub = await library.importFolder(path('sub'));
      final id = (await db.photosForImport(sub)).single.id;
      photo.writeAsBytesSync(_image(6));
      File(
        path('sub/a.xmp'),
      ).writeAsStringSync(encodeXmp(const XmpData(orientation: 6)));
      final parent = await library.importFolder(tmp.path);
      await library.refreshImport(parent, tmp.path);
      await meta.syncSidecarsFromDisk(parent);
      expect((await row(id)).orientation, 6);
      expect((await row(id)).userRotation, 0);
    });

    test('an old row keeps its position', () async {
      final sub = await db.createImport(sourcePath: path('sub'));
      await db.insertPhotos([
        PhotosCompanion.insert(
          importId: Value(sub),
          path: photo.path,
          mtime: DateTime(2026, 6),
          width: const Value(8),
          latitude: const Value(47.37),
          longitude: const Value(8.54),
        ),
      ]);
      await library.importFolder(tmp.path);
      final known = (await db.photosForImport(sub)).single;
      expect(known.latitude, 47.37);
      expect(known.exposureTime, 0);
    });
  });

  group('through the grid', () {
    late CullController cull;

    setUp(() {
      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          metadataRepositoryProvider.overrideWithValue(meta),
          previewCacheProvider.overrideWithValue(
            PreviewCache(extractor: _NoPreviews()),
          ),
        ],
      );
      addTearDown(container.dispose);
      cull = container.read(cullControllerProvider.notifier);
    });

    test('a JPEG is turned from where its EXIF has it', () async {
      File(path('a.jpg')).writeAsBytesSync(_image(6));
      final id = await scanned('a.jpg');
      await cull.rotate(id, -1);
      expect((await readPhotoExif(File(path('a.jpg')))).orientation, 1);
      // The import read the file before it was turned.
      await exif(id, orientation: 6);
      expect((await row(id)).orientation, 1);
    });

    for (final (orientation, name) in [(1, 'turned'), (6, 'portrait')]) {
      test('a $name RAW is turned from where it was', () async {
        final id = await raw(orientation: orientation);
        await cull.rotate(id, 1);
        await exif(id, orientation: orientation);
        await meta.applySidecarsForImport(importId);
        final photo = await row(id);
        expect(rotateOrientation(photo.orientation, photo.userRotation), 3);
        expectRest((await readSidecar(path('a.nef')))!, orientation: 3);
      });
    }

    test('two quick turns of a JPEG both count', () async {
      File(path('a.jpg')).writeAsBytesSync(_image(1));
      final id = await scanned('a.jpg');
      await Future.wait([cull.rotate(id, 1), cull.rotate(id, 1)]);
      expect((await readPhotoExif(File(path('a.jpg')))).orientation, 3);
    });

    test('a RAW without any tags can be turned back', () async {
      File(path('a.nef')).writeAsBytesSync([1, 2, 3]);
      File(path('a.xmp')).writeAsStringSync(_packet);
      final id = await scanned('a.nef');
      // As an older version left it.
      await (db.update(db.photos)..where((t) => t.id.equals(id))).write(
        const PhotosCompanion(hasXmp: Value(true), userRotation: Value(1)),
      );
      await cull.rotate(id, -1);
      expect((await readSidecar(path('a.nef')))!.orientation, isNull);
    });

    test('undo brings back what the file said', () async {
      final id = await raw();
      // Pressed quickly: none of the files was read yet.
      await Future.wait([
        cull.setRating(id, 3),
        cull.setRating(id, 4),
        cull.setColor(id, ColorLabel.green),
      ]);
      await cull.undo();
      expect((await row(id)).colorLabel, ColorLabel.red);
      await cull.undo();
      expect((await row(id)).rating, 3);
      await cull.undo();
      expect((await row(id)).rating, 2);
      final written = (await readSidecar(path('a.nef')))!;
      expect(written.rating, 2);
      expect(written.color, ColorLabel.red);
      await cull.redo();
      expect((await row(id)).rating, 3);
    });

    test('undo before the file was read leaves it as it was', () async {
      final id = await raw();
      final marked = cull.setRating(id, 4);
      await db.photoById(id);
      await cull.undo();
      await marked;
      expect((await row(id)).rating, 2);
      expect((await readSidecar(path('a.nef')))!.rating, 2);
    });

    test('undo keeps a mark that was removed later on', () async {
      final id = await raw();
      await cull.setRating(id, 4);
      await cull.setRating(id, 0);
      await cull.setRating(id, 5);
      await cull.undo();
      expect((await row(id)).rating, 0);
    });

    test('undo after quick marks brings back the one before', () async {
      final id = await raw();
      await Future.wait([
        cull.setRating(id, 4),
        cull.setRating(id, 0),
        cull.setRating(id, 5),
      ]);
      await cull.undo();
      expect((await row(id)).rating, 0);
      expect((await readSidecar(path('a.nef')))!.rating, 0);
      await cull.undo();
      await cull.undo();
      expect((await row(id)).rating, 2);
    });

    test('a mark can be cleared before the file was read', () async {
      final id = await raw();
      await cull.setRating(id, 0);
      expect((await row(id)).rating, 0);
      final written = (await readSidecar(path('a.nef')))!;
      expect(written.rating, 0);
      expect(written.color, ColorLabel.red);
      await cull.undo();
      expect((await row(id)).rating, 2);
      await cull.redo();
      expect((await row(id)).rating, 0);
    });

    test('undo and redo before the file was read', () async {
      final id = await raw();
      await Future.wait([cull.setRating(id, 0), cull.undo(), cull.redo()]);
      expect((await row(id)).rating, 0);
      expect((await readSidecar(path('a.nef')))!.rating, 0);
    });

    test('undo takes back a turn made right after a mark', () async {
      final id = await raw();
      await Future.wait([
        cull.setColor(id, ColorLabel.green),
        cull.rotate(id, 1),
        cull.undo(),
      ]);
      final photo = await row(id);
      expect(photo.colorLabel, ColorLabel.green);
      expect(rotateOrientation(photo.orientation, photo.userRotation), 6);
    });

    test('of two quick IPTC edits the later one stays', () async {
      final id = await raw();
      await Future.wait([
        for (var i = 0; i < 6; i++)
          cull.editIptc(
            id,
            (photo) => photo.iptc.withOverrides({IptcField.headline: '$i'}),
          ),
      ]);
      expect((await row(id)).iptc.headline, '5');
      expect((await readSidecar(path('a.nef')))!.iptc.headline, '5');
    });

    test('an IPTC edit changes only its own field', () async {
      final id = await raw();
      await cull.editIptc(
        id,
        (photo) => photo.iptc.withOverrides({IptcField.headline: 'News'}),
      );
      final written = (await readSidecar(path('a.nef')))!;
      expect(written.iptc.headline, 'News');
      expectRest(written);
    });
  });
}
