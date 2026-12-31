import 'dart:async';

import 'package:cullimingo/core/cache/display_metrics.dart';
import 'package:cullimingo/core/cache/memory_budget.dart';
import 'package:cullimingo/core/cache/preview_cache.dart';
import 'package:cullimingo/core/db/database.dart';
import 'package:cullimingo/core/files/supported_files.dart';
import 'package:cullimingo/core/isolates/preview_pool.dart';
import 'package:cullimingo/core/raw/jpeg_orientation_writer.dart';
import 'package:cullimingo/core/raw/orientation_math.dart';
import 'package:cullimingo/core/raw/preview_extractor.dart';
import 'package:cullimingo/core/settings/app_language.dart';
import 'package:cullimingo/core/settings/app_settings.dart';
import 'package:cullimingo/core/settings/filmstrip_position.dart';
import 'package:cullimingo/core/settings/performance_preset.dart';
import 'package:cullimingo/core/settings/photo_background.dart';
import 'package:cullimingo/features/cull/domain/cull_shortcuts.dart';
import 'package:cullimingo/features/cull/domain/loupe_zoom.dart';
import 'package:cullimingo/features/cull/domain/mark_undo.dart';
import 'package:cullimingo/features/cull/domain/preview_retry.dart';
import 'package:cullimingo/features/cull/domain/recent_folders.dart';
import 'package:cullimingo/features/filter/domain/photo_filter.dart';
import 'package:cullimingo/features/filter/domain/photo_sort.dart';
import 'package:cullimingo/features/filter/presentation/filter_providers.dart';
import 'package:cullimingo/features/library/data/library_repository.dart';
import 'package:cullimingo/features/metadata/data/metadata_repository.dart';
import 'package:cullimingo/features/metadata/domain/iptc_core.dart';
import 'package:cullimingo/features/metadata/presentation/darktable_index.dart';
import 'package:cullimingo/shared/models/cull_marks.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'cull_providers.g.dart';

/// The app-wide drift database. Kept alive for the whole session.
@Riverpod(keepAlive: true)
AppDatabase appDatabase(Ref ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
}

/// Number of photos whose XMP sidecar write is still in flight — drives the
/// toolbar "Syncing N…" indicator and the drain-on-quit guard. Marks hit the DB
/// (and the grid) instantly, then mirror to sidecars in the background; this is
/// the only window in which a mark is applied but not yet on disk.
@Riverpod(keepAlive: true)
class SidecarSync extends _$SidecarSync {
  @override
  int build() => 0;

  /// Adjusts the in-flight count as writes begin (`+n`) and finish (`-n`).
  /// Clamped at 0 so a stray decrement can't drive it negative and wedge
  /// [drain].
  void add(int deltaPhotos) {
    final next = state + deltaPhotos;
    state = next < 0 ? 0 : next;
  }

  /// Completes once no sidecar writes are pending, or [timeout] elapses. The
  /// quit guard awaits this so a fast ⌘Q after a batch of marks can't exit
  /// before the XMP is on disk. Polls rather than subscribes — the counts are
  /// tiny and infrequent.
  Future<void> drain({
    Duration timeout = const Duration(seconds: 5),
    Duration pollInterval = const Duration(milliseconds: 50),
  }) async {
    final deadline = DateTime.now().add(timeout);
    while (state > 0 && DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(pollInterval);
    }
  }
}

/// The most recent failed sidecar-write batch. A photo's marks hit the DB (and
/// the grid) instantly, then mirror to its `.xmp`; when that write fails (a
/// read-only volume, a full disk, a removed drive) the count surfaces here —
/// with a monotonic `seq` so two identical-sized failures each still notify —
/// and the page warns instead of the failure being silently invisible.
@Riverpod(keepAlive: true)
class SidecarWriteError extends _$SidecarWriteError {
  @override
  ({int seq, int count}) build() => (seq: 0, count: 0);

  /// Records that [count] photos failed to write their sidecar.
  void report(int count) {
    if (count <= 0) return;
    state = (seq: state.seq + 1, count: count);
  }
}

/// Keeps the read model and XMP sidecars in sync (C1/LR interop). Reports write
/// progress to [SidecarSync] so the UI can show "Syncing N…", and write
/// failures to [SidecarWriteError] so the page can warn.
@Riverpod(keepAlive: true)
MetadataRepository metadataRepository(Ref ref) => MetadataRepository(
  ref.watch(appDatabaseProvider),
  onSync: ref.read(sidecarSyncProvider.notifier).add,
  onWriteError: ref.read(sidecarWriteErrorProvider.notifier).report,
  embedInJpeg: () => ref.read(embedXmpInJpegProvider),
  darktableSidecars: () => ref.read(darktableSidecarsProvider),
);

/// Repository that imports folders into the read model.
@Riverpod(keepAlive: true)
LibraryRepository libraryRepository(Ref ref) => LibraryRepository(
  ref.watch(appDatabaseProvider),
  metadata: ref.watch(metadataRepositoryProvider),
  onScan: ref.read(darktableIndexProvider.notifier).scan,
);

/// Persistent isolate pool that extracts thumbnails (RAW + bitmap), keeping
/// libraw loaded once per worker. Disposed with the app.
@Riverpod(keepAlive: true)
PreviewPool previewPool(Ref ref) {
  final pool = PreviewPool();
  ref.onDispose(pool.dispose);
  return pool;
}

/// The active performance settings (thumbnail px + RAM cache budget).
/// Overridden in main() with the user's chosen preset; the default resolves the
/// recommended preset for this machine, so tests run without an override.
final performanceSettingsProvider = Provider<PerformanceSettings>(
  (ref) => resolvePerformance(
    recommendedPreset(totalBytes: totalPhysicalMemoryBytes()),
    totalBytes: totalPhysicalMemoryBytes(),
  ),
);

/// Two-tier on-disk preview cache wrapping the pool (decode-once). Pruned to
/// the disk budget on creation (startup) so it can't fill the disk over time.
/// Thumbnail resolution + RAM budget come from the active performance preset.
@Riverpod(keepAlive: true)
PreviewCache previewCache(Ref ref) {
  final perf = ref.watch(performanceSettingsProvider);
  final cache = PreviewCache(
    extractor: ref.watch(previewPoolProvider),
    thumbLongEdge: perf.thumbLongEdge,
    // Loupe previews scale to the sharpest connected display so a full-screen
    // loupe stays pixel-perfect on 4K/5K/Retina (fixed 2048px looked soft).
    loupeLongEdge: loupeLongEdgeForDisplays(
      PlatformDispatcher.instance.displays.map((d) => d.size),
    ),
    ramBudgetBytes: perf.ramBudgetBytes,
  );
  unawaited(cache.pruneToBudget());
  return cache;
}

/// Startup seed for [GridCellWidth] — the value persisted last session,
/// overridden in `main()` (default [GridCellWidth.fallback] on first run).
@Riverpod(keepAlive: true)
double gridCellWidthSeed(Ref ref) => GridCellWidth.fallback;

/// Target grid cell width in logical pixels, driven by the toolbar size slider.
/// Only changes how big thumbnails are *drawn* — the cached source stays 512px,
/// so resizing never re-extracts (Photo-Mechanic-style; §7). The size is
/// remembered globally: seeded from the last session and saved (debounced) on
/// change, so the next launch opens at the same zoom.
@Riverpod(keepAlive: true)
class GridCellWidth extends _$GridCellWidth {
  /// Smallest cell width the slider allows.
  static const double min = 120;

  /// Largest cell width the slider allows. The 1024px cached source stays sharp
  /// up to ~512 logical px on a 2× display.
  static const double max = 520;

  /// Default when nothing was saved yet.
  static const double fallback = 200;

  Timer? _saveDebounce;

  @override
  double build() {
    ref.onDispose(() => _saveDebounce?.cancel());
    return ref.watch(gridCellWidthSeedProvider).clamp(min, max);
  }

  /// Sets the target cell width (clamped to [[min], [max]]) and persists it
  /// globally, debounced so dragging the slider doesn't thrash the file.
  void set(double width) {
    state = width.clamp(min, max);
    _saveDebounce?.cancel();
    _saveDebounce = Timer(const Duration(milliseconds: 400), () {
      final saved = state;
      unawaited(updateSettings((s) => s.setGridCellWidth(saved)));
    });
  }
}

/// Startup seed for [TooltipsEnabled] — the value persisted last session,
/// overridden in `main()` (default true on first run / tests).
@Riverpod(keepAlive: true)
bool tooltipsEnabledSeed(Ref ref) => true;

