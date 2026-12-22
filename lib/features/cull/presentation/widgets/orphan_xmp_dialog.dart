import 'dart:async';

import 'package:cullimingo/app/theme/tokens.dart';
import 'package:cullimingo/core/files/open_external.dart';
import 'package:cullimingo/core/files/rel_path.dart';
import 'package:cullimingo/core/files/sidecar_path.dart';
import 'package:cullimingo/features/library/data/folder_scanner.dart';
import 'package:cullimingo/shared/widgets/file_path.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;

// A camera counter such as IMG_0001 is ambiguous. Suggest a second name
// only for the usual darktable numbering (_01 to _99, then _100 and up).
String _missingPhoto(String xmp) {
  final direct = p.basenameWithoutExtension(xmp);
  final version = darktableVersion(xmp);
  if (version == null ||
      (version.number.length > 2 && version.number.startsWith('0'))) {
    return 'No match for $direct';
  }
  return 'No match for $direct or ${p.basename(version.photo)}';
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

  Widget _summary(int count, {required bool failed}) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        recursive ? 'Folder and subfolders' : 'This folder only',
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      Text(nativePath(root), style: const TextStyle(fontSize: 13)),
      const SizedBox(height: AppSpacing.md),
      if (failed)
        const Text(
          'Scan incomplete. No results shown.',
          style: TextStyle(color: AppColors.labelYellow),
        )
      else ...[
        Text(switch (count) {
          0 => 'No orphaned XMP files found.',
          1 => '1 file has no matching photo in its folder.',
          final n => '$n files have no matching photo in their folders.',
        }),
        if (count > 0)
          const Text(
            'The photo may have been moved, renamed or sent to the Trash. '
            'Check the _Rejected folder too.',
            style: TextStyle(fontSize: 13),
          ),
        const SizedBox(height: AppSpacing.xs),
        const Text(
          'Checks sidecars such as IMG.CR2.xmp and '
          'IMG_01.CR2.xmp. Plain IMG.xmp files are skipped. '
          'No files are changed.',
          style: TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    ],
  );

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Orphaned XMP files'),
    content: SizedBox(
      width: 560,
      child: FutureBuilder<OrphanXmpScan>(
        future: scan,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Text('Could not check the folder. Try again.');
          }
          final result = snapshot.data;
          if (result == null) {
            return const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Checking XMP files…'),
                SizedBox(height: AppSpacing.md),
                LinearProgressIndicator(),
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
                return _summary(paths.length, failed: failed);
              }
              if (failed) {
                final problem = problems[index - 1];
                return Text('${nativePath(problem.path)}: ${problem.reason}');
              }
              final path = paths[index - 1];
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _missingPhoto(path),
                    style: const TextStyle(fontSize: 13),
                  ),
                  Row(
                    children: [
                      Expanded(child: CopyableFilePath(path)),
                      IconButton(
                        tooltip: revealInFileManagerLabel,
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
        child: const Text('Close'),
      ),
    ],
  );
}
