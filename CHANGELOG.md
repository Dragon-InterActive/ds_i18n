## 0.3.0

### Added

- Regional locale codes such as `pt_BR` or `zh_Hans` in `supportedLocales`.
  Before, they were turned into an invalid `Locale('pt_BR')` and did not match
  the device locale.

### Fixed

- Changing the language again while the previous change was still loading could
  show, or save, the wrong language.
- `init` returned the same error forever after it had failed once.

## 0.2.1

### Fixed

- A key that is missing in the current language file is now taken from the
  `fallbackLocale` file instead of returning the key itself. Before, the
  fallback language was only used when the whole file could not be loaded, so a
  partly translated language showed raw keys. The key is still returned when it
  is missing in both files.

### Added

- Unit tests for loading, fallback and locale switching (`test/`).

### Changed

- The example uses `package:material_ui` (Material moved out of the Flutter SDK in
  Flutter 3.47) and therefore needs Flutter 3.47 or newer. The package itself still
  works with Flutter 3.35.1 and newer.

## 0.2.0

### Changed

- **BREAKING:** `LocaleChange` extension methods (`changeToFirstLocale`,
  `changeToNextLocale`, `changeToLocale`) now return `Future<void>` instead of
  `void`, so callers can await the locale switch and the reloaded translations.
  Fire-and-forget call sites keep working; only tear-offs typed as
  `void Function()` need updating.

### Added

- `init()` gained an optional `force` parameter to force a full
  re-initialization (e.g. in tests).

### Fixed

- `init()` now validates `initialLocale` against the supported locales and
  falls back to the default locale instead of reporting an unsupported locale.
- `init()` is now idempotent and concurrency-safe: the load runs only once,
  and concurrent or repeated calls await the same in-flight result.
- `I18nConfig.fromJson` no longer discards the entire configuration when a
  single field is missing or malformed; fields are parsed defensively, and
  `defaultLocale`/`fallbackLocale` are validated against `supportedLocales`.
- Argument substitution now resolves each placeholder exactly once in a single
  pass, so inserted values are never re-scanned and unknown placeholders are
  left intact.
- `ds_i18n:init` scaffolding now reports created, overwritten, and skipped
  files separately instead of conflating them.
- `ds_i18n:init` no longer reports a false "already registered" when
  `assets/i18n` appears only in a commented-out line of `pubspec.yaml`.

## 0.1.0

- **Renamed package** from `i18n` to `ds_i18n`. The import is now
  `package:ds_i18n/ds_i18n.dart`. The public API is unchanged — you still
  call `I18n.t('key')`.
- **BREAKING (config):** the config key `supportedLocals` was renamed to the
  correctly spelled `supportedLocales`. Update your `assets/i18n/config.json`
  accordingly.
- **Restructured** into a single public barrel (`lib/ds_i18n.dart`) with the
  implementation moved under `lib/src/`.
- **Fixed:** config parsing crashed because `fromJson` read the misspelled key
  `fallbacklocale` instead of `fallbackLocale`.
- **Fixed:** `translate()` threw a runtime type error when a non-String
  argument (e.g. an `int` count) was passed via `args`. Values are now
  converted with `toString()`.
- **Fixed:** the configured `fallbackLocale` was ignored — the translation
  fallback was hard-coded to `en.json`. It now uses the configured fallback.
- Raised minimum Flutter constraint to `>=3.35.1`.
- Relicensed from GPL-3.0 to BSD-3-Clause.
- Added `dart run ds_i18n:init` to scaffold `assets/i18n/` base files in a
  consuming project.
- Added a runnable `example/` app.

## 0.0.1

- Initial release: JSON-based localization with runtime locale switching,
  nested keys, argument substitution, RTL detection, and persistence via
  shared_preferences.
