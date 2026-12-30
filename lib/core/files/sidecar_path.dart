import 'dart:io';

import 'package:cullimingo/core/files/rel_path.dart';
import 'package:cullimingo/core/raw/preview_extractor.dart';
import 'package:path/path.dart' as p;

/// Groups photo pairs by folder and lower-cased stem for import and rename.
String photoStemKey(String path) =>
    '${p.canonicalize(p.dirname(path))}\u0000'
    '${p.basenameWithoutExtension(path).toLowerCase()}';

/// Shared-stem sidecar for [photoPath]: same folder, basename + `.xmp` — the
/// Lightroom/Bridge/Capture One convention for proprietary RAW
/// (`DSC0001.ARW` → `DSC0001.xmp`).
///
/// Lives in core (not the metadata feature) because copy/move/rename/delete
/// flows across features pair the sidecar with its photo — only the XMP
/// *content* handling belongs to metadata.
String stemSidecarPath(String photoPath) => p.setExtension(photoPath, '.xmp');

/// Per-file sidecar for [photoPath]: the full filename + `.xmp`
/// (`DSC0001.JPG` → `DSC0001.JPG.xmp`, the darktable convention). Used for the
/// non-RAW half of a RAW+JPEG pair, so the JPEG keeps its own marks instead of
/// sharing — and overwriting — the RAW's `DSC0001.xmp`.
String fileSidecarPath(String photoPath) => '$photoPath.xmp';

// A darktable duplicate takes at least two digits, with gaps allowed.
// Preserve the exact suffix when copying, even after 99.
final _numbered = RegExp(r'^(.+)_([0-9]{2,})(\.[^.]+)$');

/// Parses a numbered XMP or mask file. The virtual photo need not exist.
({String photo, String number})? darktableVersion(String sidecar) {
  final ext = p.extension(sidecar).toLowerCase();
  if (ext != '.xmp' && ext != '.dtdata') return null;
  final name = p.basename(sidecar);
  final match = _numbered.firstMatch(p.withoutExtension(name));
  if (match == null || (int.tryParse(match[2]!) ?? 0) == 0) return null;
  // Preserve the caller's exact directory prefix, including an empty one.
  final prefix = sidecar.substring(0, sidecar.length - name.length);
  return (photo: '$prefix${match[1]}${match[3]}', number: match[2]!);
}

/// Groups extra darktable files by photo in one pass over a listing. A real
/// DSC_01.ARW always claims its own DSC_01.ARW.xmp. Keep version files even
/// if the XMP is damaged, so a backup preserves the original bytes.
Map<String, List<String>> darktableCompanions(Iterable<String> paths) {
  final files = <String>{};
  final sidecars = <String>[];
  for (final path in paths) {
    final ext = p.extension(path).toLowerCase();
    if (ext == '.xmp' || ext == '.dtdata') {
      sidecars.add(path);
    } else {
      files.add(path.toLowerCase());
    }
  }
  final result = <String, List<String>>{};
  for (final sidecar in sidecars) {
    final direct = p.withoutExtension(sidecar).toLowerCase();
    String owner;
    if (files.contains(direct)) {
      if (p.extension(sidecar).toLowerCase() != '.dtdata') continue;
      owner = direct;
    } else {
      final version = darktableVersion(sidecar);
      if (version == null) continue;
      owner = version.photo.toLowerCase();
      if (!files.contains(owner)) continue;
    }
    (result[owner] ??= []).add(sidecar);
  }
  return result;
}

/// Where [sidecar] (a companion of [photoPath]) goes when the photo moves to
/// [newPhotoPath]: a per-file sidecar (`DSC1.JPG.xmp`) follows the full new
/// filename, anything else (`DSC1.xmp`, `DSC1.thm`) swaps in its own
/// extension on the new stem. Works on relative paths too.
String followSidecarPath(
  String sidecar,
  String photoPath,
  String newPhotoPath,
) {
  final ext = p.extension(sidecar);
  if (p.basenameWithoutExtension(sidecar).toLowerCase() ==
      p.basename(photoPath).toLowerCase()) {
    return '$newPhotoPath$ext';
  }
  final version = darktableVersion(sidecar);
  if (version != null &&
      version.photo.toLowerCase() == photoPath.toLowerCase()) {
    return '${p.withoutExtension(newPhotoPath)}_${version.number}'
        '${p.extension(newPhotoPath)}$ext';
  }
  return p.setExtension(newPhotoPath, ext);
}

