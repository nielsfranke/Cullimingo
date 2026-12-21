import 'dart:async';
import 'dart:io';

import 'package:cullimingo/core/db/database.dart';
import 'package:cullimingo/core/files/filename_match.dart';
import 'package:cullimingo/core/secrets/secret_store.dart';
import 'package:cullimingo/core/settings/app_settings.dart';
import 'package:cullimingo/features/automation/domain/mcp_protocol.dart';
import 'package:cullimingo/features/automation/presentation/automation_bridge.dart';
import 'package:cullimingo/features/cull/presentation/background_jobs.dart';
import 'package:cullimingo/features/cull/presentation/cull_job_runner.dart';
import 'package:cullimingo/features/cull/presentation/cull_providers.dart';
import 'package:cullimingo/features/export/domain/export_preset.dart';
import 'package:cullimingo/features/export/domain/export_sources.dart';
import 'package:cullimingo/features/filter/presentation/filter_providers.dart';
import 'package:cullimingo/features/handoff/data/contactsheet_client.dart';
import 'package:cullimingo/features/handoff/data/cs_credentials.dart';
import 'package:cullimingo/features/handoff/domain/cs_links.dart';
import 'package:cullimingo/features/handoff/domain/cs_models.dart';
import 'package:cullimingo/features/handoff/domain/gallery_path.dart';
import 'package:cullimingo/features/handoff/domain/gallery_tree.dart';
import 'package:cullimingo/features/handoff/domain/pull_marks.dart';
import 'package:cullimingo/features/handoff/presentation/contactsheet_dialog.dart';
import 'package:cullimingo/shared/grouping/exposure_brackets.dart';
import 'package:cullimingo/shared/models/cull_marks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

/// What the server tells a connecting model about Cullimingo.
const String cullimingoMcpInstructions = '''
Cullimingo is a photo-culling app the user has open. These tools act on the
running app: what you change shows up in its window, and marks can be undone
there with Cmd/Ctrl+Z.

- Start with get_workspace. Tools act on the active folder tab; open_folder
  opens or switches to a folder.
- Photos are addressed by the numeric ids from list_photos.
- Exposure brackets: each bracket has one reference frame (the normal, 0 EV
  exposure). select_photos can pick the reference of every bracket, or grow a
  selection to whole brackets.
- Do not judge photos by their content: the user decides what to keep. Only
  set marks the user asked for.
- contactsheet_send renders JPEGs and uploads them. The user must approve it
  in the Cullimingo window within 50 seconds — tell them to look there before
  you call it. It then runs in the background (poll contactsheet_status).
- To pull client marks for several open tabs: get_workspace lists each
  tab with the contactsheet_gallery_id it was uploaded to. Call
  contactsheet_pull with folder set to each tab's folder. For a tab without a
  linked gallery, search contactsheet_list_galleries with words from the
  folder name (leave out dates: every word must match) and, if the user
  named a client, look under that client. Ask the user when more than one
  gallery fits.
- contactsheet_pull with preview set reads the client's marks and lists what
  it would set, without changing anything. Use it when the user wants to see
  first, or when unsure which gallery fits.
- Gallery paths are lists of names from the top level, e.g.
  ["Client", "2026", "Main Street 12", "Proofs"]. Check the spelling of
  existing galleries with contactsheet_list_galleries first.''';

