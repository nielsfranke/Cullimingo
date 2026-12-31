import 'package:cullimingo/core/naming/rename_template.dart';
import 'package:cullimingo/features/naming/domain/name_element.dart';
import 'package:cullimingo/features/naming/domain/name_preset.dart';
import 'package:cullimingo/l10n/app_localizations.dart';
import 'package:cullimingo/l10n/l10n_helpers.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('NamePreset', () {
    test('combinedPattern joins folder and file with a slash', () {
      const preset = NamePreset(
        name: 'x',
        folderPattern: '{YYYY}/{MM}',
        filePattern: '{origname}',
      );
      expect(preset.combinedPattern, '{YYYY}/{MM}/{origname}');
    });

    test('combinedPattern is just the file when there is no folder', () {
      const preset = NamePreset(
        name: 'x',
        folderPattern: '',
        filePattern: '{origname}',
      );
      expect(preset.combinedPattern, '{origname}');
    });

    test('toTemplate carries the counter start into the engine', () {
      const preset = NamePreset(
        name: 'x',
        folderPattern: '',
        filePattern: '{seq:3}',
        counterStart: 10,
      );
      final path = preset.toTemplate().pathFor(
        RenameInput(
          capturedAt: DateTime(2026, 7, 2),
          originalName: 'a.jpg',
          sequence: 1,
        ),
      );
      expect(path, '010.jpg');
    });

    test('JSON round-trips', () {
      const preset = NamePreset(
        name: 'My scheme',
        folderPattern: '{YYYY}',
        filePattern: '{shoot}_{seq:4}',
        counterStart: 5,
      );
      final back = NamePreset.fromJson(preset.toJson());
      expect(back.name, preset.name);
      expect(back.folderPattern, preset.folderPattern);
      expect(back.filePattern, preset.filePattern);
      expect(back.counterStart, preset.counterStart);
      expect(back.builtIn, isFalse);
    });

    test('every built-in pattern is valid (no unknown tokens)', () {
      for (final preset in NamePreset.builtIns) {
        expect(
          preset.toTemplate().unknownTokens(),
          isEmpty,
          reason: preset.name,
        );
      }
    });
  });

  group('engineToDisplay / displayToEngine', () {
    test('rewrites engine tokens to friendly labels and back', () {
      const engine = '{shoot}_{seq:4}/{date:iso}';
      final display = engineToDisplay(engine, tokenDisplayLabels);
      expect(display, '{Job name}_{Counter 4}/{Date (2026-07-02)}');
      expect(displayToEngine(display, tokenDisplayLabels), engine);
    });

    test('free-typed literal text and unknown tokens pass through', () {
      expect(
        displayToEngine('my {Job name}-final', tokenDisplayLabels),
        'my {shoot}-final',
      );
      expect(
        engineToDisplay('my {shoot}-final', tokenDisplayLabels),
        'my {Job name}-final',
      );
      // An unknown token is left untouched (not a crash, not a rewrite).
      expect(displayToEngine('{Mystery}', tokenDisplayLabels), '{Mystery}');
    });

    test('every built-in pattern round-trips through the display layer', () {
      for (final p in NamePreset.builtIns) {
        expect(
          displayToEngine(
            engineToDisplay(p.filePattern, tokenDisplayLabels),
            tokenDisplayLabels,
          ),
          p.filePattern,
        );
        expect(
          displayToEngine(
            engineToDisplay(p.folderPattern, tokenDisplayLabels),
            tokenDisplayLabels,
          ),
          p.folderPattern,
        );
      }
    });
  });

  group('element names in every language', () {
    for (final locale in AppLocalizations.supportedLocales) {
      final labels = localizedTokenLabels(lookupAppLocalizations(locale));

      test('$locale: every element keeps its token', () {
        expect(labels.keys, tokenDisplayLabels.keys);
        for (final MapEntry(key: token, value: label) in labels.entries) {
          expect(label, isNot(matches(RegExp('[{}/]'))), reason: token);
          final display = engineToDisplay('a_{$token}', labels);
          expect(display, 'a_{$label}');
          expect(displayToEngine(display, labels), 'a_{$token}');
        }
      });

      test('$locale: English and engine names still work', () {
        for (final MapEntry(key: token, value: label)
            in tokenDisplayLabels.entries) {
          expect(displayToEngine('{$label}', labels), '{$token}');
          expect(displayToEngine('{$token}', labels), '{$token}');
        }
      });

      test('$locale: palette and fields use the same name', () {
        for (final group in paletteGroups) {
          for (final el in group.elements) {
            if (el.option != NameOption.none) continue;
            expect(
              localizedNameElement(lookupAppLocalizations(locale), el),
              labels[el.token],
            );
          }
        }
      });
    }

    test('English is the built-in list', () {
      expect(
        localizedTokenLabels(lookupAppLocalizations(const Locale('en'))),
        tokenDisplayLabels,
      );
    });
  });

  group('name element catalog', () {
    test('every palette date format is a key the engine knows', () {
      for (final f in dateFormats) {
        final path = RenameTemplate('{date:${f.key}}').pathFor(
          RenameInput(
            capturedAt: DateTime(2026, 7, 2, 14, 30, 5),
            originalName: 'a.jpg',
            sequence: 1,
          ),
        );
        expect(path.contains('{'), isFalse, reason: f.key);
      }
    });
  });
}
