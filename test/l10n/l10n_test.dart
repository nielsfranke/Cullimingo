import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cullimingo/app/app.dart';
import 'package:cullimingo/core/secrets/secret_store.dart';
import 'package:cullimingo/core/settings/app_language.dart';
import 'package:cullimingo/core/settings/app_settings.dart';
import 'package:cullimingo/features/cull/presentation/cull_providers.dart';
import 'package:cullimingo/features/settings/presentation/settings_dialog.dart';
import 'package:cullimingo/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
// Test-only transitive deps (via path_provider) for mocking the platform.
// ignore: depend_on_referenced_packages
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
// Test-only transitive dep (via path_provider) for the mock mixin.
// ignore: depend_on_referenced_packages
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class _FakePathProvider extends PathProviderPlatform
    with MockPlatformInterfaceMixin {
  _FakePathProvider(this.dir);
  final String dir;
  @override
  Future<String?> getApplicationSupportPath() async => dir;
}

Map<String, dynamic> _readArb(String filename) {
  final file = File(p.join('lib', 'l10n', filename));
  expect(file.existsSync(), isTrue, reason: 'Missing ARB file ${file.path}');
  return jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
}

/// Extracts all ICU placeholder variable names referenced by [message],
/// descending into nested plural/select/selectordinal branches.
Set<String> _extractIcuPlaceholders(String message) {
  final found = <String>{};
  void scan(String text) {
    var i = 0;
    while (i < text.length) {
      if (text[i] != '{') {
        i++;
        continue;
      }
      // Find the matching closing brace for this `{...}` expression.
      var depth = 1;
      var j = i + 1;
      while (j < text.length && depth > 0) {
        if (text[j] == '{') depth++;
        if (text[j] == '}') depth--;
        j++;
      }
      if (depth != 0) break;
      final inner = text.substring(i + 1, j - 1);
      final comma = inner.indexOf(',');
      if (comma == -1) {
        final name = inner.trim();
        if (name.isNotEmpty) found.add(name);
      } else {
        final name = inner.substring(0, comma).trim();
        if (name.isNotEmpty) found.add(name);
        // After `<name>, <type>, ...`, scan each branch `{...}` body.
        final secondComma = inner.indexOf(',', comma + 1);
        if (secondComma != -1) {
          final rest = inner.substring(secondComma + 1);
          var k = 0;
          while (k < rest.length) {
            if (rest[k] != '{') {
              k++;
              continue;
            }
            var branchDepth = 1;
            var m = k + 1;
            while (m < rest.length && branchDepth > 0) {
              if (rest[m] == '{') branchDepth++;
              if (rest[m] == '}') branchDepth--;
              m++;
            }
            if (branchDepth == 0) {
              scan(rest.substring(k + 1, m - 1));
            }
            k = m;
          }
        }
      }
      i = j;
    }
  }

  scan(message);
  return found;
}

Map<String, Set<String>> _declaredPlaceholders(Map<String, dynamic> arb) {
  final result = <String, Set<String>>{};
  for (final key in arb.keys) {
    if (key.startsWith('@')) continue;
    final meta = arb['@$key'];
    final placeholders = meta is Map<String, dynamic>
        ? meta['placeholders']
        : null;
    result[key] = placeholders is Map<String, dynamic>
        ? placeholders.keys.toSet()
        : const <String>{};
  }
  return result;
}

