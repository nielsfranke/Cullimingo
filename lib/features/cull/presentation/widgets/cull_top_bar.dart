import 'dart:async';

import 'package:cullimingo/app/theme/tokens.dart';
import 'package:cullimingo/app/window_frame.dart';
import 'package:cullimingo/core/db/database.dart';
import 'package:cullimingo/features/cull/presentation/cull_providers.dart';
import 'package:cullimingo/features/cull/presentation/widgets/grid_zoom_slider.dart';
import 'package:cullimingo/features/filter/domain/photo_sort.dart';
import 'package:cullimingo/features/filter/presentation/filter_providers.dart';
import 'package:cullimingo/features/handoff/domain/external_editor.dart';
import 'package:cullimingo/features/handoff/presentation/send_to_button.dart';
import 'package:cullimingo/l10n/l10n.dart';
import 'package:cullimingo/l10n/l10n_helpers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The top application toolbar: library title + photo count on the left, and a
/// horizontally-scrolling row of folder/selection actions on the right
/// (`BUILD_PLAN.md` §7). Every folder-specific callback is nullable so the bar
/// disables the matching control when no folder is open.
class CullTopBar extends StatelessWidget {
  /// Creates the top bar.
  const CullTopBar({
    required this.count,
    required this.onOpenFolder,
    required this.onIngest,
    required this.includeSubfolders,
    required this.onIncludeSubfolders,
    required this.onSettings,
    required this.onShortcuts,
    required this.inspectorOpen,
    this.onToggleInspector,
    this.onFind,
    this.onCompare,
    this.onExpandBrackets,
    this.onFindSimilar,
    this.onClearSimilar,
    this.onImport,
    this.onSaveSelection,
    this.onLoadSelection,
    this.onDeleteSelection,
    this.onEditKeywords,
    this.onEditMetadata,
    this.onApplyTemplate,
    this.onGeocode,
    this.onResync,
    this.onFindOrphanedXmps,
    this.onEmbedMarksInJpegs,
    this.onRefresh,
    this.onDeleteRejects,
    this.onContactSheet,
    this.onSendTo,
    this.propagateMarksToStack = false,
    this.onTogglePropagateMarks,
    this.propagateMarksToPair = false,
    this.onTogglePropagateMarksToPair,
    this.cellWidth,
    this.onCellWidth,
    this.onZoomStart,
    this.onZoomEnd,
    super.key,
  });

  /// How many photos are in the open folder (0 = none).
  final int count;

  /// Opens a folder.
  final Future<void> Function() onOpenFolder;

  /// Opens the card-import flow.
  final Future<void> Function() onIngest;

  /// Whether "Open folder" includes sub-folders.
  final bool includeSubfolders;

  /// Toggles the include-subfolders setting.
  final ValueChanged<bool> onIncludeSubfolders;

  /// Opens the central Settings dialog (always available — app settings).
  final Future<void> Function() onSettings;

  /// Opens the keyboard-shortcuts cheat sheet (always available).
  final VoidCallback onShortcuts;

  /// Whether the metadata inspector panel is currently open.
  final bool inspectorOpen;

  /// Toggles the metadata inspector panel (null = disabled, no folder open).
  final VoidCallback? onToggleInspector;

  /// Opens the paste-a-list Find dialog (null = disabled, no folder).
  final Future<void> Function()? onFind;

  /// Opens the compare view on the selection (null = disabled, no folder).
  final VoidCallback? onCompare;

  /// Grows the selection to each photo's exposure-bracket siblings (null =
  /// disabled, no folder).
  final VoidCallback? onExpandBrackets;

  /// Runs the perceptual-hash "find similar" pass (null = disabled, no folder).
  final Future<void> Function()? onFindSimilar;

  /// Clears the computed similarity grouping (null = none computed).
  final VoidCallback? onClearSimilar;

  /// Opens the import-a-list flow (null = disabled, no folder).
  final Future<void> Function()? onImport;

  /// Saves the current selection under a name (null = disabled, no folder).
  final Future<void> Function()? onSaveSelection;

  /// Loads a saved selection into the grid (null = disabled, no folder).
  final void Function(SavedSelection)? onLoadSelection;

  /// Deletes a saved selection (null = disabled, no folder).
  final Future<void> Function(SavedSelection)? onDeleteSelection;