/// Builds Cullimingo's MCP tools on top of the app's providers.
List<McpTool> cullimingoTools(Ref ref) {
  final t = _Tools(ref);
  return [
    McpTool(
      name: 'get_workspace',
      description:
          'The open folder tabs, the active folder with photo, selection '
          'and bracket counts, and any running ContactSheet job.',
      readOnly: true,
      handler: (_) => t.workspace(),
    ),
    McpTool(
      name: 'open_folder',
      description:
          'Opens a folder of photos as a tab (or switches to it if it is '
          'already open) and waits until it is scanned.',
      properties: {
        'path': {
          'type': 'string',
          'description': 'Absolute path of the folder.',
        },
      },
      required: ['path'],
      handler: t.openFolder,
    ),
    McpTool(
      name: 'refresh_folder',
      description:
          'Re-scans the active folder for added or removed files and re-reads '
          'marks edited in other apps (XMP sidecars).',
      handler: (_) => t.refresh(),
    ),
    McpTool(
      name: 'list_photos',
      description:
          'Lists photos of the active folder (all of them, regardless of the '
          'filter shown in the app), optionally filtered.',
      readOnly: true,
      properties: {
        'flag': {
          'type': 'string',
          'enum': ['pick', 'reject', 'none'],
        },
        'min_rating': {'type': 'integer', 'minimum': 0, 'maximum': 5},
        'color': {
          'type': 'string',
          'enum': ['red', 'yellow', 'green', 'blue', 'purple', 'none'],
        },
        'file_type': {
          'type': 'string',
          'enum': ['raw', 'jpeg'],
        },
        'selected_only': {'type': 'boolean'},
        'bracket_references_only': {
          'type': 'boolean',
          'description':
              'Only the 0 EV reference frame of each bracket, plus photos '
              'that are not in a bracket.',
        },
        'name_contains': {'type': 'string'},
        'offset': {'type': 'integer', 'minimum': 0},
        'limit': {'type': 'integer', 'minimum': 1, 'maximum': 1000},
      },
      handler: t.listPhotos,
    ),
    McpTool(
      name: 'select_photos',
      description:
          'Changes the selection in the app. Either pass photo_ids, or set '
          'bracket_references to select the 0 EV frame of every bracket. '
          'expand_brackets grows the result to whole brackets.',
      properties: {
        'photo_ids': {
          'type': 'array',
          'items': {'type': 'integer'},
        },
        'mode': {
          'type': 'string',
          'enum': ['replace', 'add', 'remove'],
          'description': 'How to combine with the current selection.',
        },
        'bracket_references': {
          'type': 'boolean',
          'description':
              'Select the 0 EV reference of every bracket (of photo_ids if '
              'given, else of the folder).',
        },
        'include_singles': {
          'type': 'boolean',
          'description':
              'With bracket_references: also photos that are not in a '
              'bracket (default true).',
        },
        'expand_brackets': {'type': 'boolean'},
      },
      handler: t.select,
    ),
    McpTool(
      name: 'set_marks',
      description:
          'Sets rating, pick flag and/or colour label on photos (default: '
          'the current selection). Undoable in the app: each of rating, flag '
          'and colour is its own undo step.',
      properties: {
        'photo_ids': {
          'type': 'array',
          'items': {'type': 'integer'},
        },
        'rating': {'type': 'integer', 'minimum': 0, 'maximum': 5},
        'flag': {
          'type': 'string',
          'enum': ['pick', 'reject', 'none'],
        },
        'color': {
          'type': 'string',
          'enum': ['red', 'yellow', 'green', 'blue', 'purple', 'none'],
        },
        'whole_bracket': {
          'type': 'boolean',
          'description': 'Also mark the other frames of each bracket.',
        },
      },
      handler: t.setMarks,
    ),
    McpTool(
      name: 'contactsheet_list_galleries',
      description:
          'Lists the galleries on the configured ContactSheet server with '
          'their full paths and photo counts.',
      readOnly: true,
      exclusive: false,
      properties: {
        'query': {
          'type': 'string',
          'description':
              'Only galleries whose path contains every word of this text '
              '(case, umlauts, _ and - ignored). Leave out dates.',
        },
      },
      handler: t.listGalleries,
    ),
    McpTool(
      name: 'contactsheet_send',
      description:
          'Renders photos as JPEGs and uploads them to a ContactSheet '
          'gallery. Missing galleries along gallery_path are created. The '
          'user must approve in the app first. Runs in the background.',
      properties: {
        'gallery_id': {'type': 'string'},
        'gallery_path': {
          'type': 'array',
          'items': {'type': 'string'},
          'description': 'Gallery names from the top level down.',
        },
        'photo_ids': {
          'type': 'array',
          'items': {'type': 'integer'},
          'description': 'Default: the current selection.',
        },
        'long_edge': {
          'type': 'integer',
          'enum': [1024, 2048, 3072],
        },
        'quality': {'type': 'integer', 'minimum': 50, 'maximum': 100},
        'review_mode': {
          'type': 'boolean',
          'description':
              'Create a new upload gallery in Review mode so the client can '
              'pick (default true).',
        },
      },
      handler: t.send,
    ),
    McpTool(
      name: 'contactsheet_pull',
      description:
          "Pulls the client's marks from a ContactSheet gallery onto the "
          'matching photos of the folder and selects them. Default gallery: '
          'the one the folder was uploaded to.',
      properties: {
        'folder': {
          'type': 'string',
          'description':
              'Folder (tab) to pull into; switches to it first. Default: '
              'the active tab.',
        },
        'gallery_id': {'type': 'string'},
        'gallery_path': {
          'type': 'array',
          'items': {'type': 'string'},
        },
        'filter': {
          'type': 'string',
          'enum': [for (final f in PullFilter.values) f.name],
          'description': 'Which client marks to apply (default all).',
        },
        'expand_brackets': {
          'type': 'boolean',
          'description':
              'Select the whole bracket of each pulled photo (default: the '
              "app's auto-expand setting).",
        },
        'import_collections': {'type': 'boolean'},
        'preview': {
          'type': 'boolean',
          'description':
              'Only report which local photos would get which marks; '
              'changes nothing (no marks, no selection, no tab switch). The '
              'folder must already be open as a tab.',
        },
      },
      handler: t.pull,
    ),
    McpTool(
      name: 'contactsheet_status',
      description:
          'Progress of a running ContactSheet upload or pull, and how the '
          'last one ended.',
      readOnly: true,
      exclusive: false,
      handler: (_) => t.status(),
    ),
    McpTool(
      name: 'contactsheet_cancel',
      description: 'Cancels the running ContactSheet upload or pull.',
      exclusive: false,
      handler: (_) => t.cancel(),
    ),
  ];
}

