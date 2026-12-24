import 'dart:ui' show Locale;

/// UI language preference. [system] follows the operating system's language
/// (falling back to English when unsupported).
enum AppLanguage {
  /// Follow the operating system's language (English when unsupported).
  system(locale: null, nativeLabel: null),

  /// English.
  en(locale: Locale('en'), nativeLabel: 'English'),

  /// French.
  fr(locale: Locale('fr'), nativeLabel: 'Français'),

  /// German.
  de(locale: Locale('de'), nativeLabel: 'Deutsch');

  const AppLanguage({required this.locale, required this.nativeLabel});

  /// Explicit locale passed to `MaterialApp.locale`, or null for [system].
  final Locale? locale;

  /// Endonym shown in the language picker, or null for [system] (which is
  /// localized via `AppLocalizations`).
  final String? nativeLabel;

  /// Parses a stored language name, or null if unknown/absent.
  static AppLanguage? fromName(String? name) {
    for (final lang in values) {
      if (lang.name == name) return lang;
    }
    return null;
  }
}

/// Resolves the app's active locale from [locales] against [supportedLocales],
/// falling back to English when none match (instead of the first entry of
/// [supportedLocales], which `gen-l10n` sorts alphabetically).
Locale resolveAppLocale(
  List<Locale>? locales,
  Iterable<Locale> supportedLocales,
) {
  if (locales != null) {
    for (final locale in locales) {
      for (final supported in supportedLocales) {
        if (supported.languageCode == locale.languageCode) {
          return supported;
        }
      }
    }
  }
  return const Locale('en');
}
