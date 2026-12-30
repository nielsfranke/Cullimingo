import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:cullimingo/core/files/supported_files.dart';
import 'package:cullimingo/features/metadata/data/embedded_xmp.dart';
import 'package:cullimingo/features/metadata/data/xmp_codec.dart';
import 'package:cullimingo/features/metadata/data/xmp_merge.dart';
import 'package:cullimingo/features/metadata/domain/xmp_data.dart';
import 'package:cullimingo/shared/models/cull_marks.dart';

// Embedded XMP for JPEGs (GitHub #32). Lightroom Classic reads `.xmp` sidecars
// only for RAW files; for a JPEG it reads just the XMP packet inside the file.
// With the opt-in setting on, marks are written there too (the sidecar is
// still written as well). Only the XMP APP1 segment is swapped — the
// compressed image data is copied byte for byte, never re-encoded.

/// The APP1 signature of an Extended XMP chunk.
const String _extendedSignature = 'http://ns.adobe.com/xmp/extension/\x00';

/// A JPEG segment's payload caps at 65533 bytes (the 16-bit length counts
/// itself).
const int _maxPayload = 0xFFFF - 2;

/// Writes [data] into the XMP packet embedded in the JPEG at [path]. An
/// existing packet is *merged* ([mergeXmpMarks]): only rating, colour label,
/// pick/reject and keywords are replaced, so IPTC, copyright and every other
/// camera/Lightroom property survive; a JPEG without one gets a fresh packet. Returns whether
/// the file was changed — `false` for a non-JPEG, a missing file, or a JPEG we
/// won't safely touch (malformed header, Extended XMP, a packet too big for one
/// segment). Throws on an I/O failure so the caller can count it. Runs on a
/// background isolate (the UI isolate never does large file I/O).
///
/// With [keepKeywords], keywords the file already has stay as they are
/// ([mergeXmpMarks]).
Future<bool> writeEmbeddedXmpToJpeg(
  String path,
  XmpData data, {
  bool keepKeywords = false,
}) async {
  if (!isJpegPath(path)) return false;
  // ignore: avoid_slow_async_io — a cheap stat; skips spawning a worker.
  if (!await File(path).exists()) return false;
  return Isolate.run(() {
    final patched = setJpegXmp(
      File(path).readAsBytesSync(),
      data,
      keepKeywords: keepKeywords,
    );
    if (patched == null) return false;
    // Write-to-tmp + atomic rename (as for rotation): the file *is* the user's
    // original, so a crash mid-write must never leave a truncated JPEG. The
    // tmp sits in the same folder, so the rename never crosses a volume.
    final tmp = File('$path.cullxmp.tmp');
    try {
      tmp
        ..writeAsBytesSync(patched, flush: true)
        ..renameSync(path);
    } on Object {
      try {
        tmp.deleteSync();
      } on Object {
        // Best effort — a stray tmp next to the photo is harmless.
      }
      rethrow;
    }
    return true;
  });
}

/// Returns a copy of the JPEG [bytes] whose embedded XMP carries [data], or
/// `null` when the file is left alone: not a JPEG, a malformed header, Extended
/// XMP (split over several segments — rewriting only the main packet could
/// orphan the rest), a packet too big for one segment, or nothing to change.
/// Pure — unit-testable without touching the disk.
Uint8List? setJpegXmp(
  Uint8List bytes,
  XmpData data, {
  bool keepKeywords = false,
}) {
  if (bytes.length < 4 || bytes[0] != 0xFF || bytes[1] != 0xD8) return null;

  // Walk the header segments up to the scan data.
  int? xmpStart; // offset of the existing XMP segment's 0xFF
  int? xmpEnd; // offset just past it
  var insertAt = 2; // after SOI, or after the leading APP0/APP1 run
  var leadingRun = true;
  var offset = 2;
  while (true) {
    if (offset + 4 > bytes.length) return null; // truncated header
    if (bytes[offset] != 0xFF) return null; // not at a marker → give up
    final marker = bytes[offset + 1];
    if (marker == 0xFF) {
      offset++; // fill byte
      continue;
    }
    if (marker == 0xDA || marker == 0xD9) break; // scan data / end
    // Standalone markers carry no length.
    if (marker == 0x01 || (marker >= 0xD0 && marker <= 0xD7)) return null;
    final segLen = (bytes[offset + 2] << 8) | bytes[offset + 3];
    if (segLen < 2 || offset + 2 + segLen > bytes.length) return null;
    final dataStart = offset + 4;
    final end = offset + 2 + segLen;

    if (marker == 0xE1) {
      if (_startsWith(bytes, dataStart, end, _extendedSignature)) return null;
      if (_startsWith(bytes, dataStart, end, kJpegXmpSignature)) {
        if (xmpStart != null) return null; // two main packets: ambiguous
        xmpStart = offset;
        xmpEnd = end;
      }
    }
    // Keep a new packet next to JFIF/EXIF (APP0/APP1), where readers expect it.
    if (leadingRun && (marker == 0xE0 || marker == 0xE1)) {
      insertAt = end;
    } else {
      leadingRun = false;
    }
    offset = end;
  }

  String packet;
  if (xmpStart != null) {
    final payloadStart = xmpStart + 4 + kJpegXmpSignature.length;
    final existing = utf8.decode(
      Uint8List.sublistView(bytes, payloadStart, xmpEnd),
      allowMalformed: true,
    );
    try {
      packet = mergeXmpMarks(existing, data, keepKeywords: keepKeywords);
    } on Object {
      return null; // a packet we can't parse: don't clobber foreign metadata
    }
  } else {
    // No packet yet and nothing to say: leave the original alone rather than
    // adding an empty one.
    if (!hasMarks(data)) return null;
    // Born in merged form: re-merging a raw encodeXmp packet re-serialises it
    // once, which would rewrite the original again on the next identical
    // write. Merging straight away makes the second write a no-op.
    packet = mergeXmpMarks(
      encodeXmp(
        XmpData(
          rating: data.rating,
          color: data.color,
          flag: data.flag,
          keywords: data.keywords,
        ),
      ),
      data,
    );
  }

  final payload = [...latin1.encode(kJpegXmpSignature), ...utf8.encode(packet)];
  if (payload.length > _maxPayload) return null;
  final segLen = payload.length + 2;
  final segment = [0xFF, 0xE1, (segLen >> 8) & 0xFF, segLen & 0xFF, ...payload];

  if (xmpStart != null) {
    final old = Uint8List.sublistView(bytes, xmpStart, xmpEnd);
    if (_sameBytes(old, segment)) return null; // already up to date
    return (BytesBuilder(copy: false)
          ..add(Uint8List.sublistView(bytes, 0, xmpStart))
          ..add(segment)
          ..add(Uint8List.sublistView(bytes, xmpEnd!)))
        .toBytes();
  }
  return (BytesBuilder(copy: false)
        ..add(Uint8List.sublistView(bytes, 0, insertAt))
        ..add(segment)
        ..add(Uint8List.sublistView(bytes, insertAt)))
      .toBytes();
}

bool _startsWith(Uint8List bytes, int from, int end, String signature) {
  if (from + signature.length > end) return false;
  for (var i = 0; i < signature.length; i++) {
    if (bytes[from + i] != signature.codeUnitAt(i)) return false;
  }
  return true;
}

bool _sameBytes(Uint8List a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// Whether [data] carries any mark the embedded packet would record: a
/// rating, colour label, pick/reject flag or keyword.
bool hasMarks(XmpData data) =>
    data.rating != 0 ||
    data.color != ColorLabel.none ||
    data.flag != PickFlag.none ||
    data.keywords.isNotEmpty;
