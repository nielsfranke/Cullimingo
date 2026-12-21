import 'dart:io';

import 'package:cullimingo/core/files/sidecar_path.dart';
import 'package:cullimingo/core/files/verified_copy.dart';
import 'package:cullimingo/core/naming/rename_template.dart';
import 'package:cullimingo/features/handoff/data/transfer_service.dart';
import 'package:cullimingo/features/ingest/data/ingest_service.dart';
import 'package:cullimingo/features/library/data/folder_scanner.dart';
import 'package:cullimingo/features/naming/data/rename_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory dir;
  late String raw;
  File file(String name) => File(p.join(dir.path, name));
  const suffixes = [
    '.ARW',
    '.ARW.xmp',
    '.ARW.dtdata',
    '_01.ARW.xmp',
    '_03.ARW.xmp',
    '_03.ARW.dtdata',
    '_100.ARW.xmp',
  ];
  setUp(() {
    dir = Directory.systemTemp.createTempSync('cm_sidecars');
    for (final suffix in suffixes) {
      file('a.b$suffix').writeAsStringSync(suffix);
    }
    raw = file('a.b.ARW').path;
  });
  tearDown(() => dir.deleteSync(recursive: true));

  Future<List<RenameItem>> plan() => buildRenamePlan(
    [RenameSource(id: 1, path: raw, capturedAt: DateTime(2026))],
    template: const RenameTemplate('new'),
  );

  test('ingest carries the entire family to both destinations', () async {
    final scan = await scanFolder(dir.path);
    final source = scan.files.single;
    final ingest = buildPlan(
      sources: [
        IngestSource(
          path: source.path,
          capturedAt: source.mtime,
          companions: source.companions,
        ),
      ],
      template: const RenameTemplate('shoot/frame'),
    );
    final roots = [file('library').path, file('backup').path];
    final ticks = await runIngest(
      plan: ingest,
      destinationRoots: roots,
      copier: verifiedCopy,
    ).toList();
    expect(ticks.single.last.ok, isTrue);
    for (final root in roots) {
      for (final suffix in suffixes) {
        expect(
          File(p.join(root, 'shoot', 'frame$suffix')).readAsStringSync(),
          suffix,
        );
      }
    }
  });

  test('a real numbered photo and a JPEG keep their own XMP', () async {
    file('a.b_01.ARW').writeAsStringSync('real photo');
    file('a.b.JPG').writeAsStringSync('jpeg');
    file('a.b_03.JPG.xmp').writeAsStringSync('jpeg variant');
    final scan = await scanFolder(dir.path);
    List<String> companions(String name) => scan.files
        .singleWhere((s) => s.path == file(name).path)
        .companions
        .map(p.basename)
        .toList();
    expect(companions('a.b_01.ARW'), ['a.b_01.ARW.xmp']);
    expect(companions('a.b.JPG'), ['a.b_03.JPG.xmp']);
    expect(companions('a.b.ARW'), isNot(contains('a.b_01.ARW.xmp')));
    expect(companions('a.b.ARW'), isNot(contains('a.b_03.JPG.xmp')));
    expect(darktableVersion('a.b_1.ARW.xmp'), isNull);
    expect(darktableVersion('a.b_00.ARW.xmp'), isNull);
  });

  test('rename avoids an occupied variant and moves every sidecar', () async {
    file('new_03.ARW.xmp').writeAsStringSync('bystander');
    final rename = await plan();
    expect(rename.single.target, file('new_2.ARW').path);
    expect((await runRename(rename)).single.ok, isTrue);
    for (final suffix in suffixes) {
      expect(file('new_2$suffix').readAsStringSync(), suffix);
      expect(file('a.b$suffix').existsSync(), isFalse);
    }
    expect(file('new_03.ARW.xmp').readAsStringSync(), 'bystander');
  });

  test('rollback restores the family when a sidecar target appears', () async {
    final rename = await plan();
    file('new_03.ARW.xmp').writeAsStringSync('new edit');
    expect((await runRename(rename)).single.outcome, RenameOutcome.error);
    for (final suffix in suffixes) {
      expect(file('a.b$suffix').readAsStringSync(), suffix);
    }
    expect(file('new_03.ARW.xmp').readAsStringSync(), 'new edit');
    expect(dir.listSync().length, suffixes.length + 1);
  });

  test('a move leaves every source in place on a variant conflict', () async {
    final transfer = await buildTransferPlan([raw]);
    final dest = Directory(file('dest').path)..createSync();
    final conflict = File(p.join(dest.path, 'a.b_03.ARW.xmp'))
      ..writeAsStringSync('other version');
    final ticks = await runTransfer(
      plan: transfer,
      destinationRoot: dest.path,
      mode: TransferMode.move,
      copier: verifiedCopy,
    ).toList();
    expect(ticks.single.last.ok, isFalse);
    expect(conflict.readAsStringSync(), 'other version');
    for (final suffix in suffixes) {
      expect(file('a.b$suffix').readAsStringSync(), suffix);
    }
  });

  test(
    'a duplicate never attaches to a real file at the destination',
    () async {
      final dest = Directory(file('dest').path)..createSync();
      final real = File(p.join(dest.path, 'a.b_03.ARW'))
        ..writeAsStringSync('B');
      final ticks = await runTransfer(
        plan: await buildTransferPlan([raw]),
        destinationRoot: dest.path,
        mode: TransferMode.move,
        copier: verifiedCopy,
      ).toList();
      expect(ticks.single.last.outcome, CopyOutcome.conflict);
      expect(real.readAsStringSync(), 'B');
      expect(File('${real.path}.xmp').existsSync(), isFalse);
      expect(File(raw).existsSync(), isTrue);
    },
  );

  test('a late collision rolls back even a chain of reused names', () {
    file('b.ARW').writeAsStringSync('B');
    file('b_01.ARW.xmp').writeAsStringSync('B edit');
    file('c_01.ARW.xmp').writeAsStringSync('occupied');
    final results = applyRenamePlan([
      RenameItem(photoId: 1, source: raw, target: file('b.ARW').path),
      RenameItem(
        photoId: 2,
        source: file('b.ARW').path,
        target: file('c.ARW').path,
        sidecars: [
          (
            source: file('b_01.ARW.xmp').path,
            target: file('c_01.ARW.xmp').path,
          ),
        ],
      ),
    ]);
    expect(results.every((r) => r.outcome == RenameOutcome.error), isTrue);
    expect(File(raw).readAsStringSync(), '.ARW');
    expect(file('b.ARW').readAsStringSync(), 'B');
    expect(file('b_01.ARW.xmp').readAsStringSync(), 'B edit');
    expect(file('c_01.ARW.xmp').readAsStringSync(), 'occupied');
    expect(file('c.ARW').existsSync(), isFalse);
  });

  test('a sidecar-free move cannot claim a destination duplicate', () async {
    final src = Directory(file('incoming').path)..createSync();
    final real = File(p.join(src.path, 'a.b_01.ARW'))..writeAsStringSync('B');
    final ticks = await runTransfer(
      plan: await buildTransferPlan([real.path]),
      destinationRoot: dir.path,
      mode: TransferMode.move,
      copier: verifiedCopy,
    ).toList();
    expect(ticks.single.last.outcome, CopyOutcome.conflict);
    expect(real.readAsStringSync(), 'B');
    expect(file('a.b_01.ARW').existsSync(), isFalse);
    expect(file('a.b_01.ARW.xmp').readAsStringSync(), '_01.ARW.xmp');
  });

  test('an orphan XMP does not block a numbered camera file', () async {
    final src = file('incoming.CR2')..writeAsStringSync('photo');
    final orphan = file('IMG_0001.CR2.xmp')..writeAsStringSync('marks');
    final result = await runIngest(
      plan: IngestPlan([
        IngestItem(source: src.path, relPath: 'IMG_0001.CR2'),
      ]),
      destinationRoots: [dir.path],
      copier: verifiedCopy,
    ).single;
    expect(result.last.outcome, CopyOutcome.copied);
    expect(file('IMG_0001.CR2').readAsStringSync(), 'photo');
    expect(orphan.readAsStringSync(), 'marks');
  });

  test('an ingest checks the backup for occupied virtual names too', () async {
    final src = file('incoming.ARW')..writeAsStringSync('B');
    final primary = file('library').path;
    final ticks = await runIngest(
      plan: IngestPlan([
        IngestItem(source: src.path, relPath: 'a.b_03.ARW'),
      ]),
      destinationRoots: [primary, dir.path],
      copier: verifiedCopy,
    ).toList();
    expect(ticks.single.last.outcome, CopyOutcome.conflict);
    expect(file('a.b_03.ARW').existsSync(), isFalse);
    expect(File(p.join(primary, 'a.b_03.ARW')).existsSync(), isFalse);
  });

  test('rename leaves a virtual destination name with its original', () async {
    final src = file('incoming.ARW')..writeAsStringSync('B');
    final rename = await buildRenamePlan(
      [RenameSource(id: 2, path: src.path, capturedAt: DateTime(2026))],
      template: const RenameTemplate('a.b_01'),
    );
    expect(rename.single.target, file('a.b_01_2.ARW').path);
  });

  test(
    'a mask reserves a virtual name but an existing photo can resume',
    () async {
      file('a.b_03.ARW.xmp').deleteSync();
      final original = file('incoming.ARW')..writeAsStringSync('B');
      final ingest = IngestPlan([
        IngestItem(source: original.path, relPath: 'a.b_03.ARW'),
      ]);
      Future<CopyOutcome> attempt() async {
        final result = await runIngest(
          plan: ingest,
          destinationRoots: [dir.path],
          copier: verifiedCopy,
        ).single;
        return result.last.outcome;
      }

      expect(await attempt(), CopyOutcome.conflict);
      file('a.b_03.ARW').writeAsStringSync('B');
      expect(await attempt(), CopyOutcome.skipped);
      expect(file('a.b_03.ARW.dtdata').readAsStringSync(), '_03.ARW.dtdata');
    },
  );

  test('version suffixes follow relative filenames too', () {
    expect(
      followSidecarPath('frame_02.ARW.xmp', 'frame.ARW', 'new.ARW'),
      'new_02.ARW.xmp',
    );
    expect(
      followSidecarPath('frame_02.ARW.xmp', 'frame_02.ARW', 'new.ARW'),
      'new.ARW.xmp',
    );
  });

  test('flattening two folders reserves virtual photo names', () {
    final used = <String>{};
    expect(
      reservePhotoPath('a.b.ARW', used, raw, [
        file('a.b_01.ARW.xmp').path,
      ]),
      'a.b.ARW',
    );
    expect(reservePhotoPath('a.b_01.ARW', used, 'x.ARW', []), 'a.b_01_2.ARW');
  });
}
