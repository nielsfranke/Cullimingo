import 'package:cullimingo/features/metadata/domain/keyword_text.dart';
import 'package:xml/xml.dart';

/// Dublin Core: `dc:subject` holds the flat keywords.
const String kDcNs = 'http://purl.org/dc/elements/1.1/';

/// Lightroom's namespace: `lr:hierarchicalSubject` holds keywords with their
/// levels, which darktable, digiKam and Bridge use too (GitHub #46).
const String kLightroomNs = 'http://ns.adobe.com/lightroom/1.0/';

/// The prefix of darktable's own tags (`darktable|format|arw`). They are never
/// shown and never removed.
const String kDarktableTagPrefix = 'darktable|';

/// The raw entries of both keyword fields in an XMP packet.
typedef PacketKeywords = ({List<String> subjects, List<String> hierarchical});

/// Reads both keyword fields of [doc] by namespace and across every top-level
/// `rdf:Description`: exactly what a merge replaces, so nothing is removed
/// that was never read.
PacketKeywords packetKeywords(XmlDocument doc) {
  final subjects = <String>[];
  final hierarchical = <String>[];
  for (final el in doc.descendants.whereType<XmlElement>()) {
    final into = switch (el.name.local) {
      'subject' when elementNamespace(el) == kDcNs => subjects,
      'hierarchicalSubject' when elementNamespace(el) == kLightroomNs =>
        hierarchical,
      _ => null,
    };
    if (into == null || !_isTopLevel(el)) continue;
    for (final li in el.descendants.whereType<XmlElement>()) {
      if (li.name.local != 'li') continue;
      final text = li.innerText.trim();
      if (text.isNotEmpty) into.add(text);
    }
  }
  return (subjects: subjects, hierarchical: hierarchical);
}

bool _isTopLevel(XmlElement property) {
  final description = property.parent;
  final rdf = description?.parent;
  return description is XmlElement &&
      description.name.local == 'Description' &&
      rdf is XmlElement &&
      rdf.name.local == 'RDF';
}

/// The keywords a packet stands for: every entry of the field with levels
/// except darktable's own, then the flat words that are no level of any of
/// them. A literal `|` in a flat word (older Cullimingo versions wrote those)
/// separates levels too.
List<String> keywordsOf(PacketKeywords packet, {required bool darktable}) {
  final paths = normalizeKeywords([
    for (final tag in packet.hierarchical)
      if (!tag.startsWith(kDarktableTagPrefix)) tag,
  ]);
  final levels = flattenKeywords(paths).toSet();
  final flat = withoutDarktableTags(
    packet.subjects,
    darktable ? packet.hierarchical : const [],
  );
  return normalizeKeywords([
    ...paths,
    for (final word in flat)
      if (!levels.contains(word)) word,
  ]);
}

/// [keywords] without darktable's automatic tags: darktable writes its
/// internal `darktable|format|arw`-style tags into a sidecar as hierarchical
/// keywords, which flatten into `dc:subject` as "darktable", "format", "arw".
/// A word that is also part of a user tag in [hierarchical] stays.
List<String> withoutDarktableTags(
  List<String> keywords,
  List<String> hierarchical,
) {
  final internal = <String>{};
  final user = <String>{};
  for (final tag in hierarchical) {
    (tag.startsWith(kDarktableTagPrefix) ? internal : user).addAll(
      tag.split(kKeywordLevelSeparator),
    );
  }
  if (internal.isEmpty) return keywords;
  return [
    for (final k in keywords)
      if (!internal.contains(k) || user.contains(k)) k,
  ];
}

/// The namespace URI of [e]. xml 7 does not resolve these at parse time, so
/// the prefix is looked up in the in-scope bindings.
String? elementNamespace(XmlElement e) =>
    e.name.namespaceUri ?? lookupXmlPrefix(e, e.name.prefix ?? '');

/// What [prefix] is bound to at [scope] (nearest declaration wins).
String? lookupXmlPrefix(XmlElement scope, String prefix) {
  for (final n in scope.namespaces) {
    if (n.prefix == prefix) return n.uri;
  }
  return null;
}
