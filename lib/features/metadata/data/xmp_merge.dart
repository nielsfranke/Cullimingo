import 'package:cullimingo/features/metadata/data/xmp_codec.dart';
import 'package:cullimingo/features/metadata/data/xmp_keywords.dart';
import 'package:cullimingo/features/metadata/domain/keyword_text.dart';
import 'package:cullimingo/features/metadata/domain/xmp_data.dart';
import 'package:flutter/foundation.dart' show listEquals, setEquals;
import 'package:xml/xml.dart';

// The namespace URIs encodeXmp writes under.
const String _nsXmp = 'http://ns.adobe.com/xap/1.0/';
const String _nsPhotoshop = 'http://ns.adobe.com/photoshop/1.0/';
const String _nsIptcCore = 'http://iptc.org/std/Iptc4xmpCore/1.0/xmlns/';
const String _nsIptcExt = 'http://iptc.org/std/Iptc4xmpExt/2008-02-29/';
const String _nsXmpRights = 'http://ns.adobe.com/xap/1.0/rights/';
const String _nsPlus = 'http://ns.useplus.org/ldf/xmp/1.0/';
const String _nsTiff = 'http://ns.adobe.com/tiff/1.0/';

/// The reserved `xml:` namespace (for `xml:lang`), bound in every document.
const String _nsXml = 'http://www.w3.org/XML/1998/namespace';

/// Every property [encodeXmp] can write, keyed by namespace URI. A merge
/// removes exactly these from the existing packet — attribute *or* element
/// form, wherever they live — and re-adds the current values. Everything else
/// (`crs:*` develop settings and crop, GPS, …) is
/// foreign and passes through untouched. Keep this in sync with [encodeXmp]:
/// a property written but not listed here duplicates on every merge; one
/// listed but no longer written can never be cleared.
const Map<String, Set<String>> _ownedByNs = {
  _nsXmp: {'Rating', 'Label'},
  kCullimingoNs: {'flag', 'StackId', 'EditStatus'},
  kDarktableNs: {'colorlabels'},
  _nsTiff: {'Orientation'},
  kDcNs: {'subject', 'description', 'title', 'rights', 'creator'},
  kLightroomNs: {'hierarchicalSubject'},
  _nsPhotoshop: {
    'DateCreated',
    'Headline',
    'AuthorsPosition',
    'Credit',
    'Source',
    'Instructions',
    'City',
    'State',
    'Country',
    'TransmissionReference',
    'CaptionWriter',
    'Category',
    'Urgency',
    'SupplementalCategories',
  },
  _nsIptcCore: {
    'Location',
    'CountryCode',
    'IntellectualGenre',
    'AltTextAccessibility',
    'SubjectCode',
    'Scene',
    'CreatorContactInfo',
  },
  _nsIptcExt: {
    'AISystemUsed',
    'AISystemVersionUsed',
    'AIPromptInformation',
    'AIPromptWriterName',
    'AddlModelInfo',
    'DigImageGUID',
    'DigitalSourceType',
    'PersonInImage',
    'OrganisationInImageName',
    'OrganisationInImageCode',
    'Event',
    'ModelAge',
    'LocationCreated',
    'LocationShown',
    'ArtworkOrObject',
    'RegistryId',
  },
  _nsXmpRights: {'WebStatement', 'Marked', 'UsageTerms'},
  _nsPlus: {
    'ModelReleaseStatus',
    'PropertyReleaseStatus',
    'MinorModelAgeDisclosure',
    'ImageSupplierImageID',
    'ImageSupplier',
    'ImageCreator',
    'CopyrightOwner',
    'Licensor',
    'ModelReleaseID',
    'PropertyReleaseID',
  },
};

/// The marks subset of [_ownedByNs] — rating, colour label, pick/reject and
/// keywords. [mergeXmpMarks] touches only these, so writing into an original
/// file (an embedded JPEG packet, #32) never clears camera or Lightroom IPTC
/// (copyright, creator, city…) that the read model may not carry.
const Map<String, Set<String>> _marksOwnedByNs = {
  _nsXmp: {'Rating', 'Label'},
  kCullimingoNs: {'flag'},
  kDcNs: {'subject'},
  kLightroomNs: {'hierarchicalSubject'},
};

/// Preferred prefixes when the existing packet has no binding of its own.
const Map<String, String> _canonicalPrefix = {
  _nsXmp: 'xmp',
  kCullimingoNs: 'cullimingo',
  kDarktableNs: 'darktable',
  _nsTiff: 'tiff',
  kDcNs: 'dc',
  kLightroomNs: 'lr',
  _nsPhotoshop: 'photoshop',
  _nsIptcCore: 'Iptc4xmpCore',
  _nsIptcExt: 'Iptc4xmpExt',
  _nsXmpRights: 'xmpRights',
  _nsPlus: 'plus',
  'http://www.w3.org/1999/02/22-rdf-syntax-ns#': 'rdf',
};

