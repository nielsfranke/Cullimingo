import 'package:cullimingo/core/files/filename_match.dart';
import 'package:cullimingo/core/text/latin_text.dart';
import 'package:cullimingo/features/handoff/domain/cs_models.dart';
import 'package:cullimingo/shared/models/cull_marks.dart';
import 'package:path/path.dart' as p;

/// A client mark resolved to a local photo, ready to apply. [rating]/[color]
/// are null when the client left that axis untouched (so a pull never clobbers
/// the photographer's existing rating/colour with an empty value).
class PulledMark {
  /// Creates a resolved mark.
  const PulledMark({required this.photoId, this.rating, this.color});

  /// The local photo id this applies to.
  final int photoId;

  /// Client star rating (1–5), or null when unrated.
  final int? rating;

  /// Client colour label, or null when the client set no colour.
  final ColorLabel? color;
}

/// Maps a ContactSheet colour flag to a [ColorLabel], or null for `none`/
/// unknown. ContactSheet has no purple (clients only get 4 colours).
ColorLabel? csColorToLabel(String flag) => switch (flag) {
  'red' => ColorLabel.red,
  'yellow' => ColorLabel.yellow,
  'green' => ColorLabel.green,
  'blue' => ColorLabel.blue,
  _ => null,
};

/// Which client marks a pull applies: every marked photo, or only one kind of
/// signal (liked, rated, or one colour) — clients pick with whatever the
/// photographer asked for, hearts, stars or a colour.
enum PullFilter {
  /// Every photo the client rated, coloured or liked.
  all('All marked', ''),

  /// Only liked photos.
  liked('Liked', 'liked '),

  /// Only photos with a star rating.
  rated('Rated', 'rated '),

  /// Only red-flagged photos.
  red('Red', 'red '),

  /// Only yellow-flagged photos.
  yellow('Yellow', 'yellow '),

  /// Only green-flagged photos.
  green('Green', 'green '),

  /// Only blue-flagged photos.
  blue('Blue', 'blue ');

  const PullFilter(this.label, this.adjective);

  /// Menu label.
  final String label;

  /// Prefix for the summary ("3 green photo(s)"), empty for [all].
  final String adjective;

  /// Parses a persisted name; unknown → [all].
  static PullFilter parse(Object? name) => PullFilter.values.firstWhere(
    (f) => f.name == name,
    orElse: () => PullFilter.all,
  );
}

/// Whether [mark] carries a client mark that [filter] lets through.
bool markPasses(CsImageMark mark, PullFilter filter) {
  final rating = mark.rating > 0 ? mark.rating.clamp(1, 5) : null;
  final color = csColorToLabel(mark.colorFlag);
  final liked = mark.likes > 0;
  if (rating == null && color == null && !liked) return false;
  return _passes(filter, rating, color, liked);
}

bool _passes(PullFilter filter, int? rating, ColorLabel? color, bool liked) =>
    switch (filter) {
      PullFilter.all => true,
      PullFilter.liked => liked,
      PullFilter.rated => rating != null,
      PullFilter.red => color == ColorLabel.red,
      PullFilter.yellow => color == ColorLabel.yellow,
      PullFilter.green => color == ColorLabel.green,
      PullFilter.blue => color == ColorLabel.blue,
    };

/// Resolves client review [marks] against local [photos] (matched by filename,
/// extension-insensitive via [normalizeName] — so a JPEG proof's marks land on
/// the RAW). Emits one [PulledMark] per matched photo that carries any client
/// signal (a rating, a colour, or a like); photos the client left untouched are
/// skipped. Pure — the page applies the marks + selects the matched photos.
///
/// A name can match photos in several folders (sub-folders of one shoot often
/// restart at `DSC_0001`). When [uploadedPaths] — the local photos that were
/// uploaded into this gallery — records the name, it only matches in the
/// folder(s) its upload came from (RAW+JPEG twins there still both match),
/// even when there is a single candidate: a same-named photo in another
/// folder is not the one the client saw. Such marks are left out and their
/// file names added to [skipped]. A name the record doesn't know (an older
/// upload) matches by name, as before.
///
/// [filter] narrows the result to one kind of client signal.
List<PulledMark> resolvePulledMarks(
  List<CsImageMark> marks,
  List<({int id, String path})> photos, {
  Set<String>? uploadedPaths,
  PullFilter filter = PullFilter.all,
  List<String>? skipped,
}) {
  final byName = <String, List<({int id, String path})>>{};
  for (final photo in photos) {
    byName.putIfAbsent(normalizeName(photo.path), () => []).add(photo);
  }
  // name → folders it was uploaded from.
  final uploadedDirs = <String, Set<String>>{};
  for (final path in uploadedPaths ?? const <String>{}) {
    uploadedDirs.putIfAbsent(normalizeName(path), () => {}).add(_dirKey(path));
  }

  final resolved = <PulledMark>[];
  for (final mark in marks) {
    final rating = mark.rating > 0 ? mark.rating.clamp(1, 5) : null;
    final color = csColorToLabel(mark.colorFlag);
    final liked = mark.likes > 0;
    if (rating == null && color == null && !liked) continue;
    if (!_passes(filter, rating, color, liked)) continue;
    final name = normalizeName(mark.filename);
    var candidates = byName[name] ?? const <({int id, String path})>[];
    final dirs = uploadedDirs[name];
    if (dirs != null && candidates.isNotEmpty) {
      final narrowed = [
        for (final c in candidates)
          if (dirs.contains(_dirKey(c.path))) c,
      ];
      if (narrowed.isEmpty) skipped?.add(mark.filename);
      candidates = narrowed;
    }
    for (final photo in candidates) {
      resolved.add(PulledMark(photoId: photo.id, rating: rating, color: color));
    }
  }
  return resolved;
}

/// A photo's folder for comparing upload records with the open tab: the
/// same folder may be spelled with composed or decomposed umlauts.
String _dirKey(String path) => p.normalize(composeLatin(p.dirname(path)));