/// Allocates a destination name for a whole photo family, including virtual
/// photo names. Flattening two folders must not turn a duplicate of one photo
/// into the per-file sidecar of another photo in the same batch.
String reservePhotoPath(
  String rel,
  Set<String> used,
  String source,
  List<String> companions,
) {
  final versions = <String>{
    for (final c in companions)
      if (darktableVersion(c) case final v?
          when v.photo.toLowerCase() == source.toLowerCase())
        v.number,
  };
  final base = p.withoutExtension(rel);
  final ext = p.extension(rel);
  for (var n = 1; ; n++) {
    final stem = n == 1 ? base : '${base}_$n';
    final names = [
      '$stem$ext'.toLowerCase(),
      for (final v in versions) '${stem}_$v$ext'.toLowerCase(),
    ];
    if (names.any(used.contains)) continue;
    used.addAll(names);
    return '$stem$ext';
  }
}

/// A numbered photo can claim an existing duplicate's XMP or mask even
/// when it arrives with no sidecars of its own.
bool isVersionName(String photo) =>
    darktableVersion(fileSidecarPath(photo)) != null;

/// Check both directions. A new image must not claim a duplicate on disk,
/// and a new duplicate must not land on a real image. Existing real images
/// still go through the normal copy verification (including resume).
Future<String?> conflictingVersion(
  String source,
  String relPath,
  List<({String source, String relPath})> sidecars,
  List<String> roots,
) async {
  Future<bool> exists(String path) async {
    // Network destinations must not block the foreground isolate.
    // ignore: avoid_slow_async_io
    final type = await FileSystemEntity.type(path, followLinks: false);
    return type != FileSystemEntityType.notFound;
  }

  // Camera names like IMG_0001.CR2 also match the pattern. An orphan
  // IMG_0001.CR2.xmp is only a duplicate if IMG.CR2 owns it.
  final candidate = darktableVersion(fileSidecarPath(relPath));
  if (candidate != null) {
    for (final root in roots) {
      final target = joinRelPath(root, relPath);
      if ((await exists(fileSidecarPath(target)) ||
              await exists('$target.dtdata')) &&
          !await exists(target) &&
          await exists(joinRelPath(root, candidate.photo))) {
        return target;
      }
    }
  }
  for (final sc in sidecars) {
    final version = darktableVersion(sc.source);
    if (version == null ||
        version.photo.toLowerCase() != source.toLowerCase()) {
      continue;
    }
    for (final root in roots) {
      final photo = p.withoutExtension(joinRelPath(root, sc.relPath));
      if (await exists(photo)) return photo;
    }
  }
  return null;
}

/// Which sidecar [photoPath] uses, given what sits next to it on disk:
///
/// * RAW → the shared-stem sidecar (LR/C1 round-trip), unless only its
///   per-file one exists (darktable wrote it, GitHub #35) — then that one.
/// * Non-RAW with a RAW sibling of the same stem → its own per-file sidecar.
/// * Non-RAW alone → the shared-stem sidecar, unless only a per-file one
///   exists (its RAW was deleted after marking) — then that one, so the marks
///   aren't orphaned.
///
/// With [darktable] (Settings → darktable sidecars, #35) every photo uses the
/// per-file sidecar darktable reads (`DSC1.ARW.xmp`). Until that exists, an
/// existing stem sidecar is still read ([forWrite] false) so earlier marks
/// show, unless it belongs to a RAW sibling; the next write ([forWrite] true)
/// creates the per-file one.
String chooseSidecarPath(
  String photoPath, {
  required bool hasRawSibling,
  required bool hasFileSidecar,
  required bool hasStemSidecar,
  bool darktable = false,
  bool forWrite = false,
}) {
  final onlyFile = hasFileSidecar && !hasStemSidecar;
  if (darktable) {
    // Next to a RAW the stem sidecar is the RAW's, never the JPEG's.
    final stemIsOurs = isRawPath(photoPath) || !hasRawSibling;
    return forWrite || hasFileSidecar || !hasStemSidecar || !stemIsOurs
        ? fileSidecarPath(photoPath)
        : stemSidecarPath(photoPath);
  }
  if (isRawPath(photoPath)) {
    return onlyFile ? fileSidecarPath(photoPath) : stemSidecarPath(photoPath);
  }
  if (hasRawSibling || onlyFile) return fileSidecarPath(photoPath);
  return stemSidecarPath(photoPath);
}

