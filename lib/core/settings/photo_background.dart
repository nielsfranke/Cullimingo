import 'dart:ui';

/// Neutral surrounds for judging photos, independent of the interface theme.
/// Only [standard] uses different shades for gutters, thumbnails and loupe.
enum PhotoBackground {
  /// The original Cullimingo viewing surfaces.
  standard(Color(0xFF000000), Color(0xFFA0A0A8)),

  /// Black.
  black(Color(0xFF000000), Color(0xFFA0A0A8)),

  /// 25% grey.
  darkGrey(Color(0xFF404040), Color(0xFFDADADA)),

  /// 50% grey in sRGB.
  middleGrey(Color(0xFF808080), Color(0xFF000000)),

  /// 75% grey.
  lightGrey(Color(0xFFBFBFBF), Color(0xFF303030)),

  /// White.
  white(Color(0xFFFFFFFF), Color(0xFF525252));

  const PhotoBackground(this.canvas, this.foreground);

  /// Loupe and comparison background.
  final Color canvas;

  /// Icons and error text drawn directly on the surround.
  final Color foreground;

  /// Space between grid cells.
  Color get grid => this == standard ? const Color(0xFF0E0E10) : canvas;

  /// Letterboxing inside a thumbnail.
  Color get cell => this == standard ? const Color(0xFF1A1A1D) : canvas;

  /// Hairline between adjacent cells, even on a neutral surround.
  Color get border => switch (this) {
    standard || black => const Color(0xFF2E2E34),
    darkGrey || middleGrey => const Color(0xFF565656),
    lightGrey || white => const Color(0xFF989898),
  };

  /// Cycle through the five shades and back to the original appearance.
  PhotoBackground get next => values[(index + 1) % values.length];
}
