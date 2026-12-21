import 'dart:async';
import 'dart:io';

import 'package:cullimingo/core/files/part_cleanup.dart';
import 'package:cullimingo/core/files/rel_path.dart';
import 'package:cullimingo/core/files/sidecar_path.dart';
import 'package:cullimingo/core/files/verified_copy.dart';
import 'package:cullimingo/core/files/watched_copy.dart';
import 'package:path/path.dart' as p;

/// Whether a transfer copies files to the destination or *moves* them — a move
/// deletes each source (and its sidecar) only after the copy has verified, so
/// an interrupted or failed move never loses the original.
enum TransferMode {
  /// Duplicate the files at the destination, leaving the originals.
  copy,

  /// Copy-then-delete: remove each source once its copy is verified.
  move,
}

/// A planned transfer: absolute [source] → [relPath] under the destination
/// root, with an optional [sidecar] (`.xmp`) carried along and renamed to keep
/// the pairing.
class TransferItem {
  /// Creates a transfer item.
  const TransferItem({
    required this.source,
    required this.relPath,
    this.sidecars = const [],
  });

  /// Absolute source path.
  final String source;

  /// Destination path relative to the chosen root (the basename, de-duplicated
  /// within the batch).
  final String relPath;

  /// All matching files, including darktable duplicates and masks.
  final List<({String source, String relPath})> sidecars;

  /// First sidecar, if present.
  ({String source, String relPath})? get sidecar => sidecars.firstOrNull;
}

/// Builds a transfer plan for [sources] (absolute photo paths) into a flat
/// destination: each keeps its basename, within-batch collisions get `_2`,
/// `_3`, … so no file clobbers another (same rule as ingest). When
/// [includeSidecars] is set, an existing `.xmp` sidecar is paired with each
/// photo and renamed to share the (de-duplicated) basename.
Future<List<TransferItem>> buildTransferPlan(
  List<String> sources, {
  bool includeSidecars = true,
}) async {
  final used = <String>{};
  final items = <TransferItem>[];
  final resolver = SidecarResolver();
  for (final source in sources) {
    final files = <String>[];
    if (includeSidecars) {
      final owned = await resolver.owned(source);
      for (final path in owned) {
        // Keep slow volume checks off the UI thread.
        // ignore: avoid_slow_async_io
        if (await File(path).exists()) files.add(path);
      }
      files.addAll(await resolver.companions(source));
    }
    final rel = reservePhotoPath(p.basename(source), used, source, files);
    items.add(
      TransferItem(
        source: source,
        relPath: rel,
        sidecars: [
          for (final path in files)
            (source: path, relPath: followSidecarPath(path, source, rel)),
        ],
      ),
    );
  }
  return items;
}

/// Progress tick during a run: [done] of [total] photos handled, with the
/// [last] copy result (the sidecar copy is not ticked separately).
class TransferProgress {
  /// Creates a progress tick.
  const TransferProgress({
    required this.done,
    required this.total,
    required this.last,
  });

  /// Photos processed so far.
  final int done;

  /// Total photos in the plan.
  final int total;

  /// The most recent photo copy result.
  final CopyResult last;
}

/// Aggregate outcome of a transfer run.
class TransferSummary {
  /// Creates a summary over [results].
  const TransferSummary(this.results);

  /// Per-photo results, in completion order.
  final List<CopyResult> results;

  int _count(CopyOutcome o) => results.where((r) => r.outcome == o).length;

  /// Photos that landed safely at the destination (freshly copied or already
  /// present and identical).
  int get transferred => results.where((r) => r.ok).length;

  /// Destinations that already existed and differed — left untouched, source
  /// kept even on a move.
  int get conflicts => _count(CopyOutcome.conflict);

  /// Photos that failed verification, were missing, or errored.
  int get failed =>
      _count(CopyOutcome.verifyFailed) +
      _count(CopyOutcome.sourceMissing) +
      _count(CopyOutcome.sourceChanged) +
      _count(CopyOutcome.error);

  /// Files held back because they were still being written (not in
  /// [failed]): running again once they have settled copies them.
  int get stillBeingWritten => _count(CopyOutcome.sourceBusy);

  /// Whether every photo landed safely.
  bool get allOk => results.isNotEmpty && results.every((r) => r.ok);
}

/// Signature of the verified-copy step, injectable so tests skip the isolate.
typedef Copier =
    Future<CopyResult> Function({
      required String source,
      required List<String> destinations,
      bool verify,
    });

