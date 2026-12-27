import 'dart:collection';
import 'dart:io';
import 'dart:math';

import 'package:cullimingo/core/files/exif_values.dart';
import 'package:cullimingo/core/files/image_dimensions.dart';
import 'package:cullimingo/core/files/nikon_shutter_count.dart';
import 'package:exif/exif.dart';
import 'package:flutter/foundation.dart';

/// The handful of EXIF fields the cull workflow needs: capture time (drives the
/// grid sort and Phase 3 rename tokens), camera and its serial, pixel
/// dimensions, and the GPS position (drives reverse geocoding for the IPTC
/// location fields).
class PhotoExif {
  /// Creates an EXIF summary.
  const PhotoExif({
    this.capturedAt,
    this.camera,
    this.cameraSerial,
    this.shutterCount,
    this.width,
    this.height,
    this.latitude,
    this.longitude,
    this.orientation,
    this.exposureBias,
    this.exposureTime,
  });

  /// EXIF DateTimeOriginal, when present.
  final DateTime? capturedAt;

  /// "Make Model", deduplicated (e.g. `Sony ILCE-7M4`).
  final String? camera;

  /// The camera body's serial number (`EXIF BodySerialNumber`), when the
  /// camera writes the standard tag. Sony keeps it in its maker note only.
  final String? cameraSerial;

  /// Total shutter count recorded by the camera, when available.
  final int? shutterCount;

  /// EXIF orientation (1–8), when present; null if the file has no tag.
  final int? orientation;

  /// Full-image pixel width, when present.
  final int? width;

  /// Full-image pixel height, when present.
  final int? height;

  /// GPS latitude in decimal degrees (south negative), when present.
  final double? latitude;

  /// GPS longitude in decimal degrees (west negative), when present.
  final double? longitude;

  /// Exposure compensation in EV (`EXIF ExposureBiasValue`), when present.
  /// Drives exposure-bracket grouping.
  final double? exposureBias;

  /// Shutter speed in seconds (`EXIF ExposureTime`), when present. Bracket
  /// grouping uses it to allow the long gaps long exposures cause.
  final double? exposureTime;

  /// True when nothing useful was found.
  bool get isEmpty =>
      capturedAt == null &&
      camera == null &&
      cameraSerial == null &&
      shutterCount == null &&
      width == null &&
      height == null &&
      latitude == null &&
      longitude == null &&
      orientation == null &&
      exposureBias == null &&
      exposureTime == null;
}

/// Header prefixes [readPhotoExif] parses from memory before falling back to
/// the file itself: a JPEG's whole EXIF block fits the first (APP1 is capped
/// at 64 KB), a TIFF-based RAW's IFD0/EXIF/GPS IFDs the second.
const List<int> kExifHeadSizes = [64 * 1024, 1024 * 1024];

/// Reads [PhotoExif] from [file] (no full decode, works on JPEG, HEIF and
/// TIFF-based RAW). Returns an empty result on any error, so a missing/odd
/// header never breaks a scan.
///
/// The import scan reads every file on a card, so this has to be cheap. The
/// `exif` package's file reader seeks and reads a few bytes at a time — a
/// Nikon NEF took ~190 000 read calls and ~180 ms, warm cache — and by
/// default also decodes maker notes and thumbnails nobody here uses. So the
/// header is read in one go and parsed from memory without those
/// ([kExifHeadSizes]); what lies further in is fetched where the parser looks
/// for it. Only HEIF/AVIF go through the package's file reader.
Future<PhotoExif> readPhotoExif(File file) async {
  final (tags, count) = await _readTags(file);
  var width = _int(tags['EXIF ExifImageWidth'] ?? tags['Image ImageWidth']);
  var height = _int(tags['EXIF ExifImageLength'] ?? tags['Image ImageLength']);
  // Fall back to the image's own header (JPEG frame / PNG IHDR / HEIF `ispe`)
  // when EXIF has no pixel-dimension tags — many processed/exported JPEGs drop
  // them and HEIF/AVIF never carry them, but the file still knows its true size,
  // so the inspector need not show "—".
  if (width == null || height == null) {
    final header = await readImageDimensions(file);
    if (header != null) {
      width ??= header.width;
      height ??= header.height;
    }
  }
  final cr3Serial = tags.isEmpty ? await _cr3Serial(file) : null;
  if (tags.isEmpty && width == null && height == null && cr3Serial == null) {
    return const PhotoExif();
  }

  return _fromTags(
    tags,
    width: width,
    height: height,
    cameraSerial: cr3Serial,
    shutterCount: count,
  );
}

