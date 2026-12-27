import 'dart:async';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';

import 'package:cullimingo/core/files/exif_reader.dart';
import 'package:cullimingo/core/files/sidecar_path.dart';
import 'package:cullimingo/core/files/supported_files.dart';
import 'package:cullimingo/core/files/trash_fallback.dart';
import 'package:cullimingo/core/logging/app_logger.dart';
import 'package:cullimingo/core/raw/libraw_metadata.dart';
import 'package:cullimingo/core/raw/libraw_preview_extractor.dart';
import 'package:cullimingo/core/raw/preview_extractor.dart';
import 'package:cullimingo/core/text/latin_text.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_libraw/flutter_libraw.dart';
import 'package:path/path.dart' as p;

/// How long a single filesystem step (advancing a directory listing, or one
/// file's `stat`/EXIF read) may stall before it's treated as a failing device
/// and skipped, so one bad file/sector on a flaky SD card can't hang the whole
/// scan forever. Generous: a healthy read returns in micro/milliseconds, so
/// this only ever fires on genuinely stuck hardware.
const _scanStallTimeout = Duration(seconds: 8);

/// One file found by the fast scan pass: just path + stat, no EXIF yet.
class ScannedFile {
  /// Creates a scanned-file record.
  const ScannedFile({
    required this.path,
    required this.mtime,
    required this.isRaw,
    this.sizeBytes = 0,
    this.companions = const [],
  });

  /// Absolute file path.
  final String path;

  /// File modification time.
  final DateTime mtime;

  /// File size in bytes (from the scan's stat — free).
  final int sizeBytes;

  /// Whether this is a RAW file (embedded-preview path).
  final bool isRaw;

  /// Sibling companion/sidecar files sharing this file's basename (`.xmp`,
  /// `.thm`, …), derived from the walk for free — the ingest copies these
  /// alongside, and the library uses `.xmp` to seed marks.
  final List<String> companions;

  /// Whether a sibling `.xmp` sidecar exists (lets the import skip the sidecar
  /// pass entirely when there are none).
  bool get hasSidecar =>
      companions.any((c) => p.extension(c).toLowerCase() == '.xmp');
}

/// EXIF read for one file, produced by the slower backfill pass.
class ScannedExif {
  /// Creates an EXIF record keyed by [path].
  const ScannedExif({
    required this.path,
    this.capturedAt,
    this.camera,
    this.cameraSerial,
    this.shutterCount,
    this.width,
    this.height,
    this.latitude,
    this.longitude,
    this.orientation,
    this.exposureBias,
    this.exposureTime,
  });

  /// The file this EXIF belongs to.
  final String path;

  /// EXIF capture time, when available.
  final DateTime? capturedAt;

  /// Camera make/model, when available.
  final String? camera;

  /// Camera body serial number, when available.
  final String? cameraSerial;

  /// Total shutter count recorded by the camera, when available.
  final int? shutterCount;

  /// Full-image pixel width, when available.
  final int? width;

  /// Full-image pixel height, when available.
  final int? height;

  /// GPS latitude in decimal degrees, when available.
  final double? latitude;

  /// GPS longitude in decimal degrees, when available.
  final double? longitude;

  /// EXIF orientation (1–8), when available.
  final int? orientation;

  /// Exposure compensation in EV, when available.
  final double? exposureBias;

  /// Shutter speed in seconds, when available.
  final double? exposureTime;
}

/// A scan problem the app itself detected, as opposed to an OS error.
enum ScanProblemKind {
  /// The device stopped answering.
  stalled,

  /// The folder holds no files at all; its drive may be disconnected.
  empty,
}

/// Something a scan could not read: an unreadable folder or file, or a
/// listing that stalled — with the OS [reason].
class ScanProblem {
  /// Creates a scan problem for [path].
  const ScanProblem(this.path, this.reason, {this.kind});

  /// The folder or file that couldn't be read (the root, for a stalled
  /// listing).
  final String path;

  /// Why, as the OS reported it (e.g. "Permission denied").
  final String reason;

