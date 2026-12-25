import 'package:cullimingo/core/db/database.dart';
import 'package:cullimingo/core/files/move_to_trash.dart';
import 'package:cullimingo/core/files/sidecar_path.dart';
import 'package:cullimingo/core/files/trash_fallback.dart';

/// The trash step, injectable so tests run without touching the OS trash.
typedef Trasher =
    Future<TrashResult> Function(
      List<String> paths, {
      void Function(int processed, int total)? onProgress,
    });

/// Outcome of a delete-rejects run.
class RejectDeleteResult {
  /// Creates a result.
  const RejectDeleteResult({
    required this.deleted,
    required this.failedPaths,
    this.error,
    this.trash,
  });

  /// Photos whose file went to the trash — their rows are gone from the read
  /// model.
  final int deleted;

  /// Photo files the OS refused to trash; their rows (and marks) are kept.
  final List<String> failedPaths;

  /// A run-level trash problem (tool missing, unsupported platform), or null.
  final String? error;

  /// The underlying trash run, for a localized [error].
  final TrashResult? trash;
}

/// Moves every photo in [rejects] to the OS trash together with its `.xmp`
/// sidecar, then removes the successfully-trashed photos' rows from
/// [importId]'s read model. A photo whose file could not be trashed keeps its
/// row and marks, so nothing silently disappears from the grid while still on
/// disk. Never a hard delete — everything lands in the trash, restorable.
Future<RejectDeleteResult> deleteRejectedPhotos({
  required AppDatabase db,
  required int importId,
  required List<Photo> rejects,
  Trasher trash = moveToTrash,
  void Function(int processed, int total)? onProgress,
}) async {
  if (rejects.isEmpty) {
    return const RejectDeleteResult(deleted: 0, failedPaths: []);
  }
  // Each reject's own sidecars, resolved per photo so trashing the JPEG of a
  // RAW+JPEG pair takes `DSC1.JPG.xmp`, never the RAW's `DSC1.xmp` — and a
  // RAW takes both its stem and darktable's `DSC1.ARW.xmp` (#35). A missing
  // sidecar is skipped by the trasher.
  final resolver = SidecarResolver();
  final sidecars = <String, List<String>>{
    for (final photo in rejects) photo.path: await resolver.owned(photo.path),
  };
  // Photos first, then only the sidecars of photos that actually went: a
  // photo the OS refused (locked, on a share without trash) keeps its marks
  // beside it instead of losing its sidecar to the trash.
  final total = rejects.length * 2;
  final result = await trash(
    [for (final photo in rejects) photo.path],
    onProgress: onProgress == null
        ? null
        : (done, _) => onProgress(done, total),
  );
  final refused = result.failed.toSet();
  await trash(
    [
      for (final photo in rejects)
        if (!refused.contains(photo.path)) ...sidecars[photo.path]!,
    ],
    onProgress: onProgress == null
        ? null
        : (done, _) =>
              onProgress((rejects.length + done).clamp(0, total), total),
  );
  onProgress?.call(total, total);

  final failed = result.failed.toSet();
  final deletable = <String>[];
  final kept = <String>[];
  for (final photo in rejects) {
    (failed.contains(photo.path) ? kept : deletable).add(photo.path);
  }
  await db.deletePhotosByPaths(deletable);

  return RejectDeleteResult(
    deleted: deletable.length,
    failedPaths: kept,
    error: result.error,
    trash: result,
  );
}

/// What to do with photos the OS refused to trash (GitHub #14), chosen by the
/// user in the "Trash not available" dialog.
enum TrashFallback {
  /// Move them into a [kRejectedFolderName] folder beside them — restorable.
  rejectedFolder,

  /// Delete them for good, after a second confirmation.
  deletePermanently,
}

/// Applies [fallback] to the photos at [paths] (the trash refusals of a
/// [deleteRejectedPhotos] run) together with their sidecars, then removes the
/// handled photos' rows from [importId]'s read model. A photo that couldn't be
/// handled keeps its row and marks, as with a refusal.
Future<RejectDeleteResult> applyTrashFallback({
  required AppDatabase db,
  required int importId,
  required List<String> paths,
  required TrashFallback fallback,
}) async {
  if (paths.isEmpty) {
    return const RejectDeleteResult(deleted: 0, failedPaths: []);
  }
  final resolver = SidecarResolver();
  final items = <PhotoFiles>[
    for (final path in paths)
      (photo: path, sidecar: await resolver.resolve(path)),
  ];
  final failed = switch (fallback) {
    TrashFallback.rejectedFolder => await moveIntoRejectedFolder(items),
    TrashFallback.deletePermanently => await deletePermanently(items),
  };
  final kept = failed.toSet();
  final handled = [
    for (final path in paths)
      if (!kept.contains(path)) path,
  ];
  await db.deletePhotosByPaths(handled);
  return RejectDeleteResult(deleted: handled.length, failedPaths: failed);
}
