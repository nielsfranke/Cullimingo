import 'dart:io';

import 'package:cullimingo/core/db/database.dart';
import 'package:cullimingo/core/db/tables.dart' show IptcCoreConverter;
import 'package:cullimingo/core/files/supported_files.dart';
import 'package:cullimingo/core/logging/app_logger.dart';
import 'package:cullimingo/core/raw/orientation_math.dart';
import 'package:cullimingo/features/library/data/exif_columns.dart';
import 'package:cullimingo/features/library/data/folder_scanner.dart';
import 'package:cullimingo/features/metadata/data/jpeg_xmp_writer.dart';
import 'package:cullimingo/features/metadata/data/marks_merge.dart';
import 'package:cullimingo/features/metadata/data/marks_reader.dart';
import 'package:cullimingo/features/metadata/data/xmp_sidecar.dart';
import 'package:cullimingo/features/metadata/domain/iptc_core.dart';
import 'package:cullimingo/features/metadata/domain/keyword_text.dart';
import 'package:cullimingo/features/metadata/domain/xmp_data.dart';
import 'package:cullimingo/shared/models/cull_marks.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart' show compute, listEquals;

/// The marks that undo can take back one by one.
enum MarkField {
  /// Stars.
  rating,

  /// Pick or reject.
  flag,

  /// Colour label.
  color,

  /// Manual bracket stack.
  stack,
}

/// The marks a photo's files had before it was marked here.
typedef FileMarks = ({
  int rating,
  ColorLabel color,
  PickFlag flag,
  String? stackId,
});

/// Outcome of a disk → DB sync pass (`BUILD_PLAN.md` §4).
class SyncResult {
  /// Creates a result.
  const SyncResult({this.updated = 0, this.conflicts = 0});

  /// Photos whose marks were adopted from an externally-changed sidecar.
  final int updated;

  /// Photos changed both locally and externally since the last sync — the
  /// newer side won (last-writer-wins) but the clash is surfaced.
  final int conflicts;

  /// Whether anything changed.
  bool get isEmpty => updated == 0 && conflicts == 0;
}

/// Keeps the drift read model and XMP sidecars in sync (`BUILD_PLAN.md` §4).
///
/// Policy: every local mark change writes through to the sidecar immediately
/// and records the sidecar's mtime (`xmpMtime`). A later
/// [syncSidecarsFromDisk] compares that with the file's current mtime to spot
/// edits made in Capture One / Lightroom; ties between a local and an external
/// change are resolved last-writer-wins by mtime and flagged as a conflict.
class MetadataRepository {
  /// Creates a repository over [db]. [onSync] (optional) is notified with the
  /// photo count as sidecar writes begin (`+n`) and finish (`-n`), so the UI
  /// can show a "Syncing N…" indicator and the quit guard can wait for pending
  /// writes. [onWriteError] (optional) is notified with the number of photos
  /// whose sidecar couldn't be written (a read-only volume, a full disk, a
  /// removed drive), so the UI can warn instead of the failure being invisible.
  /// Both are left null in tests / where the write isn't user-visible.
  ///
  /// [embedInJpeg] (optional) is asked on every write whether JPEGs should
  /// also get the marks as embedded XMP (Settings → JPEG metadata, GitHub
  /// #32); null means never.
  ///
  /// [darktableSidecars] (optional) is asked on every read and write whether
  /// to use darktable's per-file sidecars and dialect (Settings → darktable,
  /// GitHub #35); null means never.
  MetadataRepository(
    AppDatabase db, {
    this.onSync,
    this.onWriteError,
    this.embedInJpeg,
    this.darktableSidecars,
  }) : _db = db;

  // The read-model database. Private: queries stay behind named AppDatabase
  // methods so the schema never becomes this repository's public API.
  final AppDatabase _db;

  /// Sidecar-write progress reporter (see the constructor).
  final void Function(int deltaPhotos)? onSync;

  /// Sidecar-write failure reporter (see the constructor).
  final void Function(int failedPhotos)? onWriteError;

  /// Whether to embed marks in JPEGs too (see the constructor).
  final bool Function()? embedInJpeg;

  /// Whether darktable's sidecars are used (see the constructor).
  final bool Function()? darktableSidecars;

  bool get _darktable => darktableSidecars?.call() ?? false;

  // The last queued file access (see [_queued]).
  Future<void> _lastWrite = Future.value();

  // What the files said about photos that were marked before they were read.
  // Undoing such a mark has to bring this back.
  final Map<int, FileMarks> _fileMarks = {};

  /// What the files of a photo said that was marked before they were read, or
  /// null if there is no such photo (yet).
  FileMarks? fileMarks(int photoId) => _fileMarks[photoId];

  // Marks set here before the photo's files were read, by photo id. Tells
  // "cleared here" from "not read yet", which look the same in the row.
  final Map<int, Set<MarkField>> _ownMarks = {};

  /// Records that [field] of [photoIds] was set here, or with [own] false that
  /// this was undone. Only matters until the files are read. Call it in the
  /// transaction that stores the mark.
  void setOwnMark(Iterable<int> photoIds, MarkField field, {bool own = true}) {
    for (final id in photoIds) {
      final fields = _ownMarks.putIfAbsent(id, () => {});
      own ? fields.add(field) : fields.remove(field);
    }
  }

