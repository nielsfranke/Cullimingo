import 'dart:io';

import 'package:cullimingo/core/files/supported_files.dart';
import 'package:cullimingo/features/metadata/data/embedded_xmp.dart';
import 'package:cullimingo/features/metadata/data/iptc_iim_reader.dart';
import 'package:cullimingo/features/metadata/data/xmp_sidecar.dart';
import 'package:cullimingo/features/metadata/domain/keyword_text.dart';
import 'package:cullimingo/features/metadata/domain/xmp_data.dart';
import 'package:flutter/foundation.dart' show setEquals;

/// Reads a photo's external marks the way Capture One / Lightroom store them,
/// in priority order:
///   1. a `.xmp` sidecar (the RAW convention, our own write target);
///   2. the modern XMP packet embedded in the image (how C1/LR write exported
///      JPEG/HEIC/TIFF);
///   3. the legacy IPTC IIM (APP13 `8BIM`/`0x0404`) block — what Photo
///      Mechanic, cameras and older wire systems write, often without XMP.
///
/// XMP is authoritative: when both XMP and IIM are present (common in Photo
/// Mechanic exports, which write both), the IIM block is ignored entirely.
/// Returns `null` when none is present. Call off the UI isolate — the embedded
/// paths read file bytes.
Future<XmpData?> readMarks(
  String photoPath, {
  SidecarResolver? resolver,
}) async {
  final sidecar = await readSidecar(photoPath, resolver: resolver);
  if (sidecar != null) return sidecar;
  if (!carriesEmbeddedXmp(photoPath)) return null;
  final embeddedXmp = await readEmbeddedXmp(photoPath);
  if (embeddedXmp != null) return embeddedXmp;
  return readEmbeddedIim(photoPath);
}

/// A photo's external marks together with its sidecar mtime — read in one pass
/// so the import metadata pass can batch both into a single DB write.
typedef MarksRead = (XmpData? xmp, DateTime? sidecarMtime);

/// Reads marks + sidecar mtime for every path in [paths] — a background-isolate
/// entry point (run via `Isolate.run`) so the file I/O and XMP parsing never
/// touch the UI isolate (`BUILD_PLAN.md` §2). Reads run with bounded
/// concurrency so a big import's I/O overlaps instead of going file-by-file.
///
/// [darktable] prefers darktable's per-file sidecars (GitHub #35).
Future<List<MarksRead>> readMarksForPaths(
  List<String> paths, {
  bool darktable = false,
}) async {
  final results = List<MarksRead>.filled(paths.length, (null, null));
  final resolver = SidecarResolver(darktable: darktable);
  const concurrency = 16;
  for (var start = 0; start < paths.length; start += concurrency) {
    final end = (start + concurrency).clamp(0, paths.length);
    await Future.wait([
      for (var i = start; i < end; i++)
        Future(() async {
          final xmp = await readMarks(paths[i], resolver: resolver);
          if (xmp == null) return;
          results[i] = (
            xmp,
            await readSidecarMtime(paths[i], resolver: resolver),
          );
        }),
    ]);
  }
  return results;
}

/// One photo to scan during a disk sync: its sidecar `path` and the sidecar
/// mtime we last recorded (`knownMtime`, whole seconds), so the isolate can
/// skip re-parsing sidecars that haven't moved since our own write.
typedef SidecarSyncQuery = (String path, DateTime? knownMtime);

/// Per-photo result of a disk sync scan: the sidecar's current mtime and, when
/// it changed since the query's `knownMtime`, the freshly parsed marks.
/// `xmp` is null when the sidecar is missing, unchanged, or unparseable — the
/// caller treats all three as "nothing to adopt".
typedef SidecarSyncState = (DateTime? fileMtime, XmpData? xmp);

/// Reads current sidecar mtime + (when changed) parsed marks for every query in
/// [queries] — a background-isolate entry point (run via `compute`) so the file
/// I/O and XMP parsing never touch the UI isolate (`BUILD_PLAN.md` §2). Bounded
/// concurrency mirrors [readMarksForPaths].
/// [darktable] as for [readMarksForPaths].
Future<List<SidecarSyncState>> readSidecarSyncStates(
  List<SidecarSyncQuery> queries, {
  bool darktable = false,
}) async {
  final results = List<SidecarSyncState>.filled(queries.length, (null, null));
  final resolver = SidecarResolver(darktable: darktable);
  const concurrency = 16;
  for (var start = 0; start < queries.length; start += concurrency) {
    final end = (start + concurrency).clamp(0, queries.length);
    await Future.wait([
      for (var i = start; i < end; i++)
        Future(() async {
          final (path, knownMtime) = queries[i];
          final fileMtime = await readSidecarMtime(path, resolver: resolver);
          if (fileMtime == null) return; // no sidecar on disk
          // Unchanged since our own last write → nothing to parse or adopt.
          if (knownMtime != null && fileMtime == knownMtime) {
            results[i] = (fileMtime, null);
            return;
          }
          results[i] = (fileMtime, await readSidecar(path, resolver: resolver));
        }),
    ]);
  }
  return results;
}

/// [readMarksForPaths] with its darktable mode, as one `compute` message.
Future<List<MarksRead>> readMarksForPathsIn(
  ({List<String> paths, bool darktable}) request,
) => readMarksForPaths(request.paths, darktable: request.darktable);