  /// Set when the app detected the problem itself; null for an OS [reason].
  final ScanProblemKind? kind;

  @override
  String toString() => '$path: $reason';
}

/// A folder scan: the matching [files] plus whatever [unreadable] kept out of
/// them. A scan with problems is an *incomplete listing* — files may exist
/// that it never saw — so it must never read as "the folder holds only these"
/// (an import summary saying all OK, a refresh removing rows).
class FolderScan {
  /// Creates a scan result.
  const FolderScan(this.files, {this.unreadable = const []});

  /// Matching files found, sorted by path.
  final List<ScannedFile> files;

  /// Folders/files the scan couldn't read, in the order met.
  final List<ScanProblem> unreadable;

  /// Whether every entry under the root was read.
  bool get complete => unreadable.isEmpty;
}

/// Fast pass: list [root] and `stat` each matching file — no EXIF decode, so it
/// returns quickly and the grid can populate near-instantly. Runs on a one-off
/// background isolate (§0.6, Phase 2 incremental scan).
///
/// [recursive] walks sub-folders (default on). [includeVideos] also matches
/// video files (for ingest; the cull grid keeps it off so it stays photo-only).
/// Returns only the files; use [scanFolder] where an incomplete listing
/// matters.
Future<List<ScannedFile>> scanFolderFast(
  String root, {
  bool recursive = true,
  bool includeVideos = false,
}) async => (await scanFolder(
  root,
  recursive: recursive,
  includeVideos: includeVideos,
)).files;

/// Signature of [scanFolder], injectable so tests can fake a partial scan.
typedef FolderScanner =
    Future<FolderScan> Function(
      String root, {
      bool recursive,
      bool includeVideos,
    });

/// [scanFolderFast], also reporting what it couldn't read
/// ([FolderScan.unreadable]).
Future<FolderScan> scanFolder(
  String root, {
  bool recursive = true,
  bool includeVideos = false,
}) {
  return Isolate.run(
    () => walkFolder(root, recursive: recursive, includeVideos: includeVideos),
  );
}

/// The orphan check needs the same listing rules as import, but no photo
/// stats, metadata reads, or dependency on which photos made it into the grid.
Future<(List<FileSystemEntity>, List<ScanProblem>)> _listFolder(
  String root, {
  required bool recursive,
  Stream<FileSystemEntity> Function(Directory dir)? lister,
}) async {
  final dir = Directory(root);
  final unreadable = <ScanProblem>[];

  // Listed asynchronously (not `listSync`) so a stalled step (a failing SD
  // card/reader can block the underlying syscall for a long time) only stalls
  // this await, not the whole isolate — letting the timeout below actually
  // fire and hand back whatever was found before the device seized up.
  //
  // `handleError` skips individual unreadable entries instead of aborting the
  // whole walk: a recursive `list` THROWS a FileSystemException (e.g. a
  // macOS-protected `.Trashes` on a camera card → "Operation not permitted")
  // and, unguarded, that error escapes the isolate and the caller — hanging the
  // "Scanning…" spinner forever. Skipping it lets the walk finish over the
  // real media files — but each skip is *recorded*, not just logged: an import
  // summary used to say all OK over a card folder it never read, and the card
  // then got formatted.
  //
  // Hidden entries — any name under [root] starting with "." — are skipped
  // outright, like Lightroom and Photo Mechanic do: the AppleDouble
  // `._DSC1.ARW` a Mac writes beside every file on an exFAT/FAT card or drive
  // isn't a photo, a card's `.Trashes` holds deleted ones, the copy
  // pipeline's part files are hidden, and a macOS-protected `.Trashes` or
  // `.Spotlight-V100` failing to list is no reason to warn that the card
  // couldn't be read. A `_Rejected` folder below [root] is Cullimingo's
  // stand-in for a missing Trash (trash_fallback.dart) — skipped the same way,
  // so its photos don't come back on a refresh; opened as [root] itself, it
  // lists normally.
  bool hidden(String path) => p
      .split(p.relative(path, from: root))
      .any((s) => s.startsWith('.') || s == kRejectedFolderName);
  final entities = <FileSystemEntity>[];
  final listing =
      lister?.call(dir) ?? dir.list(recursive: recursive, followLinks: false);
  try {
    await listing
        .handleError(
          (Object e) {
            final fse = e as FileSystemException;
            // A failure on the root itself is never a hidden child.
            final path = fse.path;
            if (path != null && !p.equals(path, root) && hidden(path)) return;
            appTalker.warning('Scan: skipping unreadable entry: $e');
            unreadable.add(
              ScanProblem(
                fse.path ?? root,
                fse.osError?.message ?? fse.message,
              ),
            );
          },
          test: (e) => e is FileSystemException,
        )
        .timeout(_scanStallTimeout)
        .where((e) => !hidden(e.path))
        .forEach(entities.add);
  } on TimeoutException {
    appTalker.warning(
      'Folder scan of $root stalled (device unresponsive); continuing with '
      '${entities.length} entries found so far',
    );
    unreadable.add(
      ScanProblem(
        root,
        'listing stalled (device unresponsive)',
        kind: ScanProblemKind.stalled,
      ),
    );
  }

  return (entities, unreadable);
}

