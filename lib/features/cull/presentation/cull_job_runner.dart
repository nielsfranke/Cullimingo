import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:cullimingo/core/db/database.dart';
import 'package:cullimingo/core/files/destination_check.dart';
import 'package:cullimingo/core/files/filename_match.dart';
import 'package:cullimingo/core/files/open_external.dart';
import 'package:cullimingo/core/files/verified_copy.dart';
import 'package:cullimingo/core/raw/preview_extractor.dart';
import 'package:cullimingo/core/secrets/secret_store.dart';
import 'package:cullimingo/core/settings/app_settings.dart';
import 'package:cullimingo/features/cull/data/moved_photos.dart';
import 'package:cullimingo/features/cull/data/phash_compute.dart';
import 'package:cullimingo/features/cull/domain/perceptual_hash.dart';
import 'package:cullimingo/features/cull/domain/similarity_sensitivity.dart';
import 'package:cullimingo/features/cull/presentation/background_jobs.dart';
import 'package:cullimingo/features/cull/presentation/cull_providers.dart';
import 'package:cullimingo/features/cull/presentation/notices_provider.dart';
import 'package:cullimingo/features/cull/presentation/widgets/notice_bar.dart';
import 'package:cullimingo/features/delivery/data/delivery_client.dart';
import 'package:cullimingo/features/delivery/data/delivery_uploader.dart';
import 'package:cullimingo/features/delivery/domain/delivery_server.dart';
import 'package:cullimingo/features/export/data/export_service.dart';
import 'package:cullimingo/features/export/domain/export_plan.dart';
import 'package:cullimingo/features/export/presentation/export_dialog.dart';
import 'package:cullimingo/features/filter/presentation/filter_providers.dart';
import 'package:cullimingo/features/handoff/data/contactsheet_client.dart';
import 'package:cullimingo/features/handoff/data/gallery_job.dart';
import 'package:cullimingo/features/handoff/data/transfer_service.dart';
import 'package:cullimingo/features/handoff/domain/cs_links.dart';
import 'package:cullimingo/features/handoff/domain/cs_models.dart';
import 'package:cullimingo/features/handoff/domain/pull_collections.dart';
import 'package:cullimingo/features/handoff/domain/pull_marks.dart';
import 'package:cullimingo/features/handoff/presentation/contactsheet_dialog.dart';
import 'package:cullimingo/features/handoff/presentation/transfer_dialog.dart';
import 'package:cullimingo/l10n/l10n.dart';
import 'package:cullimingo/l10n/l10n_helpers.dart';
import 'package:cullimingo/shared/grouping/duplicate_groups.dart';
import 'package:cullimingo/shared/grouping/exposure_brackets.dart';
import 'package:cullimingo/shared/models/cull_marks.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:path/path.dart' as p;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'cull_job_runner.g.dart';

/// The one long-lived owner of every non-modal background job: export,
/// delivered export (+ its retry), copy/move, ContactSheet send/pull and the
/// find-similar hashing pass.
///
/// This state used to live in the page's widget State ("plain objects so a
/// running loop can still poll them after the page is disposed") — a running
/// job must survive page rebuilds, so it belongs in a `keepAlive` provider,
/// not a `State` object. Progress still flows through
/// [backgroundJobsProvider] (the floating cards) and outcomes through
/// [NoticesController]; the page keeps only the dialogs that *start* jobs.
@Riverpod(keepAlive: true)
CullJobRunner cullJobRunner(Ref ref) {
  final runner = CullJobRunner._(ref);
  // App teardown / test-container disposal: stop the loops so nothing ticks
  // into a disposed container.
  ref.onDispose(runner._shutdown);
  return runner;
}

/// A cancel token for a running background job, flipped by the card's Cancel
/// button and polled by the running loop between ticks/batches.
class _JobCancel {
  bool cancelled = false;
}

/// See [cullJobRunner].
class CullJobRunner {
  CullJobRunner._(this._ref);

  final Ref _ref;

  // Cancels the in-flight export stream.
  StreamSubscription<ExportProgress>? _exportSub;

  // Cancels the in-flight copy/move stream.
  StreamSubscription<TransferProgress>? _transferSub;

  // Drops the in-flight move's already-moved photos from the grid; run once
  // when the move finishes, is cancelled or is replaced by the next transfer.
  Future<void> Function()? _forgetMoved;

  // Cancel token for the in-flight ContactSheet send/pull, polled between
  // ticks/batches.
  _JobCancel? _csCancel;

  /// How the last ContactSheet send or pull ended (null before the first),
  /// for automation clients that started it and poll for the outcome.
  ({DateTime at, bool ok, String message})? lastContactSheetResult;

  /// Records how the job behind [cancel] ended — unless it was cancelled
  /// (that already recorded "Cancelled") or a newer job has started since.
  void _csResult(_JobCancel? cancel, String message, {required bool ok}) {
    if (cancel != null && (cancel.cancelled || !identical(_csCancel, cancel))) {
      return;
    }
    lastContactSheetResult = (at: DateTime.now(), ok: ok, message: message);
  }

  /// How the last local export ended (null before the first or while one
  /// runs), for automation clients that started it.
  ({DateTime at, bool ok, String message})? lastExportResult;

