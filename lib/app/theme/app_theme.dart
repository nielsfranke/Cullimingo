import 'package:cullimingo/app/theme/tokens.dart';
import 'package:flutter/material.dart';

/// Dark desktop interface, also the default on first launch.
ThemeData buildDarkTheme() => _buildTheme(AppPalette.dark);

/// Light desktop interface.
ThemeData buildLightTheme() => _buildTheme(AppPalette.light);

ThemeData _buildTheme(AppPalette palette) {
  // Construct directly so derived roles (e.g. the time picker's containers)
  // inherit our colours instead of the Material factory defaults.
  final colorScheme = ColorScheme(
    brightness: palette.brightness,
    surface: palette.surface,
    surfaceContainerHighest: palette.surfaceElevated,
    onSurface: palette.textPrimary,
    onSurfaceVariant: palette.textSecondary,
    primary: palette.accentFill,
    onPrimary: AppColors.onAccent,
    secondary: palette.success,
    onSecondary: palette.bgBase,
    secondaryContainer: palette.border,
    onSecondaryContainer: palette.textPrimary,
    outline: palette.border,
    outlineVariant: palette.border,
    surfaceTint: Colors.transparent,
    error: palette.danger,
    onError: palette.bgBase,
  );

  final base = ThemeData(
    useMaterial3: true,
    extensions: [palette],
    colorScheme: colorScheme,
  );

  return base.copyWith(
    scaffoldBackgroundColor: palette.bgBase,
    // Dropdown popups / menus use canvasColor — elevated so they stand out
    // against the surface-coloured panels behind them.
    canvasColor: palette.surfaceElevated,
    dividerColor: palette.border,
    textTheme: base.textTheme.apply(
      bodyColor: palette.textPrimary,
      displayColor: palette.textPrimary,
    ),
    // Visible track on the dark background (otherwise only the thumb + active
    // portion showed).
    sliderTheme: SliderThemeData(
      activeTrackColor: palette.accent,
      inactiveTrackColor: palette.border,
      thumbColor: palette.accent,
      trackHeight: 4,
      overlayColor: palette.accent.withValues(alpha: 0.15),
    ),
    // Dropdown + popup menus: elevated surface, no M3 tint wash, hairline edge.
    menuTheme: MenuThemeData(
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(palette.surfaceElevated),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
    ),
    dropdownMenuTheme: DropdownMenuThemeData(
      menuStyle: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(palette.surfaceElevated),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: palette.surfaceElevated,
      surfaceTintColor: Colors.transparent,
    ),
    // Boxed inputs so fields read as fields, not flat text.
    inputDecorationTheme: InputDecorationTheme(
      hintStyle: TextStyle(color: palette.textSecondary, fontSize: 13),
      filled: true,
      fillColor: palette.surfaceElevated,
      isDense: true,
      enabledBorder: OutlineInputBorder(
        borderSide: BorderSide(color: palette.border),
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: BorderSide(color: palette.accent),
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
    ),
    // Dialogs: flat surface (no M3 tint wash), rounded, so every dialog —
    // Settings, Find similar, Export, About … — reads the same.
    dialogTheme: DialogThemeData(
      backgroundColor: palette.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      titleTextStyle: TextStyle(
        color: palette.textPrimary,
        fontSize: 18,
        fontWeight: FontWeight.w600,
      ),
      contentTextStyle: TextStyle(
        color: palette.textPrimary,
        fontSize: 14,
      ),
    ),
    // Tooltips: elevated chip with a hairline, matching the menus.
    tooltipTheme: TooltipThemeData(
      waitDuration: const Duration(milliseconds: 500),
      decoration: BoxDecoration(
        color: palette.surfaceElevated,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: palette.border),
      ),
      textStyle: TextStyle(color: palette.textPrimary, fontSize: 12),
    ),
    // Checkboxes (dialog_kit DialogCheckbox): accent when ticked.
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? palette.accent
            : Colors.transparent,
      ),
      checkColor: const WidgetStatePropertyAll(AppColors.onAccent),
      side: BorderSide(color: palette.textSecondary),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
    ),
    // Segmented buttons (ContactSheet Send/Pull): accent selection.
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? palette.accentFill
              : palette.surfaceElevated,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.onAccent
              : palette.textSecondary,
        ),
        side: WidgetStatePropertyAll(
          BorderSide(color: palette.border),
        ),
      ),
    ),
    // Consistent button corners (match chips/inputs at AppRadius.sm).
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: palette.accentText,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: palette.accentText,
        side: BorderSide(color: palette.border),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
      ),
    ),
  );
}