/// [readSidecarSyncStates] with its darktable mode, as one `compute` message.
Future<List<SidecarSyncState>> readSidecarSyncStatesIn(
  ({List<SidecarSyncQuery> queries, bool darktable}) request,
) => readSidecarSyncStates(request.queries, darktable: request.darktable);

/// A photo's keywords on disk: now, and as versions before 1.31 read them.
/// `embedded` holds those inside a JPEG, if they were asked for: a sidecar
/// beside it can say something else. `marks` is everything that was read.
typedef KeywordsRead = ({
  List<String> keywords,
  List<String> flat,
  List<String> embedded,
  XmpData? marks,
});

/// Reads the keywords of every path again, for rows from before keyword levels
/// (GitHub #46). Null for a photo that isn't there, e.g. on an unplugged drive.
/// A `compute` entry point like [readMarksForPathsIn].
Future<List<KeywordsRead?>> readKeywordsForPathsIn(
  ({List<String> paths, bool darktable, bool embedded}) request,
) async {
  final paths = request.paths;
  final results = List<KeywordsRead?>.filled(paths.length, null);
  final resolver = SidecarResolver(darktable: request.darktable);
  const concurrency = 16;
  for (var start = 0; start < paths.length; start += concurrency) {
    final end = (start + concurrency).clamp(0, paths.length);
    await Future.wait([
      for (var i = start; i < end; i++)
        Future(() async {
          results[i] = await _readKeywords(
            paths[i],
            resolver,
            withEmbedded: request.embedded,
          );
        }),
    ]);
  }
  return results;
}

Future<KeywordsRead?> _readKeywords(
  String path,
  SidecarResolver resolver, {
  required bool withEmbedded,
}) async {
  // ignore: avoid_slow_async_io — off the UI isolate, one stat per photo.
  if (!await File(path).exists()) return null;
  final marks = await readMarks(path, resolver: resolver);
  final keywords = marks?.keywords ?? const [];
  final flat = marks?.flatKeywords ?? const [];
  final embedded = withEmbedded && isJpegPath(path)
      ? (await readEmbeddedXmp(path))?.keywords ?? const <String>[]
      : const <String>[];
  // Older versions gave a JPEG with levels a sidecar that has only the words,
  // never the field with levels.
  if (keywords.isNotEmpty &&
      !(marks?.listsKeywordLevels ?? false) &&
      !keywords.any(hasKeywordLevels) &&
      carriesEmbeddedXmp(path)) {
    final image = await readEmbeddedXmp(path);
    if (image != null &&
        image.keywords.any(hasKeywordLevels) &&
        setEquals(image.flatKeywords.toSet(), flat.toSet())) {
      return (
        keywords: image.keywords,
        flat: flat,
        embedded: embedded,
        marks: marks,
      );
    }
  }
  return (
    keywords: keywords,
    flat: flat,
    embedded: embedded,
    marks: marks,
  );
}

/// When the file that holds a photo's marks last changed: its `sidecar`, or
/// without one the `image` itself if that can carry marks. Exact times, unlike
/// [readSidecarMtime].
typedef MarksStamp = ({DateTime? sidecar, DateTime? image});

/// Reads the [MarksStamp] of the photo at [path]. Only stats files, so it may
/// run on the UI isolate.
Future<MarksStamp> readMarksStamp(
  String path, {
  required SidecarResolver resolver,
}) async {
  Future<DateTime?> modified(String file) async {
    // ignore: avoid_slow_async_io — a stat or two per write.
    final stat = await File(file).stat();
    return stat.type == FileSystemEntityType.notFound ? null : stat.modified;
  }

  final sidecar = await modified(await resolver.resolve(path));
  return (
    sidecar: sidecar,
    // No sidecar yet: Lightroom writes into the JPEG itself.
    image: sidecar == null && carriesEmbeddedXmp(path)
        ? await modified(path)
        : null,
  );
}

/// Whether another app changed the marks since: [stamp] is no longer what we
/// know from the last read or write ([sidecar] and [image], whole seconds).
bool changedOutside(
  MarksStamp stamp, {
  required DateTime? sidecar,
  required DateTime image,
}) {
  int seconds(DateTime time) => time.millisecondsSinceEpoch ~/ 1000;
  if (stamp.sidecar case final now?) {
    return sidecar == null || seconds(now) != seconds(sidecar);
  }
  final now = stamp.image;
  return sidecar == null && now != null && seconds(now) != seconds(image);
}

/// What the files of every path say now, for photos [changedOutside]. A
/// damaged sidecar says nothing: the marks inside the JPEG beside it can be
/// much older. A `compute` entry point like [readMarksForPathsIn].
Future<List<XmpData?>> readOutsideMarksIn(
  ({List<String> paths, bool darktable}) request,
) async {
  final paths = request.paths;
  final results = List<XmpData?>.filled(paths.length, null);
  final resolver = SidecarResolver(darktable: request.darktable);
  const concurrency = 16;
  for (var start = 0; start < paths.length; start += concurrency) {
    final end = (start + concurrency).clamp(0, paths.length);
    await Future.wait([
      for (var i = start; i < end; i++)
        Future(() async {
          final path = paths[i];
          final sidecar = await readSidecarMtime(path, resolver: resolver);
          results[i] = sidecar == null
              ? await readMarks(path, resolver: resolver)
              : await readSidecar(path, resolver: resolver);
        }),
    ]);
  }
  return results;
}
