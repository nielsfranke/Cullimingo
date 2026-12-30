/// Keywords as text (`dc:subject` and `lr:hierarchicalSubject`, Phase 4).
///
/// A keyword with levels is one entry with its levels joined by `|`, broadest
/// first: `animals|dogs|chihuahua` (GitHub #46). Pure, so the keyword editor's
/// text ⇄ list conversion can be unit tested without a widget.
library;

/// Separates the levels of a keyword, as Lightroom and darktable store them.
const String kKeywordLevelSeparator = '|';

/// The levels of [keyword], broadest first. One entry for a plain keyword.
List<String> keywordLevels(String keyword) => [
  for (final level in keyword.split(kKeywordLevelSeparator))
    if (level.trim().isNotEmpty) level.trim(),
];

/// Whether [keyword] has more than one level.
bool hasKeywordLevels(String keyword) => keywordLevels(keyword).length > 1;

/// [keywords] in stored form: levels trimmed, empty levels and entries
/// dropped, duplicates removed, first-seen order kept.
List<String> normalizeKeywords(Iterable<String> keywords) => {
  for (final keyword in keywords)
    if (keywordLevels(keyword).join(kKeywordLevelSeparator) case final k
        when k.isNotEmpty)
      k,
}.toList();

/// Every level of [keywords] as a word of its own, without duplicates — what
/// `dc:subject` and IIM get, since neither knows levels.
List<String> flattenKeywords(Iterable<String> keywords) => {
  for (final keyword in keywords) ...keywordLevels(keyword),
}.toList();

// A quoted entry, up to the next comma. Quotes inside are doubled.
final RegExp _quoted = RegExp(r'\s*"((?:[^"]|"")*)"\s*(?=,|$)');

/// Splits a comma-separated [text] into keywords, with `|` between levels
/// ([normalizeKeywords]). A keyword containing a comma is written in quotes.
List<String> parseKeywords(String text) {
  final out = <String>[];
  var pos = 0;
  while (pos < text.length) {
    final quoted = _quoted.matchAsPrefix(text, pos);
    if (quoted != null) {
      out.add(quoted.group(1)!.replaceAll('""', '"'));
      pos = quoted.end + 1;
      continue;
    }
    final comma = text.indexOf(',', pos);
    final end = comma < 0 ? text.length : comma;
    out.add(text.substring(pos, end));
    pos = end + 1;
  }
  return normalizeKeywords(out);
}

/// Joins [keywords] back into the comma-separated form shown in the editor.
String formatKeywords(List<String> keywords) => [
  for (final keyword in keywords) _editable(keyword),
].join(', ');

String _editable(String keyword) {
  final text = keywordLevels(keyword).join(' $kKeywordLevelSeparator ');
  return text.contains(',') || text.startsWith('"')
      ? '"${text.replaceAll('"', '""')}"'
      : text;
}

/// [keyword] for display, e.g. `animals › dogs › chihuahua`.
String displayKeyword(String keyword) => keywordLevels(keyword).join(' › ');
