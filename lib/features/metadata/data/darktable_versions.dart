import 'dart:io';
import 'dart:isolate';

import 'package:cullimingo/core/files/sidecar_path.dart';
import 'package:cullimingo/features/metadata/data/xmp_codec.dart';
import 'package:cullimingo/features/metadata/data/xmp_merge.dart';
import 'package:cullimingo/features/metadata/domain/xmp_data.dart';
import 'package:cullimingo/shared/models/cull_marks.dart';
import 'package:path/path.dart' as p;
import 'package:xml/xml.dart';

/// An XMP history is not necessarily a manual edit. Opening the darkroom
/// alone can add a dozen automatic operations.
enum DarktableEdit {
  /// No edit reported, or the current history is basic/automatic.
  none,

  /// The current history differs from both default histories.
  edited,

  /// A history is present but the packet cannot establish the edit state.
  unknown,
}

/// Marks are scoped to one existing numbered sidecar, never to the photo row.
typedef DarktableVariant = ({
  String path,
  int number,
  DarktableEdit edit,
  int rating,
  ColorLabel color,
  PickFlag flag,
  bool writable,
});

/// Version zero uses the regular photo controls. A variant may exist without
/// version zero's XMP. There is still just one underlying photo.
typedef DarktableInfo = ({
  DarktableEdit edit,
  List<DarktableVariant> variants,
});

const _mm = 'http://ns.adobe.com/xap/1.0/mm/';

// xml 7 keeps namespace bindings on the containing elements. Prefixes are
// arbitrary, and properties can be attributes or child elements.
String? _property(XmlDocument doc, String uri, String local) {
  bool matches(XmlElement owner, XmlName name) {
    if (name.local != local) return false;
    final prefix = name.prefix ?? '';
    return owner.namespaces.where((n) => n.prefix == prefix).firstOrNull?.uri ==
        uri;
  }

  for (final el in doc.descendants.whereType<XmlElement>()) {
    if (el.name.local != 'Description' ||
        el.parentElement?.name.local != 'RDF') {
      continue;
    }
    for (final a in el.attributes) {
      if (matches(el, a.name)) return a.value.trim();
    }
    for (final child in el.childElements) {
      if (matches(child, child.name)) return child.innerText.trim();
    }
  }
  return null;
}

/// Mirrors darktable's basic/automatic/current history comparison, without
/// interpreting any develop instructions or claiming a legacy edit is certain.
DarktableEdit darktableEdit(XmlDocument doc) {
  String? field(String name) => _property(doc, kDarktableNs, name);
  final current = field('history_current_hash');
  if (current != null && current.isNotEmpty) {
    if (current == field('history_basic_hash') ||
        current == field('history_auto_hash')) {
      return DarktableEdit.none;
    }
    return DarktableEdit.edited;
  }
  final end = int.tryParse(field('history_end') ?? '');
  if (end == 0) return DarktableEdit.none;
  if (end != null || field('history') != null) return DarktableEdit.unknown;
  return DarktableEdit.none;
}

String? _derived(XmlDocument doc) =>
    _property(doc, _mm, 'DerivedFrom')?.toLowerCase();

DarktableVariant _variant(
  String path,
  int number,
  String packet,
  String owner,
  String? baseOwner,
) {
  final doc = XmlDocument.parse(packet);
  final derived = _derived(doc);
  // A byte-for-byte copy with a new filename can still carry the previous
  // name. In that case require confirmation from the base packet.
  final linked = derived == null || derived == owner || derived == baseOwner;
  final data = decodeXmp(packet);
  return (
    path: path,
    number: number,
    edit: darktableEdit(doc),
    rating: data.rating,
    color: data.color,
    flag: data.flag,
    writable: linked && isDarktablePacket(packet),
  );
}

/// Reads one photo family on a worker. Only per-file XMP can describe
/// darktable edits. A broken duplicate stays visible but is never rewritten.
DarktableInfo readDarktableInfo(String photo, List<String> companions) {
  var edit = DarktableEdit.none;
  final owner = p.basename(photo).toLowerCase();
  String? baseOwner;
  final variants = <DarktableVariant>[];
  final base = companions
      .where((c) => c.toLowerCase() == fileSidecarPath(photo).toLowerCase())
      .firstOrNull;
  if (base != null) {
    try {
      final packet = File(base).readAsStringSync();
      if (isDarktablePacket(packet)) {
        final doc = XmlDocument.parse(packet);
        edit = darktableEdit(doc);
        baseOwner = _derived(doc);
      }
    } on Object {
      edit = DarktableEdit.unknown;
    }
  }
  for (final path in companions) {
    if (p.extension(path).toLowerCase() != '.xmp') continue;
    final version = darktableVersion(path);
    if (version == null || version.photo.toLowerCase() != photo.toLowerCase()) {
      continue;
    }
    final number = int.parse(version.number);
    try {
      final packet = File(path).readAsStringSync();
      variants.add(_variant(path, number, packet, owner, baseOwner));
    } on Object {
      variants.add((
        path: path,
        number: number,
        edit: DarktableEdit.unknown,
        rating: 0,
        color: ColorLabel.none,
        flag: PickFlag.none,
        writable: false,
      ));
    }
  }
  variants.sort((a, b) => a.number.compareTo(b.number));
  return (edit: edit, variants: variants);
}

/// Changes only the selected duplicate's marks. Fail closed if it has become
/// a real file's sidecar, disappeared, or another editor changed its marks.
/// Merge into the latest packet to retain any intervening develop operations.
Future<DarktableVariant> saveDarktableVariant(
  String photo,
  DarktableVariant expected,
  XmpData marks,
) => Isolate.run(() {
  final path = expected.path;
  final file = File(path);
  final version = darktableVersion(path);
  bool regular(String name) =>
      FileSystemEntity.typeSync(name, followLinks: false) ==
      FileSystemEntityType.file;
  bool safe() =>
      regular(photo) &&
      regular(path) &&
      FileSystemEntity.typeSync(p.withoutExtension(path), followLinks: false) ==
          FileSystemEntityType.notFound;
  if (!expected.writable ||
      version == null ||
      version.photo.toLowerCase() != photo.toLowerCase() ||
      !safe()) {
    throw const FileSystemException('Duplicate is no longer available');
  }
  final existing = file.readAsStringSync();
  final owner = p.basename(photo).toLowerCase();
  final base = fileSidecarPath(photo);
  final baseOwner = regular(base)
      ? _derived(XmlDocument.parse(File(base).readAsStringSync()))
      : null;
  final current = _variant(path, expected.number, existing, owner, baseOwner);
  if (!current.writable ||
      current.rating != expected.rating ||
      current.color != expected.color ||
      current.flag != expected.flag) {
    throw const FileSystemException('Duplicate changed on disk');
  }
  final next = mergeDarktableVariant(existing, marks);
  final saved = _variant(path, expected.number, next, owner, baseOwner);
  // Never reuse or remove a temp file left by another writer or a crash.
  final stamp = DateTime.now().microsecondsSinceEpoch;
  final temp = File('$path.$pid.$stamp.culltmp')..createSync(exclusive: true);
  try {
    temp.writeAsStringSync(next, flush: true);
    if (!safe() || file.readAsStringSync() != existing) {
      throw const FileSystemException('Duplicate changed on disk');
    }
    temp.renameSync(path);
    return saved;
  } on Object {
    if (temp.existsSync()) temp.deleteSync();
    rethrow;
  }
});
