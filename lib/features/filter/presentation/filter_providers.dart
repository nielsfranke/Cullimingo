import 'dart:async';

import 'package:cullimingo/core/db/database.dart';
import 'package:cullimingo/core/files/filename_match.dart';
import 'package:cullimingo/core/settings/app_settings.dart';
import 'package:cullimingo/features/cull/presentation/cull_providers.dart';
import 'package:cullimingo/features/filter/domain/filter_preset.dart';
import 'package:cullimingo/features/filter/domain/photo_filter.dart';
import 'package:cullimingo/features/filter/domain/photo_sort.dart';
import 'package:cullimingo/shared/grouping/duplicate_groups.dart';
import 'package:cullimingo/shared/grouping/exposure_brackets.dart';
import 'package:cullimingo/shared/grouping/raw_jpeg_pairs.dart';
import 'package:cullimingo/shared/models/cull_marks.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'filter_providers.g.dart';

/// Holds the active grid filter and toggles for the quick-filter chips.
@riverpod
class PhotoFilterController extends _$PhotoFilterController {
  @override
  PhotoFilter build() => const PhotoFilter();

  /// Clears all constraints ("All").
  void clear() => state = const PhotoFilter();

  /// Replaces the whole filter — restores a tab's saved filter on switch.
  // ignore: use_setters_to_change_properties
  void restore(PhotoFilter filter) => state = filter;

  /// Changes the comparison, also when a star filter is already active.
  void setRatingComparison(RatingComparison value) =>
      state = state.withRatingComparison(value);

  /// Sets the star count, toggling off if already at [rating].
  void toggleMinRating(int rating) =>
      state = state.withMinRating(state.minRating == rating ? 0 : rating);

  /// Toggles the "unrated only" constraint (clears any star threshold).
  void toggleUnratedOnly() => state = state.withUnratedOnly(!state.unratedOnly);

  /// Sets the flag constraint, toggling off if already [flag].
  void toggleFlag(PickFlag flag) =>
      state = state.withFlag(state.flag == flag ? null : flag);

  /// Sets the colour constraint, toggling off if already [color].
  void toggleColor(ColorLabel color) =>
      state = state.withColor(state.color == color ? null : color);

  /// Toggles the "has keyword" constraint.
  void toggleHasKeyword() => state = state.withHasKeyword(!state.hasKeyword);

  /// Toggles the "needs caption" constraint (the caption-pass view).
  void toggleNeedsCaption() =>
      state = state.withNeedsCaption(!state.needsCaption);

  /// Toggles the "selected only" quick-filter.
  void toggleSelectedOnly() =>
      state = state.withSelectedOnly(!state.selectedOnly);

  /// Toggles the "bursts only" quick-filter.
  void toggleBurstsOnly() => state = state.withBurstsOnly(!state.burstsOnly);

  /// Toggles the "hide JPEG (RAW+JPEG)" quick-filter.
  void toggleHideJpegPairs() =>
      state = state.withHideJpegPairs(!state.hideJpegPairs);

  /// Toggles the "collapse exposure brackets" quick-filter.
  void toggleCollapseBrackets() =>
      state = state.withCollapseBrackets(!state.collapseBrackets);

  /// Sets the file-type constraint, toggling back to [FileTypeFilter.all] if
  /// [type] is already active (so tapping the active chip clears it).
  void toggleFileType(FileTypeFilter type) => state = state.withFileType(
    state.fileType == type ? FileTypeFilter.all : type,
  );

  /// Steps the file-type constraint all → RAW → JPEG → all (the keyboard's
  /// cycle key, GitHub #33). Returns the new value.
  FileTypeFilter cycleFileType() {
    final next = switch (state.fileType) {
      FileTypeFilter.all => FileTypeFilter.raw,
      FileTypeFilter.raw => FileTypeFilter.jpeg,
      FileTypeFilter.jpeg => FileTypeFilter.all,
    };
    state = state.withFileType(next);
    return next;
  }

  /// Sets the file-type constraint directly (the radio group in the Grouping
  /// menu picks one of all/RAW/JPEG).
  void setFileType(FileTypeFilter type) => state = state.withFileType(type);

  /// Sets the live filename search text (empty clears it).
  void setQuery(String value) => state = state.withQuery(value);
}

/// Startup seed for [FilterPresets] — the presets persisted last session,
/// overridden in `main()` (empty on first run / tests).
@Riverpod(keepAlive: true)
List<FilterPreset> filterPresetsSeed(Ref ref) => const [];

