import 'dart:async';
import 'dart:convert';
import 'dart:ui';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'i18n_config.dart';

class I18nManager {
  I18nManager._internal();

  // Singleton pattern
  static final I18nManager instance = I18nManager._internal();

  // Current locale
  var _currentLocale = const Locale('en');
  Locale get currentLocale => _currentLocale;

  // Map to store translations
  Map<String, dynamic> _translations = {};

  // Translations of the fallback locale: used for keys missing in the current
  // language file (same map as [_translations] when both are the same locale).
  Map<String, dynamic> _fallbackTranslations = {};
  I18nConfig? _config;

  // Supported locales
  I18nConfig get config => _config!;
  List<Locale> get supportedLocales => _config?.locales ?? [const Locale('en')];

  SharedPreferences? _prefs;
  Future<void>? _initFuture;

  Future<void> initPrefs() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  Future<bool> savePrefs(String language) async {
    await initPrefs();
    return await _prefs!.setString('locale', language);
  }

  Future<String?> getPrefs() async {
    await initPrefs();
    return _prefs!.getString('locale');
  }

  // Get text direction based on language
  TextDirection get textDirection {
    // RTL languages
    const rtlLanguages = ['ar', 'he', 'fa', 'ur', 'yi', 'ku', 'ps', 'sd'];
    return rtlLanguages.contains(_currentLocale.languageCode)
        ? TextDirection.rtl
        : TextDirection.ltr;
  }

  Future<void> _runInit({Locale? initialLocale}) async {
    // Load configuration first
    await _loadConfig();

    if (initialLocale != null && _isLocaleSupported(initialLocale)) {
      _currentLocale = _normalize(initialLocale);
    } else {
      final savedLocale = await getPrefs();
      final saved = savedLocale == null
          ? null
          : I18nConfig.parseLocale(savedLocale);
      if (saved != null && _isLocaleSupported(saved)) {
        _currentLocale = saved;
      } else {
        // Fallback to default locale
        _currentLocale = _config!.defaultLocaleObj;
      }
    }
    await loadLocalTranslations();
  }

  /// Loads config and translations. Safe to call multiple times: the work runs
  /// only once; concurrent or later calls await the same in-flight result.
  /// Use [changeLocale] to switch language after init. Pass [force] to re-run.
  /// After a failure, the next call tries again.
  Future<void> init({Locale? initialLocale, bool force = false}) async {
    if (force) _initFuture = null;
    final running = _initFuture ??= _runInit(initialLocale: initialLocale);
    try {
      await running;
    } catch (_) {
      if (identical(_initFuture, running)) _initFuture = null;
      rethrow;
    }
  }

  // Load translations from local JSON files: the current language and the
  // fallback language. A key missing in the current language is looked up in
  // the fallback language; a file that can't be loaded counts as empty.
  Future<void> loadLocalTranslations() async {
    final currentCode = _codeFor(_currentLocale);
    final fallbackCode = _config?.fallbackLocale ?? 'en';
    final current = await _loadFile(currentCode);
    final fallback = fallbackCode == currentCode
        ? current
        : await _loadFile(fallbackCode);
    // The language was changed again while loading: that call loads its own
    // files, and these must not replace them.
    if (_codeFor(_currentLocale) != currentCode) return;
    _translations = current ?? fallback ?? {};
    _fallbackTranslations = fallback ?? {};
  }

  // Parsed `assets/i18n/<code>.json`, or null when it is missing or invalid.
  Future<Map<String, dynamic>?> _loadFile(String code) async {
    try {
      final jsonString = await rootBundle.loadString('assets/i18n/$code.json');
      return json.decode(jsonString) as Map<String, dynamic>;
    } catch (e) {
      return null;
    }
  }

  // Load configuration
  Future<void> _loadConfig() async {
    try {
      const configPath = 'assets/i18n/config.json';
      final configString = await rootBundle.loadString(configPath);
      final configJson = json.decode(configString) as Map<String, dynamic>;
      _config = I18nConfig.fromJson(configJson);
    } catch (e) {
      // Fallback configuration
      _config = const I18nConfig(
        supportedLocales: ['en'],
        defaultLocale: 'en',
        fallbackLocale: 'en',
      );
    }
  }

  // Is the given language supported?
  bool _isLocaleSupported(Locale locale) => _config?.match(locale) != null;

  // The configured code, and thus the file name, used for [locale].
  String _codeFor(Locale locale) =>
      _config?.match(locale) ?? locale.languageCode;

  // Also accepts Locale('pt_BR'), which carries the country in the wrong place.
  static Locale _normalize(Locale locale) =>
      I18nConfig.parseLocale(locale.toLanguageTag());

  // Change locale and reload translations
  Future<void> changeLocale(Locale newLocale) async {
    if (!_isLocaleSupported(newLocale)) return;
    final code = _codeFor(newLocale);
    if (code == _codeFor(_currentLocale)) return;

    _currentLocale = _normalize(newLocale);
    await loadLocalTranslations();
    // Do not save a language that has been replaced in the meantime.
    if (_codeFor(_currentLocale) == code) await savePrefs(code);
  }

  // Get translation by key: current language, then the fallback language,
  // then the key itself (so missing translations stay visible).
  String translate(String key, {Map<String, dynamic>? args}) {
    final value =
        _lookup(_translations, key) ?? _lookup(_fallbackTranslations, key);
    if (value == null) {
      return key;
    }

    if (args == null || args.isEmpty) {
      return value;
    }

    // Single pass: each {placeholder} is resolved exactly once against args.
    // Inserted values are never re-scanned, and unknown placeholders are
    // left intact so missing args stay visible instead of being mangled.
    return value.replaceAllMapped(RegExp(r'\{([^{}]+)\}'), (match) {
      final name = match.group(1)!;
      return args.containsKey(name) ? args[name].toString() : match.group(0)!;
    });
  }

  // The string at [key] (dots for nested objects), or null.
  static String? _lookup(Map<String, dynamic> translations, String key) {
    dynamic value = translations;
    for (final k in key.split('.')) {
      if (value is! Map<String, dynamic> || !value.containsKey(k)) {
        return null;
      }
      value = value[k];
    }
    return value is String ? value : null;
  }
}