  /// Whether nobody knows [photo]'s [field] yet: its files were not read, and
  /// it was not set here.
  bool isMarkUnknown(Photo photo, MarkField field) =>
      marksUnread(photo) && !(_ownMarks[photo.id]?.contains(field) ?? false);

  // The last rewrite of each JPEG that is still going on, by path.
  final Map<String, Future<void>> _jpegRewrites = {};

  /// Runs [rewrite] after earlier ones of the same JPEG. Embedding marks and
  /// turning the photo both replace the whole file, so at the same time one
  /// would undo the other.
  Future<T> rewriteJpeg<T>(String path, Future<T> Function() rewrite) async {
    final result = (_jpegRewrites[path] ?? Future<void>.value()).then(
      (_) => rewrite(),
    );
    final done = result.then<void>((_) {}, onError: (_) {});
    _jpegRewrites[path] = done;
    try {
      return await result;
    } finally {
      if (identical(_jpegRewrites[path], done)) {
        // The value is the future that just finished.
        // ignore: unawaited_futures
        _jpegRewrites.remove(path);
      }
    }
  }

  /// Whether the marks in [photo]'s files were never read (import running).
  static bool marksUnread(Photo photo) =>
      photo.keywordsEdited == null && !photo.hasXmp;

  /// Runs [job] after every earlier one. Two batches must never write the same
  /// photo at once: the older one could land last and undo the newer edit. And
  /// a read in the middle of a batch would take our own file for an outside
  /// edit. Never await a queued method from within a job.
  Future<T> _queued<T>(Future<T> Function() job) {
    final result = _lastWrite.then((_) => job());
    _lastWrite = result.then<void>((_) {}, onError: (_) {});
    return result;
  }

  /// Mirrors a photo's current marks out to its XMP sidecar (call after a
  /// rating/flag/colour/keyword change) and records the new sidecar mtime so a
  /// later sync won't mistake our own write for an external edit.
  Future<void> writeSidecarForPhoto(int photoId) =>
      writeSidecarsForPhotos([photoId]);

  /// Mirrors many photos' marks out to their XMP sidecars in one batch: the
  /// file writes run a few at a time (independent files), then the sync
  /// bookkeeping (`xmpMtime` etc.) lands in a single transaction — the photos
  /// stream emits once for the whole batch instead of once per photo, so the
  /// grid rebuilds once after a batch mark (§0.6).
  Future<void> writeSidecarsForPhotos(List<int> photoIds) async {
    if (photoIds.isEmpty) return;
    final count = (await _db.photosByIds(photoIds)).length;
    if (count == 0) return;
    // Counted before it waits its turn, so quitting waits for it too.
    onSync?.call(count);
    try {
      final failed = await _queued(() => _writeSidecarsNow(photoIds));
      if (failed > 0) onWriteError?.call(failed);
    } finally {
      onSync?.call(-count);
    }
  }

  /// Reads the rows when it is this batch's turn, so the files get the latest
  /// marks. Returns the number of failures.
  Future<int> _writeSidecarsNow(List<int> photoIds) async {
    final rows = await _db.photosByIds(photoIds);
    return rows.isEmpty ? 0 : _writeSidecarsForRows(rows);
  }