  /// How the last copy/move ended (null before the first or while one runs).
  ({DateTime at, bool ok, String message})? lastTransferResult;

  /// True from the start of [runTransferJob] until its run is registered, so
  /// a second request in that gap (after the awaits) is refused, not raced.
  bool _transferStarting = false;

  // Cancel token for the in-flight delivered export (render + upload).
  _JobCancel? _deliveryCancel;

  // Cancel token for the in-flight find-similar hashing pass.
  _JobCancel? _hashCancel;

  // Failed uploads waiting behind the notice's "Retry failed" action, plus
  // the temp dir their rendered files live in (null when the files are in a
  // kept local folder). Replaced (and its temp dir deleted) when the next
  // delivered export starts.
  ({List<DeliveryItem> items, DeliveryServer server, Directory? tempDir})?
  _failedDelivery;

  BackgroundJobs get _jobs => _ref.read(backgroundJobsProvider.notifier);

  NoticesController get _notices =>
      _ref.read(noticesControllerProvider.notifier);

  AppLocalizations get _l10n =>
      resolveAppLocalizations(_ref.read(appLanguageSettingProvider));

  void _notify(String message, {NoticeKind kind = NoticeKind.info}) =>
      _notices.notify(message, kind: kind);

  void _shutdown() {
    unawaited(_exportSub?.cancel());
    unawaited(_transferSub?.cancel());
    _csCancel?.cancelled = true;
    _deliveryCancel?.cancelled = true;
    _hashCancel?.cancelled = true;
  }

  /// Runs [request] in the background (non-modal), driving the floating
  /// progress card via [backgroundJobsProvider]. The grid stays interactive
  /// throughout (the render is on isolates; only progress ticks reach the
  /// UI). On done, summarises via the notice bar and optionally opens the
  /// destination folder.
  void runExportJob(ExportRequest request) {
    if (request.server != null) {
      unawaited(_runExportDelivered(request));
      return;
    }
    unawaited(_exportSub?.cancel());
    lastExportResult = null;
    final results = <ExportResult>[];
    _jobs.startExport(request.plan.length);
    // Kept in _exportSub and cancelled in cancelExport/_shutdown.
    _exportSub =
        runExport(
          plan: request.plan,
          destinationRoot: request.destinationRoot,
          nextToOriginals: request.nextToOriginals,
          subfolder: request.subfolder,
          preset: request.preset,
        ).listen(
          (tick) {
            results.add(tick.last);
            _jobs.tickExport(tick.done);
          },
          onDone: () {
            final summary = ExportSummary(results);
            _jobs.clearExport();
            final failed = summary.failed;
            final apiMessage = failed > 0
                ? 'Exported ${summary.written} photo(s) · $failed failed'
                : 'Exported ${summary.written} photo(s)';
            final uiMessage = failed > 0
                ? _l10n.noticeExportedPhotosWithFailed(summary.written, failed)
                : _l10n.noticeExportedPhotos(summary.written);
            lastExportResult = (
              at: DateTime.now(),
              ok: failed == 0,
              message: apiMessage,
            );
            _notify(
              uiMessage,
              kind: failed > 0 ? NoticeKind.warning : NoticeKind.success,
            );
            if (request.openWhenDone && summary.written > 0) {
              // Next-to-originals has no single root — open the first
              // output's folder (beside its source, plus the optional
              // subfolder).
              final target =
                  request.destinationRoot ??
                  (request.plan.isEmpty
                      ? null
                      : p.join(
                          p.dirname(request.plan.first.source),
                          request.subfolder,
                        ));
              if (target != null) unawaited(openExternally(target));
            }
          },
        );
  }

  /// Cancels the in-flight (delivered) export.
  void cancelExport() {
    unawaited(_exportSub?.cancel());
    _exportSub = null;
    _deliveryCancel?.cancelled = true;
    _jobs.clearExport();
    lastExportResult = (at: DateTime.now(), ok: false, message: 'Cancelled');
    _notify(_l10n.noticeExportCancelled);
  }

