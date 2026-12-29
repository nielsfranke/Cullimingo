import 'package:flutter/material.dart';

/// Interface colours. Photo surrounds and marks stay independent of this theme.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette._(this.brightness);

  /// Default, including widgets hosted outside the app in tests.
  static const dark = AppPalette._(Brightness.dark);

  /// Neutral light surrounds for interface controls.
  static const light = AppPalette._(Brightness.light);

  /// The brightness used for both Material and custom controls.
  final Brightness brightness;

  bool get _light => brightness == Brightness.light;

  /// Window background, also used before Flutter's first frame.
  Color get bgBase =>
      _light ? const Color(0xFFE6E6EA) : const Color(0xFF0E0E10);

  /// Panels and bars.
  Color get surface =>
      _light ? const Color(0xFFF4F4F6) : const Color(0xFF1A1A1D);

  /// Cards, menus and fields.
  Color get surfaceElevated => _light ? Colors.white : const Color(0xFF26262B);

  /// Hairline borders and dividers.
  Color get border =>
      _light ? const Color(0xFFCBCBD2) : const Color(0xFF2E2E34);

  /// Primary interface text.
  Color get textPrimary =>
      _light ? const Color(0xFF1A1A1D) : const Color(0xFFF5F5F7);

  /// Secondary interface text.
  Color get textSecondary =>
      _light ? const Color(0xFF54545E) : const Color(0xFFA0A0A8);

  /// Selected controls and keyboard focus.
  Color get accent =>
      _light ? const Color(0xFFB51F49) : const Color(0xFFDD4469);

  /// Filled buttons and selected chips with white text.
  Color get accentFill => _light ? accent : const Color(0xFFC82E56);

  /// Accent text on a panel or lightly tinted background.
  Color get accentText =>
      _light ? const Color(0xFF931135) : const Color(0xFFFF91AC);

  /// Successful operations and pick controls.
  Color get success => _light ? const Color(0xFF126632) : AppColors.labelGreen;

  /// Warnings on an interface surface.
  Color get warning => _light ? const Color(0xFF785000) : AppColors.labelYellow;

  /// Errors and reject controls.
  Color get danger =>
      _light ? const Color(0xFFAD1C2B) : const Color(0xFFFF7777);

  /// Stars on an interface surface.
  Color get rating => _light ? const Color(0xFF936000) : AppColors.ratingGold;

  @override
  AppPalette copyWith({Brightness? brightness}) =>
      (brightness ?? this.brightness) == Brightness.dark ? dark : light;

  // Swap whole palettes together to keep text and backgrounds in sync.
  @override
  AppPalette lerp(AppPalette? other, double t) =>
      other == null || t < 0.5 ? this : other;
}

/// Access the current interface palette without carrying colours in state.
extension PaletteContext on BuildContext {
  /// Uses dark defaults for widgets outside CullimingoApp.
  AppPalette get palette =>
      Theme.of(this).extension<AppPalette>() ?? AppPalette.dark;
}

/// Fixed colours used on photos or on a known backing.
abstract final class AppColors {
  /// Text and icons on filled accent surfaces.
  static const Color onAccent = Colors.white;

  /// Backing for controls drawn over arbitrary image pixels.
  static const photoScrim = Color(0xC0000000);

  /// Focused photo.
  static const photoFocus = Color(0xFFF06186);

  /// Selected-cell border (the green frames).
  static const Color selection = Color(0xFF22C55E);

  /// Rating star fill.
  static const Color ratingGold = Color(0xFFFACC15);

  /// Colour label: red.
  static const Color labelRed = Color(0xFFEF4444);

  /// Colour label: yellow.
  static const Color labelYellow = Color(0xFFEAB308);

  /// Colour label: green.
  static const Color labelGreen = Color(0xFF22C55E);

  /// Colour label: blue.
  static const Color labelBlue = Color(0xFF3B82F6);

  /// Colour label: purple.
  static const Color labelPurple = Color(0xFFA855F7);

  /// Drop-shadow / scrim colour for elevated overlays (popovers, dialogs).
  static const Color scrim = Color(0x66000000);
}

/// Spacing scale (4 / 8 / 12 / 16 / 24) from `BUILD_PLAN.md` §7.
abstract final class AppSpacing {
  /// 4px.
  static const double xs = 4;

  /// 8px.
  static const double sm = 8;

  /// 12px.
  static const double md = 12;

  /// 16px.
  static const double lg = 16;

  /// 24px.
  static const double xl = 24;
}

/// Corner radii. Cells use 8–10; subtle, crisp under Impeller.
abstract final class AppRadius {
  /// Small radius (8px) for chips and buttons.
  static const double sm = 8;

  /// Thumbnail cell radius (10px).
  static const double cell = 10;

  /// Medium radius (12px) for larger surfaces like dialogs.
  static const double md = 12;
}

/// Pop-up menus (toolbar dropdowns, the right-click thumbnail menu) open with
/// **no** open/close animation, so they appear the instant you click — speed is
/// the product. Pass this to every `PopupMenuButton.popUpAnimationStyle` and
/// `showMenu(popUpAnimationStyle: …)` so the behaviour is uniform and tunable
/// in one place (swap for `AnimationStyle(duration: …)` to soften it later).
const AnimationStyle kMenuAnimationStyle = AnimationStyle.noAnimation;
