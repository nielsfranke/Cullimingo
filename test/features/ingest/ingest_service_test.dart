import 'dart:async';
import 'dart:io';

import 'package:cullimingo/core/files/verified_copy.dart';
import 'package:cullimingo/core/files/watched_copy.dart';
import 'package:cullimingo/core/naming/rename_template.dart';
import 'package:cullimingo/features/ingest/data/ingest_service.dart';
import 'package:cullimingo/features/library/data/folder_scanner.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

void main() {
  group('buildPlan', () {
    test('orders by capture time, assigns a stable sequence', () {
      final plan = buildPlan(
        sources: [
          IngestSource(
            path: '/card/b.arw',
            capturedAt: DateTime(2026, 6, 1, 12),
          ),
          IngestSource(
            path: '/card/a.arw',
            capturedAt: DateTime(2026, 6, 1, 10),
          ),
        ],
        template: const RenameTemplate('{seq}_{origname}'),
      );

      // a.arw is earlier → sequence 1.
      expect(plan.items[0].source, '/card/a.arw');
      expect(plan.items[0].relPath, '0001_a.arw');
      expect(plan.items[1].relPath, '0002_b.arw');
    });

    test('resolves within-batch destination collisions', () {
      final plan = buildPlan(
        sources: [
          IngestSource(path: '/card/1/IMG.jpg', capturedAt: DateTime(2026)),
          IngestSource(path: '/card/2/IMG.jpg', capturedAt: DateTime(2026)),
        ],
        // Same date + same origname → collide without disambiguation.
        template: const RenameTemplate('{YYYY}/{origname}'),
      );

      expect(plan.items[0].relPath, '2026/IMG.jpg');
      expect(plan.items[1].relPath, '2026/IMG_2.jpg');
    });

    test('companions follow the photo path with their own extension', () {
      final plan = buildPlan(
        sources: [
          IngestSource(
            path: '/c/IMG.arw',
            capturedAt: DateTime(2026),
            companions: ['/c/IMG.xmp', '/c/IMG.thm'],
          ),
        ],
        template: const RenameTemplate('{YYYY}/{origname}'),
      );

      final item = plan.items.single;
      expect(item.relPath, '2026/IMG.arw');
      expect(
        item.companions.map((c) => '${c.source} -> ${c.relPath}').toSet(),
        {'/c/IMG.xmp -> 2026/IMG.xmp', '/c/IMG.thm -> 2026/IMG.thm'},
      );
    });

    test('a per-file sidecar follows the full new filename', () {
      final plan = buildPlan(
        sources: [
          IngestSource(
            path: '/c/IMG.JPG',
            capturedAt: DateTime(2026),
            companions: ['/c/IMG.xmp', '/c/IMG.JPG.xmp'],
          ),
        ],
        template: const RenameTemplate('{YYYY}/{origname}'),
      );
      expect(plan.items.single.companions.map((c) => c.relPath).toSet(), {
        '2026/IMG.xmp',
        '2026/IMG.JPG.xmp',
      });
    });

    test('companions inherit the de-duplicated photo basename', () {
      final plan = buildPlan(
        sources: [
          IngestSource(
            path: '/c/1/IMG.arw',
            capturedAt: DateTime(2026),
            companions: ['/c/1/IMG.xmp'],
          ),
          IngestSource(
            path: '/c/2/IMG.arw',
            capturedAt: DateTime(2026),
            companions: ['/c/2/IMG.xmp'],
          ),
        ],
        template: const RenameTemplate('{YYYY}/{origname}'),
      );

      // Second photo de-duplicates to IMG_2.arw → its xmp follows to IMG_2.xmp.
      expect(plan.items[1].relPath, '2026/IMG_2.arw');
      expect(plan.items[1].companions.single.relPath, '2026/IMG_2.xmp');
    });

    test('commonSubfolder is the shared dated-shoot folder', () {
      final plan = buildPlan(
        sources: [
          IngestSource(
            path: '/card/a.arw',
            capturedAt: DateTime(2026, 7, 6, 10),
          ),
          IngestSource(
            path: '/card/b.arw',
            capturedAt: DateTime(2026, 7, 6, 11),
          ),
        ],
        template: RenameTemplate.datedShoot,
        shoot: 'Wedding',
      );

      expect(plan.commonSubfolder, '2026/2026-07-06_Wedding');
    });

    test('commonSubfolder is null for a flat (no sub-folder) template', () {
      final plan = buildPlan(
        sources: [
          IngestSource(path: '/card/a.arw', capturedAt: DateTime(2026)),
        ],
        template: RenameTemplate.keepNames,
      );

      expect(plan.commonSubfolder, isNull);
    });

    test(
      'commonSubfolder is null when items span more than one sub-folder',
      () {
        final plan = buildPlan(
          sources: [
            IngestSource(path: '/card/a.arw', capturedAt: DateTime(2026, 7, 5)),
            IngestSource(path: '/card/b.arw', capturedAt: DateTime(2026, 7, 6)),
          ],
          template: const RenameTemplate('{YYYY}/{YYYY-MM-DD}/{origname}'),
        );

        expect(plan.commonSubfolder, isNull);
      },
    );

    test('totalBytes sums the source sizes', () {
      final plan = buildPlan(
        sources: [
          IngestSource(
            path: '/c/a.arw',
            capturedAt: DateTime(2026),
            sizeBytes: 1000,
          ),
          IngestSource(
            path: '/c/b.arw',
            capturedAt: DateTime(2026, 1, 2),
            sizeBytes: 2500,
          ),
        ],
        template: RenameTemplate.keepNames,
      );
      expect(plan.totalBytes, 3500);
    });
  });

  group('runIngest', () {
    late Directory tmp;
    setUp(
      () async => tmp = await Directory.systemTemp.createTemp('ingest_run'),
    );
    tearDown(() async => tmp.delete(recursive: true));

    test('copies every item into the destination root(s)', () async {
      final s1 = File(p.join(tmp.path, 's1.txt'))..writeAsStringSync('one');
      final s2 = File(p.join(tmp.path, 's2.txt'))..writeAsStringSync('two');
      final destA = p.join(tmp.path, 'A');
      final destB = p.join(tmp.path, 'B');

      final plan = IngestPlan([
        IngestItem(source: s1.path, relPath: '2026/s1.txt', sizeBytes: 3),
        IngestItem(source: s2.path, relPath: '2026/s2.txt', sizeBytes: 3),
      ]);

      final ticks = await runIngest(
        plan: plan,
        destinationRoots: [destA, destB],
        copier: verifiedCopy, // direct, no isolate
      ).toList();

      expect(ticks.last.done, 2);
      expect(ticks.last.total, 2);
      expect(ticks.last.bytesDone, 6); // 3 + 3 bytes copied (for the speed UI)
      final summary = IngestSummary([for (final t in ticks) t.last]);
      expect(summary.copied, 2);
      expect(summary.allOk, isTrue);
      // Landed in both destinations.
      expect(File(p.join(destA, '2026', 's1.txt')).readAsStringSync(), 'one');
      expect(File(p.join(destB, '2026', 's2.txt')).readAsStringSync(), 'two');
    });

    test('runs concurrently and still copies every file', () async {
      final sources = [
        for (var i = 0; i < 6; i++)
          File(p.join(tmp.path, 's$i.txt'))..writeAsStringSync('file $i'),
      ];
      final dest = p.join(tmp.path, 'out');
      final plan = IngestPlan([
        for (var i = 0; i < sources.length; i++)
          IngestItem(source: sources[i].path, relPath: '$i.txt'),
      ]);

      final ticks = await runIngest(
        plan: plan,
        destinationRoots: [dest],
        concurrency: 3,
        copier: verifiedCopy,
      ).toList();

      // Every file is reported once and every file lands on disk.
      expect(ticks.length, 6);
      expect(ticks.last.done, 6);
      expect(IngestSummary([for (final t in ticks) t.last]).copied, 6);
      for (var i = 0; i < 6; i++) {
        expect(File(p.join(dest, '$i.txt')).readAsStringSync(), 'file $i');
      }
    });

    test('copies companion sidecars alongside the media', () async {
      final media = File(p.join(tmp.path, 'IMG.arw'))..writeAsStringSync('raw');
      final xmp = File(p.join(tmp.path, 'IMG.xmp'))
        ..writeAsStringSync('<xmp/>');
      final dest = p.join(tmp.path, 'out');
      final plan = IngestPlan([
        IngestItem(
          source: media.path,
          relPath: '2026/IMG.arw',
          companions: [(source: xmp.path, relPath: '2026/IMG.xmp')],
        ),
      ]);

      await runIngest(
        plan: plan,
        destinationRoots: [dest],
        copier: verifiedCopy,
      ).drain<void>();

      expect(File(p.join(dest, '2026', 'IMG.arw')).readAsStringSync(), 'raw');
      expect(
        File(p.join(dest, '2026', 'IMG.xmp')).readAsStringSync(),
        '<xmp/>',
      );
    });

    test('a failed companion copy surfaces in the summary', () async {
      final media = File(p.join(tmp.path, 'IMG.arw'))..writeAsStringSync('raw');
      final xmp = File(p.join(tmp.path, 'IMG.xmp'))
        ..writeAsStringSync('<xmp/>');
      final dest = p.join(tmp.path, 'out');
      final plan = IngestPlan([
        IngestItem(
          source: media.path,
          relPath: '2026/IMG.arw',
          companions: [(source: xmp.path, relPath: '2026/IMG.xmp')],
        ),
      ]);

      // The photo copies fine; the sidecar's copy errors. The item must not
      // count as fully ok — the marks stayed behind on the card.
      Future<CopyResult> failCompanions({
        required String source,
        required List<String> destinations,
        bool verify = true,
        Set<String> alwaysVerify = const {},
      }) async {
        if (source == xmp.path) {
          return CopyResult(
            source: source,
            outcome: CopyOutcome.error,
            message: 'xmp write failed',
          );
        }
        return verifiedCopy(
          source: source,
          destinations: destinations,
          verify: verify,
        );
      }

      final ticks = await runIngest(
        plan: plan,
        destinationRoots: [dest],
        copier: failCompanions,
      ).toList();

      final summary = IngestSummary([for (final t in ticks) t.last]);
      expect(summary.failed, 1);
      expect(summary.allOk, isFalse);
      // The sidecar's reason survives into the summary row.
      expect(summary.results.single.message, 'xmp write failed');
      // The media itself still landed.
      expect(File(p.join(dest, '2026', 'IMG.arw')).readAsStringSync(), 'raw');
    });

    test('a throwing copier fails that file and the run still ends', () async {
      final plan = IngestPlan([
        for (final n in ['a', 'b'])
          IngestItem(source: '/src/$n', relPath: n, sizeBytes: 10),
      ]);
      Future<CopyResult> boom({
        required String source,
        required List<String> destinations,
        bool verify = true,
        Set<String> alwaysVerify = const {},
      }) async {
        if (source.endsWith('a')) throw const FileSystemException('ENOSPC');
        return CopyResult(source: source, outcome: CopyOutcome.copied);
      }

      final ticks = await runIngest(
        plan: plan,
        destinationRoots: [tmp.path],
        copier: boom,
      ).toList().timeout(const Duration(seconds: 5));

      final summary = IngestSummary([for (final t in ticks) t.last]);
      expect(summary.failed, 1);
      expect(summary.copied, 1);
      expect(
        ticks.firstWhere((t) => t.last.source == '/src/a').last.message,
        contains('ENOSPC'),
      );
      // Only the file that was actually written counts toward the speed.
      expect(ticks.last.bytesDone, 10);
    });

    test('shouldStop lets running copies finish and reports them', () async {
      final plan = IngestPlan([
        for (var i = 0; i < 10; i++)
          IngestItem(source: '/src/$i', relPath: '$i', sizeBytes: 1),
      ]);
      var stop = false;
      final release = Completer<void>();
      var started = 0;
      Future<CopyResult> slow({
        required String source,
        required List<String> destinations,
        bool verify = true,
        Set<String> alwaysVerify = const {},
      }) async {
        started++;
        await release.future;
        return CopyResult(source: source, outcome: CopyOutcome.copied);
      }

      final done = runIngest(
        plan: plan,
        destinationRoots: [tmp.path],
        copier: slow,
        shouldStop: () => stop,
      ).toList();
      await Future<void>.delayed(Duration.zero);
      expect(started, 4); // four workers in flight
      stop = true;
      release.complete();
      final ticks = await done.timeout(const Duration(seconds: 5));

      // Every copy that ran is reported; nothing new started after the stop.
      expect(ticks, hasLength(4));
      final summary = IngestSummary(
        [for (final t in ticks) t.last],
        planned: 10,
        cancelled: true,
      );
      expect(summary.copied, 4);
      expect(summary.notStarted, 6);
      expect(summary.allOk, isFalse);
    });

    test('summary counts a missing source as failed', () async {
      final plan = IngestPlan([
        IngestItem(source: p.join(tmp.path, 'gone.txt'), relPath: 'x.txt'),
      ]);

      final ticks = await runIngest(
        plan: plan,
        destinationRoots: [p.join(tmp.path, 'out')],
        copier: verifiedCopy,
      ).toList();

      final summary = IngestSummary([for (final t in ticks) t.last]);
      expect(summary.failed, 1);
      expect(summary.allOk, isFalse);
    });

    test('cancel ends the run even when a copy never returns', () async {
      Future<CopyResult> hang({
        required String source,
        required List<String> destinations,
        bool verify = true,
        Set<String> alwaysVerify = const {},
      }) => Completer<CopyResult>().future; // a dropped NAS

      var cancelled = false;
      final ticks = <IngestProgress>[];
      final run = runIngest(
        plan: const IngestPlan([
          IngestItem(source: '/nas/a.arw', relPath: 'a.arw'),
          IngestItem(source: '/nas/b.arw', relPath: 'b.arw'),
        ]),
        destinationRoots: ['/out'],
        copier: hang,
        concurrency: 1,
        shouldStop: () => cancelled,
        cancelGrace: const Duration(milliseconds: 100),
      ).forEach(ticks.add);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      cancelled = true;

      await run.timeout(const Duration(seconds: 5));

      expect(ticks, hasLength(1), reason: 'b.arw never started');
      expect(ticks.single.last.outcome, CopyOutcome.error);
      expect(ticks.single.last.message, kCopyAbandonedMessage);
    });

    test('the backup is always verified, even with verify off', () async {
      final calls = <({bool verify, Set<String> always})>[];
      Future<CopyResult> spy({
        required String source,
        required List<String> destinations,
        bool verify = true,
        Set<String> alwaysVerify = const {},
      }) async {
        calls.add((verify: verify, always: alwaysVerify));
        return CopyResult(source: source, outcome: CopyOutcome.copied);
      }

      await runIngest(
        plan: const IngestPlan([
          IngestItem(
            source: '/card/a.arw',
            relPath: 'a.arw',
            companions: [(source: '/card/a.xmp', relPath: 'a.xmp')],
          ),
        ]),
        destinationRoots: ['/main', '/backup'],
        verify: false,
        copier: spy,
      ).toList();

      expect(calls, hasLength(2)); // the photo and its sidecar
      for (final c in calls) {
        expect(c.verify, isFalse);
        expect(c.always, hasLength(1));
        expect(c.always.single, startsWith('/backup'));
      }
    });

    test('summary keeps files still being written apart from failures', () {
      const summary = IngestSummary([
        CopyResult(source: '/c/a', outcome: CopyOutcome.copied),
        CopyResult(source: '/c/b', outcome: CopyOutcome.sourceBusy),
      ]);

      expect(summary.stillBeingWritten, 1);
      expect(summary.failed, 0);
      expect(summary.allOk, isFalse);
    });
  });

  group('scanSources', () {
    late Directory tmp;
    // A file date on another day than the shot, as after a card copy that
    // didn't keep mtimes, or a camera clock reset.
    final fileDate = DateTime(2026, 1, 15, 12);

    setUp(() async {
      tmp = await Directory.systemTemp.createTemp('ingest_scan');
    });
    tearDown(() async => tmp.delete(recursive: true));

    File jpeg(String name, {String? dateTimeOriginal}) {
      final image = img.Image(width: 8, height: 8);
      if (dateTimeOriginal != null) {
        image.exif.exifIfd['DateTimeOriginal'] = dateTimeOriginal;
      }
      return File(p.join(tmp.path, name))
        ..writeAsBytesSync(img.encodeJpg(image))
        ..setLastModifiedSync(fileDate);
    }

    test('dates come from EXIF, whatever the naming template', () async {
      jpeg('a.jpg', dateTimeOriginal: '2026:06:01 10:30:45');

      final scan = await scanSources(tmp.path);

      expect(scan.sources.single.capturedAt, DateTime(2026, 6, 1, 10, 30, 45));
      expect(scan.unreadable, isEmpty);
    });

    test(
      'only picked files and their own XMP reach both destinations',
      () async {
        final card = Directory(p.join(tmp.path, 'CARD'))..createSync();
        final dcim = Directory(p.join(card.path, 'DCIM'))..createSync();
        final other = Directory(p.join(dcim.path, '101'))..createSync();
        // EXIF-readable fixtures keep the test independent of LibRaw.
        for (final name in ['A.ARW', 'A.JPG', 'B.ARW', 'B.JPG', 'C.JPG']) {
          jpeg(
            p.join('CARD', 'DCIM', name),
            dateTimeOriginal: '2026:06:01 10:30:45',
          );
        }
        for (final name in [
          'A.xmp',
          'A.JPG.xmp',
          'B.xmp',
          'B.ARW.xmp',
          'B.JPG.xmp',
          'C.xmp',
          'video.MOV',
        ]) {
          File(p.join(dcim.path, name)).writeAsStringSync(name);
        }
        File(p.join(other.path, 'A.JPG')).writeAsStringSync('different shot');
        final picks = IngestPicks(
          folder: dcim.path,
          filterActive: true,
          paths: ['A.JPG', 'B.ARW', 'C.JPG'].map((n) => p.join(dcim.path, n)),
        );
        expect(picks.matches(card.path), isTrue);
        expect(picks.matches(other.path), isTrue);
        expect(picks.matches('${card.path}2'), isFalse);
        final scan = await scanSources(card.path);
        final plan = buildPlan(
          sources: picks.select(scan.sources),
          template: RenameTemplate.keepNames,
        );
        expect(plan.items, hasLength(3));
        final roots = [p.join(tmp.path, 'primary'), p.join(tmp.path, 'backup')];
        final ticks = await runIngest(
          plan: plan,
          destinationRoots: roots,
          copier: verifiedCopy,
        ).toList();
        expect(ticks.map((t) => t.last.ok), everyElement(isTrue));
        for (final root in roots) {
          final files = Directory(root).listSync().whereType<File>();
          expect(files.map((f) => p.basename(f.path)).toSet(), {
            'A.JPG',
            'A.JPG.xmp',
            'B.ARW',
            'B.xmp',
            'B.ARW.xmp',
            'C.JPG',
            'C.xmp',
          });
          for (final file in files) {
            final original = File(p.join(dcim.path, p.basename(file.path)));
            expect(file.readAsBytesSync(), original.readAsBytesSync());
          }
        }
        expect(File(p.join(dcim.path, 'A.ARW')).existsSync(), isTrue);
        expect(File(p.join(dcim.path, 'B.JPG')).existsSync(), isTrue);
      },
    );

    test('no or impossible EXIF date falls back to the file date', () async {
      jpeg('none.jpg');
      jpeg('bad.jpg', dateTimeOriginal: '2026:02:31 10:00:00');

      final scan = await scanSources(tmp.path);

      expect(scan.sources.map((s) => s.capturedAt), [fileDate, fileDate]);
    });

    test('what the scan could not read is passed on', () async {
      jpeg('a.jpg');
      final locked = p.join(tmp.path, 'DCIM', '101');
      Future<FolderScan> partial(
        String root, {
        bool recursive = true,
        bool includeVideos = false,
      }) async => FolderScan(
        (await scanFolder(root, includeVideos: includeVideos)).files,
        unreadable: [ScanProblem(locked, 'Permission denied')],
      );

      final scan = await scanSources(tmp.path, scanner: partial);

      expect(scan.sources, hasLength(1));
      expect(scan.unreadable.single.path, locked);
    });

    test('an unreadable source part means the run is not all OK', () {
      const ok = CopyResult(source: '/c/a.jpg', outcome: CopyOutcome.copied);
      expect(const IngestSummary([ok], planned: 1).allOk, isTrue);
      expect(
        const IngestSummary(
          [ok],
          planned: 1,
          unreadable: [ScanProblem('/c/DCIM/101', 'Permission denied')],
        ).allOk,
        isFalse,
      );
    });
  });

  group('captureDateCounts / excludeCaptureDates', () {
    final sources = [
      IngestSource(path: '/c/a.jpg', capturedAt: DateTime(2026, 7, 6, 9)),
      IngestSource(path: '/c/b.jpg', capturedAt: DateTime(2026, 7, 6, 18)),
      IngestSource(path: '/c/old.jpg', capturedAt: DateTime(2020, 1, 1, 12)),
    ];

    test('groups by day (time truncated) and sorts oldest first', () {
      final counts = captureDateCounts(sources);

      expect(counts.map((e) => e.key), [
        DateTime(2020),
        DateTime(2026, 7, 6),
      ]);
      expect(counts.map((e) => e.value), [1, 2]);
    });

    test('excludeCaptureDates with an empty set returns everything', () {
      expect(excludeCaptureDates(sources, {}), sources);
    });

    test('excludeCaptureDates drops only the matching day', () {
      final filtered = excludeCaptureDates(sources, {DateTime(2020)});

      expect(filtered.map((s) => s.path), ['/c/a.jpg', '/c/b.jpg']);
    });
  });
}