/// Whether button tooltips are shown app-wide (Settings → Interface). Applies
/// immediately (the app wraps its UI in `TooltipVisibility`) and is persisted.
@Riverpod(keepAlive: true)
class TooltipsEnabled extends _$TooltipsEnabled {
  @override
  bool build() => ref.watch(tooltipsEnabledSeedProvider);

  /// Shows or hides tooltips and remembers the choice.
  // ignore: avoid_positional_boolean_parameters — simple flag setter.
  void set(bool value) {
    state = value;
    unawaited(updateSettings((s) => s.setShowTooltips(value)));
  }
}

/// Startup seed for [AutoAdvanceAfterMark] — the value persisted last session,
/// overridden in `main()` (default false on first run / tests).
@Riverpod(keepAlive: true)
bool autoAdvanceAfterMarkSeed(Ref ref) => false;

/// Whether marking a single photo advances focus to the next one,
/// Photo-Mechanic style (Settings → Interface). Read in the keyboard handler;
/// persisted.
@Riverpod(keepAlive: true)
class AutoAdvanceAfterMark extends _$AutoAdvanceAfterMark {
  @override
  bool build() => ref.watch(autoAdvanceAfterMarkSeedProvider);

  /// Turns auto-advance on or off and remembers the choice.
  // ignore: avoid_positional_boolean_parameters — simple flag setter.
  void set(bool value) {
    state = value;
    unawaited(updateSettings((s) => s.setAutoAdvanceAfterMark(value)));
  }
}

/// Startup seed for [PropagateMarksToStack].
@Riverpod(keepAlive: true)
bool propagateMarksToStackSeed(Ref ref) => false;

/// Whether marking a photo also marks the rest of its exposure bracket
/// (Settings → Interface). Read by [CullController]; persisted.
@Riverpod(keepAlive: true)
class PropagateMarksToStack extends _$PropagateMarksToStack {
  @override
  bool build() => ref.watch(propagateMarksToStackSeedProvider);

  /// Turns bracket mark-propagation on or off and remembers the choice.
  // ignore: avoid_positional_boolean_parameters — simple flag setter.
  void set(bool value) {
    state = value;
    unawaited(updateSettings((s) => s.setPropagateMarksToStack(value)));
  }
}

/// Startup seed for [PropagateMarksToPair].
@Riverpod(keepAlive: true)
bool propagateMarksToPairSeed(Ref ref) => false;

/// Whether marking a photo also marks the other file of its RAW+JPEG pair
/// (Settings → RAW+JPEG pairs, GitHub #12). Read by [CullController];
/// persisted.
@Riverpod(keepAlive: true)
class PropagateMarksToPair extends _$PropagateMarksToPair {
  @override
  bool build() => ref.watch(propagateMarksToPairSeedProvider);

  /// Turns pair mark-propagation on or off and remembers the choice.
  // ignore: avoid_positional_boolean_parameters — simple flag setter.
  void set(bool value) {
    state = value;
    unawaited(updateSettings((s) => s.setPropagateMarksToPair(value)));
  }
}

/// Startup seed for [EmbedXmpInJpeg].
@Riverpod(keepAlive: true)
bool embedXmpInJpegSeed(Ref ref) => false;

/// Whether marks are also written into JPEG files as embedded XMP, so
/// Lightroom Classic sees them (it ignores sidecars for JPEGs, GitHub #32).
/// Read by [MetadataRepository] on every write; persisted. Default off.
@Riverpod(keepAlive: true)
class EmbedXmpInJpeg extends _$EmbedXmpInJpeg {
  @override
  bool build() => ref.watch(embedXmpInJpegSeedProvider);

  /// Turns JPEG embedding on or off and remembers the choice.
  // ignore: avoid_positional_boolean_parameters — simple flag setter.
  void set(bool value) {
    state = value;
    unawaited(updateSettings((s) => s.setEmbedXmpInJpeg(value)));
  }
}

/// Startup seed for [DarktableSidecars].
@Riverpod(keepAlive: true)
bool darktableSidecarsSeed(Ref ref) => false;

/// Whether sidecars follow darktable's conventions (per-file `DSC1.ARW.xmp`,
/// reject as rating -1, darktable colour labels) instead of Lightroom's and
/// Capture One's (GitHub #35). Read by [MetadataRepository] on every read and
/// write; persisted. Default off.
@Riverpod(keepAlive: true)
class DarktableSidecars extends _$DarktableSidecars {
  @override
  bool build() => ref.watch(darktableSidecarsSeedProvider);

  /// Turns darktable sidecars on or off and remembers the choice.
  // ignore: avoid_positional_boolean_parameters — simple flag setter.
  void set(bool value) {
    state = value;
    unawaited(updateSettings((s) => s.setDarktableSidecars(value)));
  }
}

/// Startup seed for [AutoExpandBracketsOnSelect].
@Riverpod(keepAlive: true)
bool autoExpandBracketsOnSelectSeed(Ref ref) => false;

/// Whether pulling client picks in auto-expands the selection to each pick's
/// exposure bracket (Settings → Interface). Read by the page; persisted.
@Riverpod(keepAlive: true)
class AutoExpandBracketsOnSelect extends _$AutoExpandBracketsOnSelect {
  @override
  bool build() => ref.watch(autoExpandBracketsOnSelectSeedProvider);

  /// Turns auto-expand-on-select on or off and remembers the choice.
  // ignore: avoid_positional_boolean_parameters — simple flag setter.
  void set(bool value) {
    state = value;
    unawaited(updateSettings((s) => s.setAutoExpandBracketsOnSelect(value)));
  }
}

/// Startup seed for [ShortcutsHintSeen]. **Defaults to true (already seen)** so
/// the first-run cheat sheet only ever fires on a real launch, where `main()`
/// overrides it with the persisted flag — widget tests, which don't override
/// it, never get a surprise dialog popped over the page.
@Riverpod(keepAlive: true)
bool shortcutsHintSeenSeed(Ref ref) => true;

/// Whether the first-run keyboard cheat sheet has already been shown. The cull
/// page pops the sheet once when this is false, then calls [ShortcutsHintSeen.
/// markSeen] to persist it so it never shows again.
@Riverpod(keepAlive: true)
class ShortcutsHintSeen extends _$ShortcutsHintSeen {
  @override
  bool build() => ref.watch(shortcutsHintSeenSeedProvider);

  /// Marks the cheat sheet as seen and remembers it (idempotent).
  void markSeen() {
    if (state) return;
    state = true;
    unawaited(updateSettings((s) => s.setHasSeenShortcutsHint(true)));
  }
}

/// Startup seed for [MarkConfirmationEnabled]. **Defaults to false** so the
/// loupe's hide-timer never fires unbidden in widget tests; `main()` overrides
/// it with the persisted flag (true by default), so production is on.
@Riverpod(keepAlive: true)
bool markConfirmationEnabledSeed(Ref ref) => false;

/// Whether the loupe flashes an ephemeral mark-confirmation HUD (Settings →
/// Interface). Read live by the loupe; persisted.
@Riverpod(keepAlive: true)
class MarkConfirmationEnabled extends _$MarkConfirmationEnabled {
  @override
  bool build() => ref.watch(markConfirmationEnabledSeedProvider);

  /// Turns the confirmation overlay on or off and remembers the choice.
  // ignore: avoid_positional_boolean_parameters — simple flag setter.
  void set(bool value) {
    state = value;
    unawaited(updateSettings((s) => s.setMarkConfirmationOverlay(value)));
  }
}

/// Startup seed for [FilmstripVisible]. **Defaults to false** so the loupe's
/// filmstrip (and its scroll-into-view animation) never fires unbidden in
/// widget tests; `main()` overrides it with the persisted flag (true by
/// default), so production shows the strip.
@Riverpod(keepAlive: true)
bool filmstripVisibleSeed(Ref ref) => false;

/// Whether the loupe shows its thumbnail filmstrip. Toggled from the loupe;
/// persisted.
@Riverpod(keepAlive: true)
class FilmstripVisible extends _$FilmstripVisible {
  @override
  bool build() => ref.watch(filmstripVisibleSeedProvider);

  /// Shows or hides the filmstrip and remembers the choice.
  // ignore: avoid_positional_boolean_parameters — simple flag setter.
  void set(bool value) {
    state = value;
    unawaited(updateSettings((s) => s.setFilmstripVisible(value)));
  }
}