  /// Writes each row's sidecar (a few files at a time), then records the sync
  /// bookkeeping for the ones that succeeded in a single transaction. A file we
  /// can't write (a read-only volume, a full disk, a removed drive) is skipped
  /// rather than throwing and aborting the whole batch: the DB marks already
  /// landed, so the row keeps its pending `marksMtime` (stays locally-dirty, so
  /// it's re-written the next time that photo is marked) and counts toward the
  /// returned failure total, which the caller surfaces to the user. Returns the
  /// number of photos whose sidecar write failed.
  Future<int> _writeSidecarsForRows(List<Photo> photos) async {
    final rows = await withKeywordLevels(photos);
    // Keywords an unedited photo's sidecar turned out to have.
    final foundKeywords = <int, List<String>>{};
    final mtimes = <int, DateTime?>{};
    // New photo mtimes for JPEGs we embedded into, so the next folder refresh
    // doesn't report our own write as an outside edit.
    final photoMtimes = <int, DateTime>{};
    final failed = <int>{};
    // What the files say after the write.
    final merged = <int, Photo>{};
    // Failed after the sidecar was written, i.e. only the JPEG is behind.
    final sidecarOnly = <int>{};
    // One folder listing for the whole batch (RAW+JPEG pairing, see
    // [SidecarResolver]).
    final resolver = SidecarResolver(darktable: _darktable);
    final (marks: outside, :stamps) = await _changedOutside(rows, resolver);
    final embed = embedInJpeg?.call() ?? false;
    var next = 0;
    Future<void> worker() async {
      while (next < rows.length) {
        final row = rows[next++];
        try {
          // A big batch takes a while: look again right before the write.
          if (_knowsBase(row) &&
              await readMarksStamp(row.path, resolver: resolver) !=
                  stamps[row.id]) {
            final again = await _changedOutside([row], resolver);
            if (again.marks[row.id] case final marks?) outside[row.id] = marks;
          }
          final file = outside[row.id];
          final photo = file == null
              ? row
              : mergeMarks(
                  row,
                  file,
                  base: row.marksBase ?? encodeMarksBase(row),
                  fileIptc: _adoptedIptc(row, file),
                  darktable: _darktable,
                );
          final orientation = rotateOrientation(
            photo.orientation,
            photo.userRotation,
          );
          final data = XmpData(
            rating: photo.rating,
            color: photo.colorLabel,
            flag: photo.flag,
            keywords: photo.keywords,
            iptc: photo.iptc,
            dateCreated: photo.capturedAt,
            orientation: orientation,
            stackId: photo.stackId,
          );
          // Only a keyword edit may replace what the files say (#46).
          final keepKeywords = photo.keywordsEdited != true;
          final keywords = await writeSidecar(
            photo.path,
            data,
            resolver: resolver,
            keepKeywords: keepKeywords,
          );
          if (keepKeywords && !listEquals(keywords, row.keywords)) {
            foundKeywords[photo.id] = keywords;
          }
          mtimes[photo.id] = await readSidecarMtime(
            photo.path,
            resolver: resolver,
          );
          sidecarOnly.add(photo.id);
          merged[photo.id] = photo.copyWith(keywords: keywords);
          // Opt-in: the same marks inside the JPEG itself, for Lightroom
          // Classic (#32). After the sidecar, so the durable copy lands first;
          // a failure here counts like a sidecar failure.
          if (embed &&
              isJpegPath(photo.path) &&
              await rewriteJpeg(
                photo.path,
                () => writeEmbeddedXmpToJpeg(
                  photo.path,
                  data,
                  keepKeywords: keepKeywords,
                ),
              )) {
            // ignore: avoid_slow_async_io — one stat per embedded JPEG.
            photoMtimes[photo.id] = await File(photo.path).lastModified();
          }
          sidecarOnly.remove(photo.id);
        } on Object catch (e) {
          // Counted (the caller warns with the total); the *reason* would be
          // lost without a trace — read-only volume vs full disk matters.
          appTalker.warning('Sidecar write failed (${row.path}): $e');
          failed.add(row.id);
        }
      }
    }

    const concurrency = 4;
    await Future.wait([
      for (var w = 0; w < concurrency && w < rows.length; w++) worker(),
    ]);

    // Bookkeeping only for the rows we actually wrote; failed rows stay
    // locally-dirty so a later sync tries again.
    final written = [
      for (final p in rows)
        if (!failed.contains(p.id)) p,
    ];
    if (written.isNotEmpty || sidecarOnly.isNotEmpty) {
      await _db.transaction(() async {
        // Our own sidecar must not look like an outside edit, or the next sync
        // would adopt it and forget that the JPEG still has to be written.
        final now = {
          for (final photo in await _db.photosByIds(merged.keys.toList()))
            photo.id: photo,
        };
        // What the row has to take over from the files. A change made while
        // they were being written stays, on top of what they say now.
        PhotosCompanion taken(Photo written, {bool clean = false}) {
          final current = now[written.id];
          if (current == null) return const PhotosCompanion();
          final row = _onExifOf(current, written);
          final photo = identical(row, written)
              ? merged[row.id]!
              : _onExifOf(
                  current,
                  merged[row.id]!,
                  stated: outside[row.id]?.orientation,
                );
          final base = clean || current.marksMtime == null
              ? const Value<String?>.absent()
              : Value<String?>(encodeMarksBase(photo));
          final file = outside[row.id];
          if (file == null && listEquals(photo.keywords, row.keywords)) {
            return PhotosCompanion(marksBase: base);
          }
          final next = mergeMarks(
            current,
            XmpData(
              rating: photo.rating,
              flag: photo.flag,
              color: photo.colorLabel,
              stackId: photo.stackId,
              keywords: photo.keywords,
              orientation: rotateOrientation(
                photo.orientation,
                photo.userRotation,
              ),
            ),
            base: encodeMarksBase(row),
            fileIptc: photo.iptc,
            darktable: _darktable,
          );
          final crop = file == null ? const PhotosCompanion() : _cropFrom(file);
          return crop.copyWith(
            rating: Value(next.rating),
            flag: Value(next.flag),
            colorLabel: Value(next.colorLabel),
            stackId: Value(next.stackId),
            userRotation: Value(next.userRotation),
            iptc: Value(next.iptc),
            // Unedited ones are stored below.
            keywords: next.keywordsEdited ?? false
                ? Value(next.keywords)
                : const Value.absent(),
            marksBase: base,
          );
        }

        for (final row in rows) {
          if (!sidecarOnly.contains(row.id)) continue;
          await (_db.update(
            _db.photos,
          )..where((t) => t.id.equals(row.id))).write(
            taken(row).copyWith(
              hasXmp: const Value(true),
              xmpMtime: Value(mtimes[row.id]),
            ),
          );
        }
        for (final photo in written) {
          // Marked again while the files were being written: that change is
          // still to be written, so it must stay pending.
          final current = now[photo.id];
          final clean =
              current != null && _sameMarks(_onExifOf(current, photo), current);
          await (_db.update(
            _db.photos,
          )..where((t) => t.id.equals(photo.id))).write(
            taken(photo, clean: clean).copyWith(
              hasXmp: const Value(true),
              xmpMtime: Value(mtimes[photo.id]),
              // DB and sidecar now match → no pending local change. (Also
              // dodges a false "locally dirty" from sub-second marksMtime vs
              // second-truncated file mtime.)
              marksMtime: clean ? const Value(null) : const Value.absent(),
              marksBase: clean ? const Value(null) : null,
              // Set again to what they were: nothing is left to write.
              keywordsEdited: clean && (current.keywordsEdited ?? false)
                  ? const Value(false)
                  : const Value.absent(),
              xmpConflict: clean ? const Value(false) : const Value.absent(),
              mtime: photoMtimes.containsKey(photo.id)
                  ? Value(photoMtimes[photo.id]!)
                  : const Value.absent(),
            ),
          );
        }
        // Separate and conditional: a keyword edit made while the files were
        // being written must stay marked as unwritten.
        await _db.storeReadKeywords([
          for (final photo in written)
            // [taken] has just stored the merged ones. Left out if they were
            // edited again.
            if ((photo.keywordsEdited ?? false) &&
                listEquals(now[photo.id]?.keywords, photo.keywords))
              (
                before: merged[photo.id]!,
                keywords: merged[photo.id]!.keywords,
                edited: false,
              ),
          // Even when the JPEG failed: the sync won't read this sidecar again.
          for (final photo in rows)
            if (foundKeywords[photo.id] case final keywords?)
              (before: photo, keywords: keywords, edited: false),
        ]);
      });
    }
    return failed.length;
  }

