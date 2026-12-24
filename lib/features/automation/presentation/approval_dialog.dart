import 'dart:async';

import 'package:cullimingo/app/theme/tokens.dart';
import 'package:cullimingo/features/automation/presentation/automation_bridge.dart';
import 'package:cullimingo/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// How long an automation request waits for the user before it is declined —
/// under the 60 s many MCP clients wait for a tool call, so a late click
/// can't start an upload the client already gave up on.
const Duration approvalTimeout = Duration(seconds: 50);

/// Asks the user to approve [request] (an AI assistant's upload, …). Declined
/// on Cancel, Escape, or when nobody answers within [timeout] — an unattended
/// app never says yes.
Future<bool> showApprovalDialog(
  BuildContext context,
  ApprovalRequest request, {
  Duration timeout = approvalTimeout,
}) async {
  BuildContext? dialogContext;
  // Once the time is up a yes never counts, even if the dialog could not be
  // closed yet (it had not built when the timer fired): the flag is checked
  // again on confirm and when the dialog builds.
  var timedOut = false;
  var closed = false;
  void close() {
    final ctx = dialogContext;
    if (closed || ctx == null || !ctx.mounted) return;
    final route = ModalRoute.of(ctx);
    if (route == null) return;
    closed = true;
    // Pop only our own dialog, even if something opened on top of it.
    if (route.isCurrent) {
      Navigator.of(ctx).pop(false);
    } else {
      Navigator.of(ctx).removeRoute(route);
    }
  }

  final timer = Timer(timeout, () {
    timedOut = true;
    close();
  });
  try {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) {
        dialogContext = context;
        if (timedOut) {
          WidgetsBinding.instance.addPostFrameCallback((_) => close());
        }
        final l10n = context.l10n;
        return AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.smart_toy_outlined, size: 20),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: Text(request.title)),
            ],
          ),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.approvalIntro,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                for (final line in request.lines)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                    child: Text(
                      line,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 13,
                      ),
                    ),
                  ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.approvalTimeoutNote(timeout.inSeconds),
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(l10n.approvalDecline),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(!timedOut),
              child: Text(request.confirmLabel),
            ),
          ],
        );
      },
    );
    return (ok ?? false) && !timedOut;
  } finally {
    timer.cancel();
  }
}