/// Startup seed for [FilmstripPositionSetting] — the persisted choice,
/// overridden in `main()` (bottom on first run / in tests).
@Riverpod(keepAlive: true)
FilmstripPosition filmstripPositionSeed(Ref ref) => FilmstripPosition.bottom;

/// Where the loupe docks its filmstrip (GitHub #19). Chosen in Settings;
/// persisted.
@Riverpod(keepAlive: true)
class FilmstripPositionSetting extends _$FilmstripPositionSetting {
  @override
  FilmstripPosition build() => ref.watch(filmstripPositionSeedProvider);

  /// Moves the filmstrip and remembers the choice.
  void set(FilmstripPosition value) {
    state = value;
    unawaited(updateSettings((s) => s.setFilmstripPosition(value)));
  }
}

/// Interface theme loaded at startup.
@Riverpod(keepAlive: true)
ThemeMode themeModeSeed(Ref ref) => ThemeMode.dark;

/// Interface theme, applied as soon as Settings closes.
@Riverpod(keepAlive: true)
class ThemeModeSetting extends _$ThemeModeSetting {
  @override
  ThemeMode build() => ref.watch(themeModeSeedProvider);

  /// Updates and remembers the theme.
  void set(ThemeMode value) {
    if (value == state) return;
    state = value;
    unawaited(updateSettings((s) => s.setThemeMode(value)));
  }
}

/// Photo surround loaded at startup.
@Riverpod(keepAlive: true)
PhotoBackground photoBackgroundSeed(Ref ref) => PhotoBackground.standard;

/// Shared by the grid, loupe and comparison view.
@Riverpod(keepAlive: true)
class PhotoBackgroundSetting extends _$PhotoBackgroundSetting {
  @override
  PhotoBackground build() => ref.watch(photoBackgroundSeedProvider);

  /// Update immediately. A rapid sequence of key presses can finish loading
  /// settings out of order, so skip saves superseded by a newer shade.
  void set(PhotoBackground value) {
    if (value == state) return;
    state = value;
    unawaited(
      updateSettings((s) {
        if (ref.mounted && state == value) return s.setPhotoBackground(value);
      }),
    );
  }
}

/// Startup seed for [AppLanguageSetting] — the persisted choice, overridden in
/// `main()` ([AppLanguage.system] on first run / in tests).
@Riverpod(keepAlive: true)
AppLanguage appLanguageSeed(Ref ref) => AppLanguage.system;

/// The active UI language preference. Chosen in Settings; persisted and applied
/// live by `CullimingoApp`.
@Riverpod(keepAlive: true)
class AppLanguageSetting extends _$AppLanguageSetting {
  @override
  AppLanguage build() => ref.watch(appLanguageSeedProvider);

  /// Switches the UI language and remembers the choice.
  void set(AppLanguage value) {
    state = value;
    unawaited(updateSettings((s) => s.setLanguage(value)));
  }
}

/// Startup seed for [LoupeHistogramVisible] — the value persisted last
/// session, overridden in `main()` (default false on first run / tests).
@Riverpod(keepAlive: true)
bool loupeHistogramVisibleSeed(Ref ref) => false;

/// Whether the loupe shows the RGB histogram panel. Sticky: once turned on it
/// stays on across photos, loupe sessions and relaunches until turned off
/// again (like the filmstrip).
@Riverpod(keepAlive: true)
class LoupeHistogramVisible extends _$LoupeHistogramVisible {
  @override
  bool build() => ref.watch(loupeHistogramVisibleSeedProvider);

  /// Flips the histogram panel on/off and remembers the choice.
  void toggle() {
    final value = !state;
    state = value;
    unawaited(updateSettings((s) => s.setLoupeHistogram(value)));
  }
}

/// Startup seed for [LoupeClippingVisible].
@Riverpod(keepAlive: true)
bool loupeClippingVisibleSeed(Ref ref) => false;

/// Whether the loupe tints blown highlights (red) and crushed shadows (blue)
/// over the photo. Sticky: stays on until toggled off; persisted.
@Riverpod(keepAlive: true)
class LoupeClippingVisible extends _$LoupeClippingVisible {
  @override
  bool build() => ref.watch(loupeClippingVisibleSeedProvider);

  /// Flips the clipping-warning overlay on/off and remembers the choice.
  void toggle() {
    final value = !state;
    state = value;
    unawaited(updateSettings((s) => s.setLoupeClipping(value)));
  }
}

/// Startup seed for [LoupeFocusPeakingVisible].
@Riverpod(keepAlive: true)
bool loupeFocusPeakingVisibleSeed(Ref ref) => false;

/// Whether the loupe overlays a focus-peaking edge map over the photo (pure
/// gradient-magnitude signal processing, not AI). Sticky: stays on until
/// toggled off; persisted.
@Riverpod(keepAlive: true)
class LoupeFocusPeakingVisible extends _$LoupeFocusPeakingVisible {
  @override
  bool build() => ref.watch(loupeFocusPeakingVisibleSeedProvider);

  /// Flips the focus-peaking overlay on/off and remembers the choice.
  void toggle() {
    final value = !state;
    state = value;
    unawaited(updateSettings((s) => s.setLoupeFocusPeaking(value)));
  }
}

/// Startup seed for [AutoOpenImportOnCardInsert]. **Defaults to false** so a
/// widget test never pops the ingest dialog unbidden; `main()` overrides it
/// with the persisted flag (true by default), so production auto-opens.
@Riverpod(keepAlive: true)
bool autoOpenImportOnCardInsertSeed(Ref ref) => false;

/// Whether inserting a memory card opens the Import dialog directly instead
/// of only offering a notice (Settings → General → Ingest). Persisted.
@Riverpod(keepAlive: true)
class AutoOpenImportOnCardInsert extends _$AutoOpenImportOnCardInsert {
  @override
  bool build() => ref.watch(autoOpenImportOnCardInsertSeedProvider);

  /// Turns auto-open-on-card-insert on or off and remembers the choice.
  // ignore: avoid_positional_boolean_parameters — simple flag setter.
  void set(bool value) {
    state = value;
    unawaited(updateSettings((s) => s.setAutoOpenImportOnCardInsert(value)));
  }
}

/// Startup seed for [RecentFolders] — the paths persisted last session,
/// overridden in `main()` (empty on first run / tests).
@Riverpod(keepAlive: true)
List<String> recentFoldersSeed(Ref ref) => const [];

/// The recently-opened folders (most-recent-first) behind the "Open recent"
/// menu. Updated whenever a folder is opened; persisted.
@Riverpod(keepAlive: true)
class RecentFolders extends _$RecentFolders {
  @override
  List<String> build() => ref.watch(recentFoldersSeedProvider);

  /// Promotes [path] to the front (dedup + capped) and remembers the list.
  void add(String path) {
    final next = promoteRecentFolder(state, path);
    if (listEquals(next, state)) return;
    state = next;
    unawaited(updateSettings((s) => s.setRecentFolders(next)));
  }

  /// Drops [path] from the list (e.g. a folder that no longer exists).
  void remove(String path) {
    if (!state.contains(path)) return;
    state = [
      for (final p in state)
        if (p != path) p,
    ];
    final next = state;
    unawaited(updateSettings((s) => s.setRecentFolders(next)));
  }
}

/// A mark just applied in the loupe, for the ephemeral confirmation HUD.
/// Emitted by the mark action (keyboard or toolbar), not derived from the shown
/// photo — so the flash still fires when auto-advance has already blitted on.
/// [seq] bumps on every push so re-applying the same mark re-triggers it.
class LoupeMarkSignal {
  /// Creates a signal for exactly one applied mark dimension.
  const LoupeMarkSignal({
    required this.seq,
    this.rating,
    this.flag,
    this.color,
  });

  /// Monotonic id so identical repeats still register as a new flash.
  final int seq;

  /// The applied rating (0 = cleared), or null when this isn't a rating.
  final int? rating;

  /// The applied pick/reject flag, or null when this isn't a flag.
  final PickFlag? flag;

  /// The applied colour label, or null when this isn't a colour.
  final ColorLabel? color;
}

/// Signals the loupe's mark-confirmation HUD. The loupe listens; the keyboard
/// handler and loupe toolbar push here when a mark is applied in the loupe.
@Riverpod(keepAlive: true)
class LoupeMarkFlash extends _$LoupeMarkFlash {
  int _seq = 0;

  @override
  LoupeMarkSignal? build() => null;

  /// Flashes a rating (0 = cleared).
  void rating(int value) => state = LoupeMarkSignal(seq: ++_seq, rating: value);

