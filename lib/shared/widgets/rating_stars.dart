import 'package:cullimingo/app/theme/tokens.dart';
import 'package:flutter/material.dart';

/// Compact rating overlay: shows [rating] gold stars (nothing when 0), as in
/// the Aftershoot cell (`BUILD_PLAN.md` §7).
class RatingStars extends StatelessWidget {
  /// Creates a rating overlay.
  const RatingStars({
    required this.rating,
    this.size = 12,
    this.overlay = false,
    super.key,
  });

  /// Star rating 0–5.
  final int rating;

  /// Icon size in logical pixels.
  final double size;

  /// Use a dark backing when drawn directly on a photo.
  final bool overlay;

  @override
  Widget build(BuildContext context) {
    if (rating <= 0) return const SizedBox.shrink();
    final color = overlay ? AppColors.ratingGold : context.palette.rating;
    final stars = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < rating.clamp(0, 5); i++)
          Icon(Icons.star_rounded, size: size, color: color),
      ],
    );
    if (!overlay) return stars;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.photoScrim,
        borderRadius: BorderRadius.circular(3),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
        child: stars,
      ),
    );
  }
}