/// A read-only check for per-file XMP sidecars with no matching photo.
typedef OrphanXmpScan = ({List<String> paths, List<ScanProblem> unreadable});

/// Check the current directory contents on demand, including folders with
/// zero photos. An incomplete listing cannot establish that an owner is gone.
Future<OrphanXmpScan> scanOrphanedXmps(
  String root, {
  required bool recursive,
}) => Isolate.run(() => walkOrphanedXmps(root, recursive: recursive));

/// The walk behind [scanOrphanedXmps]. Tests can inject a partial or stale
/// first listing. Confirmation always uses the current directory contents.
@visibleForTesting
Future<OrphanXmpScan> walkOrphanedXmps(
  String root, {
  required bool recursive,
  Stream<FileSystemEntity> Function(Directory dir)? lister,
}) async {
  final (entries, unreadable) = await _listFolder(
    root,
    recursive: recursive,
    lister: lister,
  );
  if (unreadable.isNotEmpty) return (paths: <String>[], unreadable: unreadable);

  // Keep distinct directories separate even on case-sensitive volumes.
  final folders = <String, List<FileSystemEntity>>{};
  for (final entry in entries) {
    if (entry is Directory) continue;
    (folders[p.dirname(entry.path)] ??= []).add(entry);
  }
  if (folders.isEmpty) {
    // An empty mount point can mean a removable drive was disconnected.
    unreadable.add(
      ScanProblem(
        root,
        'No files to check. Make sure the drive is connected.',
        kind: ScanProblemKind.empty,
      ),
    );
  }

  final paths = <String>[];
  for (final folder in folders.entries) {
    final candidates = _orphansInFolder(folder.value);
    if (candidates.isEmpty) continue;
    // A copy may have completed during the walk. Recheck only folders with
    // hits, once each, including case variants and newly arrived siblings.
    final (current, problems) = await _listFolder(folder.key, recursive: false);
    if (problems.isNotEmpty) return (paths: <String>[], unreadable: problems);
    paths.addAll(_orphansInFolder(current).where(candidates.contains));
  }
  return (paths: paths..sort(), unreadable: unreadable);
}

