import 'package:cullimingo/app/theme/tokens.dart';
import 'package:cullimingo/core/db/database.dart';
import 'package:cullimingo/features/metadata/domain/keyword_text.dart';
import 'package:cullimingo/l10n/l10n.dart';
import 'package:cullimingo/l10n/l10n_helpers.dart';
import 'package:cullimingo/shared/models/cull_marks.dart';
import 'package:flutter/material.dart';

/// Clickable rating stars · pick/reject · colour swatches · keywords for one
/// [photo]. Each control toggles (clicking the active value clears it), like
/// the keyboard shortcuts. Shared by the loupe and the compare view.
class CullToolbar extends StatelessWidget {
  /// Creates a cull toolbar for [photo].
  const CullToolbar({
    required this.photo,
    required this.onRating,
    required this.onFlag,
    required this.onColor,
    required this.onKeywords,
    this.onRotateLeft,
    this.onRotateRight,
    this.onEditMetadata,
    super.key,
  });

  /// The photo whose marks are shown/edited.
  final Photo photo;

  /// Called with the new rating (0 clears).
  final ValueChanged<int> onRating;

  /// Called with the new pick/reject flag.
  final ValueChanged<PickFlag> onFlag;

  /// Called with the new colour label.
  final ValueChanged<ColorLabel> onColor;

  /// Opens the keyword editor.
  final VoidCallback onKeywords;

  /// Rotates the photo 90° counter-clockwise. Null hides the rotate buttons.
  final VoidCallback? onRotateLeft;

  /// Rotates the photo 90° clockwise. Null hides the rotate buttons.
  final VoidCallback? onRotateRight;

  /// Opens the structured metadata editor. Null hides the metadata button.
  final VoidCallback? onEditMetadata;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        MarkControls(
          rating: photo.rating,
          flag: photo.flag,
          color: photo.colorLabel,
          onRating: onRating,
          onFlag: onFlag,
          onColor: onColor,
          shortcuts: true,
        ),
        const SizedBox(width: AppSpacing.md),
        _IconButton(
          icon: photo.keywords.isEmpty
              ? Icons.label_outline_rounded
              : Icons.label_rounded,
          color: photo.keywords.isEmpty
              ? context.palette.textSecondary
              : context.palette.accent,
          tooltip: photo.keywords.isEmpty
              ? l10n.cullToolbarKeywordsTooltip
              : l10n.cullToolbarKeywordsListTooltip(
                  photo.keywords.map(displayKeyword).join(', '),
                ),
          onTap: onKeywords,
        ),
        if (onEditMetadata != null)
          _IconButton(
            icon: Icons.edit_note_rounded,
            color: context.palette.textSecondary,
            tooltip: l10n.moreEditMetadata,
            onTap: onEditMetadata!,
          ),
        if (onRotateLeft != null || onRotateRight != null) ...[
          const SizedBox(width: AppSpacing.md),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (onRotateLeft != null)
                _IconButton(
                  icon: Icons.rotate_left_rounded,
                  color: context.palette.textSecondary,
                  tooltip: l10n.cullToolbarRotateLeft,
                  onTap: onRotateLeft!,
                ),
              if (onRotateRight != null)
                _IconButton(
                  icon: Icons.rotate_right_rounded,
                  color: context.palette.textSecondary,
                  tooltip: l10n.cullToolbarRotateRight,
                  onTap: onRotateRight!,
                ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Shared marks for photos and darktable duplicates. Only the main photo
/// toolbar advertises the grid shortcuts.
class MarkControls extends StatelessWidget {
  /// Creates toggle buttons for a single set of marks.
  const MarkControls({
    required this.rating,
    required this.flag,
    required this.color,
    required this.onRating,
    required this.onFlag,
    required this.onColor,
    this.shortcuts = false,
    super.key,
  });

  /// Current star count.
  final int rating;

  /// Current pick/reject state.
  final PickFlag flag;

  /// Current label.
  final ColorLabel color;

  /// Called with the new star count.
  final ValueChanged<int> onRating;

  /// Called with the new flag.
  final ValueChanged<PickFlag> onFlag;

  /// Called with the new label.
  final ValueChanged<ColorLabel> onColor;

  /// Whether the photo shortcuts apply here.
  final bool shortcuts;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 1; i <= 5; i++)
              _IconButton(
                icon: i <= rating
                    ? Icons.star_rounded
                    : Icons.star_outline_rounded,
                color: i <= rating
                    ? context.palette.rating
                    : context.palette.textSecondary,
                tooltip: l10n.cullToolbarRateN(i),
                onTap: () => onRating(rating == i ? 0 : i),
              ),
          ],
        ),
        const SizedBox(width: AppSpacing.md),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _IconButton(
              icon: Icons.check_rounded,
              color: flag == PickFlag.pick
                  ? context.palette.success
                  : context.palette.textSecondary,
              tooltip: shortcuts
                  ? l10n.cullToolbarPickShortcut
                  : l10n.cullToolbarPick,
              onTap: () => onFlag(
                flag == PickFlag.pick ? PickFlag.none : PickFlag.pick,
              ),
            ),
            _IconButton(
              icon: Icons.close_rounded,
              color: flag == PickFlag.reject
                  ? context.palette.danger
                  : context.palette.textSecondary,
              tooltip: shortcuts
                  ? l10n.cullToolbarRejectShortcut
                  : l10n.cullToolbarReject,
              onTap: () => onFlag(
                flag == PickFlag.reject ? PickFlag.none : PickFlag.reject,
              ),
            ),
          ],
        ),
        const SizedBox(width: AppSpacing.md),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final label in ColorLabel.values)
              if (label != ColorLabel.none)
                _ColorSwatch(
                  label: label,
                  shortcuts: shortcuts,
                  selected: color == label,
                  onTap: () => onColor(
                    color == label ? ColorLabel.none : label,
                  ),
                ),
          ],
        ),
      ],
    );
  }
}

/// A compact icon button for the cull toolbar.
class _IconButton extends StatelessWidget {
  const _IconButton({
    required this.icon,
    required this.color,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onTap,
      tooltip: tooltip,
      iconSize: 22,
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
      padding: EdgeInsets.zero,
      icon: Icon(icon, color: color),
    );
  }
}

/// A tappable colour-label swatch; ringed white when it is the active label.
class _ColorSwatch extends StatelessWidget {
  const _ColorSwatch({
    required this.label,
    required this.shortcuts,
    required this.selected,
    required this.onTap,
  });

  final ColorLabel label;
  final bool shortcuts;
  final bool selected;
  final VoidCallback onTap;

  // The number key that applies each colour (matches the grid keymap, §7).
  // Purple has no number key (it's the odd colour out across cullers), so its
  // swatch shows no shortcut hint.
  static const Map<ColorLabel, String> _keys = {
    ColorLabel.red: '6',
    ColorLabel.yellow: '7',
    ColorLabel.green: '8',
    ColorLabel.blue: '9',
  };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final key = shortcuts ? _keys[label] : null;
    final name = label.localizedName(l10n).toLowerCase();
    return IconButton(
      onPressed: onTap,
      tooltip: key == null ? name : l10n.cullToolbarColorWithKey(name, key),
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints(minWidth: 30, minHeight: 32),
      padding: EdgeInsets.zero,
      icon: Container(
        width: 16,
        height: 16,
        decoration: BoxDecoration(
          color: label.color,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected
                ? context.palette.textPrimary
                : Colors.black.withValues(alpha: 0.4),
            width: selected ? 2 : 1,
          ),
        ),
      ),
    );
  }
}
