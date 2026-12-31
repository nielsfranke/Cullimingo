import 'dart:io';

import 'package:cullimingo/core/files/sidecar_path.dart';
import 'package:cullimingo/features/metadata/data/xmp_codec.dart';
import 'package:cullimingo/features/metadata/data/xmp_merge.dart';
import 'package:cullimingo/features/metadata/domain/xmp_data.dart';

// The path convention moved to core (cross-feature flows pair sidecars with
// their photos); re-exported here so metadata callers keep one import.
export 'package:cullimingo/core/files/sidecar_path.dart';

/// Reads and parses the sidecar for [photoPath], or `null` if none exists or it
/// can't be parsed. Pass a shared [resolver] when reading a batch.
Future<XmpData?> readSidecar(
  String photoPath, {
  SidecarResolver? resolver,
}) async {
  final file = File(await (resolver ?? SidecarResolver()).resolve(photoPath));
  // Async exists() (not existsSync) so a big import never blocks the UI isolate
  // — synchronous stat on iCloud-synced folders can stall for seconds each.
  // ignore: avoid_slow_async_io
  if (!await file.exists()) return null;
  try {
    return decodeXmpOrNull(await file.readAsString());
  } on Object {
    return null;
  }
}

/// Writes [data] to [photoPath]'s sidecar. An existing sidecar is *merged*
/// ([mergeXmp]): only Cullimingo-owned properties are replaced, so Lightroom
/// develop settings, GPS and other foreign tags survive a rating keystroke.
/// A missing or unparseable sidecar gets a fresh packet. Pass a shared
/// [resolver] when writing a batch; its darktable mode also picks darktable's
/// dialect for the marks (GitHub #35).
///
/// With [keepKeywords] an existing sidecar's keywords stay untouched, for every
/// write that isn't about keywords (GitHub #46). Returns the keywords the
/// sidecar holds afterwards.
Future<List<String>> writeSidecar(
  String photoPath,
  XmpData data, {
  SidecarResolver? resolver,
  bool keepKeywords = false,
}) async {
  final sidecars = resolver ?? SidecarResolver();
  final file = File(await sidecars.resolveForWrite(photoPath));
  final darktable = sidecars.darktable;
  String packet;
  var keywords = data.keywords;
  try {
    (:packet, :keywords) = mergeXmpWithKeywords(
      await file.readAsString(),
      data,
      darktable: darktable,
      keepKeywords: keepKeywords,
    );
  } on Object {
    // No sidecar yet, or one we can't parse (readers already treat that as
    // "no marks") — start a fresh packet rather than failing the write.
    packet = encodeXmp(data, darktable: darktable);
  }
  // Write-to-tmp + atomic rename: the sidecar is the durable source of truth,
  // so a crash mid-write must never leave a truncated packet behind.
  final tmp = File('${file.path}.culltmp');
  try {
    await tmp.writeAsString(packet, flush: true);
    await tmp.rename(file.path);
    await sidecars.noteWritten(file.path);
    return keywords;
  } on Object {
    try {
      await tmp.delete();
    } on Object {
      // Best effort — a stray tmp next to the sidecar is harmless.
    }
    rethrow; // callers count sidecar-write failures
  }
}

/// The sidecar's last-modified time for [photoPath], truncated to whole seconds
/// (drift persists `DateTime` as unix seconds, so an un-truncated mtime would
/// never compare equal to a stored `xmpMtime` and every sync would treat our
/// own write as an external edit). `null` when no sidecar exists.
Future<DateTime?> readSidecarMtime(
  String photoPath, {
  SidecarResolver? resolver,
}) async {
  final path = await (resolver ?? SidecarResolver()).resolve(photoPath);
  // Async stat (not statSync) so a large import never blocks the UI isolate —
  // a synchronous stat on iCloud-synced folders can stall for seconds each.
  // ignore: avoid_slow_async_io
  final stat = await File(path).stat();
  if (stat.type == FileSystemEntityType.notFound) return null;
  final secs = stat.modified.millisecondsSinceEpoch ~/ 1000;
  return DateTime.fromMillisecondsSinceEpoch(secs * 1000);
}