  /// Runs a delivered export (`BUILD_PLAN.md` §11): render via the export
  /// pipeline into the local destination (or a temp dir when no local copy is
  /// kept), then upload to the request's server — one connection, per-file
  /// retries on a reconnect (see [runDelivery]). The floating export card
  /// flips from "Exporting" to "Uploading" between the phases.
  Future<void> _runExportDelivered(ExportRequest request) async {
    final server = request.server!;
    final localRoot = request.destinationRoot;
    _discardFailedDelivery();
    final tempDir = localRoot == null
        ? Directory.systemTemp.createTempSync('cm_delivery')
        : null;
    final root = localRoot ?? tempDir!.path;
    final cancel = _deliveryCancel = _JobCancel();
    var keepTemp = false;
    _jobs.startExport(request.plan.length);
    try {
      // 1. Render to [root] via the export pipeline.
      final rendered = <ExportResult>[];
      await for (final tick in runExport(
        plan: request.plan,
        destinationRoot: root,
        preset: request.preset,
      )) {
        if (cancel.cancelled) return;
        rendered.add(tick.last);
        _jobs.tickExport(tick.done);
      }
      if (cancel.cancelled) return;
      final renderFailed = rendered.where((r) => !r.ok).length;
      final okPaths = [
        for (final r in rendered)
          if (r.ok) r.relPath,
      ];
      if (okPaths.isEmpty) {
        _notify(_l10n.noticeNothingRenderedToUpload, kind: NoticeKind.warning);
        return;
      }

      // 2. Upload over one connection.
      final summary = await _uploadItems(
        items: deliveryItemsFor(localRoot: root, relPaths: okPaths),
        server: server,
        cancel: cancel,
      );
      if (summary == null) return; // cancelled mid-upload

      keepTemp = _reportDelivery(
        summary,
        server: server,
        renderFailed: renderFailed,
        tempDir: tempDir,
      );
      if (request.openWhenDone && localRoot != null) {
        unawaited(openExternally(localRoot));
      }
    } on Object catch (e) {
      _notify(_l10n.noticeDeliveryFailed('$e'), kind: NoticeKind.warning);
    } finally {
      if (!keepTemp) _deleteTemp(tempDir);
      _jobs.clearExport();
    }
  }

  /// The notice's "Retry failed" action: re-uploads the stored failures over
  /// a fresh connection; whatever fails again re-arms the same notice.
  Future<void> retryFailedDelivery() async {
    final pending = _failedDelivery;
    if (pending == null) return;
    _failedDelivery = null;
    _notices.dismiss();
    final cancel = _deliveryCancel = _JobCancel();
    var keepTemp = false;
    _jobs.startExport(pending.items.length);
    try {
      final summary = await _uploadItems(
        items: pending.items,
        server: pending.server,
        cancel: cancel,
      );
      if (summary == null) return;
      keepTemp = _reportDelivery(
        summary,
        server: pending.server,
        renderFailed: 0,
        tempDir: pending.tempDir,
      );
    } on Object catch (e) {
      _notify(_l10n.noticeDeliveryFailed('$e'), kind: NoticeKind.warning);
    } finally {
      if (!keepTemp) _deleteTemp(pending.tempDir);
      _jobs.clearExport();
    }
  }

  /// Uploads [items] to [server] with the export card in "Uploading" mode.
  /// Returns null when [cancel] fired mid-run.
  Future<DeliverySummary?> _uploadItems({
    required List<DeliveryItem> items,
    required DeliveryServer server,
    required _JobCancel cancel,
  }) async {
    final password =
        await _ref
            .read(secretStoreProvider)
            .read(deliveryPasswordKey(server.id)) ??
        '';
    _jobs.updateExport(verb: 'Uploading', done: 0, total: items.length);
    final results = <DeliveryResult>[];
    await for (final tick in runDelivery(
      items: items,
      connectClient: () => createDeliveryClient(server, password),
      remoteDir: server.remoteDir,
      describe: (e) => e.localizedMessage(_l10n),
    )) {
      if (cancel.cancelled) return null;
      results.add(tick.last);
      _jobs.updateExport(done: tick.done);
    }
    return DeliverySummary(results);
  }

  /// Shows the outcome notice; failures arm the "Retry failed" action (and
  /// keep [tempDir] alive for it). Returns whether the temp dir must survive.
  bool _reportDelivery(
    DeliverySummary summary, {
    required DeliveryServer server,
    required int renderFailed,
    required Directory? tempDir,
  }) {
    final l10n = _l10n;
    final failures = summary.failures;
    final parts = [
      l10n.noticeDeliveredPhotos(summary.delivered, server.name),
      if (renderFailed > 0) l10n.noticeFailedToRender(renderFailed),
      if (failures.isNotEmpty)
        l10n.noticeFailedToUpload(failures.length, failures.first.error ?? ''),
    ];
    if (failures.isEmpty) {
      _notify(
        parts.join(' · '),
        kind: renderFailed > 0 ? NoticeKind.warning : NoticeKind.success,
      );
      return false;
    }
    _failedDelivery = (
      items: [for (final f in failures) f.item],
      server: server,
      tempDir: tempDir,
    );
    _notices.show(
      Notice(
        kind: NoticeKind.warning,
        message: parts.join(' · '),
        icon: NoticeKind.warning.icon,
        actions: [
          (
            label: l10n.noticeRetryFailed,
            onTap: () => unawaited(retryFailedDelivery()),
          ),
        ],
      ),
    );
    return tempDir != null;
  }

  /// Drops a stored retry (its files are gone once the temp dir is).
  void _discardFailedDelivery() {
    final pending = _failedDelivery;
    _failedDelivery = null;
    _deleteTemp(pending?.tempDir);
  }

  void _deleteTemp(Directory? dir) {
    if (dir == null) return;
    final path = dir.path;
    // Off the UI isolate: after a delivery/contact-sheet run the temp dir
    // holds hundreds of rendered files — a recursive sync delete janks.
    unawaited(
      Isolate.run(() {
        try {
          Directory(path).deleteSync(recursive: true);
        } on Object {
          // Best effort — a leftover temp dir is harmless.
        }
      }),
    );
  }