/// The body serial of a Canon `.CR3`, or null for any other file. The `exif`
/// package can't walk CR3 and the embedded preview doesn't carry the serial:
/// it sits in the `CMT2` box, a small TIFF block holding the EXIF IFD, within
/// the `moov` box at the start of the file.
Future<String?> _cr3Serial(File file) async {
  try {
    final raf = await file.open();
    final Uint8List head;
    try {
      head = await raf.read(kExifHeadSizes.first);
    } finally {
      await raf.close();
    }
    if (!_isIsoBmff(head) || String.fromCharCodes(head, 8, 12) != 'crx ') {
      return null;
    }
    final at = String.fromCharCodes(head).indexOf('CMT2');
    if (at < 4) return null;
    // The box's 32-bit size precedes its name and counts both.
    final size = ByteData.sublistView(head, at - 4, at).getUint32(0);
    final end = at - 4 + size;
    if (size <= 8 || end > head.length) return null;
    final tags = await readExifFromBytes(
      Uint8List.sublistView(head, at + 4, end),
      details: false,
    );
    return exifText(tags, 'Image BodySerialNumber');
  } on Object {
    return null;
  }
}

/// The standard IFD0/EXIF/GPS tags of [file], as [readPhotoExif] reads them;
/// empty when it has none the reader understands. HEIF/AVIF then still get
/// the header-based dimension pass (they carry an `ispe` box).
@visibleForTesting
Future<Map<String, IfdTag>> readExifTags(File file) async =>
    (await _readTags(file)).$1;

typedef _Header = (Map<String, IfdTag>, int?);
const _Header _emptyHeader = (<String, IfdTag>{}, null);

Future<_Header> _parseHeader(List<int> buffer) async {
  var bytes = buffer;
  var tags = await readExifFromBytes(bytes, details: false);
  // The package can miss APP1 after JPEG fill bytes. Retry only the
  // bounded TIFF payload, keeping standard tags and the count together.
  if (tags.isEmpty) {
    final range = jpegExifRange(bytes);
    if (range != null) {
      bytes = bytes.sublist(range.base, range.limit);
      tags = await readExifFromBytes(bytes, details: false);
    }
  }
  final make = exifText(tags, 'Image Make');
  final offset = _int(tags['Image ExifOffset']);
  if (offset == null || make?.toUpperCase().startsWith('NIKON') != true) {
    return (tags, null);
  }
  try {
    return (tags, nikonShutterCount(bytes, offset));
  } on Object {
    // A short prefix needs another pass. A damaged or unreadable maker
    // note in the final pass must not discard the standard EXIF fields.
    if (bytes is ExifHeadBytes && bytes.cut) rethrow;
    return (tags, null);
  }
}

Future<_Header> _readTags(File file) async {
  final RandomAccessFile raf;
  try {
    raf = await file.open();
  } on FileSystemException {
    return _emptyHeader;
  }
  try {
    final length = await raf.length();
    for (final size in kExifHeadSizes) {
      final whole = size >= length;
      final head = await raf.read(whole ? length : size);
      await raf.setPosition(0);
      // HEIF/AVIF keep their Exif item wherever the muxer put it (past 1 MB
      // in a Sony HIF); the reader's box walk already finds it in a few
      // large reads, so don't buffer a prefix for nothing.
      if (!whole && _isIsoBmff(head)) break;
      final bytes = ExifHeadBytes(head, length);
      try {
        final header = await _parseHeader(bytes);
        // Never looked past the prefix: this is exactly what reading the
        // whole file would give. Otherwise values may be missing or halved
        // (the package doesn't fail on them), so read more.
        if (!bytes.cut) return header;
      } on Object {
        // Offsets past the prefix (or a truncated structure): read more —
        // unless the parser failed on bytes it did have.
        if (!bytes.cut) return _emptyHeader;
      }
      if (size == kExifHeadSizes.last) {
        try {
          return await _parseHeader(ExifHeadBytes(head, length, file: raf));
        } on Object {
          return _emptyHeader;
        }
      }
    }
  } on FileSystemException {
    return _emptyHeader;
  } finally {
    await raf.close();
  }
  try {
    return (await readExifFromFile(file, details: false), null);
  } on Object {
    return _emptyHeader;
  }
}

