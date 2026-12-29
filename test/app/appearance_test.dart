import 'dart:math';

import 'package:cullimingo/app/app.dart';
import 'package:cullimingo/app/theme/app_theme.dart';
import 'package:cullimingo/app/theme/tokens.dart';
import 'package:cullimingo/app/window_theme.dart';
import 'package:cullimingo/core/settings/photo_background.dart';
import 'package:cullimingo/features/cull/presentation/cull_page.dart';
import 'package:cullimingo/features/cull/presentation/cull_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

double _contrast(Color a, Color b) {
  final x = a.computeLuminance();
  final y = b.computeLuminance();
  return (max(x, y) + 0.05) / (min(x, y) + 0.05);
}

void main() {
  test('all photo surrounds are neutral and keep overlays legible', () {
    expect(PhotoBackground.standard.grid, AppPalette.dark.bgBase);
    expect(PhotoBackground.standard.cell, AppPalette.dark.surface);
    expect(PhotoBackground.standard.canvas, Colors.black);
    expect(PhotoBackground.values.skip(1).map((s) => s.canvas.toARGB32()), [
      0xFF000000,
      0xFF404040,
      0xFF808080,
      0xFFBFBFBF,
      0xFFFFFFFF,
    ]);
    expect(PhotoBackground.white.next, PhotoBackground.standard);
    for (final shade in PhotoBackground.values) {
      for (final bg in {shade.cell, shade.canvas, shade.grid}) {
        expect(_contrast(shade.foreground, bg), greaterThanOrEqualTo(4.5));
        for (final ring in [AppColors.selection, AppColors.photoFocus]) {
          expect(_contrast(ring, Colors.black), greaterThanOrEqualTo(3));
          expect(
            max(_contrast(ring, bg), _contrast(Colors.black, bg)),
            greaterThanOrEqualTo(3),
          );
        }
      }
    }
    final brightest = Color.alphaBlend(AppColors.photoScrim, Colors.white);
    for (final fg in [
      Colors.white,
      AppColors.ratingGold,
      AppColors.labelYellow,
    ]) {
      expect(_contrast(fg, brightest), greaterThanOrEqualTo(4.5));
    }
  });

  for (final palette in [AppPalette.dark, AppPalette.light]) {
    test('Material controls use the ${palette.brightness} palette', () {
      final theme = palette.brightness == Brightness.dark
          ? buildDarkTheme()
          : buildLightTheme();
      final scheme = theme.colorScheme;
      expect(scheme.outlineVariant, palette.border);
      expect(scheme.secondaryContainer, palette.border);
      expect(scheme.primaryContainer, palette.accentFill);
      expect(scheme.tertiaryContainer, palette.success);
      expect(scheme.surfaceContainerHigh, palette.surface);
      expect(scheme.surfaceContainerHighest, palette.surfaceElevated);
      for (final pair in [
        (scheme.primaryContainer, scheme.onPrimaryContainer),
        (scheme.secondaryContainer, scheme.onSecondaryContainer),
        (scheme.tertiaryContainer, scheme.onTertiaryContainer),
        (scheme.error, scheme.onError),
      ]) {
        expect(_contrast(pair.$1, pair.$2), greaterThanOrEqualTo(4.5));
      }
    });

    test('text and status colours are legible in ${palette.brightness}', () {
      for (final surface in [
        palette.surface,
        palette.surfaceElevated,
        palette.bgBase,
      ]) {
        for (final color in [
          palette.textPrimary,
          palette.textSecondary,
          palette.warning,
          palette.success,
          palette.danger,
          palette.accentText,
        ]) {
          expect(
            _contrast(color, surface),
            greaterThanOrEqualTo(4.5),
            reason: '$color on $surface',
          );
        }
        expect(_contrast(palette.rating, surface), greaterThanOrEqualTo(3));
      }
      expect(
        _contrast(AppColors.onAccent, palette.accentFill),
        greaterThanOrEqualTo(4.5),
      );
    });
  }

  for (final mode in ThemeMode.values) {
    testWidgets(
      '$mode agrees with the initial window and follows its setting',
      (tester) async {
        final dispatcher = tester.binding.platformDispatcher;
        addTearDown(dispatcher.clearPlatformBrightnessTestValue);
        dispatcher.platformBrightnessTestValue = Brightness.light;
        final messenger = tester.binding.defaultBinaryMessenger;
        const window = MethodChannel('window_manager');
        const frame = MethodChannel('cullimingo/appearance');
        messenger.setMockMethodCallHandler(frame, (_) async => null);
        addTearDown(() => messenger.setMockMethodCallHandler(frame, null));
        Color? windowBackground;
        messenger.setMockMethodCallHandler(window, (call) async {
          if (call.method == 'setBackgroundColor') {
            final args = call.arguments as Map<Object?, Object?>;
            windowBackground = Color.fromARGB(
              args['backgroundColorA']! as int,
              args['backgroundColorR']! as int,
              args['backgroundColorG']! as int,
              args['backgroundColorB']! as int,
            );
          }
          return null;
        });
        addTearDown(() => messenger.setMockMethodCallHandler(window, null));
        await syncWindowTheme(mode);
        expect(windowBackground, windowPalette(mode).bgBase);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              themeModeSeedProvider.overrideWithValue(mode),
              photoBackgroundSeedProvider.overrideWithValue(
                PhotoBackground.white,
              ),
            ],
            child: const CullimingoApp(),
          ),
        );
        final context = tester.element(find.byType(CullPage));
        expect(context.palette, windowPalette(mode));
        expect(
          context.palette.brightness,
          mode == ThemeMode.dark ? Brightness.dark : Brightness.light,
        );
        dispatcher.platformBrightnessTestValue = Brightness.dark;
        await tester.pump();
        expect(context.palette, windowPalette(mode));
        expect(windowBackground, context.palette.bgBase);
        expect(
          context.palette.brightness,
          mode == ThemeMode.light ? Brightness.light : Brightness.dark,
        );
        expect(
          ProviderScope.containerOf(
            context,
          ).read(photoBackgroundSettingProvider),
          PhotoBackground.white,
        );
      },
    );
  }
}