  /// Runs [request] in the background (non-modal): the verified copy
  /// (+ delete on move) happens on isolates, only progress ticks reach the
  /// UI, so the grid stays interactive. Summarises via the notice bar and
  /// optionally opens the destination folder.
  Future<void> runTransferJob(TransferRequest request) async {
    if (_transferStarting) {
      _notify(_l10n.noticeTransferAlreadyStarting, kind: NoticeKind.warning);
      return;
    }
    _transferStarting = true;
    try {
      await _runTransferJob(request);
    } finally {
      _transferStarting = false;
    }
  }

  void _transferResult(String message, {required bool ok}) =>
      lastTransferResult = (at: DateTime.now(), ok: ok, message: message);

  Future<void> _runTransferJob(TransferRequest request) async {
    lastTransferResult = null;
    unawaited(_transferSub?.cancel());
    _flushForgetMoved();
    final isMove = request.mode == TransferMode.move;
    final importId = _ref.read(currentImportProvider);
    final plan = await buildTransferPlan(
      request.sources,
      includeSidecars: request.includeSidecars,
    );
    if (plan.isEmpty) {
      _transferResult('Nothing to transfer', ok: false);
      return;
    }
    // The destination must still be on the drive it was picked on (the
    // optional subfolder may not exist yet — it's created, the drive isn't),
    // with room for the files.
    final root = request.destinationRoot;
    final remembered = (await AppSettings.load()).destinationVolumes;
    final known = remembered.keys
        .where((k) => k == root || p.isWithin(k, root))
        .fold<String?>(
          null,
          (best, k) => best == null || k.length > best.length ? k : best,
        );
    final check = await checkDestinations(
      roots: [root],
      files: [
        for (final item in plan) ...[
          (source: item.source, relPath: item.relPath, sizeBytes: -1),
          for (final sc in item.sidecars)
            (source: sc.source, relPath: sc.relPath, sizeBytes: -1),
        ],
      ],
      rememberedMounts: known == null ? const {} : {root: remembered[known]!},
      mustExist: false,
    );
    if (!check.ok) {
      final apiMessage =
          "${isMove ? 'Move' : 'Copy'} not started: "
          "${check.problems.join(' ')}";
      final l10n = _l10n;
      final problems = check.localizedProblems(l10n).join(' ');
      final uiMessage = isMove
          ? l10n.noticeMoveNotStarted(problems)
          : l10n.noticeCopyNotStarted(problems);
      _transferResult(apiMessage, ok: false);
      _notify(uiMessage, kind: NoticeKind.warning);
      return;
    }
    final results = <CopyResult>[];
    if (isMove && importId != null) {
      final sources = [for (final item in plan) item.source];
      _forgetMoved = () => _forgetMovedPhotos(importId, sources);
    }
    _jobs.startTransfer(isMove ? 'Moving' : 'Copying', plan.length);
    // Kept in _transferSub and cancelled in cancelTransfer/_shutdown.
    _transferSub =
        runTransfer(
          plan: plan,
          destinationRoot: request.destinationRoot,
          mode: request.mode,
          volumeGuards: check.mounts,
        ).listen(
          (tick) {
            results.add(tick.last);
            _jobs.tickTransfer(tick.done);
          },
          onDone: () {
            _jobs.clearTransfer();
            _flushForgetMoved();
            final summary = TransferSummary(results);
            final apiParts = [
              '${isMove ? 'Moved' : 'Copied'} ${summary.transferred} photo(s)',
              if (summary.conflicts > 0)
                '${summary.conflicts} skipped (name in use)',
              if (summary.stillBeingWritten > 0)
                '${summary.stillBeingWritten} still being written (retry)',
              if (summary.failed > 0) '${summary.failed} failed',
            ];
            final l10n = _l10n;
            final uiParts = [
              if (isMove)
                l10n.noticeMovedPhotos(summary.transferred)
              else
                l10n.noticeCopiedPhotos(summary.transferred),
              if (summary.conflicts > 0)
                l10n.noticeTransferSkippedNameInUse(summary.conflicts),
              if (summary.stillBeingWritten > 0)
                l10n.noticeTransferStillBeingWritten(summary.stillBeingWritten),
              if (summary.failed > 0) l10n.noticeFailedCount(summary.failed),
            ];
            final clean =
                summary.failed == 0 &&
                summary.conflicts == 0 &&
                summary.stillBeingWritten == 0;
            _transferResult(apiParts.join(' · '), ok: clean);
            _notify(
              uiParts.join(' · '),
              kind: clean ? NoticeKind.success : NoticeKind.warning,
            );
            if (request.openWhenDone && summary.transferred > 0) {
              unawaited(openExternally(request.destinationRoot));
            }
          },
        );
  }

  /// Cancels the in-flight copy/move.
  void cancelTransfer() {
    unawaited(_transferSub?.cancel());
    _transferSub = null;
    _flushForgetMoved();
    _jobs.clearTransfer();
    _transferResult('Cancelled', ok: false);
    _notify(_l10n.noticeTransferCancelled);
  }

  void _flushForgetMoved() {
    final forget = _forgetMoved;
    _forgetMoved = null;
    if (forget != null) unawaited(forget());
  }

