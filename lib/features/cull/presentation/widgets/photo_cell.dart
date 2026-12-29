import 'dart:typed_data';

import 'package:cullimingo/app/theme/tokens.dart';
import 'package:cullimingo/core/db/database.dart';
import 'package:cullimingo/core/files/supported_files.dart';
import 'package:cullimingo/core/settings/photo_background.dart';
import 'package:cullimingo/features/cull/domain/thumbnail_decode.dart';
import 'package:cullimingo/l10n/l10n.dart';
import 'package:cullimingo/shared/models/cull_marks.dart';
import 'package:cullimingo/shared/widgets/color_dot.dart';
import 'package:cullimingo/shared/widgets/file_path.dart';
import 'package:cullimingo/shared/widgets/flag_badge.dart';
import 'package:cullimingo/shared/widgets/rating_stars.dart';
import 'package:flutter/material.dart';

/// A single grid cell: image with rating/flag/colour overlays, filename, and a
/// focus/selection border — the Aftershoot cell anatomy in `BUILD_PLAN.md` §7.
///
/// Data-driven (no Riverpod) so it stays cheap to widget-test; the only local
/// state is mouse-hover, which reveals the quick-action bar (rotate / edit
/// metadata). The action callbacks are optional — omit them and no bar shows.
class PhotoCell extends StatefulWidget {
  /// Creates a grid cell for [photo].
  const PhotoCell({
    required this.photo,
    required this.thumbnail,
    required this.cellWidth,
    this.background = PhotoBackground.standard,
    this.focused = false,
    this.selected = false,
    this.burstSize = 1,
    this.groupColor,
    this.paired = false,
    this.bracketSize = 0,
    this.status,
    this.onRotateLeft,
    this.onRotateRight,
    this.onEditMetadata,
    super.key,
  });

  /// The photo row backing this cell.
  final Photo photo;

  /// Optional file status beside the caption.
  final Widget? status;

  /// Decoded preview bytes, or `null` for a placeholder.
  final Uint8List? thumbnail;

  /// The nominal (zoom-slider) cell width in logical pixels. Drives the decode
  /// resolution — deliberately *not* the live layout width, so a window resize
  /// never changes `cacheWidth` and thus never re-decodes or flickers (the
  /// Photo-Mechanic-style fixed decode; §7).
  final double cellWidth;

  /// Size of this photo's capture-time burst (§8); >1 shows a stack badge.
  final int burstSize;

  /// Colour identifying this photo's burst/similar group (§8) — tints the stack
  /// badge so neighbouring groups differ. Null = no group tint (badge stays
  /// neutral); set only while the Bursts/Similar filter is active.
  final Color? groupColor;

  /// Whether this photo is one side of a RAW+JPEG pair (§8) — shows a small
  /// "RAW+JPG" badge so the pairing is visible in the grid.
  final bool paired;

  /// Exposure count of this photo's bracket when it is the reference (normal)
  /// frame (§8); >1 shows a layered-stack badge. 0 on every other frame.
  final int bracketSize;

  /// Surround inside the image area, separate from the caption.
  final PhotoBackground background;

  /// Whether this cell has keyboard focus (accent border).
  final bool focused;

  /// Whether this cell is part of the current selection (green border).
  final bool selected;

  /// Rotates this photo 90° counter-clockwise (hover action). Null hides it.
  final VoidCallback? onRotateLeft;

  /// Rotates this photo 90° clockwise (hover action). Null hides it.
  final VoidCallback? onRotateRight;

  /// Opens the metadata editor for this photo (hover action). Null hides it.
  final VoidCallback? onEditMetadata;

  @override
  State<PhotoCell> createState() => _PhotoCellState();
}

class _PhotoCellState extends State<PhotoCell> {
  bool _hovering = false;

  bool get _hasActions =>
      widget.onRotateLeft != null ||
      widget.onRotateRight != null ||
      widget.onEditMetadata != null;

