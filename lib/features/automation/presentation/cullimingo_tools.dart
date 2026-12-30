import 'dart:async';
import 'dart:io';

import 'package:cullimingo/core/db/database.dart';
import 'package:cullimingo/core/files/filename_match.dart';
import 'package:cullimingo/core/files/rel_path.dart';
import 'package:cullimingo/core/files/supported_files.dart';
import 'package:cullimingo/core/secrets/secret_store.dart';
import 'package:cullimingo/core/settings/app_settings.dart';
import 'package:cullimingo/core/text/latin_text.dart';
import 'package:cullimingo/core/vips/vips_encoder.dart';
import 'package:cullimingo/features/automation/domain/mcp_protocol.dart';
import 'package:cullimingo/features/automation/presentation/automation_bridge.dart';
import 'package:cullimingo/features/cull/presentation/background_jobs.dart';
import 'package:cullimingo/features/cull/presentation/cull_job_runner.dart';
import 'package:cullimingo/features/cull/presentation/cull_providers.dart';
import 'package:cullimingo/features/export/domain/export_plan.dart';
import 'package:cullimingo/features/export/domain/export_preset.dart';
import 'package:cullimingo/features/export/domain/export_sources.dart';
import 'package:cullimingo/features/export/presentation/export_dialog.dart';
import 'package:cullimingo/features/filter/domain/photo_filter.dart';
import 'package:cullimingo/features/filter/presentation/filter_providers.dart';
import 'package:cullimingo/features/handoff/data/contactsheet_client.dart';
import 'package:cullimingo/features/handoff/data/cs_credentials.dart';
import 'package:cullimingo/features/handoff/data/transfer_service.dart';
import 'package:cullimingo/features/handoff/domain/cs_links.dart';
import 'package:cullimingo/features/handoff/domain/cs_models.dart';
import 'package:cullimingo/features/handoff/domain/gallery_path.dart';
import 'package:cullimingo/features/handoff/domain/gallery_tree.dart';
import 'package:cullimingo/features/handoff/domain/pull_marks.dart';
import 'package:cullimingo/features/handoff/presentation/contactsheet_dialog.dart';
import 'package:cullimingo/features/handoff/presentation/transfer_dialog.dart';
import 'package:cullimingo/features/metadata/domain/keyword_text.dart';
import 'package:cullimingo/l10n/l10n.dart';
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
- Photos are addressed by the numeric ids from list_photos. To act on a
  list of file names (from a client's mail, say), pass them to
  select_photos as filenames.
- The grid in the app may show a filter (get_workspace); the tools still
  see every photo. set_view_filter changes what the user sees.
- Exposure brackets: each bracket has one reference frame (the normal, 0 EV
  exposure). select_photos can pick the reference of every bracket, or grow a
  selection to whole brackets.
- Do not judge photos by their content: the user decides what to keep. Only
  set marks the user asked for.
- The contactsheet_* tools are optional: they work only when the user has
  set up a ContactSheet server in the app. contactsheet_send needs the user's
  approval in the Cullimingo window within 50 seconds; tell them before you
  call it. export_photos and transfer_photos ask the same way. Before
  applying client marks you are unsure about, call
  contactsheet_pull with preview set: it changes nothing.''';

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
        'max_rating': {
          'type': 'integer',
          'minimum': 0,
          'maximum': 5,
          'description': '0 = only unrated photos.',
        },
        'color': {
          'type': 'string',
          'enum': ['red', 'yellow', 'green', 'blue', 'purple', 'none'],
        },
        'file_type': {
          'type': 'string',
          'enum': ['raw', 'jpeg'],
        },
        'camera': {
          'type': 'string',
          'description': 'Camera model contains this text (case ignored).',
        },
        'captured_after': {
          'type': 'string',
          'description': 'ISO 8601 date or date-time, inclusive.',
        },
        'captured_before': {
          'type': 'string',
          'description': 'ISO 8601 date or date-time, exclusive.',
        },
        'keyword': {
          'type': 'string',
          'description':
              'Has a keyword equal to this (case ignored). Keywords with '
              'levels look like animals|dogs: give one level or the '
              'whole keyword.',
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
          'Changes the selection in the app. Pass photo_ids, filenames, '
          'saved_selection, or set bracket_references to select the 0 EV '
          'frame of every bracket. expand_brackets / expand_pairs grow the '
          'result to whole brackets / RAW+JPEG pairs.',
      properties: {
        'photo_ids': {
          'type': 'array',
          'items': {'type': 'integer'},
        },
        'filenames': {
          'type': 'array',
          'items': {'type': 'string'},
          'description':
              'File names to select, with or without extension or path '
              "(case ignored), e.g. from a client's list. A name matches "
              'both RAW and JPEG unless raw_only is set. Names not found are '
              'reported.',
        },
        'raw_only': {
          'type': 'boolean',
          'description':
              'With filenames: keep only the RAW of a RAW+JPEG pair.',
        },
        'saved_selection': {
          'type': 'string',
          'description': 'Name of a selection saved in this folder.',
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
        'expand_pairs': {
          'type': 'boolean',
          'description': 'Also select the RAW/JPEG twin of each photo.',
        },
      },
      handler: t.select,
    ),
    McpTool(
      name: 'set_marks',
      description:
          'Sets rating, pick flag and/or colour label on photos (default: '
          'the current selection). Like marking in the app, the marks also '
          "go to each photo's bracket and RAW/JPEG twin when the app's "
          'settings say so. Undoable in the app: each of rating, flag and '
          'colour is its own undo step.',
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
          'description':
              'Also mark the other frames of each bracket, whatever the '
              "app's setting.",
        },
        'whole_pair': {
          'type': 'boolean',
          'description':
              'Also mark the RAW/JPEG twin of each photo, whatever the '
              "app's setting.",
        },
      },
      handler: t.setMarks,
    ),
    McpTool(
      name: 'set_view_filter',
      description:
          'Sets the filter of the grid the user sees (replacing the current '
          'one; pass nothing to clear it). Does not change any photo. '
          'Returns how many photos are shown.',
      properties: {
        'min_rating': {'type': 'integer', 'minimum': 0, 'maximum': 5},
        'rating_comparison': {
          'type': 'string',
          'enum': [for (final c in RatingComparison.values) c.name],
          'description': 'Compare with min_rating (1–5). Defaults to atLeast.',
        },
        'unrated_only': {'type': 'boolean'},
        'flag': {
          'type': 'string',
          'enum': ['pick', 'reject', 'none'],
        },
        'color': {
          'type': 'string',
          'enum': ['red', 'yellow', 'green', 'blue', 'purple', 'none'],
        },
        'file_type': {
          'type': 'string',
          'enum': ['raw', 'jpeg'],
        },
        'name_contains': {'type': 'string'},
        'selected_only': {'type': 'boolean'},
        'has_keyword': {'type': 'boolean'},
        'needs_caption': {'type': 'boolean'},
        'hide_jpeg_pairs': {
          'type': 'boolean',
          'description': 'Show a RAW+JPEG pair as one tile.',
        },
        'collapse_brackets': {
          'type': 'boolean',
          'description': 'Show each bracket as its 0 EV frame.',
        },
      },
      handler: t.setViewFilter,
    ),
    McpTool(
      name: 'save_selection',
      description:
          'Saves photos under a name in this folder (default: the current '
          'selection), replacing a saved selection of the same name. '
          'Restore it with select_photos saved_selection.',
      properties: {
        'name': {'type': 'string'},
        'photo_ids': {
          'type': 'array',
          'items': {'type': 'integer'},
        },
      },
      required: ['name'],
      handler: t.saveSelection,
    ),
    McpTool(
      name: 'export_photos',
      description:
          'Renders photos (default: the current selection) as JPEG, WebP or '
          'AVIF into a folder, keeping file names; size, quality and format '
          "come from the arguments, not the app's saved export settings. "
          'Originals are never overwritten; earlier exports of the same '
          'name only with replace_existing. The user must approve in the '
          'app first. Runs in the background (job_status).',
      properties: {
        'destination': {
          'type': 'string',
          'description':
              'Absolute folder to write into (created if missing; its '
              'parent must exist).',
        },
        'photo_ids': {
          'type': 'array',
          'items': {'type': 'integer'},
        },
        'long_edge': {
          'type': 'integer',
          'minimum': 0,
          'maximum': 20000,
          'description':
              'Pixels on the long edge (16 or more); 0 = original size. '
              'Default 2048.',
        },
        'quality': {'type': 'integer', 'minimum': 50, 'maximum': 100},
        'format': {
          'type': 'string',
          'enum': [for (final f in ExportFormat.values) f.name],
          'description': 'Default jpeg; webp and avif need libvips.',
        },
        'replace_existing': {
          'type': 'boolean',
          'description':
              'Replace files of the same name already in destination '
              '(default false: refused, with their names).',
        },
      },
      required: ['destination'],
      destructive: true,
      handler: t.exportPhotos,
    ),
    McpTool(
      name: 'transfer_photos',
      description:
          'Copies or moves the original files (default: the current '
          'selection, plus the hidden frames of brackets the grid shows '
          'stacked), with their XMP sidecars, into a folder. A RAW+JPEG '
          'twin only comes along with whole_pair. Existing files are never '
          'overwritten. The user must approve in the app first. Runs in '
          'the background (job_status).',
      properties: {
        'destination': {
          'type': 'string',
          'description': 'Absolute folder (created if missing).',
        },
        'mode': {
          'type': 'string',
          'enum': ['copy', 'move'],
        },
        'photo_ids': {
          'type': 'array',
          'items': {'type': 'integer'},
        },
        'include_sidecars': {
          'type': 'boolean',
          'description': 'Carry .xmp sidecars along (default true).',
        },
        'whole_pair': {
          'type': 'boolean',
          'description': 'Also take the RAW/JPEG twin of each photo.',
        },
      },
      required: ['destination', 'mode'],
      destructive: true,
      handler: t.transferPhotos,
    ),
    McpTool(
      name: 'contactsheet_list_galleries',
      description:
          'Lists the galleries on the configured ContactSheet server with '
          'their full paths and photo counts. To find the gallery for a '
          "folder: get_workspace shows a tab's linked gallery; otherwise "
          'search with distinctive words from the folder name. Every word '
          'must match, so leave out words the gallery may not contain (a '
          'date, a job number). With no match it returns similar galleries; '
          'parent galleries often hold no photos themselves. Ask the user '
          'when more than one gallery fits.',
      readOnly: true,
      exclusive: false,
      properties: {
        'query': {
          'type': 'string',
          'description':
              'Only galleries whose path contains every word of this text '
              '(case, accents, _ and - ignored).',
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
          'description':
              'Gallery names from the top level down, e.g. '
              '["Client", "Shoot", "Proofs"]. Check existing spellings with '
              'contactsheet_list_galleries first.',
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
          'the one the folder was uploaded to. With several folders open, '
          'call it once per folder.',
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
          'description':
              'Gallery names from the top level down, e.g. '
              '["Client", "Shoot", "Proofs"]. Pass gallery_id or '
              'gallery_path, not both.',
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
      name: 'job_status',
      description:
          'Progress of running background jobs (ContactSheet upload or '
          'pull, export, copy/move) and how the last of each ended. Poll it '
          'after contactsheet_send, export_photos or transfer_photos.',
      readOnly: true,
      exclusive: false,
      handler: (_) => t.status(),
    ),
    McpTool(
      name: 'cancel_job',
      description: 'Cancels a running background job.',
      exclusive: false,
      properties: {
        'job': {
          'type': 'string',
          'enum': ['contactsheet', 'export', 'transfer'],
        },
      },
      required: ['job'],
      handler: t.cancel,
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
    // An open tab for the same folder spelled differently (decomposed
    // umlauts) is reused under its own spelling, never opened twice.
    // Otherwise it opens as given: upload records hold the spelling the
    // folder was opened with.
    final wanted = _findTab(path)?.sourcePath ?? p.normalize(path);
    await open(wanted);
    final tab = _findTab(wanted);
    if (tab == null) throw McpToolError('Could not open $path');
    return (importId: tab.importId, folder: tab.sourcePath);
  }

  /// The open tab for [folder]: an exact match first, else one whose path
  /// differs only in Unicode composition (macOS stores "u" + U+0308, a
  /// model types "ü"). Accents still count: "Muller" is not "Müller".
  CullTab? _findTab(String folder) {
    final tabs = ref.read(workspaceProvider).tabs;
    final exact = p.normalize(folder);
    for (final t in tabs) {
      if (p.normalize(t.sourcePath) == exact) return t;
    }
    final composed = p.normalize(composeLatin(folder));
    for (final t in tabs) {
      if (p.normalize(composeLatin(t.sourcePath)) == composed) return t;
    }
    return null;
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
            'contactsheet_gallery_id': linkForFolder(
              links,
              ws.tabs[i].sourcePath,
              baseUrl,
            )?.galleryId,
          },
      ],
      'active_folder': active?.sourcePath,
      if (snap != null) ...{
        'photos': snap.photos.length,
        'selected': ref.read(cullControllerProvider).selectedIds.length,
        // What tools act on without photo_ids (the filter hides the rest).
        'selected_visible': _visibleSelection(snap).length,
        'brackets': snap.groupings.brackets.bracketCount,
        // The grid may hide photos (filter in the app); the tools still see
        // all of them.
        'filter_active': filter.isActive,
        if (filter.isActive) ...{
          'view_filter': _filterJson(filter),
          'shown_in_grid': ref.read(filteredPhotosProvider).length,
        },
        'saved_selections': [
          for (final s
              in await ref
                  .read(appDatabaseProvider)
                  .watchSavedSelections(snap.importId)
                  .first)
            {'name': s.name, 'photos': s.photoIds.length},
        ],
      },
      'contactsheet_configured':
          (settings.contactSheetBaseUrl ?? '').isNotEmpty,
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
    final selectedOnly = _bool(args, 'selected_only') ?? false;
    final refsOnly = _bool(args, 'bracket_references_only') ?? false;
    final nameArg = _string(args, 'name_contains');
    final nameContains = nameArg == null
        ? null
        : composeLatin(nameArg).toLowerCase();
    final maxRating = _int(args, 'max_rating', min: 0, max: 5);
    final camera = _string(args, 'camera')?.toLowerCase();
    final after = _date(args, 'captured_after');
    final before = _date(args, 'captured_before');
    final keywordArg = _string(args, 'keyword');
    final keyword = keywordArg == null
        ? null
        : keywordLevels(keywordArg.toLowerCase()).join('|');
    final matching = [
      for (final photo in photos)
        if ((flag == null || photo.flag == flag) &&
            (color == null || photo.colorLabel == color) &&
            (minRating == null || photo.rating >= minRating) &&
            (maxRating == null || photo.rating <= maxRating) &&
            (camera == null ||
                (photo.camera ?? '').toLowerCase().contains(camera)) &&
            (after == null ||
                (photo.capturedAt != null &&
                    !photo.capturedAt!.isBefore(after))) &&
            (before == null ||
                (photo.capturedAt != null &&
                    photo.capturedAt!.isBefore(before))) &&
            (keyword == null ||
                photo.keywords.any((k) {
                  final own = k.toLowerCase();
                  return own == keyword || keywordLevels(own).contains(keyword);
                })) &&
            (fileType == null ||
                (fileType == 'raw' ? photo.isRaw : isJpegPath(photo.path))) &&
            (!selectedOnly || selected.contains(photo.id)) &&
            (!refsOnly ||
                groups.isReference(photo.id) ||
                !groups.memberIds.contains(photo.id)) &&
            (nameContains == null ||
                composeLatin(
                  p.basename(photo.path),
                ).toLowerCase().contains(nameContains)))
          photo,
    ];
    final offset = _int(args, 'offset', min: 0) ?? 0;
    final limit = _int(args, 'limit', min: 1, max: 1000) ?? 200;
    final page = matching.skip(offset).take(limit);
    return {
      'total': matching.length,
      'offset': offset,
      'photos': [
        for (final photo in page)
          _photoJson(photo, root, snap.groupings, selected),
      ],
    };
  }

  Map<String, Object?> _photoJson(
    Photo photo,
    String root,
    PhotoGroupings groupings,
    Set<int> selected,
  ) {
    final groups = groupings.brackets;
    final group = groups.groupOf(photo.id);
    final pair = groupings.pairs.groupOf(photo.id);
    final caption = photo.iptc.caption.trim();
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
      if (photo.camera != null) 'camera': photo.camera,
      if (photo.keywords.isNotEmpty) 'keywords': photo.keywords,
      if (caption.isNotEmpty) 'caption': caption,
      if (pair.length > 1)
        'pair_ids': [
          for (final id in pair)
            if (id != photo.id) id,
        ],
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
    var given = _ids(args);
    final notFound = <String>[];
    final names = _stringList(args, 'filenames');
    if (names != null) {
      if (given != null) {
        throw const McpToolError('Pass photo_ids or filenames, not both');
      }
      final rawOnly = _bool(args, 'raw_only') ?? false;
      given = matchPhotoIds(names, snap.photos, rawOnly: rawOnly);
      final local = {for (final ph in snap.photos) normalizeName(ph.path)};
      notFound.addAll(names.where((n) => !local.contains(normalizeName(n))));
    }
    final saved = _string(args, 'saved_selection');
    if (saved != null) {
      if (given != null) {
        throw const McpToolError(
          'Pass only one of photo_ids, filenames, saved_selection',
        );
      }
      final all = await ref
          .read(appDatabaseProvider)
          .watchSavedSelections(snap.importId)
          .first;
      final hit = all.where((s) => s.name == saved).firstOrNull;
      if (hit == null) {
        throw McpToolError(
          'No saved selection “$saved” here '
          '(have: ${all.map((s) => s.name).join(', ')})',
        );
      }
      // Photos since removed from the folder are dropped.
      given = hit.photoIds.toSet().intersection(known);
    }
    var ids = given ?? <int>{};
    if (_bool(args, 'bracket_references') ?? false) {
      final pool = given ?? known;
      final singles = _bool(args, 'include_singles') ?? true;
      ids = {
        for (final id in pool)
          if (groups.isReference(id) ||
              (singles && !groups.memberIds.contains(id)))
            id,
      };
    } else if (given == null) {
      throw const McpToolError(
        'Pass photo_ids, filenames, saved_selection or bracket_references',
      );
    }
    final unknown = ids.difference(known);
    if (unknown.isNotEmpty) {
      throw McpToolError(
        'Not in the active folder: ${unknown.take(10).join(', ')}',
      );
    }
    if (_bool(args, 'expand_brackets') ?? false) {
      ids = {...ids, for (final id in ids) ...groups.groupOf(id)};
    }
    if (_bool(args, 'expand_pairs') ?? false) {
      final pairs = snap.groupings.pairs;
      ids = {...ids, for (final id in ids) ...pairs.groupOf(id)};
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
    return {
      'selected': next.length,
      if (notFound.isNotEmpty) 'not_found': notFound.take(200).toList(),
    };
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
    if (_bool(args, 'whole_bracket') ?? false) {
      final groups = snap.groupings.brackets;
      ids = {...ids, for (final id in ids) ...groups.groupOf(id)};
    }
    if (_bool(args, 'whole_pair') ?? false) {
      final pairs = snap.groupings.pairs;
      ids = {...ids, for (final id in ids) ...pairs.groupOf(id)};
    }
    final rating = _int(args, 'rating', min: 0, max: 5);
    final flag = _flag(args['flag']);
    final color = _color(args['color']);
    if (rating == null && flag == null && color == null) {
      throw const McpToolError('Pass rating, flag and/or color');
    }
    final controller = ref.read(cullControllerProvider.notifier);
    // grow: the app's propagate-to-bracket / to-pair settings, as keyboard
    // marking does; pinned to this folder's groupings.
    final within = snap.groupings;
    if (rating != null) {
      await controller.setRatingForIds(
        ids,
        rating,
        grow: true,
        within: within,
      );
    }
    if (flag != null) {
      await controller.setFlagForIds(ids, flag, grow: true, within: within);
    }
    if (color != null) {
      await controller.setColorForIds(ids, color, grow: true, within: within);
    }
    return {'updated': ids.length};
  }

  Future<Object?> setViewFilter(Map<String, Object?> args) async {
    _activeFolder();
    final type = _string(args, 'file_type');
    final comparison = _string(args, 'rating_comparison') ?? 'atLeast';
    final filter = PhotoFilter(
      minRating: _int(args, 'min_rating', min: 0, max: 5) ?? 0,
      ratingComparison: RatingComparison.values.firstWhere(
        (c) => c.name == comparison,
        orElse: () =>
            throw McpToolError('Unknown rating comparison $comparison'),
      ),
      unratedOnly: _bool(args, 'unrated_only') ?? false,
      flag: _flag(args['flag']),
      color: _color(args['color']),
      fileType: switch (type) {
        null => FileTypeFilter.all,
        'raw' => FileTypeFilter.raw,
        'jpeg' => FileTypeFilter.jpeg,
        _ => throw McpToolError('file_type must be raw or jpeg, not $type'),
      },
      query: _string(args, 'name_contains') ?? '',
      selectedOnly: _bool(args, 'selected_only') ?? false,
      hasKeyword: _bool(args, 'has_keyword') ?? false,
      needsCaption: _bool(args, 'needs_caption') ?? false,
      hideJpegPairs: _bool(args, 'hide_jpeg_pairs') ?? false,
      collapseBrackets: _bool(args, 'collapse_brackets') ?? false,
    );
    if (filter.minRating > 0 && filter.unratedOnly) {
      throw const McpToolError(
        'min_rating and unrated_only exclude each other',
      );
    }
    ref.read(photoFilterControllerProvider.notifier).restore(filter);
    return {
      'filter_active': filter.isActive,
      'shown_in_grid': ref.read(filteredPhotosProvider).length,
    };
  }

  Future<Object?> saveSelection(Map<String, Object?> args) async {
    final snap = await _snapshot();
    final name = _string(args, 'name')?.trim() ?? '';
    if (name.isEmpty) throw const McpToolError('name is required');
    final known = {for (final photo in snap.photos) photo.id};
    final ids = _ids(args) ?? _visibleSelection(snap);
    if (ids.isEmpty) throw const McpToolError('Nothing selected');
    final unknown = ids.difference(known);
    if (unknown.isNotEmpty) {
      throw McpToolError(
        'Not in the active folder: ${unknown.take(10).join(', ')}',
      );
    }
    await ref
        .read(appDatabaseProvider)
        .saveSelection(
          importId: snap.importId,
          name: name,
          photoIds: [
            for (final photo in snap.photos)
              if (ids.contains(photo.id)) photo.id,
          ],
        );
    return {'saved': name, 'photos': ids.length};
  }

  /// The photos a job acts on: photo_ids, else the visible selection, in
  /// grid order; refuses ids from other folders.
  List<Photo> _jobPhotos(_Snapshot snap, Map<String, Object?> args) {
    final ids = _ids(args) ?? _visibleSelection(snap);
    if (ids.isEmpty) {
      throw const McpToolError(
        'Nothing selected — select photos first or pass photo_ids',
      );
    }
    final chosen = [
      for (final photo in snap.photos)
        if (ids.contains(photo.id)) photo,
    ];
    if (chosen.length != ids.length) {
      throw const McpToolError('Some photo_ids are not in the active folder');
    }
    return chosen;
  }

  /// An absolute destination folder whose parent exists.
  String _destination(Map<String, Object?> args) {
    final dest = _string(args, 'destination');
    if (dest == null || !p.isAbsolute(dest)) {
      throw const McpToolError('destination must be an absolute folder');
    }
    final normalized = p.normalize(dest);
    if (!Directory(p.dirname(normalized)).existsSync()) {
      throw McpToolError('The parent of $normalized does not exist');
    }
    if (FileSystemEntity.typeSync(normalized) == FileSystemEntityType.file) {
      throw McpToolError('$normalized is a file');
    }
    return normalized;
  }

  /// The approval dialog speaks the user's language; tool replies stay English.
  AppLocalizations get _l10n =>
      resolveAppLocalizations(ref.read(appLanguageSettingProvider));

  Future<bool> _approve(ApprovalRequest request) async {
    final approve = _bridge.approve;
    if (approve == null) throw const McpToolError('The app is not ready yet');
    return approve(request);
  }

  Future<List<Photo>> _withKeywordLevels(List<Photo> photos) =>
      ref.read(cullControllerProvider.notifier).withKeywordLevels(photos);

  Future<Object?> exportPhotos(Map<String, Object?> args) async {
    final snap = await _snapshot();
    final chosen = _jobPhotos(snap, args);
    final dest = _destination(args);
    final longEdge = _int(args, 'long_edge', min: 0, max: 20000) ?? 2048;
    if (longEdge > 0 && longEdge < 16) {
      throw const McpToolError('long_edge must be 0 or at least 16');
    }
    final replace = _bool(args, 'replace_existing') ?? false;
    final quality = _int(args, 'quality', min: 50, max: 100) ?? 85;
    final formatName = _string(args, 'format') ?? 'jpeg';
    final format = ExportFormat.values.firstWhere(
      (f) => f.name == formatName,
      orElse: () => throw McpToolError('Unknown format $formatName'),
    );
    if (format != ExportFormat.jpeg && !VipsEncoder.available) {
      throw McpToolError(
        '${format.name} needs libvips, which is not available — use jpeg',
      );
    }
    if (ref.read(backgroundJobsProvider).export != null) {
      throw const McpToolError('An export is already running');
    }
    // Exporting into the source folder would mix renders with originals
    // (also when spelled differently: case, umlauts, a symlink).
    if (chosen.any((ph) => _sameDir(p.dirname(ph.path), dest))) {
      throw const McpToolError(
        "destination is the photos' own folder — pick another one",
      );
    }
    final preset = ExportPreset(
      longEdge: longEdge == 0 ? 1000000 : longEdge,
      quality: quality,
      format: format,
    );
    final plan = buildExportPlan(
      exportSourcesFor(await _withKeywordLevels(chosen)),
      preset,
    );
    final outputs = [for (final item in plan) joinRelPath(dest, item.relPath)];
    final existing = [
      for (final o in outputs)
        if (File(o).existsSync()) o,
    ];
    // Never an original of this folder, however the name is spelled
    // (IMG_1.jpg onto the camera's IMG_1.JPG on a case-insensitive disk).
    final byName = <String, List<String>>{};
    for (final ph in snap.photos) {
      byName.putIfAbsent(normalizeName(ph.path), () => []).add(ph.path);
    }
    for (final o in existing) {
      final twins = byName[normalizeName(o)] ?? const <String>[];
      if (twins.any((src) => _sameFile(o, src))) {
        throw McpToolError(
          'The export would overwrite the original ${p.basename(o)}',
        );
      }
    }
    if (existing.isNotEmpty && !replace) {
      throw McpToolError(
        '${existing.length} file(s) of the same name are already in '
        '$dest (${existing.take(5).map(p.basename).join(', ')}'
        '${existing.length > 5 ? ', …' : ''}). Pass replace_existing to '
        'replace them, or pick another folder.',
      );
    }
    final replaced = existing.length;
    final replacedNames =
        '${existing.take(3).map(p.basename).join(', ')}'
        '${replaced > 3 ? ', …' : ''}';
    final l10n = _l10n;
    final kind = format.name.toUpperCase();
    final ok = await _approve(
      ApprovalRequest(
        title: l10n.approvalExportTitle,
        lines: [
          l10n.approvalFrom(p.basename(snap.root), chosen.length),
          if (longEdge == 0)
            l10n.approvalExportAsOriginalSize(kind, quality)
          else
            l10n.approvalExportAsLongEdge(kind, longEdge, quality),
          l10n.approvalTo(dest),
          if (replaced > 0) l10n.approvalReplacesFiles(replaced, replacedNames),
        ],
        confirmLabel: l10n.exportSubmitButton(chosen.length),
      ),
    );
    if (!ok) throw const McpToolError('The user declined the export');
    if (ref.read(backgroundJobsProvider).export != null) {
      throw const McpToolError('An export is already running');
    }
    ref
        .read(cullJobRunnerProvider)
        .runExportJob(
          ExportRequest(
            plan: plan,
            destinationRoot: dest,
            preset: preset,
            openWhenDone: false,
          ),
        );
    return {'started': true, 'photos': chosen.length, 'destination': dest};
  }

  Future<Object?> transferPhotos(Map<String, Object?> args) async {
    final snap = await _snapshot();
    var chosen = _jobPhotos(snap, args);
    // Like the app's dialog: a bracket the grid shows stacked moves whole.
    var grow = <int>{};
    if (_ids(args) == null &&
        ref.read(photoFilterControllerProvider).collapseBrackets) {
      final brackets = snap.groupings.brackets;
      grow = {for (final ph in chosen) ...brackets.groupOf(ph.id)};
    }
    if (_bool(args, 'whole_pair') ?? false) {
      final pairs = snap.groupings.pairs;
      grow = {
        ...grow,
        for (final ph in chosen) ...pairs.groupOf(ph.id),
        for (final id in grow) ...pairs.groupOf(id),
      };
    }
    if (grow.isNotEmpty) {
      final ids = {for (final ph in chosen) ph.id, ...grow};
      chosen = [
        for (final ph in snap.photos)
          if (ids.contains(ph.id)) ph,
      ];
    }
    final dest = _destination(args);
    final mode = switch (_string(args, 'mode')) {
      'copy' => TransferMode.copy,
      'move' => TransferMode.move,
      final other => throw McpToolError(
        'mode must be copy or move, not $other',
      ),
    };
    final sidecars = _bool(args, 'include_sidecars') ?? true;
    if (ref.read(backgroundJobsProvider).transfer != null) {
      throw const McpToolError('A copy or move is already running');
    }
    // Also when spelled differently (case, umlauts, a symlink): a move onto
    // itself would delete the only copy.
    if (chosen.any((ph) => _sameDir(p.dirname(ph.path), dest))) {
      throw const McpToolError('The photos are already in that folder');
    }
    final verb = mode == TransferMode.move ? 'move' : 'copy';
    final isMove = mode == TransferMode.move;
    final l10n = _l10n;
    final folder = p.basename(snap.root);
    final ok = await _approve(
      ApprovalRequest(
        title: isMove ? l10n.approvalMoveTitle : l10n.approvalCopyTitle,
        lines: [
          if (sidecars)
            l10n.approvalFromWithSidecars(folder, chosen.length)
          else
            l10n.approvalFrom(folder, chosen.length),
          l10n.approvalTo(dest),
          if (isMove) l10n.approvalOriginalsLeave(folder),
        ],
        confirmLabel: isMove
            ? l10n.transferMoveButton(chosen.length)
            : l10n.transferCopyButton(chosen.length),
      ),
    );
    if (!ok) throw McpToolError('The user declined the $verb');
    // A move drops rows of the active tab: it must still be this folder.
    _ensureStillActive(snap);
    if (ref.read(backgroundJobsProvider).transfer != null) {
      throw const McpToolError('A copy or move is already running');
    }
    unawaited(
      ref
          .read(cullJobRunnerProvider)
          .runTransferJob(
            TransferRequest(
              sources: [for (final ph in chosen) ph.path],
              destinationRoot: dest,
              mode: mode,
              includeSidecars: sidecars,
              openWhenDone: false,
            ),
          ),
    );
    return {
      'started': true,
      'mode': mode.name,
      'photos': chosen.length,
      'destination': dest,
    };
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
      if (rows.isEmpty && words.isNotEmpty) {
        // A typo on either side (folder "Reigeoldswil", gallery
        // "Reigoldswil") finds nothing: offer the closest galleries so the
        // model can ask the user.
        final scored = <({int score, int photos, Map<String, Object?> row})>[];
        for (final row in flattenGalleryTree(tree)) {
          final path = galleryPathNames(tree, row.gallery.id)!;
          final score = _similarity(words, _searchWords(path.join(' ')));
          if (score == 0) continue;
          scored.add((
            score: score,
            photos: row.gallery.imageCount,
            row: {
              'id': row.gallery.id,
              'path': path,
              'photos': row.gallery.imageCount,
            },
          ));
        }
        scored.sort((a, b) {
          final byScore = b.score.compareTo(a.score);
          return byScore != 0 ? byScore : b.photos.compareTo(a.photos);
        });
        return {
          'galleries': const <Object?>[],
          'total': 0,
          if (scored.isNotEmpty)
            'similar': [for (final s in scored.take(20)) s.row],
        };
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
    if (id != null && args['gallery_path'] != null) {
      throw const McpToolError(
        'Pass either gallery_id or gallery_path, not both',
      );
    }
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
        'A ContactSheet job is already running — check job_status',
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
    final review = _bool(args, 'review_mode') ?? true;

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
      final l10n = _l10n;
      final newPath = target.missing.join(' / ');
      final ok = await approve(
        ApprovalRequest(
          title: l10n.approvalUploadTitle,
          lines: [
            l10n.approvalFrom(p.basename(folder), chosen.length),
            l10n.approvalExportAsLongEdge('JPEG', longEdge, quality),
            l10n.approvalTo(fullPath),
            if (target.missing.isNotEmpty)
              review
                  ? l10n.approvalNewGalleriesReview(newPath)
                  : l10n.approvalNewGalleries(newPath),
          ],
          confirmLabel: l10n.approvalUploadButton(chosen.length),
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

      final sources = exportSourcesFor(await _withKeywordLevels(chosen));
      unawaited(
        ref
            .read(cullJobRunnerProvider)
            .runContactSheetSend(
              ContactSheetRequest(
                baseUrl: creds.baseUrl,
                token: creds.token,
                sources: sources,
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
        'next': 'Poll job_status until it finishes',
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
    final preview = _bool(args, 'preview') ?? false;
    final int importId;
    final String folder;
    if (wanted != null && preview) {
      // A preview never opens or switches tabs.
      final tab = _findTab(wanted);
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
    // A preview only reads, so a running upload doesn't block it.
    if (!preview) _ensureIdle();
    final expand = _bool(args, 'expand_brackets');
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
            'No gallery is linked to this folder — pass gallery_id or '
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
      if (preview) {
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
        importCollections: _bool(args, 'import_collections') ?? false,
        galleryId: gallery.id,
        filter: filter,
        importId: importId,
        expandBrackets: expand,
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
    final marked = marks.where((m) => markPasses(m, PullFilter.all)).length;
    final liked = {
      for (final m in marks)
        if (m.likes > 0) normalizeName(m.filename),
    };
    final unmatched = [
      for (final mark in marks)
        if (markPasses(mark, filter) &&
            !localNames.contains(normalizeName(mark.filename)))
          mark.filename,
    ];
    return {
      'preview': true,
      'changed': 'nothing',
      'folder': folder,
      'gallery_id': gallery.id,
      'gallery_path': ?galleryPath,
      'gallery_photos': marks.length,
      'client_marked': marked,
      if (marks.isEmpty && gallery.children.isNotEmpty)
        'hint':
            'This gallery holds no photos itself; its sub-galleries may: '
            '${gallery.children.map((c) => '“${c.name}” (${c.id}, '
                '${c.imageCount} photos)').join(', ')}',
      'would_mark': [
        for (final m in resolved.take(500))
          {
            'id': m.photoId,
            'file': p.relative(byId[m.photoId]!.path, from: folder),
            'current_rating': byId[m.photoId]!.rating,
            'current_color': byId[m.photoId]!.colorLabel.name,
            if (m.rating != null) 'rating': m.rating,
            if (m.color != null) 'color': m.color!.name,
            if (liked.contains(normalizeName(byId[m.photoId]!.path)))
              'liked': true,
          },
      ],
      'would_mark_total': resolved.length,
      if (skipped.isNotEmpty) 'skipped_other_folder': skipped,
      if (unmatched.isNotEmpty) 'no_local_photo': unmatched.take(100).toList(),
    };
  }

  Future<Map<String, Object?>> status() async {
    final jobs = ref.read(backgroundJobsProvider);
    final runner = ref.read(cullJobRunnerProvider);
    Map<String, Object?>? progress(JobProgress? job) => job == null
        ? null
        : {'step': job.verb, 'done': job.done, 'total': job.total};
    Map<String, Object?>? result(
      ({DateTime at, bool ok, String message})? last,
    ) => last == null
        ? null
        : {
            'ok': last.ok,
            'message': last.message,
            'at': last.at.toIso8601String(),
          };
    return {
      'jobs': {
        'contactsheet': {
          'running': progress(jobs.contactSheet),
          'last': result(runner.lastContactSheetResult),
        },
        'export': {
          'running': progress(jobs.export),
          'last': result(runner.lastExportResult),
        },
        'transfer': {
          'running': progress(jobs.transfer),
          'last': result(runner.lastTransferResult),
        },
      },
    };
  }

  Future<Object?> cancel(Map<String, Object?> args) async {
    final jobs = ref.read(backgroundJobsProvider);
    final runner = ref.read(cullJobRunnerProvider);
    final job = _string(args, 'job');
    final (running, stop) = switch (job) {
      'contactsheet' => (jobs.contactSheet, runner.cancelContactSheet),
      'export' => (jobs.export, runner.cancelExport),
      'transfer' => (jobs.transfer, runner.cancelTransfer),
      _ => throw McpToolError('Unknown job $job'),
    };
    if (running == null) {
      return {'cancelled': false, 'reason': 'Nothing is running'};
    }
    stop();
    return {'cancelled': true};
  }
}

/// Lower-cased words for loose matching: separators dropped, accents
/// removed (composed or decomposed alike) and the ae/oe/ue spellings folded
/// ("2026-12-21 Müller_Str" and "Mueller" both give "muller"). Both sides
/// fold the same way, so "ue" in other words does no harm.
List<String> _searchWords(String text) {
  const fold = {'ae': 'a', 'oe': 'o', 'ue': 'u', 'ß': 'ss'};
  var t = stripLatinAccents(text.toLowerCase());
  fold.forEach((k, v) => t = t.replaceAll(k, v));
  return [
    for (final w in t.split(RegExp(r'[\s_\-./,()]+')))
      if (w.isNotEmpty) w,
  ];
}

/// How many query [words] nearly match a word of a gallery path: exact or
/// contained, or (for words of 4+ letters) within a small edit distance.
/// Short words and numbers ("12", "am") only count as whole words.
int _similarity(List<String> words, List<String> pathWords) {
  var score = 0;
  for (final w in words) {
    final hit = pathWords.any((g) {
      if (g == w) return true;
      if (w.length < 3 || g.length < 3) return false;
      if (g.contains(w)) return true;
      // The other way round only for real words: "2026" or "and" inside a
      // longer query word must not make every gallery similar.
      if (g.length >= 4 && !_digits.hasMatch(g) && w.contains(g)) return true;
      if (w.length < 4) return false;
      return _editDistance(w, g, w.length >= 7 ? 2 : 1);
    });
    if (hit) score++;
  }
  return score;
}

final RegExp _digits = RegExp(r'^\d+$');

/// Whether [a] and [b] are within [max] edits (insert, delete, substitute,
/// swap of neighbours).
bool _editDistance(String a, String b, int max) {
  if ((a.length - b.length).abs() > max) return false;
  var prev2 = <int>[];
  var prev = [for (var j = 0; j <= b.length; j++) j];
  for (var i = 1; i <= a.length; i++) {
    final cur = [i, ...List.filled(b.length, 0)];
    for (var j = 1; j <= b.length; j++) {
      final cost = a[i - 1] == b[j - 1] ? 0 : 1;
      var v = [
        prev[j] + 1,
        cur[j - 1] + 1,
        prev[j - 1] + cost,
      ].reduce((x, y) => x < y ? x : y);
      if (i > 1 &&
          j > 1 &&
          a[i - 1] == b[j - 2] &&
          a[i - 2] == b[j - 1] &&
          prev2[j - 2] + 1 < v) {
        v = prev2[j - 2] + 1;
      }
      cur[j] = v;
    }
    prev2 = prev;
    prev = cur;
  }
  return prev[b.length] <= max;
}

/// Same folder on disk, also when the text differs (case on a
/// case-insensitive volume, composed vs decomposed umlauts, a symlink).
bool _sameDir(String a, String b) {
  if (p.equals(a, b)) return true;
  try {
    return Directory(a).existsSync() &&
        Directory(b).existsSync() &&
        FileSystemEntity.identicalSync(a, b);
  } on FileSystemException {
    return false;
  }
}

/// Same file on disk (see [_sameDir]).
bool _sameFile(String a, String b) {
  if (p.equals(a, b)) return true;
  try {
    return File(a).existsSync() &&
        File(b).existsSync() &&
        FileSystemEntity.identicalSync(a, b);
  } on FileSystemException {
    return false;
  }
}

Map<String, Object?> _filterJson(PhotoFilter f) => {
  if (f.minRating > 0) 'min_rating': f.minRating,
  if (f.minRating > 0 && f.ratingComparison != RatingComparison.atLeast)
    'rating_comparison': f.ratingComparison.name,
  if (f.unratedOnly) 'unrated_only': true,
  if (f.flag != null) 'flag': f.flag!.name,
  if (f.color != null) 'color': f.color!.name,
  if (f.fileType != FileTypeFilter.all) 'file_type': f.fileType.name,
  if (f.query.trim().isNotEmpty) 'name_contains': f.query.trim(),
  if (f.selectedOnly) 'selected_only': true,
  if (f.hasKeyword) 'has_keyword': true,
  if (f.needsCaption) 'needs_caption': true,
  if (f.burstsOnly) 'bursts_only': true,
  if (f.hideJpegPairs) 'hide_jpeg_pairs': true,
  if (f.collapseBrackets) 'collapse_brackets': true,
};

/// An ISO 8601 date or date-time; a bare date is local midnight.
DateTime? _date(Map<String, Object?> args, String key) {
  final v = _string(args, key);
  if (v == null) return null;
  final d = DateTime.tryParse(v.trim());
  if (d == null) throw McpToolError('$key must be an ISO 8601 date');
  return d;
}

List<String>? _stringList(Map<String, Object?> args, String key) {
  final v = args[key];
  if (v == null) return null;
  if (v is! List || v.any((e) => e is! String)) {
    throw McpToolError('$key must be a list of strings');
  }
  final out = [
    for (final e in v.cast<String>())
      if (e.trim().isNotEmpty) e.trim(),
  ];
  if (out.isEmpty) throw McpToolError('$key is empty');
  return out;
}

bool? _bool(Map<String, Object?> args, String key) {
  final v = args[key];
  if (v == null) return null;
  if (v is! bool) throw McpToolError('$key must be true or false');
  return v;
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