  /// [photo] on top of the EXIF orientation that [current] got while the files
  /// were being written. It is the file's own, not a turn made here. [stated]
  /// is the orientation another app gave the photo, if any. A photo turned here
  /// stays as it is: the file then has the turn on the wrong orientation, and
  /// the next write has to correct that.
  static Photo _onExifOf(Photo current, Photo photo, {int? stated}) {
    if (photo.exposureTime != null ||
        current.exposureTime == null ||
        photo.orientation == current.orientation ||
        (photo.userRotation != 0 && stated == null)) {
      return photo;
    }
    return photo.copyWith(
      orientation: current.orientation,
      userRotation: stated == null
          ? 0
          : quarterTurnsBetween(current.orientation, stated) ?? 0,
    );
  }

  /// Whether it is known what was changed here in [photo]. Not for a change
  /// that has been pending since before `Photos.marksBase` existed.
  static bool _knowsBase(Photo photo) =>
      photo.marksMtime == null || photo.marksBase != null;

  /// What the files of [photos] say, by photo id, where another app changed
  /// them since we last read or wrote them. Leaves out those without a base
  /// ([_knowsBase]). The stamps are from just before the files were read.
  Future<({Map<int, XmpData> marks, Map<int, MarksStamp> stamps})>
  _changedOutside(
    List<Photo> photos,
    SidecarResolver resolver,
  ) async {
    final known = [
      for (final photo in photos)
        if (_knowsBase(photo)) photo,
    ];
    final stamps = <int, MarksStamp>{};
    const concurrency = 16;
    for (var i = 0; i < known.length; i += concurrency) {
      await Future.wait([
        for (final photo in known.skip(i).take(concurrency))
          readMarksStamp(
            photo.path,
            resolver: resolver,
          ).then((stamp) => stamps[photo.id] = stamp),
      ]);
    }
    final changed = [
      for (final photo in known)
        if (changedOutside(
          stamps[photo.id]!,
          sidecar: photo.xmpMtime,
          image: photo.mtime,
        ))
          photo,
    ];
    final marks = <int, XmpData>{};
    if (changed.isNotEmpty) {
      final reads = await compute(readOutsideMarksIn, (
        paths: [for (final photo in changed) photo.path],
        darktable: _darktable,
      ));
      for (final (i, photo) in changed.indexed) {
        if (reads[i] case final read?) marks[photo.id] = read;
      }
    }
    return (marks: marks, stamps: stamps);
  }

  /// Whether [a] and [b] would be written to the files the same way.
  static bool _sameMarks(Photo a, Photo b) =>
      a.rating == b.rating &&
      a.colorLabel == b.colorLabel &&
      a.flag == b.flag &&
      listEquals(a.keywords, b.keywords) &&
      _iptcText(a.iptc) == _iptcText(b.iptc) &&
      a.orientation == b.orientation &&
      a.userRotation == b.userRotation &&
      a.stackId == b.stackId;

  static String _iptcText(IptcCore iptc) =>
      const IptcCoreConverter().toSql(iptc);

