import 'package:cullimingo/app/theme/tokens.dart';
import 'package:cullimingo/core/files/trash_fallback.dart';
import 'package:cullimingo/features/cull/data/reject_deleter.dart';
import 'package:cullimingo/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Confirms moving the folder's [count] rejected photos to the OS trash.
/// Resolves to `true` on confirm, `false`/`null` on cancel.
Future<bool?> showDeleteRejectsDialog(
  BuildContext context, {
  required int count,
  int duplicates = 0,
}) {
  final l10n = context.l10n;
  return _showTrashConfirmDialog(
    context,
    duplicates: duplicates,
    title: l10n.deleteRejectsTitle,
    body: l10n.deleteRejectsBody(count),
  );
}

/// Confirms moving [count] selected photos to the OS trash (the right-click
/// context menu's "Delete…" entry). Resolves to `true` on confirm,
/// `false`/`null` on cancel.
Future<bool?> showDeleteSelectedPhotosDialog(
  BuildContext context, {
  required int count,
  int duplicates = 0,
}) {
  final l10n = context.l10n;
  return _showTrashConfirmDialog(
    context,
    duplicates: duplicates,
    title: l10n.deleteSelectedTitle(count),
    body: l10n.deleteSelectedBody(count),
  );
}

Future<bool?> _showTrashConfirmDialog(
  BuildContext context, {
  required String title,
  required String body,
  required int duplicates,
}) {
  final l10n = context.l10n;
  final warning = duplicates == 0
      ? ''
      : '\n\n${l10n.deleteDarktableDuplicatesWarning(duplicates)}';
  return showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text('$body$warning'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(context.l10n.commonCancel),
        ),
        TextButton(
          style: TextButton.styleFrom(foregroundColor: context.palette.danger),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(context.l10n.deleteMoveToTrashButton),
        ),
      ],
    ),
  );
}

/// Asks what to do with [count] photos the OS refused to move to the Trash —
/// typically because they live on a network share, which has no trash
/// (GitHub #14). [reason] is a run-level trash error (e.g. `gio` missing), if
/// any. Offers the restorable [TrashFallback.rejectedFolder] first;
/// [TrashFallback.deletePermanently] needs a second confirmation. Resolves to
/// null on cancel.
Future<TrashFallback?> showTrashUnavailableDialog(
  BuildContext context, {
  required int count,
  String? reason,
}) async {
  final choice = await showDialog<TrashFallback>(
    context: context,
    builder: (context) {
      final l10n = context.l10n;
      return AlertDialog(
        title: Text(l10n.trashUnavailableTitle),
        content: SizedBox(
          width: 420,
          child: Text(
            '${reason ?? l10n.trashUnavailableDefaultReason(count)}\n\n'
            '${l10n.trashUnavailableFallbackOffer(count, kRejectedFolderName)}',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.commonCancel),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: context.palette.danger,
            ),
            onPressed: () =>
                Navigator.of(context).pop(TrashFallback.deletePermanently),
            child: Text(l10n.trashUnavailableDeletePermanentlyEllipsis),
          ),
          FilledButton(
            autofocus: true,
            onPressed: () =>
                Navigator.of(context).pop(TrashFallback.rejectedFolder),
            child: Text(
              l10n.trashUnavailableMoveToFolder(kRejectedFolderName),
            ),
          ),
        ],
      );
    },
  );
  if (choice != TrashFallback.deletePermanently) return choice;
  // Never delete for good without the second confirmation.
  if (!context.mounted) return null;
  final sure = await showDialog<bool>(
    context: context,
    builder: (context) {
      final l10n = context.l10n;
      return AlertDialog(
        title: Text(l10n.deletePermanentlyTitle(count)),
        content: Text(l10n.deletePermanentlyBody(count)),
        actions: [
          TextButton(
            autofocus: true,
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFB91C1C),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.deletePermanentlyButton),
          ),
        ],
      );
    },
  );
  return sure ?? false ? TrashFallback.deletePermanently : null;
}
