import 'package:cullimingo/core/db/database.dart';
import 'package:cullimingo/features/library/data/folder_scanner.dart';
import 'package:drift/drift.dart';

/// Whether [photo]'s EXIF was never read: true until the import gets to it, or
/// if the app was quit before. Older rows can lack the exposure time alone.
bool exifUnread(Photo photo) =>
    photo.exposureTime == null &&
    photo.width == null &&
    photo.capturedAt == null;

/// Everything the grid keeps of a file's EXIF.
PhotosCompanion exifColumns(ScannedExif e) => PhotosCompanion(
  capturedAt: Value(e.capturedAt),
  camera: Value(e.camera),
  cameraSerial: Value(e.cameraSerial),
  shutterCount: Value(e.shutterCount),
  width: Value(e.width),
  height: Value(e.height),
  latitude: Value(e.latitude),
  longitude: Value(e.longitude),
  orientation: Value(e.orientation ?? 1),
  exposureBias: Value(e.exposureBias),
  // 0.0 sentinel = "scanned, no shutter tag" so the legacy backfill
  // (which keys off NULL) never re-scans this row again.
  exposureTime: Value(e.exposureTime ?? 0),
);