  /// Flashes a pick/reject flag.
  void flag(PickFlag value) =>
      state = LoupeMarkSignal(seq: ++_seq, flag: value);

  /// Flashes a colour label.
  void color(ColorLabel value) =>
      state = LoupeMarkSignal(seq: ++_seq, color: value);
}

/// Asks the open loupe to toggle between Fit and 100% (the zoom-toggle key).
/// The keyboard is owned by the cull page, so it bumps this counter and the
/// loupe — which knows the pointer and the image size — does the zooming.
@Riverpod(keepAlive: true)
class LoupeZoomToggle extends _$LoupeZoomToggle {
  @override
  int build() => 0;

  /// Requests one Fit ↔ 100% toggle.
  void toggle() => state++;
}

/// Asks the open loupe for a stepped zoom (GitHub #24): Fit when `factor` is
/// null, else that multiple of true 1:1 (`0.5` / `1` / `2`). Like
/// [LoupeZoomToggle], the keyboard lives on the cull page and the loupe —
/// which knows the pointer and the image — does the zooming; `seq` makes a
/// repeated press of the same step a new request.
typedef LoupeZoomStepRequest = ({int seq, double? factor});

/// The latest stepped-zoom request; see [LoupeZoomStepRequest].
@Riverpod(keepAlive: true)
class LoupeZoomStep extends _$LoupeZoomStep {
  @override
  LoupeZoomStepRequest build() => (seq: 0, factor: null);

  /// Requests Fit ([factor] null) or [factor] × true 1:1.
  void request(double? factor) => state = (seq: state.seq + 1, factor: factor);
}

/// Startup seed for [CullShortcuts] — persisted overrides from last session,
/// overridden in `main()` (empty = all defaults, on first run / tests).
@Riverpod(keepAlive: true)
Map<String, int> cullShortcutsSeed(Ref ref) => const {};

/// The resolved cull keymap (defaults + user rebindings), used by the grid key
/// handler and the shortcuts UI. Rebinding applies immediately and persists.
@Riverpod(keepAlive: true)
class CullShortcutsController extends _$CullShortcutsController {
  @override
  CullShortcuts build() =>
      CullShortcuts.fromOverrides(ref.watch(cullShortcutsSeedProvider));

  /// Rebinds [action] to [key] (caller has already checked it's assignable and
  /// resolved any conflict) and persists the change.
  void rebind(CullAction action, LogicalKeyboardKey key) {
    state = state.withBinding(action, key);
    _persist();
  }

  /// Restores every action to its default key.
  void resetDefaults() {
    state = CullShortcuts.defaults();
    _persist();
  }

  void _persist() {
    final overrides = state.toOverrides();
    unawaited(updateSettings((s) => s.setShortcutOverrides(overrides)));
  }
}

/// Persisted loupe zoom — the *mode* (Fit / 100% / custom) plus the custom
/// scale. Kept alive so the choice carries across photo navigation and loupe
/// close/reopen. We store the mode, not a raw scale, because the absolute scale
/// that means "100%" differs per photo and viewport — restoring the number
/// would land on the wrong zoom (see [LoupeZoom.scaleForMode]).
@Riverpod(keepAlive: true)
class LoupeZoomLevel extends _$LoupeZoomLevel {
  @override
  ({LoupeZoomMode mode, double customScale}) build() =>
      (mode: LoupeZoomMode.fit, customScale: 1);

  /// Records the current zoom [mode]; [customScale] is kept for
  /// [LoupeZoomMode.custom] so a dialled-in zoom restores exactly.
  void set(LoupeZoomMode mode, double customScale) => state = (
    mode: mode,
    customScale: mode == LoupeZoomMode.custom ? customScale : state.customScale,
  );
}

/// One open folder in the workspace — a Photo-Mechanic-style tab. Carries its
/// own view state ([selection]/[filter]) so switching tabs restores where you
/// were. The page saves the live state into the active tab before switching and
/// restores the incoming tab's afterwards.
class CullTab {
  /// Creates a tab.
  const CullTab({
    required this.importId,
    required this.sourcePath,
    required this.label,
    this.selection = const CullSelection(),
    this.filter = const PhotoFilter(),
    this.sort = const PhotoSort(),
    this.scrollOffset = 0,
  });

  /// The import (folder) shown in this tab.
  final int importId;

  /// Absolute path of the folder (for ejection/deletion detection).
  final String sourcePath;

  /// Short display label (folder name).
  final String label;

  /// Saved focus/selection for this tab.
  final CullSelection selection;

  /// Saved grid filter for this tab.
  final PhotoFilter filter;

  /// Saved grid sort order for this tab.
  final PhotoSort sort;

  /// Saved grid scroll offset, restored on switch so each tab reopens where you
  /// left it (and a fresh tab starts at the top).
  final double scrollOffset;

  /// Returns a copy with the given fields replaced.
  CullTab copyWith({
    CullSelection? selection,
    PhotoFilter? filter,
    PhotoSort? sort,
    double? scrollOffset,
  }) => CullTab(
    importId: importId,
    sourcePath: sourcePath,
    label: label,
    selection: selection ?? this.selection,
    filter: filter ?? this.filter,
    sort: sort ?? this.sort,
    scrollOffset: scrollOffset ?? this.scrollOffset,
  );
}

/// The open tabs plus which one is active.
class WorkspaceState {
  /// Creates a workspace state.
  const WorkspaceState({this.tabs = const [], this.activeIndex = 0});

  /// The open tabs, in bar order.
  final List<CullTab> tabs;

  /// Index of the active tab in [tabs] (ignored when [tabs] is empty).
  final int activeIndex;

  /// The active tab, or `null` when nothing is open.
  CullTab? get active =>
      (tabs.isEmpty || activeIndex >= tabs.length) ? null : tabs[activeIndex];
}

/// Holds the open folders as tabs. Deliberately "dumb" — it never reaches into
/// the live [CullController]/filter providers; the page orchestrates saving and
/// restoring per-tab view state around [activate]/[openImport]/[close].
@Riverpod(keepAlive: true)
class Workspace extends _$Workspace {
  @override
  WorkspaceState build() => const WorkspaceState();

  /// Opens [importId] as a tab: activates an existing tab for it, or appends a
  /// new one and activates that. Returns the (now active) tab's index.
  int openImport({
    required int importId,
    required String sourcePath,
    required String label,
  }) {
    final existing = state.tabs.indexWhere((t) => t.importId == importId);
    if (existing >= 0) {
      state = WorkspaceState(tabs: state.tabs, activeIndex: existing);
      return existing;
    }
    final tabs = [
      ...state.tabs,
      CullTab(
        importId: importId,
        sourcePath: sourcePath,
        label: label,
        sort: ref.read(defaultSortProvider),
      ),
    ];
    state = WorkspaceState(tabs: tabs, activeIndex: tabs.length - 1);
    return tabs.length - 1;
  }

  /// Makes the tab at [index] active.
  void activate(int index) {
    if (index < 0 || index >= state.tabs.length) return;
    state = WorkspaceState(tabs: state.tabs, activeIndex: index);
  }

  /// Stores the live view state into the active tab (call before switching).
  void saveActive({
    required CullSelection selection,
    required PhotoFilter filter,
    required PhotoSort sort,
    required double scrollOffset,
  }) {
    final tab = state.active;
    if (tab == null) return;
    final tabs = [...state.tabs];
    tabs[state.activeIndex] = tab.copyWith(
      selection: selection,
      filter: filter,
      sort: sort,
      scrollOffset: scrollOffset,
    );
    state = WorkspaceState(tabs: tabs, activeIndex: state.activeIndex);
  }

  /// Closes the tab at [index], keeping a sensible neighbour active.
  void close(int index) {
    if (index < 0 || index >= state.tabs.length) return;
    final tabs = [...state.tabs]..removeAt(index);
    final active = state.activeIndex > index
        ? state.activeIndex - 1
        : state.activeIndex.clamp(0, tabs.isEmpty ? 0 : tabs.length - 1);
    state = WorkspaceState(tabs: tabs, activeIndex: active);
  }

  /// Closes every tab (e.g. the active folder vanished).
  void clear() => state = const WorkspaceState();
}

/// Whether the grid includes the photos in sub-folders of the open folder
/// (the toolbar toggle; on by default, not persisted). A view filter: turning
/// it off hides the sub-folder photos without deleting their rows, which a
/// subfolder tab may still show.
@Riverpod(keepAlive: true)
class IncludeSubfolders extends _$IncludeSubfolders {
  @override
  bool build() => true;

