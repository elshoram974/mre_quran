import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/theme/app_palette.dart';
import '../domain/app_settings.dart';

/// Stores application settings locally on the device.
abstract interface class SettingsRepository {
  Future<AppSettings> load();

  /// Stores [settings]. Given the [previous] ones, it may write only what
  /// changed.
  Future<void> save(AppSettings settings, {AppSettings? previous});
}

/// SharedPreferences-backed [SettingsRepository].
class LocalSettingsRepository implements SettingsRepository {
  LocalSettingsRepository(this._preferences);

  final SharedPreferencesAsync _preferences;
  static const _themeKey = 'settings.theme';
  static const _accentKey = 'settings.accent';
  static const _mushafEditionKey = 'settings.mushaf_edition';
  static const _localeKey = 'settings.locale';
  static const _reduceMotionKey = 'settings.reduce_motion';
  static const _hapticsKey = 'settings.haptics';
  static const _countingSoundsKey = 'settings.counting_sounds';
  static const _arabicDigitsKey = 'settings.arabic_digits';
  static const _crashReportsKey = 'settings.crash_reports';
  static const _announcementsKey = 'settings.announcements';
  static const _startupKey = 'settings.startup_behavior';
  static const _readerFontScaleKey = 'settings.reader_font_scale';
  static const _pageTurnKey = 'settings.page_turn';

  /// Where an on/off switch for realistic turning was kept before
  /// [PageTurnStyle.auto]; read once, to keep a choice made with it.
  static const _legacyRealisticTurnKey = 'settings.realistic_page_turn';
  static const _readerModeKey = 'settings.reader_mode';
  static const _readerPageLayoutKey = 'settings.reader_page_layout';
  static const _surahFrameKey = 'settings.surah_frame';
  static const _widgetSecondsKey = 'settings.widget_seconds';
  static const _widgetLocaleKey = 'settings.widget_locale';
  static const _adhkarFontScaleKey = 'settings.adhkar_font_scale';
  static const _textUntilOnlineKey = 'settings.text_until_online';
  static const _mosqueRadiusKey = 'settings.mosque_radius';
  static const _toolsFeaturesOpenKey = 'settings.tools_features_open';
  static const _tafsirBookKey = 'settings.tafsir_book';

  @override
  Future<AppSettings> load() async {
    final (basic, display, tools) = await (
      (
        _preferences.getString(_themeKey),
        _preferences.getString(_localeKey),
        _preferences.getBool(_reduceMotionKey),
        _preferences.getBool(_arabicDigitsKey),
        _preferences.getBool(_crashReportsKey),
        _preferences.getString(_startupKey),
        _preferences.getDouble(_readerFontScaleKey),
        _loadPageTurn(),
        _preferences.getString(_readerModeKey),
      ).wait,
      (
        _preferences.getString(_readerPageLayoutKey),
        _preferences.getBool(_hapticsKey),
        _preferences.getString(_accentKey),
        _preferences.getString(_mushafEditionKey),
        _preferences.getString(_surahFrameKey),
        _preferences.getBool(_widgetSecondsKey),
        _preferences.getString(_widgetLocaleKey),
        _preferences.getDouble(_adhkarFontScaleKey),
        _preferences.getBool(_textUntilOnlineKey),
      ).wait,
      (
        _preferences.getBool(_countingSoundsKey),
        _preferences.getInt(_mosqueRadiusKey),
        _preferences.getBool(_toolsFeaturesOpenKey),
        _preferences.getString(_tafsirBookKey),
        _preferences.getBool(_announcementsKey),
      ).wait,
    ).wait;
    final (
      countingSounds,
      mosqueRadius,
      toolsFeaturesOpen,
      tafsirBook,
      announcements,
    ) = tools;
    final (
      theme,
      locale,
      reduceMotion,
      useArabicDigits,
      crashReports,
      startup,
      fontScale,
      pageTurn,
      readerMode,
    ) = basic;
    final (
      readerPageLayout,
      haptics,
      accent,
      edition,
      surahFrame,
      widgetSeconds,
      widgetLocale,
      adhkarFontScale,
      textUntilOnline,
    ) = display;
    return AppSettings(
      theme: AppThemePreference.values.firstWhere(
        (item) => item.name == theme,
        orElse: () => AppThemePreference.sepia,
      ),
      accent: AppAccent.values.firstWhere(
        (item) => item.name == accent,
        orElse: () => AppAccent.gold,
      ),
      localeCode: locale == 'en' ? 'en' : 'ar',
      reduceMotion: reduceMotion ?? false,
      hapticsEnabled: haptics ?? true,
      countingSounds: countingSounds ?? false,
      useArabicDigits: useArabicDigits ?? true,
      crashReportsEnabled: crashReports ?? true,
      announcementsEnabled: announcements ?? true,
      startupBehavior: StartupBehavior.values.firstWhere(
        (item) => item.name == startup,
        orElse: () => StartupBehavior.reader,
      ),
      readerFontScale: (fontScale ?? 1)
          .clamp(AppSettings.minReaderFontScale, AppSettings.maxReaderFontScale)
          .toDouble(),
      adhkarFontScale: (adhkarFontScale ?? 1)
          .clamp(AppSettings.minReaderFontScale, AppSettings.maxReaderFontScale)
          .toDouble(),
      pageTurn: pageTurn,
      readerMode: ReaderMode.values.firstWhere(
        (item) => item.name == readerMode,
        orElse: () => ReaderMode.printed,
      ),
      textUntilOnline: textUntilOnline ?? false,
      mushafEdition: MushafEditions.byId(edition) ?? MushafEditions.hafs,
      readerPageLayout: ReaderPageLayout.values.firstWhere(
        (item) => item.name == readerPageLayout,
        orElse: () => ReaderPageLayout.auto,
      ),
      surahFrame: SurahFrameStyle.values.firstWhere(
        (item) => item.name == surahFrame,
        orElse: () => SurahFrameStyle.cartouche,
      ),
      widgetSeconds: widgetSeconds ?? false,
      widgetLocaleCode: widgetLocale == 'ar' || widgetLocale == 'en'
          ? widgetLocale!
          : 'app',
      mosqueRadius: (mosqueRadius ?? 0).clamp(0, 50000),
      toolsFeaturesOpen: toolsFeaturesOpen ?? true,
      tafsirBook: tafsirBook ?? AppSettings.muyassarTafsir,
    );
  }

