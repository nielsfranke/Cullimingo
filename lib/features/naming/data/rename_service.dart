import 'dart:io';
import 'dart:isolate';

import 'package:cullimingo/core/files/posix_fs.dart';
import 'package:cullimingo/core/files/sidecar_path.dart';
import 'package:cullimingo/core/naming/rename_template.dart';
import 'package:cullimingo/core/raw/preview_extractor.dart';
import 'package:path/path.dart' as p;

/// A photo an in-place rename acts on: its DB [id], absolute [path], capture
/// time, camera and serial (these drive the date/camera/serial tokens).
class RenameSource {
  /// Creates a rename source.
  const RenameSource({
    required this.id,
    required this.path,
    required this.capturedAt,
    this.camera,
    this.cameraSerial,
    this.shutterCount,
  });

  /// The DB row id, so the caller can rewrite `photos.path` after the rename.
  final int id;

  /// Absolute current file path.
  final String path;

  /// Capture time for the date/time tokens (caller falls back to mtime).
  final DateTime capturedAt;

  /// Camera make/model for the `{camera}` token, when known.
  final String? camera;

  /// Camera body serial number for the `{serial}` token, when known.
  final String? cameraSerial;

  /// Total shutter count recorded by the camera, when available.
  final int? shutterCount;
}

/// One planned in-place rename: the file at [source] keeps its folder but takes
/// the new absolute name [target]. [sidecars] carry the matching `.xmp`
/// files that exist so the pairing survives. An [unchanged] item
/// is a no-op (the new name equals the old).
class RenameItem {
  /// Creates a rename item.
  const RenameItem({
    required this.photoId,
    required this.source,
    required this.target,
    this.sidecars = const [],
  });

  /// The DB row id this rename belongs to.
  final int photoId;

  /// Absolute current path.
  final String source;

  /// Absolute new path (same folder as [source]).
  final String target;

  /// The sidecars to rename alongside (current → new path): the pair's shared
  /// `DSC1.xmp` and/or a per-file `DSC1.JPG.xmp`. Empty when there are none.
  final List<({String source, String target})> sidecars;

  /// Whether this is a no-op (new name == old name).
  bool get unchanged => p.equals(source, target);
}

/// How one item's disk rename turned out.
enum RenameOutcome {
  /// File (and any sidecar) renamed to its target.
  renamed,

  /// New name equalled the old — nothing to do.
  unchanged,

  /// The rename threw (permission, vanished source, …). Original left in place.
  error,
}

/// Result of one item's disk rename, mapped back by [photoId].
class RenameResult {
  /// Creates a rename result.
  const RenameResult({
    required this.photoId,
    required this.source,
    required this.newPath,
    required this.outcome,
  });

  /// The DB row id.
  final int photoId;

  /// The path the file had before the rename.
  final String source;

  /// The path it now has, or null when unchanged or on error.
  final String? newPath;

  /// The outcome.
  final RenameOutcome outcome;

  /// Whether the file was actually moved to a new name.
  bool get ok => outcome == RenameOutcome.renamed && newPath != null;
}

/// Aggregate outcome of a rename run.
class RenameSummary {
  /// Creates a summary over [results].
  const RenameSummary(this.results);

  /// Per-item results.
  final List<RenameResult> results;

  /// Files actually renamed.
  int get renamed => results.where((r) => r.ok).length;

  /// No-ops (name already matched the pattern).
  int get unchanged =>
      results.where((r) => r.outcome == RenameOutcome.unchanged).length;

  /// Failures (left in place).
  int get failed =>
      results.where((r) => r.outcome == RenameOutcome.error).length;
}

/// Builds an in-place rename plan for [sources] using [template] (a
/// filename-only pattern — the file stays in its folder; any folder tokens are
/// flattened to the basename). Sequence tokens count from 1 in list order. New
/// names that would collide — with each other, or with a bystander already on
/// disk that isn't itself in this batch — get a `_2`, `_3`, … suffix, exactly
/// like ingest/transfer. An existing `.xmp` sidecar is renamed alongside.
///
/// Runs the planning (which stats the disk for collisions/sidecars) on a
/// background isolate so hundreds of files never touch the UI isolate
/// (rule #2).
Future<List<RenameItem>> buildRenamePlan(
  List<RenameSource> sources, {
  required RenameTemplate template,
  String shoot = '',
  bool includeSidecars = true,
}) {
  return Isolate.run(() {
    final dirs = {for (final source in sources) p.dirname(source.path)};
    final extra = <String, List<String>>{};
    if (includeSidecars) {
      for (final dir in dirs) {
        final paths = Directory(
          dir,
        ).listSync(followLinks: false).whereType<File>().map((e) => e.path);
        extra.addAll(darktableCompanions(paths));
      }
    }
    return planRenames(
      sources,
      extra: extra,
      template: template,
      shoot: shoot,
      includeSidecars: includeSidecars,
      exists: (path) =>
          FileSystemEntity.typeSync(path, followLinks: false) !=
          FileSystemEntityType.notFound,
    );
  });
}

