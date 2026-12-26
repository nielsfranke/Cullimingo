import 'package:cullimingo/core/db/database.dart';
import 'package:cullimingo/core/files/supported_files.dart';
import 'package:cullimingo/shared/models/cull_marks.dart';
import 'package:path/path.dart' as p;

/// How the selected star count is compared with a photo's rating.
enum RatingComparison {
  /// Include the selected rating and all higher ratings.
  atLeast('≥'),

  /// Only the selected rating.
  exactly('='),

  /// Only higher ratings.
  greaterThan('>');

  const RatingComparison(this.symbol);

  /// Operator shown next to the stars.
  final String symbol;

  /// Whether [rating] satisfies this comparison with [stars].
  bool matches(int rating, int stars) => switch (this) {
    atLeast => rating >= stars,
    exactly => rating == stars,
    greaterThan => rating > stars,
  };
}

/// A combinable filter over the cull grid (`BUILD_PLAN.md` §5): rating
/// threshold (or unrated only), flag state (pick, reject or unflagged), colour
/// label, "has keyword" and "needs caption".
/// `null`/0/false means "don't care".
///
/// The "selected only" quick-filter ([selectedOnly]) can't be answered by
/// [matches] alone — it needs the live grid selection — so the provider
/// intersects with it; this object only carries the toggle state.
class PhotoFilter {
  /// Creates a filter. Defaults match everything.
  const PhotoFilter({
    this.minRating = 0,
    this.ratingComparison = RatingComparison.atLeast,
    this.unratedOnly = false,
    this.flag,
    this.color,
    this.hasKeyword = false,
    this.needsCaption = false,
    this.selectedOnly = false,
    this.burstsOnly = false,
    this.hideJpegPairs = false,
    this.collapseBrackets = false,
    this.fileType = FileTypeFilter.all,
    this.query = '',
  });

  /// Rebuilds a filter from a saved-preset [json] (see [toJson]). Missing keys
  /// and unknown enum names fall back to "don't care", so a preset written by a
  /// newer build still loads (minus the constraint it didn't understand).
  factory PhotoFilter.fromJson(Map<String, dynamic> json) => PhotoFilter(
    minRating: (json['minRating'] as num?)?.toInt() ?? 0,
    ratingComparison:
        _enumByName(RatingComparison.values, json['ratingComparison']) ??
        RatingComparison.atLeast,
    unratedOnly: json['unratedOnly'] as bool? ?? false,
    flag: _enumByName(PickFlag.values, json['flag']),
    color: _enumByName(ColorLabel.values, json['color']),
    hasKeyword: json['hasKeyword'] as bool? ?? false,
    needsCaption: json['needsCaption'] as bool? ?? false,
    burstsOnly: json['burstsOnly'] as bool? ?? false,
    hideJpegPairs: json['hideJpegPairs'] as bool? ?? false,
    collapseBrackets: json['collapseBrackets'] as bool? ?? false,
    fileType:
        _enumByName(FileTypeFilter.values, json['fileType']) ??
        FileTypeFilter.all,
  );

  /// Selected star count (0 = any). Older presets use it as a minimum.
  final int minRating;

  /// Changing the operator alone does not activate a star filter.
  final RatingComparison ratingComparison;

  /// When true, only photos with no star rating pass. Mutually exclusive with
  /// [minRating] — [withMinRating] and [withUnratedOnly] each clear the other.
  final bool unratedOnly;

  /// Required flag (null = any; [PickFlag.none] = unflagged only).
  final PickFlag? flag;

  /// Required colour label (null = any).
  final ColorLabel? color;

  /// When true, only photos that carry at least one keyword pass.
  final bool hasKeyword;

  /// When true, only photos with a blank IPTC caption pass — the caption-pass
  /// view: which picks still need writing up (`BUILD_PLAN.md` Phase 4b).
  final bool needsCaption;

  /// When true, only photos in the current grid selection pass. Applied by the
  /// provider, not [matches] (the selection lives outside this value object).
  final bool selectedOnly;

  /// When true, only photos that belong to a capture-time burst (a group of
  /// ≥ 2) pass. Applied by the provider, not [matches] (grouping lives outside
  /// this value object).
  final bool burstsOnly;