/// Rewrites [existing] (a full XMP packet) so it carries [data]'s values for
/// every Cullimingo-owned property while leaving all foreign properties —
/// Lightroom develop settings, GPS, darktable's own tags, anything we don't
/// model — untouched. This is what makes a rating keystroke safe on a sidecar
/// that Lightroom or Capture One also writes to.
///
/// Owned properties are matched by namespace URI + local name in both
/// attribute and element form, across every top-level `rdf:Description`
/// (exiftool splits them per namespace). The fresh values land on the first
/// description. Throws on unparseable input — callers fall back to a fresh
/// [encodeXmp] packet, matching how readers treat a corrupt sidecar.
///
/// The marks are written in darktable's dialect ([encodeXmp]) when [darktable]
/// is set or [existing] already is a darktable packet — so writing into a
/// sidecar darktable owns never plants an `xmp:Label` there (GitHub #35).
///
/// With [keepKeywords] both keyword fields stay exactly as they are; pass it
/// unless the keywords were changed here (GitHub #46). The one exception: a
/// packet with the same words but no levels gets [data]'s levels.
String mergeXmp(
  String existing,
  XmpData data, {
  bool darktable = false,
  bool keepKeywords = false,
}) => mergeXmpWithKeywords(
  existing,
  data,
  darktable: darktable,
  keepKeywords: keepKeywords,
).packet;

/// [mergeXmp], together with the keywords the resulting packet stands for.
/// With `keepKeywords` those can differ from [data]'s.
({String packet, List<String> keywords}) mergeXmpWithKeywords(
  String existing,
  XmpData data, {
  bool darktable = false,
  bool keepKeywords = false,
}) => _merge(
  existing,
  data,
  _ownedByNs,
  darktable: darktable || isDarktablePacket(existing),
  keepKeywords: keepKeywords,
);

/// Edits one numbered darktable sidecar. Keep keywords, orientation, IPTC,
/// history, and unrelated labels intact even if the library never read them.
String mergeDarktableVariant(String existing, XmpData data) => _merge(
  existing,
  XmpData(rating: data.rating, color: data.color, flag: data.flag),
  const {
    _nsXmp: {'Rating', 'Label'},
    kCullimingoNs: {'flag'},
    kDarktableNs: {'colorlabels'},
  },
  darktable: true,
  keepKeywords: true,
).packet;

/// Like [mergeXmp] but replaces only the marks — rating, colour label,
/// pick/reject and keywords — and leaves every other property (IPTC,
/// orientation, stack id…) exactly as it was. For packets inside the user's
/// original files.
///
/// With [keepKeywords], keywords already in the packet stay as they are, and
/// [data]'s are only written when it has none.
String mergeXmpMarks(
  String existing,
  XmpData data, {
  bool keepKeywords = false,
}) => _merge(
  existing,
  XmpData(
    rating: data.rating,
    color: data.color,
    flag: data.flag,
    keywords: data.keywords,
  ),
  _marksOwnedByNs,
  keepKeywords: keepKeywords,
  fillKeywords: true,
).packet;

