import 'dart:io';

import 'package:cullimingo/core/naming/rename_template.dart';
import 'package:cullimingo/features/naming/data/rename_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// These plans are built from POSIX fixture paths; on Windows the service
/// joins with `\`. The logic is the same, so compare with `/` throughout.
String u(String path) => path.replaceAll(r'\', '/');

List<({String source, String target})> us(
  List<({String source, String target})> sidecars,
) => [for (final s in sidecars) (source: u(s.source), target: u(s.target))];

void main() {
  RenameSource src(String path, {int id = 0}) => RenameSource(
    id: id,
    path: path,
    capturedAt: DateTime(2026, 7, 3, 14, 30, 5),
    camera: 'ILCE-7M4',
  );

  group('planRenames', () {
    test('original counters keep pairs together and resolve collisions', () {
      final plan = planRenames(
        [
          src('/s/DSCF0042.RAF', id: 1),
          src('/s/DSCF0042.JPG', id: 2),
          src('/s/_SCF0042.RAF', id: 3),
        ],
        template: const RenameTemplate('{shoot}-{date:iso}-{originalcounter}'),
        shoot: 'Derby',
        exists: (path) => u(path) == '/s/DSCF0042.xmp',
      );
      expect(plan.map((item) => u(item.target)), [
        '/s/Derby-2026-07-03-0042.RAF',
        '/s/Derby-2026-07-03-0042.JPG',
        '/s/Derby-2026-07-03-0042_2.RAF',
      ]);
      expect(
        u(plan.first.sidecars.single.target),
        '/s/Derby-2026-07-03-0042.xmp',
      );
    });

    test(
      'numbers the sequence in list order and keeps files in their folder',
      () {
        final plan = planRenames(
          [src('/shoot/DSC0001.ARW', id: 1), src('/shoot/DSC0002.ARW', id: 2)],
          template: const RenameTemplate('{YYYY}/{shoot}_{seq:3}'),
          shoot: 'Derby',
          exists: (_) => false,
        );
        // The folder token is flattened away — a rename stays in its folder.
        expect(u(plan[0].target), '/shoot/Derby_001.ARW');
        expect(u(plan[1].target), '/shoot/Derby_002.ARW');
        expect(plan.every((i) => u(p.dirname(i.target)) == '/shoot'), isTrue);
      },
    );

    test('pairs an existing .xmp sidecar and renames it to match', () {
      final plan = planRenames(
        [src('/s/DSC0001.ARW', id: 1), src('/s/DSC0002.ARW', id: 2)],
        template: const RenameTemplate('{seq:2}'),
        // Only the first photo has a sidecar on disk.
        exists: (path) => u(path) == '/s/DSC0001.xmp',
      );
      expect(us(plan[0].sidecars), [
        (source: '/s/DSC0001.xmp', target: '/s/01.xmp'),
      ]);
      expect(us(plan[1].sidecars), isEmpty);
    });

    test('de-dupes in-batch name clashes with a _2 suffix', () {
      final plan = planRenames(
        [src('/s/a.ARW', id: 1), src('/s/b.ARW', id: 2)],
        // A token-less pattern renders the same name for every photo.
        template: const RenameTemplate('roll'),
        exists: (_) => false,
      );
      expect(u(plan[0].target), '/s/roll.ARW');
      expect(u(plan[1].target), '/s/roll_2.ARW');
    });

    test('avoids a bystander file already on disk', () {
      final plan = planRenames(
        [src('/s/a.ARW', id: 1)],
        template: const RenameTemplate('taken'),
        // A non-batch file already owns the target name.
        exists: (path) => u(path) == '/s/taken.ARW',
      );
      expect(u(plan[0].target), '/s/taken_2.ARW');
    });

    test('lets a rename reuse a name freed by another batch source', () {
      // Both files exist on disk, but b.ARW is itself being renamed, so a.ARW
      // may take "b" — the two-phase apply frees it first. b then clashes and
      // gets _2. Only genuine bystanders (not in the batch) block a name.
      final plan = planRenames(
        [src('/s/a.ARW', id: 1), src('/s/b.ARW', id: 2)],
        template: const RenameTemplate('b'),
        exists: (path) => u(path) == '/s/a.ARW' || u(path) == '/s/b.ARW',
      );
      expect(u(plan[0].target), '/s/b.ARW');
      expect(u(plan[1].target), '/s/b_2.ARW');
    });

    for (final suffix in ['.xmp', '.ARW.xmp']) {
      test('inserting a frame reuses numbered $suffix paths in order', () {
        final stems = ['new', 'Shoot_001', 'Shoot_002'];
        final disk = {
          for (final stem in stems) ...['/s/$stem.ARW', '/s/$stem$suffix'],
        };
        final plan = planRenames(
          [for (final stem in stems) src('/s/$stem.ARW')],
          template: const RenameTemplate('Shoot_{seq:3}'),
          exists: (path) => disk.contains(u(path)),
        );
        for (final (i, item) in plan.indexed) {
          final base = '/s/Shoot_00${i + 1}';
          expect(u(item.target), '$base.ARW');
          expect(u(item.sidecars.single.target), '$base$suffix');
        }
      });
    }

    test('groups a RAW+JPEG pair into one base with a shared number', () {
      final plan = planRenames(
        [
          src('/s/DSC1.ARW', id: 1),
          src('/s/DSC1.JPG', id: 2),
          src('/s/DSC2.ARW', id: 3),
        ],
        template: const RenameTemplate('roll_{seq:3}'),
        exists: (_) => false,
      );
      final byId = {for (final i in plan) i.photoId: i};
      // The .ARW and .JPG twin share base roll_001 (the counter is per shot);
      // the next distinct shot is roll_002 — the pair is never split.
      expect(u(byId[1]!.target), '/s/roll_001.ARW');
      expect(u(byId[2]!.target), '/s/roll_001.JPG');
      expect(u(byId[3]!.target), '/s/roll_002.ARW');
    });

    test("renames a pair's shared .xmp sidecar exactly once", () {
      final plan = planRenames(
        [src('/s/DSC1.ARW', id: 1), src('/s/DSC1.JPG', id: 2)],
        template: const RenameTemplate('new'),
        exists: (path) => u(path) == '/s/DSC1.xmp',
      );
      final withSidecar = plan.where((i) => i.sidecars.isNotEmpty).toList();
      expect(withSidecar, hasLength(1));
      expect(us(withSidecar.single.sidecars), [
        (source: '/s/DSC1.xmp', target: '/s/new.xmp'),
      ]);
    });

    test("carries the JPEG's own sidecar with it, the shared one with the "
        'RAW', () {
      final plan = planRenames(
        // JPEG first: the shared DSC1.xmp still belongs to the RAW.
        [src('/s/DSC1.JPG', id: 1), src('/s/DSC1.ARW', id: 2)],
        template: const RenameTemplate('new'),
        exists: (path) =>
            u(path) == '/s/DSC1.xmp' || u(path) == '/s/DSC1.JPG.xmp',
      );
      final byId = {for (final i in plan) i.photoId: i};
      expect(us(byId[1]!.sidecars), [
        (source: '/s/DSC1.JPG.xmp', target: '/s/new.JPG.xmp'),
      ]);
      expect(us(byId[2]!.sidecars), [
        (source: '/s/DSC1.xmp', target: '/s/new.xmp'),
      ]);
    });

    test('marks a no-op when the new name equals the old', () {
      final plan = planRenames(
        [src('/s/keep.ARW', id: 1)],
        template: RenameTemplate.keepNames,
        exists: (_) => false,
      );
      expect(plan[0].unchanged, isTrue);
    });
  });

  group('withStemPartners', () {
    test('adds the hidden twin of a RAW+JPEG pair in the same folder', () {
      final ids = withStemPartners(
        {1},
        [
          (id: 1, path: '/s/DSCF8912.RAF'),
          (id: 2, path: '/s/dscf8912.JPG'),
          (id: 3, path: '/s/DSCF8913.RAF'),
          // Same name, other folder: planRenames wouldn't group it, so neither
          // does this.
          (id: 4, path: '/t/DSCF8912.JPG'),
        ],
      );
      expect(ids, {1, 2});
    });

    test('works from the JPEG side and leaves lone files alone', () {
      final all = [
        (id: 1, path: '/s/A.ARW'),
        (id: 2, path: '/s/A.JPG'),
        (id: 3, path: '/s/B.JPG'),
      ];
      expect(withStemPartners({2}, all), {1, 2});
      expect(withStemPartners({3}, all), {3});
    });
  });

  group('applyRenamePlan (real files)', () {
    late Directory dir;

    setUp(() => dir = Directory.systemTemp.createTempSync('cullrename'));
    tearDown(() => dir.deleteSync(recursive: true));

    String path(String name) => p.join(dir.path, name);
    void write(String name, String content) =>
        File(path(name)).writeAsStringSync(content);

    test('swaps photos with their XMPs, duplicates and masks', () async {
      const suffixes = [
        '.ARW',
        '.xmp',
        '.ARW.xmp',
        '_01.ARW.xmp',
        '_01.ARW.dtdata',
      ];
      for (final stem in ['01', '02']) {
        for (final suffix in suffixes) {
          write('$stem$suffix', '$stem$suffix');
        }
      }
      final plan = await buildRenamePlan(
        [src(path('02.ARW'), id: 1), src(path('01.ARW'), id: 2)],
        template: const RenameTemplate('{seq:2}'),
      );
      expect(plan.map((i) => p.basename(i.target)), ['01.ARW', '02.ARW']);
      expect(applyRenamePlan(plan).every((r) => r.ok), isTrue);
      for (final suffix in suffixes) {
        expect(File(path('01$suffix')).readAsStringSync(), '02$suffix');
        expect(File(path('02$suffix')).readAsStringSync(), '01$suffix');
      }
    });

    test('a duplicate can take a real name freed in the same batch', () async {
      write('frame.ARW', 'A');
      write('frame_01.ARW.xmp', 'A edit');
      write('01_01.ARW', 'B');
      write('01_01.ARW.xmp', 'B edit');
      final plan = await buildRenamePlan(
        [src(path('frame.ARW'), id: 1), src(path('01_01.ARW'), id: 2)],
        template: const RenameTemplate('{seq:2}'),
      );
      expect(plan.map((i) => p.basename(i.target)), ['01.ARW', '02.ARW']);
      expect(applyRenamePlan(plan).every((r) => r.ok), isTrue);
      expect(File(path('01_01.ARW')).existsSync(), isFalse);
      expect(File(path('01_01.ARW.xmp')).readAsStringSync(), 'A edit');
      expect(File(path('02.ARW.xmp')).readAsStringSync(), 'B edit');
    });

    test('renames a file and its sidecar', () {
      write('a.jpg', 'A');
      write('a.xmp', 'Ax');
      final results = applyRenamePlan([
        RenameItem(
          photoId: 1,
          source: path('a.jpg'),
          target: path('z.jpg'),
          sidecars: [(source: path('a.xmp'), target: path('z.xmp'))],
        ),
      ]);
      expect(results.single.ok, isTrue);
      expect(results.single.newPath, path('z.jpg'));
      expect(File(path('a.jpg')).existsSync(), isFalse);
      expect(File(path('z.jpg')).readAsStringSync(), 'A');
      expect(File(path('z.xmp')).readAsStringSync(), 'Ax');
    });

    test('swaps two names via the two-phase temp step', () {
      write('1.jpg', 'one');
      write('2.jpg', 'two');
      final results = applyRenamePlan([
        RenameItem(photoId: 1, source: path('1.jpg'), target: path('2.jpg')),
        RenameItem(photoId: 2, source: path('2.jpg'), target: path('1.jpg')),
      ]);
      expect(results.every((r) => r.ok), isTrue);
      // The swap survives — no file clobbered the other.
      expect(File(path('1.jpg')).readAsStringSync(), 'two');
      expect(File(path('2.jpg')).readAsStringSync(), 'one');
    });

    test('leaves an unchanged item untouched', () {
      write('keep.jpg', 'K');
      final results = applyRenamePlan([
        RenameItem(
          photoId: 1,
          source: path('keep.jpg'),
          target: path('keep.jpg'),
        ),
      ]);
      expect(results.single.outcome, RenameOutcome.unchanged);
      expect(File(path('keep.jpg')).readAsStringSync(), 'K');
    });

    test('summary counts renamed / unchanged', () {
      write('a.jpg', 'A');
      write('b.jpg', 'B');
      final results = applyRenamePlan([
        RenameItem(photoId: 1, source: path('a.jpg'), target: path('a2.jpg')),
        RenameItem(photoId: 2, source: path('b.jpg'), target: path('b.jpg')),
      ]);
      final summary = RenameSummary(results);
      expect(summary.renamed, 1);
      expect(summary.unchanged, 1);
      expect(summary.failed, 0);
    });

    test('rolls the file back to its source when phase 2 fails', () {
      write('a.jpg', 'A');
      write('a.xmp', 'Ax');
      // A directory sitting at the target makes the phase-2 rename (temp →
      // target) throw after phase 1 has already moved the file to a temp name —
      // the exact stranding case the rollback guards against.
      Directory(path('z.jpg')).createSync();
      write(p.join('z.jpg', 'blocker'), 'x');

      final results = applyRenamePlan([
        RenameItem(
          photoId: 1,
          source: path('a.jpg'),
          target: path('z.jpg'),
          sidecars: [(source: path('a.xmp'), target: path('z.xmp'))],
        ),
      ]);

      // The rename is reported as a failure…
      expect(results.single.outcome, RenameOutcome.error);
      expect(results.single.newPath, isNull);
      // …the file (and its sidecar) are back where the DB row still points…
      expect(File(path('a.jpg')).readAsStringSync(), 'A');
      expect(File(path('a.xmp')).readAsStringSync(), 'Ax');
      // …and nothing is stranded at a hidden temp name.
      final leftovers = dir
          .listSync()
          .map((e) => p.basename(e.path))
          .where((n) => n.startsWith('.cullrename_'));
      expect(leftovers, isEmpty);
    });
  });
}