  /// [rows] with their keyword levels. Rows whose keywords were never read,
  /// or only by a version that didn't know levels, have them read from disk now
  /// (GitHub #46). Await it before keywords are exported or changed; later
  /// calls return [rows] as they are. Photos of a running import get all
  /// their marks this way, see [_fillUnread].
  Future<List<Photo>> withKeywordLevels(List<Photo> rows) async {
    final old = [
      for (final photo in rows)
        if (photo.keywordsEdited == null) photo,
    ];
    if (old.isEmpty) return rows;
    final noExif = [
      for (final photo in old)
        if (marksUnread(photo) && exifUnread(photo)) photo.path,
    ];
    final (reads, exif) = await (
      compute(readKeywordsForPathsIn, (
        paths: [for (final photo in old) photo.path],
        darktable: _darktable,
        embedded: embedInJpeg?.call() ?? false,
      )),
      noExif.isEmpty ? Future.value(<ScannedExif>[]) : scanExif(noExif),
    ).wait;
    final exifByPath = {for (final e in exif) e.path: e};
    await _db.transaction(() async {
      await _fillUnread({
        for (final (i, photo) in old.indexed)
          if (reads[i] case final read?)
            photo.id: (marks: read.marks, exif: exifByPath[photo.path]),
      });
      await _db.storeReadKeywords([
        for (final (i, photo) in old.indexed)
          if (reads[i] case final read?) _firstKeywords(photo, read),
      ]);
    });
    final fresh = {
      for (final photo in await _db.photosByIds([for (final p in rows) p.id]))
        photo.id: photo,
    };
    return [for (final photo in rows) ?fresh[photo.id]];
  }

  /// Gives the photos of an import that is still running what their files say
  /// ([files] by photo id), except where they were marked here already. The
  /// next write replaces all of it in the sidecar, so without this a rating
  /// given early would erase captions, labels and the rest from the file. The
  /// EXIF comes along because a rotation only means something on top of it.
  Future<void> _fillUnread(
    Map<int, ({XmpData? marks, ScannedExif? exif})> files,
  ) async {
    final rows = await _db.photosByIds(files.keys.toList());
    await _db.batch((b) {
      for (final row in rows) {
        // Rows from before schema 14 have their marks and only lack levels.
        if (!marksUnread(row)) continue;
        final own = _ownMarks.remove(row.id) ?? const {};
        final (marks: xmp, :exif) = files[row.id]!;
        var photo = row;
        // The import may have stored it while the files were read.
        if (exif != null && exifUnread(row)) {
          b.update(
            _db.photos,
            exifColumns(exif),
            where: (t) => t.id.equals(row.id),
          );
          photo = row.copyWith(
            orientation: exif.orientation ?? 1,
            capturedAt: Value(exif.capturedAt),
          );
        }
        if (xmp == null) continue;
        if (row.marksMtime != null) {
          // From here on, only what differs from the file was changed here.
          final file = photo.copyWith(
            rating: xmp.rating,
            flag: xmp.flag,
            colorLabel: xmp.color,
            stackId: Value(xmp.stackId),
            userRotation: _turnsFromSidecar(photo.orientation, xmp) ?? 0,
            keywords: xmp.keywords,
            iptc: _adoptedIptc(photo, xmp),
          );
          b.update(
            _db.photos,
            PhotosCompanion(marksBase: Value(encodeMarksBase(file))),
            where: (t) => t.id.equals(row.id),
          );
          _fileMarks[row.id] = (
            rating: xmp.rating,
            color: xmp.color,
            flag: xmp.flag,
            stackId: xmp.stackId,
          );
        }
        final turns = row.userRotation != 0
            ? null
            : _turnsFromSidecar(photo.orientation, xmp);
        b.update(
          _db.photos,
          _cropFrom(xmp).copyWith(
            rating: Value(
              row.rating == 0 && !own.contains(MarkField.rating)
                  ? xmp.rating
                  : row.rating,
            ),
            colorLabel: Value(
              row.colorLabel == ColorLabel.none &&
                      !own.contains(MarkField.color)
                  ? xmp.color
                  : row.colorLabel,
            ),
            flag: Value(
              row.flag == PickFlag.none && !own.contains(MarkField.flag)
                  ? xmp.flag
                  : row.flag,
            ),
            iptc: Value(
              IptcCore.fromJson({
                ..._adoptedIptc(photo, xmp).toJson(),
                ...row.iptc.toJson(),
              }),
            ),
            stackId: Value(
              own.contains(MarkField.stack)
                  ? row.stackId
                  : row.stackId ?? xmp.stackId,
            ),
            userRotation: turns == null ? const Value.absent() : Value(turns),
            hasXmp: const Value(true),
          ),
          where: (t) => t.id.equals(row.id),
        );
      }
    });
  }

  /// The read-only Lightroom/Camera Raw crop in [xmp], for display.
  static PhotosCompanion _cropFrom(XmpData xmp) => PhotosCompanion(
    hasCrop: Value(xmp.crop != null),
    cropLeft: Value(xmp.crop?.left),
    cropTop: Value(xmp.crop?.top),
    cropRight: Value(xmp.crop?.right),
    cropBottom: Value(xmp.crop?.bottom),
    cropAngle: Value(xmp.crop?.angle),
  );

