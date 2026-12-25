import 'package:cullimingo/core/format/shortcut_labels.dart';
import 'package:cullimingo/l10n/l10n.dart';
import 'package:cullimingo/l10n/l10n_helpers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('macOS uses the Mac glyphs', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    expect(modShortcut('R'), '⌘R');
    expect(modShortcut('Z', shift: true), '⌘⇧Z');
    expect(modShortcut('Backspace'), '⌘⌫');
    expect(modKeyName, '⌘');
  });

  test('Linux spells the modifiers out (#15)', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    expect(modShortcut('R'), 'Ctrl+R');
    expect(modShortcut('Z', shift: true), 'Ctrl+Shift+Z');
    expect(modShortcut('Backspace'), 'Ctrl+Backspace');
    expect(modKeyName, 'Ctrl');
  });

  test('key names and sizes follow the interface language', () {
    final en = lookupAppLocalizations(const Locale('en'));
    final de = lookupAppLocalizations(const Locale('de'));
    final fr = lookupAppLocalizations(const Locale('fr'));

    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    expect(localizedShortcut(en, 'Backspace'), 'Ctrl+Backspace');
    expect(localizedShortcut(de, 'Z', shift: true), 'Strg+Umschalt+Z');
    expect(localizedShortcut(de, 'Backspace'), 'Strg+Rücktaste');
    expect(localizedShortcut(fr, 'Enter', shift: true), 'Ctrl+Maj+Entrée');
    expect(localizedModKeyName(de), 'Strg');

    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    expect(localizedShortcut(de, 'Backspace'), '⌘⌫');
    expect(localizedModKeyName(de), '⌘');

    expect(localizedBytes(en, 3565158), '3.4 MB');
    expect(localizedBytes(de, 3565158), '3,4 MB');
    expect(localizedBytes(fr, 3565158), '3,4 Mo');
  });

  test('French does not call zero visible photos "the only one"', () {
    final fr = lookupAppLocalizations(const Locale('fr'));
    expect(fr.csNothingSelectedWarning(0), contains('aucune photo visible'));
    expect(fr.csNothingSelectedWarning(1), contains('la seule photo'));
    expect(fr.csNothingSelectedWarning(2), contains('les 2 photos'));
  });
}
