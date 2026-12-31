import 'package:cullimingo/features/metadata/domain/crop_rect.dart';
import 'package:cullimingo/features/metadata/domain/iptc_core.dart';
import 'package:cullimingo/shared/models/cull_marks.dart';

/// The cull marks that travel in an XMP sidecar. Rating + colour + keywords
/// round-trip with Capture One / Lightroom; the pick/reject flag does not (no
/// universal standard) and lives in a private namespace (`BUILD_PLAN.md` §6.3).
///
/// [iptc] carries the descriptive IPTC Core fields (caption, creator, credit,
/// location…) for the journalist captioning track (Phase 9, Layer 1); it is
/// empty for a plain cull.
class XmpData {
  /// Creates an XMP payload.
  const XmpData({
    this.rating = 0,
    this.color = ColorLabel.none,
    this.flag = PickFlag.none,
    this.keywords = const [],
    List<String>? flatKeywords,
    this.listsKeywordLevels = false,
    this.iptc = const IptcCore(),
    this.dateCreated,
    this.orientation,
    this.crop,
    this.stackId,
    this.starsUnknown = false,
    this.darktable = false,
  }) : flatKeywords = flatKeywords ?? keywords;

  /// Star rating 0–5 (`xmp:Rating`).
  final int rating;

  /// Colour label (`xmp:Label`).
  final ColorLabel color;

  /// Pick/reject flag (private `cullimingo:flag`).
  final PickFlag flag;

  /// Keywords, one entry each. Levels are joined by `|` (`dc:subject` plus
  /// `lr:hierarchicalSubject`, see `keyword_text.dart`).
  final List<String> keywords;

  /// What versions before 1.31 read as [keywords]: `dc:subject` alone. Only
  /// for telling an old database row from a real edit (GitHub #46).
  final List<String> flatKeywords;

  /// Whether `lr:hierarchicalSubject` lists keywords of the user, with levels
  /// or without. Then a plain word there is meant to be plain.
  final bool listsKeywordLevels;

  /// Descriptive IPTC Core fields (caption, creator, credit, location…).
  final IptcCore iptc;

  /// IPTC Date Created (`photoshop:DateCreated`, IIM 2:55/2:60) — the capture
  /// time from EXIF, written explicitly so date-sorting wire/DAM systems don't
  /// have to fall back to EXIF (`BUILD_PLAN.md` Phase 9 backlog). Derived, not
  /// user-edited; null = don't write it.
  final DateTime? dateCreated;

  /// Effective EXIF orientation (1–8) after the user's rotate, written as
  /// `tiff:Orientation` so Lightroom / Photo Mechanic pick up a rotation done
  /// here. Null (or 1) = don't write it; a normal photo needs no override.
  final int? orientation;

  /// Non-destructive Lightroom/Camera-Raw crop (`crs:`), when the source has
  /// one. Read-only — surfaced in the inspector + loupe, never written.
  final CropRect? crop;

  /// Manual exposure-bracket stack override (private `cullimingo:StackId`).
  /// Only the user's *manual* decisions travel in XMP (automatic detection
  /// re-runs on import): a non-empty id = manually stacked; the empty string =
  /// manually unstacked; null = no manual decision (don't write it).
  final String? stackId;

  /// Read as `xmp:Rating="-1"`: rejected, with nothing said about the stars.
  final bool starsUnknown;

  /// Read from a packet in darktable's dialect, where stars and reject share
  /// one field. Writing into it keeps that dialect.
  final bool darktable;
}