  /// Drops the moved-away photos of [importId] from the read model (see
  /// [forgetMovedPhotos]) and, like a delete, out of focus/selection, the undo
  /// history and the preview cache.
  Future<void> _forgetMovedPhotos(int importId, List<String> sources) async {
    final photos = _ref.read(photosProvider).value ?? const <Photo>[];
    final gone = await forgetMovedPhotos(
      db: _ref.read(appDatabaseProvider),
      importId: importId,
      sources: sources,
    );
    if (gone.isEmpty) return;
    final goneSet = gone.toSet();
    if (_ref.read(currentImportProvider) == importId) {
      _ref.read(cullControllerProvider.notifier)
        ..pruneMissing({
          for (final photo in photos)
            if (goneSet.contains(photo.path)) photo.id,
        })
        ..clearHistory();
    }
    gone.forEach(_ref.read(previewCacheProvider).evict);
  }

  /// Renders [request]'s sources to a temp folder via the export pipeline,
  /// then uploads them into the chosen (or freshly created) ContactSheet
  /// gallery in batches. Non-modal (floating progress card).
  Future<void> runContactSheetSend(ContactSheetRequest request) async {
    if (_contactSheetBusy()) return;
    final tempDir = Directory.systemTemp.createTempSync('cm_cs_send');
    final client = ContactSheetClient(
      baseUrl: request.baseUrl,
      token: request.token,
      client: _ref.read(contactSheetHttpClientProvider)(),
    );
    final cancel = _csCancel = _JobCancel();
    lastContactSheetResult = null;
    _jobs.startContactSheet('Preparing', request.sources.length);
    try {
      // 1. Resolve the gallery first — before minutes of rendering — so a
      // missing permission or an ambiguous name fails fast. A job creates its
      // missing levels; a new chain is created level by level, each nested
      // under the previous (the first under request.parentId).
      CsGallery? target;
      var galleryId = request.galleryId;
      final job = request.job;
      if (job != null) {
        target = await ensureJobGalleries(client, job);
        galleryId = target.id;
      } else if (galleryId == null) {
        var parentId = request.parentId;
        for (final name in request.newGalleryNames) {
          target = await client.createGallery(name: name, parentId: parentId);
          parentId = target.id;
        }
        galleryId = parentId;
      }
      if (galleryId == null) {
        throw const ContactSheetException(
          'No gallery to upload into',
          detail: ContactSheetNoGallery(),
        );
      }
      // Remember the destination right away (also a freshly created one), so
      // the next open preselects it even if the upload is cancelled.
      unawaited(_rememberGallery(galleryId));
      if (cancel.cancelled) return;

      // 2. Render to temp via the export pipeline.
      _jobs.updateContactSheet(
        verb: 'Rendering',
        total: request.sources.length,
        done: 0,
      );
      final plan = buildExportPlan(request.sources, request.preset);
      await for (final tick in runExport(
        plan: plan,
        destinationRoot: tempDir.path,
        preset: request.preset,
      )) {
        if (cancel.cancelled) break;
        _jobs.updateContactSheet(done: tick.done);
      }
      if (cancel.cancelled) return;

      // Listed on an isolate: hundreds of rendered files, and directory
      // listing is blocking I/O (§0.6).
      final filePaths = await _listRenderedFiles(tempDir.path);
      final files = [for (final path in filePaths) File(path)];
      if (files.isEmpty) {
        throw const ContactSheetException(
          'Nothing was rendered to upload',
          detail: ContactSheetNothingRendered(),
        );
      }

      // 3. Upload in batches, reporting progress.
      _jobs.updateContactSheet(verb: 'Uploading', total: files.length, done: 0);
      const batchSize = 10;
      var uploaded = 0;
      final uploadedNames = <String>{};
      for (var i = 0; i < files.length && !cancel.cancelled; i += batchSize) {
        final end = (i + batchSize).clamp(0, files.length);
        await client.uploadImages(
          galleryId: galleryId,
          files: files.sublist(i, end),
        );
        uploaded = end;
        uploadedNames.addAll([
          for (final f in files.sublist(i, end)) normalizeName(f.path),
        ]);
        _jobs.updateContactSheet(done: end);
      }

      if (uploaded > 0 && request.folder != null) {
        await _linkFolder(
          folder: request.folder!,
          baseUrl: client.baseUrl,
          galleryId: galleryId,
          // Only what reached the gallery: a cancel midway must not record
          // the rest as uploaded (a pull trusts this list).
          uploaded: [
            for (final s in request.sources)
              if (uploadedNames.contains(normalizeName(s.path))) s.path,
          ],
        );
      }
      if (!cancel.cancelled) {
        final l10n = _l10n;
        final shareToken = target?.shareToken ?? request.shareToken;
        final link = (shareToken == null || shareToken.isEmpty)
            ? null
            : client.shareUrl(shareToken);
        final apiMessage =
            'Sent $uploaded photo(s) to ContactSheet'
            '${target != null ? ' · “${target.name}”' : ''}';
        final uiMessage = target != null
            ? l10n.noticeCsSentPhotosNamed(uploaded, target.name)
            : l10n.noticeCsSentPhotos(uploaded);
        _csResult(
          cancel,
          link == null ? apiMessage : '$apiMessage · $link',
          ok: true,
        );
        _notices.show(
          Notice(
            kind: NoticeKind.success,
            icon: NoticeKind.success.icon,
            message: uiMessage,
            actions: [
              if (link != null)
                (
                  label: l10n.noticeCsCopyLink,
                  onTap: () {
                    unawaited(Clipboard.setData(ClipboardData(text: link)));
                    _notify(
                      _l10n.noticeCsGalleryLinkCopied,
                      kind: NoticeKind.success,
                    );
                  },
                ),
            ],
          ),
        );
      }
    } on ContactSheetException catch (e) {
      _csResult(cancel, e.message, ok: false);
      _notify(e.localizedMessage(_l10n), kind: NoticeKind.warning);
    } on Object catch (e) {
      _csResult(cancel, 'Send failed: $e', ok: false);
      _notify(_l10n.noticeCsSendFailed('$e'), kind: NoticeKind.warning);
    } finally {
      client.close();
      _deleteTemp(tempDir);
      if (identical(_csCancel, cancel)) _jobs.clearContactSheet();
    }
  }