/// Resolves sidecar paths against the filesystem ([chooseSidecarPath]),
/// listing each folder at most once — reuse one instance across a batch so a
/// thousand-photo sync costs one listing per folder, not one per photo.
///
/// [darktable] picks darktable's per-file sidecars (#35). Callers run off the
/// UI isolate (the listing is async I/O).
class SidecarResolver {
  /// Creates a resolver; see [chooseSidecarPath] for [darktable].
  SidecarResolver({this.darktable = false});

  /// Whether darktable's per-file sidecars are preferred.
  final bool darktable;

  final _dirs = <String, Future<_DirIndex>>{};

  /// The sidecar path to read [photoPath]'s marks from.
  Future<String> resolve(String photoPath) => _resolve(photoPath, false);

  /// The sidecar path to write [photoPath]'s marks to — differs from
  /// [resolve] only in darktable mode, before the per-file sidecar exists.
  Future<String> resolveForWrite(String photoPath) => _resolve(photoPath, true);

  /// Every sidecar of [photoPath] on disk that belongs to it alone, the
  /// [resolve]d one first: a RAW can carry both the stem and darktable's
  /// per-file sidecar, and deleting or copying the photo must take both.
  /// The resolved path is included even when it doesn't exist (callers skip
  /// missing files), the other only when it does.
  Future<List<String>> owned(String photoPath) async {
    final primary = await resolve(photoPath);
    if (!isRawPath(photoPath)) return [primary];
    final index = await _index(photoPath);
    return [
      primary,
      for (final other in [
        stemSidecarPath(photoPath),
        fileSidecarPath(photoPath),
      ])
        if (other != primary &&
            index.names.contains(p.basename(other).toLowerCase()))
          other,
    ];
  }

  /// Extra files to carry when copying or renaming the entire original.
  Future<List<String>> companions(String photoPath) async {
    final index = await _index(photoPath);
    return index.companions[photoPath.toLowerCase()] ?? const [];
  }

  /// Records that [sidecarPath] now exists, so later lookups in this batch
  /// (the mtime read right after a write) see it.
  Future<void> noteWritten(String sidecarPath) async {
    final dir = p.dirname(sidecarPath);
    final index = await _dirs.putIfAbsent(dir, () => _DirIndex.list(dir));
    index.names.add(p.basename(sidecarPath).toLowerCase());
  }

  Future<_DirIndex> _index(String photoPath) {
    final dir = p.dirname(photoPath);
    return _dirs.putIfAbsent(dir, () => _DirIndex.list(dir));
  }

  Future<String> _resolve(String photoPath, bool forWrite) async {
    final index = await _index(photoPath);
    final stem = p.basenameWithoutExtension(photoPath).toLowerCase();
    final fileSidecar = p.basename(fileSidecarPath(photoPath)).toLowerCase();
    return chooseSidecarPath(
      photoPath,
      hasRawSibling: index.rawStems.contains(stem),
      hasFileSidecar: index.names.contains(fileSidecar),
      hasStemSidecar: index.names.contains('$stem.xmp'),
      darktable: darktable,
      forWrite: forWrite,
    );
  }
}

/// Lower-cased file names and RAW stems of one folder.
class _DirIndex {
  _DirIndex(this.names, this.rawStems, this.companions);

  static Future<_DirIndex> list(String dir) async {
    final names = <String>{};
    final rawStems = <String>{};
    final paths = <String>[];
    try {
      await for (final e in Directory(dir).list(followLinks: false)) {
        if (e is File) paths.add(e.path);
        final name = p.basename(e.path).toLowerCase();
        names.add(name);
        if (isRawPath(name)) rawStems.add(p.basenameWithoutExtension(name));
      }
    } on FileSystemException {
      // Unreadable/vanished folder: fall back to the plain stem convention.
    }
    return _DirIndex(names, rawStems, darktableCompanions(paths));
  }

  final Map<String, List<String>> companions;
  final Set<String> names;
  final Set<String> rawStems;
}

/// One-off [SidecarResolver.resolve] for a single photo.
Future<String> resolveSidecarPath(String photoPath, {bool darktable = false}) =>
    SidecarResolver(darktable: darktable).resolve(photoPath);
