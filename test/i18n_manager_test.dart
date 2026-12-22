import 'dart:convert';

import 'package:ds_i18n/ds_i18n.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Serves [files] (asset path -> content) through the asset channel.
void serveAssets(Map<String, String> files) {
  rootBundle.clear();
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMessageHandler('flutter/assets', (message) async {
        final key = utf8.decode(message!.buffer.asUint8List());
        final content = files[Uri.decodeFull(key)];
        if (content == null) return null;
        return ByteData.sublistView(Uint8List.fromList(utf8.encode(content)));
      });
}

const config =
    '{"supportedLocales": ["en", "de", "fr"], "defaultLocale": "en", "fallbackLocale": "en"}';

const english = '''{
  "title": "My App",
  "onlyEnglish": "Only in English",
  "greeting": "Hello, {name}!",
  "menu": {"file": "File", "edit": "Edit"}
}''';

const german = '''{
  "title": "Meine App",
  "greeting": "Hallo, {name}!",
  "menu": {"file": "Datei"}
}''';

Future<void> start(String locale, Map<String, String> files) async {
  SharedPreferences.setMockInitialValues({});
  serveAssets(files);
  await I18nManager.instance.init(initialLocale: Locale(locale), force: true);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final all = {
    'assets/i18n/config.json': config,
    'assets/i18n/en.json': english,
    'assets/i18n/de.json': german,
  };

  test('translates in the current language', () async {
    await start('de', all);
    expect(I18n.t('title'), 'Meine App');
    expect(I18n.t('menu.file'), 'Datei');
    expect(I18n.t('greeting', args: {'name': 'Nemo'}), 'Hallo, Nemo!');
  });

  test(
    'a key missing in the current language comes from the fallback',
    () async {
      await start('de', all);
      expect(I18n.t('onlyEnglish'), 'Only in English');
      // Also nested keys.
      expect(I18n.t('menu.edit'), 'Edit');
    },
  );

  test('a key missing everywhere returns the key', () async {
    await start('de', all);
    expect(I18n.t('does.not.exist'), 'does.not.exist');
    expect(I18n.t('menu'), 'menu');
  });

  test('a missing language file uses the fallback language', () async {
    // fr is supported in the config but has no file.
    await start('fr', all);
    expect(I18nManager.instance.currentLocale, const Locale('fr'));
    expect(I18n.t('title'), 'My App');
  });

  test('an invalid language file counts as missing', () async {
    await start('de', {...all, 'assets/i18n/de.json': '{ not json'});
    expect(I18n.t('title'), 'My App');
  });

  test('fallback language itself: no second lookup needed', () async {
    await start('en', all);
    expect(I18n.t('title'), 'My App');
    expect(I18n.t('missing'), 'missing');
  });

  test('changeLocale reloads both maps', () async {
    await start('en', all);
    await I18nManager.instance.changeLocale(const Locale('de'));
    expect(I18n.t('title'), 'Meine App');
    expect(I18n.t('onlyEnglish'), 'Only in English');
  });

  group('regional locales', () {
    final regional = {
      'assets/i18n/config.json':
          '{"supportedLocales": ["en", "pt_BR", "pt_PT", "de"], '
          '"defaultLocale": "pt_BR", "fallbackLocale": "en"}',
      'assets/i18n/en.json': '{"title": "en"}',
      'assets/i18n/de.json': '{"title": "de"}',
      'assets/i18n/pt_BR.json': '{"title": "pt_BR"}',
      'assets/i18n/pt_PT.json': '{"title": "pt_PT"}',
    };
    final manager = I18nManager.instance;

    Future<void> init({Locale? locale, Map<String, Object> saved = const {}}) {
      SharedPreferences.setMockInitialValues(saved);
      serveAssets(regional);
      return manager.init(initialLocale: locale, force: true);
    }

    test('are exposed as proper locales', () async {
      await init();
      expect(manager.supportedLocales, const [
        Locale('en'),
        Locale('pt', 'BR'),
        Locale('pt', 'PT'),
        Locale('de'),
      ]);
    });

    test('pick the best matching file', () async {
      for (final (locale, title) in const [
        (Locale('pt', 'PT'), 'pt_PT'),
        (Locale('pt', 'BR'), 'pt_BR'),
        (Locale('pt_PT'), 'pt_PT'),
        (Locale('pt'), 'pt_BR'),
        (Locale('de', 'AT'), 'de'),
      ]) {
        await init(locale: locale);
        expect(I18n.t('title'), title, reason: '$locale');
      }
    });

    test('are cycled through and found by code', () async {
      await init(locale: const Locale('en'));
      final seen = <String>[];
      for (var i = 0; i < 4; i++) {
        await manager.changeToNextLocale();
        seen.add(I18n.t('title'));
      }
      expect(seen, ['pt_BR', 'pt_PT', 'de', 'en']);
      await manager.changeToLocale('pt_PT');
      expect(I18n.t('title'), 'pt_PT');
      expect(await manager.getPrefs(), 'pt_PT');
    });
  });

  test('of two quick changes the last one wins', () async {
    await start('en', all);
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMessageHandler('flutter/assets', (message) async {
      final key = utf8.decode(message!.buffer.asUint8List());
      if (key.endsWith('de.json')) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
      final content = key.endsWith('fr.json') ? '{"title": "fr"}' : all[key];
      if (content == null) return null;
      return ByteData.sublistView(utf8.encode(content));
    });
    final first = I18nManager.instance.changeLocale(const Locale('de'));
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await I18nManager.instance.changeLocale(const Locale('fr'));
    await first;
    expect(I18n.t('title'), 'fr');
    expect(await I18nManager.instance.getPrefs(), 'fr');
  });
}
