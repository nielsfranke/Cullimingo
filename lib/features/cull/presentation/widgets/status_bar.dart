import 'package:cullimingo/app/theme/tokens.dart';
import 'package:cullimingo/l10n/l10n.dart';
import 'package:cullimingo/l10n/l10n_helpers.dart';
import 'package:flutter/material.dart';

/// Slim bottom status bar (`BUILD_PLAN.md` §7): photo / selection counts on
/// the left, a compact export action on the right. Replaces the old
/// full-width "Export N Photos" bar — a permanent wizard-sized CTA cost a
/// whole thumbnail row for an action that lives in ⌘/Ctrl-S anyway.
class StatusBar extends StatelessWidget {
  /// Creates the status bar.
  const StatusBar({
    required this.total,
    required this.filteredCount,
    required this.selectedCount,
    this.hiddenSelectedCount = 0,
    this.onExport,
    super.key,
  });

  /// All photos in the open folder (unfiltered).
  final int total;

  /// Photos passing the active filter (what the grid shows).
  final int filteredCount;

  /// Photos currently selected.
  final int selectedCount;

  /// Selected photos the active filter hides (not marked by a batch mark).
  final int hiddenSelectedCount;

  /// Starts an export of the selection (or the filtered set when nothing is
  /// selected), or null to disable the button.
  final VoidCallback? onExport;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // "165 photos · 2 selected", or "12 of 165 photos · 2 selected" when a
    // filter is narrowing the grid.
    final counts = filteredCount == total
        ? l10n.statusBarTotalPhotos(total)
        : l10n.statusBarFilteredOfTotal(filteredCount, total);
    // A batch selection is where a digit lands on many frames at once, so it
    // stands out in the selection colour, with how to drop it (GitHub #28).
    final batch = selectedCount > 1;
    final selection = switch ((batch, hiddenSelectedCount > 0)) {
      (true, true) => l10n.statusBarSelectedBatchHidden(
        selectedCount,
        hiddenSelectedCount,
      ),
      (true, false) => l10n.statusBarSelectedBatch(selectedCount),
      (false, true) => l10n.statusBarSelectedHidden(
        selectedCount,
        hiddenSelectedCount,
      ),
      (false, false) => l10n.statusBarSelected(selectedCount),
    };

    // Export takes the *visible* selection (or the filtered set when nothing
    // is selected), so the button counts those — not the hidden ones.
    final visibleSelected = selectedCount - hiddenSelectedCount;
    final n = selectedCount > 0 ? visibleSelected : filteredCount;
    final label = selectedCount > 0
        ? l10n.statusBarExportSelected(n)
        : l10n.statusBarExportPhotos(n);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: context.palette.surface,
        border: Border(top: BorderSide(color: context.palette.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: '$counts · '),
                  TextSpan(
                    text: selection,
                    style: batch
                        ? TextStyle(
                            color: context.palette.success,
                            fontWeight: FontWeight.w600,
                          )
                        : null,
                  ),
                ],
              ),
              style: TextStyle(
                color: context.palette.textSecondary,
                fontSize: 12,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Tooltip(
            message: l10n.statusBarExportTooltip(localizedShortcut(l10n, 'S')),
            child: FilledButton.icon(
              onPressed: n == 0 ? null : onExport,
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 32),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                ),
                textStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              icon: const Icon(Icons.ios_share, size: 16),
              label: Text(label),
            ),
          ),
        ],
      ),
    );
  }
}
