import 'dart:async';

import 'package:cullimingo/app/theme/tokens.dart';
import 'package:cullimingo/core/files/destination_check.dart';
import 'package:cullimingo/core/files/directory_picker.dart';
import 'package:cullimingo/core/files/posix_fs.dart';
import 'package:cullimingo/core/files/supported_files.dart';
import 'package:cullimingo/core/files/verified_copy.dart';
import 'package:cullimingo/core/logging/app_logger.dart';
import 'package:cullimingo/core/naming/rename_template.dart';
import 'package:cullimingo/core/settings/app_settings.dart';
import 'package:cullimingo/features/cull/presentation/cull_providers.dart';
import 'package:cullimingo/features/ingest/data/ingest_service.dart';
import 'package:cullimingo/features/ingest/data/volume_detector.dart';
import 'package:cullimingo/features/ingest/presentation/free_space_line.dart';
import 'package:cullimingo/features/library/data/folder_scanner.dart';
import 'package:cullimingo/features/naming/domain/name_preset.dart';
import 'package:cullimingo/features/naming/presentation/name_builder.dart';
import 'package:cullimingo/l10n/l10n.dart';
import 'package:cullimingo/l10n/l10n_helpers.dart';
import 'package:cullimingo/shared/widgets/dialog_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

/// The Phase 3 ingest dialog (`BUILD_PLAN.md` §5): pick a source card and one
/// or two destinations, choose a rename template, preview the resulting paths,
/// then run a verified copy with live progress. Pops the primary destination
/// root on success so the caller can open it in the grid.
class IngestDialog extends ConsumerStatefulWidget {
  /// Creates the ingest dialog. [initialSource] preselects a source (e.g. a
  /// just-inserted card); [volumeSearchRoots] overrides volume discovery for
  /// tests. The remaining parameters are test seams: the real scan, check and
  /// copy hop to background isolates, which a widget test's fake clock never
  /// sees finish.
  const IngestDialog({
    this.initialSource,
    this.picks,
    this.volumeSearchRoots,
    @visibleForTesting this.initialDestination,
    @visibleForTesting this.scan = scanSources,
    @visibleForTesting this.destinationChecker = checkDestinations,
    @visibleForTesting this.copier,
    @visibleForTesting this.volumeProbe = probeVolumeOffUiIsolate,
    super.key,
  });

  /// Source path to preselect, if any.
  final String? initialSource;

  /// Picks from the active tab, available only on a matching source.
  final IngestPicks? picks;

  /// Override for [listVolumes] search roots (tests).
  final List<String>? volumeSearchRoots;

  /// Destination to preselect instead of the remembered one (tests: the
  /// folder picker is native and can't be driven).
  final String? initialDestination;

  /// Scans a source (default [scanSources]).
  final Future<SourceScan> Function(String source) scan;

  /// Checks the destinations before a run (default [checkDestinations]).
  final Future<DestinationCheck> Function({
    required List<String> roots,
    required List<PlannedCopy> files,
    Map<String, String> rememberedMounts,
  })
  destinationChecker;

  /// Copies one file during a run (default: `runIngest`'s watched copy).
  final Copier? copier;

  /// Resolves a destination's volume for its free-space line.
  final Future<VolumeInfo?> Function(String path) volumeProbe;

  @override
  ConsumerState<IngestDialog> createState() => _IngestDialogState();
}

class _IngestDialogState extends ConsumerState<IngestDialog> {
  final TextEditingController _shoot = TextEditingController();

  /// The naming scheme being edited (starts on the dated-shoot preset).
  NamePreset _naming = NamePreset.builtIns[1];

  /// User-saved naming presets (from settings), shown with the built-ins.
  List<NamePreset> _savedNaming = const [];

  List<Volume> _volumes = const [];
  String? _source;
  String? _dest;
  String? _dest2;
  bool _backup = false;
  bool _verify = true;
  bool _includeVideos = true;
  bool _includeJpegs = true;
  IngestPlan? _plan;
  // Cached scan of the source, plus the key it was scanned with, so typing a
  // shoot name only re-runs the (instant, pure) buildPlan — no re-scan, no
  // flicker. Re-scan only when the source changes.
  List<IngestSource>? _sources;
  // Null for a different card, empty when this source has no matching picks.
  // The toggle belongs to this scan only, never to the saved import settings.
  List<IngestSource>? _pickedSources;
  bool _onlyPicks = false;
  String? _scannedKey;
  // What the cached scan couldn't read on the source — warned about before
  // the run and carried into the summary, so a partly unreadable card never
  // reads as fully imported.
  List<ScanProblem> _unreadable = const [];

