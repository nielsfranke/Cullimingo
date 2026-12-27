/// The TIFF bounds inside a JPEG's EXIF APP1, if present. Skip other
/// segments and optional fill bytes, stopping before compressed image data.
({int base, int limit})? jpegExifRange(List<int> bytes) {
  if (bytes.length < 8 || bytes[0] != 0xff || bytes[1] != 0xd8) return null;
  var pos = 2;
  while (pos + 4 <= bytes.length && bytes[pos] == 0xff) {
    final marker = bytes[pos + 1];
    if (marker == 0xff) {
      pos++;
      continue;
    }
    if (marker == 0xda || marker == 0xd9) return null;
    final size = bytes[pos + 2] * 256 + bytes[pos + 3];
    final end = pos + 2 + size;
    if (size < 2 || end > bytes.length) return null;
    if (marker == 0xe1 &&
        size >= 16 &&
        String.fromCharCodes(bytes, pos + 4, pos + 10) == 'Exif\x00\x00') {
      return (base: pos + 10, limit: end);
    }
    pos = end;
  }
  return null;
}

/// Nikon's total ShutterCount, including electronic exposures. Read just the
/// two directories needed from the same buffered bytes as the EXIF reader.
/// [exifOffset] is the standard Image ExifOffset relative to the outer TIFF.
int? nikonShutterCount(List<int> bytes, int exifOffset) {
  if (bytes.length < 8) return null;
  // Never follow an offset out of APP1 into JPEG image data.
  final range = jpegExifRange(bytes);
  final base = range?.base ?? 0;
  final limit = range?.limit ?? bytes.length;
  final outer = _Tiff.open(bytes, base, limit);
  final entry = outer?.entry(exifOffset, 0x927c); // EXIF MakerNote
  if (outer == null || entry == null || outer.u16(entry + 2) != 7) {
    return null;
  }
  final note = base + outer.u32(entry + 8);
  final size = outer.u32(entry + 4);
  if (size < 18 ||
      note + size > limit ||
      String.fromCharCodes(bytes, note, note + 7) != 'Nikon\x00\x02') {
    return null;
  }
  // Nikon type 2 notes contain an independent TIFF with its own byte order.
  final inner = _Tiff.open(bytes, note + 10, note + size);
  if (inner == null) return null;
  final count = inner.entry(inner.u32(inner.base + 4), 0x00a7);
  if (count == null || inner.u16(count + 2) != 4 || inner.u32(count + 4) != 1) {
    return null;
  }
  return inner.u32(count + 8);
}

class _Tiff {
  _Tiff(this.bytes, this.base, this.limit, {required this.little});

  final List<int> bytes;
  final int base;
  final int limit;
  final bool little;

  static _Tiff? open(List<int> bytes, int base, int limit) {
    if (base + 8 > limit) return null;
    final order = String.fromCharCodes(bytes, base, base + 2);
    if (order != 'II' && order != 'MM') return null;
    final tiff = _Tiff(bytes, base, limit, little: order == 'II');
    return tiff.u16(base + 2) == 42 ? tiff : null;
  }

  int u16(int at) =>
      little ? bytes[at] | bytes[at + 1] << 8 : bytes[at] << 8 | bytes[at + 1];

  int u32(int at) =>
      little ? u16(at) | u16(at + 2) << 16 : u16(at) << 16 | u16(at + 2);

  int? entry(int offset, int tag) {
    if (offset < 8 || offset > limit - base - 2) return null;
    final start = base + offset;
    final n = u16(start);
    if (start + 2 + n * 12 > limit) return null;
    for (var i = 0; i < n; i++) {
      final at = start + 2 + i * 12;
      if (u16(at) == tag) return at;
    }
    return null;
  }
}