/// The ids in [targetIds] plus every photo in [all] that shares a folder and
/// basename stem with one of them — the other half of a RAW+JPEG pair. A rename
/// must take the whole group, or it splits the pair: with *Hide JPEG pairs* on
/// (or a Picks filter the unmarked JPEG fails) the twin isn't in the grid
/// selection, so renaming just the RAW would leave `DSC1.JPG` behind as the
/// RAW becomes `2026-10-05_001.RAF` (GitHub #12).
Set<int> withStemPartners(
  Set<int> targetIds,
  Iterable<({int id, String path})> all,
) {
  final photos = all.toList();
  final keys = {
    for (final photo in photos)
      if (targetIds.contains(photo.id)) photoStemKey(photo.path),
  };
  return {
    ...targetIds,
    for (final photo in photos)
      if (keys.contains(photoStemKey(photo.path))) photo.id,
  };
}

/// Pure planning core (no isolate), with an injectable [exists] predicate so
/// tests exercise collision resolution and sidecar pairing without a disk.
///
/// Photos that share a folder **and** a basename stem — a RAW+JPEG pair like
/// `DSC1.ARW` + `DSC1.JPG` — are treated as one unit: they get the same new
/// base, share one sequence number, and their common `.xmp` sidecar is renamed
/// once. So a `{seq}` rename keeps the pair together instead of splitting it.
List<RenameItem> planRenames(
  List<RenameSource> sources, {
  required RenameTemplate template,
  required bool Function(String path) exists,
  Map<String, List<String>> extra = const {},
  String shoot = '',
  bool includeSidecars = true,
}) {
  // Group by folder + stem, preserving first-appearance order for sequencing.
  final groups = <String, List<RenameSource>>{};
  for (final s in sources) {
    (groups[photoStemKey(s.path)] ??= []).add(s);
  }

  final batchSources = {for (final s in sources) p.canonicalize(s.path)};
  // Stage exactly the sidecars that will move, including later groups.
  // Their old names are reusable in a swap just like the photos' names.
  final files = <RenameSource, List<String>>{};
  for (final group in groups.values) {
    final sharedOwner = group.indexWhere((s) => isRawPath(s.path));
    final shared = stemSidecarPath(group.first.path);
    for (final (i, source) in group.indexed) {
      final perFile = fileSidecarPath(source.path);
      files[source] = [
        if (includeSidecars) ...[
          if (i == (sharedOwner < 0 ? 0 : sharedOwner) && exists(shared))
            shared,
          if (exists(perFile)) perFile,
          ...?extra[source.path.toLowerCase()],
        ],
      ];
    }
  }
  final batchSidecars = {
    for (final paths in files.values)
      for (final path in paths) p.canonicalize(path),
  };
  bool occupiedSidecar(String path) =>
      !batchSidecars.contains(p.canonicalize(path)) && exists(path);

  // Assigned new stems, as `canonicalDir\u0000lowercasedStem`.
  final usedStems = <String>{};
  final items = <RenameItem>[];
  var seq = 1;
  for (final group in groups.values) {
    final rep = group.first;
    final dir = p.dirname(rep.path);
    // The engine may emit folder separators; a rename stays put, so collapse to
    // just the basename it produced, then drop the extension for the stem.
    final rendered = template.pathFor(
      RenameInput(
        capturedAt: rep.capturedAt,
        originalName: p.basename(rep.path),
        sequence: seq++,
        camera: rep.camera,
        cameraSerial: rep.cameraSerial,
        // A JPEG may precede its RAW and have lost its maker notes.
        shutterCount: group.map((s) => s.shutterCount).nonNulls.firstOrNull,
        shoot: shoot,
      ),
    );
    // Reserve every virtual filename as well. Otherwise a later photo
    // could claim one of this group's darktable sidecars as its own.
    final suffixes = <String>{
      '',
      for (final s in group)
        for (final path in files[s]!)
          if (darktableVersion(path) case final v?
              when s.path.toLowerCase() == v.photo.toLowerCase())
            '_${v.number}',
    };
    String key(String stem) =>
        '${p.canonicalize(dir)}\u0000${stem.toLowerCase()}';
    String targetFor(RenameSource source, String stem) =>
        p.join(dir, '$stem${p.extension(source.path)}');

    bool taken(String stem) {
      if (suffixes.any((suffix) => usedStems.contains(key('$stem$suffix')))) {
        return true;
      }
      for (final s in group) {
        final target = targetFor(s, stem);
        if (!batchSources.contains(p.canonicalize(target))) {
          if (exists(target)) return true;
          if (isVersionName(target) &&
              (occupiedSidecar(fileSidecarPath(target)) ||
                  occupiedSidecar('$target.dtdata'))) {
            return true;
          }
        }
        for (final sc in files[s]!) {
          final next = followSidecarPath(sc, s.path, target);
          if (occupiedSidecar(next)) return true;
          if (darktableVersion(sc)?.photo.toLowerCase() ==
                  s.path.toLowerCase() &&
              !batchSources.contains(
                p.canonicalize(p.withoutExtension(next)),
              ) &&
              exists(p.withoutExtension(next))) {
            return true;
          }
        }
      }
      return false;
    }

    final base = p.basenameWithoutExtension(p.basename(rendered));
    var stem = base;
    for (var n = 2; taken(stem); n++) {
      stem = '${base}_$n';
    }
    usedStems.addAll(suffixes.map((suffix) => key('$stem$suffix')));
    for (final s in group) {
      final target = targetFor(s, stem);
      items.add(
        RenameItem(
          photoId: s.id,
          source: s.path,
          target: target,
          sidecars: [
            for (final sc in files[s]!)
              (source: sc, target: followSidecarPath(sc, s.path, target)),
          ],
        ),
      );
    }
  }
  return items;
}