  /// Stores [galleryId] as the dialog's last-used gallery.
  Future<void> _rememberGallery(String galleryId) async {
    final settings = await AppSettings.load();
    await settings.setLastContactSheet({
      ...?settings.lastContactSheet,
      'galleryId': galleryId,
    });
  }

  /// Links [folder] to [galleryId] (see [CsFolderLink]), adding [uploaded].
  Future<void> _linkFolder({
    required String folder,
    required String baseUrl,
    required String galleryId,
    required List<String> uploaded,
  }) async {
    final settings = await AppSettings.load();
    final links = withCsLink(
      parseCsLinks(settings.contactSheetLinks),
      CsFolderLink(
        folder: folder,
        baseUrl: baseUrl,
        galleryId: galleryId,
        updatedAt: DateTime.now(),
        uploadedPaths: uploaded,
      ),
    );
    await settings.setContactSheetLinks(csLinksToJson(links));
  }

  static const String _busyMessage =
      'A ContactSheet upload or pull is already running';

  /// Whether a ContactSheet job runs already (one at a time, whether the app
  /// or automation started it); tells the user when so.
  bool _contactSheetBusy() {
    if (_ref.read(backgroundJobsProvider).contactSheet == null) return false;
    _notify(_l10n.noticeCsBusy, kind: NoticeKind.warning);
    return true;
  }

  /// Cancels the in-flight ContactSheet send/pull.
  void cancelContactSheet() {
    _csCancel?.cancelled = true;
    _jobs.clearContactSheet();
    _csResult(null, 'Cancelled', ok: false);
    _notify(_l10n.noticeCsSendCancelled);
  }

