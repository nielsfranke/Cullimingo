import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cullimingo/features/metadata/data/xmp_codec.dart';
import 'package:cullimingo/features/metadata/domain/xmp_data.dart';

/// The APP1 signature of a standard XMP packet (`XMP Part 3`, §1.1.3).
const String kJpegXmpSignature = 'http://ns.adobe.com/xap/1.0/\x00';

/// How many bytes from the start of an image we scan for the XMP packet. The
/// standard XMP APP1 segment sits near the file header and a single JPEG marker
/// caps at 64 KB; 256 KB is a generous bound that keeps the read cheap even on
/// large files.
const int _scanBytes = 256 * 1024;

/// Extracts the XMP packet (`<x:xmpmeta>…</x:xmpmeta>`) embedded in image
/// [content], or `null` if there is none. Pure: slices between the packet's
/// literal start/end tags, so it tolerates the surrounding binary of a JPEG.
String? extractXmpPacket(String content) {
  const start = '<x:xmpmeta';
  const end = '</x:xmpmeta>';
  final from = content.indexOf(start);
  if (from < 0) return null;
  final to = content.indexOf(end, from);
  if (to < 0) return null;
  return content.substring(from, to + end.length);
}

/// Reads rating/label/keywords from the XMP embedded *inside* the image at
/// [path] — what Capture One / Lightroom write into an exported JPEG/HEIC/TIFF
/// (which carries no `.xmp` sidecar). Returns `null` when the file has no
/// readable packet. A JPEG's packet is looked up the way the writer finds it
/// (`setJpegXmp`), so the writer never replaces something that was not read.
/// Otherwise only a bounded prefix is scanned, so it stays cheap; still, call
/// it off the UI isolate for large batches.
Future<XmpData?> readEmbeddedXmp(String path) async {
  RandomAccessFile? raf;
  try {
    raf = await File(path).open();
    final length = await raf.length();
    final segment = await _jpegXmpPacket(raf, length);
    if (segment != null) {
      try {
        final data = decodeXmpOrNull(segment);
        if (data != null) return data;
      } on Object {
        // Not XML as a whole: the scan below may still find a packet in it.
      }
    }
    await raf.setPosition(0);
    final count = length < _scanBytes ? length : _scanBytes;
    final bytes = await raf.read(count);
    final packet = extractXmpPacket(utf8.decode(bytes, allowMalformed: true));
    if (packet == null) return null;
    return decodeXmpOrNull(packet);
  } on Object {
    return null;
  } finally {
    await raf?.close();
  }
}

/// The first standard XMP segment in the header of the JPEG [raf], wherever it
/// sits before the image data, or null. Reads in blocks, so a damaged file full
/// of fill bytes or tiny segments costs no more than reading it once.
Future<String?> _jpegXmpPacket(RandomAccessFile raf, int length) async {
  const blockBytes = 64 * 1024;
  var block = Uint8List(0);
  var blockStart = 0;

  // Makes [count] bytes at [offset] available in [block]; false past the end.
  Future<bool> load(int offset, int count) async {
    if (offset + count > length) return false;
    if (offset < blockStart || offset + count > blockStart + block.length) {
      await raf.setPosition(offset);
      block = await raf.read(count > blockBytes ? count : blockBytes);
      blockStart = offset;
    }
    return offset + count <= blockStart + block.length;
  }

  if (!await load(0, 2) || block[0] != 0xFF || block[1] != 0xD8) return null;
  var offset = 2;
  while (true) {
    // Only awaited at a block's end: most steps stay in memory.
    if (offset + 4 > blockStart + block.length && !await load(offset, 4)) {
      return null;
    }
    final at = offset - blockStart;
    if (block[at] != 0xFF) return null;
    final marker = block[at + 1];
    if (marker == 0xFF) {
      offset++; // fill byte
      continue;
    }
    // Image data, end, or a marker that carries no length.
    if (marker == 0xDA || marker == 0xD9 || marker == 0x01) return null;
    if (marker >= 0xD0 && marker <= 0xD7) return null;
    final size = (block[at + 2] << 8) | block[at + 3];
    final end = offset + 2 + size;
    if (size < 2 || end > length) return null;
    final from = offset + 4 + kJpegXmpSignature.length;
    if (marker == 0xE1 && from <= end) {
      if (!await load(offset, 2 + size)) return null;
      final signature = latin1.decode(
        Uint8List.sublistView(
          block,
          offset + 4 - blockStart,
          from - blockStart,
        ),
      );
      if (signature == kJpegXmpSignature) {
        return utf8.decode(
          Uint8List.sublistView(block, from - blockStart, end - blockStart),
          allowMalformed: true,
        );
      }
    }
    offset = end;
    // Skipped past the block: the next load starts there.
    if (offset > blockStart + block.length) {
      if (!await load(offset, 4)) return null;
    }
  }
}