  /// What to store for [photo], whose keywords were not [read] before.
  static ({Photo before, List<String> keywords, bool edited}) _firstKeywords(
    Photo photo,
    KeywordsRead read,
  ) {
    // Says what an older version found: nobody edited it.
    if (listEquals(photo.keywords, read.flat)) {
      return (before: photo, keywords: read.keywords, edited: false);
    }
    final own = normalizeKeywords(photo.keywords);
    // Nothing found can also mean unreadable: keep what is known.
    if (photo.marksMtime == null) {
      return (
        before: photo,
        keywords: read.keywords.isEmpty ? own : read.keywords,
        edited: false,
      );
    }
    // Either these were edited here and never reached the files, or another app
    // changed the files and the pending change is a rating given a moment ago.
    // File times can't tell the two apart, so keep the keywords of both sides.
    final known = {...read.keywords, ...flattenKeywords(read.keywords)};
    if (own.every(known.contains)) {
      return (before: photo, keywords: read.keywords, edited: false);
    }
    // Now the files get rewritten, the JPEG too: its keywords must come along.
    // Only our own words are checked against levels. A plain word that a file
    // lists beside its path is a keyword of its own.
    final files = normalizeKeywords([...read.keywords, ...read.embedded]);
    final inFiles = {...files, ...flattenKeywords(files)};
    return (
      before: photo,
      keywords: [
        ...files,
        for (final keyword in own)
          if (!inFiles.contains(keyword)) keyword,
      ],
      edited: true,
    );
  }

  /// Writes the current marks of [photoIds]' JPEGs into each file's embedded
  /// XMP — the one-off "Write marks into JPEG files…" command for photos rated
  /// before the setting was on (GitHub #32). Runs regardless of the setting;
  /// non-JPEGs and JPEGs without marks are skipped. Only rating, label,
  /// pick/reject and keywords change in the file ([writeEmbeddedXmpToJpeg]).
  /// The new file mtimes are recorded so a refresh doesn't report our own
  /// writes as outside edits.
  Future<({int written, int unchanged, int failed})> embedMarksInJpegs(
    List<int> photoIds,
  ) async {
    // Counted before it waits its turn, so quitting waits for it too.
    onSync?.call(photoIds.length);
    try {
      return await _queued(() => _embedMarksInJpegs(photoIds));
    } finally {
      onSync?.call(-photoIds.length);
    }
  }

  Future<({int written, int unchanged, int failed})> _embedMarksInJpegs(
    List<int> photoIds,
  ) async {
    final rows = await withKeywordLevels([
      for (final photo in await _db.photosByIds(photoIds))
        if (isJpegPath(photo.path)) photo,
    ]);
    if (rows.isEmpty) return (written: 0, unchanged: 0, failed: 0);
    final mtimes = <int, DateTime>{};
    var unchanged = 0;
    var failed = 0;
    var next = 0;
    Future<void> worker() async {
      while (next < rows.length) {
        final photo = rows[next++];
        final data = XmpData(
          rating: photo.rating,
          color: photo.colorLabel,
          flag: photo.flag,
          keywords: photo.keywords,
        );
        try {
          if (await rewriteJpeg(
            photo.path,
            () => writeEmbeddedXmpToJpeg(photo.path, data),
          )) {
            // ignore: avoid_slow_async_io — one stat per written JPEG.
            mtimes[photo.id] = await File(photo.path).lastModified();
          } else {
            unchanged++;
          }
        } on Object catch (e) {
          appTalker.warning('Embedding XMP failed (${photo.path}): $e');
          failed++;
        }
      }
    }

    const concurrency = 4;
    await Future.wait([
      for (var w = 0; w < concurrency && w < rows.length; w++) worker(),
    ]);
    if (mtimes.isNotEmpty) {
      await _db.transaction(() async {
        for (final entry in mtimes.entries) {
          await (_db.update(_db.photos)..where((t) => t.id.equals(entry.key)))
              .write(PhotosCompanion(mtime: Value(entry.value)));
        }
      });
    }
    return (written: mtimes.length, unchanged: unchanged, failed: failed);
  }

  /// Seeds the read model from any pre-existing external marks on import —
  /// Capture One / Lightroom are the durable truth, so they override the
  /// freshly-scanned defaults. Marks come from a `.xmp` sidecar (RAW) or from
  /// XMP embedded in the image file (exported JPEG/HEIC/TIFF).
  Future<void> applySidecarsForImport(int importId) =>
      _queued(() => _applyMarks(importId));

  /// Like [applySidecarsForImport] but limited to [paths] — folder refresh uses
  /// it so freshly-appeared files get their marks without re-adopting (and thus
  /// clobbering) local edits on photos that were already in the grid.
  Future<void> applyMarksForPaths(int importId, Set<String> paths) =>
      _queued(() => _applyMarks(importId, onlyPaths: paths));