  /// Pulls client marks (ratings/colours) from a shared ContactSheet gallery
  /// back onto the matching photos, selects them, and optionally imports the
  /// client's collections as named saved selections. Non-modal (floating
  /// progress card).
  ///
  /// Returns how it ended and the ids it selected (empty when none, when
  /// cancelled or when the folder changed), so the page can scroll the first
  /// one into view and automation gets this job's outcome, not a later one's.
  Future<ContactSheetPullOutcome> runContactSheetPull(
    ContactSheetPullRequest request,
  ) async {
    if (_contactSheetBusy()) {
      return (
        selected: const <int>{},
        ok: false,
        message: _busyMessage,
      );
    }
    final client = ContactSheetClient(
      baseUrl: request.baseUrl,
      token: request.token,
      client: _ref.read(contactSheetHttpClientProvider)(),
    );
    final cancel = _csCancel = _JobCancel();
    lastContactSheetResult = null;
    // Pin the folder now: the network round trip can take a while, and a tab
    // switch meanwhile must not land the marks (or collections) elsewhere.
    final importId = request.importId ?? _ref.read(currentImportProvider);
    var selected = <int>{};
    var outcome = (ok: false, message: 'Cancelled');
    void finish(String message, {required bool ok}) {
      outcome = (ok: ok, message: message);
      _csResult(cancel, message, ok: ok);
    }

    _jobs.startContactSheet('Pulling', 0);
    try {
      if (importId == null) {
        throw const ContactSheetException(
          'No folder is open',
          detail: ContactSheetNoFolderOpen(),
        );
      }
      // Fresh rows from the database, not the grid's stream: right after a
      // tab switch that stream may still be loading (or show the old tab).
      final photos = await _ref
          .read(appDatabaseProvider)
          .photosForImport(
            importId,
            recursive: _ref.read(includeSubfoldersProvider),
          );
      final groupings = groupingsOf(photos);
      final photoRefs = [
        for (final photo in photos) (id: photo.id, path: photo.path),
      ];
      final galleryId = request.galleryId;
      final uploaded = galleryId == null
          ? null
          : uploadedPathsFor(
              parseCsLinks((await AppSettings.load()).contactSheetLinks),
              galleryId,
              client.baseUrl,
            );
      final marks = await client.pullGalleryMarks(request.shareToken);
      final skipped = <String>[];
      final resolved = resolvePulledMarks(
        marks,
        photoRefs,
        uploadedPaths: uploaded,
        filter: request.filter,
        skipped: skipped,
      );
      // Marks whose file was uploaded from another folder than the matching
      // local photo: left alone, but said so.
      final skippedNote = skipped.isEmpty
          ? ''
          : ' · ${skipped.length} skipped (uploaded from another folder)';

      if (resolved.isNotEmpty) {
        _jobs.updateContactSheet(verb: 'Applying', total: resolved.length);
        final controller = _ref.read(cullControllerProvider.notifier);
        // Group by value and apply as batch marks: one UPDATE + one stream
        // emit + one sidecar batch per distinct value. Per-photo setRating/
        // setColor ran the full update→re-emit→grid-rebuild→sidecar pipeline
        // once per pulled mark — hundreds of times for a busy gallery.
        // `grow` honours the propagate-to-bracket/pair settings: the client
        // only saw the normal exposure, the mark belongs to the whole stack.
        final byRating = <int, Set<int>>{};
        final byColor = <ColorLabel, Set<int>>{};
        for (final mark in resolved) {
          if (mark.rating != null) {
            (byRating[mark.rating!] ??= {}).add(mark.photoId);
          }
          if (mark.color != null) {
            (byColor[mark.color!] ??= {}).add(mark.photoId);
          }
        }
        var done = 0;
        void tickApplied(int count) {
          done = (done + count).clamp(0, resolved.length);
          _jobs.updateContactSheet(done: done);
        }

        for (final entry in byRating.entries) {
          if (cancel.cancelled) break;
          await controller.setRatingForIds(
            entry.value,
            entry.key,
            grow: true,
            within: groupings,
          );
          tickApplied(entry.value.length);
        }
        for (final entry in byColor.entries) {
          if (cancel.cancelled) break;
          await controller.setColorForIds(
            entry.value,
            entry.key,
            grow: true,
            within: groupings,
          );
        }
        if (!cancel.cancelled) tickApplied(resolved.length);
        // The client only ever saw the normal exposures, so their picks
        // re-attach the ±EV bracket siblings when auto-expand is on. Only
        // while the pulled folder is still the open one.
        if (!cancel.cancelled && _ref.read(currentImportProvider) == importId) {
          selected = _selectMaybeExpanding(
            {for (final m in resolved) m.photoId},
            groupings.brackets,
            expand: request.expandBrackets,
          );
        }
      }

      // Collections → saved selections (best-effort; a gallery with
      // collections disabled 403s, which we treat as "none").
      var savedCollections = 0;
      if (request.importCollections && !cancel.cancelled) {
        try {
          final collections = await client.pullCollections(request.shareToken);
          final selections = resolveCollectionSelections(
            collections,
            marks,
            photoRefs,
          );
          final db = _ref.read(appDatabaseProvider);
          for (final selection in selections) {
            await db.saveSelection(
              importId: importId,
              name: selection.name,
              photoIds: selection.photoIds,
            );
            savedCollections++;
          }
        } on ContactSheetException {
          // Collections not available for this gallery — skip silently.
        }
      }

      if (!cancel.cancelled) {
        final l10n = _l10n;
        final what = request.filter.adjective;
        final uiSkippedNote = skipped.isEmpty
            ? ''
            : ' · ${l10n.noticeCsPullSkippedOtherFolder(skipped.length)}';
        if (resolved.isEmpty && savedCollections == 0) {
          finish(
            'No matching ${what}client marks in '
            '“${request.galleryName}”$skippedNote',
            ok: true,
          );
          final noMatch = l10n.noticeCsPullNoMatchingMarks(
            request.filter.name,
            request.galleryName,
          );
          _notify('$noMatch$uiSkippedNote');
        } else {
          final marked = {for (final m in resolved) m.photoId}.length;
          final extra = selected.length - marked;
          final frames = extra > 0 ? ' (+$extra bracket frames selected)' : '';
          final apiParts = [
            if (resolved.isNotEmpty) '$marked ${what}photo(s)$frames',
            if (savedCollections > 0) '$savedCollections collection(s)',
          ];
          final uiParts = [
            if (resolved.isNotEmpty)
              extra > 0
                  ? l10n.noticeCsPulledPhotosWithBracketsPart(
                      request.filter.name,
                      marked,
                      extra,
                    )
                  : l10n.noticeCsPulledPhotosPart(request.filter.name, marked),
            if (savedCollections > 0)
              l10n.noticeCsPulledCollectionsPart(savedCollections),
          ];
          finish(
            'Pulled ${apiParts.join(' + ')} from '
            '“${request.galleryName}”$skippedNote',
            ok: true,
          );
          final summary = l10n.noticeCsPulledSummary(
            uiParts.join(' + '),
            request.galleryName,
          );
          _notify('$summary$uiSkippedNote', kind: NoticeKind.success);
        }
      }
    } on ContactSheetException catch (e) {
      finish(e.message, ok: false);
      _notify(e.localizedMessage(_l10n), kind: NoticeKind.warning);
    } on Object catch (e) {
      finish('Pull failed: $e', ok: false);
      _notify(_l10n.noticeCsPullFailed('$e'), kind: NoticeKind.warning);
    } finally {
      client.close();
      if (identical(_csCancel, cancel)) _jobs.clearContactSheet();
    }
    if (cancel.cancelled) {
      return (selected: const <int>{}, ok: false, message: 'Cancelled');
    }
    return (selected: selected, ok: outcome.ok, message: outcome.message);
  }

