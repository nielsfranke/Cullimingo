import 'dart:io';

import 'package:cullimingo/core/raw/preview_extractor.dart';
import 'package:path/path.dart' as p;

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

/// Where [sidecar] (a companion of [photoPath]) goes when the photo moves to
/// [newPhotoPath]: a per-file sidecar (`DSC1.JPG.xmp`) follows the full new
/// filename, anything else (`DSC1.xmp`, `DSC1.thm`) swaps in its own
/// extension on the new stem. Works on relative paths too.
String followSidecarPath(
  String sidecar,
  String photoPath,
  String newPhotoPath,
) {
  final isFileForm =
      p.basename(sidecar).toLowerCase() ==
      p.basename(fileSidecarPath(photoPath)).toLowerCase();
  return isFileForm
      ? fileSidecarPath(newPhotoPath)
      : p.setExtension(newPhotoPath, p.extension(sidecar));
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
/// show; the next write ([forWrite] true) creates the per-file one.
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
    return forWrite || hasFileSidecar || !hasStemSidecar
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
  _DirIndex(this.names, this.rawStems);

  static Future<_DirIndex> list(String dir) async {
    final names = <String>{};
    final rawStems = <String>{};
    try {
      await for (final e in Directory(dir).list(followLinks: false)) {
        final name = p.basename(e.path).toLowerCase();
        names.add(name);
        if (isRawPath(name)) rawStems.add(p.basenameWithoutExtension(name));
      }
    } on FileSystemException {
      // Unreadable/vanished folder: fall back to the plain stem convention.
    }
    return _DirIndex(names, rawStems);
  }

  final Set<String> names;
  final Set<String> rawStems;
}

/// One-off [SidecarResolver.resolve] for a single photo.
Future<String> resolveSidecarPath(String photoPath, {bool darktable = false}) =>
    SidecarResolver(darktable: darktable).resolve(photoPath);