  Future<void> _applyMarks(int importId, {Set<String>? onlyPaths}) async {
    if (onlyPaths != null && onlyPaths.isEmpty) return;
    final rows = await _db.photosForImport(importId);
    final targets = [
      for (final photo in rows)
        if (onlyPaths == null || onlyPaths.contains(photo.path)) photo,
    ];
    if (targets.isEmpty) return;

    // Read every photo's marks + sidecar mtime on a background isolate in one
    // pass — the file I/O and XMP parsing must never block the grid (§2).
    final paths = [for (final photo in targets) photo.path];
    // `compute` sends only [paths] to the isolate — a closure over `readMarks`
    // here would capture `this` (and the unsendable drift `db`) with it.
    final reads = await compute(readMarksForPathsIn, (
      paths: paths,
      darktable: _darktable,
    ));

    // Apply them in a SINGLE batch so the drift stream re-emits once, not once
    // per photo. A per-row write made ratings/flags trickle in after the
    // thumbnails and forced every visible cell (and the burst grouping) to
    // rebuild N times as the marks landed.
    void apply(Batch b) {
      for (var i = 0; i < targets.length; i++) {
        final (xmp, mtime) = reads[i];
        if (xmp == null) continue;
        // Our own write, e.g. of a mark made during the import. It can say less
        // than the row: a darktable sidecar has no stars for a rejected photo.
        if (mtime != null && mtime == targets[i].xmpMtime) continue;
        b.update(
          _db.photos,
          _cropFrom(xmp),
          where: (t) => t.id.equals(targets[i].id),
        );
        final turns = _turnsFromSidecar(targets[i].orientation, xmp);
        b.update(
          _db.photos,
          PhotosCompanion(
            rating: Value(xmp.rating),
            colorLabel: Value(xmp.color),
            flag: Value(xmp.flag),
            keywords: Value(xmp.keywords),
            keywordsEdited: const Value(false),
            iptc: Value(_adoptedIptc(targets[i], xmp)),
            hasXmp: const Value(true),
            xmpMtime: Value(mtime),
            // DB now matches the sidecar → no pending local change.
            marksMtime: const Value(null),
            xmpConflict: const Value(false),
            // Adopt a manual bracket-stack decision the sidecar carries.
            stackId: Value(xmp.stackId),
            // Adopt an external rotation (see [_turnsFromSidecar]).
            userRotation: turns == null ? const Value.absent() : Value(turns),
          ),
          // The grid is live during an import: a photo marked since the read
          // keeps those marks.
          where: (t) => _untouched(t, targets[i]) & t.marksMtime.isNull(),
        );
      }
    }

    await _db.transaction(() async {
      await _db.batch(apply);
      await _db.markKeywordsRead([
        for (final (i, photo) in targets.indexed)
          if (reads[i].$1 == null) photo.id,
      ]);
    });
  }

  /// Matches [photo]'s row while it was neither marked nor written since
  /// [photo] was read.
  static Expression<bool> _untouched($PhotosTable t, Photo photo) =>
      t.id.equals(photo.id) &
      t.marksMtime.equalsNullable(photo.marksMtime) &
      t.xmpMtime.equalsNullable(photo.xmpMtime);

  /// The `userRotation` to adopt from a sidecar's `tiff:Orientation`, or null
  /// to leave the stored value untouched: an absent orientation makes no
  /// statement (both "never rotated" and "rotated back to normal" stay
  /// silent), and a mirror-mismatched value can't be expressed as quarter
  /// turns on top of the file's baked orientation.
  static int? _turnsFromSidecar(int baseOrientation, XmpData xmp) {
    final target = xmp.orientation;
    if (target == null) return null;
    return quarterTurnsBetween(baseOrientation, target);
  }

  /// [xmp]'s IPTC to adopt, with a Date Created that merely echoes the
  /// capture time cleared back to "unset". The encoder writes the capture
  /// time as `photoshop:DateCreated` fallback for C1/LR; adopting that echo
  /// as an explicit value would flip the field's "empty = follows capture
  /// time" semantics on the first round-trip. Compared at whole seconds
  /// (drift persists seconds; the XMP value has second precision).
  static IptcCore _adoptedIptc(Photo photo, XmpData xmp) {
    final dateCreated = xmp.iptc.dateCreatedParsed;
    final captured = photo.capturedAt;
    if (dateCreated == null || captured == null) return xmp.iptc;
    final echoesCapture =
        dateCreated.millisecondsSinceEpoch ~/ 1000 ==
        captured.millisecondsSinceEpoch ~/ 1000;
    return echoesCapture
        ? xmp.iptc.withOverrides({IptcField.dateCreated: ''})
        : xmp.iptc;
  }

  /// Re-reads sidecars from disk for [importId] and reconciles them with the DB
  /// (call to pick up edits made in another app). External edits are adopted;
  /// a photo changed on both sides keeps both changes. Only if they hit the
  /// same field, the newer mtime wins and the photo is flagged as a conflict.
  /// Returns counts for the UI to surface.
  Future<SyncResult> syncSidecarsFromDisk(int importId) =>
      _queued(() => _syncSidecarsFromDisk(importId));

