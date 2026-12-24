import 'dart:ui' show PlatformDispatcher;

import 'package:cullimingo/core/settings/app_language.dart';
import 'package:cullimingo/l10n/app_localizations.dart';
import 'package:cullimingo/l10n/app_localizations_en.dart';
import 'package:flutter/widgets.dart';

export 'package:cullimingo/l10n/app_localizations.dart';

final AppLocalizations _fallbackEn = AppLocalizationsEn();

/// Shorthand for reading the active [AppLocalizations] from a [BuildContext].
///
/// Falls back to English when a widget is rendered in an isolated widget test
/// whose `MaterialApp` omits [AppLocalizations.localizationsDelegates].
extension AppLocalizationsX on BuildContext {
  /// The active [AppLocalizations], or English when no delegate is mounted.
  AppLocalizations get l10n => AppLocalizations.of(this) ?? _fallbackEn;
}

/// Resolves [AppLocalizations] for [language] without a [BuildContext].
///
/// Used by keepAlive controllers (such as `CullJobRunner`) that emit notices
/// from outside a widget's `build`. Follows the OS locale when [language] is
/// [AppLanguage.system], falling back to English.
AppLocalizations resolveAppLocalizations(AppLanguage language) {
  final preferred = language.locale != null
      ? [language.locale!]
      : PlatformDispatcher.instance.locales;
  final locale = resolveAppLocale(preferred, AppLocalizations.supportedLocales);
  return lookupAppLocalizations(locale);
}
