import 'dart:async';

import 'package:cullimingo/app/theme/tokens.dart';
import 'package:cullimingo/core/format/shortcut_labels.dart';
import 'package:cullimingo/features/cull/domain/cull_shortcuts.dart';
import 'package:cullimingo/features/cull/presentation/cull_providers.dart';
import 'package:cullimingo/features/cull/presentation/widgets/keyboard_shortcuts_editor.dart';
import 'package:cullimingo/l10n/l10n.dart';
import 'package:cullimingo/l10n/l10n_helpers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The rebindable actions grouped for display in the cheat sheet / editor.
const List<({String title, List<CullAction> actions})> kShortcutActionGroups = [
  (
    title: 'Rate, flag & label',
    actions: [
      CullAction.rate1,
      CullAction.rate2,
      CullAction.rate3,
      CullAction.rate4,
      CullAction.rate5,
      CullAction.clearRating,
      CullAction.pick,
      CullAction.reject,
      CullAction.colorRed,
      CullAction.colorYellow,
      CullAction.colorGreen,
      CullAction.colorBlue,
      CullAction.colorPurple,
      CullAction.keywords,
      CullAction.metadata,
      CullAction.applyTemplate,
      CullAction.rename,
      CullAction.rotateLeft,
      CullAction.rotateRight,
    ],
  ),
  (
    title: 'View & select',
    actions: [
      CullAction.select,
      CullAction.loupe,
      CullAction.zoomToggle,
      CullAction.zoomFit,
      CullAction.zoom50,
      CullAction.zoom100,
      CullAction.zoom200,
      CullAction.compare,
      CullAction.compareBurst,
      CullAction.expandBrackets,
      CullAction.cycleFileType,
      CullAction.showRawOnly,
      CullAction.showJpegOnly,
      CullAction.stackBrackets,
      CullAction.cyclePhotoBackground,
      CullAction.inspector,
    ],
  ),
  (
    title: 'Loupe overlays',
    actions: [
      CullAction.toggleHistogram,
      CullAction.toggleClipping,
      CullAction.toggleFocusPeaking,
    ],
  ),
];

/// Fixed (non-rebindable) keys shown for reference. A getter, not a const:
/// the ⌘/Ctrl labels follow the platform (see [modShortcut]).
List<({String keys, String does})> get kFixedShortcuts => [
  (keys: '← ↑ → ↓', does: 'Move focus'),
  (keys: 'Home / End', does: 'First / last photo'),
  (keys: 'Page Up / Down', does: 'One screen up / down'),
  (keys: 'Double-click', does: 'Open loupe / play video'),
  (keys: 'Enter', does: 'Loupe (also opens it)'),
  (keys: '[  ]', does: 'Previous / next photo in loupe'),
  (keys: 'Esc', does: 'Close loupe / compare, cancel search or dialog'),
  (keys: modShortcut('O'), does: 'Open folder'),
  (keys: modShortcut('T'), does: 'New tab'),
  (keys: modShortcut('W'), does: 'Close tab'),
  (keys: modShortcut('A'), does: 'Select all (filtered)'),
  (keys: modShortcut('R'), does: 'Refresh folder'),
  (keys: modShortcut('F'), does: 'Find by filename'),
  (keys: modShortcut('S'), does: 'Export'),
  (keys: modShortcut('Z'), does: 'Undo mark change'),
  (keys: modShortcut('Z', shift: true), does: 'Redo mark change'),
  (keys: modShortcut('Backspace'), does: 'Delete rejected photos…'),
  (keys: modShortcut('Enter'), does: 'Metadata editor: save & next photo'),
  (
    keys: modShortcut('Enter', shift: true),
    does: 'Metadata editor: previous photo',
  ),
  (keys: '?', does: 'Show this list'),
];

/// Localized action groups for display in the cheat sheet and editor.
List<({String title, List<CullAction> actions})> localizedShortcutActionGroups(
  AppLocalizations l10n,
) => [
  (
    title: l10n.shortcutGroupRateFlagLabel,
    actions: kShortcutActionGroups[0].actions,
  ),
  (
    title: l10n.shortcutGroupViewSelect,
    actions: kShortcutActionGroups[1].actions,
  ),
  (
    title: l10n.shortcutGroupLoupeOverlays,
    actions: kShortcutActionGroups[2].actions,
  ),
];