class _Tools {
  _Tools(this.ref);

  final Ref ref;

  AutomationBridge get _bridge => ref.read(automationBridgeProvider);

  String _activeFolder() {
    final folder = ref.read(workspaceProvider).active?.sourcePath;
    if (folder == null) {
      throw const McpToolError('No folder is open — use open_folder first');
    }
    return folder;
  }

  /// The active folder's rows straight from the database, in grid order,
  /// with their groupings. Not the grid's photo stream: right after a scan or
  /// tab switch that can still be loading or a step behind (EXIF and sidecar
  /// marks land after the first rows).
  Future<_Snapshot> _snapshot() async {
    final root = _activeFolder();
    final importId = ref.read(workspaceProvider).active!.importId;
    final photos = [
      ...await ref
          .read(appDatabaseProvider)
          .photosForImport(
            importId,
            recursive: ref.read(includeSubfoldersProvider),
          ),
    ]..sort(_gridOrder);
    return (
      importId: importId,
      root: root,
      photos: photos,
      groupings: groupingsOf(photos),
    );
  }

  /// Throws when the user switched tabs in the app since [snap] was taken —
  /// the live selection then belongs to another folder.
  void _ensureStillActive(_Snapshot snap) {
    if (ref.read(workspaceProvider).active?.importId != snap.importId) {
      throw const McpToolError(
        'The active tab was changed in the app meanwhile — check '
        'get_workspace and call again',
      );
    }
  }

  /// The selection as the app's own actions see it: selected photos the
  /// grid's filter hides are left out (a photo folded into a bracket or
  /// RAW+JPEG stack counts as shown when its stack is).
  Set<int> _visibleSelection(_Snapshot snap) {
    _ensureStillActive(snap);
    final selected = ref.read(cullControllerProvider).selectedIds;
    if (!ref.read(photoFilterControllerProvider).isActive) return selected;
    final shown = {
      for (final photo in ref.read(filteredPhotosProvider)) photo.id,
    };
    final brackets = snap.groupings.brackets;
    final pairs = snap.groupings.pairs;
    return {
      for (final id in selected)
        if (shown.contains(id) ||
            brackets.groupOf(id).any(shown.contains) ||
            pairs.groupOf(id).any(shown.contains))
          id,
    };
  }

  /// Opens or switches to [path] in the app and returns that tab — found by
  /// its folder, not as "the active tab", which the user may have changed
  /// meanwhile.
  Future<({int importId, String folder})> _openTab(String path) async {
    if (!p.isAbsolute(path)) {
      throw const McpToolError('path must be absolute');
    }
    if (!Directory(path).existsSync()) {
      throw McpToolError('No such folder: $path');
    }
    final open = _bridge.openFolder;
    if (open == null) throw const McpToolError('The app is not ready yet');
    final wanted = p.normalize(path);
    await open(wanted);
    for (final tab in ref.read(workspaceProvider).tabs) {
      if (p.normalize(tab.sourcePath) == wanted) {
        return (importId: tab.importId, folder: tab.sourcePath);
      }
    }
    throw McpToolError('Could not open $path');
  }

