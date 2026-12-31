import 'dart:io';

import 'package:cullimingo/core/db/database.dart';
import 'package:cullimingo/core/files/supported_files.dart';
import 'package:cullimingo/features/library/data/exif_columns.dart';
import 'package:cullimingo/features/library/data/folder_scanner.dart';
import 'package:cullimingo/features/metadata/data/metadata_repository.dart';
import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;

/// Bridges folder scanning and the drift read model. The import runs in two
/// passes (Phase 2): a fast walk that fills the grid right away, then an EXIF
/// backfill that adds capture time / camera in the background.
class LibraryRepository {
  /// Creates a repository over [db]. When [metadata] is given, existing XMP
  /// sidecars seed the read model on import.
  ///
  /// [scanner] lists a folder (default [scanFolder]); tests inject one that
  /// reports unreadable entries.
  const LibraryRepository(
    AppDatabase db, {
    this.metadata,
    this.onScan,
    FolderScanner scanner = scanFolder,
  }) : _db = db,
       _scan = scanner;

  // The read-model database. Private: queries stay behind named AppDatabase
  // methods so the schema never becomes this repository's public API.
  final AppDatabase _db;

  /// Optional metadata repository for sidecar sync.
  final MetadataRepository? metadata;

  /// Receives the same listing for darktable status on open and refresh.
  final Future<void> Function(List<ScannedFile> files)? onScan;

  final FolderScanner _scan;

  /// Finds the import for [root] if it was opened before, else creates an empty
  /// one. Returns `(importId, isNew)`. Reusing the existing import is what lets
  /// a previously-opened folder open again (its photos already exist; a fresh
  /// import would insertOrIgnore nothing and show an empty grid).
  Future<(int, bool)> findOrCreateImport(String root) async {
    final existing =
        await (_db.select(_db.imports)
              ..where((t) => t.sourcePath.equals(root))
              ..limit(1))
            .getSingleOrNull();
    if (existing != null) return (existing.id, false);
    final id = await _db.createImport(
      sourcePath: root,
      cardLabel: p.basename(root),
    );
    return (id, true);
  }

  /// Fills [importId]: fast pass inserts rows so the grid appears at once, then
  /// an EXIF backfill updates capture time/camera, then sidecars are applied.
  /// [recursive] controls whether sub-folders are included (the cull grid is
  /// always photo-only — videos are never scanned into the read model).
  Future<void> populateImport(
    int importId,
    String root, {
    bool recursive = true,
  }) async {
    // Include videos so clips show in the grid (with a poster frame / placeholder
    // and external-player open); the grid is otherwise photo-centric.
    final files = (await _scan(
      root,
      recursive: recursive,
      includeVideos: true,
    )).files;
    // Photos another folder already brought in keep their rows.
    final known = {
      for (final row in await _db.photosForImport(
        importId,
        recursive: recursive,
      ))
        row.path: row,
    };
    await _db.insertPhotos(
      files.map(
        (f) => PhotosCompanion.insert(
          importId: Value(importId),
          path: f.path,
          mtime: f.mtime,
          isRaw: Value(f.isRaw),
          // Not read yet: a photo can be marked before the import is done.
          keywordsEdited: const Value(null),
        ),
      ),
    );
    await Future.wait([
      _backfillExif([
        for (final f in files)
          if (known[f.path] case final row when row == null || _changed(f, row))
            f.path,
      ], known: known),
      _backfillExposure([
        for (final f in files)
          if (known[f.path] case final row? when !_changed(f, row)) row,
      ]),
      if (onScan != null) onScan!(files),
    ]);
    // Run the metadata pass when the scan saw either a `.xmp` sidecar (RAW) or
    // a file that can carry XMP embedded inside it (JPEG/HEIC/TIFF — how C1/LR
    // store marks on export). A fresh RAW card has neither, so this still skips
    // the per-file read that would otherwise stall the UI on a plain ingest.
    if (files.any((f) => f.hasSidecar || carriesEmbeddedXmp(f.path))) {
      await metadata?.applySidecarsForImport(importId);
    }
  }