({String packet, List<String> keywords}) _merge(
  String existing,
  XmpData data,
  Map<String, Set<String>> ownedByNs, {
  bool darktable = false,
  bool keepKeywords = false,
  bool fillKeywords = false,
}) {
  final doc = XmlDocument.parse(existing);
  final before = packetKeywords(doc);
  final current = keywordsOf(before, darktable: isDarktablePacket(existing));
  final wanted = normalizeKeywords(data.keywords);
  final empty = before.subjects.isEmpty && before.hierarchical.isEmpty;
  // Also untouched when the packet says the same already, unless a flat word
  // still holds a literal `|`.
  final sameKeywords =
      listEquals(current, wanted) &&
      !before.subjects.any((k) => k.contains(kKeywordLevelSeparator));
  // Older versions wrote only the words of a photo with levels. Putting the
  // levels back changes no word, so it is no keyword edit either.
  final restoresLevels =
      before.hierarchical.every((t) => t.startsWith(kDarktableTagPrefix)) &&
      wanted.any(hasKeywordLevels) &&
      setEquals(current.toSet(), flattenKeywords(wanted).toSet());
  final leaveKeywords =
      sameKeywords ||
      (keepKeywords && !(fillKeywords && empty) && !restoresLevels);
  // darktable allows several colour labels; Cullimingo shows the first. Leave
  // them all alone unless the colour actually changed.
  final ownedNow = darktable && darktableColorOf(doc) == data.color
      ? {
          for (final e in ownedByNs.entries)
            if (e.key != kDarktableNs) e.key: e.value,
        }
      : ownedByNs;
  // Top-level descriptions only: rdf:Description also appears *inside*
  // foreign structured properties (a crs mask, an exiftool struct), and those
  // inner ones must never be stripped.
  final descs = [
    for (final el in doc.descendants.whereType<XmlElement>())
      if (el.name.local == 'Description' &&
          el.parent is XmlElement &&
          (el.parent! as XmlElement).name.local == 'RDF')
        el,
  ];
  if (descs.isEmpty) {
    throw const FormatException('XMP packet has no rdf:Description');
  }

  bool owned(String? uri, String local) {
    if (uri == null) return false;
    final isKeywords =
        (uri == kDcNs && local == 'subject') ||
        (uri == kLightroomNs && local == 'hierarchicalSubject');
    if (isKeywords && leaveKeywords) return false;
    return ownedNow[uri]?.contains(local) ?? false;
  }

  for (final desc in descs) {
    desc.attributes.removeWhere(
      (a) => owned(_attributeUri(desc, a), a.name.local),
    );
    desc.children.removeWhere(
      (c) => c is XmlElement && owned(elementNamespace(c), c.name.local),
    );
  }

  // Render the current values as a fresh packet and graft its description's
  // attributes and children onto the first existing description, translating
  // prefixes into the target document's bindings.
  final freshDesc =
      XmlDocument.parse(
        encodeXmp(
          data,
          darktable: darktable,
          hierarchy: before.hierarchical.isNotEmpty,
          keptTags: [
            for (final tag in before.hierarchical)
              if (tag.startsWith(kDarktableTagPrefix)) tag,
          ],
        ),
      ).descendants.whereType<XmlElement>().firstWhere(
        (e) => e.name.local == 'Description',
      );
  final target = descs.first;

  // In-scope bindings at the target; `namespaces` yields nearest-first, so
  // putIfAbsent keeps the innermost prefix per URI. The default namespace
  // (empty prefix) is unusable for our prefixed properties, so it's skipped.
  final byPrefix = <String, String>{};
  final byUri = <String, String>{};
  for (final n in target.namespaces) {
    byPrefix.putIfAbsent(n.prefix, () => n.uri);
    if (n.prefix.isNotEmpty) byUri.putIfAbsent(n.uri, () => n.prefix);
  }

  String? prefixFor(String? uri) {
    if (uri == null || uri.isEmpty) return null;
    if (uri == _nsXml) return 'xml';
    final bound = byUri[uri];
    if (bound != null) return bound;
    final base = _canonicalPrefix[uri] ?? 'ns';
    var pick = base;
    var n = 1;
    while (byPrefix.containsKey(pick)) {
      pick = '$base${++n}';
    }
    target.attributes.add(XmlAttribute(XmlName.namespace(name: pick), uri));
    byPrefix[pick] = uri;
    byUri[uri] = pick;
    return pick;
  }

  XmlElement graft(XmlElement e) => XmlElement(
    XmlName.parts(e.name.local, prefix: prefixFor(elementNamespace(e))),
    [
      for (final a in e.attributes)
        if (!_isXmlnsDeclaration(a))
          XmlAttribute(
            XmlName.parts(a.name.local, prefix: prefixFor(_attributeUri(e, a))),
            a.value,
          ),
    ],
    [
      for (final c in e.children)
        if (c is XmlElement) graft(c) else if (c is XmlText) XmlText(c.value),
    ],
  );

  // Same for the element-form properties (keywords…): graft them before any
  // attribute lands, so every declaration they need is already in place.
  final freshChildren = [
    for (final c in freshDesc.childElements)
      if (owned(elementNamespace(c), c.name.local)) graft(c),
  ];
  // Build the new properties first and append them in one go: prefixFor may
  // declare a namespace on the target, and interleaving those declarations
  // with the properties would make the first merge's attribute order differ
  // from every later one — an identical re-write would then still change
  // bytes (and rewrite an original JPEG for nothing).
  final freshAttributes = <XmlAttribute>[
    for (final a in freshDesc.attributes)
      // Only what this merge owns (and so just removed) may be re-added; the
      // target keeps its own rdf:about.
      if (!_isXmlnsDeclaration(a) &&
          a.name.local != 'about' &&
          owned(_attributeUri(freshDesc, a), a.name.local))
        XmlAttribute(
          XmlName.parts(
            a.name.local,
            prefix: prefixFor(_attributeUri(freshDesc, a)),
          ),
          a.value,
        ),
  ];
  target.attributes.addAll(freshAttributes);
  target.children.addAll(freshChildren);
  return (
    packet: doc.toXmlString(),
    keywords: leaveKeywords ? current : wanted,
  );
}

bool _isXmlnsDeclaration(XmlAttribute a) =>
    a.name.prefix == 'xmlns' || a.name.qualified == 'xmlns';

// Per the XML spec an unprefixed attribute has *no* namespace (the default
// namespace does not apply to attributes).
String? _attributeUri(XmlElement owner, XmlAttribute a) {
  final prefix = a.name.prefix;
  if (prefix == null) return a.name.namespaceUri;
  return a.name.namespaceUri ?? lookupXmlPrefix(owner, prefix);
}