  Future<Object?> workspace() async {
    final ws = ref.read(workspaceProvider);
    final active = ws.active;
    final snap = active == null ? null : await _snapshot();
    final filter = ref.read(photoFilterControllerProvider);
    // Which gallery each tab's folder was uploaded to (no network needed).
    final settings = await AppSettings.load();
    final links = parseCsLinks(settings.contactSheetLinks);
    final baseUrl = settings.contactSheetBaseUrl ?? '';
    return {
      'tabs': [
        for (var i = 0; i < ws.tabs.length; i++)
          {
            'index': i,
            'folder': ws.tabs[i].sourcePath,
            'active': i == ws.activeIndex,
            if (linkForFolder(links, ws.tabs[i].sourcePath, baseUrl)
                case final link?)
              'contactsheet_gallery_id': link.galleryId,
          },
      ],
      'active_folder': active?.sourcePath,
      if (snap != null) ...{
        'photos': snap.photos.length,
        'selected': ref.read(cullControllerProvider).selectedIds.length,
        'brackets': snap.groupings.brackets.bracketCount,
        // The grid may hide photos (filter in the app); the tools still see
        // all of them.
        'filter_active': filter.isActive,
        if (filter.isActive)
          'shown_in_grid': ref.read(filteredPhotosProvider).length,
      },
      ...await status(),
    };
  }

  Future<Object?> openFolder(Map<String, Object?> args) async {
    final path = _string(args, 'path');
    if (path == null) throw const McpToolError('path is required');
    await _openTab(path);
    return workspace();
  }

  Future<Object?> refresh() async {
    _activeFolder();
    final refresh = _bridge.refresh;
    if (refresh == null) throw const McpToolError('The app is not ready yet');
    return {'result': await refresh()};
  }

  Future<Object?> listPhotos(Map<String, Object?> args) async {
    final snap = await _snapshot();
    final root = snap.root;
    final photos = snap.photos;
    final groups = snap.groupings.brackets;
    final selected = ref.read(cullControllerProvider).selectedIds;
    final flag = _flag(args['flag']);
    final color = _color(args['color']);
    final minRating = _int(args, 'min_rating', min: 0, max: 5);
    final fileType = _string(args, 'file_type');
    if (fileType != null && fileType != 'raw' && fileType != 'jpeg') {
      throw McpToolError('file_type must be raw or jpeg, not $fileType');
    }
    final selectedOnly = args['selected_only'] == true;
    final refsOnly = args['bracket_references_only'] == true;
    final nameContains = _string(args, 'name_contains')?.toLowerCase();
    final matching = [
      for (final photo in photos)
        if ((flag == null || photo.flag == flag) &&
            (color == null || photo.colorLabel == color) &&
            (minRating == null || photo.rating >= minRating) &&
            (fileType == null || (fileType == 'raw') == photo.isRaw) &&
            (!selectedOnly || selected.contains(photo.id)) &&
            (!refsOnly ||
                groups.isReference(photo.id) ||
                !groups.memberIds.contains(photo.id)) &&
            (nameContains == null ||
                p.basename(photo.path).toLowerCase().contains(nameContains)))
          photo,
    ];
    final offset = _int(args, 'offset', min: 0) ?? 0;
    final limit = _int(args, 'limit', min: 1, max: 1000) ?? 200;
    final page = matching.skip(offset).take(limit);
    return {
      'total': matching.length,
      'offset': offset,
      'photos': [
        for (final photo in page) _photoJson(photo, root, groups, selected),
      ],
    };
  }

  Map<String, Object?> _photoJson(
    Photo photo,
    String root,
    BracketGroups groups,
    Set<int> selected,
  ) {
    final group = groups.groupOf(photo.id);
    return {
      'id': photo.id,
      'file': p.relative(photo.path, from: root),
      'rating': photo.rating,
      'flag': photo.flag.name,
      'color': photo.colorLabel.name,
      'raw': photo.isRaw,
      if (photo.capturedAt != null)
        'captured': photo.capturedAt!.toIso8601String(),
      if (photo.exposureBias != null) 'ev': photo.exposureBias,
      if (selected.contains(photo.id)) 'selected': true,
      if (group.length > 1)
        'bracket': {
          'first_id': group.first,
          'size': groups.sizeOf(photo.id),
          'reference': groups.isReference(photo.id),
        },
    };
  }

  Future<Object?> select(Map<String, Object?> args) async {
    final snap = await _snapshot();
    final known = {for (final photo in snap.photos) photo.id};
    final groups = snap.groupings.brackets;
    final given = _ids(args);
    var ids = given ?? <int>{};
    if (args['bracket_references'] == true) {
      final pool = given ?? known;
      final singles = args['include_singles'] != false;
      ids = {
        for (final id in pool)
          if (groups.isReference(id) ||
              (singles && !groups.memberIds.contains(id)))
            id,
      };
    } else if (given == null) {
      throw const McpToolError('Pass photo_ids or bracket_references');
    }
    final unknown = ids.difference(known);
    if (unknown.isNotEmpty) {
      throw McpToolError(
        'Not in the active folder: ${unknown.take(10).join(', ')}',
      );
    }
    if (args['expand_brackets'] == true) {
      ids = {...ids, for (final id in ids) ...groups.groupOf(id)};
    }
    _ensureStillActive(snap);
    final current = ref.read(cullControllerProvider).selectedIds;
    final next = switch (_string(args, 'mode') ?? 'replace') {
      'add' => {...current, ...ids},
      'remove' => current.difference(ids),
      'replace' => ids,
      final other => throw McpToolError('Unknown mode: $other'),
    };
    ref.read(cullControllerProvider.notifier).setSelection(next);
    _bridge.reveal?.call(next);
    return {'selected': next.length};
  }

