import 'package:cullimingo/core/text/latin_text.dart';
import 'package:path/path.dart' as p;

/// Which ContactSheet gallery a shoot folder was last uploaded to, plus the
/// photos that went up. Lets the dialog preselect the right gallery for the
/// folder (send and pull), and lets a pull match a client mark to the photo
/// that was actually uploaded instead of every same-named file in sub-folders.
class CsFolderLink {
  /// Creates a link.
  const CsFolderLink({
    required this.folder,
    required this.baseUrl,
    required this.galleryId,
    required this.updatedAt,
    this.uploadedPaths = const [],
    this.earlier = const {},
  });

  /// Parses a persisted link; null when malformed.
  static CsFolderLink? fromJson(String folder, Object? json) {
    if (json is! Map) return null;
    final galleryId = json['galleryId'];
    final baseUrl = json['baseUrl'];
    if (galleryId is! String || baseUrl is! String) return null;
    return CsFolderLink(
      folder: folder,
      baseUrl: baseUrl,
      galleryId: galleryId,
      updatedAt:
          DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      uploadedPaths: _paths(json['uploaded']),
      earlier: {
        if (json['earlier'] case final Map<dynamic, dynamic> m)
          for (final e in m.entries)
            if (e.key is String) e.key as String: _paths(e.value),
      },
    );
  }

  static List<String> _paths(Object? raw) => [
    for (final e in (raw is List ? raw : const <Object?>[]))
      if (e is String) e,
  ];

  /// The shoot folder (the tab's source path).
  final String folder;

  /// The ContactSheet server the gallery lives on.
  final String baseUrl;

  /// The gallery the photos were uploaded into.
  final String galleryId;

  /// When the link was last written (oldest links are pruned first).
  final DateTime updatedAt;

  /// Local paths of the photos uploaded into [galleryId] from this folder.
  final List<String> uploadedPaths;

  /// Uploads from this folder into other galleries before it was linked to
  /// [galleryId] (gallery id → paths), so a pull from e.g. the proofs gallery
  /// still matches after the finals went into another one.
  final Map<String, List<String>> earlier;

  /// The persisted form.
  Map<String, Object?> toJson() => {
    'galleryId': galleryId,
    'baseUrl': baseUrl,
    'updatedAt': updatedAt.toIso8601String(),
    'uploaded': uploadedPaths,
    if (earlier.isNotEmpty) 'earlier': earlier,
  };
}

/// Normalises a folder path for use as a link key (no trailing separator).
/// Decomposed umlauts (macOS paths) are composed, so the same folder has
/// one key however its name was spelled.
String linkKey(String folder) => p.normalize(composeLatin(folder));

/// Most links kept; the oldest beyond this are dropped on write.
const int maxCsFolderLinks = 300;

/// Parses the persisted `{folder: link}` map.
Map<String, CsFolderLink> parseCsLinks(Object? raw) {
  if (raw is! Map) return {};
  final out = <String, CsFolderLink>{};
  for (final e in raw.entries) {
    final key = e.key;
    if (key is! String) continue;
    // Keyed and named by the normalised path, so pruning by link.folder
    // finds the entry however an older build spelled it.
    final link = CsFolderLink.fromJson(linkKey(key), e.value);
    if (link != null) out[link.folder] = link;
  }
  return out;
}

/// The link for [folder] on [baseUrl]: the folder's own, else the nearest
/// linked ancestor (a sub-folder tab of an uploaded shoot), else null.
CsFolderLink? linkForFolder(
  Map<String, CsFolderLink> links,
  String folder,
  String baseUrl,
) {
  var dir = linkKey(folder);
  while (true) {
    final link = links[dir];
    if (link != null && _sameServer(link.baseUrl, baseUrl)) return link;
    final parent = p.dirname(dir);
    if (parent == dir) return null;
    dir = parent;
  }
}

/// The paths uploaded into [galleryId] on [baseUrl] from any folder, or null
/// when no upload into it was recorded (an older or foreign gallery).
Set<String>? uploadedPathsFor(
  Map<String, CsFolderLink> links,
  String galleryId,
  String baseUrl,
) {
  Set<String>? out;
  for (final link in links.values) {
    if (!_sameServer(link.baseUrl, baseUrl)) continue;
    if (link.galleryId == galleryId) (out ??= {}).addAll(link.uploadedPaths);
    final before = link.earlier[galleryId];
    if (before != null) (out ??= {}).addAll(before);
  }
  return out;
}

/// Most earlier galleries remembered per folder.
const int maxEarlierGalleries = 8;

/// [links] with [link] stored (merging its uploads into an existing link to
/// the same gallery; a link to another gallery keeps the previous uploads
/// under [CsFolderLink.earlier]), pruned to [maxCsFolderLinks] by age.
Map<String, CsFolderLink> withCsLink(
  Map<String, CsFolderLink> links,
  CsFolderLink link,
) {
  final key = linkKey(link.folder);
  final previous = links[key];
  final merged =
      previous != null &&
          previous.galleryId == link.galleryId &&
          _sameServer(previous.baseUrl, link.baseUrl)
      ? CsFolderLink(
          folder: key,
          baseUrl: link.baseUrl,
          galleryId: link.galleryId,
          updatedAt: link.updatedAt,
          uploadedPaths: {
            ...previous.uploadedPaths,
            ...link.uploadedPaths,
          }.toList(),
          earlier: previous.earlier,
        )
      : CsFolderLink(
          folder: key,
          baseUrl: link.baseUrl,
          galleryId: link.galleryId,
          updatedAt: link.updatedAt,
          // Back to a gallery uploaded into before: its earlier photos count.
          uploadedPaths: {
            if (previous != null && _sameServer(previous.baseUrl, link.baseUrl))
              ...?previous.earlier[link.galleryId],
            ...link.uploadedPaths,
          }.toList(),
          earlier:
              previous != null && _sameServer(previous.baseUrl, link.baseUrl)
              ? _rememberEarlier(previous, link.galleryId)
              : const {},
        );
  final out = {...links, key: merged};
  if (out.length > maxCsFolderLinks) {
    final byAge = out.values.toList()
      ..sort((a, b) => a.updatedAt.compareTo(b.updatedAt));
    for (final old in byAge.take(out.length - maxCsFolderLinks)) {
      out.remove(old.folder);
    }
  }
  return out;
}

/// [previous]'s uploads by gallery, the new [currentId] left out (it is the
/// link's own again) — newest last, capped at [maxEarlierGalleries].
Map<String, List<String>> _rememberEarlier(
  CsFolderLink previous,
  String currentId,
) {
  final out = <String, List<String>>{
    for (final e in previous.earlier.entries)
      if (e.key != currentId && e.key != previous.galleryId) e.key: e.value,
  };
  if (previous.galleryId != currentId) {
    out[previous.galleryId] = {
      ...?previous.earlier[previous.galleryId],
      ...previous.uploadedPaths,
    }.toList();
  }
  while (out.length > maxEarlierGalleries) {
    out.remove(out.keys.first);
  }
  return out;
}

/// The persisted form of [links].
Map<String, Object?> csLinksToJson(Map<String, CsFolderLink> links) => {
  for (final e in links.entries) e.key: e.value.toJson(),
};

bool _sameServer(String a, String b) =>
    a.replaceAll(RegExp(r'/+$'), '') == b.replaceAll(RegExp(r'/+$'), '');