  Future<SyncResult> _syncSidecarsFromDisk(int importId) async {
    final rows = await withKeywordLevels(
      await _db.photosForImport(importId),
    );
    if (rows.isEmpty) return const SyncResult();

    // Scan every sidecar's mtime + (when changed) parse its marks on a
    // background isolate in one pass — the file I/O and XMP parsing must never
    // block the grid (§2). Passing each photo's known xmpMtime lets the isolate
    // skip re-parsing sidecars that haven't moved since our own write.
    final queries = [for (final photo in rows) (photo.path, photo.xmpMtime)];
    // `compute` sends only [queries] to the isolate — a closure here would
    // capture `this` (and the unsendable drift `db`) with it.
    final states = await compute(readSidecarSyncStatesIn, (
      queries: queries,
      darktable: _darktable,
    ));

    var updated = 0;
    var conflicts = 0;
    for (var i = 0; i < rows.length; i++) {
      final photo = rows[i];
      final (fileMtime, xmp) = states[i];
      if (fileMtime == null) continue; // no sidecar on disk
      // Our own last write left xmpMtime == the file's mtime; unchanged means
      // nothing happened outside Cullimingo.
      if (photo.xmpMtime != null && fileMtime == photo.xmpMtime) continue;

      if (xmp == null) continue; // changed since our write but unparseable

      // marksMtime is set on every local edit and cleared whenever the DB and
      // sidecar are brought into agreement (write-through / adopt), so a
      // non-null value means a local change the sidecar hasn't seen.
      final localChanged = photo.marksMtime != null;

      if (!localChanged) {
        // Only the sidecar moved → adopt it (last-writer-wins, trivially).
        // [_adoptSidecar] re-checks the row *inside* the UPDATE: this loop
        // runs from a snapshot while the grid is already live (background
        // resync on folder open), so the user may have marked this photo
        // since — blindly adopting would silently erase that fresh mark.
        // A skipped row is left dirty and surfaces as a conflict next sync.
        final adopted = await _adoptSidecar(
          photo,
          xmp,
          mtime: fileMtime,
        );
        if (adopted) updated++;
        continue;
      }

      // Both sides changed, but not the same field: the write keeps both.
      final base = photo.marksBase;
      if (base != null &&
          !marksCollide(
            photo,
            xmp,
            base: base,
            fileIptc: _adoptedIptc(photo, xmp),
            darktable: _darktable,
          )) {
        if (await _pushBack(photo.id)) updated++;
        continue;
      }

      // Both sides changed since the last sync → conflict; newer mtime wins.
      conflicts++;
      if (fileMtime.isAfter(photo.marksMtime!)) {
        final adopted = await _adoptSidecar(
          photo,
          xmp,
          mtime: fileMtime,
          conflict: true,
        );
        if (adopted) updated++;
      } else {
        // Local marks are newer: keep them, push back to the sidecar, but flag
        // that an external change was overruled.
        await _pushBack(photo.id);
        await (_db.update(
          _db.photos,
        )..where((t) => t.id.equals(photo.id))).write(
          const PhotosCompanion(xmpConflict: Value(true)),
        );
      }
    }
    return SyncResult(updated: updated, conflicts: conflicts);
  }

  /// Writes one photo's pending marks from within a sync. Returns whether that
  /// worked.
  Future<bool> _pushBack(int photoId) async {
    onSync?.call(1);
    try {
      final failed = await _writeSidecarsNow([photoId]);
      if (failed > 0) onWriteError?.call(failed);
      return failed == 0;
    } finally {
      onSync?.call(-1);
    }
  }

  /// Adopts [xmp] into [photo]'s row, unless the row was marked or written
  /// while the sync was running from its snapshot ([_untouched]). Returns
  /// whether the row was written.
  Future<bool> _adoptSidecar(
    Photo photo,
    XmpData xmp, {
    DateTime? mtime,
    bool conflict = false,
  }) async {
    final turns = _turnsFromSidecar(photo.orientation, xmp);
    final rows =
        await (_db.update(
          _db.photos,
        )..where((t) => _untouched(t, photo))).write(
          PhotosCompanion(
            rating: Value(xmp.rating),
            colorLabel: Value(xmp.color),
            flag: Value(xmp.flag),
            keywords: Value(xmp.keywords),
            keywordsEdited: const Value(false),
            iptc: Value(_adoptedIptc(photo, xmp)),
            hasXmp: const Value(true),
            xmpMtime: Value(mtime ?? await _sidecarMtime(photo.path)),
            // DB now matches the sidecar → no pending local change.
            marksMtime: const Value(null),
            xmpConflict: Value(conflict),
            hasCrop: Value(xmp.crop != null),
            cropLeft: Value(xmp.crop?.left),
            cropTop: Value(xmp.crop?.top),
            cropRight: Value(xmp.crop?.right),
            cropBottom: Value(xmp.crop?.bottom),
            cropAngle: Value(xmp.crop?.angle),
            stackId: Value(xmp.stackId),
            // Adopt an external rotation (see [_turnsFromSidecar]).
            userRotation: turns == null ? const Value.absent() : Value(turns),
          ),
        );
    return rows > 0;
  }

  // Whole-second-truncated sidecar mtime (see [readSidecarMtime]); shared with
  // the import mark-read pass so both compare equal against the stored value.
  Future<DateTime?> _sidecarMtime(String photoPath) =>
      readSidecarMtime(photoPath);
}