  Future<Object?> setMarks(Map<String, Object?> args) async {
    final snap = await _snapshot();
    final known = {for (final photo in snap.photos) photo.id};
    var ids = _ids(args) ?? _visibleSelection(snap);
    if (ids.isEmpty) {
      throw const McpToolError('Nothing selected — pass photo_ids');
    }
    final unknown = ids.difference(known);
    if (unknown.isNotEmpty) {
      throw McpToolError(
        'Not in the active folder: ${unknown.take(10).join(', ')}',
      );
    }
    if (args['whole_bracket'] == true) {
      final groups = snap.groupings.brackets;
      ids = {...ids, for (final id in ids) ...groups.groupOf(id)};
    }
    final rating = _int(args, 'rating', min: 0, max: 5);
    final flag = _flag(args['flag']);
    final color = _color(args['color']);
    if (rating == null && flag == null && color == null) {
      throw const McpToolError('Pass rating, flag and/or color');
    }
    final controller = ref.read(cullControllerProvider.notifier);
    if (rating != null) {
      await controller.setRatingForIds(ids, rating);
    }
    if (flag != null) await controller.setFlagForIds(ids, flag);
    if (color != null) await controller.setColorForIds(ids, color);
    return {'updated': ids.length};
  }

  Future<CsCredentials> _credentials() async {
    final creds = await loadCsCredentials(ref.read(secretStoreProvider));
    if (creds.baseUrl.isEmpty || creds.token.isEmpty) {
      throw const McpToolError(
        'ContactSheet is not set up — add the server and token in Settings',
      );
    }
    return creds;
  }

  ContactSheetClient _client(CsCredentials creds) => ContactSheetClient(
    baseUrl: creds.baseUrl,
    token: creds.token,
    client: ref.read(contactSheetHttpClientProvider)(),
  );

  Future<Object?> listGalleries(Map<String, Object?> args) async {
    final creds = await _credentials();
    final client = _client(creds);
    try {
      final tree = await client.listGalleries();
      final words = _searchWords(_string(args, 'query') ?? '');
      final rows = <Map<String, Object?>>[];
      for (final row in flattenGalleryTree(tree)) {
        final path = galleryPathNames(tree, row.gallery.id)!;
        final haystack = _searchWords(path.join(' ')).join(' ');
        if (!words.every(haystack.contains)) continue;
        rows.add({
          'id': row.gallery.id,
          'path': path,
          'photos': row.gallery.imageCount,
        });
      }
      return {'galleries': rows.take(500).toList(), 'total': rows.length};
    } on ContactSheetException catch (e) {
      throw McpToolError(e.message);
    } finally {
      client.close();
    }
  }

  /// Resolves gallery_id / gallery_path against [tree]. Returns the existing
  /// gallery, or the deepest existing parent plus the names still missing.
  ({CsGallery? gallery, String? parentId, List<String> missing}) _target(
    List<CsGallery> tree,
    Map<String, Object?> args,
  ) {
    final id = _string(args, 'gallery_id');
    if (id != null) {
      final gallery = findGallery(tree, id);
      if (gallery == null) throw McpToolError('No gallery with id $id');
      return (gallery: gallery, parentId: null, missing: const []);
    }
    final raw = args['gallery_path'];
    if (raw is! List || raw.isEmpty) {
      throw const McpToolError('Pass gallery_id or gallery_path');
    }
    final names = [
      for (final n in raw)
        if (n is String && n.trim().isNotEmpty) n.trim(),
    ];
    if (names.length != raw.length) {
      throw const McpToolError('gallery_path needs non-empty names');
    }
    final steps = resolveGalleryPath(tree, names);
    String? parentId;
    final missing = <String>[];
    for (final step in steps) {
      switch (step) {
        case ExistingStep(:final gallery):
          parentId = gallery.id;
        case MissingStep(:final name):
          missing.add(name);
        case AmbiguousStep(:final name, :final matches):
          throw McpToolError(
            '${matches.length} galleries are named “$name” at that level '
            '(ids ${matches.map((g) => g.id).join(', ')}) — pass gallery_id',
          );
      }
    }
    if (missing.isEmpty) {
      return (
        gallery: findGallery(tree, parentId!),
        parentId: null,
        missing: const [],
      );
    }
    return (gallery: null, parentId: parentId, missing: missing);
  }

