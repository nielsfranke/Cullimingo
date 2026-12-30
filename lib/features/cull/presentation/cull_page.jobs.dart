part of 'cull_page.dart';

/// The page-side half of the non-modal jobs: the dialogs that *start* export,
/// copy/move, ContactSheet and find-similar, plus the short, dialog-bound
/// flows (rename, delete, send-to). The long-running orchestration — cancel
/// tokens, retry state, temp dirs, the loops themselves — lives in
/// [CullJobRunner] (`keepAlive`), so a running job never depends on this
/// widget's lifetime; progress reaches the floating cards via
/// [backgroundJobsProvider] and outcomes via [NoticesController].
mixin _CullJobs on _CullSelections {
  CullJobRunner get _jobRunner => ref.read(cullJobRunnerProvider);

  /// Opens the export dialog for the current selection (or the whole filtered
  /// set when nothing is selected) — the bottom "Export N Photos" bar
  /// (`BUILD_PLAN.md` §6).
  Future<void> _export() async {
    final sources = await _exportSources();
    if (sources.isEmpty || !mounted) return;
    final request = await showExportDialog(context, sources: sources);
    if (!mounted) return;
    _gridFocus.requestFocus();
    if (request != null) _jobRunner.runExportJob(request);
  }

  void _cancelExport() => _jobRunner.cancelExport();

  /// Copies or moves the current selection (or the focused photo) to a folder
  /// the user picks — opens the dialog, then runs it non-modally. Acts on
  /// [CullSelection.markTargets], the same targets the context menu marks.
  Future<void> _transfer(TransferMode mode) async {
    final sources = _selectionPaths();
    if (sources.isEmpty) return;
    final request = await showTransferDialog(
      context,
      sources: sources,
      mode: mode,
    );
    if (!mounted) return;
    _gridFocus.requestFocus();
    if (request != null) await _jobRunner.runTransferJob(request);
  }

  void _cancelTransfer() => _jobRunner.cancelTransfer();

  /// Moves every rejected (X-flagged) photo of the open folder — filtered away
  /// or not — to the OS trash together with its `.xmp` sidecar, after
  /// confirmation, and drops the rows from the grid. Files land in the Trash
  /// (restorable); see [_trashPhotos] for photos the OS refuses to trash.
  Future<void> _deleteRejects() async {
    final importId = ref.read(currentImportProvider);
    if (importId == null) return;
    final all = ref.read(photosProvider).value ?? const <Photo>[];
    final rejects = [
      for (final photo in all)
        if (photo.flag == PickFlag.reject) photo,
    ];
    if (rejects.isEmpty) {
      _notify(context.l10n.noticeNoRejectedPhotos);
      return;
    }
    final confirmed = await showDeleteRejectsDialog(
      context,
      count: rejects.length,
      duplicates: _duplicateCount(rejects),
    );
    if (!mounted) return;
    _gridFocus.requestFocus();
    if (confirmed != true) return;

    await _trashPhotos(importId, rejects);
  }

  /// Moves the current selection (the mark targets) to the OS trash, after
  /// confirmation — the right-click context menu's "Delete…" entry. Same
  /// target rule and cleanup as [_deleteRejects], just over an arbitrary
  /// selection instead of every reject-flagged photo in the folder.
  Future<void> _deleteSelected() async {
    final importId = ref.read(currentImportProvider);
    if (importId == null) return;
    final targets = ref.read(cullControllerProvider).markTargets;
    final photos = [
      for (final photo in ref.read(filteredPhotosProvider))
        if (targets.contains(photo.id)) photo,
    ];
    if (photos.isEmpty) return;

    final confirmed = await showDeleteSelectedPhotosDialog(
      context,
      count: photos.length,
      duplicates: _duplicateCount(photos),
    );
    if (!mounted) return;
    _gridFocus.requestFocus();
    if (confirmed != true) return;

    await _trashPhotos(importId, photos);
  }

  int _duplicateCount(List<Photo> photos) {
    final index = ref.read(darktableIndexProvider);
    return photos.fold(
      0,
      (count, photo) => count + (index[photo.path]?.variants.length ?? 0),
    );
  }

  /// Moves confirmed [photos] to the OS trash and drops their rows from the
  /// grid. Photos the trash refuses — a network share has none (GitHub #14) —
  /// get a second chance: a restorable `_Rejected` folder beside them, or a
  /// permanent delete, as the user picks. Whatever is left keeps its row and
  /// marks.
  Future<void> _trashPhotos(int importId, List<Photo> photos) async {
    final db = ref.read(appDatabaseProvider);
    final trashed = await deleteRejectedPhotos(
      db: db,
      importId: importId,
      rejects: photos,
    );
    if (!mounted) return;

    var failed = trashed.failedPaths;
    var error = trashed.trash?.localizedError(context.l10n) ?? trashed.error;
    TrashFallback? fallback;
    var fellBack = 0;
    if (failed.isNotEmpty) {
      fallback = await showTrashUnavailableDialog(
        context,
        count: failed.length,
        reason: error,
      );
      if (!mounted) return;
      _gridFocus.requestFocus();
      if (fallback != null) {
        final result = await applyTrashFallback(
          db: db,
          importId: importId,
          paths: failed,
          fallback: fallback,
        );
        if (!mounted) return;
        fellBack = result.deleted;
        failed = result.failedPaths;
        // The fallback ran, so a missing trash tool no longer explains it.
        error = null;
      }
    }

    final kept = failed.toSet();
    final removedIds = {
      for (final photo in photos)
        if (!kept.contains(photo.path)) photo.id,
    };
    // The rows are gone: prune them out of focus/selection and forget the
    // undo history, so a stale entry can't "restore" marks onto reused ids.
    ref.read(cullControllerProvider.notifier)
      ..pruneMissing(removedIds)
      ..clearHistory();
    final cache = ref.read(previewCacheProvider);
    for (final photo in photos) {
      cache.evict(photo.path);
    }

    if (error != null) {
      _notify(error, kind: NoticeKind.warning);
      return;
    }
    final l10n = context.l10n;
    _notify(
      [
        if (trashed.deleted > 0 || fellBack == 0)
          l10n.noticeMovedToTrash(trashed.deleted),
        if (fellBack > 0)
          switch (fallback!) {
            TrashFallback.rejectedFolder => l10n.noticeMovedToRejectedFolder(
              fellBack,
              kRejectedFolderName,
            ),
            TrashFallback.deletePermanently => l10n.noticeDeletedPermanently(
              fellBack,
            ),
          },
        if (failed.isNotEmpty) l10n.noticeFailedCount(failed.length),
      ].join(' · '),
      kind: failed.isEmpty ? NoticeKind.success : NoticeKind.warning,
    );
  }

  /// Opens the rename dialog for the current selection (the mark targets) and,
  /// on confirm, renames the files in place. Same target rule as copy/move,
  /// except each target brings its same-stem twin (the JPEG of a RAW+JPEG
  /// pair) even when a filter hides it, so a rename never splits a pair.
  Future<void> _rename() async {
    final all = ref.read(photosProvider).value ?? const <Photo>[];
    final targets = withStemPartners(
      ref.read(cullControllerProvider).markTargets,
      [for (final photo in all) (id: photo.id, path: photo.path)],
    );
    // Grid order first (it drives {seq}), then any twins the grid hides.
    final visible = ref.read(filteredPhotosProvider);
    final visibleIds = {for (final photo in visible) photo.id};
    final sources = [
      for (final photo in [
        ...visible,
        ...all.where((photo) => !visibleIds.contains(photo.id)),
      ])
        if (targets.contains(photo.id))
          RenameSource(
            id: photo.id,
            path: photo.path,
            capturedAt: photo.capturedAt ?? photo.mtime,
            camera: photo.camera,
            cameraSerial: photo.cameraSerial,
            shutterCount: photo.shutterCount,
          ),
    ];
    if (sources.isEmpty) return;
    final request = await showRenameDialog(context, sources: sources);
    if (!mounted) return;
    _gridFocus.requestFocus();
    if (request != null) await _runRename(sources, request);
  }

  /// Builds + applies the rename off the UI isolate (fast metadata moves; no
  /// hashing), then rewrites `photos.path` for each renamed row so the grid
  /// refreshes via the drift stream with every mark preserved (§2/§6).
  Future<void> _runRename(
    List<RenameSource> sources,
    RenameRequest request,
  ) async {
    final List<RenameItem> plan;
    try {
      plan = await buildRenamePlan(
        sources,
        template: request.template,
        shoot: request.shoot,
      );
    } on FileSystemException {
      if (mounted) {
        _notify(
          context.l10n.noticeRenameCannotCheckSidecars,
          kind: NoticeKind.warning,
        );
      }
      return;
    }
    if (!mounted) return;
    final results = await runRename(plan);
    if (!mounted) return;
    final renamed = <int, String>{
      for (final r in results)
        if (r.ok) r.photoId: r.newPath!,
    };
    if (renamed.isNotEmpty) {
      await ref.read(appDatabaseProvider).renamePhotoPaths(renamed);
      if (!mounted) return;
      await ref.read(darktableIndexProvider.notifier).renamed({
        for (final r in results)
          if (r.ok) r.source: r.newPath!,
      });
    }
    if (!mounted) return;
    final l10n = context.l10n;
    final summary = RenameSummary(results);
    final parts = [
      l10n.noticeRenamedPhotos(summary.renamed),
      if (summary.unchanged > 0) l10n.noticeUnchangedCount(summary.unchanged),
      if (summary.failed > 0) l10n.noticeFailedCount(summary.failed),
    ];
    _notify(
      parts.join(' · '),
      kind: summary.failed > 0 ? NoticeKind.warning : NoticeKind.success,
    );
  }

  /// The paths a selection action (copy/move/send-to) acts on: the
  /// [CullSelection.markTargets] photos in current grid order — the selection
  /// when the focused photo is part of it, otherwise the focused photo alone.
  ///
  /// With brackets stacked, a reference cell stands in for its whole stack,
  /// so — like dragging it out — the hidden ±EV siblings come along too
  /// (in grid order after their reference frame).
  List<String> _selectionPaths() {
    final targets = ref.read(cullControllerProvider).markTargets;
    final filtered = ref.read(filteredPhotosProvider);
    if (!ref.read(photoFilterControllerProvider).collapseBrackets) {
      return [
        for (final photo in filtered)
          if (targets.contains(photo.id)) photo.path,
      ];
    }
    final groups = ref.read(bracketGroupsProvider);
    final pathById = {
      for (final photo in ref.read(photosProvider).value ?? const <Photo>[])
        photo.id: photo.path,
    };
    final seen = <int>{};
    return [
      for (final photo in filtered)
        if (targets.contains(photo.id))
          for (final id in [photo.id, ...groups.groupOf(photo.id)])
            if (seen.add(id) && pathById[id] != null) pathById[id]!,
    ];
  }

  /// Opens the current selection (or focused photo) in [editor] — the "Send to"
  /// menu / ⌘E. Hands over the RAW originals (`open -a` on macOS, the executable
  /// elsewhere); fire-and-forget, so no progress card.
  Future<void> _sendTo(ExternalEditor editor) async {
    final paths = _selectionPaths();
    if (paths.isEmpty) return;
    try {
      await openInApp(editor.path, paths, args: editor.args);
      if (mounted) {
        _notify(
          context.l10n.noticeOpeningInEditor(paths.length, editor.label),
        );
      }
    } on Object catch (e) {
      if (mounted) {
        _notify(
          context.l10n.noticeCouldNotOpenEditor(
            editor.label,
            openErrorText(e),
          ),
          kind: NoticeKind.warning,
        );
      }
    }
  }

  /// ⌘E: opens the selection in the first configured editor, or hints to add
  /// one when the list is empty.
  Future<void> _sendToPrimary() async {
    final editors = await ref.read(sendToEditorsProvider.future);
    if (!mounted) return;
    if (editors.isEmpty) {
      _notify(context.l10n.noticeNoEditorsConfigured, kind: NoticeKind.warning);
      return;
    }
    await _sendTo(editors.first);
  }

  /// Builds the export sources for the current selection (or whole filtered set
  /// when nothing is selected), the shared input to export + ContactSheet.
  Future<List<ExportSource>> _exportSources() async {
    final filtered = ref.read(filteredPhotosProvider);
    final selected = ref.read(cullControllerProvider).selectedIds;
    final photos = [
      for (final photo in filtered)
        if (selected.isEmpty || selected.contains(photo.id)) photo,
    ];
    return exportSourcesFor(
      await ref.read(cullControllerProvider.notifier).withKeywordLevels(photos),
    );
  }

  /// Opens the ContactSheet dialog (§7b) — send (upload) or pull (marks). Both
  /// run non-modally with the floating progress card. [pullMode] opens straight
  /// into pull (used by the right-click "Pull marks…" entry).
  Future<void> _openContactSheet({bool pullMode = false}) async {
    final sources = await _exportSources();
    if (!mounted) return;
    final action = await showContactSheetDialog(
      context,
      sources: sources,
      initialPullMode: pullMode,
      nothingSelected: ref.read(cullControllerProvider).selectedIds.isEmpty,
      folder: ref.read(workspaceProvider).active?.sourcePath,
    );
    if (!mounted) return;
    // The connection may have just been configured — refresh the menu gate.
    ref.invalidate(contactSheetConfiguredProvider);
    _gridFocus.requestFocus();
    switch (action) {
      case ContactSheetSend(:final request):
        await _jobRunner.runContactSheetSend(request);
      case ContactSheetPull(:final request):
        final outcome = await _jobRunner.runContactSheetPull(request);
        if (mounted) _revealFirstSelected(outcome.selected);
      case null:
        break;
    }
  }

  void _cancelContactSheet() => _jobRunner.cancelContactSheet();

  /// Opens the central Settings dialog (performance / ContactSheet / cache).
  /// A performance-preset change applies at next launch, so it surfaces a
  /// restart hint.
  Future<void> _openSettings() async {
    final changed = await showSettingsDialog(
      context,
      secrets: ref.read(secretStoreProvider),
      onClearCache: _clearCache,
    );
    if (!mounted) return;
    _gridFocus.requestFocus();
    if (changed != null) {
      final l10n = context.l10n;
      _notify(
        l10n.noticePerformanceChanged(changed.localizedLabel(l10n)),
        kind: NoticeKind.warning,
      );
    }
  }

  /// Asks for a similarity sensitivity, then hands the (heavy) hashing pass
  /// to the job runner (§8). On-demand: the floating progress card tracks it
  /// and the result lands in [similarGroupsProvider].
  Future<void> _findSimilar() async {
    if (ref.read(backgroundJobsProvider).findSimilar != null) return;
    final importId = ref.read(currentImportProvider);
    final photos = ref.read(photosProvider).value ?? const <Photo>[];
    if (importId == null || photos.length < 2) {
      _notify(
        context.l10n.noticeOpenFolderWithPhotosFirst,
        kind: NoticeKind.warning,
      );
      return;
    }
    // Ask how aggressively to group before doing the (heavier) hashing pass.
    final sensitivity = await showFindSimilarDialog(context);
    if (sensitivity == null || !mounted) return; // cancelled
    await _jobRunner.runFindSimilar(sensitivity);
  }

  void _cancelFindSimilar() => _jobRunner.cancelFindSimilar();

  /// Discards the current folder's similarity grouping (back to bursts).
  void _clearSimilar() {
    final importId = ref.read(currentImportProvider);
    if (importId == null) return;
    ref.read(similarGroupsProvider.notifier).clearFor(importId);
    _notify(context.l10n.noticeClearedSimilar);
  }
}