/// The user's saved, named grid-filter presets (`BUILD_PLAN.md` §5). Global —
/// a filter carries no import-specific data — so a preset is offered on every
/// shoot. Applied via [PhotoFilterController.restore]; persisted to settings.
@Riverpod(keepAlive: true)
class FilterPresets extends _$FilterPresets {
  @override
  List<FilterPreset> build() => ref.watch(filterPresetsSeedProvider);

  /// Saves [filter] under [name] (trimmed), replacing any preset with the same
  /// name (case-insensitive) and appending new ones last. [PhotoFilter.
  /// selectedOnly] is stripped — it references the live selection, so it can't
  /// be part of a reusable preset. A blank name is ignored.
  void save(String name, PhotoFilter filter) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final lower = trimmed.toLowerCase();
    state = [
      for (final p in state)
        if (p.name.toLowerCase() != lower) p,
      FilterPreset(name: trimmed, filter: filter.withSelectedOnly(false)),
    ];
    _persist();
  }

  /// Removes the preset named [name] (case-insensitive).
  void delete(String name) {
    final lower = name.toLowerCase();
    state = [
      for (final p in state)
        if (p.name.toLowerCase() != lower) p,
    ];
    _persist();
  }

  void _persist() {
    final snapshot = FilterPreset.encodeList(state);
    unawaited(updateSettings((s) => s.setFilterPresets(snapshot)));
  }
}

/// Initial sort for new tabs, overridden in main with the saved preference.
@Riverpod(keepAlive: true)
PhotoSort defaultSortSeed(Ref ref) => const PhotoSort();

/// New tabs take a snapshot of this setting. A change leaves open tabs alone.
@Riverpod(keepAlive: true)
class DefaultSort extends _$DefaultSort {
  @override
  PhotoSort build() => ref.watch(defaultSortSeedProvider);

  /// Saves the field and direction together.
  void set(PhotoSort value) {
    state = value;
    unawaited(updateSettings((s) => s.setDefaultSort(value.toJson())));
  }
}

/// Holds the active grid sort order (top-bar sort control, `BUILD_PLAN.md` §7).
@riverpod
class PhotoSortController extends _$PhotoSortController {
  @override
  PhotoSort build() =>
      ref.read(workspaceProvider).active?.sort ?? ref.read(defaultSortProvider);

  /// Orders the grid by [key], keeping the current direction.
  void setKey(PhotoSortKey key) => state = state.withKey(key);

  /// Flips ascending ↔ descending.
  void toggleDirection() => state = state.toggled();

  /// Replaces the whole sort — restores a tab's saved order on switch.
  // ignore: use_setters_to_change_properties
  void restore(PhotoSort sort) => state = sort;
}

/// Deep-equality wrapper for the grouping inputs below. A Provider only
/// notifies dependents when `old != new`, so exposing each grouping's *input
/// slice* through this class cuts the chain: a mark keystroke re-emits the
/// whole photo stream, but rating/flag/colour aren't part of any projection —
/// the groupings (sort + map-building + bracket detection, O(N) each) used to
/// recompute on every single keystroke in a 5–10k folder.
@immutable
class _Projection<T> {
  const _Projection(this.items);

  /// The projected records, one per photo.
  final List<T> items;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is _Projection<T> && listEquals(other.items, items);

  @override
  int get hashCode => Object.hashAll(items);
}

/// The slice of the photo stream the burst grouping depends on.
final _burstInputProvider = Provider<_Projection<GroupablePhoto>>((ref) {
  final photos = ref.watch(photosProvider).value ?? const <Photo>[];
  return _Projection([
    for (final p in photos)
      (id: p.id, capturedAt: p.capturedAt, camera: p.camera),
  ]);
}, name: 'burstInput');

/// Capture-time burst grouping over the current import's photos (§8). Classic
/// provider — it reads the drift-generated `Photo` type via [photosProvider].
final burstGroupsProvider = Provider<BurstGroups>(
  (ref) =>
      BurstGroups(groupByCaptureTime(ref.watch(_burstInputProvider).items)),
  name: 'burstGroups',
);

/// The slice of the photo stream the RAW+JPEG pairing depends on.
final _pairInputProvider = Provider<_Projection<PairablePhoto>>((ref) {
  final photos = ref.watch(photosProvider).value ?? const <Photo>[];
  return _Projection(_pairInput(photos));
}, name: 'pairInput');

