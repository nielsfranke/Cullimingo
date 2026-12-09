// XML fixtures are split across adjacent literals on purpose.
// ignore_for_file: missing_whitespace_between_adjacent_strings

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cullimingo/features/metadata/data/embedded_xmp.dart';
import 'package:cullimingo/features/metadata/data/jpeg_xmp_writer.dart';
import 'package:cullimingo/features/metadata/data/xmp_codec.dart';
import 'package:cullimingo/features/metadata/domain/xmp_data.dart';
import 'package:cullimingo/shared/models/cull_marks.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// One JPEG header segment: marker + 16-bit length + payload.
List<int> _segment(int marker, List<int> payload) {
  final len = payload.length + 2;
  return [0xFF, marker, (len >> 8) & 0xFF, len & 0xFF, ...payload];
}

const _xmpSig = 'http://ns.adobe.com/xap/1.0/\x00';

/// The "image data": SOS segment, scan bytes and EOI. Must survive untouched.
final List<int> _scan = [
  ..._segment(0xDA, [1, 2, 3, 4, 5, 6]),
  for (var i = 0; i < 300; i++) i & 0xFF == 0xFF ? 0x00 : i & 0xFF,
  0xFF, 0xD9, // EOI
];

Uint8List _jpeg({List<List<int>> header = const []}) => Uint8List.fromList([
  0xFF, 0xD8, // SOI
  ..._segment(0xE0, ascii.encode('JFIF\x00\x01\x01')),
  ...header.expand((s) => s),
  ..._segment(0xDB, List.filled(65, 7)), // DQT
  ..._scan,
]);

/// Counts the main-XMP APP1 segments in [bytes].
int _xmpSegments(Uint8List bytes) {
  final text = latin1.decode(bytes);
  return _xmpSig.allMatches(text).length;
}

bool _endsWithScan(Uint8List bytes) {
  final tail = bytes.sublist(bytes.length - _scan.length);
  return listEquals(tail, _scan);
}

XmpData _read(Uint8List bytes) =>
    decodeXmp(extractXmpPacket(utf8.decode(bytes, allowMalformed: true))!);

void main() {
  test('adds a packet to a JPEG without XMP, image data untouched', () {
    final out = setJpegXmp(
      _jpeg(),
      const XmpData(rating: 4, color: ColorLabel.red, keywords: ['beach']),
    )!;
    expect(_xmpSegments(out), 1);
    expect(_endsWithScan(out), isTrue);
    // Right after the JFIF APP0, i.e. before the DQT.
    final xmpAt = latin1.decode(out).indexOf(_xmpSig);
    final dqtAt = latin1.decode(out).indexOf('\xFF\xDB');
    expect(xmpAt, lessThan(dqtAt));
    final read = _read(out);
    expect(read.rating, 4);
    expect(read.color, ColorLabel.red);
    expect(read.keywords, ['beach']);
  });

  test('replaces an existing packet and keeps foreign properties', () {
    const foreign =
        '<x:xmpmeta xmlns:x="adobe:ns:meta/">'
        '<rdf:RDF xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#">'
        '<rdf:Description rdf:about="" '
        'xmlns:xmp="http://ns.adobe.com/xap/1.0/" '
        'xmlns:crs="http://ns.adobe.com/camera-raw-settings/1.0/" '
        'xmlns:photoshop="http://ns.adobe.com/photoshop/1.0/" '
        'xmp:Rating="1" crs:Exposure2012="+0.50" photoshop:City="Basel"/>'
        '</rdf:RDF></x:xmpmeta>';
    final input = _jpeg(
      header: [
        _segment(0xE1, [...latin1.encode(_xmpSig), ...utf8.encode(foreign)]),
      ],
    );
    final out = setJpegXmp(input, const XmpData(rating: 5))!;
    expect(_xmpSegments(out), 1);
    expect(_endsWithScan(out), isTrue);
    expect(_read(out).rating, 5);
    final text = utf8.decode(out, allowMalformed: true);
    expect(text, contains('crs:Exposure2012="+0.50"'));
    // IPTC the read model may not carry (empty here) is never cleared from
    // the original: only the marks are replaced.
    expect(text, contains('photoshop:City="Basel"'));
    // Merging into a foreign packet (namespaces it didn't declare yet: the
    // cullimingo flag, dc keywords) is stable at once — an identical second
    // write leaves the original alone.
    const marks = XmpData(
      rating: 5,
      flag: PickFlag.pick,
      keywords: ['beach'],
    );
    final merged = setJpegXmp(input, marks)!;
    expect(setJpegXmp(merged, marks), isNull);
  });

  test('a second identical write changes nothing', () {
    const data = XmpData(rating: 3, flag: PickFlag.pick);
    // The original must not be rewritten when nothing changed.
    final once = setJpegXmp(_jpeg(), data)!;
    expect(setJpegXmp(once, data), isNull);
  });

  test('leaves Extended XMP, non-JPEGs and broken headers alone', () {
    final extended = _jpeg(
      header: [
        _segment(0xE1, [
          ...latin1.encode('http://ns.adobe.com/xmp/extension/\x00'),
          1,
          2,
          3,
        ]),
      ],
    );
    expect(setJpegXmp(extended, const XmpData(rating: 2)), isNull);
    expect(
      setJpegXmp(
        Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0, 0]),
        const XmpData(rating: 2),
      ),
      isNull,
    );
    final truncated = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x40]);
    expect(setJpegXmp(truncated, const XmpData(rating: 2)), isNull);
  });

  test('writeEmbeddedXmpToJpeg round-trips through readEmbeddedXmp', () async {
    final dir = await Directory.systemTemp.createTemp('cull_xmp_');
    addTearDown(() => dir.delete(recursive: true));
    final jpg = File('${dir.path}/a.jpg')..writeAsBytesSync(_jpeg());
    final raw = File('${dir.path}/a.nef')..writeAsBytesSync([1, 2, 3]);

    expect(
      await writeEmbeddedXmpToJpeg(jpg.path, const XmpData(rating: 5)),
      isTrue,
    );
    expect((await readEmbeddedXmp(jpg.path))?.rating, 5);
    expect(_endsWithScan(jpg.readAsBytesSync()), isTrue);
    // No temp file left behind; RAWs are never touched.
    expect(dir.listSync().map((e) => p.basename(e.path)).toSet(), {
      'a.jpg',
      'a.nef',
    });
    expect(
      await writeEmbeddedXmpToJpeg(raw.path, const XmpData(rating: 5)),
      isFalse,
    );
    expect(raw.readAsBytesSync(), [1, 2, 3]);
  });

  test('an unmarked JPEG without XMP gets no empty packet', () {
    expect(setJpegXmp(_jpeg(), const XmpData()), isNull);
  });
}