  // Monotonic scan counter: only the newest in-flight scan may write state
  // back (see `_refresh`), so overlapping scans can't race each other.
  int _scanSeq = 0;
  bool _scanning = false;
  // Set when a scan fails, so the dialog shows the reason instead of spinning
  // on "Scanning…" forever.
  String? _scanError;
  // True when the source is a whole drive (not a card) — we don't scan those.
  bool _wholeDrive = false;
  // Capture dates excluded from the plan (empty = every date scanned is
  // included) — lets a card carrying more than one shoot's leftovers be
  // narrowed down before import. Reset on every fresh scan (see `_refresh`).
  final Set<DateTime> _excludedDates = {};

  bool _running = false;
  // True while the destinations are being checked, before any copy starts.
  bool _checking = false;
  // Why the last Import didn't start (drive not connected, not enough
  // space, …) — shown under the destinations until they change.
  List<String> _destProblems = const [];
  bool _cancelled = false;
  // Whether the finished run verified its copies — the summary says so only
  // when it's true (the checkbox is remembered between imports).
  bool _ranVerified = true;
  // Whether it also wrote a backup, which is always verified.
  bool _ranBackup = false;
  IngestProgress? _progress;
  IngestSummary? _summary;
  final Stopwatch _stopwatch = Stopwatch();

  RenameTemplate get _template => _naming.toTemplate();

  /// Persists a new/updated saved naming preset and reflects it locally.
  void _saveNaming(NamePreset preset) {
    setState(() {
      _savedNaming = [
        for (final p in _savedNaming)
          if (p.name != preset.name) p,
        preset,
      ];
      _naming = preset;
    });
    unawaited(
      updateSettings(
        (s) => s.setNamePresets([for (final p in _savedNaming) p.toJson()]),
      ),
    );
  }

