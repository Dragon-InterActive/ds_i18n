import 'package:flutter/widgets.dart' show Locale;

import 'i18n_config.dart';
import 'i18n_manager.dart';

/// Public entry point for translations.
///
/// The package is named `ds_i18n`, but this is the class you call:
///
/// ```dart
/// Text(I18n.t('title'));
/// ```
class I18n {
  I18n._();

  /// Supported locales, loaded dynamically from `config.json`.
  static List<Locale> get supportedLocales =>
      I18nManager.instance.supportedLocales;

  /// Translates [key], optionally substituting [args] (e.g. `{count}`).
  static String translate(String key, {Map<String, dynamic>? args}) {
    return I18nManager.instance.translate(key, args: args);
  }

  /// Shorthand alias for [translate].
  static String t(String key, {Map<String, dynamic>? args}) {
    return I18nManager.instance.translate(key, args: args);
  }
}

/// Convenience helpers for switching locales at runtime.
extension LocaleChange on I18nManager {
  /// Switches to the first supported locale (usually the default).
  Future<void> changeToFirstLocale() => changeLocale(supportedLocales.first);

  /// Cycles to the next supported locale.
  Future<void> changeToNextLocale() {
    final locales = supportedLocales;
    final currentIndex = config.supportedLocales.indexOf(
      config.match(currentLocale) ?? '',
    );
    return changeLocale(locales[(currentIndex + 1) % locales.length]);
  }

  /// Switches to a specific [languageCode] (`de`, `pt_BR`) if it is supported,
  /// otherwise falls back to the first supported locale.
  Future<void> changeToLocale(String languageCode) {
    final code = config.match(I18nConfig.parseLocale(languageCode));
    return changeLocale(
      code == null ? supportedLocales.first : I18nConfig.parseLocale(code),
    );
  }
}