  void _ensureIdle() {
    if (ref.read(backgroundJobsProvider).contactSheet != null) {
      throw const McpToolError(
        'A ContactSheet job is already running — check contactsheet_status',
      );
    }
  }

  Future<Object?> send(Map<String, Object?> args) async {
    final snap = await _snapshot();
    final folder = snap.root;
    final photos = snap.photos;
    final ids = _ids(args) ?? _visibleSelection(snap);
    if (ids.isEmpty) {
      throw const McpToolError(
        'Nothing selected — select photos first or pass photo_ids',
      );
    }
    final chosen = [
      for (final photo in photos)
        if (ids.contains(photo.id)) photo,
    ];
    if (chosen.length != ids.length) {
      throw const McpToolError('Some photo_ids are not in the active folder');
    }
    _ensureIdle();
    final longEdge = _int(args, 'long_edge') ?? 2048;
    if (!const [1024, 2048, 3072].contains(longEdge)) {
      throw const McpToolError('long_edge must be 1024, 2048 or 3072');
    }
    final quality = _int(args, 'quality', min: 50, max: 100) ?? 85;
    final review = args['review_mode'] != false;

    final creds = await _credentials();
    final client = _client(creds);
    try {
      final tree = await client.listGalleries();
      final target = _target(tree, args);
      final existingPath = target.gallery != null
          ? galleryPathNames(tree, target.gallery!.id)!
          : (target.parentId == null
                ? const <String>[]
                : galleryPathNames(tree, target.parentId!)!);
      final fullPath = [...existingPath, ...target.missing].join(' / ');

      final approve = _bridge.approve;
      if (approve == null) throw const McpToolError('The app is not ready yet');
      final ok = await approve(
        ApprovalRequest(
          title: 'Upload to ContactSheet?',
          lines: [
            'From: ${p.basename(folder)}, ${chosen.length} photo(s)',
            'As: JPEG, $longEdge px long edge, quality $quality',
            'To: $fullPath',
            if (target.missing.isNotEmpty)
              'New: ${target.missing.join(' / ')}${review ? ' (Review)' : ''}',
          ],
          confirmLabel: 'Upload ${chosen.length}',
        ),
      );
      if (!ok) {
        throw const McpToolError('The user declined the upload');
      }
      _ensureIdle();

      var gallery = target.gallery;
      var parentId = target.parentId;
      for (var i = 0; i < target.missing.length; i++) {
        final last = i == target.missing.length - 1;
        gallery = await client.createGallery(
          name: target.missing[i],
          parentId: parentId,
          mode: last && review ? csModeReview : null,
        );
        parentId = gallery.id;
      }

      unawaited(
        ref
            .read(cullJobRunnerProvider)
            .runContactSheetSend(
              ContactSheetRequest(
                baseUrl: creds.baseUrl,
                token: creds.token,
                sources: exportSourcesFor(chosen),
                preset: ExportPreset(longEdge: longEdge, quality: quality),
                galleryId: gallery!.id,
                folder: folder,
                shareToken: gallery.shareToken,
              ),
            ),
      );
      return {
        'started': true,
        'photos': chosen.length,
        'gallery': fullPath,
        'gallery_id': gallery.id,
        'next': 'Poll contactsheet_status until it finishes',
      };
    } on ContactSheetException catch (e) {
      throw McpToolError(e.message);
    } finally {
      client.close();
    }
  }