/// RAW+JPEG pairing over the current import's photos (§8). Classic provider —
/// it reads the drift-generated `Photo` type via [photosProvider].
final rawJpegPairsProvider = Provider<RawJpegPairs>(
  (ref) => RawJpegPairs(ref.watch(_pairInputProvider).items),
  name: 'rawJpegPairs',
);

/// One photo's slice of the bracket-grouping input (see [_Projection]).
typedef _BracketInput = ({
  BracketablePhoto photo,
  String? stackId,
  String path,
});

List<_BracketInput> _bracketInput(List<Photo> photos) => [
  for (final p in photos)
    (
      photo: (
        id: p.id,
        capturedAt: p.capturedAt,
        camera: p.camera,
        exposureBias: p.exposureBias,
        exposureTime: p.exposureTime,
      ),
      stackId: p.stackId,
      path: p.path,
    ),
];

List<PairablePhoto> _pairInput(List<Photo> photos) => [
  for (final p in photos) (id: p.id, path: p.path, isRaw: p.isRaw),
];

/// A folder's exposure brackets and RAW+JPEG pairs.
typedef PhotoGroupings = ({BracketGroups brackets, RawJpegPairs pairs});

/// The bracket and RAW+JPEG groupings of [photos], computed directly rather
/// than through the providers — for work pinned to one folder's rows (e.g.
/// automation, which must not follow a tab switch midway). Same result as
/// [bracketGroupsProvider] / [rawJpegPairsProvider] for the same rows.
PhotoGroupings groupingsOf(List<Photo> photos) {
  final pairs = RawJpegPairs(_pairInput(photos));
  return (
    brackets: _bracketGroupsOf(_bracketInput(photos), pairs.hiddenJpegIds),
    pairs: pairs,
  );
}

/// The slice of the photo stream the bracket grouping depends on.
final _bracketInputProvider = Provider<_Projection<_BracketInput>>((ref) {
  final photos = ref.watch(photosProvider).value ?? const <Photo>[];
  return _Projection(_bracketInput(photos));
}, name: 'bracketInput');

/// Exposure-bracket grouping over the current import's photos (§8). Classic
/// provider — it reads the drift-generated `Photo` type via [photosProvider].
///
/// Membership is a composite of two sources so a manual correction survives a
/// re-detection: a photo whose [Photo.stackId] is set to a non-empty id joins
/// that **manual** stack; a photo whose stackId is the empty string was
/// manually unstacked and stands alone; every photo with a NULL stackId is fed
/// to automatic detection. The hidden JPEG side of a RAW+JPEG pair is kept out
/// of the detection input (a duplicated exposure would trip the repeat-boundary
/// rule) and folded back in afterwards so expanding a selection grabs both
/// files.
final bracketGroupsProvider = Provider<BracketGroups>(
  (ref) => _bracketGroupsOf(
    ref.watch(_bracketInputProvider).items,
    ref.watch(rawJpegPairsProvider).hiddenJpegIds,
  ),
  name: 'bracketGroups',
);

BracketGroups _bracketGroupsOf(
  List<_BracketInput> photos,
  Set<int> hiddenJpeg,
) {
  final byId = <int, BracketablePhoto>{
    for (final p in photos) p.photo.id: p.photo,
  };

  // Manual stacks: photos with a non-empty stackId, grouped by that id.
  final manualById = <String, List<int>>{};
  final autoInput = <_BracketInput>[];
  for (final p in photos) {
    final sid = p.stackId;
    if (sid == null) {
      autoInput.add(p); // NULL → automatic detection decides
    } else if (sid.isNotEmpty) {
      manualById.putIfAbsent(sid, () => []).add(p.photo.id);
    }
    // Empty string → manually unstacked: excluded from both (a singleton).
  }

  // Automatic detection over the NULL-stackId photos, minus the hidden JPEG
  // side of a pair, folding siblings back in afterwards.
  final autoVisible = [
    for (final p in autoInput)
      if (!hiddenJpeg.contains(p.photo.id)) p,
  ];
  final hiddenByName = <String, List<int>>{};
  for (final p in autoInput) {
    if (hiddenJpeg.contains(p.photo.id)) {
      hiddenByName.putIfAbsent(normalizeName(p.path), () => []).add(p.photo.id);
    }
  }
  final pathById = {for (final p in autoVisible) p.photo.id: p.path};
  final autoStacks = [
    for (final group in groupExposureBrackets([
      for (final p in autoVisible) p.photo,
    ]))
      [
        for (final id in group) ...[
          id,
          ...?hiddenByName[normalizeName(pathById[id]!)],
        ],
      ],
  ];

  final stacks = [...manualById.values, ...autoStacks];
  return BracketGroups.fromStacks(stacks, byId, exclude: hiddenJpeg);
}