/// The first bytes of a file of [length] bytes, posing as the whole file for
/// the `exif` package. The package reads nothing past the end without saying
/// so; this list notes in [cut] when the parser wanted bytes that weren't read,
/// or fetches them from `file` when given one.
@visibleForTesting
class ExifHeadBytes extends ListBase<int> {
  /// Wraps [_head], the start of a file of [length] bytes.
  ExifHeadBytes(this._head, this._length, {this._file});

  /// Bytes fetched at once past the head: the parser reads a few at a time.
  static const int _windowSize = 64 * 1024;

  final Uint8List _head;
  final int _length;
  final RandomAccessFile? _file;
  Uint8List _window = Uint8List(0);
  int _windowAt = 0;

  /// Whether the parser asked for bytes beyond the head that weren't fetched.
  bool cut = false;

  @override
  int get length => _length;

  @override
  set length(int _) => throw UnsupportedError('read-only');

  @override
  int operator [](int index) {
    if (index < _head.length) return _head[index];
    final far = _far(index, index + 1);
    if (far.isEmpty) throw RangeError.index(index, this);
    return far.first;
  }

  @override
  void operator []=(int index, int value) =>
      throw UnsupportedError('read-only');

  @override
  List<int> sublist(int start, [int? end]) {
    final to = end ?? _length;
    if (to <= _head.length) return _head.sublist(start, to);
    return _far(start, to);
  }

  /// Bytes [start]..[end], reaching past the head: from the file, or else only
  /// the part the head has, with [cut] set.
  Uint8List _far(int start, int end) {
    final file = _file;
    if (file == null) {
      cut = true;
      return _head.sublist(min(start, _head.length));
    }
    if (start < _windowAt || end > _windowAt + _window.length) {
      file.setPositionSync(start);
      _window = file.readSync(max(_windowSize, end - start));
      _windowAt = start;
    }
    final from = start - _windowAt;
    return _window.sublist(from, min(end - _windowAt, _window.length));
  }
}

// An ISO base-media file (HEIF, HEIC, AVIF): a `ftyp` box at the start.
bool _isIsoBmff(List<int> head) =>
    head.length >= 8 &&
    head[4] == 0x66 && // f
    head[5] == 0x74 && // t
    head[6] == 0x79 && // y
    head[7] == 0x70; // p

/// Reads [PhotoExif] from in-memory [bytes] — used to pull EXIF out of a RAW's
/// embedded preview JPEG (extracted by LibRaw) for container formats like Fuji
/// `.RAF` whose EXIF the file-based reader can't reach. Pixel dimensions are
/// deliberately *not* returned: the preview is a downscaled render, so its size
/// isn't the full image's. Returns an empty result on any error.
Future<PhotoExif> readPhotoExifBytes(Uint8List bytes) async {
  try {
    final (tags, count) = await _parseHeader(bytes);
    return _fromTags(tags, shutterCount: count);
  } on Object {
    return const PhotoExif();
  }
}

PhotoExif _fromTags(
  Map<String, IfdTag> tags, {
  int? width,
  int? height,
  String? cameraSerial,
  int? shutterCount,
}) {
  return PhotoExif(
    capturedAt: _parseExifDate(
      exifText(tags, 'EXIF DateTimeOriginal') ??
          exifText(tags, 'Image DateTime'),
    ),
    camera: _camera(tags),
    cameraSerial: cameraSerial ?? exifText(tags, 'EXIF BodySerialNumber'),
    shutterCount: shutterCount,
    width: width,
    height: height,
    latitude: _gpsCoordinate(
      tags['GPS GPSLatitude'],
      tags['GPS GPSLatitudeRef'],
      negativeRef: 'S',
      limit: 90,
    ),
    longitude: _gpsCoordinate(
      tags['GPS GPSLongitude'],
      tags['GPS GPSLongitudeRef'],
      negativeRef: 'W',
      limit: 180,
    ),
    orientation: _orientation(tags),
    exposureBias: exifNum(tags, 'EXIF ExposureBiasValue'),
    exposureTime: exifNum(tags, 'EXIF ExposureTime'),
  );
}

