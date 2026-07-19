import 'package:flutter/widgets.dart' show Locale;

/// Parsed representation of `assets/i18n/config.json`.
class I18nConfig {
  final List<String> supportedLocales;
  final String defaultLocale;
  final String fallbackLocale;

  const I18nConfig({
    required this.supportedLocales,
    required this.defaultLocale,
    required this.fallbackLocale,
  });

  factory I18nConfig.fromJson(Map<String, dynamic> json) {
    final supported = switch (json['supportedLocales']) {
      final List<dynamic> list => list.whereType<String>().toList(
        growable: false,
      ),
      _ => const <String>[],
    };
    final locales = supported.isEmpty ? const ['en'] : supported;

    String pick(String key, String fallback) {
      final value = json[key];
      return (value is String && locales.contains(value)) ? value : fallback;
    }

    return I18nConfig(
      supportedLocales: locales,
      defaultLocale: pick('defaultLocale', locales.first),
      fallbackLocale: pick('fallbackLocale', locales.first),
    );
  }

  List<Locale> get locales =>
      supportedLocales.map((code) => Locale(code)).toList();

  Locale get defaultLocaleObj => Locale(defaultLocale);
  Locale get fallbackLocaleObj => Locale(fallbackLocale);
}
