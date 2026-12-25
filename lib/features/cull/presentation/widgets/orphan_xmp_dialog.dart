import 'dart:async';

import 'package:cullimingo/app/theme/tokens.dart';
import 'package:cullimingo/core/files/open_external.dart';
import 'package:cullimingo/core/files/rel_path.dart';
import 'package:cullimingo/core/files/sidecar_path.dart';
import 'package:cullimingo/features/library/data/folder_scanner.dart';
import 'package:cullimingo/l10n/l10n.dart';
import 'package:cullimingo/l10n/l10n_helpers.dart';
import 'package:cullimingo/shared/widgets/file_path.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;

// A camera counter such as IMG_0001 is ambiguous. Suggest a second name
// only for the usual darktable numbering (_01 to _99, then _100 and up).
String _missingPhoto(AppLocalizations l10n, String xmp) {
  final direct = p.basenameWithoutExtension(xmp);
  final version = darktableVersion(xmp);
  if (version == null ||
      (version.number.length > 2 && version.number.startsWith('0'))) {
    return l10n.orphanXmpNoMatchOne(direct);
  }
  return l10n.orphanXmpNoMatchTwo(direct, p.basename(version.photo));
}

/// A read-only report for one folder. Keep the scan tied to the folder that
/// was open when the user invoked the command, even if a drive disappears.
class OrphanXmpDialog extends StatelessWidget {
  /// Creates an XMP report for [root].
  const OrphanXmpDialog({
    required this.root,
    required this.recursive,
    required this.scan,
    super.key,
  });

  /// Folder being checked.
  final String root;

  /// Whether the folder view includes subfolders.
  final bool recursive;

  /// One scan per invocation, shared across dialog rebuilds.
  final Future<OrphanXmpScan> scan;

  Widget _summary(AppLocalizations l10n, int count, {required bool failed}) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            recursive
                ? l10n.orphanXmpScopeRecursive
                : l10n.orphanXmpScopeTopOnly,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          Text(nativePath(root), style: const TextStyle(fontSize: 13)),
          const SizedBox(height: AppSpacing.md),
          if (failed)
            Text(
              l10n.orphanXmpScanIncomplete,
              style: const TextStyle(color: AppColors.labelYellow),
            )
          else ...[
            Text(l10n.orphanXmpResultCount(count)),
            if (count > 0)
              Text(
                l10n.orphanXmpHintMoved,
                style: const TextStyle(fontSize: 13),
              ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.orphanXmpMethodNote,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.orphanXmpTitle),
      content: SizedBox(
        width: 560,
        child: FutureBuilder<OrphanXmpScan>(
          future: scan,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Text(l10n.orphanXmpCouldNotCheck);
            }
            final result = snapshot.data;
            if (result == null) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(l10n.orphanXmpChecking),
                  const SizedBox(height: AppSpacing.md),
                  const LinearProgressIndicator(),
                ],
              );
            }
            final paths = result.paths;
            final problems = result.unreadable;
            final failed = problems.isNotEmpty;
            return ListView.separated(
              shrinkWrap: true,
              itemCount: 1 + (failed ? problems.length : paths.length),
              separatorBuilder: (_, _) => const Divider(),
              itemBuilder: (context, index) {
                if (index == 0) {
                  return _summary(l10n, paths.length, failed: failed);
                }
                if (failed) {
                  final problem = problems[index - 1];
                  return Text(
                    '${nativePath(problem.path)}: '
                    '${problem.localizedReason(l10n)}',
                  );
                }
                final path = paths[index - 1];
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _missingPhoto(l10n, path),
                      style: const TextStyle(fontSize: 13),
                    ),
                    Row(
                      children: [
                        Expanded(child: CopyableFilePath(path)),
                        IconButton(
                          tooltip: revealInFileManagerLocalizedLabel(l10n),
                          icon: const Icon(Icons.folder_open, size: 18),
                          onPressed: () => unawaited(revealInFileManager(path)),
                        ),
                      ],
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonClose),
        ),
      ],
    );
  }
}
