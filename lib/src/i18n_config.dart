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

  List<Locale> get locales => supportedLocales.map(parseLocale).toList();

  Locale get defaultLocaleObj => parseLocale(defaultLocale);
  Locale get fallbackLocaleObj => parseLocale(fallbackLocale);

  /// Parses a locale code such as `en`, `pt_BR`, `pt-BR` or `zh_Hans_CN`.
  static Locale parseLocale(String code) {
    final parts = code.split(RegExp('[-_]'));
    String? script;
    String? country;
    for (final part in parts.skip(1)) {
      if (part.length == 4) {
        script = part[0].toUpperCase() + part.substring(1).toLowerCase();
      } else if (part.isNotEmpty) {
        country = part.toUpperCase();
      }
    }
    return Locale.fromSubtags(
      languageCode: parts.first.toLowerCase(),
      scriptCode: script,
      countryCode: country,
    );
  }

  /// The entry of [supportedLocales] that fits [locale] best, or `null` if the
  /// language is not supported at all.
  ///
  /// An exact match wins, then the plain language (`de` for `de_AT`), then any
  /// variant of the language (`pt_BR` for `pt`).
  String? match(Locale locale) {
    final wanted = parseLocale(locale.toLanguageTag());
    String? plain;
    String? variant;
    for (final code in supportedLocales) {
      final candidate = parseLocale(code);
      if (candidate == wanted) return code;
      if (candidate.languageCode != wanted.languageCode) continue;
      if (candidate.countryCode == null && candidate.scriptCode == null) {
        plain ??= code;
      } else {
        variant ??= code;
      }
    }
    return plain ?? variant;
  }
}