/// Copies (or moves) [plan] into [destinationRoot] off the UI isolate, emitting
/// a [TransferProgress] as each photo finishes. Up to [concurrency] transfers
/// run at once so disk I/O + verification overlap across files. Cancelling the
/// subscription stops launching new transfers.
///
/// On [TransferMode.move] the source (and its sidecar) is deleted only after
/// the copy verifies — a [CopyOutcome.conflict] or failure keeps the original.
/// A destination that resolves to the source path itself is a no-op skip (never
/// deleting the only copy).
Stream<TransferProgress> runTransfer({
  required List<TransferItem> plan,
  required String destinationRoot,
  required TransferMode mode,
  bool verify = true,
  int concurrency = 4,
  Copier? copier,
  Map<String, String> volumeGuards = const {},
}) {
  final total = plan.length;
  final controller = StreamController<TransferProgress>();
  var next = 0;
  var done = 0;
  var stopped = false;

  // Completes when the listener cancels: copies in flight are given up on
  // (their isolates killed) instead of running on unseen — a move never
  // deletes an original whose copy didn't report back.
  final abandon = Completer<void>();
  Copier watched({required Duration quietPeriod}) =>
      ({required source, required destinations, verify = true}) => watchedCopy(
        source: source,
        destinations: destinations,
        verify: verify,
        quietPeriod: quietPeriod,
        volumeGuards: volumeGuards,
        abandon: abandon.future,
      );
  final copyOne = copier ?? watched(quietPeriod: kSourceQuietPeriod);
  // No hold-back for the sidecar: Cullimingo writes it itself on every mark,
  // so a fresh one means a rating saved a moment ago, not a file still being
  // written — and holding it back would split a photo from its marks.
  final copySidecar = copier ?? watched(quietPeriod: Duration.zero);

  Future<void> worker() async {
    while (!stopped) {
      final i = next++;
      if (i >= total) return;
      final item = plan[i];
      final dest = joinRelPath(destinationRoot, item.relPath);

      // Guard: transferring a file onto itself would, on a move, delete the one
      // and only copy. Treat it as a clean skip.
      CopyResult result;
      final clash = await conflictingVersion(
        item.source,
        item.relPath,
        item.sidecars,
        [destinationRoot],
      );
      if (clash != null) {
        result = CopyResult(
          source: item.source,
          outcome: CopyOutcome.conflict,
          message: 'A darktable version would attach to $clash.',
        );
      } else if (p.equals(dest, item.source) || _sameFile(dest, item.source)) {
        result = CopyResult(source: item.source, outcome: CopyOutcome.skipped);
      } else {
        result = await copyOne(
          source: item.source,
          destinations: [dest],
          // A move deletes the original next: only a copy that was read back
          // and matched may stand in for it, whatever the caller asked.
          verify: verify || mode == TransferMode.move,
        );
        for (final sidecar in item.sidecars) {
          if (!result.ok || stopped) break;
          final sidecarResult = await copySidecar(
            source: sidecar.source,
            destinations: [joinRelPath(destinationRoot, sidecar.relPath)],
            verify: verify || mode == TransferMode.move,
          );
          if (!sidecarResult.ok) {
            // The photo arrived without its marks. Report it, and on a move
            // keep the original beside its sidecar: moving the photo alone
            // used to leave the marks behind while reporting success.
            result = CopyResult(
              source: item.source,
              outcome: sidecarResult.outcome,
              message:
                  "Photo copied, but its sidecar wasn't: "
                  '${sidecarResult.message ?? sidecarResult.outcome.name}',
            );
          }
        }
        // Delete the source only once its copy is safely at the destination.
        // The !stopped guard matches the sidecar block above: a cancel between
        // the two must not move the photo while stranding its sidecar.
        if (result.ok && mode == TransferMode.move && !stopped) {
          // Keep every source intact until the whole family has verified.
          _deleteQuietly(item.source);
          for (final sc in item.sidecars) {
            _deleteQuietly(sc.source);
          }
        }
      }

      if (stopped) return;
      done++;
      if (!controller.isClosed) {
        controller.add(
          TransferProgress(done: done, total: total, last: result),
        );
      }
    }
  }

  controller
    ..onListen = () async {
      // Part files a crashed or killed earlier run left in these folders.
      // Alongside the copies, not before them: this run's own part files are
      // fresh, so the cleanup never touches them.
      unawaited(
        removeStalePartFiles({
          for (final item in plan) ...[
            p.dirname(joinRelPath(destinationRoot, item.relPath)),
            for (final sc in item.sidecars)
              p.dirname(joinRelPath(destinationRoot, sc.relPath)),
          ],
        }),
      );
      final workerCount = total == 0
          ? 0
          : (concurrency < 1 ? 1 : (concurrency > total ? total : concurrency));
      await Future.wait([for (var w = 0; w < workerCount; w++) worker()]);
      if (!controller.isClosed) await controller.close();
    }
    ..onCancel = () {
      stopped = true;
      if (!abandon.isCompleted) abandon.complete();
    };

  return controller.stream;
}

void _deleteQuietly(String path) {
  try {
    File(path).deleteSync();
  } on Object {
    // Best effort — a left-behind source after a verified copy is harmless.
  }
}

/// Whether [a] and [b] name the same file on disk although their text
/// differs: case on a case-insensitive volume, composed vs decomposed
/// umlauts on macOS, a symlinked folder. Copying a file onto itself and then
/// deleting the source would lose the only copy.
bool _sameFile(String a, String b) {
  try {
    return File(a).existsSync() && FileSystemEntity.identicalSync(a, b);
  } on FileSystemException {
    return false;
  }
}