  /// Turns sub-folders on or off.
  // ignore: avoid_positional_boolean_parameters, use_setters_to_change_properties — mirrors the other flag notifiers.
  void set(bool value) => state = value;
}

/// The currently open import (folder), derived from the active tab, or `null`
/// before any folder is opened.
@Riverpod(keepAlive: true)
int? currentImport(Ref ref) => ref.watch(workspaceProvider).active?.importId;

/// Reactive list of photos for the open import (empty when none is open).
///
/// Written as a classic [StreamProvider] rather than codegen: the generator
/// can't convert the drift-generated `Photo` type (it lives in a `part` file)
/// and throws InvalidTypeException. Mixing both provider styles is supported.
final photosProvider = StreamProvider<List<Photo>>((ref) {
  final importId = ref.watch(currentImportProvider);
  if (importId == null) return Stream.value(const []);
  return ref
      .watch(libraryRepositoryProvider)
      .watchImport(importId, recursive: ref.watch(includeSubfoldersProvider));
}, name: 'photos');

/// The saved selections for the open import (empty when none is open). Classic
/// provider because it exposes the drift-generated `SavedSelection` type.
final savedSelectionsProvider = StreamProvider<List<SavedSelection>>((ref) {
  final importId = ref.watch(currentImportProvider);
  if (importId == null) return Stream.value(const []);
  return ref.watch(appDatabaseProvider).watchSavedSelections(importId);
});

/// Whether the preview providers retry a transient null. **Defaults to false**
/// so the retry's back-off timers never linger in widget tests (which render
/// the grid with a stub cache that always misses); `main()` overrides it to
/// true so production actually retries. A plain seed provider — there's nothing
/// to toggle at runtime.
@Riverpod(keepAlive: true)
bool previewRetryEnabled(Ref ref) => false;

/// Decoded preview bytes for [path]. Auto-dispose: when the cell scrolls
/// off-screen the provider is disposed, which cancels the still-queued pool job
/// so the visible cells jump ahead (`BUILD_PLAN.md` §2).
///
/// Retries a *transient* null (a cold Dropbox/network file that tripped the
/// pool's watchdog before it hydrated) so the cell doesn't stay blank forever
/// after a later pass fills the cache — see [retryPreview].
@riverpod
Future<Uint8List?> thumbnail(Ref ref, String path) {
  final cancel = CancelToken();
  ref.onDispose(cancel.cancel);
  final cache = ref.watch(previewCacheProvider);
  final retry = ref.watch(previewRetryEnabledProvider);
  return retryPreview(
    () => cache.thumbnail(path, cancel: cancel),
    isCancelled: () => cancel.isCancelled,
    retryable: retry && !isVideoPath(path),
  );
}

/// Screen-res loupe preview bytes for [path] (scaled to the display's pixel
/// long edge), for the fullscreen loupe view. Auto-dispose: closing the loupe
/// (or blitting past a neighbour) cancels the still-queued pool job so the
/// photo on screen renders first.
@riverpod
Future<Uint8List?> loupePreview(Ref ref, String path) {
  final cancel = CancelToken();
  ref.onDispose(cancel.cancel);
  final cache = ref.watch(previewCacheProvider);
  final retry = ref.watch(previewRetryEnabledProvider);
  return retryPreview(
    () => cache.get(path, PreviewTier.loupe, cancel: cancel),
    isCancelled: () => cancel.isCancelled,
    retryable: retry && !isVideoPath(path),
  );
}

/// Full-resolution source bytes for [path] — the original bitmap or a RAW's
/// full embedded JPEG — loaded lazily only when the loupe zooms in, so 100% is
/// true 1:1 pixel-peeping instead of an upscaled preview. Auto-dispose: leaving
/// the photo (or the loupe) cancels the pending decode.
@riverpod
Future<Uint8List?> loupeFullPreview(Ref ref, String path) {
  final cancel = CancelToken();
  ref.onDispose(cancel.cancel);
  final cache = ref.watch(previewCacheProvider);
  final retry = ref.watch(previewRetryEnabledProvider);
  return retryPreview(
    () => cache.get(path, PreviewTier.full, cancel: cancel),
    isCancelled: () => cancel.isCancelled,
    retryable: retry && !isVideoPath(path),
  );
}

/// Keyboard focus + multi-selection for the grid.
class CullSelection {
  /// Creates a selection state.
  const CullSelection({
    this.focusedId,
    this.anchorId,
    this.selectedIds = const {},
  });

  /// The id of the focused photo, or `null` when nothing is focused.
  final int? focusedId;

  /// Anchor for Shift-range selection — the last single click / toggle.
  final int? anchorId;

  /// Ids of photos in the current selection.
  final Set<int> selectedIds;

  /// The ids cull marks should apply to: the selection when the focused photo
  /// is part of it, otherwise the focused photo alone. So a single click or
  /// keyboard navigation marks one photo, while a built-up selection marks all.
  Set<int> get markTargets {
    if (selectedIds.isNotEmpty &&
        focusedId != null &&
        selectedIds.contains(focusedId)) {
      return selectedIds;
    }
    return {?focusedId};
  }

  /// Returns a copy with the given fields replaced.
  CullSelection copyWith({
    int? focusedId,
    int? anchorId,
    Set<int>? selectedIds,
  }) => CullSelection(
    focusedId: focusedId ?? this.focusedId,
    anchorId: anchorId ?? this.anchorId,
    selectedIds: selectedIds ?? this.selectedIds,
  );
}

/// Owns grid focus/selection and writes cull marks straight to the read model
/// (the reactive `photos` stream reflects them immediately).
///
/// keepAlive: focus/selection is session state, and it must survive the async
/// gaps inside a mark write (DB + sidecar) without the Ref being disposed.
@Riverpod(keepAlive: true)
class CullController extends _$CullController {
  @override
  CullSelection build() => const CullSelection();

  AppDatabase get _db => ref.read(appDatabaseProvider);
  MetadataRepository get _meta => ref.read(metadataRepositoryProvider);

  // Session-wide undo/redo for mark changes (rating/flag/colour/rotation).
  // Lives on the notifier (keepAlive) so it survives tab switches; batch
  // operations are recorded as one entry, so one ⌘Z takes back the whole batch.
  final UndoHistory _history = UndoHistory();

  /// The keywords last saved in the keyword editor, offered for the next
  /// photo without any (GitHub #45). Shared by all tabs, gone on quit.
  List<String> lastKeywords = const [];

  /// Replaces the whole focus/selection state — used to restore a tab's saved
  /// view when switching tabs.
  // ignore: use_setters_to_change_properties
  void restore(CullSelection selection) => state = selection;

  /// Moves keyboard focus to [photoId] (cursor only — leaves the selection so
  /// you can navigate within or away from a built-up selection). The anchor
  /// follows focus so a later Shift-range starts from here.
  void focus(int photoId) =>
      state = state.copyWith(focusedId: photoId, anchorId: photoId);

  /// Selects only [photoId] (plain click): the selection becomes this photo,
  /// which also becomes the focus and the Shift-range anchor.
  void selectOnly(int photoId) => state = state.copyWith(
    focusedId: photoId,
    anchorId: photoId,
    selectedIds: {photoId},
  );

  // A plain click that lands inside a multi-selection can't collapse the
  // selection on pointer-down: a drag-out from that press would then carry only
  // the clicked file, not the whole selection. So the click is remembered here
  // and the collapse waits for pointer-up ([commitPendingCollapse]) — unless
  // the press turns out to be a drag ([notePendingCollapseMove]) or is
  // cancelled ([cancelPendingCollapse]).
  int? _pendingCollapseId;

  // Where the deferred press went down, to measure how far it has travelled.
  Offset? _pendingCollapseOrigin;

  /// How far a press inside a multi-selection may travel before it counts as a
  /// drag-out rather than a click. A click wobbles by a pixel or two; a drag
  /// passes this on its first move.
  static const double _collapseSlop = 4;

  /// Remembers a plain click on [photoId] inside a multi-selection, pressed at
  /// [at]; the collapse to just [photoId] is deferred to
  /// [commitPendingCollapse] so a drag can pre-empt it and keep every selected
  /// file.
  void beginPendingCollapse(int photoId, Offset at) {
    _pendingCollapseId = photoId;
    _pendingCollapseOrigin = at;
  }