  /// When true, the JPEG side of a RAW+JPEG pair is hidden (the RAW stays).
  /// Applied by the provider, not [matches] (pairing lives outside this value
  /// object).
  final bool hideJpegPairs;

  /// When true, exposure-bracket stacks collapse to their reference (normal)
  /// frame — the non-reference members are hidden so the grid shows one cell
  /// per bracket. Applied by the provider, not [matches] (grouping lives
  /// outside this value object).
  final bool collapseBrackets;

  /// Restricts the grid to a single file type (RAW or JPEG), or
  /// [FileTypeFilter.all] for no restriction. Judged per-photo by [matches].
  final FileTypeFilter fileType;

  /// Live filename search: only photos whose filename (with extension) contains
  /// this text (case-insensitive) pass. Empty = no restriction. Judged by
  /// [matches]. Transient — like [selectedOnly] it is not part of a saved
  /// preset (a stray search term makes a poor reusable filter), so [toJson]
  /// omits it.
  final String query;

  /// Whether any constraint is set.
  bool get isActive =>
      minRating > 0 ||
      unratedOnly ||
      flag != null ||
      color != null ||
      hasKeyword ||
      needsCaption ||
      selectedOnly ||
      burstsOnly ||
      hideJpegPairs ||
      collapseBrackets ||
      fileType != FileTypeFilter.all ||
      query.trim().isNotEmpty;

  /// True if [photo] passes every active constraint that this object can judge
  /// on its own. Does **not** consider [selectedOnly] — see the class doc.
  bool matches(Photo photo) {
    if (minRating > 0 && !ratingComparison.matches(photo.rating, minRating)) {
      return false;
    }
    if (unratedOnly && photo.rating > 0) return false;
    if (flag != null && photo.flag != flag) return false;
    if (color != null && photo.colorLabel != color) return false;
    if (hasKeyword && photo.keywords.isEmpty) return false;
    if (needsCaption && photo.iptc.caption.trim().isNotEmpty) return false;
    switch (fileType) {
      case FileTypeFilter.all:
        break;
      case FileTypeFilter.raw:
        if (!photo.isRaw) return false;
      case FileTypeFilter.jpeg:
        if (!isJpegPath(photo.path)) return false;
    }
    final q = query.trim().toLowerCase();
    if (q.isNotEmpty && !p.basename(photo.path).toLowerCase().contains(q)) {
      return false;
    }
    return true;
  }

  /// The persistable constraints, for a saved filter preset. [selectedOnly] is
  /// deliberately excluded — it references the live grid selection, so it can't
  /// be a reusable preset (the presets layer strips it before saving too).
  Map<String, dynamic> toJson() => {
    'minRating': minRating,
    if (ratingComparison != RatingComparison.atLeast)
      'ratingComparison': ratingComparison.name,
    'unratedOnly': unratedOnly,
    if (flag != null) 'flag': flag!.name,
    if (color != null) 'color': color!.name,
    'hasKeyword': hasKeyword,
    'needsCaption': needsCaption,
    'burstsOnly': burstsOnly,
    'hideJpegPairs': hideJpegPairs,
    'collapseBrackets': collapseBrackets,
    if (fileType != FileTypeFilter.all) 'fileType': fileType.name,
  };

  /// Changes the comparison without changing the selected stars.
  PhotoFilter withRatingComparison(RatingComparison value) =>
      _copyWith(ratingComparison: value);

  /// Returns a copy with the star count set (0 clears it). A threshold
  /// clears [unratedOnly] — the two can't both hold.
  PhotoFilter withMinRating(int rating) => _copyWith(
    minRating: rating,
    unratedOnly: rating > 0 ? false : null,
  );

  /// Returns a copy with the unrated-only constraint set. Turning it on clears
  /// [minRating] — the two can't both hold.
  // ignore: avoid_positional_boolean_parameters — mirrors the other with* setters.
  PhotoFilter withUnratedOnly(bool value) =>
      _copyWith(unratedOnly: value, minRating: value ? 0 : null);

  /// Returns a copy with the flag constraint set (null clears it).
  PhotoFilter withFlag(PickFlag? value) => _copyWith(flag: () => value);