/// On-demand perceptual-hash similarity groups (§8), **per import** so running
/// "Find similar" in one folder doesn't switch every other tab to similarity
/// mode. Empty until the user runs the pass for a folder.
@riverpod
class SimilarGroups extends _$SimilarGroups {
  @override
  Map<int, BurstGroups> build() => const {};

  /// Stores a freshly computed similarity grouping for [importId].
  void setFor(int importId, BurstGroups groups) =>
      state = {...state, importId: groups};

  /// Drops the similarity grouping for [importId] (reverts it to bursts).
  void clearFor(int importId) => state = {
    for (final e in state.entries)
      if (e.key != importId) e.key: e.value,
  };
}

/// The computed similarity grouping for the *current* import, or null.
final currentSimilarGroupsProvider = Provider<BurstGroups?>((ref) {
  final importId = ref.watch(currentImportProvider);
  if (importId == null) return null;
  return ref.watch(similarGroupsProvider)[importId];
}, name: 'currentSimilarGroups');

/// The grouping the UI surfaces (badge / chip / compare-group): the current
/// import's computed similarity groups when present, else its capture-time
/// bursts.
final effectiveGroupsProvider = Provider<BurstGroups>(
  (ref) =>
      ref.watch(currentSimilarGroupsProvider) ?? ref.watch(burstGroupsProvider),
  name: 'effectiveGroups',
);

/// The photos shown in the grid after the active filter is applied. Classic
/// provider because it exposes the drift-generated `Photo` type (codegen can't
/// convert it — see [photosProvider]).
final filteredPhotosProvider = Provider<List<Photo>>((ref) {
  final photos = ref.watch(photosProvider).value ?? const <Photo>[];
  final filter = ref.watch(photoFilterControllerProvider);
  final sort = ref.watch(photoSortControllerProvider);

  // The base list after filtering (still in DB order: capture time then path).
  List<Photo> base;
  if (!filter.isActive) {
    base = photos;
  } else {
    // `selectedOnly` is the one constraint PhotoFilter can't judge alone — it
    // needs the live grid selection.
    final selectedIds = filter.selectedOnly
        ? ref.watch(cullControllerProvider.select((s) => s.selectedIds))
        : null;
    // `hideJpegPairs`: drop the JPEG side of a RAW+JPEG pair (the RAW stays).
    // Pairing lives outside the value object, so apply it here. "JPEG only"
    // overrides it: asking for JPEGs must not hide the paired ones (#33).
    final hiddenJpeg =
        filter.hideJpegPairs && filter.fileType != FileTypeFilter.jpeg
        ? ref.watch(rawJpegPairsProvider).hiddenJpegIds
        : null;
    // `collapseBrackets`: hide the non-reference frames of each exposure
    // bracket so the grid shows one cell (the normal exposure) per stack.
    final hiddenBracket = filter.collapseBrackets
        ? ref.watch(bracketGroupsProvider).collapsedHiddenIds
        : null;
    bool passes(Photo p) =>
        filter.matches(p) &&
        (selectedIds == null || selectedIds.contains(p.id)) &&
        (hiddenJpeg == null || !hiddenJpeg.contains(p.id)) &&
        (hiddenBracket == null || !hiddenBracket.contains(p.id));

    // `burstsOnly`: show only photos in a group (≥2), and lay each group out
    // contiguously (members together, groups in capture order) so it's obvious
    // which photos belong together — the value object can't do either. Burst
    // grouping owns the layout, so the user sort doesn't apply in this view.
    if (filter.burstsOnly) {
      return groupContiguous(
        ref.watch(effectiveGroupsProvider).groups,
        {for (final p in photos) p.id: p},
        passes,
      );
    }
    base = photos.where(passes).toList();
  }
  // The default sort == the DB order, so skip the re-sort in the common case.
  return sort.isDefault ? base : sort.sort(base);
}, name: 'filteredPhotos');