  @override
  Widget build(BuildContext context) {
    final marked = widget.selected || widget.focused;
    final ringColor = widget.selected
        ? AppColors.selection
        : widget.focused
        ? AppColors.photoFocus
        : widget.background.cell;
    final radius = BorderRadius.circular(AppRadius.cell);

    return MouseRegion(
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      child: Container(
        decoration: BoxDecoration(
          color: context.palette.surface,
          borderRadius: radius,
          // Reserve the same space so the image never resizes on focus.
          border: Border.all(color: ringColor, width: 3),
        ),
        // A black keyline separates both bright rings from mid and light grey.
        foregroundDecoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(
            color: marked ? Colors.black : widget.background.border,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ColoredBox(
                color: widget.background.cell,
                child: _imageWithOverlays(context),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: FileNameLabel(
                      widget.photo.path,
                      style: TextStyle(
                        fontSize: 11,
                        color: context.palette.textSecondary,
                      ),
                    ),
                  ),
                  if (widget.selected && widget.focused)
                    Icon(
                      Icons.center_focus_strong_rounded,
                      color: context.palette.accentText,
                      size: 14,
                    )
                  else
                    // Match the focus icon's height without taking any width.
                    const SizedBox(height: 14),
                  if (widget.status != null) widget.status!,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _imageWithOverlays(BuildContext context) {
    final photo = widget.photo;
    final video = isVideoPath(photo.path);
    final caption = photo.iptc.caption.trim().isNotEmpty;
    final dpr = MediaQuery.of(context).devicePixelRatio;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (widget.thumbnail != null)
          // The preview is already upright per the file's EXIF orientation;
          // RotatedBox applies only the user's extra quarter-turns (§ rotate).
          // contain (not cover) so the real aspect ratio shows — portrait reads
          // as portrait, landscape as landscape, like Photo Mechanic (§7).
          // Decode at the (bucketed) nominal zoom width via the native codec —
          // not the live cell width — so a window resize keeps the exact same
          // `cacheWidth`. That means zero re-decodes (and zero flicker) while
          // dragging the window; only changing the zoom slider re-decodes, and
          // gaplessPlayback covers that swap. Capped at the 1024px cached
          // source so the largest zoom doesn't upscale.
          RotatedBox(
            quarterTurns: photo.userRotation,
            child: Image.memory(
              widget.thumbnail!,
              fit: BoxFit.contain,
              gaplessPlayback: true,
              cacheWidth: thumbnailDecodeWidth(
                displayWidth: widget.cellWidth,
                devicePixelRatio: dpr,
              ),
              // A corrupt/truncated file whose bytes reach the decoder shows a
              // friendly broken-image tile, not the raw "Exception: Invalid
              // image data" string (the decode error is still logged via
              // FlutterError.onError → appTalker).
              errorBuilder: (_, _, _) => _brokenPlaceholder(),
            ),
          )
        else if (!video)
          _placeholderIcon(
            photo.isRaw ? Icons.raw_on_rounded : Icons.image_outlined,
          ),
        if (video)
          const Center(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.photoScrim,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.play_circle_fill_rounded,
                size: 40,
                color: Colors.white,
              ),
            ),
          ),
        if (photo.flag != PickFlag.none)
          Positioned(
            top: AppSpacing.xs,
            left: AppSpacing.xs,
            child: FlagBadge(flag: photo.flag),
          ),
        // A sidecar conflict can occur on a burst or bracket reference.
        // Stack the badges so the warning stays visible alongside the counts.
        if (photo.xmpConflict || widget.burstSize > 1 || widget.bracketSize > 1)
          Positioned(
            top: AppSpacing.xs,
            right: AppSpacing.xs,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: AppSpacing.xs,
              children: [
                if (photo.xmpConflict)
                  Tooltip(
                    message: context.l10n.photoCellXmpConflictTooltip,
                    child: const _PhotoIcon(
                      Icons.sync_problem_rounded,
                      color: AppColors.labelYellow,
                      size: 18,
                    ),
                  ),
                if (widget.burstSize > 1)
                  _CountBadge(
                    Icons.burst_mode_rounded,
                    widget.burstSize,
                    groupColor: widget.groupColor,
                  ),
                if (widget.bracketSize > 1)
                  _CountBadge(Icons.layers_rounded, widget.bracketSize),
              ],
            ),
          ),
        // RAW+JPEG pair badge (§8): top-left, pushed below the flag badge when
        // one is shown so they don't overlap.
        if (widget.paired)
          Positioned(
            top: photo.flag != PickFlag.none ? 26 : AppSpacing.xs,
            left: AppSpacing.xs,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.photoScrim,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.burst_mode_outlined,
                    size: 12,
                    color: Colors.white,
                  ),
                  SizedBox(width: 3),
                  Text(
                    'RAW+JPG',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        // Shrink only the stars when all three badges share a narrow cell.
        if (photo.rating > 0 ||
            photo.hasCrop ||
            caption ||
            photo.colorLabel != ColorLabel.none)
          Positioned(
            bottom: AppSpacing.xs,
            left: AppSpacing.sm,
            right: AppSpacing.sm,
            child: Row(
              spacing: 3,
              children: [
                Expanded(
                  child: photo.rating > 0
                      ? FittedBox(
                          alignment: Alignment.centerLeft,
                          fit: BoxFit.scaleDown,
                          child: RatingStars(
                            rating: photo.rating,
                            overlay: true,
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
                if (photo.hasCrop)
                  Tooltip(
                    message: context.l10n.photoCellCroppedTooltip,
                    child: const _PhotoIcon(Icons.crop_rounded),
                  ),
                if (caption)
                  Tooltip(
                    message: photo.iptc.caption,
                    child: const _PhotoIcon(Icons.notes_rounded),
                  ),
                if (photo.colorLabel != ColorLabel.none)
                  ColorDot(label: photo.colorLabel),
              ],
            ),
          ),
        // Quick-action bar, revealed on hover: rotate / edit metadata. Floats
        // top-centre over the badges (which it briefly covers while hovering).
        if (_hovering && _hasActions)
          Positioned(
            top: AppSpacing.xs,
            left: 0,
            right: 0,
            child: Center(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.photoScrim,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.onRotateLeft != null)
                      _HoverAction(
                        icon: Icons.rotate_left_rounded,
                        tooltip: context.l10n.cullToolbarRotateLeft,
                        onTap: widget.onRotateLeft!,
                      ),
                    if (widget.onRotateRight != null)
                      _HoverAction(
                        icon: Icons.rotate_right_rounded,
                        tooltip: context.l10n.cullToolbarRotateRight,
                        onTap: widget.onRotateRight!,
                      ),
                    if (widget.onEditMetadata != null)
                      _HoverAction(
                        icon: Icons.edit_note_rounded,
                        tooltip: context.l10n.photoCellEditMetadataTooltip,
                        onTap: widget.onEditMetadata!,
                      ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _brokenPlaceholder() => _placeholderIcon(Icons.broken_image_outlined);

  Widget _placeholderIcon(IconData icon) => Center(
    child: Icon(icon, color: widget.background.foreground, size: 28),
  );
}

/// A small symbol on a fixed backing, including over white image pixels.
class _PhotoIcon extends StatelessWidget {
  const _PhotoIcon(this.icon, {this.color = Colors.white, this.size = 13});

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: AppColors.photoScrim,
      borderRadius: BorderRadius.all(Radius.circular(3)),
    ),
    child: Padding(
      padding: const EdgeInsets.all(1),
      child: Icon(icon, size: size, color: color),
    ),
  );
}

class _CountBadge extends StatelessWidget {
  const _CountBadge(this.icon, this.count, {this.groupColor});

  final IconData icon;
  final int count;
  final Color? groupColor;

  @override
  Widget build(BuildContext context) {
    final foreground = groupColor == null ? Colors.white : Colors.black;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: groupColor?.withValues(alpha: 0.9) ?? AppColors.photoScrim,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: foreground),
          const SizedBox(width: 3),
          Text(
            '$count',
            style: TextStyle(
              color: foreground,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// A compact icon button in the thumbnail's hover action bar.
class _HoverAction extends StatelessWidget {
  const _HoverAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => IconButton(
    onPressed: onTap,
    tooltip: tooltip,
    iconSize: 18,
    visualDensity: VisualDensity.compact,
    constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
    padding: EdgeInsets.zero,
    color: Colors.white,
    icon: Icon(icon),
  );
}

/// Distinct, dark-friendly hues cycled across burst/similar groups so adjacent
/// groups read as different (§8). Deliberately avoids green — that's the
/// selection colour ([AppColors.selection]) and must not be confused with it.
const List<Color> kBurstGroupColors = [
  Color(0xFF38BDF8), // sky
  Color(0xFFF59E0B), // amber
  Color(0xFFF472B6), // pink
  Color(0xFFA78BFA), // violet
  Color(0xFF22D3EE), // cyan
  Color(0xFFFB7185), // rose
  Color(0xFFFB923C), // orange
  Color(0xFFE879F9), // fuchsia
];

/// The colour for a group at [index] (cycling [kBurstGroupColors]), or null
/// when [index] is null (the photo stands alone).
Color? burstGroupColor(int? index) =>
    index == null ? null : kBurstGroupColors[index % kBurstGroupColors.length];