Set<String> _orphansInFolder(List<FileSystemEntity> entries) {
  // Fold only comparison keys. Keep the real spelling for display and copy.
  String key(String path) => composeLatin(p.basename(path)).toLowerCase();
  final owners = <String>{};
  final sharedStems = <String>{};
  final candidates = <String>{};
  for (final entry in entries) {
    if (entry is Directory) continue;
    final path = entry.path;
    final ext = p.extension(path).toLowerCase();
    if (ext == '.xmp') {
      // Plain name.xmp and name.v2.xmp can be presets or stem sidecars.
      if (entry is File && isSupportedPhoto(p.withoutExtension(path))) {
        candidates.add(path);
      }
      continue;
    }
    // Even links and formats outside the importer can own sidecars.
    owners.add(key(path));
    // a.raw.xmp could be for a.raw.exr. A mask or another companion
    // (a.raw.dtdata, a.raw.dop, ...) doesn't establish a photo is present.
    if (ext != '.dtdata' && !isSidecarPath(path)) {
      sharedStems.add(key(p.withoutExtension(path)));
    }
  }
  candidates.removeWhere((xmp) {
    final direct = key(p.withoutExtension(xmp));
    if (owners.contains(direct) || sharedStems.contains(direct)) return true;
    final version = darktableVersion(xmp);
    return version != null && owners.contains(key(version.photo));
  });
  return candidates;
}

/// The walk behind [scanFolder], on the calling isolate. [lister] stands in
/// for `Directory.list` so tests can inject unreadable entries (tests run as
/// root in Docker, where a `chmod 000` folder is still readable).
@visibleForTesting
Future<FolderScan> walkFolder(
  String root, {
  required bool recursive,
  required bool includeVideos,
  Stream<FileSystemEntity> Function(Directory dir)? lister,
}) async {
  final (entities, unreadable) = await _listFolder(
    root,
    recursive: recursive,
    lister: lister,
  );

  // Index sidecar files by their stem (dir + basename-no-ext) so each media
  // file can claim its companions with a single map lookup — no extra stat.
  final extra = darktableCompanions(
    entities.whereType<File>().map((e) => e.path),
  );
  final sidecarsByStem = <String, List<String>>{};
  for (final e in entities) {
    if (e is File && isSidecarPath(e.path)) {
      sidecarsByStem.putIfAbsent(_stem(e.path), () => []).add(e.path);
    }
  }

  bool matches(String path) =>
      isSupportedPhoto(path) || (includeVideos && isVideoPath(path));

  final out = <ScannedFile>[];
  for (final e in entities) {
    if (e is! File || !matches(e.path)) continue;
    FileStat stat;
    try {
      // Async stat (not statSync) so a stalled read on a failing device only
      // blocks this await, letting the timeout below actually fire.
      // ignore: avoid_slow_async_io
      stat = await e.stat().timeout(_scanStallTimeout);
    } on TimeoutException {
      appTalker.warning(
        'Skipping ${e.path}: stat() stalled (device unresponsive)',
      );
      unreadable.add(
        ScanProblem(
          e.path,
          'stat stalled (device unresponsive)',
          kind: ScanProblemKind.stalled,
        ),
      );
      continue;
    }
    out.add(
      ScannedFile(
        path: e.path,
        mtime: stat.modified,
        sizeBytes: stat.size,
        isRaw: isRawPath(e.path),
        // Same-stem companions (`DSC1.xmp`, `DSC1.thm`) plus a per-file
        // sidecar (`DSC1.JPG.xmp`, whose own stem is the full filename).
        companions: [
          ...?sidecarsByStem[_stem(e.path)],
          ...?sidecarsByStem[e.path.toLowerCase()],
          ...?extra[e.path.toLowerCase()],
        ],
      ),
    );
  }
  out.sort((a, b) => a.path.compareTo(b.path));
  return FolderScan(out, unreadable: unreadable);
}

/// Lower-cased "stem" — directory + basename without extension — used to pair a
/// media file with its same-named sidecars across case-insensitive filesystems.
String _stem(String path) =>
    p.join(p.dirname(path), p.basenameWithoutExtension(path)).toLowerCase();

/// Backfill pass: read EXIF for [paths] on a background isolate. This is the
/// slow part (opening each file), kept off the import critical path. The RAW
/// libraw path (resolved on the caller's isolate, since it needs the packaged
/// bundle layout) lets the pass fall back to LibRaw for container formats whose
/// EXIF the `exif` package can't reach (Fuji `.RAF`).
Future<List<ScannedExif>> scanExif(List<String> paths) {
  final rawLibPath = LibRawPreviewExtractor.resolveLibraryPath();
  return Isolate.run(() => _readExif(paths, rawLibPath));
}