  /// Re-scans [root] for an already-open [importId]: inserts files that
  /// appeared on disk, removes rows whose file is gone, updates rows whose
  /// file changed in place (new mtime — the row keeps its marks but follows
  /// the file), and reads marks for the new files only (existing photos keep
  /// their current DB marks, so a local edit isn't clobbered). Returns counts
  /// for the UI plus the changed paths, so the caller can drop their stale
  /// RAM previews (the disk cache self-invalidates via the mtime in its key;
  /// the RAM tier is keyed by path alone).
  ///
  /// When the folder looks unavailable — [root] is gone, or it lists empty
  /// while the import still has photos — nothing is touched and `unavailable`
  /// is set: an unplugged card or drive (or a Linux mount point left empty)
  /// must not read as "every photo was deleted", which used to drop every row
  /// and the database-only state with it (rotation, stacks, selections).
  ///
  /// Likewise, when the scan couldn't read part of the folder (a permission
  /// error on a sub-folder, a stalled card reader), the listing is incomplete:
  /// new and changed files are still picked up, but nothing is removed, and
  /// `unreadable` counts what the scan skipped.
  ///
  /// [recursive] off scopes everything — the listing *and* what counts as
  /// removed — to the files directly in [root], so turning sub-folders off
  /// hides their photos without deleting the rows another tab still shows.
  Future<
    ({
      int added,
      int removed,
      List<String> changedPaths,
      bool unavailable,
      int unreadable,
    })
  >
  refreshImport(
    int importId,
    String root, {
    bool recursive = true,
  }) async {
    const unavailable = (
      added: 0,
      removed: 0,
      changedPaths: <String>[],
      unavailable: true,
      unreadable: 0,
    );
    // Async on purpose: the root may sit on slow removable media.
    // ignore: avoid_slow_async_io
    if (!await Directory(root).exists()) return unavailable;
    final scan = await _scan(
      root,
      recursive: recursive,
      includeVideos: true,
    );
    final files = scan.files;
    final diskPaths = files.map((f) => f.path).toSet();
    final existing = await _db.photosForImport(
      importId,
      recursive: recursive,
    );
    if (files.isEmpty && existing.isNotEmpty) return unavailable;
    final existingPaths = existing.map((row) => row.path).toSet();
    final rowByPath = {for (final row in existing) row.path: row};

    // Files the read model doesn't have yet. A file another tab already
    // brought in is shown here too (membership is by folder, not by row), so
    // it's never re-inserted or taken away from that tab.
    final newFiles = files
        .where((f) => !existingPaths.contains(f.path))
        .toList();
    // A file missing from an incomplete listing may just sit in the part the
    // scan couldn't read — never treat that as deleted.
    final removedPaths = scan.complete
        ? existingPaths.difference(diskPaths).toList()
        : const <String>[];

    if (newFiles.isNotEmpty) {
      await _db.insertPhotos(
        newFiles.map(
          (f) => PhotosCompanion.insert(
            importId: Value(importId),
            path: f.path,
            mtime: f.mtime,
            isRaw: Value(f.isRaw),
            // Not read yet: a photo can be marked before the import is done.
            keywordsEdited: const Value(null),
          ),
        ),
      );
      await _backfillExif(newFiles.map((f) => f.path).toList());
      await metadata?.applyMarksForPaths(
        importId,
        newFiles.map((f) => f.path).toSet(),
      );
    }
    if (removedPaths.isNotEmpty) {
      await _db.deletePhotosByPaths(removedPaths);
    }

    // Files overwritten/edited in place: the on-disk mtime moved past the
    // stored row (compared at whole seconds — drift persists seconds). The
    // marks stay; mtime and EXIF-derived columns follow the new content.
    final changedFiles = [
      for (final f in files)
        if (rowByPath[f.path] case final row? when _changed(f, row)) f,
    ];
    if (changedFiles.isNotEmpty) {
      await _db.batch((b) {
        for (final f in changedFiles) {
          b.update(
            _db.photos,
            PhotosCompanion(mtime: Value(f.mtime)),
            where: (t) => t.path.equals(f.path),
          );
        }
      });
      await _backfillExif(
        changedFiles.map((f) => f.path).toList(),
        known: rowByPath,
      );
    }

    // Backfill exposure fields for rows imported before the v8 schema. Runs
    // once per legacy row (sentinel-guarded), so a reopened shoot picks up
    // bracket detection without a manual re-import.
    await Future.wait([
      _backfillExposure(existing),
      if (onScan != null) onScan!(files),
    ]);
    return (
      added: newFiles.length,
      removed: removedPaths.length,
      changedPaths: [for (final f in changedFiles) f.path],
      unavailable: false,
      unreadable: scan.unreadable.length,
    );
  }

