import 'dart:io';

import 'package:cullimingo/core/db/database.dart';
import 'package:cullimingo/core/files/move_to_trash.dart';
import 'package:cullimingo/features/cull/data/reject_deleter.dart';
import 'package:cullimingo/features/metadata/data/metadata_repository.dart';
import 'package:cullimingo/features/metadata/data/xmp_codec.dart';
import 'package:cullimingo/features/metadata/data/xmp_merge.dart';
import 'package:cullimingo/features/metadata/data/xmp_sidecar.dart';
import 'package:cullimingo/features/metadata/domain/xmp_data.dart';
import 'package:cullimingo/shared/models/cull_marks.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// A sidecar the way darktable 5 writes it (trimmed), with the given
/// rating, colour labels and optional extra attributes.
String darktablePacket({
  int rating = 0,
  List<int> labels = const [],
  String extra = '',
}) {
  final seq = labels.isEmpty
      ? ''
      : '<darktable:colorlabels><rdf:Seq>'
            '${labels.map((l) => '<rdf:li>$l</rdf:li>').join()}'
            '</rdf:Seq></darktable:colorlabels>';
  return '<?xml version="1.0" encoding="UTF-8"?>\n'
      '<x:xmpmeta xmlns:x="adobe:ns:meta/" x:xmptk="XMP Core 4.4.0-Exiv2">\n'
      ' <rdf:RDF xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#">\n'
      '  <rdf:Description rdf:about=""\n'
      '    xmlns:xmp="http://ns.adobe.com/xap/1.0/"\n'
      '    xmlns:dc="http://purl.org/dc/elements/1.1/"\n'
      '    xmlns:lr="http://ns.adobe.com/lightroom/1.0/"\n'
      '    xmlns:darktable="http://darktable.sf.net/"\n'
      '   xmp:Rating="$rating"\n'
      '   darktable:xmp_version="5"$extra>\n'
      '   $seq\n'
      '   <darktable:history><rdf:Seq/></darktable:history>\n'
      '  </rdf:Description>\n'
      ' </rdf:RDF>\n'
      '</x:xmpmeta>\n';
}