/// Applies [plan] to disk off the UI isolate and returns a result per item.
Future<List<RenameResult>> runRename(List<RenameItem> plan) =>
    Isolate.run(() => applyRenamePlan(plan));

/// Renames [plan] on disk in two phases so a name shuffle within the batch
/// (a→b, b→c) never clobbers a not-yet-moved source: every file goes to a
/// unique temp name first, then each temp to its final name. The `.xmp` sidecar
/// rides along. Synchronous + isolate-free so a temp-dir test can drive it.
List<RenameResult> applyRenamePlan(List<RenameItem> plan) {
  // A single failure can involve several families (a → b, b → c). Undo
  // completed targets back to their temps before restoring any sources,
  // otherwise a target could still occupy another photo's original path.
  final staged = <({String source, String temp, String target})>[];
  var done = 0;
  var failed = false;
  try {
    for (final (i, item) in plan.indexed) {
      if (item.unchanged) continue;
      final files = [
        (source: item.source, target: item.target),
        ...item.sidecars,
      ];
      for (final (j, file) in files.indexed) {
        final temp = _tempPath(file.target, i, j);
        File(file.source).renameSync(temp);
        staged.add((source: file.source, target: file.target, temp: temp));
      }
    }
    for (final file in staged) {
      if (publishNoReplace(file.temp, file.target) !=
          PublishOutcome.published) {
        throw FileSystemException('Target already exists', file.target);
      }
      done++;
    }
  } on FileSystemException {
    failed = true;
    for (final file in staged.take(done)) {
      _rollBack(file.target, file.temp);
    }
    for (final file in staged) {
      _rollBack(file.temp, file.source);
    }
  }
  return [
    for (final item in plan)
      RenameResult(
        photoId: item.photoId,
        source: item.source,
        newPath: failed || item.unchanged ? null : item.target,
        outcome: item.unchanged
            ? RenameOutcome.unchanged
            : failed
            ? RenameOutcome.error
            : RenameOutcome.renamed,
      ),
  ];
}

/// A unique hidden temp path in [finalPath]'s folder for the phase-1 stage.
/// [part] tells an item's sidecars (1, 2, …) apart from its photo (0).
String _tempPath(String finalPath, int i, [int part = 0]) => p.join(
  p.dirname(finalPath),
  '.cullrename_${i}_${part}_${DateTime.now().microsecondsSinceEpoch}.tmp',
);

/// Best-effort restore of a phase-1 temp file back to its original path when
/// phase 2 fails, so the file stays where the DB row expects it.
void _rollBack(String temp, String original) {
  try {
    publishNoReplace(temp, original);
  } on Object {
    // Nothing more we can do; the item is already reported as an error.
  }
}
