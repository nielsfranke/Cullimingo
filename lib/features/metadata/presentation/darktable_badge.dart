import 'dart:async';

import 'package:cullimingo/app/theme/tokens.dart';
import 'package:cullimingo/features/cull/presentation/widgets/cull_toolbar.dart';
import 'package:cullimingo/features/metadata/data/darktable_versions.dart';
import 'package:cullimingo/features/metadata/domain/xmp_data.dart';
import 'package:cullimingo/features/metadata/presentation/darktable_index.dart';
import 'package:cullimingo/shared/models/cull_marks.dart';
import 'package:cullimingo/shared/widgets/file_path.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

String _status(DarktableEdit edit) => switch (edit) {
  DarktableEdit.none => 'No edits detected',
  DarktableEdit.edited => 'Edited in darktable',
  DarktableEdit.unknown => 'Edit status unknown',
};

/// Compact filename indicator in the grid/loupe, with a longer inspector form.
class DarktableBadge extends ConsumerWidget {
  /// Creates the badge for a single source photo.
  const DarktableBadge({required this.path, this.expanded = false, super.key});

  /// Path of the shared photo.
  final String path;

  /// Whether to spell out the status and duplicate count in the inspector.
  final bool expanded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final info = ref.watch(darktableIndexProvider.select((all) => all[path]));
    if (info == null) return const SizedBox.shrink();
    final count = info.variants.length;
    final edited = info.edit == DarktableEdit.edited;
    final status = _status(info.edit);
    final copies = '$count ${count == 1 ? 'duplicate' : 'duplicates'}';
    final title = [
      if (info.edit != DarktableEdit.none) status,
      if (count > 0) 'darktable · $copies',
    ].join('\n');
    final label = switch (info.edit) {
      DarktableEdit.edited => 'dt ✓',
      DarktableEdit.unknown => 'dt ?',
      DarktableEdit.none => 'dt',
    };
    return Padding(
      padding: expanded
          ? const EdgeInsets.only(top: AppSpacing.sm)
          : const EdgeInsets.only(left: AppSpacing.xs),
      child: Tooltip(
        message:
            '$title\nPreview excludes darktable edits.'
            '${count > 0 ? '\nClick to manage duplicates.' : ''}',
        child: Material(
          color: AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: count == 0
                ? null
                : () => unawaited(
                    showDialog<void>(
                      context: context,
                      builder: (_) => _VersionDialog(path: path),
                    ),
                  ),
            child: Padding(
              padding: expanded
                  ? const EdgeInsets.all(AppSpacing.sm)
                  : const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    expanded ? title : '$label${count == 0 ? '' : ' +$count'}',
                    style: TextStyle(
                      fontSize: expanded ? 12 : 10,
                      fontWeight: FontWeight.w600,
                      color: edited
                          ? AppColors.selection
                          : AppColors.textPrimary,
                    ),
                  ),
                  if (expanded && count > 0) ...[
                    const Spacer(),
                    const Icon(Icons.chevron_right, size: 16),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _VersionDialog extends ConsumerStatefulWidget {
  const _VersionDialog({required this.path});
  final String path;

  @override
  ConsumerState<_VersionDialog> createState() => _VersionDialogState();
}

class _VersionDialogState extends ConsumerState<_VersionDialog> {
  String? _busy;
  String? _error;

  Future<void> _save(
    DarktableVariant version, {
    int? rating,
    PickFlag? flag,
    ColorLabel? color,
  }) async {
    if (_busy != null) return;
    setState(() {
      _busy = version.path;
      _error = null;
    });
    // darktable encodes a reject as rating -1. A star click clears that
    // reject, and rejecting clears the previous star count.
    final nextFlag =
        flag ??
        (rating != null && version.flag == PickFlag.reject
            ? PickFlag.none
            : version.flag);
    try {
      await ref
          .read(darktableIndexProvider.notifier)
          .save(
            widget.path,
            version,
            XmpData(
              rating: nextFlag == PickFlag.reject
                  ? 0
                  : rating ?? version.rating,
              color: color ?? version.color,
              flag: nextFlag,
            ),
          );
    } on Object {
      if (mounted) {
        setState(
          () => _error =
              'Could not save ${p.basename(version.path)}. '
              'Refresh the folder and check file permissions.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Widget _original(DarktableEdit edit) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      CopyableFilePath(widget.path),
      const SizedBox(height: AppSpacing.sm),
      Text('Original · ${_status(edit)}'),
      const SizedBox(height: AppSpacing.sm),
      const Text(
        'All versions share one preview. Edit the original in the grid. '
        'Open darktable to view edits or delete a duplicate.',
        style: TextStyle(fontSize: 13),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final info = ref.watch(
      darktableIndexProvider.select((all) => all[widget.path]),
    );
    final versions = info?.variants ?? const <DarktableVariant>[];
    return AlertDialog(
      title: const Text('darktable duplicates'),
      content: SizedBox(
        width: 480,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: versions.length + 1,
                separatorBuilder: (_, _) => const Divider(),
                itemBuilder: (context, i) {
                  // Keep long paths scrollable with the duplicate controls.
                  if (i == 0) {
                    return _original(info?.edit ?? DarktableEdit.unknown);
                  }
                  final v = versions[i - 1];
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Duplicate ${v.number} · ${_status(v.edit)}',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      FileNameLabel(
                        v.path,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      if (!v.writable)
                        const Text(
                          'Read only. Check the XMP and its original.',
                          style: TextStyle(fontSize: 12),
                        )
                      else
                        IgnorePointer(
                          ignoring: _busy != null,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: MarkControls(
                              rating: v.rating,
                              color: v.color,
                              flag: v.flag,
                              onRating: (value) =>
                                  unawaited(_save(v, rating: value)),
                              onFlag: (value) =>
                                  unawaited(_save(v, flag: value)),
                              onColor: (value) =>
                                  unawaited(_save(v, color: value)),
                            ),
                          ),
                        ),
                      if (_busy == v.path) const LinearProgressIndicator(),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            const Text(
              'Marks save directly to each XMP. In darktable, enable checking '
              'for updated XMP files at startup and reload them. '
              'Picks are only visible in Cullimingo.',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            if (_error != null)
              Text(_error!, style: const TextStyle(color: AppColors.labelRed)),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Done'),
        ),
      ],
    );
  }
}