  /// Feeds pointer movement at [position] into the deferred collapse: once the
  /// press has travelled past [_collapseSlop] it is a drag-out, not a click, so
  /// the collapse is dropped while the pointer is still down. The drag
  /// session's own cancel can't be relied on for this — the native drag takes
  /// the pointer, and the pointer-up we see would collapse the selection before
  /// the drag ever reports itself.
  void notePendingCollapseMove(Offset position) {
    final origin = _pendingCollapseOrigin;
    if (origin == null) return;
    if ((position - origin).distance > _collapseSlop) cancelPendingCollapse();
  }

  /// Drops any deferred collapse (a drag started, or the press was cancelled),
  /// leaving the multi-selection intact.
  void cancelPendingCollapse() {
    _pendingCollapseId = null;
    _pendingCollapseOrigin = null;
  }

  /// Applies a deferred collapse when [photoId] is released: the press was a
  /// plain click, not the start of a drag, so select only that photo. A no-op
  /// when nothing is pending (a modifier click, a drag, or a click outside), or
  /// when the release lands on a different photo than the press — a drag-out
  /// can end without the pressed cell ever seeing its pointer-up (the native
  /// drag session takes the pointer), and that stale press must not collapse
  /// the selection on the next release somewhere else.
  void commitPendingCollapse(int photoId) {
    if (_pendingCollapseId != photoId) return;
    cancelPendingCollapse();
    selectOnly(photoId);
  }

  /// Adds/removes [photoId] from the selection (Space / ⌘-click) and focuses it.
  void toggleSelect(int photoId) {
    final next = {...state.selectedIds};
    if (!next.add(photoId)) next.remove(photoId);
    state = state.copyWith(
      focusedId: photoId,
      anchorId: photoId,
      selectedIds: next,
    );
  }

  /// Selects the contiguous range between the anchor (or current focus) and
  /// [photoId] over [orderedIds] — the photos as the grid currently shows them
  /// (Shift-click). Focus moves to [photoId]; the anchor stays put.
  void extendSelectionTo(int photoId, List<int> orderedIds) {
    final anchor = state.anchorId ?? state.focusedId ?? photoId;
    final from = orderedIds.indexOf(anchor);
    final to = orderedIds.indexOf(photoId);
    if (from < 0 || to < 0) {
      selectOnly(photoId);
      return;
    }
    final lo = from < to ? from : to;
    final hi = from < to ? to : from;
    state = state.copyWith(
      focusedId: photoId,
      selectedIds: orderedIds.sublist(lo, hi + 1).toSet(),
    );
  }

  /// Drops [removedIds] from focus/selection/anchor after their photos were
  /// deleted, leaving the rest of the selection intact.
  void pruneMissing(Set<int> removedIds) {
    state = CullSelection(
      focusedId: removedIds.contains(state.focusedId) ? null : state.focusedId,
      anchorId: removedIds.contains(state.anchorId) ? null : state.anchorId,
      selectedIds: {
        for (final id in state.selectedIds)
          if (!removedIds.contains(id)) id,
      },
    );
  }

  /// Clears the selection — e.g. a click on empty grid space below the
  /// thumbnails — while leaving the keyboard cursor (focus/anchor) put.
  void clearSelection() => state = state.copyWith(selectedIds: {});

  /// Replaces the selection wholesale (e.g. from an imported Picdrop/CSV list)
  /// and focuses the first selected photo.
  void setSelection(Set<int> ids) {
    state = state.copyWith(
      selectedIds: ids,
      focusedId: ids.isEmpty ? state.focusedId : ids.first,
      anchorId: ids.isEmpty ? state.anchorId : ids.first,
    );
  }

  /// The photos a batch mark applies to: [CullSelection.markTargets], grown to
  /// each target's whole exposure bracket when the propagate-to-stack setting
  /// is on — so rating/flagging the reference frame carries to its ±EV
  /// siblings without an explicit expand — and to each one's RAW+JPEG twin
  /// when the propagate-to-pair setting is on.
  ///
  /// A batch mark only reaches photos the grid shows: selected frames the
  /// active filter hides are left alone (GitHub #28 — a digit pressed with a
  /// forgotten Find selection re-rated hundreds of frames the user couldn't
  /// see). Their own bracket / RAW+JPEG twins still follow, via [_grown].
  Set<int> get _effectiveMarkTargets => _grown(visibleMarkTargets);

  /// [CullSelection.markTargets] minus the photos the active filter hides —
  /// what every selection action (marks, keywords, metadata, export, copy /
  /// move, delete) acts on, and what their counts should say (GitHub #28).
  Set<int> get visibleMarkTargets {
    final targets = state.markTargets;
    if (targets.length <= 1) return targets;
    final shown = {for (final p in ref.read(filteredPhotosProvider)) p.id};
    final hidden = {
      for (final p in ref.read(photosProvider).value ?? const <Photo>[])
        if (!shown.contains(p.id)) p.id,
    };
    return targets.difference(hidden);
  }

  /// [photoId] grown like [_effectiveMarkTargets] — the single-photo (loupe)
  /// counterpart.
  Set<int> _withBracket(int photoId) => _grown({photoId});

  /// [ids] grown to their brackets and RAW+JPEG pairs, per the two settings.
  /// The bracket groups already carry each frame's hidden JPEG twin, so pairs
  /// are folded in last to also catch a JPEG that is itself a bracket member.
  /// [within] pins the groupings to one folder's rows (see [groupingsOf]);
  /// by default the open tab's.
  Set<int> _grown(Set<int> ids, {PhotoGroupings? within}) {
    if (ids.isEmpty) return ids;
    var out = ids;
    if (ref.read(propagateMarksToStackProvider)) {
      final brackets = within == null
          ? ref.read(bracketGroupsProvider)
          : within.brackets;
      out = {for (final id in out) ...brackets.groupOf(id)};
    }
    if (ref.read(propagateMarksToPairProvider)) {
      final pairs = within == null
          ? ref.read(rawJpegPairsProvider)
          : within.pairs;
      out = {for (final id in out) ...pairs.groupOf(id)};
    }
    return out;
  }

  /// Sets [rating] on [photoId] — and its bracket when propagate-to-stack is
  /// on. The loupe's mark path: it ignores the grid selection but honours the
  /// bracket setting like batch marking does.
  Future<void> markRating(int photoId, int rating) =>
      _setRatingAll(_withBracket(photoId), rating);

  /// Sets [flag] on [photoId] (and its bracket; see [markRating]).
  Future<void> markFlag(int photoId, PickFlag flag) =>
      _setFlagAll(_withBracket(photoId), flag);

  /// Sets [label] on [photoId] (and its bracket; see [markRating]).
  Future<void> markColor(int photoId, ColorLabel label) =>
      _setColorAll(_withBracket(photoId), label);

  /// Sets [rating] on every effective mark target (batch marking).
  Future<void> applyRating(int rating) =>
      _setRatingAll(_effectiveMarkTargets, rating);

  /// Sets [flag] on every effective mark target (batch marking).
  Future<void> applyFlag(PickFlag flag) =>
      _setFlagAll(_effectiveMarkTargets, flag);

  /// Sets [label] on every effective mark target (batch marking).
  Future<void> applyColor(ColorLabel label) =>
      _setColorAll(_effectiveMarkTargets, label);

  /// Sets [rating] on exactly [ids], independent of the live selection — the
  /// batch path for pulled ContactSheet marks: one UPDATE, one stream emit,
  /// one sidecar batch (applying pulled marks one by one ran the whole
  /// grid-rebuild pipeline once per photo). With [grow], [ids] are first grown
  /// to their brackets / RAW+JPEG twins per the propagate settings, like a
  /// batch mark — a client only ever saw the normal exposure. [within] pins
  /// that growth to one folder's groupings (a tab switch mid-pull must not
  /// change which frames count as a bracket).
  Future<void> setRatingForIds(
    Set<int> ids,
    int rating, {
    bool grow = false,
    PhotoGroupings? within,
  }) => _setRatingAll(grow ? _grown(ids, within: within) : ids, rating);

  /// Sets [flag] on exactly [ids] (see [setRatingForIds]).
  Future<void> setFlagForIds(
    Set<int> ids,
    PickFlag flag, {
    bool grow = false,
    PhotoGroupings? within,
  }) => _setFlagAll(grow ? _grown(ids, within: within) : ids, flag);

  /// Sets [label] on exactly [ids] (see [setRatingForIds]).
  Future<void> setColorForIds(
    Set<int> ids,
    ColorLabel label, {
    bool grow = false,
    PhotoGroupings? within,
  }) => _setColorAll(grow ? _grown(ids, within: within) : ids, label);