/// Localized fixed (non-rebindable) shortcuts shown for reference.
List<({String keys, String does})> localizedFixedShortcuts(
  AppLocalizations l10n,
) => [
  (keys: '← ↑ → ↓', does: l10n.shortcutFixedMoveFocus),
  (keys: l10n.shortcutKeyHomeEnd, does: l10n.shortcutFixedFirstLastPhoto),
  (keys: l10n.shortcutKeyPageUpDown, does: l10n.shortcutFixedPageUpDown),
  (keys: l10n.shortcutKeyDoubleClick, does: l10n.shortcutFixedDoubleClick),
  (keys: l10n.shortcutKeyEnter, does: l10n.shortcutFixedEnterLoupe),
  (keys: '[  ]', does: l10n.shortcutFixedPrevNextLoupe),
  (keys: l10n.shortcutKeyEsc, does: l10n.shortcutFixedEsc),
  (keys: localizedShortcut(l10n, 'O'), does: l10n.topBarOpenFolder),
  (keys: localizedShortcut(l10n, 'T'), does: l10n.shortcutFixedNewTab),
  (keys: localizedShortcut(l10n, 'W'), does: l10n.shortcutFixedCloseTab),
  (keys: localizedShortcut(l10n, 'A'), does: l10n.shortcutFixedSelectAll),
  (keys: localizedShortcut(l10n, 'R'), does: l10n.shortcutFixedRefreshFolder),
  (keys: localizedShortcut(l10n, 'F'), does: l10n.shortcutFixedFindByFilename),
  (keys: localizedShortcut(l10n, 'S'), does: l10n.shortcutFixedExport),
  (keys: localizedShortcut(l10n, 'Z'), does: l10n.shortcutFixedUndoMark),
  (
    keys: localizedShortcut(l10n, 'Z', shift: true),
    does: l10n.shortcutFixedRedoMark,
  ),
  (
    keys: localizedShortcut(l10n, 'Backspace'),
    does: l10n.shortcutFixedDeleteRejected,
  ),
  (
    keys: localizedShortcut(l10n, 'Enter'),
    does: l10n.shortcutFixedMetadataSaveNext,
  ),
  (
    keys: localizedShortcut(l10n, 'Enter', shift: true),
    does: l10n.shortcutFixedMetadataPrev,
  ),
  (keys: '?', does: l10n.shortcutFixedShowThisList),
];

/// Shows the keyboard-shortcuts cheat sheet (live bindings). Pass [firstRun]
/// for the auto-shown welcome variant (intro line + a single "Got it" button).
void showKeyboardShortcuts(BuildContext context, {bool firstRun = false}) {
  unawaited(
    showDialog<void>(
      context: context,
      builder: (_) => _KeyboardShortcutsDialog(firstRun: firstRun),
    ),
  );
}

class _KeyboardShortcutsDialog extends ConsumerWidget {
  const _KeyboardShortcutsDialog({this.firstRun = false});