void main() {
  group('codec', () {
    test('darktable dialect: reject is rating -1, colour is a dt label', () {
      final xmp = encodeXmp(
        const XmpData(
          rating: 3,
          color: ColorLabel.purple,
          flag: PickFlag.reject,
        ),
        darktable: true,
      );
      expect(xmp, contains('xmp:Rating="-1"'));
      expect(xmp, isNot(contains('xmp:Label')));
      expect(xmp, isNot(contains('cullimingo:flag')));
      expect(xmp, contains('<rdf:li>4</rdf:li>'));
      final back = decodeXmp(xmp);
      expect(back.flag, PickFlag.reject);
      expect(back.rating, 0);
      expect(back.color, ColorLabel.purple);
    });

    test('darktable dialect writes rating 0 and keeps a pick', () {
      final xmp = encodeXmp(
        const XmpData(flag: PickFlag.pick),
        darktable: true,
      );
      // Without a rating darktable would import the photo with one star.
      expect(xmp, contains('xmp:Rating="0"'));
      expect(decodeXmp(xmp).flag, PickFlag.pick);
    });

    test('Lightroom-style rating -1 reads as a reject', () {
      final lr = encodeXmp(const XmpData()).replaceFirst(
        'xmlns:cullimingo',
        'xmp:Rating="-1" xmlns:cullimingo',
      );
      final back = decodeXmp(lr);
      expect(back.flag, PickFlag.reject);
      expect(back.rating, 0);
    });

    test('reads darktable labels, but xmp:Label wins like in darktable', () {
      expect(
        decodeXmp(darktablePacket(rating: 2, labels: [2, 0])).color,
        ColorLabel.green,
      );
      expect(
        decodeXmp(
          darktablePacket(labels: [2], extra: '\n   xmp:Label="Red"'),
        ).color,
        ColorLabel.red,
      );
    });

    test("darktable's automatic tags are not adopted as keywords", () {
      final packet = darktablePacket(rating: 1).replaceFirst(
        '   <darktable:history>',
        [
          '<dc:subject><rdf:Bag>',
          for (final k in ['arw', 'darktable', 'format', 'wedding'])
            '<rdf:li>$k</rdf:li>',
          '</rdf:Bag></dc:subject>',
          '<lr:hierarchicalSubject><rdf:Bag>',
          for (final k in ['darktable|format|arw', 'wedding'])
            '<rdf:li>$k</rdf:li>',
          '</rdf:Bag></lr:hierarchicalSubject>',
          '<darktable:history>',
        ].join('\n'),
      );
      expect(decodeXmp(packet).keywords, ['wedding']);
    });

    test('darktable un-reject beats our leftover reject flag', () {
      final packet = darktablePacket(rating: 3).replaceFirst(
        'xmlns:darktable',
        'xmlns:cullimingo="$kCullimingoNs" cullimingo:flag="reject" '
            'xmlns:darktable',
      );
      final back = decodeXmp(packet);
      expect(back.flag, PickFlag.none);
      expect(back.rating, 3);
    });
  });

  group('merge', () {
    test('a darktable sidecar stays darktable even with the setting off', () {
      final merged = mergeXmp(
        darktablePacket(rating: 1),
        const XmpData(rating: 4, color: ColorLabel.blue),
      );
      expect(merged, contains('Rating="4"'));
      expect(merged, isNot(contains('Label=')));
      expect(decodeXmp(merged).color, ColorLabel.blue);
      // darktable's own data survives.
      expect(merged, contains('darktable:history'));
      expect(merged, contains('xmp_version="5"'));
    });

    test('extra darktable labels survive while the colour is unchanged', () {
      final merged = mergeXmp(
        darktablePacket(rating: 1, labels: [1, 3]),
        const XmpData(rating: 5, color: ColorLabel.yellow),
      );
      expect(merged, contains('<rdf:li>1</rdf:li>'));
      expect(merged, contains('<rdf:li>3</rdf:li>'));
      final changed = mergeXmp(
        darktablePacket(labels: [1, 3]),
        const XmpData(color: ColorLabel.red),
      );
      expect(changed, isNot(contains('<rdf:li>3</rdf:li>')));
      expect(decodeXmp(changed).color, ColorLabel.red);
    });

    test('switching an LR sidecar to darktable drops its xmp:Label', () {
      final lr = encodeXmp(const XmpData(rating: 2, color: ColorLabel.green));
      final merged = mergeXmp(
        lr,
        const XmpData(rating: 2, color: ColorLabel.green),
        darktable: true,
      );
      expect(merged, isNot(contains('xmp:Label')));
      expect(decodeXmp(merged).color, ColorLabel.green);
    });
  });

  group('sidecar path', () {
    String choose(
      String path, {
      bool raw = false,
      bool file = false,
      bool stem = false,
      bool forWrite = false,
    }) => chooseSidecarPath(
      path,
      hasRawSibling: raw,
      hasFileSidecar: file,
      hasStemSidecar: stem,
      darktable: true,
      forWrite: forWrite,
    );

    test('darktable mode uses the per-file sidecar', () {
      expect(choose('/x/A.CR2'), '/x/A.CR2.xmp');
      expect(choose('/x/A.CR2', file: true, stem: true), '/x/A.CR2.xmp');
      expect(choose('/x/A.JPG'), '/x/A.JPG.xmp');
      // Earlier marks in the stem sidecar are still read until the first
      // write creates the per-file one.
      expect(choose('/x/A.CR2', stem: true), '/x/A.xmp');
      expect(choose('/x/A.CR2', stem: true, forWrite: true), '/x/A.CR2.xmp');
    });
  });

  group('repository', () {
    late AppDatabase db;
    late Directory tmp;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      tmp = await Directory.systemTemp.createTemp('cullimingo_dt');
    });

    tearDown(() async {
      await db.close();
      await tmp.delete(recursive: true);
    });

    test('darktable mode writes IMG.CR2.xmp and reads it back', () async {
      final raw = p.join(tmp.path, 'IMG_1.CR2');
      File(raw).writeAsStringSync('x');
      // An older Lightroom-form sidecar with marks from before the switch.
      File(
        p.join(tmp.path, 'IMG_1.xmp'),
      ).writeAsStringSync(encodeXmp(const XmpData(rating: 2)));
      final importId = await db.createImport(sourcePath: tmp.path);
      await db.insertPhotos([
        PhotosCompanion.insert(
          importId: Value(importId),
          path: raw,
          mtime: DateTime(2026, 6),
        ),
      ]);
      final meta = MetadataRepository(db, darktableSidecars: () => true);

      // The stem sidecar's marks are adopted until the per-file one exists.
      await meta.applySidecarsForImport(importId);
      var row = (await db.photosForImport(importId)).single;
      expect(row.rating, 2);

      await db.setFlag(row.id, PickFlag.reject);
      await meta.writeSidecarForPhoto(row.id);
      final dt = File(p.join(tmp.path, 'IMG_1.CR2.xmp'));
      expect(dt.existsSync(), isTrue);
      expect(dt.readAsStringSync(), contains('xmp:Rating="-1"'));

      // Our own write isn't mistaken for an outside edit…
      expect((await meta.syncSidecarsFromDisk(importId)).isEmpty, isTrue);
      // …but darktable un-rejecting it with 4 stars is adopted.
      dt.writeAsStringSync(darktablePacket(rating: 4, labels: [0]));
      final later = DateTime.now().add(const Duration(seconds: 5));
      dt.setLastModifiedSync(later);
      await meta.syncSidecarsFromDisk(importId);
      row = (await db.photosForImport(importId)).single;
      expect(row.flag, PickFlag.none);
      expect(row.rating, 4);
      expect(row.colorLabel, ColorLabel.red);
    });

    test('a darktable-only sidecar is read with the setting off', () async {
      final raw = p.join(tmp.path, 'IMG_2.NEF');
      File(raw).writeAsStringSync('x');
      File('$raw.xmp').writeAsStringSync(darktablePacket(rating: -1));
      expect(await resolveSidecarPath(raw), '$raw.xmp');
      expect((await readSidecar(raw))!.flag, PickFlag.reject);
    });

    test('trashing a reject takes both of its RAW sidecars', () async {
      final raw = p.join(tmp.path, 'IMG_3.ARW');
      File(raw).writeAsStringSync('x');
      File(p.join(tmp.path, 'IMG_3.xmp')).writeAsStringSync('x');
      File('$raw.xmp').writeAsStringSync('x');
      final importId = await db.createImport(sourcePath: tmp.path);
      await db.insertPhotos([
        PhotosCompanion.insert(
          importId: Value(importId),
          path: raw,
          mtime: DateTime(2026, 6),
          flag: const Value(PickFlag.reject),
        ),
      ]);
      final calls = <List<String>>[];
      await deleteRejectedPhotos(
        db: db,
        importId: importId,
        rejects: await db.photosForImport(importId),
        trash: (paths, {onProgress}) async {
          calls.add(paths);
          return TrashResult(trashed: paths.length, failed: const []);
        },
      );
      expect(calls.last, [p.join(tmp.path, 'IMG_3.xmp'), '$raw.xmp']);
    });
  });
}