  /// Rotates every effective mark target by [quarterTurnsCW] clockwise
  /// quarter-turns (negative = counter-clockwise). Batch rotate.
  Future<void> applyRotation(int quarterTurnsCW) =>
      _rotateAll(_effectiveMarkTargets.toList(), quarterTurnsCW);

  /// Copies the focused photo's current rating, flag and colour onto every
  /// other frame of its exposure bracket — a one-shot "match the bracket to
  /// this frame", independent of the propagate-to-stack setting. Returns the
  /// number of sibling frames updated (0 = nothing focused / not in a bracket).
  Future<int> applyMarksToBracket() async {
    final sourceId = state.focusedId;
    if (sourceId == null) return 0;
    // groupOf returns just [id] for a non-member, so a lone frame is a no-op.
    final group = ref.read(bracketGroupsProvider).groupOf(sourceId);
    if (group.length < 2) return 0;
    final rows = await _meta.withKeywordLevels(
      await _db.photosByIds([sourceId]),
    );
    if (rows.isEmpty) return 0;
    final source = rows.first;
    final siblings = {...group}..remove(sourceId);
    await _setRatingAll(siblings, source.rating);
    await _setFlagAll(siblings, source.flag);
    await _setColorAll(siblings, source.colorLabel);
    return siblings.length;
  }

  /// The photos stacking and unstacking act on: [visibleMarkTargets] plus the
  /// selected frames a shown cell stands for, namely the siblings in a
  /// collapsed bracket and the hidden JPEG of a RAW+JPEG pair. Without those a
  /// collapsed stack could only be taken apart after expanding it.
  Set<int> get _stackTargets {
    final shown = visibleMarkTargets;
    final filter = ref.read(photoFilterControllerProvider);
    var cells = shown;
    if (filter.collapseBrackets) {
      final brackets = ref.read(bracketGroupsProvider);
      cells = {for (final id in cells) ...brackets.groupOf(id)};
    }
    if (filter.hideJpegPairs) {
      final pairs = ref.read(rawJpegPairsProvider);
      cells = {
        ...cells,
        for (final id in cells) ...pairs.groupOf(id).where(pairs.isHiddenJpeg),
      };
    }
    return {...shown, ...state.markTargets.intersection(cells)};
  }

  /// Manually stacks every photo in [_stackTargets] into one exposure
  /// bracket, overriding automatic detection (a fresh stack id, mirrored to the
  /// sidecar). Needs ≥ 2 photos; returns the count stacked (0 = nothing done).
  Future<int> stackSelection() async {
    final ids = _stackTargets;
    if (ids.length < 2) return 0;
    await _setStackAll(ids, _newStackId(), stacking: true);
    return ids.length;
  }

  /// Manually removes every photo in [_stackTargets] from any bracket
  /// (the empty-string override — automatic detection won't re-group it).
  /// Returns the count unstacked.
  Future<int> unstackSelection() async {
    final ids = _stackTargets;
    if (ids.isEmpty) return 0;
    await _setStackAll(ids, '', stacking: false);
    return ids.length;
  }

  /// Undoes the most recent mark change (rating/flag/colour/rotation), batch
  /// or single. Returns the undone entry, or `null` when there is nothing to
  /// undo.
  Future<CullUndoEntry?> undoEntry() => _counted(() async {
    // In a transaction, so marks made just before are in the history.
    final entry = await _db.transaction(() async => _history.takeUndo());
    if (entry == null) return null;
    await _revert(entry);
    return entry;
  });

  /// Re-applies the most recently undone mark change. Returns the redone entry,
  /// or `null` when there is nothing to redo.
  Future<CullUndoEntry?> redoEntry() => _counted(() async {
    final entry = await _db.transaction(() async => _history.takeRedo());
    if (entry == null) return null;
    await _reapply(entry);
    return entry;
  });

  /// Undoes the most recent mark change (rating/flag/colour/rotation), batch
  /// or single. Returns a short description for the notice bar ("rating
  /// (3 photos)"), or `null` when there is nothing to undo.
  Future<String?> undo() async => (await undoEntry())?.describe();

  /// Re-applies the most recently undone mark change. Returns its description,
  /// or `null` when there is nothing to redo.
  Future<String?> redo() async => (await redoEntry())?.describe();

  /// Forgets the undo/redo history (call when photos are removed from disk, so
  /// stale entries can't "restore" marks onto reused ids).
  void clearHistory() => _history.clear();

  // Undo/redo apply their DB writes in one transaction (single stream emit)
  // and mirror the sidecars in one batch, like a fresh batch mark.
  Future<void> _revert(CullUndoEntry entry) async {
    switch (entry) {
      case RatingUndoEntry(:final before):
        await _db.transaction(
          () => _db.setRatings(
            _known(entry, MarkField.rating, before, 0, (f) => f.rating),
          ),
        );
        await _meta.writeSidecarsForPhotos(before.keys.toList());
      case FlagUndoEntry(:final before):
        await _db.transaction(
          () => _db.setFlags(
            _known(entry, MarkField.flag, before, PickFlag.none, (f) => f.flag),
          ),
        );
        await _meta.writeSidecarsForPhotos(before.keys.toList());
      case ColorUndoEntry(:final before):
        await _db.transaction(
          () => _db.setColorLabels(
            _known(
              entry,
              MarkField.color,
              before,
              ColorLabel.none,
              (f) => f.color,
            ),
          ),
        );
        await _meta.writeSidecarsForPhotos(before.keys.toList());
      case RotationUndoEntry(:final photoIds, :final quarterTurnsCW):
        for (final id in photoIds) {
          await _rotateOne(id, -quarterTurnsCW);
        }
      case StackUndoEntry(:final before):
        await _db.transaction(
          () => _db.setStackIds(
            _known(entry, MarkField.stack, before, null, (f) => f.stackId),
          ),
        );
        await _meta.writeSidecarsForPhotos(before.keys.toList());
    }
  }

  /// The values in [before], with what the file said for photos whose old
  /// value was not known. Call it in the transaction that stores them, so it
  /// can't run while the files are being read. If they still aren't, the empty
  /// value yields to the file at the next write.
  Map<int, T> _known<T>(
    CullUndoEntry entry,
    MarkField field,
    Map<int, T> before,
    T empty,
    T Function(FileMarks) pick,
  ) {
    _meta.setOwnMark(entry.unread, field, own: false);
    return {
      ...before,
      for (final id in entry.unread)
        id: switch (_meta.fileMarks(id)) {
          final file? => pick(file),
          null => empty,
        },
    };
  }

  Future<void> _reapply(CullUndoEntry entry) async {
    switch (entry) {
      case RatingUndoEntry(:final before, :final after):
        await _db.transaction(() {
          _meta.setOwnMark(entry.unread, MarkField.rating);
          return _db.setRatingAll(before.keys.toList(), after);
        });
        await _meta.writeSidecarsForPhotos(before.keys.toList());
      case FlagUndoEntry(:final before, :final after):
        await _db.transaction(() {
          _meta.setOwnMark(entry.unread, MarkField.flag);
          return _db.setFlagAll(before.keys.toList(), after);
        });
        await _meta.writeSidecarsForPhotos(before.keys.toList());
      case ColorUndoEntry(:final before, :final after):
        await _db.transaction(() {
          _meta.setOwnMark(entry.unread, MarkField.color);
          return _db.setColorLabelAll(before.keys.toList(), after);
        });
        await _meta.writeSidecarsForPhotos(before.keys.toList());
      case RotationUndoEntry(:final photoIds, :final quarterTurnsCW):
        for (final id in photoIds) {
          await _rotateOne(id, quarterTurnsCW);
        }
      case StackUndoEntry(:final before, :final after):
        await _db.transaction(() {
          _meta.setOwnMark(entry.unread, MarkField.stack);
          return _db.setStackIdAll(before.keys.toList(), after);
        });
        await _meta.writeSidecarsForPhotos(before.keys.toList());
    }
  }

  // The batch mark paths: one UPDATE for the whole batch (single stream emit,
  // one grid rebuild), then the sidecar mirror as one batch (§0.6). [entry]
  // gets the rows as they are when [store] changes them.
  Future<void> _markAll(
    Set<int> ids,
    MarkField field,
    CullUndoEntry Function(List<Photo> rows, Set<int> unread) entry,
    Future<void> Function(List<int> ids) store,
  ) async {
    final idList = await _db.transaction(() async {
      final rows = await _db.photosByIds(ids.toList());
      if (rows.isEmpty) return const <int>[];
      final unknown = {
        for (final r in rows)
          if (_meta.isMarkUnknown(r, field)) r.id,
      };
      _history.push(entry(rows, unknown));
      _meta.setOwnMark(unknown, field);
      final found = [for (final r in rows) r.id];
      await store(found);
      return found;
    });
    await _meta.writeSidecarsForPhotos(idList);
  }