  /// Opens the keyword editor for the selection/focused photo (null = disabled).
  final VoidCallback? onEditKeywords;

  /// Opens the IPTC metadata editor for the selection/focused photo
  /// (null = disabled).
  final VoidCallback? onEditMetadata;

  /// Stamps the saved metadata template onto the selection (null = disabled).
  final VoidCallback? onApplyTemplate;

  /// Fills the selection's IPTC location from GPS (null = disabled).
  final VoidCallback? onGeocode;

  /// Re-reads sidecars from disk (null = disabled, no folder open).
  final Future<void> Function()? onResync;

  /// Checks the open folder for leftover XMP files, even with no photos.
  final Future<void> Function()? onFindOrphanedXmps;

  /// Writes the folder's JPEG marks into the files themselves, for Lightroom
  /// Classic (GitHub #32; null = disabled, no folder open).
  final Future<void> Function()? onEmbedMarksInJpegs;

  /// Re-scans the folder for added/removed files (null = disabled, no folder).
  final Future<void> Function()? onRefresh;

  /// Moves the folder's rejected photos to the OS trash (after confirmation).
  /// Null hides the entry.
  final VoidCallback? onDeleteRejects;

  /// Opens the ContactSheet dialog (send/pull); null = disabled, no folder.
  final Future<void> Function()? onContactSheet;

  /// Hands the selection to a "Send to" editor (null = hidden, no folder).
  /// The button itself also hides while no editor is configured.
  final ValueChanged<ExternalEditor>? onSendTo;

  /// Whether marking a photo also marks the rest of its exposure bracket — the
  /// live value of the same Settings toggle, surfaced here as a checkable
  /// "More" entry.
  final bool propagateMarksToStack;

  /// Flips [propagateMarksToStack] (null = disabled, no folder open).
  final VoidCallback? onTogglePropagateMarks;

  /// Whether marking a photo also marks its RAW+JPEG twin — the live value of
  /// the same Settings toggle, surfaced as a checkable "More" entry.
  final bool propagateMarksToPair;

  /// Flips [propagateMarksToPair] (null = hidden: no folder, or no pairs).
  final VoidCallback? onTogglePropagateMarksToPair;

  /// Current grid cell width, or `null` to hide the size slider (no photos).
  final double? cellWidth;

  /// Called as the size slider moves.
  final ValueChanged<double>? onCellWidth;

  /// Called once when a size-slider drag begins (freezes the thumbnail decode
  /// resolution so the live resize doesn't flicker).
  final VoidCallback? onZoomStart;

