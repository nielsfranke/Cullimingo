import 'dart:io';

import 'package:cullimingo/core/db/database.dart';
import 'package:cullimingo/features/library/data/library_repository.dart';
import 'package:cullimingo/features/metadata/data/embedded_xmp.dart';
import 'package:cullimingo/features/metadata/data/metadata_repository.dart';
import 'package:cullimingo/features/metadata/data/xmp_sidecar.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

// GitHub #32: with "write into JPEG files" on, a mark lands in the JPEG's own
// XMP packet (what Lightroom Classic reads) as well as in the sidecar.
void main() {
  late AppDatabase db;
  late Directory tmp;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    tmp = await Directory.systemTemp.createTemp('cullimingo_embed');
  });

  tearDown(() async {
    await db.close();
    await tmp.delete(recursive: true);
  });

  Future<(int importId, int photoId, String path)> importOneJpeg() async {
    final path = p.join(tmp.path, 'a.jpg');
    File(path).writeAsBytesSync(img.encodeJpg(img.Image(width: 8, height: 8)));
    final repo = LibraryRepository(db);
    final importId = await repo.importFolder(tmp.path);
    final photo = (await repo.watchImport(importId).first).single;
    return (importId, photo.id, path);
  }

  test('off by default: the JPEG itself is never touched', () async {
    final (_, id, path) = await importOneJpeg();
    final before = File(path).readAsBytesSync();
    await db.setRating(id, 4);
    await MetadataRepository(db).writeSidecarForPhoto(id);

    expect(File(path).readAsBytesSync(), before);
    expect((await readSidecar(path))?.rating, 4);
  });

  test(
    'on: the rating is embedded and a refresh sees no outside edit',
    () async {
      final (importId, id, path) = await importOneJpeg();
      await db.setRating(id, 5);
      await MetadataRepository(
        db,
        embedInJpeg: () => true,
      ).writeSidecarForPhoto(id);

      expect((await readEmbeddedXmp(path))?.rating, 5);
      expect((await readSidecar(path))?.rating, 5);
      // The photo is still a decodable JPEG.
      expect(img.decodeJpg(File(path).readAsBytesSync()), isNotNull);

      // Our own write must not show up as "1 changed" on the next ⌘R.
      final result = await LibraryRepository(
        db,
      ).refreshImport(importId, tmp.path);
      expect(result.changedPaths, isEmpty);
    },
  );
}
