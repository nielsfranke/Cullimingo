import 'package:cullimingo/core/text/unicode_latin.g.dart';

bool _isCombining(int c) => c >= 0x0300 && c <= 0x036F;

/// Composes Latin letters written as base + combining mark (macOS file
/// names: "u" + U+0308) into their single-character form ("ü"), so a path
/// from the file system equals the same name typed or sent by a server.
/// Accents are kept: "Muller" and "Müller" stay different. Covers the Latin
/// letters in practice; other scripts pass through unchanged.
String composeLatin(String text) {
  var hasMark = false;
  for (final c in text.codeUnits) {
    if (_isCombining(c)) {
      hasMark = true;
      break;
    }
  }
  if (!hasMark) return text;
  final out = <int>[];
  for (final c in text.runes) {
    if (_isCombining(c) && out.isNotEmpty) {
      final composed = latinCompositions[(out.last << 16) | c];
      if (composed != null) {
        out[out.length - 1] = composed;
        continue;
      }
    }
    out.add(c);
  }
  return String.fromCharCodes(out);
}

/// [text] without accents: "Château François Müller" →
/// "Chateau Francois Muller", composed or decomposed alike. For loose
/// searching only, never to compare paths.
String stripLatinAccents(String text) {
  final out = <int>[];
  for (final c in text.runes) {
    if (_isCombining(c)) continue;
    out.add(latinBases[c] ?? c);
  }
  return String.fromCharCodes(out);
}