  /// Convenience that finds/creates and fully populates an import (tests).
  Future<int> importFolder(String root, {bool recursive = true}) async {
    final (importId, _) = await findOrCreateImport(root);
    await populateImport(importId, root, recursive: recursive);
    return importId;
  }

  /// Whether [file] was changed since [row] was stored (drift keeps seconds).
  static bool _changed(ScannedFile file, Photo row) =>
      file.mtime.millisecondsSinceEpoch ~/ 1000 !=
      row.mtime.millisecondsSinceEpoch ~/ 1000;

  /// Skips a photo that was marked or turned in the meantime: its EXIF was read
  /// then, and the turn may have changed the file since. [known] has the rows
  /// that existed before, by path. Those are updated unless they were turned.
  Future<void> _backfillExif(
    List<String> paths, {
    Map<String, Photo> known = const {},
  }) async {
    if (paths.isEmpty) return;
    final exif = await scanExif(paths);
    if (exif.isEmpty) return;
    await _db.batch((b) {
      for (final e in exif) {
        b.update(
          _db.photos,
          exifColumns(e),
          where: (t) =>
              t.path.equals(e.path) &
              switch (known[e.path]) {
                null => t.exposureTime.isNull(),
                final row => t.orientation.equals(row.orientation),
              },
        );
      }
    });
  }

  /// Refresh camera serial, shutter count and exposure for older rows.
  /// Only fill missing GPS so manual edits and sidecar updates survive.
  /// The 0.0 sentinel marks a completed scan with no exposure time.
  /// A photo whose import was cut short gets all of its EXIF.
  Future<void> _backfillExposure(List<Photo> existing) async {
    final stale = {
      for (final row in existing)
        if (row.exposureTime == null && !isVideoPath(row.path)) row.path: row,
    };
    if (stale.isEmpty) return;
    final exif = await scanExif(stale.keys.toList());
    if (exif.isEmpty) return;
    await _db.batch((b) {
      for (final e in exif) {
        final row = stale[e.path];
        if (row != null && exifUnread(row)) {
          b.update(
            _db.photos,
            exifColumns(e),
            where: (t) => t.path.equals(e.path) & t.exposureTime.isNull(),
          );
          continue;
        }
        final fillGps =
            row != null &&
            row.latitude == null &&
            row.longitude == null &&
            e.latitude != null &&
            e.longitude != null;
        b.update(
          _db.photos,
          PhotosCompanion(
            cameraSerial: Value(e.cameraSerial),
            shutterCount: Value(e.shutterCount),
            exposureBias: Value(e.exposureBias),
            exposureTime: Value(e.exposureTime ?? 0),
            latitude: fillGps ? Value(e.latitude) : const Value.absent(),
            longitude: fillGps ? Value(e.longitude) : const Value.absent(),
          ),
          where: (t) => t.path.equals(e.path),
        );
      }
    });
  }

  /// Reactive stream of the photos in [importId], ordered for the grid.
  /// With [recursive] off, only the files directly in its folder.
  Stream<List<Photo>> watchImport(int importId, {bool recursive = true}) =>
      _db.watchPhotosForImport(importId, recursive: recursive);
}