Future<List<ScannedExif>> _readExif(
  List<String> paths,
  String? rawLibPath,
) async {
  // Open libraw once for the whole batch (only if we actually hit a RAW that
  // the exif package couldn't read).
  FlutterLibRawBindings? lr;
  FlutterLibRawBindings? libraw() {
    if (rawLibPath == null) return null;
    try {
      return lr ??= FlutterLibRawBindings(DynamicLibrary.open(rawLibPath));
    } on Object {
      return null;
    }
  }

  final out = <ScannedExif>[];
  for (final path in paths) {
    var exif = await readPhotoExif(File(path)).timeout(
      _scanStallTimeout,
      onTimeout: () {
        appTalker.warning(
          'EXIF read for $path stalled (device unresponsive); skipping',
        );
        return const PhotoExif();
      },
    );

    // Fuji `.RAF` (and similar wrapped containers) hide their EXIF from the
    // pure-Dart reader, so capture time / camera / bias / shutter come back
    // null. Their embedded preview JPEG *does* carry standard EXIF (incl. the
    // exposure bias that back-to-back bracket detection needs), so read that;
    // fall back to LibRaw's header fields if a preview has no EXIF.
    //
    // Gate on capturedAt being null — i.e. the direct read got *nothing*, the
    // signature of an opaque container like RAF. TIFF-based raws (DNG/ARW/CR2/
    // NEF) satisfy the direct read, so they skip this entirely. That matters
    // for safety, not just speed: the LibRaw calls below are blocking FFI with
    // no timeout, and DJI DNGs (which often lack an ExposureBias tag) could
    // otherwise wedge LibRaw and hang the whole scan.
    if (isRawPath(path) && exif.capturedAt == null) {
      final bindings = libraw();
      if (bindings != null) {
        // The embedded JPEG specifically (however small): it's read only for
        // its EXIF, which a demosaic fallback wouldn't have.
        final previewBytes = extractRawPreview(bindings, path)?.bytes;
        final preview = previewBytes == null
            ? const PhotoExif()
            : await readPhotoExifBytes(
                previewBytes,
              ).timeout(_scanStallTimeout, onTimeout: () => const PhotoExif());
        final raw = readRawMetadata(bindings, path);
        exif = PhotoExif(
          capturedAt: exif.capturedAt ?? preview.capturedAt ?? raw.capturedAt,
          camera: exif.camera ?? preview.camera ?? raw.camera,
          cameraSerial: exif.cameraSerial ?? preview.cameraSerial,
          shutterCount: exif.shutterCount ?? preview.shutterCount,
          width: exif.width,
          height: exif.height,
          latitude: exif.latitude,
          longitude: exif.longitude,
          orientation: exif.orientation,
          exposureBias: exif.exposureBias ?? preview.exposureBias,
          exposureTime:
              exif.exposureTime ?? preview.exposureTime ?? raw.exposureTime,
        );
      }
    }

    // Emit a record even when nothing was found, so the caller can write the
    // "scanned, no exposure tag" sentinel and never re-scan the file; skip only
    // videos (they carry no bracket signal and shouldn't get the sentinel).
    if (exif.isEmpty && isVideoPath(path)) continue;
    // (0,0) means "GPS block present but no fix" — treat as no position.
    final hasFix =
        exif.latitude != null &&
        exif.longitude != null &&
        !(exif.latitude == 0 && exif.longitude == 0);
    out.add(
      ScannedExif(
        path: path,
        capturedAt: exif.capturedAt,
        camera: exif.camera,
        cameraSerial: exif.cameraSerial,
        shutterCount: exif.shutterCount,
        width: exif.width,
        height: exif.height,
        latitude: hasFix ? exif.latitude : null,
        longitude: hasFix ? exif.longitude : null,
        orientation: exif.orientation,
        exposureBias: exif.exposureBias,
        exposureTime: exif.exposureTime,
      ),
    );
  }
  return out;
}
