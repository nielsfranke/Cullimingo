import 'dart:async';

import 'package:cullimingo/app/theme/tokens.dart';
import 'package:cullimingo/core/format/shortcut_labels.dart';
import 'package:cullimingo/features/cull/domain/cull_shortcuts.dart';
import 'package:cullimingo/features/cull/presentation/cull_providers.dart';
import 'package:cullimingo/features/cull/presentation/widgets/keyboard_shortcuts_editor.dart';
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
    final shortcuts = ref.watch(cullShortcutsControllerProvider);
    return AlertDialog(
      title: Text(firstRun ? 'Welcome to Cullimingo' : 'Keyboard shortcuts'),
      // First run: a short essentials list so a newcomer isn't buried under the
      // full keymap on launch — the whole list is one `?` away. The `?` cheat
      // sheet stays the two-column reference (rebindable cull keys left,
      // view/select + fixed navigation right).
      content: SizedBox(
        width: firstRun ? 420 : 680,
        child: SingleChildScrollView(
          child: firstRun
              ? _firstRunEssentials(shortcuts)
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Left: rebindable cull keys (short — a narrow key column).
                    Expanded(
                      child: _shortcutColumn(
                        shortcuts,
                        groups: kShortcutActionGroups,
                        keyWidth: 108,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xl),
                    // Right: fixed navigation/app keys (long modifier combos).
                    Expanded(
                      child: _shortcutColumn(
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
                child: const Text('Got it'),
              ),
            ]
          : [
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  showShortcutEditor(context);
                },
                child: const Text('Customize…'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Close'),
              ),
            ],
    );
  }

  // The trimmed first-run welcome: just enough keys to start culling, using
  // the live bindings. Everything else (and rebinding) is behind `?`.
  Widget _firstRunEssentials(CullShortcuts shortcuts) {
    String k(CullAction a) => keyDisplayLabel(shortcuts.keyFor(a));
    final rows = <({String keys, String does})>[
      (keys: '← ↑ → ↓', does: 'Move between photos'),
      (
        keys: '${k(CullAction.rate1)} – ${k(CullAction.rate5)}',
        does: 'Rate 1–5 stars',
      ),
      (
        keys: '${k(CullAction.pick)}   ${k(CullAction.reject)}',
        does: 'Pick / reject',
      ),
      (
        keys: '${k(CullAction.colorRed)} – ${k(CullAction.colorBlue)}',
        does: 'Colour labels',
      ),
      (keys: k(CullAction.select), does: 'Add to selection'),
      (keys: k(CullAction.loupe), does: 'Open the loupe'),
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Culling here is keyboard-first. The essentials to get going:',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
        ),
        const SizedBox(height: AppSpacing.md),
        for (final r in rows) _Row(keys: r.keys, does: r.does, keyWidth: 108),
        const SizedBox(height: AppSpacing.lg),
        const Text(
          'Press ? any time for the full list — and rebind anything under '
          'Settings.',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
      ],
    );
  }

  // One column of the cheat sheet: each [groups] section (header + its
  // rebindable rows), optionally followed by the fixed navigation/app section.
  // [keyWidth] sizes the key-cap column so keys and descriptions align.
  Widget _shortcutColumn(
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
              keys: keyDisplayLabel(shortcuts.keyFor(a)),
              does: a.label,
              keyWidth: keyWidth,
            ),
        ],
        if (includeFixed) ...[
          const _Header('Navigation & app'),
          for (final s in kFixedShortcuts)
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
          style: const TextStyle(
            color: AppColors.accent,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        const Divider(height: 1, color: AppColors.border),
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
            style: const TextStyle(
              color: AppColors.textSecondary,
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
      color: AppColors.surfaceElevated,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      border: Border.all(color: AppColors.border),
    ),
    child: Text(
      label,
      style: const TextStyle(
        color: AppColors.textPrimary,
        fontSize: 12,
        fontWeight: FontWeight.w600,
        height: 1.1,
      ),
    ),
  );
}
