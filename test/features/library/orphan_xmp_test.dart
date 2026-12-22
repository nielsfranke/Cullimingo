import 'dart:io';

import 'package:cullimingo/features/library/data/folder_scanner.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory root;
  setUp(() => root = Directory.systemTemp.createTempSync('cm_xmp'));
  tearDown(() => root.deleteSync(recursive: true));

  String add(String name, [String? folder]) {
    final dir = folder == null ? root : Directory(p.join(root.path, folder))
      ..createSync();
    final file = File(p.join(dir.path, name))..writeAsStringSync('untouched');
    return file.path;
  }

  Future<List<String>> found({bool recursive = true}) async {
    final result = await scanOrphanedXmps(root.path, recursive: recursive);
    expect(result.unreadable, isEmpty);
    return result.paths;
  }

  test('reports per-file and numbered XMPs in photo-free folders', () async {
    final variant = add('shot_101.ARW.XMP');
    final base = add('shot.ARW.xmp');
    add('shot.xmp');
    add('shot_01.ARW.dtdata');
    add('preset.1.xmp');
    add('vacation.jpg.xmp.bak');
    expect(await found(), [base, variant]);
    expect(File(variant).readAsStringSync(), 'untouched');
    expect(File(base).readAsStringSync(), 'untouched');
    add('SHOT.arw');
    expect(await found(), isEmpty);
  });

  test(
    'real numbered photos and versions without a base XMP are safe',
    () async {
      add('IMG_0001.CR2');
      add('IMG_0001.CR2.xmp');
      add('IMG_0001_01.cr2.xmp');
      add('IMG_0001_100.CR2.xmp');
      add('holiday.jpg.NEF');
      add('holiday.jpg.xmp');
      add('pair.jpg');
      final missing = add('pair.NEF.xmp');
      expect(await found(), [missing]);
    },
  );

  test('only the same folder can supply a photo', () async {
    add('image.DNG');
    final other = add('image_01.DNG.xmp', 'Other');
    final top = add('DSC_0001.NEF.xmp');
    add('._shot.NEF.xmp');
    add('missing.ARW.xmp', '.trash');
    add('missing.ARW.xmp', '_Rejected');
    expect(await found(recursive: false), [top]);
    expect(await found(), [top, other]..sort());
  });

  test('same name in sibling folders needs a local owner', () async {
    add('image.DNG', 'One');
    add('image.DNG.xmp', 'One');
    final orphan = add('image.DNG.xmp', 'Two');
    expect(await found(), [orphan]);
  });

  test(
    'composed and decomposed accents match but are never stripped',
    () async {
      add('MÜLLER.CR2');
      add('Mu\u0308ller.CR2.xmp');
      add('Mu\u0308ller_01.cr2.xmp');
      add('Gru\u0308n.ARW');
      add('Grün.arw.xmp');
      final distinct = add('Muller.CR2.xmp');
      expect(await found(), [distinct]);
    },
  );

  test('a camera number can also name a version', () async {
    final xmp = add('IMG_0001.CR2.xmp');
    expect(await found(), [xmp]);
    add('IMG.CR2');
    expect(await found(), isEmpty);
  });

  test('ambiguous stems include unsupported formats, but not masks', () async {
    add('IMG.v2.xmp');
    add('IMG.v2.jpg');
    for (final ext in ['fff', 'exr', 'mov']) {
      add('frame_$ext.ARW.$ext');
      add('frame_$ext.arw.xmp');
      add('other.$ext.xmp');
    }
    add('missing.ARW.dtdata');
    add('missing.ARW.dop');
    final missing = add('missing.ARW.xmp');
    expect(await found(), [missing]);
  });

  test('an empty mount point cannot confirm a clean scan', () async {
    final result = await scanOrphanedXmps(root.path, recursive: true);
    expect(result.unreadable.single.reason, contains('No files to check'));
    expect(result.paths, isEmpty);
  });

  test('one unreadable subfolder suppresses all results', () async {
    final path = add('missing.NEF.xmp');
    final locked = p.join(root.path, 'locked');
    final result = await walkOrphanedXmps(
      root.path,
      recursive: true,
      lister: (_) async* {
        yield File(path);
        throw FileSystemException('Permission denied', locked);
      },
    );
    expect(result.unreadable.single.path, locked);
    expect(result.paths, isEmpty);
  });

  test('rechecks XMPs and all possible owners after a stale listing', () async {
    final keep = add('keep.ARW.xmp');
    add('arriving_01.ARW.xmp');
    add('photo.NEF.xmp');
    add('shared.JPG.xmp');
    final first = [
      ...root.listSync(),
      File(p.join(root.path, 'removed.ARW.xmp')),
    ];
    add('ARRIVING.arw');
    add('photo.NEF');
    add('shared.JPG.exr');
    add('late.NEF.xmp');
    final result = await walkOrphanedXmps(
      root.path,
      recursive: true,
      lister: (_) => Stream.fromIterable(first),
    );
    expect(result.unreadable, isEmpty);
    expect(result.paths, [keep]);
  });

  test('a folder lost during confirmation invalidates the report', () async {
    final path = add('missing.NEF.xmp');
    final gone = p.join(root.path, 'gone');
    final result = await walkOrphanedXmps(
      root.path,
      recursive: true,
      lister: (_) => Stream.fromIterable([
        File(path),
        File(p.join(gone, 'gone.ARW.xmp')),
      ]),
    );
    expect(result.unreadable, isNotEmpty);
    expect(result.paths, isEmpty);
  });

  test('a vanished root is reported as unreadable', () async {
    final missing = p.join(root.path, 'removed');
    expect((await scanFolder(missing)).complete, isFalse);
    final result = await scanOrphanedXmps(missing, recursive: true);
    expect(result.unreadable, isNotEmpty);
    expect(result.paths, isEmpty);
  });

  test(
    'a link may own an XMP but is never followed as a directory',
    () async {
      final target = add('original.NEF', '.hidden');
      Link(p.join(root.path, 'linked.NEF')).createSync(target);
      add('linked_01.NEF.xmp');
      add('missing.CR2.xmp', '.hidden');
      Link(p.join(root.path, 'other')).createSync(p.dirname(target));
      expect(await found(), isEmpty);
    },
    skip: Platform.isWindows,
  );
}