  /// The page turn the person chose, or [PageTurnStyle.auto].
  ///
  /// Before the automatic choice, realistic turning was a switch that every
  /// save wrote, off unless turned on: a saved "off" cannot be told from a
  /// switch never touched, so only a saved "on" is kept as the person's own.
  Future<PageTurnStyle> _loadPageTurn() async {
    final stored = PageTurnStyle.values
        .asNameMap()[await _preferences.getString(_pageTurnKey)];
    if (stored != null) return stored;
    return await _preferences.getBool(_legacyRealisticTurnKey) == true
        ? PageTurnStyle.realistic
        : PageTurnStyle.auto;
  }

  /// Writes the preferences that differ from [previous], or all of them.
  @override
  Future<void> save(AppSettings settings, {AppSettings? previous}) async {
    bool changed(Object? Function(AppSettings value) field) =>
        previous == null || field(previous) != field(settings);
    await Future.wait([
      if (changed((value) => value.theme))
        _preferences.setString(_themeKey, settings.theme.name),
      if (changed((value) => value.accent))
        _preferences.setString(_accentKey, settings.accent.name),
      if (changed((value) => value.mushafEdition.id))
        _preferences.setString(_mushafEditionKey, settings.mushafEdition.id),
      if (changed((value) => value.localeCode))
        _preferences.setString(_localeKey, settings.localeCode),
      if (changed((value) => value.reduceMotion))
        _preferences.setBool(_reduceMotionKey, settings.reduceMotion),
      if (changed((value) => value.hapticsEnabled))
        _preferences.setBool(_hapticsKey, settings.hapticsEnabled),
      if (changed((value) => value.countingSounds))
        _preferences.setBool(_countingSoundsKey, settings.countingSounds),
      if (changed((value) => value.widgetSeconds))
        _preferences.setBool(_widgetSecondsKey, settings.widgetSeconds),
      if (changed((value) => value.widgetLocaleCode))
        _preferences.setString(_widgetLocaleKey, settings.widgetLocaleCode),
      if (changed((value) => value.useArabicDigits))
        _preferences.setBool(_arabicDigitsKey, settings.useArabicDigits),
      if (changed((value) => value.crashReportsEnabled))
        _preferences.setBool(_crashReportsKey, settings.crashReportsEnabled),
      if (changed((value) => value.announcementsEnabled))
        _preferences.setBool(_announcementsKey, settings.announcementsEnabled),
      if (changed((value) => value.startupBehavior))
        _preferences.setString(_startupKey, settings.startupBehavior.name),
      if (changed((value) => value.readerFontScale))
        _preferences.setDouble(_readerFontScaleKey, settings.readerFontScale),
      if (changed((value) => value.adhkarFontScale))
        _preferences.setDouble(_adhkarFontScaleKey, settings.adhkarFontScale),
      if (changed((value) => value.pageTurn)) ...[
        _preferences.setString(_pageTurnKey, settings.pageTurn.name),
        _preferences.remove(_legacyRealisticTurnKey),
      ],
      if (changed((value) => value.readerMode))
        _preferences.setString(_readerModeKey, settings.readerMode.name),
      if (changed((value) => value.textUntilOnline))
        _preferences.setBool(_textUntilOnlineKey, settings.textUntilOnline),
      if (changed((value) => value.mosqueRadius))
        _preferences.setInt(_mosqueRadiusKey, settings.mosqueRadius),
      if (changed((value) => value.toolsFeaturesOpen))
        _preferences.setBool(_toolsFeaturesOpenKey, settings.toolsFeaturesOpen),
      if (changed((value) => value.tafsirBook))
        _preferences.setString(_tafsirBookKey, settings.tafsirBook),
      if (changed((value) => value.readerPageLayout))
        _preferences.setString(
          _readerPageLayoutKey,
          settings.readerPageLayout.name,
        ),
      if (changed((value) => value.surahFrame))
        _preferences.setString(_surahFrameKey, settings.surahFrame.name),
    ]);
  }
}