/// Reads the EXIF `Image Orientation` value (1–8) numerically — the tag's
/// `printable` is a human string ("Rotated 90 CW"), so we take the raw value.
/// Null when absent or out of the valid 1–8 range.
int? _orientation(Map<String, IfdTag> tags) {
  final parts = tags['Image Orientation']?.values.toList();
  if (parts == null || parts.isEmpty) return null;
  final first = parts.first;
  final n = first is int ? first : int.tryParse('$first');
  if (n == null || n < 1 || n > 8) return null;
  return n;
}

/// Converts an EXIF GPS coordinate — a deg/min/sec rational triple plus a
/// hemisphere ref — to signed decimal degrees. Null for anything malformed or
/// out of range, so junk GPS blocks never produce a bogus position.
double? _gpsCoordinate(
  IfdTag? value,
  IfdTag? ref, {
  required String negativeRef,
  required double limit,
}) {
  if (value == null) return null;
  final parts = value.values.toList();
  if (parts.isEmpty) return null;
  double? part(int i) {
    if (i >= parts.length) return 0;
    final v = parts[i];
    if (v is Ratio) {
      return v.denominator == 0 ? null : v.numerator / v.denominator;
    }
    if (v is num) return v.toDouble();
    return null;
  }

  final deg = part(0);
  final min = part(1);
  final sec = part(2);
  if (deg == null || min == null || sec == null) return null;
  var out = deg + min / 60 + sec / 3600;
  final hemisphere = ref?.printable.trim().toUpperCase() ?? '';
  if (hemisphere.startsWith(negativeRef)) out = -out;
  if (out.abs() > limit) return null;
  // (0,0) is the classic "GPS block present but never got a fix" value; a
  // single zero axis is judged by the caller pairing lat+lon.
  return out;
}

/// Parses the EXIF `YYYY:MM:DD HH:MM:SS` timestamp format.
DateTime? _parseExifDate(String? raw) {
  if (raw == null) return null;
  final m = RegExp(
    r'^(\d{4}):(\d{2}):(\d{2})\s+(\d{2}):(\d{2}):(\d{2})',
  ).firstMatch(raw.trim());
  if (m == null) return null;
  final month = int.parse(m[2]!);
  final day = int.parse(m[3]!);
  // The all-zero placeholder ("0000:00:00 00:00:00", camera clock never set)
  // matches the regex, and DateTime() would happily normalise month/day 0 to
  // a year ~-1 date — sorting the photo to the top of the grid and feeding
  // nonsense into rename tokens. Treat any impossible date as "unknown".
  if (month < 1 || month > 12 || day < 1 || day > 31) return null;
  final year = int.parse(m[1]!);
  final hour = int.parse(m[4]!);
  final minute = int.parse(m[5]!);
  final second = int.parse(m[6]!);
  if (hour > 23 || minute > 59 || second > 59) return null;
  final dt = DateTime(year, month, day, hour, minute, second);
  // DateTime() also rolls over a day the month doesn't have (Feb 31 → Mar 3),
  // filing the photo under the wrong day. Reject it instead.
  if (dt.month != month || dt.day != day) return null;
  return dt;
}

String? _camera(Map<String, IfdTag> tags) {
  final make = tags['Image Make']?.printable.trim();
  final model = tags['Image Model']?.printable.trim();
  if (model == null || model.isEmpty) {
    return (make == null || make.isEmpty) ? null : make;
  }
  if (make == null || make.isEmpty || model.startsWith(make)) return model;
  return '$make $model';
}

int? _int(IfdTag? tag) => int.tryParse(tag?.printable.trim() ?? '');