  /// Returns a copy with the colour constraint set (null clears it).
  PhotoFilter withColor(ColorLabel? value) => _copyWith(color: () => value);

  /// Returns a copy with the has-keyword constraint set.
  // ignore: avoid_positional_boolean_parameters — mirrors the other with* setters.
  PhotoFilter withHasKeyword(bool value) => _copyWith(hasKeyword: value);

  /// Returns a copy with the needs-caption constraint set.
  // ignore: avoid_positional_boolean_parameters — mirrors the other with* setters.
  PhotoFilter withNeedsCaption(bool value) => _copyWith(needsCaption: value);

  /// Returns a copy with the selected-only constraint set.
  // ignore: avoid_positional_boolean_parameters — mirrors the other with* setters.
  PhotoFilter withSelectedOnly(bool value) => _copyWith(selectedOnly: value);

  /// Returns a copy with the bursts-only constraint set.
  // ignore: avoid_positional_boolean_parameters — mirrors the other with* setters.
  PhotoFilter withBurstsOnly(bool value) => _copyWith(burstsOnly: value);

  /// Returns a copy with the hide-JPEG-pairs constraint set.
  // ignore: avoid_positional_boolean_parameters — mirrors the other with* setters.
  PhotoFilter withHideJpegPairs(bool value) => _copyWith(hideJpegPairs: value);

  /// Returns a copy with the collapse-brackets constraint set.
  // ignore: avoid_positional_boolean_parameters — mirrors the other with* setters.
  PhotoFilter withCollapseBrackets(bool value) =>
      _copyWith(collapseBrackets: value);

  /// Returns a copy with the file-type constraint set ([FileTypeFilter.all]
  /// clears it).
  PhotoFilter withFileType(FileTypeFilter value) => _copyWith(fileType: value);

  /// Returns a copy with the live filename search set (empty clears it).
  PhotoFilter withQuery(String value) => _copyWith(query: value);

  // Nullable fields use a thunk so passing null clears them (vs "absent").
  PhotoFilter _copyWith({
    int? minRating,
    RatingComparison? ratingComparison,
    bool? unratedOnly,
    PickFlag? Function()? flag,
    ColorLabel? Function()? color,
    bool? hasKeyword,
    bool? needsCaption,
    bool? selectedOnly,
    bool? burstsOnly,
    bool? hideJpegPairs,
    bool? collapseBrackets,
    FileTypeFilter? fileType,
    String? query,
  }) => PhotoFilter(
    minRating: minRating ?? this.minRating,
    ratingComparison: ratingComparison ?? this.ratingComparison,
    unratedOnly: unratedOnly ?? this.unratedOnly,
    flag: flag != null ? flag() : this.flag,
    color: color != null ? color() : this.color,
    hasKeyword: hasKeyword ?? this.hasKeyword,
    needsCaption: needsCaption ?? this.needsCaption,
    selectedOnly: selectedOnly ?? this.selectedOnly,
    burstsOnly: burstsOnly ?? this.burstsOnly,
    hideJpegPairs: hideJpegPairs ?? this.hideJpegPairs,
    collapseBrackets: collapseBrackets ?? this.collapseBrackets,
    fileType: fileType ?? this.fileType,
    query: query ?? this.query,
  );
}

/// The file-type quick-filter: show all files, only RAW, or only JPEG. RAW is
/// judged from [Photo.isRaw]; JPEG from the path extension ([isJpegPath]), so
/// PNG/HEIF count as neither.
enum FileTypeFilter {
  /// No file-type restriction.
  all,

  /// Only RAW files (`Photo.isRaw`).
  raw,

  /// Only JPEG files (`.jpg`/`.jpeg`).
  jpeg,
}

/// Looks up the enum value named [name] in [values], or null when [name] is
/// absent / not a string / unrecognised — used to decode a persisted filter
/// tolerantly (see [PhotoFilter.fromJson]).
T? _enumByName<T extends Enum>(List<T> values, Object? name) {
  if (name is! String) return null;
  for (final value in values) {
    if (value.name == name) return value;
  }
  return null;
}