  /// Deletes a saved naming preset by name.
  void _deleteNaming(String name) {
    setState(() {
      _savedNaming = [
        for (final p in _savedNaming)
          if (p.name != name) p,
      ];
    });
    unawaited(
      updateSettings(
        (s) => s.setNamePresets([for (final p in _savedNaming) p.toJson()]),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _source = widget.initialSource;
    _dest = widget.initialDestination;
    unawaited(_init());
  }

  @override
  void dispose() {
    _shoot.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    // Pre-fill the last-used destination so it's remembered next time.
    final settings = await AppSettings.load();
    if (mounted) {
      setState(() {
        if (_dest == null && settings.lastDestination != null) {
          _dest = settings.lastDestination;
        }
        _savedNaming = [
          for (final raw in settings.namePresets) NamePreset.fromJson(raw),
        ];
        final last = settings.lastImport;
        if (last != null) {
          final naming = last['naming'];
          if (naming is Map) _naming = NamePreset.fromJson(naming.cast());
          final verify = last['verify'];
          if (verify is bool) _verify = verify;
          final videos = last['includeVideos'];
          if (videos is bool) _includeVideos = videos;
          final jpegs = last['includeJpegs'];
          if (jpegs is bool) _includeJpegs = jpegs;
        }
      });
    }
    await _loadVolumes();
  }

  Future<void> _loadVolumes() async {
    final vols = await listVolumes(searchRoots: widget.volumeSearchRoots);
    if (!mounted) return;
    setState(() {
      _volumes = vols;
      // An explicitly chosen card always wins. With Picks active, prefer
      // the card being culled if more than one is mounted.
      final cards = vols.where((v) => v.hasDcim).map((v) => v.path);
      final picks = widget.picks;
      _source ??= picks != null && picks.filterActive
          ? cards.where(picks.matches).firstOrNull ??
                cards.firstOrNull ??
                picks.folder
          : cards.firstOrNull;
    });
    await _refresh();
  }

  // A whole-drive root in the volume list that isn't a camera card — scanning
  // an entire disk (e.g. an external drive) is never wanted and can OOM.
  bool _isWholeDriveRoot(String path) =>
      _volumes.any((v) => v.path == path && !v.hasDcim);

  /// Keep a cached scan for naming and filter changes. A different source
  /// invalidates the entire plan, including its picks, before any await.
  Future<void> _refresh() async {
    final source = _source;
    if (_sources != null && source == _scannedKey) {
      _rebuildPlan();
      return;
    }
    // Overlapping scans can finish out of order. Only the latest request
    // may populate the plan, even if the new source won't be scanned.
    final seq = ++_scanSeq;
    setState(() {
      _wholeDrive = source != null && _isWholeDriveRoot(source);
      _scanning = source != null && !_wholeDrive;
      _scanError = null;
      _scannedKey = null;
      _sources = null;
      _pickedSources = null;
      _onlyPicks = false;
      _unreadable = const [];
      _plan = null;
      _excludedDates.clear();
    });
    if (source == null || _wholeDrive) return;

    final picks = widget.picks;
    final matching = picks != null && picks.matches(source);
    final SourceScan scan;
    try {
      // Picks reach the grid before their XMP files reach the card. Listing
      // the folder too soon would leave those files out of both copies.
      if (matching && ref.read(sidecarSyncProvider) > 0) {
        await ref.read(sidecarSyncProvider.notifier).drain();
        if (!mounted || seq != _scanSeq) return;
        if (ref.read(sidecarSyncProvider) > 0) {
          setState(() {
            _scanning = false;
            _scanError = context.l10n.ingestStillSavingMarks;
          });
          return;
        }
      }
      // Always scan videos and EXIF too, so filters never require a re-scan.
      scan = await widget.scan(source);
    } on Object catch (e) {
      if (!mounted || seq != _scanSeq) return;
      setState(() {
        _scanning = false;
        _scanError = '$e';
      });
      return;
    }
    if (!mounted || seq != _scanSeq || source != _source) return;
    _scanning = false;
    _sources = scan.sources;
    _unreadable = scan.unreadable;
    _scannedKey = source;
    if (matching) {
      _pickedSources = picks.select(scan.sources);
      _onlyPicks = picks.filterActive;
    }
    _rebuildPlan();
  }

  /// The plan, date chips and naming example share these cached sources.
  /// Videos never appear in the cull grid, so they cannot be picks.
  List<IngestSource> get _visibleSources {
    final sources = _onlyPicks ? _pickedSources : _sources;
    if (sources == null) return const [];
    if (_includeVideos && _includeJpegs) return sources;
    return [
      for (final s in sources)
        if ((_includeVideos || !isVideoPath(s.path)) &&
            (_includeJpegs || !isJpegPath(s.path)))
          s,
    ];
  }

  /// Distinct capture dates in the current scan with a photo count each,
  /// oldest first. Empty until a scan completes; a single entry means the
  /// card holds just one day, so there's nothing to narrow down.
  List<MapEntry<DateTime, int>> get _dateCounts =>
      captureDateCounts(_visibleSources);

  void _toggleDate(DateTime day) {
    setState(() {
      if (!_excludedDates.remove(day)) _excludedDates.add(day);
    });
    _rebuildPlan();
  }

  /// Bulk date selection: [included] true = keep every day, false = exclude
  /// every day (so the user can then tap back the one or two they want).
  void _setAllDatesIncluded({required bool included}) {
    setState(() {
      _excludedDates.clear();
      if (!included) {
        _excludedDates.addAll(_dateCounts.map((e) => e.key));
      }
    });
    _rebuildPlan();
  }

  /// Rebuilds the plan from the cached sources without re-scanning.
  void _rebuildPlan() {
    if (_sources == null) return;
    final included = excludeCaptureDates(_visibleSources, _excludedDates);
    setState(() {
      _destProblems = const [];
      _plan = buildPlan(
        sources: included,
        template: _template,
        shoot: _shoot.text.trim(),
      );
    });
  }

  Future<void> _pickSource() async {
    final dir = await pickDirectory(initialDirectory: _source);
    if (dir == null) return;
    setState(() => _source = dir);
    await _refresh();
  }

  Future<void> _pickDest({required bool backup}) async {
    final dir = await pickDirectory(initialDirectory: backup ? _dest2 : _dest);
    if (dir == null) return;
    setState(() {
      backup ? _dest2 = dir : _dest = dir;
      _destProblems = const [];
    });
    // Learn which volume it lives on, so a later run can tell the drive is
    // gone. Picking again is also how a folder that really moved is re-learnt.
    unawaited(rememberDestinationVolume(dir));
  }

  bool get _canRun =>
      !_running &&
      !_scanning &&
      _scanError == null &&
      _source != null &&
      _dest != null &&
      (!_backup || _dest2 != null) &&
      (_plan?.items.isNotEmpty ?? false);

  Future<void> _run() async {
    final plan = _plan;
    final dest = _dest;
    if (plan == null || dest == null) return;
    // Remember this run's naming + options for the next import.
    unawaited(
      updateSettings(
        (s) => s.setLastImport({
          'naming': _naming.toJson(),
          'verify': _verify,
          'includeVideos': _includeVideos,
          'includeJpegs': _includeJpegs,
        }),
      ),
    );
    final roots = [dest, if (_backup && _dest2 != null) _dest2!];
    setState(() {
      _running = true;
      _checking = true;
      _progress = null;
      _destProblems = const [];
    });
    // Before anything is written: each destination still on its own drive,
    // and enough room on every drive involved.
    final remembered = (await AppSettings.load()).destinationVolumes;
    final check = await widget.destinationChecker(
      roots: roots,
      files: [
        for (final item in plan.items) ...[
          (
            source: item.source,
            relPath: item.relPath,
            sizeBytes: item.sizeBytes,
          ),
          for (final c in item.companions)
            (source: c.source, relPath: c.relPath, sizeBytes: -1),
        ],
      ],
      rememberedMounts: remembered,
    );
    if (!mounted) return;
    if (!check.ok) {
      setState(() {
        _running = false;
        _checking = false;
        _destProblems = check.localizedProblems(context.l10n);
      });
      return;
    }
    // Destinations chosen before volumes were remembered learn theirs now.
    for (final root in roots) {
      final mount = check.mounts[root];
      if (mount != null && !remembered.containsKey(root)) {
        unawaited(updateSettings((s) => s.setDestinationVolume(root, mount)));
      }
    }
    setState(() {
      _checking = false;
      _cancelled = false;
      _ranVerified = _verify;
      _ranBackup = _backup && _dest2 != null;
      _summary = null;
      _progress = null;
    });
    _stopwatch
      ..reset()
      ..start();
    final results = <CopyResult>[];
    // Cancel stops new files from starting; copies already in flight finish
    // and are still reported, so the summary matches what's on disk (breaking
    // out of the stream used to drop them and call a partial run complete).
    await for (final tick in runIngest(
      plan: plan,
      destinationRoots: roots,
      verify: _verify,
      shouldStop: () => _cancelled,
      volumeGuards: check.mounts,
      copier: widget.copier,
    )) {
      results.add(tick.last);
      if (mounted) setState(() => _progress = tick);
    }
    _stopwatch.stop();
    final summary = IngestSummary(
      results,
      planned: plan.items.length,
      cancelled: _cancelled,
      unreadable: _unreadable,
    );
    _logSummary(summary, source: _source ?? '', roots: roots);
    if (!mounted) return;
    setState(() {
      _summary = summary;
      _running = false;
    });
    // Remember the destination so it's pre-filled next time.
    unawaited(updateSettings((s) => s.setLastDestination(dest)));
  }

  // The import's outcome, in full, for the log file — the summary view cuts
  // long lines off, and it is gone once the dialog closes.
  void _logSummary(
    IngestSummary s, {
    required String source,
    required List<String> roots,
  }) {
    final status = s.cancelled
        ? 'cancelled'
        : s.allOk
        ? 'complete'
        : 'finished with issues';
    final head =
        'Import $status: '
        '$source → ${roots.join(', ')} · copied ${s.copied}, skipped '
        '${s.skipped}, conflicts ${s.conflicts}, failed ${s.failed}, '
        'not started ${s.notStarted}, unreadable ${s.unreadable.length}';
    final problems = [
      for (final r in s.results)
        if (r.message != null) '  ${r.source}: ${r.outcome.name}: ${r.message}',
      for (final u in s.unreadable) '  unreadable: ${u.path}',
    ];
    final text = [head, ...problems].join('\n');
    if (s.allOk) {
      appTalker.info(text);
    } else {
      appTalker.warning(text);
    }
  }

  void _cancel() => setState(() => _cancelled = true);

  @override
  Widget build(BuildContext context) {
    // Cap to the window so the dialog never gets clipped; content scrolls.
    final maxHeight = MediaQuery.of(context).size.height * 0.9;
    // No dismissing mid-run (Escape, a click on the barrier): closing the
    // dialog used to abandon the rest of the import silently. Cancel is the
    // way out, and it reports what landed.
    return PopScope(
      canPop: !_running,
      child: _dialog(maxHeight),
    );
  }

  Widget _dialog(double maxHeight) {
    return Dialog(
      backgroundColor: AppColors.surface,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 640, maxHeight: maxHeight),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                context.l10n.ingestTitle,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Flexible(
                child: SingleChildScrollView(
                  child: _summary != null
                      ? _summaryView()
                      : IgnorePointer(
                          ignoring: _running,
                          child: ExcludeFocus(
                            excluding: _running,
                            child: _form(),
                          ),
                        ),
                ),
              ),
              // Progress lives outside the scroll area so it's always visible.
              if (_running) ...[
                const SizedBox(height: AppSpacing.md),
                _progressView(),
              ],
              const SizedBox(height: AppSpacing.lg),
              _actions(),
            ],
          ),
        ),
      ),
    );
  }

  // The form reads top-to-bottom along the user's mental model — *what* to
  // import (Source), *where* it goes (Destination), *what it's called*
  // (Naming) — one card each, matching the export dialog's card language. The
  // running total and the reason Import is disabled live in the always-visible
  // footer (see `_actions`), never below the fold.
  Widget _form() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sourceCard(),
        const SizedBox(height: AppSpacing.md),
        _destinationCard(),
        const SizedBox(height: AppSpacing.md),
        _namingCard(),
      ],
    );
  }

  Widget _sourceCard() {
    final l10n = context.l10n;
    final status = _scanStatus();
    final dates = _dateCounts;
    return DialogCard(
      title: l10n.ingestSectionSource,
      children: [
        Row(
          children: [
            Expanded(child: _sourceDropdown()),
            const SizedBox(width: AppSpacing.sm),
            OutlinedButton(
              onPressed: _pickSource,
              child: Text(l10n.commonBrowseEllipsis),
            ),
          ],
        ),
        if (status != null) ...[
          const SizedBox(height: AppSpacing.sm),
          status,
        ],
        if (!_scanning && _unreadable.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          _unreadableWarning(),
        ],
        if (_pickedSources case final picks?)
          DialogCheckbox(
            label: l10n.ingestOnlyImportPicks,
            trailing: Text(
              widget.picks!.filterActive
                  ? l10n.ingestPicksFromFilteredGrid(picks.length)
                  : l10n.ingestPicksFromOpenFolder(picks.length),
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
            value: _onlyPicks,
            onChanged: (v) {
              _onlyPicks = v ?? false;
              _rebuildPlan();
            },
          ),
        // A single day left by the picks/type filters may itself be
        // excluded. Keep its chip accessible so it can be re-included.
        if (dates.length > 1 ||
            dates.any((e) => _excludedDates.contains(e.key))) ...[
          const SizedBox(height: AppSpacing.md),
          _dayFilter(dates),
        ],
        const SizedBox(height: AppSpacing.xs),
        // File-type filters belong to the source (they narrow what's taken
        // from the card), so they sit here — not under Destination.
        Row(
          children: [
            Expanded(
              child: Tooltip(
                message: l10n.ingestIncludeJpegsTooltip,
                child: DialogCheckbox(
                  value: _includeJpegs,
                  onChanged: (v) {
                    setState(() => _includeJpegs = v ?? true);
                    // Instant re-filter of the cached scan (RAW+JPEG cards).
                    _rebuildPlan();
                  },
                  label: l10n.ingestIncludeJpegs,
                ),
              ),
            ),
            if (!_onlyPicks)
              Expanded(
                child: Tooltip(
                  message: l10n.ingestIncludeVideosTooltip,
                  child: DialogCheckbox(
                    value: _includeVideos,
                    onChanged: (v) {
                      setState(() => _includeVideos = v ?? true);
                      // Instant: videos were already scanned, this re-filters.
                      _rebuildPlan();
                    },
                    label: l10n.ingestIncludeVideos,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _destinationCard() {
    final l10n = context.l10n;
    return DialogCard(
      title: l10n.ingestSectionDestination,
      children: [
        DialogPathRow(
          path: _dest,
          onPick: () => _pickDest(backup: false),
          hint: l10n.ingestDestHint,
        ),
        FreeSpaceLine(path: _dest, probe: widget.volumeProbe),
        const SizedBox(height: AppSpacing.xs),
        DialogCheckbox(
          value: _verify,
          onChanged: (v) => setState(() => _verify = v ?? true),
          label: l10n.ingestVerifyChecksum,
        ),
        DialogCheckbox(
          value: _backup,
          onChanged: (v) => setState(() => _backup = v ?? false),
          label: l10n.ingestBackupCheckbox,
        ),
        if (_backup)
          DialogPathRow(
            path: _dest2,
            onPick: () => _pickDest(backup: true),
            hint: l10n.ingestBackupHint,
          ),
        if (_backup) FreeSpaceLine(path: _dest2, probe: widget.volumeProbe),
        for (final problem in _destProblems)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Text(
              problem,
              style: const TextStyle(
                color: AppColors.labelYellow,
                fontSize: 13,
              ),
            ),
          ),
      ],
    );
  }

  Widget _namingCard() => DialogCard(
    title: context.l10n.ingestSectionNaming,
    children: [
      NameBuilder(
        initial: _naming,
        savedPresets: _savedNaming,
        onChanged: (p) {
          setState(() => _naming = p);
          // Only the plan follows the pattern (the cached scan already has
          // EXIF), so this rebuilds it without re-scanning.
          unawaited(_refresh());
        },
        onSavePreset: _saveNaming,
        onDeletePreset: _deleteNaming,
        sampleShoot: _shoot.text.trim().isEmpty ? 'Shoot' : _shoot.text.trim(),
        // The builder renders the Job-name row right under the preset picker
        // (it's the one thing typed on a routine import) and hides the full
        // pattern editor behind its "Customise…" disclosure.
        shootController: _shoot,
        // Pure, instant rebuild from the cached scan — no re-scan/flicker.
        onShootChanged: (_) => _rebuildPlan(),
        sampleInput: _sampleInput,
      ),
    ],
  );

  /// The first file the plan would copy, as the naming example's input — so
  /// the "Example" line shows a real upcoming path, not a synthetic one.
  RenameInput? get _sampleInput {
    final first = excludeCaptureDates(
      _visibleSources,
      _excludedDates,
    ).firstOrNull;
    if (first == null) return null;
    final shoot = _shoot.text.trim();
    return RenameInput(
      capturedAt: first.capturedAt,
      originalName: p.basename(first.path),
      sequence: 1,
      camera: first.camera,
      cameraSerial: first.cameraSerial,
      shoot: shoot.isEmpty ? 'Shoot' : shoot,
    );
  }

  Widget _sourceDropdown() {
    final l10n = context.l10n;
    final items = [
      for (final v in _volumes)
        DropdownMenuItem(
          value: v.path,
          child: Text(
            v.hasDcim ? l10n.ingestCardEntry(v.name) : v.name,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      if (_source != null && _volumes.every((v) => v.path != _source))
        DropdownMenuItem(value: _source, child: Text(p.basename(_source!))),
    ];
    return DialogDropdown<String>(
      value: _source,
      hint: l10n.ingestSelectCardOrFolderHint,
      items: items,
      onChanged: (v) {
        setState(() => _source = v);
        unawaited(_refresh());
      },
    );
  }

  /// Excludes every capture date except the most recent one — the everyday
  /// case: a card still carrying older shoots, but only today's is wanted.
  void _selectNewestDayOnly() {
    final days = _dateCounts.map((e) => e.key).toList();
    if (days.isEmpty) return;
    final newest = days.reduce((a, b) => a.isAfter(b) ? a : b);
    setState(() {
      _excludedDates
        ..clear()
        ..addAll(days.where((d) => d != newest));
    });
    _rebuildPlan();
  }

  /// A day-per-chip breakdown of the scan, so a card carrying more than one
  /// shoot's leftovers (an old day mixed in with today's) can be narrowed down
  /// before import — tapping a day excludes/re-includes it. Chips are
  /// grouped by year (cards routinely span several) and run newest-first,
  /// since the recent shoot is almost always the one being imported.
  Widget _dayFilter(List<MapEntry<DateTime, int>> dates) {
    final l10n = context.l10n;
    final counts = dates.reversed.toList(); // newest first
    final byYear = <int, List<MapEntry<DateTime, int>>>{};
    for (final entry in counts) {
      byYear.putIfAbsent(entry.key.year, () => []).add(entry);
    }
    final included = counts
        .where((e) => !_excludedDates.contains(e.key))
        .length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.ingestDaysHeader(included, counts.length),
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
            ),
            _dateActionButton(l10n.ingestNewestDay, _selectNewestDayOnly),
            _dateActionButton(
              l10n.ingestDaysAll,
              () => _setAllDatesIncluded(included: true),
            ),
            _dateActionButton(
              l10n.ingestDaysNone,
              () => _setAllDatesIncluded(included: false),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        // Cap the chip area so a leftovers-packed card can't push the rest of
        // the dialog away — it scrolls inside instead.
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 148),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final year in byYear.keys)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 40,
                          child: Padding(
                            padding: const EdgeInsets.only(top: 5),
                            child: Text(
                              '$year',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: Wrap(
                            spacing: AppSpacing.xs,
                            runSpacing: AppSpacing.xs,
                            children: [
                              for (final entry in byYear[year]!)
                                _DateChip(
                                  label:
                                      '${_formatDay(l10n, entry.key)} · '
                                      '${entry.value}',
                                  selected: !_excludedDates.contains(entry.key),
                                  onTap: () => _toggleDate(entry.key),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// A compact accent text button for the date-filter bulk actions.
  Widget _dateActionButton(String label, VoidCallback onTap) => TextButton(
    onPressed: onTap,
    style: TextButton.styleFrom(
      minimumSize: Size.zero,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 2,
      ),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      foregroundColor: AppColors.accent,
      // Derived from the theme so the button keeps the app's typography (a
      // bare TextStyle would fall back to the platform default font).
      textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
    ),
    child: Text(label),
  );

  static String _formatDay(AppLocalizations l10n, DateTime d) {
    final date = l10n.ingestMonthDay('${d.month}', d.day);
    final now = DateTime.now();
    final days = DateTime(
      now.year,
      now.month,
      now.day,
    ).difference(DateTime(d.year, d.month, d.day)).inDays;
    if (days == 0) return l10n.ingestDayToday(date);
    if (days == 1) return l10n.ingestDayYesterday(date);
    return date;
  }

  /// The source card's scan feedback line: whole-drive notice, spinner, error,
  /// or "nothing to import" — null when the scan produced a non-empty plan
  /// (the footer then carries the count/size summary).
  Widget? _scanStatus() {
    final l10n = context.l10n;
    if (_wholeDrive) {
      return Text(
        l10n.ingestWholeDriveNotice,
        style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
      );
    }
    if (_scanning) {
      return Row(
        children: [
          const SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            l10n.ingestScanning,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
            ),
          ),
        ],
      );
    }
    if (_scanError != null) {
      return Text(
        l10n.ingestScanError(_scanError!),
        style: const TextStyle(color: AppColors.labelYellow, fontSize: 13),
      );
    }
    if (_source == null) {
      return Text(
        l10n.ingestSelectSourceToScan,
        style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
      );
    }
    final plan = _plan;
    if (plan == null || plan.items.isEmpty) {
      if (_onlyPicks && _pickedSources!.isEmpty) {
        return Text(
          l10n.ingestNoMatchingPicks,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
        );
      }
      // Distinguish a genuinely empty source from one the filters emptied, so
      // the fix (re-include a day / file type) is obvious.
      final scannedSomething = (_sources ?? const []).isNotEmpty;
      return Text(
        scannedSomething ? l10n.ingestAllFilteredOut : l10n.ingestNoPhotosFound,
        style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
      );
    }
    return null;
  }

  /// Before the run: part of the source couldn't be read, so its files are
  /// not in the plan. Loud on purpose — the next step after an import is
  /// often formatting the card.
  Widget _unreadableWarning() {
    final l10n = context.l10n;
    return Column(
      key: const ValueKey('ingest-unreadable-warning'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.ingestUnreadableWarning(_unreadable.length),
          style: const TextStyle(color: AppColors.labelYellow, fontSize: 13),
        ),
        ..._unreadableLines(_unreadable),
      ],
    );
  }

  /// Up to a few unreadable paths (relative to the source), with the reason.
  List<Widget> _unreadableLines(List<ScanProblem> problems) {
    final root = _source;
    String shown(String path) => root != null && p.isWithin(root, path)
        ? p.relative(path, from: root)
        : path;
    return [
      for (final u in problems.take(5))
        Text(
          '• ${shown(u.path)}: ${u.localizedReason(context.l10n)}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
      if (problems.length > 5)
        Text(
          context.l10n.ingestAndMoreBullet(problems.length - 5),
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
    ];
  }

  Widget _progressView() {
    final l10n = context.l10n;
    final pr = _progress;
    final value = (pr == null || pr.total == 0) ? null : pr.done / pr.total;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LinearProgressIndicator(value: value),
        const SizedBox(height: AppSpacing.xs),
        Text(
          pr == null
              ? (_checking
                    ? l10n.ingestCheckingDestinations
                    : l10n.mcpStatusStarting)
              : l10n.ingestCopyingProgress(
                  pr.done,
                  pr.total,
                  _speed(pr),
                  p.basename(pr.last.source),
                ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
      ],
    );
  }

  String _speed(IngestProgress pr) {
    final ms = _stopwatch.elapsedMilliseconds;
    if (ms <= 0 || pr.bytesDone <= 0) return '…';
    final mbPerSec = pr.bytesDone / 1e6 / (ms / 1000);
    return '${mbPerSec.toStringAsFixed(0)} MB/s';
  }

  Widget _summaryView() {
    final l10n = context.l10n;
    final s = _summary!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(
              s.allOk ? Icons.check_circle : Icons.warning_amber_rounded,
              color: s.allOk ? AppColors.selection : AppColors.labelYellow,
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              s.cancelled
                  ? l10n.ingestSummaryCancelled
                  : s.allOk
                  ? l10n.ingestSummaryComplete
                  : l10n.ingestSummaryWithIssues,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        _statRow(
          _ranVerified
              ? l10n.ingestStatCopiedVerified
              : _ranBackup
              ? l10n.ingestStatCopiedBackupOnly
              : l10n.ingestStatCopiedNotVerified,
          s.copied,
        ),
        _statRow(l10n.ingestStatSkipped, s.skipped),
        if (_onlyPicks)
          _statRow(
            l10n.ingestStatExcludedByFilters,
            _sources!.length - s.planned,
          ),
        if (s.notStarted > 0)
          _statRow(l10n.ingestStatNotCopiedCancelled, s.notStarted),
        if (s.conflicts > 0) _statRow(l10n.ingestStatConflicts, s.conflicts),
        if (s.stillBeingWritten > 0)
          _statRow(l10n.ingestStatStillBeingWritten, s.stillBeingWritten),
        if (s.failed > 0) _statRow(l10n.ingestStatFailed, s.failed),
        if (s.unreadable.isNotEmpty) ...[
          _statRow(l10n.ingestStatUnreadable, s.unreadable.length),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.ingestSummaryUnreadableWarning,
            key: const ValueKey('ingest-summary-unreadable'),
            style: const TextStyle(color: AppColors.labelYellow, fontSize: 13),
          ),
          ..._unreadableLines(s.unreadable),
        ],
        if (s.conflicts > 0 || s.failed > 0 || s.stillBeingWritten > 0) ...[
          const SizedBox(height: AppSpacing.sm),
          for (final r in s.results.where((r) => !r.ok).take(8))
            Text(
              '• ${p.basename(r.source)}: ${r.localizedReason(l10n)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
        ],
      ],
    );
  }

  Widget _statRow(String label, int n) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
        ),
        Text(
          '$n',
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );

  Widget _actions() {
    final l10n = context.l10n;
    if (_summary != null) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FilledButton(
            // Pop the folder this batch actually landed in (e.g. the dated
            // shoot sub-folder the naming template created), not the whole
            // destination root — falls back to the root when items span more
            // than one sub-folder (e.g. a card spanning several shoot dates).
            onPressed: () {
              final sub = _plan?.commonSubfolder;
              final dest = _dest!;
              Navigator.of(context).pop(sub == null ? dest : p.join(dest, sub));
            },
            child: Text(l10n.ingestOpenInLibrary),
          ),
        ],
      );
    }
    final count = _plan?.items.length ?? 0;
    return Row(
      children: [
        Expanded(child: _footerStatus()),
        TextButton(
          // During a run, Cancel stops after the current file; otherwise it
          // closes the dialog.
          onPressed: _running
              ? (_cancelled ? null : _cancel)
              : () => Navigator.of(context).pop(),
          child: Text(_cancelled ? l10n.ingestCancelling : l10n.commonCancel),
        ),
        const SizedBox(width: AppSpacing.sm),
        FilledButton(
          onPressed: _canRun ? _run : null,
          child: Text(
            _running
                ? l10n.ingestImporting
                : count > 0
                ? l10n.ingestImportPhotosButton(count)
                : l10n.commonImport,
          ),
        ),
      ],
    );
  }

  /// The footer's left half: the running total once a plan exists, plus —
  /// crucially — *why* Import is still disabled (missing destination, …), so
  /// a greyed-out button never leaves the user guessing.
  Widget _footerStatus() {
    final l10n = context.l10n;
    final plan = _plan;
    final hasPlan = plan != null && plan.items.isNotEmpty;
    String? reason;
    if (!_running) {
      if (_source == null) {
        reason = l10n.ingestFooterSelectSource;
      } else if (hasPlan && _dest == null) {
        reason = l10n.ingestFooterChooseDest;
      } else if (hasPlan && _backup && _dest2 == null) {
        reason = l10n.ingestFooterChooseBackup;
      }
    }
    return Text.rich(
      TextSpan(
        children: [
          if (hasPlan)
            TextSpan(
              text: l10n.ingestFooterPlanSummary(
                plan.items.length,
                _formatBytes(plan.totalBytes),
              ),
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          if (hasPlan && reason != null) const TextSpan(text: '   —   '),
          if (reason != null)
            TextSpan(
              text: reason,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
        ],
      ),
      style: const TextStyle(fontSize: 13),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  static String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    const units = ['KB', 'MB', 'GB', 'TB'];
    var size = bytes / 1024;
    var unit = 0;
    while (size >= 1024 && unit < units.length - 1) {
      size /= 1024;
      unit++;
    }
    return '${size.toStringAsFixed(size >= 10 ? 0 : 1)} ${units[unit]}';
  }
}

/// A small toggle chip for one capture date in the import dialog's day
/// filter. Included days show a check + accent border on the elevated fill;
/// excluded days fall back to a quiet outline. Deliberately *not* the filter
/// bar's solid-accent style: with dozens of days on a real card, a wall of
/// filled accent chips overwhelms the dialog and stops reading as toggles.
/// The check icon keeps its slot when unchecked (transparent) so chips don't
/// change width — and the Wrap doesn't reflow — when toggled.
class _DateChip extends StatelessWidget {
  const _DateChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: selected ? AppColors.surfaceElevated : Colors.transparent,
    borderRadius: BorderRadius.circular(AppRadius.sm),
    child: InkWell(
      borderRadius: BorderRadius.circular(AppRadius.sm),
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          border: Border.all(
            color: selected ? AppColors.accent : AppColors.border,
          ),
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: 3,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.check,
              size: 12,
              color: selected ? AppColors.accent : Colors.transparent,
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: selected
                    ? AppColors.textPrimary
                    : AppColors.textSecondary,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
