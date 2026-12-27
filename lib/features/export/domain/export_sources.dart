import 'package:cullimingo/core/db/database.dart';
import 'package:cullimingo/features/export/domain/export_plan.dart';
import 'package:cullimingo/features/metadata/domain/xmp_data.dart';
import 'package:cullimingo/shared/models/cull_marks.dart';
import 'package:path/path.dart' as p;

/// The export sources for [photos] — the shared input to export, ContactSheet
/// and automation (marks + IPTC ride along into the rendered JPEGs).
List<ExportSource> exportSourcesFor(Iterable<Photo> photos) => [
  for (final photo in photos)
    ExportSource(
      path: photo.path,
      capturedAt: photo.capturedAt ?? photo.mtime,
      originalName: p.basename(photo.path),
      camera: photo.camera,
      cameraSerial: photo.cameraSerial,
      shutterCount: photo.shutterCount,
      meta: exportMetaFor(photo),
      userRotation: photo.userRotation,
    ),
];

/// The marks + IPTC embedded into a photo's exported JPEG, or null when the
/// photo carries no metadata worth writing (so a plain unrated export stays
/// byte-clean).
XmpData? exportMetaFor(Photo photo) {
  final data = XmpData(
    rating: photo.rating,
    color: photo.colorLabel,
    flag: photo.flag,
    keywords: photo.keywords,
    iptc: photo.iptc,
    // Derived, so it does NOT count towards hasMarks below — a plain
    // unrated export stays byte-clean.
    dateCreated: photo.capturedAt,
  );
  final hasMarks =
      data.rating > 0 ||
      data.color != ColorLabel.none ||
      data.flag != PickFlag.none ||
      data.keywords.isNotEmpty;
  if (!hasMarks && data.iptc.isEmpty) return null;
  return data;
}