  /// Called once when a size-slider drag ends (re-decodes at the settled size).
  final VoidCallback? onZoomEnd;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return WindowBar(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          // Use the space left after window controls. Add labels in stages
          // so long translations never push the zoom slider off the left.
          final compact = count > 0 && width < 1230;
          final narrow = compact && width < 1160;
          return Row(
            children: [
              if (count == 0 || width >= 1330) ...[
                IgnorePointer(
                  child: Text(
                    l10n.topBarLibrary,
                    style: TextStyle(
                      color: context.palette.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
              ],
              if (count > 0) ...[
                if (width >= 930) ...[
                  IgnorePointer(
                    child: Text(
                      l10n.topBarPhotoCount(count),
                      style: TextStyle(color: context.palette.textSecondary),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                ],
                _SortButton(compact: narrow),
              ],
              _SyncIndicator(compact: compact),
              // Keep a drag target even during sync.
              const SizedBox(width: 48),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    reverse: true,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Folder-scoped view/browse controls, grouped together and
                        // only present with a folder open (so the divider never
                        // dangles on an empty bar).
                        if (count > 0) ...[
                          if (cellWidth != null && onCellWidth != null) ...[
                            Icon(
                              Icons.photo_size_select_large,
                              size: 16,
                              color: context.palette.textSecondary,
                            ),
                            SizedBox(
                              width: width < 1330 ? 100 : 140,
                              child: GridZoomSlider(
                                value: cellWidth!,
                                onChanged: onCellWidth!,
                                onZoomStart: onZoomStart ?? () {},
                                onZoomEnd: onZoomEnd ?? () {},
                              ),
                            ),
                            const _BarDivider(),
                          ],
                          if (onFind != null)
                            IconButton(
                              onPressed: onFind,
                              tooltip: l10n.topBarFindByFilenameTooltip(
                                localizedShortcut(l10n, 'F'),
                              ),
                              icon: const Icon(Icons.search, size: 18),
                            ),
                          if (onToggleInspector != null)
                            IconButton(
                              onPressed: onToggleInspector,
                              tooltip: inspectorOpen
                                  ? l10n.topBarHideInfoTooltip
                                  : l10n.topBarShowInfoTooltip,
                              icon: Icon(
                                Icons.info_outline,
                                size: 18,
                                color: inspectorOpen
                                    ? context.palette.accent
                                    : context.palette.textSecondary,
                              ),
                            ),
                          if (onSaveSelection != null &&
                              onLoadSelection != null &&
                              onDeleteSelection != null)
                            _SavedSelectionsButton(
                              onSave: onSaveSelection!,
                              onLoad: onLoadSelection!,
                              onDelete: onDeleteSelection!,
                            ),
                          const _BarDivider(),
                          if (onSendTo != null)
                            SendToButton(
                              onSendTo: onSendTo!,
                              compact: width < 1540,
                              trailing: const _BarDivider(),
                            ),
                        ],
                        // Keep the sub-folder toggle near the
                        // Open-folder button it modifies, next to card Import.
                        IconButton(
                          onPressed: () =>
                              onIncludeSubfolders(!includeSubfolders),
                          tooltip: includeSubfolders
                              ? l10n.topBarSubfoldersIncludedTooltip
                              : l10n.topBarSubfoldersTopOnlyTooltip,
                          icon: Icon(
                            Icons.account_tree_outlined,
                            size: 18,
                            color: includeSubfolders
                                ? context.palette.accent
                                : context.palette.textSecondary,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        if (compact)
                          IconButton(
                            tooltip: l10n.commonImport,
                            icon: const Icon(Icons.sd_card, size: 18),
                            onPressed: onIngest,
                          )
                        else
                          TextButton.icon(
                            onPressed: onIngest,
                            icon: const Icon(Icons.sd_card, size: 18),
                            label: Text(l10n.commonImport),
                          ),
                        const SizedBox(width: AppSpacing.sm),
                        Tooltip(
                          message: l10n.topBarOpenFolderTooltip(
                            localizedShortcut(l10n, 'O'),
                          ),
                          child: compact && width < 1080
                              ? IconButton.filled(
                                  onPressed: onOpenFolder,
                                  style: IconButton.styleFrom(
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(
                                        AppRadius.sm,
                                      ),
                                    ),
                                  ),
                                  icon: const Icon(Icons.folder_open, size: 18),
                                )
                              : FilledButton.icon(
                                  onPressed: onOpenFolder,
                                  icon: const Icon(Icons.folder_open, size: 18),
                                  label: Text(l10n.topBarOpenFolder),
                                ),
                        ),
                        const _BarDivider(),
                        // Always available, even with no folder.
                        IconButton(
                          onPressed: onShortcuts,
                          tooltip: l10n.topBarShortcutsTooltip,
                          icon: const Icon(Icons.keyboard_outlined, size: 18),
                        ),
                        IconButton(
                          onPressed: () => unawaited(onSettings()),
                          tooltip: l10n.settingsTitle,
                          icon: const Icon(Icons.settings_outlined, size: 18),
                        ),
                        // Keep the check in folders with only sidecars.
                        if (count > 0 || onFindOrphanedXmps != null) ...[
                          const SizedBox(width: AppSpacing.xs),
                          // MenuAnchor keeps the ⋮ button
                          // visible while the menu is open — clicking it again
                          // toggles the menu closed. PopupMenuButton drops a
                          // full-screen barrier over the button, which swallows
                          // that second click.
                          MenuAnchor(
                            alignmentOffset: const Offset(0, 8),
                            reservedPadding: WindowBar.menuInsets,
                            menuChildren: _moreMenuChildren(l10n),
                            builder: (context, controller, child) => IconButton(
                              tooltip: l10n.topBarMoreTooltip,
                              icon: const Icon(Icons.more_vert, size: 18),
                              onPressed: () => controller.isOpen
                                  ? controller.close()
                                  : controller.open(),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// The "More" menu's entries, grouped by purpose (review · metadata ·
  /// client · folder · destructive) with a divider between each non-empty
  /// group, so the long action list scans instead of reading as a flat
  /// grab-bag. Each entry only appears when its callback is wired (a folder
  /// is open).
  List<Widget> _moreMenuChildren(AppLocalizations l10n) {
    MenuItemButton item(String label, VoidCallback onPressed) =>
        MenuItemButton(onPressed: onPressed, child: Text(label));
    final groups = <List<Widget>>[
      [
        if (onCompare != null) item(l10n.moreCompareSelected, onCompare!),
        if (onExpandBrackets != null)
          item(l10n.moreExpandBrackets, onExpandBrackets!),
        // A mode toggle (mirrors the Settings checkbox), kept open on click so
        // its checkmark flips in place.
        if (onTogglePropagateMarks != null)
          CheckboxMenuButton(
            value: propagateMarksToStack,
            closeOnActivate: false,
            onChanged: (_) => onTogglePropagateMarks!(),
            child: Text(l10n.moreApplyMarksToBracket),
          ),
        if (onTogglePropagateMarksToPair != null)
          CheckboxMenuButton(
            value: propagateMarksToPair,
            closeOnActivate: false,
            onChanged: (_) => onTogglePropagateMarksToPair!(),
            child: Text(l10n.moreApplyMarksToPair),
          ),
        if (onFindSimilar != null)
          item(l10n.moreFindSimilar, () => unawaited(onFindSimilar!())),
        if (onClearSimilar != null)
          item(l10n.moreClearSimilar, onClearSimilar!),
      ],
      [
        if (onEditKeywords != null)
          item(l10n.moreEditKeywords, onEditKeywords!),
        if (onEditMetadata != null)
          item(l10n.moreEditMetadata, onEditMetadata!),
        if (onApplyTemplate != null)
          item(l10n.moreApplyTemplate, onApplyTemplate!),
        if (onGeocode != null) item(l10n.moreFillLocationFromGps, onGeocode!),
      ],
      [
        if (onImport != null)
          item(l10n.moreImportSelectionList, () => unawaited(onImport!())),
        if (onContactSheet != null)
          item(l10n.moreContactSheet, () => unawaited(onContactSheet!())),
      ],
      [
        if (onRefresh != null)
          item(
            l10n.moreRefreshFolder(localizedShortcut(l10n, 'R')),
            () => unawaited(onRefresh!()),
          ),
        if (onResync != null)
          item(l10n.moreResyncSidecars, () => unawaited(onResync!())),
        if (onFindOrphanedXmps != null)
          item(
            l10n.moreFindOrphanedXmps,
            () => unawaited(onFindOrphanedXmps!()),
          ),
        if (onEmbedMarksInJpegs != null)
          item(
            l10n.moreWriteMarksIntoJpegs,
            () => unawaited(onEmbedMarksInJpegs!()),
          ),
      ],
      // Destructive, so it sits alone behind a divider.
      [
        if (onDeleteRejects != null)
          item(
            l10n.moreDeleteRejected(localizedShortcut(l10n, 'Backspace')),
            onDeleteRejects!,
          ),
      ],
    ];
    final children = <Widget>[];
    for (final group in groups) {
      if (group.isEmpty) continue;
      if (children.isNotEmpty) children.add(const Divider(height: 1));
      children.addAll(group);
    }
    return children;
  }
}

/// A thin vertical rule that separates groups of toolbar controls.
class _BarDivider extends StatelessWidget {
  const _BarDivider();

  @override
  Widget build(BuildContext context) => Container(
    width: 1,
    height: 20,
    margin: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
    color: context.palette.border,
  );
}

/// Toolbar sort control (`BUILD_PLAN.md` §7): a "Sort by" menu of the sortable
/// fields plus an ascending/descending toggle. Reads/writes the sort provider
/// directly, so it needs no wiring through [CullTopBar].
class _SortButton extends ConsumerWidget {
  const _SortButton({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final sort = ref.watch(photoSortControllerProvider);
    final notifier = ref.read(photoSortControllerProvider.notifier);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        PopupMenuButton<PhotoSortKey>(
          tooltip: compact
              ? '${l10n.sortByTooltip} ${sort.key.localizedLabel(l10n)}'
              : l10n.sortByTooltip,
          popUpAnimationStyle: kMenuAnimationStyle,
          onSelected: notifier.setKey,
          itemBuilder: (context) => [
            for (final key in PhotoSortKey.values)
              CheckedPopupMenuItem(
                value: key,
                checked: key == sort.key,
                child: Text(key.localizedLabel(context.l10n)),
              ),
          ],
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.sort,
                  size: 16,
                  color: context.palette.textSecondary,
                ),
                if (!compact) ...[
                  const SizedBox(width: AppSpacing.xs),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 140),
                    child: Text(
                      sort.key.localizedLabel(l10n),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: context.palette.textPrimary,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
                Icon(
                  Icons.arrow_drop_down,
                  size: 18,
                  color: context.palette.textSecondary,
                ),
              ],
            ),
          ),
        ),
        IconButton(
          onPressed: notifier.toggleDirection,
          tooltip: sort.ascending
              ? l10n.sortAscendingTooltip
              : l10n.sortDescendingTooltip,
          icon: Icon(
            sort.ascending ? Icons.arrow_upward : Icons.arrow_downward,
            size: 16,
          ),
        ),
      ],
    );
  }
}

/// Shows "Syncing N…" while XMP sidecar writes are in flight, and nothing when
/// idle. Marks land in the DB (and the grid) instantly, then mirror to sidecars
/// in the background — this is the only visible sign that work is outstanding.
class _SyncIndicator extends ConsumerWidget {
  const _SyncIndicator({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(sidecarSyncProvider);
    if (pending == 0) return const SizedBox.shrink();
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(left: AppSpacing.md),
      child: Tooltip(
        message: compact
            ? l10n.syncIndicatorText(pending)
            : l10n.syncIndicatorTooltip,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 12,
              height: 12,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            if (!compact) ...[
              const SizedBox(width: AppSpacing.sm),
              Text(
                l10n.syncIndicatorText(pending),
                style: TextStyle(
                  color: context.palette.textSecondary,
                  fontSize: 12,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Sentinel for the "save current selection" entry in [_SavedSelectionsButton]
/// — a non-null value so `PopupMenuButton` doesn't treat it as a cancel.
class _SaveCurrentSelection {
  const _SaveCurrentSelection();
}

const _saveCurrentSelection = _SaveCurrentSelection();

/// Toolbar bookmark menu: save the current grid selection by name, and reload
/// or delete previously saved ones for the open import (`BUILD_PLAN.md` §5).
class _SavedSelectionsButton extends ConsumerWidget {
  const _SavedSelectionsButton({
    required this.onSave,
    required this.onLoad,
    required this.onDelete,
  });

  final Future<void> Function() onSave;
  final void Function(SavedSelection) onLoad;
  final Future<void> Function(SavedSelection) onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final saved =
        ref.watch(savedSelectionsProvider).value ?? const <SavedSelection>[];
    final hasSaved = saved.isNotEmpty;
    return PopupMenuButton<Object>(
      tooltip: l10n.savedSelectionsTooltip,
      popUpAnimationStyle: kMenuAnimationStyle,
      // A small accent dot when saved selections exist — present-or-not is all
      // we need, and a dot stays legible without covering the glyph.
      icon: hasSaved
          ? Badge(
              backgroundColor: context.palette.accent,
              smallSize: 8,
              offset: const Offset(1, -1),
              child: const Icon(Icons.bookmark, size: 18),
            )
          : const Icon(Icons.bookmark_border, size: 18),
      onSelected: (value) {
        if (value is SavedSelection) {
          onLoad(value);
        } else {
          unawaited(onSave());
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem<Object>(
          value: _saveCurrentSelection,
          child: Text(context.l10n.savedSelectionsSaveCurrent),
        ),
        if (saved.isNotEmpty) const PopupMenuDivider(),
        for (final selection in saved)
          PopupMenuItem<Object>(
            value: selection,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${selection.name} (${selection.photoIds.length})',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  tooltip: context.l10n.commonDelete,
                  iconSize: 16,
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () {
                    Navigator.of(context).pop();
                    unawaited(onDelete(selection));
                  },
                ),
              ],
            ),
          ),
      ],
    );
  }
}