  Future<Object?> pull(Map<String, Object?> args) async {
    // Pull into a given folder: switch to its tab (opening it if needed).
    // Pin the tab by its folder: a tab switch in the app while the folder
    // opens or the gallery list loads must not send the marks elsewhere.
    final wanted = _string(args, 'folder');
    final preview = args['preview'];
    if (preview != null && preview is! bool) {
      throw const McpToolError('preview must be true or false');
    }
    final int importId;
    final String folder;
    if (wanted != null && preview == true) {
      // A preview never opens or switches tabs.
      final tab = ref
          .read(workspaceProvider)
          .tabs
          .where((t) => p.normalize(t.sourcePath) == p.normalize(wanted))
          .firstOrNull;
      if (tab == null) {
        throw McpToolError('$wanted is not open as a tab');
      }
      importId = tab.importId;
      folder = tab.sourcePath;
    } else if (wanted != null) {
      (:importId, :folder) = await _openTab(wanted);
    } else {
      folder = _activeFolder();
      importId = ref.read(workspaceProvider).active!.importId;
    }
    _ensureIdle();
    final expand = args['expand_brackets'];
    if (expand != null && expand is! bool) {
      throw const McpToolError('expand_brackets must be true or false');
    }
    final filter = args['filter'] == null
        ? PullFilter.all
        : PullFilter.values.firstWhere(
            (f) => f.name == args['filter'],
            orElse: () =>
                throw McpToolError('Unknown filter ${args['filter']}'),
          );
    final creds = await _credentials();
    final client = _client(creds);
    final CsGallery gallery;
    List<String>? galleryPath;
    try {
      final tree = await client.listGalleries();
      if (args['gallery_id'] == null && args['gallery_path'] == null) {
        final settings = await AppSettings.load();
        final link = linkForFolder(
          parseCsLinks(settings.contactSheetLinks),
          folder,
          creds.baseUrl,
        );
        final linked = link == null ? null : findGallery(tree, link.galleryId);
        if (linked == null) {
          throw const McpToolError(
            'This folder was not uploaded anywhere yet — pass gallery_id or '
            'gallery_path',
          );
        }
        gallery = linked;
      } else {
        final target = _target(tree, args);
        if (target.gallery == null) {
          throw McpToolError(
            'No gallery named “${target.missing.first}” at that level',
          );
        }
        gallery = target.gallery!;
      }
      galleryPath = galleryPathNames(tree, gallery.id);
      if (preview == true) {
        return await _previewPull(
          client,
          creds,
          gallery: gallery,
          galleryPath: galleryPath,
          importId: importId,
          folder: folder,
          filter: filter,
        );
      }
    } on ContactSheetException catch (e) {
      throw McpToolError(e.message);
    } finally {
      client.close();
    }

    _ensureIdle();
    final runner = ref.read(cullJobRunnerProvider);
    final outcome = await runner.runContactSheetPull(
      ContactSheetPullRequest(
        baseUrl: creds.baseUrl,
        token: creds.token,
        shareToken: gallery.shareToken,
        galleryName: gallery.name,
        importCollections: args['import_collections'] == true,
        galleryId: gallery.id,
        filter: filter,
        importId: importId,
        expandBrackets: expand as bool?,
      ),
    );
    // This job's own outcome — not lastContactSheetResult, which a job
    // started right after could already have replaced.
    if (!outcome.ok) throw McpToolError(outcome.message);
    final selected = outcome.selected;
    if (selected.isNotEmpty) _bridge.reveal?.call(selected);
    return {
      'result': outcome.message,
      'folder': folder,
      'gallery_id': gallery.id,
      'gallery_path': ?galleryPath,
      'selected': selected.length,
      if (selected.isEmpty &&
          ref.read(workspaceProvider).active?.importId != importId)
        'note':
            'The tab was switched during the pull: the marks are set, '
            'but not selected',
    };
  }

  /// What a pull of [gallery] into [importId] would do, read-only: the
  /// client's marks (GET only) matched to the folder's rows, nothing written.
  Future<Object?> _previewPull(
    ContactSheetClient client,
    CsCredentials creds, {
    required CsGallery gallery,
    required List<String>? galleryPath,
    required int importId,
    required String folder,
    required PullFilter filter,
  }) async {
    final photos = await ref
        .read(appDatabaseProvider)
        .photosForImport(
          importId,
          recursive: ref.read(includeSubfoldersProvider),
        );
    final uploaded = uploadedPathsFor(
      parseCsLinks((await AppSettings.load()).contactSheetLinks),
      gallery.id,
      creds.baseUrl,
    );
    final marks = await client.pullGalleryMarks(gallery.shareToken);
    final skipped = <String>[];
    final resolved = resolvePulledMarks(
      marks,
      [for (final photo in photos) (id: photo.id, path: photo.path)],
      uploadedPaths: uploaded,
      filter: filter,
      skipped: skipped,
    );
    final byId = {for (final photo in photos) photo.id: photo};
    final localNames = {for (final photo in photos) normalizeName(photo.path)};
    final unmatched = [
      for (final mark in marks)
        if ((mark.rating > 0 ||
                mark.likes > 0 ||
                csColorToLabel(mark.colorFlag) != null) &&
            !localNames.contains(normalizeName(mark.filename)))
          mark.filename,
    ];
    return {
      'preview': true,
      'changed': 'nothing',
      'folder': folder,
      'gallery_id': gallery.id,
      'gallery_path': ?galleryPath,
      'client_marks': marks.length,
      'would_mark': [
        for (final m in resolved.take(500))
          {
            'id': m.photoId,
            'file': p.relative(byId[m.photoId]!.path, from: folder),
            'current_rating': byId[m.photoId]!.rating,
            'current_color': byId[m.photoId]!.colorLabel.name,
            if (m.rating != null) 'rating': m.rating,
            if (m.color != null) 'color': m.color!.name,
          },
      ],
      'would_mark_total': resolved.length,
      if (skipped.isNotEmpty) 'skipped_other_folder': skipped,
      if (unmatched.isNotEmpty) 'no_local_photo': unmatched.take(100).toList(),
    };
  }