  /// Whether this is the auto-shown first-run welcome (vs the `?` cheat sheet).
  final bool firstRun;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final shortcuts = ref.watch(cullShortcutsControllerProvider);
    return AlertDialog(
      title: Text(
        firstRun ? l10n.shortcutsWelcomeTitle : l10n.shortcutsDialogTitle,
      ),
      // First run: a short essentials list so a newcomer isn't buried under the
      // full keymap on launch — the whole list is one `?` away. The `?` cheat
      // sheet stays the two-column reference (rebindable cull keys left,
      // view/select + fixed navigation right).
      content: SizedBox(
        width: firstRun ? 420 : 680,
        child: SingleChildScrollView(
          child: firstRun
              ? _firstRunEssentials(context, shortcuts)
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Left: rebindable cull keys (short — a narrow key column).
                    Expanded(
                      child: _shortcutColumn(
                        l10n,
                        shortcuts,
                        groups: localizedShortcutActionGroups(l10n),
                        keyWidth: 108,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xl),
                    // Right: fixed navigation/app keys (long modifier combos).
                    Expanded(
                      child: _shortcutColumn(
                        l10n,
                        shortcuts,
                        groups: const [],
                        includeFixed: true,
                        keyWidth: 188,
                      ),
                    ),
                  ],
                ),
        ),
      ),
      actions: firstRun
          ? [
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l10n.commonGotIt),
              ),
            ]
          : [
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  showShortcutEditor(context);
                },
                child: Text(l10n.shortcutsCustomizeButton),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l10n.commonClose),
              ),
            ],
    );
  }

  // The trimmed first-run welcome: just enough keys to start culling, using
  // the live bindings. Everything else (and rebinding) is behind `?`.
  Widget _firstRunEssentials(BuildContext context, CullShortcuts shortcuts) {
    final l10n = context.l10n;
    String k(CullAction a) =>
        localizedKeyDisplayLabel(l10n, shortcuts.keyFor(a));
    final rows = <({String keys, String does})>[
      (keys: '← ↑ → ↓', does: l10n.shortcutsWelcomeMove),
      (
        keys: '${k(CullAction.rate1)} – ${k(CullAction.rate5)}',
        does: l10n.shortcutsWelcomeRate,
      ),
      (
        keys: '${k(CullAction.pick)}   ${k(CullAction.reject)}',
        does: l10n.shortcutsWelcomePickReject,
      ),
      (
        keys: '${k(CullAction.colorRed)} – ${k(CullAction.colorBlue)}',
        does: l10n.shortcutsWelcomeColors,
      ),
      (keys: k(CullAction.select), does: l10n.shortcutsWelcomeSelect),
      (keys: k(CullAction.loupe), does: l10n.shortcutsWelcomeLoupe),
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.shortcutsWelcomeIntro,
          style: TextStyle(color: context.palette.textSecondary, fontSize: 13),
        ),
        const SizedBox(height: AppSpacing.md),
        for (final r in rows) _Row(keys: r.keys, does: r.does, keyWidth: 108),
        const SizedBox(height: AppSpacing.lg),
        Text(
          l10n.shortcutsWelcomeFooter,
          style: TextStyle(color: context.palette.textSecondary, fontSize: 12),
        ),
      ],
    );
  }

  // One column of the cheat sheet: each [groups] section (header + its
  // rebindable rows), optionally followed by the fixed navigation/app section.
  // [keyWidth] sizes the key-cap column so keys and descriptions align.
  Widget _shortcutColumn(
    AppLocalizations l10n,
    CullShortcuts shortcuts, {
    required List<({String title, List<CullAction> actions})> groups,
    required double keyWidth,
    bool includeFixed = false,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final group in groups) ...[
          _Header(group.title),
          for (final a in group.actions)
            _Row(
              keys: localizedKeyDisplayLabel(l10n, shortcuts.keyFor(a)),
              does: a.localizedLabel(l10n),
              keyWidth: keyWidth,
            ),
        ],
        if (includeFixed) ...[
          _Header(l10n.shortcutGroupNavigationApp),
          for (final s in localizedFixedShortcuts(l10n))
            _Row(keys: s.keys, does: s.does, keyWidth: keyWidth),
        ],
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.sm),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title.toUpperCase(),
          style: TextStyle(
            color: context.palette.accentText,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Divider(height: 1, color: context.palette.border),
      ],
    ),
  );
}

class _Row extends StatelessWidget {
  const _Row({required this.keys, required this.does, required this.keyWidth});

  final String keys;
  final String does;
  final double keyWidth;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        SizedBox(
          width: keyWidth,
          child: Align(alignment: Alignment.centerLeft, child: _KeyCap(keys)),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            does,
            style: TextStyle(
              color: context.palette.textSecondary,
              fontSize: 13,
            ),
          ),
        ),
      ],
    ),
  );
}

/// A keyboard-key chip — the shortcut rendered as a little keycap so it reads
/// as a key, not prose.
class _KeyCap extends StatelessWidget {
  const _KeyCap(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: context.palette.surfaceElevated,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      border: Border.all(color: context.palette.border),
    ),
    child: Text(
      label,
      style: TextStyle(
        color: context.palette.textPrimary,
        fontSize: 12,
        fontWeight: FontWeight.w600,
        height: 1.1,
      ),
    ),
  );
}