void main() {
  group('ARB template integrity', () {
    test('app_en.arb has consistent placeholder declarations', () {
      final en = _readArb('app_en.arb');
      expect(en['@@locale'], 'en');

      final declared = _declaredPlaceholders(en);
      expect(declared.length, greaterThan(500));

      final mismatches = <String>[];
      for (final entry in declared.entries) {
        final message = en[entry.key] as String;
        final used = _extractIcuPlaceholders(message);
        final expected = entry.value;
        if (used.length != expected.length || !used.containsAll(expected)) {
          mismatches.add(
            '${entry.key}: used=$used, declared=$expected',
          );
        }
      }
      expect(mismatches, isEmpty);
    });

    test('app_fr.arb and app_de.arb are valid ARB files with @@locale', () {
      expect(_readArb('app_fr.arb')['@@locale'], 'fr');
      expect(_readArb('app_de.arb')['@@locale'], 'de');
    });

    test(
      'app_fr.arb and app_de.arb cover every key and placeholder from '
      'app_en.arb',
      () {
        final en = _readArb('app_en.arb');
        final enPlaceholders = _declaredPlaceholders(en);
        final enKeys = enPlaceholders.keys.toSet();

        for (final file in ['app_fr.arb', 'app_de.arb']) {
          final translated = _readArb(file);
          final trKeys = {
            for (final k in translated.keys)
              if (!k.startsWith('@')) k,
          };
          final missing = enKeys.difference(trKeys).toList()..sort();
          final extra = trKeys.difference(enKeys).toList()..sort();
          final empty = [
            for (final k in enKeys.intersection(trKeys))
              if ((translated[k] as String? ?? '').isEmpty) k,
          ]..sort();
          final placeholderMismatches = <String>[];
          for (final key in enKeys.intersection(trKeys)) {
            final msg = translated[key] as String;
            final used = _extractIcuPlaceholders(msg);
            final expected = enPlaceholders[key]!;
            if (used.length != expected.length || !used.containsAll(expected)) {
              placeholderMismatches.add(
                '$file/$key: used=$used, expected=$expected',
              );
            }
          }

          expect(
            missing,
            isEmpty,
            reason:
                '$file is missing ${missing.length} keys: '
                '${missing.take(10).join(', ')}',
          );
          expect(
            empty,
            isEmpty,
            reason: '$file has empty translations: ${empty.join(', ')}',
          );
          expect(
            extra,
            isEmpty,
            reason: '$file has unknown keys: ${extra.join(', ')}',
          );
          expect(placeholderMismatches, isEmpty);
        }
      },
    );
  });

  group('AppLanguage & locale resolution', () {
    test(
      'resolveAppLocale matches supported languages and falls back to en',
      () {
        const supported = AppLocalizations.supportedLocales;
        // gen-l10n sorts supportedLocales alphabetically (de, en, fr); verify
        // unsupported locales still resolve to English, never German.
        expect(
          resolveAppLocale([const Locale('fr', 'CA')], supported),
          const Locale('fr'),
        );
        expect(
          resolveAppLocale([const Locale('de', 'AT')], supported),
          const Locale('de'),
        );
        expect(
          resolveAppLocale([const Locale('en', 'GB')], supported),
          const Locale('en'),
        );
        expect(
          resolveAppLocale([const Locale('ja', 'JP')], supported),
          const Locale('en'),
        );
        expect(
          resolveAppLocale([const Locale('es'), const Locale('fr')], supported),
          const Locale('fr'),
        );
        expect(resolveAppLocale(null, supported), const Locale('en'));
        expect(resolveAppLocale(const [], supported), const Locale('en'));
      },
    );

    test('resolveAppLocalizations succeeds for all AppLanguage values', () {
      for (final lang in AppLanguage.values) {
        final l10n = resolveAppLocalizations(lang);
        expect(l10n.settingsTitle, isNotEmpty);
      }
    });

    test('AppLanguage.fromName parses known values and rejects unknown', () {
      expect(AppLanguage.fromName('system'), AppLanguage.system);
      expect(AppLanguage.fromName('en'), AppLanguage.en);
      expect(AppLanguage.fromName('fr'), AppLanguage.fr);
      expect(AppLanguage.fromName('de'), AppLanguage.de);
      expect(AppLanguage.fromName('es'), isNull);
      expect(AppLanguage.fromName(null), isNull);
    });

    test('AppSettings persists language preference', () async {
      final tempDir = Directory.systemTemp.createTempSync('cm_lang_test');
      addTearDown(() => tempDir.deleteSync(recursive: true));
      PathProviderPlatform.instance = _FakePathProvider(tempDir.path);
      AppSettings.resetWriteQueueForTests();

      final initial = await AppSettings.load();
      expect(initial.language, AppLanguage.system);

      await initial.setLanguage(AppLanguage.fr);
      final reloadedFr = await AppSettings.load();
      expect(reloadedFr.language, AppLanguage.fr);

      await reloadedFr.setLanguage(AppLanguage.de);
      final reloadedDe = await AppSettings.load();
      expect(reloadedDe.language, AppLanguage.de);

      await reloadedDe.setLanguage(AppLanguage.system);
      final reloadedSystem = await AppSettings.load();
      expect(reloadedSystem.language, AppLanguage.system);
    });

    testWidgets('CullimingoApp wires delegates and explicit locale override', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appLanguageSeedProvider.overrideWithValue(AppLanguage.fr),
          ],
          child: const CullimingoApp(),
        ),
      );
      await tester.pump();

      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.locale, const Locale('fr'));
      expect(
        app.supportedLocales,
        containsAll(AppLocalizations.supportedLocales),
      );
      expect(app.localizationsDelegates, isNotNull);
    });

    testWidgets('Settings dialog switches and saves the interface language', (
      tester,
    ) async {
      final tempDir = Directory.systemTemp.createTempSync('cm_lang_ui_test');
      addTearDown(() => tempDir.deleteSync(recursive: true));
      PathProviderPlatform.instance = _FakePathProvider(tempDir.path);
      AppSettings.resetWriteQueueForTests();

      await tester.binding.setSurfaceSize(const Size(900, 1100));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      AppLanguage? observed;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            secretStoreProvider.overrideWithValue(InMemorySecretStore()),
          ],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Consumer(
                builder: (context, ref, _) {
                  observed = ref.watch(appLanguageSettingProvider);
                  return TextButton(
                    onPressed: () => showSettingsDialog(
                      context,
                      secrets: InMemorySecretStore(),
                      onClearCache: () async {},
                    ),
                    child: const Text('open'),
                  );
                },
              ),
            ),
          ),
        ),
      );

      expect(observed, AppLanguage.system);
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(find.text('Language'), findsOneWidget);
      await tester.ensureVisible(find.text('System'));
      await tester.tap(find.text('System'));
      await tester.pumpAndSettle();
      expect(find.text('English'), findsOneWidget);
      expect(find.text('Français'), findsOneWidget);
      expect(find.text('Deutsch'), findsOneWidget);

      await tester.tap(find.text('Deutsch').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();

      expect(observed, AppLanguage.de);

      // Drain Apply's background saves (showTooltips and hotCodes come last):
      // Windows can't delete the temp folder while the file is still open.
      final file = File('${tempDir.path}/settings.json');
      var saved = <String, dynamic>{};
      var queueIdle = false;
      final deadline = DateTime.now().add(const Duration(seconds: 20));
      while (!queueIdle && DateTime.now().isBefore(deadline)) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 2)),
        );
        await tester.pump();
        try {
          saved = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
        } on Object {
          continue; // Not written yet.
        }
        if (!saved.containsKey('hotCodes') ||
            !saved.containsKey('showTooltips')) {
          continue;
        }
        unawaited(
          AppSettings.pendingWrites.whenComplete(() => queueIdle = true),
        );
        await tester.pump();
      }
      expect(queueIdle, isTrue);
      expect(saved['language'], 'de');
    });
  });
}