  /// Replaces the selection with [ids], first growing it to each photo's
  /// exposure bracket when the auto-expand-on-select setting is on (the
  /// client only ever saw the normal exposures, so their picks re-attach the
  /// siblings automatically). [expand] overrides that setting.
  Set<int> _selectMaybeExpanding(
    Set<int> ids,
    BracketGroups groups, {
    bool? expand,
  }) {
    var selected = ids;
    if (ids.isNotEmpty &&
        (expand ?? _ref.read(autoExpandBracketsOnSelectProvider))) {
      // The pulled ids first: setSelection focuses the first id, and with
      // brackets stacked a sibling (often the −EV frame) is hidden — focus
      // there made the next arrow key jump to the top of the folder.
      selected = {...ids, for (final id in ids) ...groups.groupOf(id)};
    }
    _ref.read(cullControllerProvider.notifier).setSelection(selected);
    return selected;
  }

  /// Computes perceptual hashes for every photo of the current import (off
  /// the UI isolate) and groups visually similar ones (§8). Shows a floating
  /// progress card and stores the result in [similarGroupsProvider], which
  /// the badge/chip/compare then reflect.
  Future<void> runFindSimilar(SimilaritySensitivity sensitivity) async {
    final importId = _ref.read(currentImportProvider);
    final photos = _ref.read(photosProvider).value ?? const <Photo>[];
    if (importId == null || photos.length < 2) return;
    final cache = _ref.read(previewCacheProvider);
    final cancel = _hashCancel = _JobCancel();
    _jobs.startFindSimilar(photos.length);
    final hashes = <({int id, int hash})>[];
    try {
      // Process in chunks: fetch each chunk's thumbnails (bounded
      // concurrency), then hash the whole chunk in ONE background isolate.
      // Hashing per photo would spawn hundreds of isolates and can fail
      // under that load.
      const chunkSize = 48;
      var done = 0;
      for (var i = 0; i < photos.length && !cancel.cancelled; i += chunkSize) {
        final end = (i + chunkSize).clamp(0, photos.length);
        final chunk = photos.sublist(i, end);
        final loaded = await Future.wait(
          chunk.map((photo) async {
            try {
              // Prefetch priority: the whole-folder hashing pass must queue
              // *behind* the cells the user is looking at, not compete with
              // them — at visible priority it starved live scrolling.
              return (
                id: photo.id,
                bytes: await cache.thumbnail(
                  photo.path,
                  priority: JobPriority.prefetch,
                ),
              );
            } on Object {
              return (id: photo.id, bytes: null);
            }
          }),
        );
        final withBytes = [
          for (final l in loaded)
            if (l.bytes != null) (id: l.id, bytes: l.bytes!),
        ];
        if (withBytes.isNotEmpty) {
          // `compute` sends only the byte list to the isolate (no closure
          // that could capture unsendable state, e.g. a Timer).
          final byteList = [for (final w in withBytes) w.bytes];
          final hashList = await compute(hashThumbnails, byteList);
          for (var k = 0; k < withBytes.length; k++) {
            final h = hashList[k];
            if (h != null) hashes.add((id: withBytes[k].id, hash: h));
          }
        }
        done = end;
        _jobs.tickFindSimilar(done);
      }
      if (cancel.cancelled) return;
      final result = BurstGroups(
        clusterByHash(hashes, maxDistance: sensitivity.maxDistance),
      );
      _ref.read(similarGroupsProvider.notifier).setFor(importId, result);
      final l10n = _l10n;
      final sensLabel = sensitivity.localizedLabel(l10n);
      _notify(
        result.burstCount == 0
            ? l10n.noticeFindSimilarNone(sensLabel)
            : l10n.noticeFindSimilarFound(
                result.burstCount,
                result.memberIds.length,
                sensLabel,
              ),
        kind: NoticeKind.success,
      );
    } on Object catch (e) {
      _notify(_l10n.noticeFindSimilarFailed('$e'), kind: NoticeKind.warning);
    } finally {
      _jobs.clearFindSimilar();
    }
  }

  /// Cancels the in-flight find-similar pass.
  void cancelFindSimilar() {
    _hashCancel?.cancelled = true;
  }
}

/// How one ContactSheet pull ended: the ids it selected, and its summary.
typedef ContactSheetPullOutcome = ({
  Set<int> selected,
  bool ok,
  String message,
});

/// Lists the files under [dir] on an isolate. A top-level function on
/// purpose: a closure built inside a runner method shares that method's
/// context, and once any other closure there uses `this`, the runner (and its
/// Riverpod ref) would be copied into the isolate message and fail as
/// unsendable.
Future<List<String>> _listRenderedFiles(String dir) => Isolate.run(
  () => Directory(
    dir,
  ).listSync(recursive: true).whereType<File>().map((f) => f.path).toList(),
);
