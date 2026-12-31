import 'dart:convert';

import 'package:cullimingo/core/db/database.dart';
import 'package:cullimingo/core/db/tables.dart'
    show IptcCoreConverter, KeywordsConverter;
import 'package:cullimingo/core/raw/orientation_math.dart';
import 'package:cullimingo/features/metadata/domain/iptc_core.dart';
import 'package:cullimingo/features/metadata/domain/xmp_data.dart';
import 'package:cullimingo/shared/models/cull_marks.dart';
import 'package:drift/drift.dart' show Value;

const _iptc = IptcCoreConverter();
const _keywords = KeywordsConverter();

/// [photo]'s marks in the form of `Photos.marksBase`. The database trigger
/// writes the same keys (see `AppDatabase`).
String encodeMarksBase(Photo photo) => jsonEncode({
  'rating': photo.rating,
  'flag': photo.flag.index,
  'color': photo.colorLabel.index,
  'stack': photo.stackId,
  'orientation': photo.orientation,
  'rotation': photo.userRotation,
  'keywords': _keywords.toSql(photo.keywords),
  'iptc': _iptc.toSql(photo.iptc),
});

/// [photo] with what [file] says about everything that was not changed here
/// since [base] (see [encodeMarksBase]). For a sidecar another app changed
/// meanwhile: a write replaces all our fields, so it has to start from what
/// the file says.
/// A field changed on both sides keeps our value.
///
/// Keywords count as changed here only with `keywordsEdited`.
///
/// With [darktable], or in a file of darktable's, the stars and "rejected" are
/// one field.
Photo mergeMarks(
  Photo photo,
  XmpData file, {
  required String base,
  required IptcCore fileIptc,
  bool darktable = false,
}) {
  final before = jsonDecode(base) as Map<String, dynamic>;
  final oneField = darktable || file.darktable;
  final rejected = file.flag == PickFlag.reject;
  final rated = photo.rating != before['rating'];

  T pick<T>(T ours, Object? stored, String key, T theirs) =>
      stored == before[key] ? theirs : ours;

  final baseOrientation = rotateOrientation(
    before['orientation'] as int,
    before['rotation'] as int,
  );
  final turned =
      rotateOrientation(photo.orientation, photo.userRotation) !=
      baseOrientation;
  // No orientation in the file makes no statement about it.
  final turns = turned || file.orientation == null
      ? null
      : quarterTurnsBetween(photo.orientation, file.orientation!);

  return photo.copyWith(
    rating: file.starsUnknown
        ? photo.rating
        : pick(photo.rating, photo.rating, 'rating', file.rating),
    flag: oneField && rejected && rated
        ? photo.flag
        : pick(photo.flag, photo.flag.index, 'flag', file.flag),
    colorLabel: pick<ColorLabel>(
      photo.colorLabel,
      photo.colorLabel.index,
      'color',
      file.color,
    ),
    stackId: Value(
      pick(photo.stackId, photo.stackId, 'stack', file.stackId),
    ),
    userRotation: turns ?? photo.userRotation,
    iptc: _mergeIptc(
      photo.iptc,
      _iptc.fromSql(before['iptc'] as String),
      fileIptc,
    ),
    keywords: switch (photo.keywordsEdited) {
      true => _mergeKeywords(
        photo.keywords,
        _keywords.fromSql(before['keywords'] as String),
        file.keywords,
      ),
      false => file.keywords,
      null => photo.keywords, // never read
    },
  );
}

/// Whether [photo] and [file] changed the same field since [base], each to
/// something else, so that a merge has to drop one of the two. Keywords never
/// count, since both sides' are kept.
bool marksCollide(
  Photo photo,
  XmpData file, {
  required String base,
  required IptcCore fileIptc,
  bool darktable = false,
}) {
  final before = jsonDecode(base) as Map<String, dynamic>;
  bool differ(Object? ours, Object? was, Object? theirs) =>
      ours != was && theirs != was && ours != theirs;

  // What darktable's one field for stars and reject holds.
  int field(int flag, int rating) =>
      flag == PickFlag.reject.index ? -1 : rating;
  final (a, b, c) = (
    photo.iptc.toJson(),
    _iptc.fromSql(before['iptc'] as String).toJson(),
    fileIptc.toJson(),
  );
  final was = rotateOrientation(
    before['orientation'] as int,
    before['rotation'] as int,
  );
  return !file.starsUnknown &&
          differ(photo.rating, before['rating'], file.rating) ||
      (darktable || file.darktable) &&
          differ(
            field(photo.flag.index, photo.rating),
            field(before['flag'] as int, before['rating'] as int),
            field(file.flag.index, file.rating),
          ) ||
      differ(photo.flag.index, before['flag'], file.flag.index) ||
      differ(photo.colorLabel.index, before['color'], file.color.index) ||
      differ(photo.stackId, before['stack'], file.stackId) ||
      differ(
        rotateOrientation(photo.orientation, photo.userRotation),
        was,
        file.orientation ?? was,
      ) ||
      {...a.keys, ...b.keys, ...c.keys}.any(
        (key) => differ(
          jsonEncode(a[key]),
          jsonEncode(b[key]),
          jsonEncode(c[key]),
        ),
      );
}

IptcCore _mergeIptc(IptcCore ours, IptcCore base, IptcCore file) {
  final (a, b, c) = (ours.toJson(), base.toJson(), file.toJson());
  return IptcCore.fromJson({
    for (final key in {...a.keys, ...c.keys})
      if (jsonEncode(a[key]) == jsonEncode(b[key]) ? c[key] : a[key]
          case final Object value)
        key: value,
  });
}

/// The file's keywords with what was added and removed here.
List<String> _mergeKeywords(
  List<String> ours,
  List<String> base,
  List<String> file,
) {
  final (a, b, c) = (ours.toSet(), base.toSet(), file.toSet());
  // Unchanged elsewhere: ours as they are, in their order.
  if (b.length == c.length && b.containsAll(c)) return ours;
  return [
    for (final keyword in file)
      if (a.contains(keyword) || !b.contains(keyword)) keyword,
    for (final keyword in ours)
      if (!b.contains(keyword) && !c.contains(keyword)) keyword,
  ];
}
