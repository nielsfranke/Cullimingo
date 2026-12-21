import 'dart:io';
import 'dart:isolate';

import 'package:cullimingo/core/files/sidecar_path.dart';
import 'package:cullimingo/features/library/data/folder_scanner.dart';
import 'package:cullimingo/features/metadata/data/darktable_versions.dart';
import 'package:cullimingo/features/metadata/domain/xmp_data.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

/// Only photos with an edit indicator or a duplicate need an entry.
final darktableIndexProvider =
    NotifierProvider<DarktableIndex, Map<String, DarktableInfo>>(
      DarktableIndex.new,
    );

/// The filesystem owns darktable versions. Share scan results across tabs
/// without adding fake photos or changing the primary photo's cull marks.
class DarktableIndex extends Notifier<Map<String, DarktableInfo>> {
  @override
  Map<String, DarktableInfo> build() => const {};

  /// Reuse the library listing on open and refresh. A plain card needs no
  /// extra directory listing, XML parse or filesystem stat.
  Future<void> scan(List<ScannedFile> files) async {
    final candidates = <String, List<String>>{};
    for (final file in files) {
      if (file.companions.isEmpty) continue;
      final xmp = file.companions
          .where(
            (c) =>
                p.extension(c).toLowerCase() == '.xmp' &&
                p.extension(p.withoutExtension(c)).toLowerCase() ==
                    p.extension(file.path).toLowerCase(),
          )
          .toList();
      if (xmp.isNotEmpty) candidates[file.path] = xmp;
    }
    if (candidates.isEmpty && state.isEmpty) return;
    await _update(files.map((f) => f.path), _read(candidates));
  }

  /// Re-list sidecars for the explicit XMP sync command, which does not
  /// re-import photos. New duplicates and deleted packets matter too.
  Future<void> resync(List<String> paths) =>
      _update(paths, _listAndRead(paths));

  static Future<Map<String, DarktableInfo>> _listAndRead(List<String> paths) =>
      Isolate.run(() {
        final dirs = <String, List<String>>{};
        for (final path in paths) {
          (dirs[p.dirname(path)] ??= []).add(path);
        }
        final candidates = <String, List<String>>{};
        for (final dir in dirs.keys) {
          try {
            final members = Directory(dir)
                .listSync(followLinks: false)
                .whereType<File>()
                .map((e) => e.path)
                .toList();
            final extra = darktableCompanions(members);
            final names = {
              for (final path in members) path.toLowerCase(): path,
            };
            for (final path in dirs[dir]!) {
              final files = [
                ?names[fileSidecarPath(path).toLowerCase()],
                ...?extra[path.toLowerCase()],
              ];
              if (files.isNotEmpty) candidates[path] = files;
            }
          } on FileSystemException {
            // Missing drives have no readable edit status.
          }
        }
        return _collect(candidates);
      });

  Future<void> _update(
    Iterable<String> paths,
    Future<Map<String, DarktableInfo>> pending,
  ) async {
    final before = state;
    final found = await pending;
    if (!ref.mounted) return;
    final next = {...state};
    for (final path in paths) {
      // Don't undo a mark saved while a background refresh was parsing.
      if (before[path] != state[path]) continue;
      final info = found[path];
      if (info == null) {
        next.remove(path);
      } else {
        next[path] = info;
      }
    }
    state = next;
  }

  static Future<Map<String, DarktableInfo>> _read(
    Map<String, List<String>> files,
  ) => Isolate.run(() => _collect(files));

  static Map<String, DarktableInfo> _collect(Map<String, List<String>> files) {
    final result = <String, DarktableInfo>{};
    for (final entry in files.entries) {
      final info = readDarktableInfo(entry.key, entry.value);
      if (info.edit != DarktableEdit.none || info.variants.isNotEmpty) {
        result[entry.key] = info;
      }
    }
    return result;
  }

  /// Update all views only after the sidecar has been replaced successfully.
  Future<void> save(
    String photo,
    DarktableVariant version,
    XmpData marks,
  ) async {
    final saved = await saveDarktableVariant(photo, version, marks);
    if (!ref.mounted) return;
    final info = state[photo];
    if (info == null) return;
    state = {
      ...state,
      photo: (
        edit: info.edit,
        variants: [
          for (final item in info.variants)
            if (item.path == version.path) saved else item,
        ],
      ),
    };
  }

  /// Drop entries for closed folders or photos removed from the workspace.
  void retain(bool Function(String path) keep) {
    if (state.isEmpty) return;
    state = {...state}..removeWhere((path, _) => !keep(path));
  }

  /// Drop the previous filenames before scanning the new ones. The base
  /// XMP can confirm a duplicate's original name even on an automatic edit.
  Future<void> renamed(Map<String, String> paths) async {
    if (!paths.keys.any(state.containsKey)) return;
    retain((path) => !paths.containsKey(path));
    await resync(paths.values.toList());
  }
}