  Future<void> _setRatingAll(Set<int> ids, int rating) => _markAll(
    ids,
    MarkField.rating,
    (rows, unread) => RatingUndoEntry(
      before: {for (final r in rows) r.id: r.rating},
      after: rating,
      unread: unread,
    ),
    (ids) => _db.setRatingAll(ids, rating),
  );

  Future<void> _setFlagAll(Set<int> ids, PickFlag flag) => _markAll(
    ids,
    MarkField.flag,
    (rows, unread) => FlagUndoEntry(
      before: {for (final r in rows) r.id: r.flag},
      after: flag,
      unread: unread,
    ),
    (ids) => _db.setFlagAll(ids, flag),
  );

  Future<void> _setColorAll(Set<int> ids, ColorLabel label) => _markAll(
    ids,
    MarkField.color,
    (rows, unread) => ColorUndoEntry(
      before: {for (final r in rows) r.id: r.colorLabel},
      after: label,
      unread: unread,
    ),
    (ids) => _db.setColorLabelAll(ids, label),
  );

  Future<void> _rotateAll(List<int> ids, int quarterTurnsCW) async {
    if (ids.isEmpty) return;
    await _counted(() async {
      // In a transaction like the other marks, so the history keeps the order.
      final rows = await _db.transaction(() async {
        _history.push(
          RotationUndoEntry(photoIds: ids, quarterTurnsCW: quarterTurnsCW),
        );
        return _db.photosByIds(ids);
      });
      // Photos of a running import are read once for all, not one by one.
      await _meta.withKeywordLevels(rows);
      for (final id in ids) {
        await _rotateOne(id, quarterTurnsCW);
      }
    });
  }

  /// Runs [job] so that quitting waits for it. For changes that read a file
  /// before they reach the database.
  Future<T> _counted<T>(Future<T> Function() job) async {
    _meta.onSync?.call(1);
    try {
      return await job();
    } finally {
      _meta.onSync?.call(-1);
    }
  }

  Future<void> _setStackAll(
    Set<int> ids,
    String? stackId, {
    required bool stacking,
  }) => _markAll(
    ids,
    MarkField.stack,
    (rows, unread) => StackUndoEntry(
      before: {for (final r in rows) r.id: r.stackId},
      after: stackId,
      stacking: stacking,
      unread: unread,
    ),
    (ids) => _db.setStackIdAll(ids, stackId),
  );

  // A fresh, unique stack id. Monotonic microsecond clock plus a per-notifier
  // counter guards against two stacks made in the same microsecond colliding.
  var _stackSeq = 0;
  String _newStackId() =>
      's${DateTime.now().microsecondsSinceEpoch}-${_stackSeq++}';

  /// Rotates a photo by [quarterTurnsCW] clockwise quarter-turns (undoable).
  Future<void> rotate(int photoId, int quarterTurnsCW) =>
      _rotateAll([photoId], quarterTurnsCW);

  /// Rotates a photo by [quarterTurnsCW] clockwise quarter-turns.
  ///
  /// For a JPEG we *commit* the new orientation into the file's embedded EXIF
  /// (losslessly) so Finder/Preview and our own re-decoded preview both show
  /// it; the baked preview then already carries the rotation, so we clear the
  /// widget-layer delta (`user_rotation` → 0) to avoid rotating twice, and
  /// evict the stale cached preview. For RAW (embedded EXIF not writable)
  /// we keep the rotation as a widget-layer delta. Either way the new effective
  /// orientation is mirrored to the XMP sidecar (`tiff:Orientation`).
  Future<void> _rotateOne(int photoId, int quarterTurnsCW) =>
      _inOrder(() => _rotateNow(photoId, quarterTurnsCW));

  /// Runs [change] after earlier ones. Turns and IPTC edits read the photo's
  /// files first, and a later one builds on what the earlier one stored.
  Future<T> _inOrder<T>(Future<T> Function() change) {
    final result = _lastChange.then((_) => change());
    _lastChange = result.then<void>((_) {}, onError: (_) {});
    return result;
  }

  Future<void> _lastChange = Future.value();

  Future<void> _rotateNow(int photoId, int quarterTurnsCW) async {
    final row = await _db.photoById(photoId);
    if (row == null) return;
    // During an import: turn what the file says, not on top of nothing.
    final photo = (await _meta.withKeywordLevels([row])).firstOrNull;
    if (photo == null) return;

    final effective = rotateOrientation(
      photo.orientation,
      photo.userRotation + quarterTurnsCW,
    );
    final committed = await _meta.rewriteJpeg(
      photo.path,
      () => writeEmbeddedOrientation(photo.path, effective),
    );
    if (committed) {
      await _db.setBakedOrientation(photoId, effective);
      // The file's EXIF (and thus what libvips bakes) changed → drop the stale
      // in-RAM previews and re-fetch so the grid + loupe re-decode.
      ref.read(previewCacheProvider).evict(photo.path);
      ref
        ..invalidate(thumbnailProvider(photo.path))
        ..invalidate(loupePreviewProvider(photo.path));
    } else {
      await _db.rotatePhoto(photoId, quarterTurnsCW);
    }
    await _meta.writeSidecarForPhoto(photoId);
  }

  /// Sets the star rating (0 clears it) and mirrors it to the XMP sidecar.
  /// Undoable.
  Future<void> setRating(int photoId, int rating) =>
      _setRatingAll({photoId}, rating);

  /// Sets the pick/reject flag and mirrors it to the XMP sidecar. Undoable.
  Future<void> setFlag(int photoId, PickFlag flag) =>
      _setFlagAll({photoId}, flag);

  /// Sets the colour label and mirrors it to the XMP sidecar. Undoable.
  Future<void> setColor(int photoId, ColorLabel label) =>
      _setColorAll({photoId}, label);

  /// The current rows of [photos] with keyword levels, see
  /// [MetadataRepository.withKeywordLevels].
  Future<List<Photo>> withKeywordLevels(List<Photo> photos) async {
    final now = {
      for (final photo in await _db.photosByIds([for (final p in photos) p.id]))
        photo.id: photo,
    };
    return _meta.withKeywordLevels([for (final p in photos) ?now[p.id]]);
  }

  /// Replaces the keyword list on every photo in [photoIds] and mirrors it to
  /// the sidecars (`dc:subject`). The database changes in one go, so a slow
  /// sidecar run can't overwrite an edit made meanwhile. Each sidecar is then
  /// written from the photo's row at that moment, which includes such an edit.
  Future<void> setKeywordsAll(List<int> photoIds, List<String> keywords) async {
    await _db.setKeywordsAll(photoIds, keywords);
    for (final id in photoIds) {
      await _meta.writeSidecarForPhoto(id);
    }
  }

  /// Replaces the descriptive IPTC Core fields and mirrors them to the sidecar.
  Future<void> setIptc(int photoId, IptcCore iptc) async {
    await _db.setIptc(photoId, iptc);
    await _meta.writeSidecarForPhoto(photoId);
  }

  /// Changes a photo's IPTC fields. [change] gets the photo as it is now, with
  /// what its files say even while an import is still reading them. Editors use
  /// this and not [setIptc], since the photo they show can be older. Returns
  /// the new fields, or null if the photo is gone.
  Future<IptcCore?> editIptc(
    int photoId,
    IptcCore Function(Photo photo) change,
  ) => _counted(() async {
    final next = await _inOrder(() async {
      final row = await _db.photoById(photoId);
      if (row == null) return null;
      await _meta.withKeywordLevels([row]);
      return _db.transaction(() async {
        final photo = await _db.photoById(photoId);
        if (photo == null) return null;
        final iptc = change(photo);
        await _db.setIptc(photoId, iptc);
        return iptc;
      });
    });
    if (next != null) await _meta.writeSidecarForPhoto(photoId);
    return next;
  });

  /// Writes both IPTC fields and keywords for a photo in one sidecar flush —
  /// used by template application, which can change both at once.
  Future<void> setIptcAndKeywords(
    int photoId,
    IptcCore iptc,
    List<String> keywords,
  ) async {
    await _db.setIptc(photoId, iptc);
    await _db.setKeywords(photoId, keywords);
    await _meta.writeSidecarForPhoto(photoId);
  }
}