  Future<Map<String, Object?>> status() async {
    final job = ref.read(backgroundJobsProvider).contactSheet;
    final last = ref.read(cullJobRunnerProvider).lastContactSheetResult;
    return {
      'contactsheet_job': job == null
          ? null
          : {'step': job.verb, 'done': job.done, 'total': job.total},
      'last_contactsheet_result': last == null
          ? null
          : {
              'ok': last.ok,
              'message': last.message,
              'at': last.at.toIso8601String(),
            },
    };
  }

  Future<Object?> cancel() async {
    if (ref.read(backgroundJobsProvider).contactSheet == null) {
      return {'cancelled': false, 'reason': 'Nothing is running'};
    }
    ref.read(cullJobRunnerProvider).cancelContactSheet();
    return {'cancelled': true};
  }
}

/// Lower-cased words for loose matching: separators dropped, umlauts and
/// their ae/oe/ue spellings folded ("2026-12-21 Müller_Str" and "Mueller"
/// both give "muller"). Both sides fold the same way, so "ue" in other words
/// does no harm.
List<String> _searchWords(String text) {
  const fold = {
    'ä': 'a',
    'ö': 'o',
    'ü': 'u',
    'ae': 'a',
    'oe': 'o',
    'ue': 'u',
    'ß': 'ss',
    'é': 'e',
    'è': 'e',
  };
  var t = text.toLowerCase();
  fold.forEach((k, v) => t = t.replaceAll(k, v));
  return [
    for (final w in t.split(RegExp(r'[\s_\-./,]+')))
      if (w.isNotEmpty) w,
  ];
}

String? _string(Map<String, Object?> args, String key) {
  final v = args[key];
  if (v == null) return null;
  if (v is! String) throw McpToolError('$key must be a string');
  return v;
}

/// A whole number in [min]..[max]; out of range is refused, not clamped (a
/// rating of 42 is a mistake, not a 5).
int? _int(Map<String, Object?> args, String key, {int? min, int? max}) {
  final v = args[key];
  if (v == null) return null;
  if (v is! num || !v.isFinite || v != v.roundToDouble()) {
    throw McpToolError('$key must be a whole number');
  }
  final n = v.toInt();
  if ((min != null && n < min) || (max != null && n > max)) {
    throw McpToolError(
      '$key must be ${switch ((min, max)) {
        (final lo?, final hi?) => 'from $lo to $hi',
        (final lo?, null) => '$lo or more',
        (null, final hi?) => '$hi or less',
        _ => 'valid',
      }}, not $n',
    );
  }
  return n;
}

Set<int>? _ids(Map<String, Object?> args) {
  final v = args['photo_ids'];
  if (v == null) return null;
  if (v is! List) throw const McpToolError('photo_ids must be a list');
  return {
    for (final e in v)
      if (e is num && e.isFinite && e == e.roundToDouble())
        e.toInt()
      else
        throw McpToolError('photo_ids must be whole numbers, not $e'),
  };
}

PickFlag? _flag(Object? v) => v == null
    ? null
    : PickFlag.values.firstWhere(
        (f) => f.name == v,
        orElse: () => throw McpToolError('Unknown flag $v'),
      );

ColorLabel? _color(Object? v) => v == null
    ? null
    : ColorLabel.values.firstWhere(
        (c) => c.name == v,
        orElse: () => throw McpToolError('Unknown color $v'),
      );

typedef _Snapshot = ({
  int importId,
  String root,
  List<Photo> photos,
  PhotoGroupings groupings,
});

/// The grid's default order (capture time, then path; undated first).
int _gridOrder(Photo a, Photo b) {
  final at = a.capturedAt;
  final bt = b.capturedAt;
  if (at != bt) {
    if (at == null) return -1;
    if (bt == null) return 1;
    final byTime = at.compareTo(bt);
    if (byTime != 0) return byTime;
  }
  return a.path.compareTo(b.path);
}
