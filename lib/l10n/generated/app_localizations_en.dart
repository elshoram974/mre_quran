// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Mushafi';

  @override
  String get reader => 'Mushaf';

  @override
  String get prayerTab => 'Adhan';

  @override
  String get listenTab => 'Listen';

  @override
  String get bookmarks => 'Bookmarks';

  @override
  String get settings => 'Settings';

  @override
  String get search => 'Search';

  @override
  String get noBookmarksTitle => 'No bookmarks yet';

  @override
  String get noBookmarksBody =>
      'Press and hold an ayah in the Mushaf to bookmark it.';

  @override
  String get appearance => 'Appearance';

  @override
  String get theme => 'Theme';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Cream';

  @override
  String get themeDark => 'Navy';

  @override
  String get themeSepia => 'Sepia';

  @override
  String get themeWhite => 'White';

  @override
  String get themeGreen => 'Green';

  @override
  String get themeBlack => 'Black';

  @override
  String get pageTheme => 'Page colour';

  @override
  String get accentColor => 'Accent colour';

  @override
  String get accentColorHint => 'For ayah numbers, highlights, and buttons';

  @override
  String get accentGold => 'Gold';

  @override
  String get accentEmerald => 'Emerald';

  @override
  String get accentTeal => 'Teal';

  @override
  String get accentBlue => 'Blue';

  @override
  String get accentIndigo => 'Indigo';

  @override
  String get accentRose => 'Rose';

  @override
  String get accentCrimson => 'Crimson';

  @override
  String get accentBrown => 'Brown';

  @override
  String get language => 'Language';

  @override
  String get languageArabic => 'Arabic';

  @override
  String get languageEnglish => 'English';

  @override
  String get reduceMotion => 'Reduce motion';

  @override
  String get reduceMotionDescription => 'Keep interface motion minimal.';

  @override
  String get arabicDigits => 'Arabic-Indic digits';

  @override
  String get arabicDigitsDescription =>
      'Use Arabic-Indic digits wherever Arabic is shown, in the app and its widgets. English always uses Western digits.';

  @override
  String get privacy => 'Privacy';

  @override
  String get privacyPolicy => 'Privacy policy';

  @override
  String get privacyPolicyDescription =>
      'What the app keeps, what it sends, and why';

  @override
  String get crashReports => 'Crash reports';

  @override
  String get crashReportsDescription =>
      'Technical crash reports, with none of your personal data, are sent so we can fix bugs quickly. You can turn them off.';

  @override
  String get pushAnnouncements => 'App news notifications';

  @override
  String get pushAnnouncementsDescription =>
      'Occasional notices about the app and special days; prayer and adhkar alerts are not affected. Shown only while notifications are allowed.';

  @override
  String get pushChannelName => 'App news';

  @override
  String get retry => 'Retry';

  @override
  String get settingsLoadError => 'Could not load settings. Try again.';

  @override
  String get contactUs => 'Contact us';

  @override
  String get contactWhatsApp => 'WhatsApp';

  @override
  String get contactEmail => 'Email';

  @override
  String get contactFailed => 'Nothing on this device can open that.';

  @override
  String appVersion(String app, String version) {
    return '$app · Version $version';
  }

  @override
  String get hintNever => 'Don\'t remind me again';

  @override
  String get hintLater => 'Later';

  @override
  String get hintPermissionsTitle => 'We will ask for two permissions';

  @override
  String get hintPermissionsBody =>
      'Prayer alerts need notification permission and a location. You can choose approximate or precise location, or select a place on the map. Times are calculated on your device.';

  @override
  String get hintPermissionsAction => 'Continue';

  @override
  String get notificationsOffNote =>
      'Notifications are off for this app, so what you have switched on will not arrive.';

  @override
  String get notificationsAllow => 'Allow notifications';

  @override
  String get notificationsOpenSettings => 'Open app settings';

  @override
  String get hintAlertsTitle => 'Alerts at prayer time';

  @override
  String get hintAlertsBody =>
      'To alert you at each prayer we need notification permission. You can turn any prayer off with the bell beside it.';

  @override
  String get hintAlertsAction => 'Turn on alerts';

  @override
  String get hintTryAdhanTitle => 'Try the adhan now';

  @override
  String get hintTryAdhanBody =>
      'Hear the alert as it will come at prayer time, and check that the sound is loud enough, before the first prayer.';

  @override
  String get hintTryAdhanAction => 'Try it now';

  @override
  String get hintWidgetsTitle => 'Prayer times on your home screen';

  @override
  String get hintWidgetsBody =>
      'Put the prayer times, a tasbih or a dhikr on your home screen, to see them without opening the app.';

  @override
  String get hintWidgetsAction => 'Choose a widget';

  @override
  String get hintWidgetsManual =>
      'Touch and hold the home screen, tap Widgets, and search for Mushafi.';

  @override
  String get widgetsTitle => 'Home-screen widgets';

  @override
  String get widgetsIntro =>
      'See prayer times, count tasbih and follow your adhkar from the home screen.';

  @override
  String get widgetsPreviewHint =>
      'Previews show the default design. Your choices apply to the widgets on your home screen.';

  @override
  String get widgetAppearance => 'Widget colours';

  @override
  String get widgetDefaultStyle => 'Original widget colours';

  @override
  String get widgetStyleSaveFailed =>
      'Could not save the widget colour. Try again.';

  @override
  String get widgetSizeSmall => 'Minimum Android size: two columns by one row.';

  @override
  String get widgetSizeTall =>
      'Recommended Android size: two columns by two rows; resizable.';

  @override
  String get widgetSizeWide =>
      'Minimum Android size: three columns by two rows.';

  @override
  String get widgetIosTasbihHint =>
      'Counting in the widget requires iOS 17 or later.';

  @override
  String get widgetsAdd => 'Add';

  @override
  String get widgetsAddAsked =>
      'Confirm on the screen that appears to place the widget.';

  @override
  String get widgetsStepsIos =>
      'To add a widget: touch and hold an empty spot on the home screen, tap + at the top, search for Mushafi, choose the widget and its size, then tap Add Widget.';

  @override
  String get widgetPrayerCard => 'Prayer card';

  @override
  String get widgetPrayerCardDescription =>
      'The next prayer and countdown, today\'s prayers, sunrise and date.';

  @override
  String get widgetNextPrayer => 'Next prayer';

  @override
  String get widgetNextPrayerDescription =>
      'The next prayer, its time and how long until it.';

  @override
  String get widgetPrayerSchedule => 'Today\'s prayer times';

  @override
  String get widgetPrayerScheduleDescription =>
      'Today\'s prayers, sunrise and the time until the next prayer. Smaller sizes show upcoming prayers. When the time needs refreshing, tap to update, then tap to open prayer times.';

  @override
  String get widgetScheduleSettings => 'Prayer times widget settings';

  @override
  String get widgetScheduleSettingsHint =>
      'Applies to all copies of the prayer times widget. Content adapts to the available space.';

  @override
  String get widgetScheduleLayout => 'Times shown';

  @override
  String get widgetScheduleAll => 'Full schedule';

  @override
  String get widgetScheduleUpcoming => 'Next three prayers';

  @override
  String get widgetScheduleSunrise => 'Show sunrise';

  @override
  String get widgetScheduleSunriseHint =>
      'Sunrise is shown in the full daily schedule.';

  @override
  String get widgetScheduleDate => 'Show Gregorian and Hijri dates';

  @override
  String get widgetScheduleCountdown => 'Time until the next prayer';

  @override
  String get widgetScheduleLargeText => 'Larger text';

  @override
  String get widgetScheduleLargeTextHint =>
      'Fewer prayers may be shown when space is limited.';

  @override
  String get widgetScheduleSaveFailed =>
      'Could not save widget settings. Try again.';

  @override
  String get widgetPreviewAdhkarTitle => 'Morning adhkar';

  @override
  String get widgetsGeneral => 'Settings for all widgets';

  @override
  String get widgetsEach => 'Each widget and its settings';

  @override
  String get widgetLanguage => 'Widgets language';

  @override
  String get widgetLanguageSameAsApp => 'Same as the app';

  @override
  String get widgetLanguageHint =>
      'Changes the widgets\' words, dates and clock, and updates them on the home screen at once.';

  @override
  String get widgetTasbih => 'Tasbih';

  @override
  String get widgetTasbihReset => 'Reset';

  @override
  String get widgetTasbihCount => 'Add one to the tasbih count';

  @override
  String get widgetTasbihDescription =>
      'Tap the number to add one, or reset to start again.';

  @override
  String get widgetDhikr => 'Suggested dhikr';

  @override
  String get widgetDhikrDescription =>
      'A suggested adhkar list and your progress; tap to open it.';

  @override
  String get printedReminderTitle => 'The printed Mushaf is saved page by page';

  @override
  String printedReminderBody(String name, String size) {
    return 'Every page you open while online is saved on your phone, and opens later without the internet. A page not saved cannot show printed offline: the typeset text takes its place. Download the whole $name reading ($size MB) to keep it printed always.';
  }

  @override
  String printedReminderBodyOther(String name, String size) {
    return 'Every page you open while online is saved on your phone, and opens later without the internet. A page not saved does not show offline. Download the whole $name reading ($size MB) to open all of it at any time.';
  }

  @override
  String get printedReminderNoInternet =>
      'There is no internet now: tap «Download the reading»; your request is kept and tried again once there is internet.';

  @override
  String get packQueued =>
      'There is no internet now. Your request is saved and will be tried again once there is internet.';

  @override
  String get packWaitingState => 'Request saved · waiting for the internet';

  @override
  String get printedVsTyped =>
      'The printed Mushaf looks like the real Mushaf. The typeset text does not: its lines break differently, and the end of each page does not reach the full width of the page.';

  @override
  String get printedDownload => 'Download the reading';

  @override
  String get printedWarningTitle =>
      'Without the download, not all of it works offline';

  @override
  String get printedWarningBody =>
      'Offline, only the pages you opened while online will show printed. At any other the Mushaf turns to the typeset text, unless you download the reading.';

  @override
  String get printedWarningBodyOther =>
      'Offline, only the pages you opened while online will show. The others do not show until the internet is back, unless you download the reading.';

  @override
  String get printedWarningContinue => 'Continue without it';

  @override
  String get licencesTitle => 'Licences and sources';

  @override
  String get licencesTileHint =>
      'Where every text, page, sound and font comes from, and under what licence';

  @override
  String get licencesLegend =>
      'A tag names a source\'s open licence, or «Publisher\'s terms» for what its publisher allows in digital use with credit.';

  @override
  String get licenceOpen => 'Open licence';

  @override
  String get licencePublisher => 'Publisher\'s terms';

  @override
  String get licencePublicDomain => 'Public domain';

  @override
  String get creditsLibraries => 'Licences of the software libraries';

  @override
  String get creditsIcons =>
      'Icons: Material Icons by Google (Apache License 2.0). The app icon and the launch star are the app\'s own design.';

  @override
  String get creditsPrayer =>
      'Times are worked out on your device with the adhan library (MIT licence), and the Hijri date with the hijri library (BSD licence). Places are searched with Google Maps where it runs, and with OpenStreetMap data (© OpenStreetMap contributors, ODbL) through Photon by komoot. A place is named by Google Maps and by OpenStreetMap\'s Nominatim, and by your device\'s own service when neither can answer. The map is Google Maps, or OpenStreetMap where Google Maps cannot run. The nearest mosques come from OpenStreetMap, and from Google Maps too where it is available. Your location is never sent to any server of ours.';

  @override
  String get creditsMagneticModel =>
      'True north on the Qibla compass comes from the World Magnetic Model 2025, made by NOAA\'s National Centers for Environmental Information and the British Geological Survey, https://www.ncei.noaa.gov/products/world-magnetic-model. Its coefficients are bundled as published and verified by checksum. They are United States Government material, in the public domain and not subject to copyright protection.';

  @override
  String creditsAudioVoicePlain(String title, String credit, String source) {
    return '$title: $credit. Source: $source.';
  }

  @override
  String creditsAudioVoice(
    String title,
    String credit,
    String source,
    String license,
  ) {
    return '$title: $credit. Source: $source. Licence: $license.';
  }

  @override
  String get creditsAudioDuaShaarawy =>
      'The dua after the adhan by Sheikh Muhammad Metwalli Al-Shaarawy: archive.org (Sheikh Al-Shaarawy\'s duas, first file).';

  @override
  String get creditsAudioIntro =>
      'The recordings come from the Internet Archive (archive.org) and the abodehq/Athan-MP3 repository on GitHub, cleaned (silence removed, loudness evened) without changing the recitation.';

  @override
  String get creditsAudioFailed => 'The list of recordings could not be read.';

  @override
  String get creditsRiwayat =>
      'Texts and fonts of the readings of Warsh, Qalun, Al-Duri and Shu\'bah: King Fahd Glorious Quran Printing Complex (its developer files, https://qurancomplex.gov.sa), version 2.1 for Warsh and Qalun and 2.0 for Al-Duri and Shu\'bah. Bundled unchanged and checked by checksum. The Complex offers them for digital use with credit; all rights remain with it.';

  @override
  String get sourcesDesign => 'Fonts and icons';

  @override
  String get sourcesPrayer => 'Prayer times and the Qibla';

  @override
  String get sourcesAudio => 'Adhan and dua recordings';

  @override
  String get sourcesRecitation => 'Recitations';

  @override
  String get creditsRecitation =>
      'The recitations of Hafs and of Warsh: EveryAyah (everyayah.com), one recording for each ayah. The recitations of Shu\'bah, Qalun and Al-Duri: mp3quran.net (https://mp3quran.net), one recording for each surah, with the time at which each ayah begins, which the app adjusted to the pauses of the recitation without changing the sound.';

  @override
  String get creditsVideoFonts =>
      'Fonts for writing on videos: Cairo, Amiri, Reem Kufi, Aref Ruqaa, Lalezar, Marhey, El Messiri, Rakkas and Lateef, from Google Fonts.';

  @override
  String get creditsVideo =>
      'Ayah videos: word timings from the quran-align project (CC BY 4.0, converted). Scenes and sounds of nature: National Park Service, public domain.';

  @override
  String get sourcesAdhkar => 'Adhkar and duas';

  @override
  String get sourcesMushaf => 'Printed Mushaf and the readings';

  @override
  String get sourcesQuran => 'The Quran';

  @override
  String get sourcesIntro =>
      'Every text, font, page and sound in the app, and where it comes from. Every file is checked against its checksum before it is used.';

  @override
  String get creditsTanzil =>
      'Quran text and index data (surahs, juz, page starts): Tanzil Project, CC BY 3.0, https://tanzil.net. The files are bundled unmodified, with their copyright notice, and verified by checksum.';

  @override
  String get creditsImages =>
      'Printed Mushaf pages: artwork from the digital Madinah Mushaf (Hafs, 1441 AH) of the King Fahd Glorious Quran Printing Complex, https://qurancomplex.gov.sa; all rights remain with the Complex. Vector pages and ayah positions: the Quran.ws project (quran-svg), CC BY 4.0, https://quran.ws. Every page was compared with the Complex\'s master file, and the Complex\'s source files are kept with them, at https://github.com/elshoram974/mre_quran_mushaf. Pages are downloaded when needed, and every file is verified by checksum before it is shown.';

  @override
  String get done => 'Done';

  @override
  String get exitTitle => 'Close the app?';

  @override
  String get exitBody =>
      'Your place in the Mushaf and today\'s adhkar are saved.';

  @override
  String get exitStay => 'Stay';

  @override
  String get exitClose => 'Close';

  @override
  String get back => 'Back';

  @override
  String get loading => 'Loading…';

  @override
  String get searchOptions => 'Search options';

  @override
  String get noResults => 'No results found';

  @override
  String get selectOption => 'Select';

  @override
  String get tools => 'Tools';

  @override
  String get toolsPrayer => 'Prayer guide';

  @override
  String get toolsAdhkar => 'Adhkar';

  @override
  String get toolsDuas => 'Duas';

  @override
  String get toolsSearchHint => 'Search the adhkar, duas, and prayer';

  @override
  String get toolsSearchPrompt =>
      'Type a name, or words from a dhikr, a dua, or the prayer guide.';

  @override
  String get adhkarSuggested => 'Suggested now';

  @override
  String get adhkarSearchHint => 'Search adhkar by name or words';

  @override
  String get adhkarSearchPrompt =>
      'Type a name, like \"sleep\", or words from a dhikr.';

  @override
  String get duasSearchHint => 'Search duas by name or words';

  @override
  String get duasSearchPrompt =>
      'Type a name, like \"travel\", or words from a dua.';

  @override
  String get adhkarFavorites => 'Favourites';

  @override
  String get adhkarSections => 'Sections';

  @override
  String get adhkarFavoriteEntries => 'Favourite adhkar and duas';

  @override
  String adhkarFavoriteCount(int count, String number) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$number adhkar and duas',
      one: '1 dhikr or dua',
    );
    return '$_temp0';
  }

  @override
  String get adhkarFavoriteNone => 'No favourites yet';

  @override
  String get adhkarFavoriteNoneHint =>
      'Press the star at any dhikr or dua to find it here.';

  @override
  String get adhkarFavoriteAdd => 'Add to favourites';

  @override
  String get adhkarFavoriteRemove => 'Remove from favourites';

  @override
  String adhkarListCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted lists',
      one: '$formatted list',
    );
    return '$_temp0';
  }

  @override
  String get weeklyReminders => 'Weekly reminders';

  @override
  String weeklyReminderWhen(String day, String time) {
    return 'Every $day · $time';
  }

  @override
  String get adhkarPrayerSection => 'After each prayer';

  @override
  String get adhkarPrayerSwitch => 'Remind me after each prayer';

  @override
  String get adhkarPrayerSwitchHint =>
      'Prayer times are worked out on your phone from your saved place.';

  @override
  String get adhkarPrayerMethod => 'Calculation method';

  @override
  String get adhkarPrayerAfter => 'Reminder after the prayer';

  @override
  String get adhkarPrayerAfterAuto => 'After the iqama and the prayer, about';

  @override
  String get adhkarPrayerAfterAutoHint =>
      'Counts your iqama if you set it, otherwise a typical mosque, plus the length of the prayer. Choose a number of minutes to set it yourself.';

  @override
  String adhkarPrayerAfterAutoRow(String minutes) {
    return 'About $minutes minutes after the adhan';
  }

  @override
  String adhkarPrayerMinutes(String minutes) {
    return '$minutes minutes';
  }

  @override
  String reminderDelayMinutes(int count, String number) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$number minutes',
      one: '1 minute',
    );
    return '$_temp0';
  }

  @override
  String reminderAtPrayer(String prayer) {
    return 'At $prayer';
  }

  @override
  String reminderAfterPrayer(String prayer, String delay) {
    return '$delay after $prayer';
  }

  @override
  String reminderBeforePrayer(String prayer, String delay) {
    return '$delay before $prayer';
  }

  @override
  String reminderTimingDefault(String timing) {
    return '$timing · default';
  }

  @override
  String get reminderOffsetAt => 'At the prayer';

  @override
  String reminderOffsetAfter(String delay) {
    return '$delay after';
  }

  @override
  String reminderOffsetBefore(String delay) {
    return '$delay before';
  }

  @override
  String get reminderModeLabel => 'When it comes';

  @override
  String get reminderModePrayer => 'Tied to a prayer';

  @override
  String get reminderModeFixed => 'At a fixed time';

  @override
  String get reminderPrayerLabel => 'Prayer';

  @override
  String get reminderOffsetLabel => 'Time from the prayer';

  @override
  String get adhkarLocationDenied =>
      'Location is off for this app, so prayer times cannot be worked out. Allow it in the system settings.';

  @override
  String get adhkarPrayerReminderTitle => 'Time for adhkar after prayer';

  @override
  String adhkarPrayerReminderBody(String prayer) {
    return 'After the $prayer prayer. Tap to read.';
  }

  @override
  String get prayerFajr => 'Fajr';

  @override
  String get prayerDhuhr => 'Dhuhr';

  @override
  String get prayerAsr => 'Asr';

  @override
  String get prayerMaghrib => 'Maghrib';

  @override
  String get prayerIsha => 'Isha';

  @override
  String get methodEgyptian => 'Egyptian General Authority of Survey';

  @override
  String get methodMuslimWorldLeague => 'Muslim World League';

  @override
  String get methodUmmAlQura => 'Umm al-Qura, Makkah';

  @override
  String get methodKarachi => 'University of Islamic Sciences, Karachi';

  @override
  String get methodNorthAmerica => 'Islamic Society of North America';

  @override
  String get methodDubai => 'Dubai';

  @override
  String get methodKuwait => 'Kuwait';

  @override
  String get methodQatar => 'Qatar';

  @override
  String get methodTurkey => 'Turkey (Diyanet)';

  @override
  String get methodSingapore => 'Singapore';

  @override
  String get prayerTimesTitle => 'Prayer times';

  @override
  String get prayerCalendarTitle => 'Prayer calendar';

  @override
  String get prayerCalendarTileSubtitle =>
      'The times for every day of the Hijri month';

  @override
  String get calendarToday => 'Today';

  @override
  String get calendarPreviousMonth => 'Previous month';

  @override
  String get calendarNextMonth => 'Next month';

  @override
  String get calendarGoTo => 'Go to date';

  @override
  String get calendarHijri => 'Hijri';

  @override
  String get calendarGregorian => 'Gregorian';

  @override
  String get calendarMonth => 'Month';

  @override
  String get calendarYear => 'Year';

  @override
  String get calendarShowDay => 'Show this day\'s times';

  @override
  String get calendarChosen => 'Chosen';

  @override
  String get prayerSunrise => 'Sunrise';

  @override
  String get prayerNext => 'Next prayer';

  @override
  String get prayerTimeLeft => 'left';

  @override
  String get prayerFajrEnds => 'Fajr\'s time ends';

  @override
  String prayerThenIn(String prayer, String left, String time) {
    return '$prayer in $left ($time)';
  }

  @override
  String prayerMidnightIn(String left, String time) {
    return 'Middle of the night in $left ($time)';
  }

  @override
  String prayerLastThirdIn(String left, String time) {
    return 'Last third of the night in $left ($time)';
  }

  @override
  String prayerMidnightPassed(String time) {
    return 'The middle of the night was at $time';
  }

  @override
  String prayerLastThirdBegun(String time) {
    return 'The last third of the night began at $time and runs until Fajr';
  }

  @override
  String prayerIn(String duration) {
    return 'in $duration';
  }

  @override
  String prayerDuration(String hours, String minutes) {
    return '$hours h $minutes min';
  }

  @override
  String prayerDurationMinutes(String minutes) {
    return '$minutes min';
  }

  @override
  String get qiblaNoPlaceTitle => 'Find the Qibla';

  @override
  String get qiblaNoPlaceBody =>
      'Use your location, or set it on the map, to see the Qibla from where you are. It is worked out on your phone.';

  @override
  String get calendarNoPlaceTitle => 'Prayer calendar';

  @override
  String get calendarNoPlaceBody =>
      'Use your location, or set it on the map, to see the times of every day of the month.';

  @override
  String get prayerNoPlaceTitle => 'Find prayer times';

  @override
  String get prayerNoPlaceBody =>
      'Choose approximate or precise location, or select a place on the map. Times are calculated on your phone.';

  @override
  String get prayerLoadError => 'The prayer times could not be loaded.';

  @override
  String get prayerLoadErrorBody =>
      'Something went wrong while reading them. Try again.';

  @override
  String get prayerLocate => 'Use my location';

  @override
  String get prayerUpdateLocation => 'Update my location';

  @override
  String get prayerLocating => 'Finding your location…';

  @override
  String get prayerChooseMap => 'Choose a place on the map';

  @override
  String get prayerChooseMapHint =>
      'Set the place of your prayer times and adhan on the map';

  @override
  String get prayerMapTitle => 'Choose your place';

  @override
  String get prayerMapHint =>
      'Move the map until the tip of the pin points at your place';

  @override
  String get prayerMapNameFailed =>
      'Couldn\'t find the name of this place. You can still use this point.';

  @override
  String get prayerMapOnline => 'The map and search need the internet.';

  @override
  String get prayerMapNoPlace => 'No place chosen yet';

  @override
  String get prayerMapNaming => 'Finding the place\'s name…';

  @override
  String get prayerMapCurrentLocation => 'Use my current location';

  @override
  String get prayerMapSearchHint => 'Search for a city or address';

  @override
  String get prayerMapSearch => 'Search for a place';

  @override
  String get prayerMapNoResults => 'No place matched that name.';

  @override
  String get placeSearching => 'Searching…';

  @override
  String get placeSearchFailed =>
      'Couldn\'t search. Check your internet connection.';

  @override
  String get mapCreditTooltip => 'About the map data';

  @override
  String get mapZoomIn => 'Zoom in';

  @override
  String get mapZoomOut => 'Zoom out';

  @override
  String get prayerLocationUnavailable =>
      'Could not find your location. Check location services and permission, or choose a place on the map.';

  @override
  String get prayerMapSave => 'Use this place';

  @override
  String get prayerMapSaving => 'Saving…';

  @override
  String get locationOffMessage =>
      'Location is switched off on your phone. Turn it on, then come back here.';

  @override
  String get locationOffAction => 'Turn on location';

  @override
  String get locationDeniedMessage =>
      'The app needs your OK to know where you are. Press the button again and choose “Allow”.';

  @override
  String get locationBlockedMessage =>
      'Location is blocked for this app. Open settings and allow it.';

  @override
  String get locationBlockedAction => 'Open settings';

  @override
  String get locationNoFixMessage =>
      'Your phone could not find where you are just now. Try again in the open or near a window, or choose a place on the map.';

  @override
  String prayerPlaceLine(String latitude, String longitude) {
    return 'Coordinates: $latitude, $longitude';
  }

  @override
  String prayerEstimatedNotice(String latitude) {
    return 'The sun does not rise or set at your place today, so these times are worked out for latitude $latitude with your longitude.';
  }

  @override
  String get prayerMethodAuto => 'Automatic for your place';

  @override
  String prayerMethodAutoWith(String method) {
    return 'Automatic: $method';
  }

  @override
  String get prayerAlertsAll => 'Alert for all five';

  @override
  String get prayerAlertsHint =>
      'A notification when the time comes. With the Adhan settings on, the adhan plays by itself; otherwise it uses your phone\'s notification sound.';

  @override
  String prayerAlertOnFor(String prayer) {
    return '$prayer alert on';
  }

  @override
  String prayerAlertOffFor(String prayer) {
    return '$prayer alert off';
  }

  @override
  String get prayerExactNote =>
      'Android may delay the alert, sometimes by a long while, unless exact alarms are allowed.';

  @override
  String get prayerExactAllow => 'Allow exact timing';

  @override
  String prayerAlertTitle(String prayer) {
    return 'Time for the $prayer prayer';
  }

  @override
  String get prayerAlertBody => 'Tap to see the prayer times.';

  @override
  String get prayerHadithSwitch => 'A hadith about the prayer';

  @override
  String get prayerHadithHint =>
      'A hadith from al-Bukhari or Muslim where it can be acted on: about wudu and going to the mosque in the reminder before a prayer, about praying at the adhan, and about the dhikr in the reminder after it.';

  @override
  String prayerHadithNarrator(String name) {
    return 'Narrated by $name';
  }

  @override
  String prayerHadithSource(String books) {
    return 'Recorded by $books';
  }

  @override
  String prayerHadithBukhari(String number) {
    return 'al-Bukhari ($number)';
  }

  @override
  String prayerHadithMuslim(String number) {
    return 'Muslim ($number)';
  }

  @override
  String prayerHadithTwoBooks(String first, String second) {
    return '$first and $second';
  }

  @override
  String get prayerHadithPageTitle => 'A hadith about the prayer';

  @override
  String get prayerHadithCopy => 'Copy the hadith';

  @override
  String get prayerHadithMissing => 'This hadith is not in the list.';

  @override
  String get sunnahBeforeFajr =>
      'Sunnah of Fajr: two rak\'ahs before the obligatory prayer, «better than the world and all it holds».';

  @override
  String get sunnahBeforeDhuhr =>
      'Sunnah before Dhuhr: four rak\'ahs before the obligatory prayer.';

  @override
  String get sunnahAfterDhuhr =>
      'Sunnah after Dhuhr: two rak\'ahs after the obligatory prayer.';

  @override
  String get sunnahAfterMaghrib =>
      'Sunnah after Maghrib: two rak\'ahs after the obligatory prayer.';

  @override
  String get sunnahAfterIsha =>
      'Sunnah after Isha: two rak\'ahs after the obligatory prayer.';

  @override
  String get sunnahAfterJumuah =>
      'Sunnah after Jumu\'ah: four rak\'ahs in the mosque, or two at home.';

  @override
  String get prayerRenewTitle => 'Open the app to keep the prayer alerts';

  @override
  String get prayerRenewBody =>
      'This is the last alert planned. Open the app to plan the coming days.';

  @override
  String get eidFitr => 'Eid al-Fitr';

  @override
  String get eidAdha => 'Eid al-Adha';

  @override
  String eidPrayerName(String eid) {
    return '$eid prayer';
  }

  @override
  String eidPrayerAbout(String time) {
    return 'About $time';
  }

  @override
  String eidMorningBody(String eid, String time) {
    return 'Today is $eid: the Eid prayer begins once the sun has risen, about $time, and mosques differ in its time. Saying the takbeer until the prayer is sunnah.';
  }

  @override
  String get takbeerFitrEve =>
      'Tonight is the eve of Eid al-Fitr: say the takbeer from sunset until the Eid prayer: «Allahu akbar, Allahu akbar, la ilaha illallah, wallahu akbar, Allahu akbar, wa lillahil-hamd».';

  @override
  String get takbeerAfterPrayer =>
      'The takbeer after the prayer, from Fajr of the day of Arafah to Asr of the last day of Tashreeq: «Allahu akbar, Allahu akbar, la ilaha illallah, wallahu akbar, Allahu akbar, wa lillahil-hamd».';

  @override
  String get takbeerTenDays =>
      'The ten days of Dhul-Hijjah, the best days of the year, have begun: say much takbeer, tahleel and tahmeed in them.';

  @override
  String get alarmsTitle => 'Prayer alarms';

  @override
  String get alarmsTileSubtitle =>
      'An alarm before or after any prayer, as long as you choose';

  @override
  String get alarmsIntro =>
      'The alarm rings like an alarm clock, the hours and minutes you choose before or after the prayer, and follows your place\'s prayer times every day: when the time moves, it moves too.';

  @override
  String get alarmsIosNote =>
      'On this iPhone (before iOS 26) the alarm does not ring like an alarm clock: it comes as a notification with sound that gets through Focus, planned only two days ahead. Open the app every day or two so it keeps coming.';

  @override
  String get alarmsEmpty => 'No alarms yet';

  @override
  String get alarmsEmptyHint =>
      'Add one to wake you before Fajr, or to remind you after Isha.';

  @override
  String get alarmAdd => 'Add an alarm';

  @override
  String get alarmNewTitle => 'New alarm';

  @override
  String get alarmEditTitle => 'Edit alarm';

  @override
  String get alarmPrayerField => 'Prayer';

  @override
  String get alarmBeforeOption => 'Before';

  @override
  String get alarmAfterOption => 'After';

  @override
  String get alarmLengthLabel => 'How long before or after?';

  @override
  String alarmHoursLine(String number) {
    return 'Hours: $number';
  }

  @override
  String alarmMinutesLine(String number) {
    return 'Minutes: $number';
  }

  @override
  String get alarmLess => 'Less';

  @override
  String get alarmMore => 'More';

  @override
  String get alarmDaysLabel => 'Days';

  @override
  String get alarmDaysHint => 'With none chosen it rings every day.';

  @override
  String get alarmEveryDay => 'Every day';

  @override
  String get alarmLabelField => 'Alarm name (optional)';

  @override
  String get alarmSave => 'Save alarm';

  @override
  String get alarmDelete => 'Delete alarm';

  @override
  String get alarmDeleteConfirm =>
      'This alarm is deleted and won\'t ring again.';

  @override
  String get alarmDeleteYes => 'Delete';

  @override
  String get alarmKeep => 'Keep';

  @override
  String alarmNextRing(String when) {
    return 'Next rings $when';
  }

  @override
  String alarmLimit(String count) {
    return 'You have the most alarms allowed ($count).';
  }

  @override
  String get alarmPermissionDenied =>
      'Notifications aren\'t allowed, so the alarm was saved off.';

  @override
  String get alarmNoPlace =>
      'Choose your place first, so the alarms\' times can be worked out.';

  @override
  String get alarmJumuahOnly => 'Rings on Fridays only.';

  @override
  String get alarmEidOnly => 'Rings on the two Eids only.';

  @override
  String get alarmStopTitle => 'Turn off the alarm';

  @override
  String get alarmStopOnce => 'The next ring only';

  @override
  String alarmStopOnceHint(String when) {
    return 'It will not ring $when, and rings as usual after that.';
  }

  @override
  String get alarmStopAlways => 'Turn it off altogether';

  @override
  String get alarmStopAlwaysHint => 'It stays off until you turn it on again.';

  @override
  String get alarmOff => 'Off';

  @override
  String get alarmAnchorEid => 'Eid prayer';

  @override
  String alarmBefore(String prayer, String length) {
    return '$length before $prayer';
  }

  @override
  String alarmAfter(String prayer, String length) {
    return '$length after $prayer';
  }

  @override
  String alarmAt(String prayer) {
    return 'At $prayer';
  }

  @override
  String get alarmAnd => ' and ';

  @override
  String hoursCount(int count, String number) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$number hours',
      one: '1 hour',
    );
    return '$_temp0';
  }

  @override
  String alarmRingBody(String prayer, String time) {
    return '$prayer $time';
  }

  @override
  String get alarmStop => 'Stop';

  @override
  String alarmSnoozeFor(String length) {
    return 'Snooze $length';
  }

  @override
  String alarmSnoozedUntil(String time) {
    return 'Snoozed. It rings again at $time';
  }

  @override
  String get alarmRingNow => 'Ring now';

  @override
  String get alarmSnoozeDismiss => 'Cancel snooze';

  @override
  String get alarmNotificationsOff =>
      'Notifications are off for the app, so a ringing alarm cannot show its screen or its Stop and Snooze buttons. Allow notifications.';

  @override
  String get alarmNotificationsAllow => 'Allow notifications';

  @override
  String get alarmExactOff =>
      'Without the exact alarms permission an alarm may ring late, possibly by a long while, and some phones only show a notification. Allow it so the alarm rings on the minute like your clock app.';

  @override
  String get alarmExactAllow => 'Allow exact alarms';

  @override
  String get alarmToneBeeps => 'Alarm beeps';

  @override
  String get alarmToneSoft => 'Soft tone';

  @override
  String get alarmToneFromFile => 'Choose a sound file';

  @override
  String get alarmToneFile => 'Sound file';

  @override
  String get alarmToneBad =>
      'That file cannot be played. Choose another sound.';

  @override
  String get alarmVolumeLabel => 'Alarm volume';

  @override
  String get alarmVolumeAsPhone => 'As the phone is';

  @override
  String alarmVolumePercent(String percent) {
    return '$percent%';
  }

  @override
  String get alarmRiseLabel => 'Sound rises';

  @override
  String get alarmRiseNone => 'Loud at once';

  @override
  String alarmRiseOver(String seconds) {
    return 'Rises over $seconds seconds';
  }

  @override
  String get alarmRingLengthLabel => 'Rings for, if unanswered';

  @override
  String get alarmReset => 'Restore the defaults';

  @override
  String get alarmTryNow => 'Try the alarm now';

  @override
  String get alarmTryTitle => 'Trying the alarm';

  @override
  String get alarmTryFailed => 'The trial could not start.';

  @override
  String get alarmToneLabel => 'Sound';

  @override
  String get alarmToneTakbir => 'Takbir (default)';

  @override
  String get alarmTonePhoneDefault => 'The phone\'s alarm sound';

  @override
  String get alarmTonePick => 'Choose from the phone\'s sounds';

  @override
  String get alarmTonePhoneUnnamed => 'A sound from the phone';

  @override
  String get alarmToneHint =>
      'The takbir is a voice without music. The phone\'s sounds are its alarm sounds and ringtones.';

  @override
  String get alarmToneListen => 'Listen';

  @override
  String get alarmToneStopListening => 'Stop';

  @override
  String get alarmOptionsTitle => 'Alarm settings';

  @override
  String get alarmOptionsHint => 'For every prayer alarm.';

  @override
  String get alarmSnoozeLength => 'Snooze length';

  @override
  String get alarmUpcomingLabel => 'Notice before an alarm';

  @override
  String get alarmUpcomingHint =>
      'A notice that the next alarm is coming, with no banner over the screen. It has a button to stop today\'s alarm only. To remove the notice and keep the alarm, use its hide button on Android, or swipe it away on iPhone. A tap opens the alarms page.';

  @override
  String get alarmUpcomingOff => 'Off';

  @override
  String get alarmUpcomingTitle => 'Upcoming alarm';

  @override
  String get alarmUpcomingSkip => 'Stop today\'s alarm';

  @override
  String get alarmUpcomingDismiss => 'Hide notice';

  @override
  String alarmUpcomingBody(String name, String time) {
    return '$name alarm at $time';
  }

  @override
  String alarmDismissed(String when) {
    return 'Dismissed: $when will not ring';
  }

  @override
  String get alarmTurnBackOn => 'Turn back on';

  @override
  String get alarmVolumeKeysLabel => 'Volume buttons while it rings';

  @override
  String get alarmVolumeKeysSnooze => 'Snooze';

  @override
  String get alarmVolumeKeysStop => 'Stop';

  @override
  String get alarmVolumeKeysNone => 'Change the volume';

  @override
  String get alarmVibrate => 'Vibrate';

  @override
  String get alarmVibrateHint => 'The phone vibrates while the alarm rings.';

  @override
  String get alarmFillScreenOff =>
      'A ringing alarm can\'t fill the screen, so it comes only as a notice. Allow it, to stop or snooze the alarm from a full screen, even on the lock screen.';

  @override
  String get alarmFillScreenAllow => 'Allow';

  @override
  String get alarmChannelName => 'Prayer alarms';

  @override
  String get updateRequiredTitle => 'Update required';

  @override
  String get updateRequiredBody =>
      'This version of the app is no longer supported. Update it from the store to go on.';

  @override
  String updateRequiredByHand(String app) {
    return 'This version of the app is no longer supported. Open the app store on your phone, search for $app, and tap Update.';
  }

  @override
  String get updateAvailableTitle => 'A new update';

  @override
  String get updateAvailableBody =>
      'A newer version of the app is in the store.';

  @override
  String get updateNow => 'Update';

  @override
  String get updateLater => 'Later';

  @override
  String get prayerChannelName => 'Prayer time alerts';

  @override
  String get prayerJumuah => 'Jumu\'ah';

  @override
  String get prayerGuideSearchHint => 'Search the prayer guide';

  @override
  String get prayerGuideSearchPrompt =>
      'Type a prayer\'s name, like \"Witr\", or words from the guide.';

  @override
  String get prayerGuideCompare => 'The five prayers at a glance';

  @override
  String get prayerGuideCompareHint =>
      'Rak\'at, aloud or silent, and the Sunnahs before and after';

  @override
  String get prayerGuideColumnPrayer => 'Prayer';

  @override
  String get prayerGuideColumnRakat => 'Rak\'at';

  @override
  String get prayerGuideColumnRecitation => 'Recitation';

  @override
  String get prayerGuideColumnBefore => 'Sunnah before';

  @override
  String get prayerGuideColumnAfter => 'Sunnah after';

  @override
  String get prayerGuideAloud => 'Aloud';

  @override
  String get prayerGuideSilent => 'Silent';

  @override
  String get prayerGuideAloudFirstTwo => 'Aloud in the first two';

  @override
  String get prayerGuideConfirmed => 'confirmed';

  @override
  String get prayerGuideOptional => 'not confirmed';

  @override
  String get prayerGuideNone => 'None';

  @override
  String prayerGuideCountOr(String first, String second) {
    return '$first or $second';
  }

  @override
  String get prayerGuideRowHint => 'Tap a prayer to read about it.';

  @override
  String get prayerGuideNotes => 'Notes';

  @override
  String get prayerGuideEvidence => 'Evidence';

  @override
  String get prayerGuideRelated => 'Related adhkar and duas';

  @override
  String get prayerGuideLoadError =>
      'Could not load the prayer guide. Try again.';

  @override
  String get prayerGuideAbout =>
      'Written for the app from the Quran and authentic hadith. Every topic lists its evidence and says where the schools of law differ. The explanations are in Arabic.';

  @override
  String get prayerGuideStartHere => 'Start here';

  @override
  String get prayerGuideStepByStep => 'Go step by step';

  @override
  String get prayerGuideNextTopic => 'Next topic';

  @override
  String prayerGuideEvidenceCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted sources from the Quran and Sunnah',
      one: '1 source from the Quran and Sunnah',
    );
    return '$_temp0';
  }

  @override
  String prayerSoonTitle(String prayer) {
    return '$prayer is near';
  }

  @override
  String prayerSoonBody(int count, String number) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$number minutes to the adhan',
      one: '1 minute to the adhan',
    );
    return '$_temp0';
  }

  @override
  String prayerSoonChannelNamed(String prayer) {
    return 'Before the prayer · $prayer';
  }

  @override
  String get prayerSoonSwitch => 'Reminder before the prayer';

  @override
  String get prayerSoonHint =>
      'A notification a while before the adhan, for the prayers whose alert is on.';

  @override
  String get prayerSoonMinutes => 'Before the adhan';

  @override
  String minutesCount(int count, String number) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$number minutes',
      one: '1 minute',
    );
    return '$_temp0';
  }

  @override
  String get qiblaTitle => 'Qibla';

  @override
  String get shortcutPrayer => 'Prayer times and adhan';

  @override
  String get shortcutReader => 'Continue reading';

  @override
  String get qiblaTileSubtitle => 'A compass that points to the Kaaba';

  @override
  String qiblaDirectionLine(String degrees, String direction) {
    return 'Qibla: $degrees° · $direction';
  }

  @override
  String qiblaSemantics(String degrees, String direction) {
    return 'Qibla compass. The Qibla is $degrees degrees from north, towards the $direction.';
  }

  @override
  String get qiblaAligned => 'You are facing the Qibla';

  @override
  String qiblaTurnRight(String degrees) {
    return 'Turn right $degrees°';
  }

  @override
  String qiblaTurnLeft(String degrees) {
    return 'Turn left $degrees°';
  }

  @override
  String get qiblaHintFlat =>
      'Hold the phone flat, away from metal, speakers and magnetic cases.';

  @override
  String get qiblaLevel =>
      'The phone is level. Keep it away from metal, speakers and magnetic cases.';

  @override
  String get qiblaHoldFlat => 'Hold the phone flat to confirm the direction';

  @override
  String get qiblaUnconfirmed => 'The direction cannot be confirmed here';

  @override
  String get qiblaZoneCaution =>
      'You are near the magnetic pole, where a compass may be several degrees off. Check the direction against the sun or a map.';

  @override
  String get qiblaZoneBlackout =>
      'This close to the magnetic pole a compass does not work, and the dial cannot show the Qibla. Find north by the sun or on a map and turn by the angle above.';

  @override
  String get qiblaHintCalibrate =>
      'If the dial jumps, move the phone in a figure 8 to calibrate it.';

  @override
  String get adhanSuggestionTitle => 'Set up prayer alerts and adhan';

  @override
  String get adhanSuggestionBody =>
      'Choose your location and prayer alerts, then choose the adhan voice you prefer.';

  @override
  String get adhanSuggestionAction => 'Set up prayer times';

  @override
  String qiblaNoSensor(String degrees) {
    return 'This device has no compass sensor. The dial shows the Qibla measured from true north: find north by the sun or on a map, then turn by that angle. On a magnetic compass the Qibla is at $degrees°.';
  }

  @override
  String get placeNow => 'Where you are now';

  @override
  String get placeSaved => 'Last saved location';

  @override
  String get placePicked => 'A place you chose on the map';

  @override
  String get placeFromAdhan => 'Your prayer times location';

  @override
  String get placeFromQibla => 'Your Qibla page location';

  @override
  String get placeFromMosques => 'Your nearest mosque location';

  @override
  String placeAccuracy(String meters) {
    return 'Location accurate to about $meters m';
  }

  @override
  String placeTakenAt(String date, String time) {
    return 'Found on $date at $time';
  }

  @override
  String get placeOpenMap => 'Enlarge the map and choose a place';

  @override
  String get qiblaPlaceTitle => 'Qibla location';

  @override
  String get qiblaPlaceHint =>
      'Move the map until the tip of the pin points at where you are';

  @override
  String get qiblaPlaceMapNote =>
      'Only for the Qibla. The place of your prayer times stays as it is.';

  @override
  String get qiblaPlaceUse => 'Show the Qibla from here';

  @override
  String get qiblaNotHere =>
      'This direction is from a saved or chosen place, not from where you are now. Update your location for the right one.';

  @override
  String get qiblaUpdatePlace => 'Update my location';

  @override
  String get qiblaNearKaaba =>
      'You are very close to the Kaaba, where a small location error turns the direction. If you can see the Kaaba, face it.';

  @override
  String get qiblaPlaceNote =>
      'The direction is worked out on your phone; the small map comes from the map service.';

  @override
  String get compassNorth => 'north';

  @override
  String get compassNorthEast => 'north-east';

  @override
  String get compassEast => 'east';

  @override
  String get compassSouthEast => 'south-east';

  @override
  String get compassSouth => 'south';

  @override
  String get compassSouthWest => 'south-west';

  @override
  String get compassWest => 'west';

  @override
  String get compassNorthWest => 'north-west';

  @override
  String get compassLetterNorth => 'N';

  @override
  String get compassLetterEast => 'E';

  @override
  String get compassLetterSouth => 'S';

  @override
  String get compassLetterWest => 'W';

  @override
  String get hijriMonth1 => 'Muharram';

  @override
  String get hijriMonth2 => 'Safar';

  @override
  String get hijriMonth3 => 'Rabi\' al-Awwal';

  @override
  String get hijriMonth4 => 'Rabi\' al-Thani';

  @override
  String get hijriMonth5 => 'Jumada al-Awwal';

  @override
  String get hijriMonth6 => 'Jumada al-Thani';

  @override
  String get hijriMonth7 => 'Rajab';

  @override
  String get hijriMonth8 => 'Sha\'ban';

  @override
  String get hijriMonth9 => 'Ramadan';

  @override
  String get hijriMonth10 => 'Shawwal';

  @override
  String get hijriMonth11 => 'Dhu al-Qi\'dah';

  @override
  String get hijriMonth12 => 'Dhu al-Hijjah';

  @override
  String hijriDateLine(String day, String month, String year) {
    return '$day $month $year AH';
  }

  @override
  String hijriMonthYear(String month, String year) {
    return '$month $year AH';
  }

  @override
  String calendarSpan(String from, String to) {
    return '$from – $to';
  }

  @override
  String get prayerWidgetEmpty => 'Open Mushafi to refresh prayer times';

  @override
  String get adhanTitle => 'Adhan sound';

  @override
  String get adhanLoadError => 'The adhan settings could not be loaded.';

  @override
  String get adhanTileSubtitle => 'The voice and how the alert behaves';

  @override
  String get adhanSectionAlert => 'Alert';

  @override
  String get adhanPlaySwitch => 'Play the adhan at prayer time';

  @override
  String get adhanPlayHint =>
      'It starts by itself, with a notice that stays on screen until you stop it, like a call.';

  @override
  String get adhanFlipSwitch => 'Stop when the phone is turned face down';

  @override
  String get adhanFlipHint =>
      'Put the screen against the table to silence the adhan, and the voice of the iqama and prayer-soon notices too.';

  @override
  String get adhanVolumeKeysSwitch => 'Stop the adhan with the volume buttons';

  @override
  String get adhanVolumeKeysHint =>
      'A press of volume up or down stops the adhan and silences the voice of the iqama and prayer-soon notices, as it silences a ringing call.';

  @override
  String get adhanAnnounceSwitch => 'Announce the prayer before the adhan';

  @override
  String get adhanAnnounceHint =>
      '\"It is now time for the Dhuhr adhan\", then the adhan.';

  @override
  String get adhanDuaSwitch => 'Dua after the adhan';

  @override
  String get adhanDuaHint =>
      '\"O Allah, Lord of this perfect call…\" once the adhan ends.';

  @override
  String get adhanDuaShaarawy => 'Sheikh Muhammad Metwalli Al-Shaarawy';

  @override
  String get adhanDuaMishary => 'Sheikh Mishary Rashid Alafasy';

  @override
  String adhanDuaToDownload(String size) {
    return 'Downloaded when chosen ($size)';
  }

  @override
  String adhanDuaOnPhone(String size) {
    return 'On the phone ($size)';
  }

  @override
  String get adhanFajrVoices => 'Fajr adhan';

  @override
  String get adhanFajrVoicesHint =>
      'Fajr has its own adhan, with \"Prayer is better than sleep\".';

  @override
  String get adhanTest => 'Try the alert now';

  @override
  String get adhanTestHint => 'Plays the chosen voice and shows the notice.';

  @override
  String get adhanTestDenied =>
      'Notifications are off for this app, so the alert cannot be tried. Allow them in the system settings.';

  @override
  String get adhanTestTitle => 'Test: time for prayer';

  @override
  String get adhanTestBody =>
      'This is how the alert will look. Tap Stop to end it.';

  @override
  String get adhanVoices => 'Voices';

  @override
  String get adhanVoicesHint =>
      'Listen before you download. A downloaded voice works without internet.';

  @override
  String get adhanListen => 'Listen';

  @override
  String get adhanPreviewFailed =>
      'Could not play the preview. Check your connection, or download the voice to hear it from your phone.';

  @override
  String get adhanStopListening => 'Stop listening';

  @override
  String adhanDownload(String size) {
    return 'Download ($size)';
  }

  @override
  String adhanDownloading(String percent) {
    return 'Downloading $percent%';
  }

  @override
  String get adhanCancel => 'Cancel';

  @override
  String get adhanDelete => 'Delete download';

  @override
  String get adhanDeleteTitle => 'Delete this sound?';

  @override
  String get adhanDeleteMessage => 'It is removed from your phone.';

  @override
  String get adhanDeleteOwnMessage =>
      'The copy kept in the app is deleted. Your own file stays.';

  @override
  String get adhanUse => 'Use this voice';

  @override
  String get adhanInUse => 'In use';

  @override
  String get adhanBuiltIn => 'Built in';

  @override
  String adhanSizeMb(String size) {
    return '$size MB';
  }

  @override
  String get adhanInfo => 'About the recording';

  @override
  String adhanCreditLine(String credit) {
    return 'Credit: $credit';
  }

  @override
  String adhanLicenseLine(String license) {
    return 'Licence: $license';
  }

  @override
  String adhanSourceLine(String source) {
    return 'Source: $source';
  }

  @override
  String get adhanDownloadNetwork =>
      'Could not download. Check your connection and try again.';

  @override
  String get adhanDownloadIntegrity =>
      'The file was not what was expected, so it was not saved.';

  @override
  String get adhanDownloadBusy =>
      'The server is busy right now. Try again in a few minutes.';

  @override
  String get adhanCustomTitle => 'From your phone';

  @override
  String get adhanCustomHint =>
      'Pick an adhan recording you already have, such as the voice of a muezzin you love. It is copied into the app and stays on this phone. Use only recordings you have the right to use.';

  @override
  String get adhanCustomChoose => 'Choose a file';

  @override
  String get adhanCustomReplace => 'Choose another file';

  @override
  String adhanCustomTooLarge(String size) {
    return 'That file is too large. Pick one under $size MB.';
  }

  @override
  String get adhanUnsupported =>
      'On iPhone, the system lets no app start a long sound by itself. So the prayer-time alert rings with the first 30 seconds of the adhan (the Fajr adhan at Fajr), and it comes through Focus.';

  @override
  String get adhanStopAction => 'Stop the adhan';

  @override
  String get adhanWholeHint =>
      'On iPhone the notification plays only about 30 seconds. Tap it to hear the whole adhan and then the dua; with the app open, the whole adhan plays by itself.';

  @override
  String get adhanPlayingNow => 'The adhan is playing';

  @override
  String get adhanPlayingStopHint => 'Tap here to stop it';

  @override
  String get adhanChannelName => 'Adhan';

  @override
  String get settingsHaptics => 'Vibration';

  @override
  String get settingsHapticsHint =>
      'A light tick for each count, a firmer one when a dhikr is done.';

  @override
  String get settingsCountingSounds => 'Counting sounds';

  @override
  String get settingsCountingSoundsHint =>
      'A soft tap for each count of the adhkar, duas and tasbih, and a chime when one is done. Follows the phone\'s silent and touch-sound settings.';

  @override
  String get settingsWidgetSeconds => 'Seconds on the prayer widgets';

  @override
  String get settingsWidgetSecondsHint =>
      'The home-screen widgets count the time left to the second. This uses a little battery while they are on screen.';

  @override
  String adhkarOnlyAfter(String prayers) {
    return 'After $prayers only';
  }

  @override
  String adhkarAnd(String first, String second) {
    return '$first and $second';
  }

  @override
  String get listSeparator => ', ';

  @override
  String adhkarStep(String step, String total) {
    return 'Step $step of $total';
  }

  @override
  String get adhkarStepPrevious => 'Previous';

  @override
  String get adhkarStepNext => 'Next';

  @override
  String get adhkarShowList => 'Show as a list';

  @override
  String get settingsOfflineHint =>
      'Download Mushaf pages to read without internet';

  @override
  String get settingsRemindersHint => 'The adhkar, and Surat Al-Kahf on Friday';

  @override
  String get settingsGroupQuran => 'Mushaf and display';

  @override
  String get settingsGroupPrayer => 'Prayer';

  @override
  String get settingsGroupGeneral => 'General';

  @override
  String get settingsPrayerTimes => 'Times and alerts';

  @override
  String get settingsPrayerTimesHint =>
      'Location, calculation method and each prayer\'s alert';

  @override
  String get settingsViewHint =>
      'Colours, language, text size and how the Mushaf is shown';

  @override
  String get settingsFeel => 'Motion and touch';

  @override
  String get settingsPrivacyHint =>
      'Crash reports and the privacy policy, licences';

  @override
  String get settingsHapticsUnsupported => 'This device cannot vibrate.';

  @override
  String get adhkarResume => 'Pick up where you left off';

  @override
  String adhkarNext(String title) {
    return 'Next: $title';
  }

  @override
  String get adhkarStart => 'Start';

  @override
  String get adhkarContinue => 'Continue';

  @override
  String get adhkarDoneToday => 'Done today';

  @override
  String adhkarProgress(String done, String total) {
    return '$done of $total';
  }

  @override
  String adhkarCounterLabel(String done, String total) {
    return '$done of $total. Tap to count.';
  }

  @override
  String get adhkarUndo => 'Undo one';

  @override
  String get adhkarResetEntry => 'Restart this dhikr';

  @override
  String get adhkarEvidence => 'Evidence';

  @override
  String get adhkarSourceLabel => 'Source';

  @override
  String get adhkarQuranLabel => 'From the Quran';

  @override
  String get adhkarVirtueLabel => 'Virtue';

  @override
  String get adhkarForMan => 'Masculine';

  @override
  String get adhkarForWoman => 'Feminine';

  @override
  String get adhkarHadithLabel => 'The hadith';

  @override
  String get adhkarVocabularyLabel => 'Word meanings';

  @override
  String get adhkarCompleteTitle => 'May Allah accept from you';

  @override
  String adhkarCompleteBody(String title) {
    return 'You finished $title for today.';
  }

  @override
  String get adhkarRestart => 'Start over';

  @override
  String get adhkarFinish => 'Mark all as read';

  @override
  String get adhkarAllDoneToday => 'Today\'s adhkar are done';

  @override
  String get adhkarAllDoneHint =>
      'Nothing left to suggest now. Open the adhkar to read any list again.';

  @override
  String get adhkarLoadError => 'Could not load the adhkar. Try again.';

  @override
  String get adhkarReminders => 'Reminders';

  @override
  String get adhkarRemindersNone => 'No reminder is on';

  @override
  String adhkarRemindersSome(String count) {
    return '$count on';
  }

  @override
  String get adhkarReminderTime => 'Reminder time';

  @override
  String get adhkarReminderBody => 'Time for your adhkar. Tap to read.';

  @override
  String get adhkarReminderChannel => 'Adhkar reminders';

  @override
  String get adhkarPermissionDenied =>
      'Notifications are off for this app. Allow them in the system settings to get reminders.';

  @override
  String get creditsAdhkar =>
      'Adhkar and duas: morning and evening adhkar from the Seen Arabic database (MIT licence), https://github.com/Seen-Arabic/Morning-And-Evening-Adhkar-DB. The others are cut from the hadiths\' own text in the hadith-api editions (The Unlicense), https://github.com/fawazahmed0/hadith-api, with their references and Al-Albani\'s grading. The order of Hisn al-Muslim\'s chapters (Sa\'id al-Qahtani) comes from the rn0x/Adhkar-json index; its text is not copied. All bundled and checked by checksum.';

  @override
  String get startup => 'On launch';

  @override
  String get startupLastTab => 'Last tab';

  @override
  String get startupMushaf => 'Mushaf';

  @override
  String get quranIndex => 'Index';

  @override
  String get indexSurahs => 'Surahs';

  @override
  String get indexJuz => 'Juz';

  @override
  String get indexHizb => 'Hizb';

  @override
  String get indexSajda => 'Sajdas';

  @override
  String get pinchLandscapeHint => 'For bigger text, turn your phone sideways';

  @override
  String get pinchLandscapeAction => 'Rotate';

  @override
  String get pinchTextHint => 'For bigger text, show the page as text';

  @override
  String get pinchTextAction => 'Show text';

  @override
  String get indexSearchHint => 'Search by name or number';

  @override
  String get revelationMeccan => 'Meccan';

  @override
  String get revelationMedinan => 'Medinan';

  @override
  String get indexYouAreHere => 'You are here';

  @override
  String revelationOrderTag(String order) {
    return 'Revelation order $order';
  }

  @override
  String surahInfo(String surah) {
    return 'About surah $surah';
  }

  @override
  String get indexFilterAll => 'All';

  @override
  String indexFilterCount(String label, String count) {
    return '$label $count';
  }

  @override
  String get indexSortRevelation => 'By revelation';

  @override
  String get surahInfoMushafOrder => 'Place in the Mushaf';

  @override
  String get surahInfoRevelationOrder => 'Place in the revelation';

  @override
  String get surahInfoPlace => 'Revealed in';

  @override
  String get surahInfoAyahs => 'Ayahs';

  @override
  String get surahInfoPages => 'Pages';

  @override
  String get surahInfoJuz => 'Juz';

  @override
  String surahInfoRange(String from, String to) {
    return '$from – $to';
  }

  @override
  String get surahInfoAfter => 'Revealed after';

  @override
  String get surahInfoBefore => 'Followed by';

  @override
  String get surahInfoFirst => 'The first of the Quran revealed';

  @override
  String get surahInfoLast => 'The last surah revealed whole';

  @override
  String get surahInfoOpen => 'Read the surah';

  @override
  String get surahInfoInMushaf => 'In the Mushaf';

  @override
  String get surahInfoRevelationGroup => 'Its revelation';

  @override
  String get surahInfoOrderNote =>
      'The order of revelation as Tanzil\'s quran-data file gives it; scholars differ on it, so read it as approximate.';

  @override
  String ayahCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted ayahs',
      one: '1 ayah',
    );
    return '$_temp0';
  }

  @override
  String pageNumber(String page) {
    return 'Page $page';
  }

  @override
  String juzTitle(String number) {
    return 'Juz $number';
  }

  @override
  String sajdaTitle(String surah) {
    return 'Sajda in $surah';
  }

  @override
  String sajdaAt(String ayah, String juz) {
    return 'Ayah $ayah · Juz $juz';
  }

  @override
  String juzStartsAt(String surah, String ayah) {
    return 'Starts at $surah, ayah $ayah';
  }

  @override
  String get indexLoadError => 'The index could not be loaded.';

  @override
  String get searchQuran => 'Search the Quran';

  @override
  String get searchQuranHint => 'Surah, ayah, or words';

  @override
  String get searchGoTo => 'Go to';

  @override
  String get searchTextResults => 'Results in the text';

  @override
  String searchTextCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted results',
      one: '1 result',
    );
    return '$_temp0';
  }

  @override
  String searchShowingFirst(String shown, String total) {
    return 'Showing the first $shown of $total';
  }

  @override
  String get searchPromptTitle => 'Find a surah, an ayah, or words';

  @override
  String get searchPromptBody =>
      'Try “2:255”, “Al-Baqara 255”, or words without tashkeel such as “الحمد لله”.';

  @override
  String get searchNoResultsTitle => 'Nothing matched';

  @override
  String get searchNoResultsBody => 'Check the spelling, or try fewer words.';

  @override
  String get searchLoadError => 'The Quran text could not be loaded.';

  @override
  String ayahNumber(String number) {
    return 'Ayah $number';
  }

  @override
  String surahTitle(String name) {
    return 'Surah $name';
  }

  @override
  String get readerMenu => 'Index';

  @override
  String get displayOptions => 'Display';

  @override
  String get textSize => 'Text size';

  @override
  String get textSizeMushaf => 'Mushaf text size';

  @override
  String get textSizeAdhkar => 'Adhkar, tafsir and prayer guide text size';

  @override
  String get textSizeHint =>
      'You can also change it with two fingers on the text.';

  @override
  String textSizePercent(String percent) {
    return '$percent%';
  }

  @override
  String get readerLoadError => 'The Mushaf could not be loaded.';

  @override
  String get creditsQuranFont =>
      'Quran font: Amiri Quran by Khaled Hosny and Sebastian Kosch, SIL Open Font License 1.1, https://github.com/aliftype/amiri.';

  @override
  String get creditsMushafScript =>
      'Mushaf text, script and Al-Tafsir Al-Muyassar: King Fahd Glorious Quran Printing Complex, Madinah (Uthmanic Hafs script, version 2.0, and the Tafseer Mouaser data, version 3), https://qurancomplex.gov.sa. Bundled unchanged and checked by checksum. The Complex offers them for digital use with credit; all rights remain with it.';

  @override
  String hizbTitle(String number) {
    return 'Hizb $number';
  }

  @override
  String hizbQuarter(String number) {
    return '¼ Hizb $number';
  }

  @override
  String hizbHalf(String number) {
    return '½ Hizb $number';
  }

  @override
  String hizbThreeQuarters(String number) {
    return '¾ Hizb $number';
  }

  @override
  String hizbQuarterShort(String number) {
    return '¼ Hizb $number';
  }

  @override
  String hizbHalfShort(String number) {
    return '½ Hizb $number';
  }

  @override
  String hizbThreeQuartersShort(String number) {
    return '¾ Hizb $number';
  }

  @override
  String scrubberPlaceHizb(String surah, String juz, String hizb) {
    return '$surah · $juz · $hizb';
  }

  @override
  String get copyAyah => 'Copy ayah';

  @override
  String basmalaOfSurah(String name) {
    return 'Basmala of Surah $name';
  }

  @override
  String get tafsirAction => 'Tafsir';

  @override
  String get tafsirTitle => 'Al-Tafsir Al-Muyassar';

  @override
  String get asbabAction => 'Occasion of revelation';

  @override
  String get asbabTitle => 'Occasions of revelation';

  @override
  String get asbabNone =>
      'No occasion of revelation is recorded here for this ayah.';

  @override
  String get tafsirNone => 'No tafsir is recorded here for this ayah.';

  @override
  String asbabAyah(String ayah) {
    return 'Ayah $ayah';
  }

  @override
  String asbabAyahRange(String from, String to) {
    return 'Ayahs $from–$to';
  }

  @override
  String asbabAyahList(String ayahs) {
    return 'Ayahs $ayahs';
  }

  @override
  String asbabSource(String version) {
    return 'From Imam Al-Wahidi\'s «أسباب نزول القرآن», by way of Quranpedia (quranpedia.net), version $version.';
  }

  @override
  String get surahAsbab => 'Occasions of revelation';

  @override
  String surahAsbabCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'For $formatted of its ayahs',
      one: 'For 1 of its ayahs',
    );
    return '$_temp0';
  }

  @override
  String get creditsAsbab =>
      'Occasions of revelation: Imam Abu al-Hasan Al-Wahidi\'s «أسباب نزول القرآن» (d. 468 AH), from Quranpedia\'s data (quranpedia.net, version 2026-08-10), under its data licence: free to use inside apps. The text is as given, only its formatting removed, and is checked by its checksum.';

  @override
  String tafsirOfHafsAyah(String number) {
    return 'Tafsir of ayah $number as Hafs numbers it';
  }

  @override
  String get tafsirCredit =>
      'Al-Tafsir Al-Muyassar, by a group of scholars of tafsir, from the King Fahd Glorious Quran Printing Complex\'s data (version 3), unchanged. It is in Arabic.';

  @override
  String get tafsirNameMuyassar => 'Muyassar';

  @override
  String get tafsirNameTabari => 'Tabari';

  @override
  String get tafsirNameIbnKathir => 'Ibn Kathir';

  @override
  String get tafsirNameBaghawi => 'Baghawi';

  @override
  String get tafsirNameQurtubi => 'Qurtubi';

  @override
  String get tafsirNameJalalayn => 'Jalalayn';

  @override
  String tafsirSharedAyahs(String from, String to) {
    return 'Explains ayahs $from–$to together';
  }

  @override
  String get tafsirDownloading =>
      'Downloading this surah’s tafsir once; after that it opens offline.';

  @override
  String get tafsirOffline =>
      'No internet connection. A surah’s tafsir is downloaded once, then opens offline.';

  @override
  String get tafsirDownloadFailed =>
      'The tafsir could not be downloaded. Try again in a while.';

  @override
  String tafsirBookCredit(
    String title,
    String author,
    String edition,
    String version,
  ) {
    return '«$title», by $author. $edition. From Quranpedia’s data (quranpedia.net), version $version. The text is unchanged, without the editor’s introductions and footnotes. It is in Arabic.';
  }

  @override
  String get tafsirOpenSource => 'Quranpedia website';

  @override
  String creditsTafsirBooks(String books) {
    return 'Classical tafsirs from Quranpedia’s data (quranpedia.net), under its data licence, which allows use inside apps. The editors’ introductions and footnotes are left out; each surah is downloaded when it is read and checked by its checksum.\n$books';
  }

  @override
  String get tafsirCopy => 'Copy the tafsir';

  @override
  String get tafsirCopied => 'Tafsir copied';

  @override
  String get tafsirLoadError => 'The tafsir could not be loaded.';

  @override
  String get ayahCopied => 'Ayah copied';

  @override
  String get shareAyah => 'Share';

  @override
  String get shareAyahsTitle => 'Share ayahs';

  @override
  String get shareAsText => 'Share as text';

  @override
  String get shareAsImage => 'Share as image';

  @override
  String get printAyahs => 'Print verses';

  @override
  String get printFailed => 'Could not print. Please try again.';

  @override
  String get widgetPreviewIosHint =>
      'Previews show the default designs. On iPhone, widgets follow your choices and Home Screen appearance.';

  @override
  String get rangeStart => 'Start';

  @override
  String get rangeEnd => 'End';

  @override
  String get rangeStartMore => 'One ayah before';

  @override
  String get rangeStartLess => 'Without the first ayah';

  @override
  String get rangeEndMore => 'One ayah after';

  @override
  String get rangeEndLess => 'Without the last ayah';

  @override
  String get rangeOpen => 'choose from the text';

  @override
  String get rangePickTitle => 'Choose ayahs';

  @override
  String get rangeGoTo => 'Go to ayah';

  @override
  String get rangePickHint => 'Press ayahs in a row';

  @override
  String get rangeApartTitle => 'The ayahs must follow one another';

  @override
  String rangeApartBody(String surah, String ayah) {
    return 'Your choice will be given up for ayah $ayah of $surah alone. You can then go on choosing from it.';
  }

  @override
  String rangeApartOnly(String ayah) {
    return 'Choose ayah $ayah only';
  }

  @override
  String get rangeApartKeep => 'Keep my choice';

  @override
  String get rangeDone => 'Done';

  @override
  String get shareTextShort => 'Text';

  @override
  String get printShort => 'Print';

  @override
  String get copyText => 'Copy';

  @override
  String get ayahsCopied => 'Copied';

  @override
  String get shareFailed => 'Could not share';

  @override
  String shareGetApp(String app) {
    return 'Get $app:';
  }

  @override
  String shareAppMessage(String app) {
    return 'I recommend $app: the Mushaf, adhkar and prayer times in one place.';
  }

  @override
  String get shareApp => 'Share the app';

  @override
  String get shareAppHint => 'Send the app\'s link to someone you love';

  @override
  String get rateApp => 'Rate the app';

  @override
  String get rateAppHint =>
      'Tell others what you think, on the app\'s page in the store';

  @override
  String get ratePageFailed => 'Could not open the store page';

  @override
  String ratePromptTitle(String app) {
    return 'Enjoying $app?';
  }

  @override
  String get ratePromptBody =>
      'A rating in the store helps others find the app.';

  @override
  String get ratePromptRate => 'Rate';

  @override
  String get ratePromptLater => 'Not now';

  @override
  String get ratePromptNever => 'Never';

  @override
  String get tasbihTitle => 'Tasbih';

  @override
  String get tasbihTileSubtitle =>
      'Count your dhikr with targets, laps and the day\'s total';

  @override
  String get tasbihKeywords =>
      'tasbih, tasbeeh, tasbeh, counter, count, dhikr, zikr, rosary, subha, misbaha, istighfar';

  @override
  String get tasbihFreeName => 'Free count';

  @override
  String get tasbihChooseDhikr => 'Choose a dhikr';

  @override
  String get tasbihChooseHint =>
      'Touch to choose a dhikr, or to write your own';

  @override
  String tasbihCountLabel(String count) {
    return 'Count $count. Touch to add one.';
  }

  @override
  String tasbihOutOf(String target) {
    return 'of $target';
  }

  @override
  String tasbihLapsDone(int count, String number) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$number full laps',
      one: '1 full lap',
      zero: 'No full lap yet',
    );
    return '$_temp0';
  }

  @override
  String get tasbihTodayLabel => 'Today';

  @override
  String tasbihToday(String count) {
    return 'Today: $count';
  }

  @override
  String get tasbihTargetFree => 'Free';

  @override
  String get tasbihTargetLabel => 'Target';

  @override
  String get tasbihUndo => 'Undo the last count';

  @override
  String get tasbihReset => 'Start again';

  @override
  String get tasbihResetTitle => 'Start this count again?';

  @override
  String get tasbihResetMessage =>
      'This dhikr\'s count goes back to zero. The day\'s total is kept.';

  @override
  String get tasbihResetKeep => 'Keep the count';

  @override
  String get tasbihShare => 'Share the count';

  @override
  String tasbihShareMessage(String dhikr, String count) {
    return '$dhikr\nCounted $count times.';
  }

  @override
  String get tasbihStats => 'Statistics and options';

  @override
  String get tasbihStreak => 'Days in a row';

  @override
  String tasbihStreakDays(int count, String number) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$number days',
      one: '1 day',
      zero: 'None yet',
    );
    return '$_temp0';
  }

  @override
  String get tasbihGoal => 'Daily goal';

  @override
  String get tasbihGoalOff => 'No goal';

  @override
  String tasbihGoalValue(String count) {
    return '$count a day';
  }

  @override
  String get tasbihGoalMore => 'Raise the goal';

  @override
  String get tasbihGoalLess => 'Lower the goal';

  @override
  String get tasbihGoalReached => 'You reached today\'s goal';

  @override
  String get tasbihLastWeek => 'The last seven days';

  @override
  String get tasbihEachDhikr => 'Each dhikr\'s count';

  @override
  String get tasbihKeepAwake => 'Keep the screen on';

  @override
  String get tasbihKeepAwakeHint => 'While the tasbih is open';

  @override
  String get tasbihSound => 'Click for each count';

  @override
  String get tasbihSoundHint =>
      'A soft tap, and a chime when a lap or the goal is done. Follows the phone\'s silent and touch-sound settings';

  @override
  String get tasbihSoundFromSettings =>
      'On for all counting, from the app\'s settings';

  @override
  String get tasbihOnThisPhone => 'Counts are kept on this phone only.';

  @override
  String get tasbihFromAdhkar => 'From the adhkar';

  @override
  String get tasbihOwnHint => 'Write a dhikr';

  @override
  String get tasbihUseOwn => 'Use it';

  @override
  String get tasbihSearchHint => 'Search the adhkar';

  @override
  String get tasbihNothingFound => 'Nothing found';

  @override
  String shareLimit(String count) {
    return 'Up to $count ayahs at a time';
  }

  @override
  String get shareSurah => 'Surah';

  @override
  String sharePicture(String index, String count) {
    return 'Picture $index of $count';
  }

  @override
  String get sharePicturesField => 'Pictures';

  @override
  String get sharePicturesFewer => 'One picture fewer';

  @override
  String get sharePicturesMore => 'One picture more';

  @override
  String get sharePicturesAuto => 'Automatic';

  @override
  String surahAyah(String surah, String ayah) {
    return '$surah $ayah';
  }

  @override
  String get readerListenFollow => 'Follow along';

  @override
  String get readerFollowReciter => 'Follow the reciter';

  @override
  String get playerFollowInMushaf => 'Follow in the Mushaf';

  @override
  String get ayahListenFromHere => 'Listen from here';

  @override
  String get readerListenAction => 'Listen';

  @override
  String get selectAyahs => 'Select more ayahs';

  @override
  String get selectionHint =>
      'Tap the last ayah you want, even on another page';

  @override
  String selectionCount(int count, String number) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$number ayahs',
      one: '1 ayah',
    );
    return '$_temp0';
  }

  @override
  String get cancelSelection => 'Cancel selection';

  @override
  String selectionLimitReached(String count) {
    return 'That is the most at once: $count ayahs';
  }

  @override
  String ayahRange(String first, String last) {
    return '$first–$last';
  }

  @override
  String pageRange(String first, String last) {
    return 'Pages $first–$last';
  }

  @override
  String ayahShareReference(String surah, String ayahs, String page) {
    return '[$surah: $ayahs · $page]';
  }

  @override
  String get previousAyah => 'Previous ayah';

  @override
  String get nextAyah => 'Next ayah';

  @override
  String get addBookmark => 'Add bookmark';

  @override
  String get removeBookmark => 'Remove bookmark';

  @override
  String get bookmarkAdded => 'Bookmark added';

  @override
  String get bookmarkRemoved => 'Bookmark removed';

  @override
  String get undo => 'Undo';

  @override
  String get nextPage => 'Next page';

  @override
  String get previousPage => 'Previous page';

  @override
  String get realisticPageTurn => 'Realistic page turning';

  @override
  String get pageTurnAuto => 'Automatic';

  @override
  String get pageTurnAutoDescription =>
      'Like paper with two facing pages or on a tablet; a simple slide on a phone.';

  @override
  String get pageTurnOn => 'On';

  @override
  String get pageTurnOnDescription => 'Pages always bend and turn like paper.';

  @override
  String get pageTurnOff => 'Off';

  @override
  String get pageTurnOffDescription => 'Pages always slide simply.';

  @override
  String get readerMode => 'Display';

  @override
  String get readerModeText => 'Typeset text';

  @override
  String get readerModePrinted => 'Printed Mushaf';

  @override
  String get readerModeDescription =>
      'The printed Mushaf downloads page by page and is kept on the device. The typeset text is in the app, in every reading.';

  @override
  String get readerPageLayout => 'Page layout';

  @override
  String get readerPageLayoutAuto => 'Automatic';

  @override
  String get readerPageLayoutSingle => 'Single page';

  @override
  String get readerPageLayoutSpread => 'Two-page spread';

  @override
  String get surahFrame => 'Surah name frame';

  @override
  String get surahFrameCartouche => 'Pointed';

  @override
  String get surahFrameClassic => 'Classic';

  @override
  String get surahFrameArch => 'Scalloped';

  @override
  String get surahFrameMinimal => 'Simple';

  @override
  String get readerOrientation => 'Reading orientation';

  @override
  String get readerOrientationAuto => 'Automatic';

  @override
  String get readerOrientationPortrait => 'Upright';

  @override
  String get readerOrientationLandscape => 'Sideways';

  @override
  String get readerOrientationDescription =>
      'Automatic turns the Mushaf as the phone turns.';

  @override
  String get printedPageError =>
      'The page could not be loaded from the server. Try again in a moment.';

  @override
  String get printedPageDownload => 'Download the whole reading';

  @override
  String get printedPageOffline =>
      'There is no internet right now, and this page is not saved on your phone yet. Pages you opened before work without the internet. Connect and try again, or download the whole reading.';

  @override
  String printedPageLabel(String number) {
    return 'Page $number of the printed Mushaf';
  }

  @override
  String get offlineMushaf => 'Offline Mushaf';

  @override
  String get offlineMushafIntro =>
      'Download the printed Mushaf pages to read without internet. The download carries on after you close the app, and every page is verified before it is shown.';

  @override
  String packNotDownloaded(String size) {
    return 'Not downloaded · about $size MB';
  }

  @override
  String get packStateError => 'Could not read the download state';

  @override
  String get mushafEdition => 'Reading';

  @override
  String get editionLimitedNote =>
      'Bookmarks and search follow the Hafs reading. In the other readings, an ayah can be copied, shared and explained by its tafsir.';

  @override
  String get editionInUse => 'Reading now';

  @override
  String get offlinePickHint =>
      'Tap a reading to read with it. It works without downloading while you are online.';

  @override
  String get packChecking => 'Checking what is on the device…';

  @override
  String packDownloading(String percent) {
    return 'Downloading · $percent%';
  }

  @override
  String packPartial(String percent) {
    return 'Partly downloaded · $percent%';
  }

  @override
  String get packReady => 'Ready offline';

  @override
  String get packDownload => 'Download';

  @override
  String get packResume => 'Resume';

  @override
  String get packCancel => 'Cancel';

  @override
  String get packPause => 'Pause';

  @override
  String packPausedState(String percent, String size) {
    return 'Paused · $percent% · $size MB on this device';
  }

  @override
  String packFailedState(String size) {
    return 'Download stopped · request saved · $size MB on this device';
  }

  @override
  String packNoInternetState(String size) {
    return 'No internet · request saved · $size MB on this device';
  }

  @override
  String packNoInternetMessage(String name) {
    return '$name stopped: there is a problem with the internet. Your request is saved and will be tried again once there is internet.';
  }

  @override
  String packStoppedMessage(String name) {
    return '$name stopped. Your request is saved and will be tried again.';
  }

  @override
  String packDownloadingSize(String percent, String size) {
    return 'Downloading · $percent% of $size MB';
  }

  @override
  String packStopTitle(String name) {
    return 'Stop downloading $name?';
  }

  @override
  String packStopBody(String pages, String size) {
    return 'The $pages files ($size MB) already downloaded are kept and still work offline. Nothing is deleted, and you can continue later from where it stopped.';
  }

  @override
  String get packStopConfirm => 'Stop the download';

  @override
  String get packStopKeep => 'Keep downloading';

  @override
  String packProgressLabel(String name, String state) {
    return '$name, $state';
  }

  @override
  String get packDelete => 'Delete';

  @override
  String packDownloadTitle(String name) {
    return 'Download $name?';
  }

  @override
  String packDownloadBody(String size) {
    return 'It takes about $size MB of data and storage. The download continues in the background, even after you close the app.';
  }

  @override
  String get packStartError =>
      'Couldn\'t start the download. Check your internet connection and try again.';

  @override
  String packNotifyRunningTitle(String name) {
    return 'Downloading $name';
  }

  @override
  String get packNotifyRunningBody =>
      'Each part is kept as it arrives, so its pages work even if the download stops.';

  @override
  String packNotifyCompleteTitle(String name) {
    return '$name downloaded';
  }

  @override
  String get packNotifyCompleteBody => 'It now works without internet.';

  @override
  String packNotifyErrorTitle(String name) {
    return 'Couldn\'t finish $name';
  }

  @override
  String get packNotifyErrorBody =>
      'Your request is saved and will be tried again once there is internet.';

  @override
  String packInstallingProgress(String percent) {
    return 'Checking and preparing the pages · $percent%';
  }

  @override
  String get nextSurah => 'Next surah';

  @override
  String get goToPage => 'Go to page';

  @override
  String get goToPageAction => 'Go';

  @override
  String get goToPageAll => 'All pages';

  @override
  String get goToPageSaved => 'On this phone';

  @override
  String get fineScrub => 'Fine scroll';

  @override
  String get scrubCancelHint => 'Drag up to cancel';

  @override
  String get scrubCancelNow => 'Lift to cancel';

  @override
  String get scrubberOpen => 'Browse pages';

  @override
  String get scrubberClose => 'Close the page bar';

  @override
  String scrubberPlace(String surah, String juz) {
    return '$surah · $juz';
  }

  @override
  String pageOfTotal(String page, String total) {
    return 'Page $page of $total';
  }

  @override
  String get bookmarkPage => 'Bookmark this page';

  @override
  String get removePageBookmark => 'Remove this page\'s bookmark';

  @override
  String get packStorageInfo =>
      'Downloaded Mushafs are kept in the app\'s own private storage, not in the cache, so clearing the cache does not remove them. They stay out of backups, and are removed when you delete them here or uninstall the app.';

  @override
  String packOnDevice(String size) {
    return 'On this device: $size MB';
  }

  @override
  String savedPagesOf(int count, String formatted, String total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted pages of $total on your phone',
      one: '1 page of $total on your phone',
      zero: 'No pages on your phone yet',
    );
    return '$_temp0';
  }

  @override
  String get savedPagesWhole => 'All on your phone';

  @override
  String get savedPagesWholeNote =>
      'Every page is on your phone, so all of it reads without internet.';

  @override
  String savedPagesSize(String size) {
    return '$size MB';
  }

  @override
  String get savedPagesManage => 'Manage downloads';

  @override
  String get savedPagesError => 'Couldn\'t tell which pages are on your phone.';

  @override
  String savedPagesNoneTitle(String reading) {
    return 'Nothing of $reading is on your phone yet';
  }

  @override
  String get savedPagesNoneBody =>
      'Every page you open is kept on your phone, to read later without internet. You can also download the whole reading at once.';

  @override
  String get savedPagesDownloadRest => 'Download the rest';

  @override
  String get savedPagesByJuz => 'By juz';

  @override
  String savedJuzLabel(String juz, String saved, String total) {
    return 'Juz $juz, $saved of $total pages saved';
  }

  @override
  String get savedPagesRuns => 'Saved pages';

  @override
  String savedRunCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted pages',
      one: '1 page',
    );
    return '$_temp0';
  }

  @override
  String get savedHere => 'You are here';

  @override
  String packDeleteWarnTitle(String name) {
    return 'Delete $name from this device?';
  }

  @override
  String packDeleteWarnBody(String pages, String size) {
    return '$pages files ($size MB) will be deleted for good. The printed Mushaf will not work offline until you download it again.';
  }

  @override
  String get packDeleteAck => 'I understand and want to delete it';

  @override
  String get packDeletePermanently => 'Delete permanently';

  @override
  String get printedFallbackNotice =>
      'The printed page could not be loaded, so its text is shown.';

  @override
  String get printedBackOnline =>
      'The internet is back, and so is the printed Mushaf.';

  @override
  String get readerTextUntilOnline =>
      'Text is shown because the printed pages need the internet. The printed Mushaf comes back when the internet does. To read it printed without the internet, download it under Offline Mushaf.';

  @override
  String get adhanExactNote =>
      'Without exact alarms the adhan does not play; a normal notification comes instead and may be very late.';

  @override
  String get adhanBatteryNote =>
      'Battery saving can stop the adhan or hold it back. Open the app\'s settings, then Battery, and choose Unrestricted (on some phones: No restrictions, or turn on Auto-start).';

  @override
  String get adhanBatteryAction => 'Open the app\'s settings';

  @override
  String get adhanAutostartNote =>
      'On Huawei, Xiaomi, OPPO, vivo and similar phones, also let the app start by itself and run in the background, or the adhan and the alerts stop after the phone restarts until you open the app.';

  @override
  String get alarmsAutostartNote =>
      'On Huawei, Xiaomi, OPPO, vivo and similar phones, also let the app start by itself and run in the background, or the alarms stop after the phone restarts until you open the app.';

  @override
  String get adhanAutostartAction => 'Allow auto-start';

  @override
  String get prayerSoonCountdownSwitch => 'Count down to the adhan';

  @override
  String get prayerSoonCountdownHint =>
      'The reminder stays, with a large countdown of the time left to the second until the adhan, then goes by itself. Its Remove button takes it away at once.';

  @override
  String prayerSoonCountdownBody(String time) {
    return 'Left until the adhan · $time';
  }

  @override
  String get prayerSoonDismiss => 'Remove';

  @override
  String get fastingChannelName => 'Sunnah fasts';

  @override
  String get fastingReminderTitle => 'A sunnah fast tomorrow';

  @override
  String get fastingMonday => 'Tomorrow is Monday, and fasting it is sunnah.';

  @override
  String get fastingThursday =>
      'Tomorrow is Thursday, and fasting it is sunnah.';

  @override
  String fastingWhiteDay(String day) {
    return 'Tomorrow, day $day of the Hijri month, is one of the white days, and fasting them is sunnah.';
  }

  @override
  String get fastingArafah =>
      'Tomorrow is the Day of Arafah, and fasting it is sunnah for those not on Hajj.';

  @override
  String get fastingTasua =>
      'Tomorrow is Tasu\'a, the ninth of Muharram, and fasting it with Ashura is sunnah.';

  @override
  String get fastingAshura =>
      'Tomorrow is Ashura, the tenth of Muharram, and fasting it is sunnah.';

  @override
  String get fastingShawwal =>
      'Fasting six days of Shawwal after the Eid is sunnah, and you can begin tomorrow.';

  @override
  String get fastingSection => 'Sunnah fasts';

  @override
  String get fastingSectionHint =>
      'A reminder the evening before. Hijri dates follow the Umm al-Qura calendar and may be a day off the moon sighting where you are, so no reminder falls on a day that could be the Eid there.';

  @override
  String get fastingMondayThursday => 'Mondays and Thursdays';

  @override
  String get fastingWhiteDays => 'The white days';

  @override
  String fastingWhiteDaysHint(String first, String second, String third) {
    return 'The ${first}th, ${second}th and ${third}th of each Hijri month';
  }

  @override
  String get fastingArafahSwitch => 'The Day of Arafah';

  @override
  String get fastingAshuraSwitch => 'Tasu\'a and Ashura';

  @override
  String get fastingShawwalSwitch => 'Six days of Shawwal';

  @override
  String fastingNext(String date) {
    return 'Next: $date';
  }

  @override
  String get notificationSettings => 'Settings';

  @override
  String get printedBackSaved =>
      'Every page of the printed Mushaf is on your phone now, so it is back, internet or not.';

  @override
  String get printedReadText => 'Read the typeset text';

  @override
  String get printedSlowNotice =>
      'The printed page is slow to come, so its text is shown until it does.';

  @override
  String get printedPageSlowTitle => 'The page is slow to come';

  @override
  String get printedPageSlow =>
      'It is still on its way. Wait a moment, or try again.';

  @override
  String printedSavedIn(String reading) {
    return 'This page is saved in $reading: show it';
  }

  @override
  String printedNearestSaved(String page) {
    return 'Go to the nearest saved page ($page)';
  }

  @override
  String get printedAllSaved => 'Show the saved pages';

  @override
  String printedShownIn(String reading) {
    return 'Now showing $reading, whose copy of this page is on your phone.';
  }

  @override
  String printedPageSavedIn(String reading) {
    return 'This page is saved in $reading.';
  }

  @override
  String get printedShowSaved => 'Show it';

  @override
  String get prayerTuningTitle => 'Adjust the times';

  @override
  String get prayerTuningTileSubtitle =>
      'Move each prayer, summer time, height and the Hijri date';

  @override
  String get prayerTuningOffsetsTitle => 'Move the prayers';

  @override
  String get prayerTuningOffsetsHint =>
      'Minutes added to or taken from each prayer\'s time. The alerts, the adhan and the widgets follow them. Zero is the calculated time.';

  @override
  String get prayerTuningAsCalculated => 'As calculated';

  @override
  String prayerTuningEarlier(String minutes) {
    return '$minutes earlier';
  }

  @override
  String prayerTuningLater(String minutes) {
    return '$minutes later';
  }

  @override
  String get prayerTuningEarlierButton => 'One minute earlier';

  @override
  String get prayerTuningLaterButton => 'One minute later';

  @override
  String get prayerTuningResetAll =>
      'Put every prayer back to the calculated time';

  @override
  String get prayerTuningDaylightTitle => 'Summer time';

  @override
  String get prayerTuningDaylightHint =>
      'The times follow your phone\'s clock. If it is not on your place\'s time (on summer time when it is winter, or the other way round), choose the right one here.';

  @override
  String get prayerTuningDaylightAuto => 'Follow the phone';

  @override
  String get prayerTuningDaylightSummer => 'Summer';

  @override
  String get prayerTuningDaylightWinter => 'Winter';

  @override
  String get prayerTuningPhoneSummer =>
      'Your phone\'s clock is on summer time now.';

  @override
  String get prayerTuningPhoneWinter =>
      'Your phone\'s clock is on winter (standard) time now.';

  @override
  String get prayerTuningDaylightShifted =>
      'The times are shifted a whole hour from your phone\'s clock.';

  @override
  String get prayerTuningElevationTitle => 'Height above sea level';

  @override
  String get prayerTuningElevationHint =>
      'It moves sunrise and Maghrib (and Isha in Umm al-Qura and Qatar). What counts is your height above the horizon you see, not above the sea, so keep it off unless you see the horizon from somewhere high, such as a peak or a tower.';

  @override
  String get prayerTuningElevationStatus => 'In the times';

  @override
  String get prayerTuningElevationOff => 'Not counted';

  @override
  String prayerTuningElevationAuto(String metres) {
    return 'Automatic: $metres';
  }

  @override
  String get prayerTuningElevationAutoUnknown => 'Automatic, no reading';

  @override
  String get prayerTuningElevationEdit => 'Change';

  @override
  String get prayerTuningElevationChoiceOff => 'Don\'t count it';

  @override
  String get prayerTuningElevationChoiceOffHint => 'The times of sea level';

  @override
  String get prayerTuningElevationChoiceAuto => 'Automatic from the phone';

  @override
  String get prayerTuningElevationChoiceManual => 'I type the height';

  @override
  String get prayerTuningElevationField => 'Height in metres';

  @override
  String prayerTuningElevationDevice(String metres) {
    return 'GPS reading: $metres (approximate)';
  }

  @override
  String get prayerTuningElevationNone =>
      'The phone gave no height, so the times stay those of sea level.';

  @override
  String get prayerTuningElevationSave => 'Save';

  @override
  String prayerTuningElevationInvalid(String min, String max) {
    return 'Type a number from $min to $max';
  }

  @override
  String prayerTuningElevationEffect(String minutes) {
    return 'Sunrise is about $minutes earlier and Maghrib about $minutes later.';
  }

  @override
  String metersCount(String number) {
    return '$number m';
  }

  @override
  String get prayerTuningHijriTitle => 'Adjust the Hijri date';

  @override
  String get prayerTuningHijriHint =>
      'The calculated calendar can be a day or two off the moon sighting in your country. This changes the date shown and the fasting reminders.';

  @override
  String prayerTuningHijriToday(String date) {
    return 'Today: $date';
  }

  @override
  String get prayerTuningHijriNone => 'As in the calendar';

  @override
  String prayerTuningHijriForward(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days forward',
      one: '1 day forward',
    );
    return '$_temp0';
  }

  @override
  String prayerTuningHijriBack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days back',
      one: '1 day back',
    );
    return '$_temp0';
  }

  @override
  String get prayerTuningHijriBackButton => 'One day back';

  @override
  String get prayerTuningHijriForwardButton => 'One day forward';

  @override
  String get prayerTuningNeedsPlace =>
      'Choose your place first: the adjustments are made to the times of your place.';

  @override
  String get customReminderBody => 'A reminder you made.';

  @override
  String get customReminderChannel => 'My reminders';

  @override
  String get myRemindersTitle => 'My reminders';

  @override
  String get myRemindersHint =>
      'Reminders you write yourself: daily, weekly or monthly, at one time or more.';

  @override
  String get myRemindersEmpty =>
      'You have not added a reminder yet. Add the first: a medicine, a daily reading, an appointment, a visit to family.';

  @override
  String get reminderAdd => 'Add a reminder';

  @override
  String reminderLimit(String count) {
    return 'You have reached the limit ($count reminders). Delete one to add another.';
  }

  @override
  String get remindersAdhkarSection => 'Daily adhkar';

  @override
  String get reminderEveryDay => 'Every day';

  @override
  String reminderWeeklyOn(String days) {
    return 'Every $days';
  }

  @override
  String reminderMonthlyOn(String day) {
    return 'On day $day of every month';
  }

  @override
  String reminderSummary(String when, String times) {
    return '$when · $times';
  }

  @override
  String get reminderNewTitle => 'New reminder';

  @override
  String get reminderEditTitle => 'Edit the reminder';

  @override
  String get reminderTitleField => 'Reminder title';

  @override
  String get reminderTitleHint =>
      'For example: medicine, daily reading, visiting family';

  @override
  String get reminderNoteField => 'What shows under the title (optional)';

  @override
  String get reminderRepeatLabel => 'How often?';

  @override
  String get reminderRepeatDaily => 'Daily';

  @override
  String get reminderRepeatWeekly => 'Weekly';

  @override
  String get reminderRepeatMonthly => 'Monthly';

  @override
  String get reminderDaysLabel => 'On which days?';

  @override
  String get reminderMonthDayLabel => 'On which day of the month?';

  @override
  String reminderMonthDayHint(String max) {
    return 'Only days up to $max, so that every month has them.';
  }

  @override
  String get reminderTimesLabel => 'At what time?';

  @override
  String get reminderTimesHint => 'You can add more than one time in a day.';

  @override
  String get reminderAddTime => 'Add a time';

  @override
  String get reminderRemoveTime => 'Remove this time';

  @override
  String reminderTimesLimit(String count) {
    return 'At most $count times a day.';
  }

  @override
  String reminderFirstAt(String when) {
    return 'First reminder: $when';
  }

  @override
  String get reminderSave => 'Save the reminder';

  @override
  String get reminderAtTimes => 'At set times';

  @override
  String get reminderEverySoOften => 'Every so often';

  @override
  String get reminderEveryLabel => 'Every';

  @override
  String get reminderEvery30 => '30 minutes';

  @override
  String get reminderEvery60 => '1 hour';

  @override
  String get reminderEvery120 => '2 hours';

  @override
  String get reminderEvery180 => '3 hours';

  @override
  String get reminderFrom => 'From';

  @override
  String get reminderUntil => 'To';

  @override
  String reminderRepeatsCount(String count) {
    return '$count times a day';
  }

  @override
  String reminderProblemRepeats(String count) {
    return 'Too many for a phone. Shorten the hours or space them out (at most $count a day).';
  }

  @override
  String reminderEveryRange(String every, String from, String until) {
    return 'every $every, $from to $until';
  }

  @override
  String reminderIphoneShare(String count) {
    return 'An iPhone holds a limited number of notifications: your reminders may come at most $count times a day in all.';
  }

  @override
  String get reminderSoundLabel => 'Its sound';

  @override
  String get reminderSoundPhone => 'Phone';

  @override
  String get reminderSoundSpoken => 'Read aloud';

  @override
  String get reminderSoundFile => 'A file';

  @override
  String get reminderSpokenField => 'What is read aloud';

  @override
  String get reminderSpokenHint => 'Add tashkeel if it reads a word wrong.';

  @override
  String get reminderListen => 'Listen';

  @override
  String get reminderPickFile => 'Pick a sound from the phone';

  @override
  String get reminderSoundNoVoice =>
      'Your phone has no Arabic voice to read with. Pick a sound file instead.';

  @override
  String get reminderSoundFailed => 'The sound could not be made. Try another.';

  @override
  String get reminderSoundMissing => 'Pick a sound first.';

  @override
  String get reminderSoundIphoneLimit =>
      'An iPhone plays the first 30 seconds only.';

  @override
  String get reminderDelete => 'Delete the reminder';

  @override
  String reminderDeleteConfirm(String title) {
    return 'Delete the reminder “$title”?';
  }

  @override
  String get reminderDeleteYes => 'Yes, delete it';

  @override
  String get reminderProblemTitle => 'Write a title for the reminder.';

  @override
  String get reminderProblemTime => 'Add at least one time.';

  @override
  String get reminderProblemDay => 'Choose at least one day.';

  @override
  String reminderProblemMoments(String count) {
    return 'Too many times on too many days. Use fewer (at most $count a week or month).';
  }

  @override
  String get reminderOff => 'Off';

  @override
  String get reminderKeep => 'No, keep it';

  @override
  String iqamaTitle(String prayer) {
    return 'The iqama of $prayer';
  }

  @override
  String get iqamaBody =>
      'The prayer is established, the prayer is established';

  @override
  String get iqamaChannelName => 'The iqama';

  @override
  String get iqamaPageTitle => 'The iqama';

  @override
  String get iqamaTileSubtitle =>
      'A notice at each prayer\'s iqama, set to a time after the adhan';

  @override
  String get iqamaIntro =>
      'At the iqama you get a notice with «قد قامت الصلاة، قد قامت الصلاة» (the prayer is established), not the whole iqama. Set here how many minutes after the adhan each prayer is established at your mosque, counted from the time of the adhan, not from when its sound ends.';

  @override
  String get iqamaSwitch => 'Iqama notice';

  @override
  String get iqamaSwitchHint => 'It comes at the iqama of the five prayers.';

  @override
  String get iqamaSoundSwitch => 'Notice sound';

  @override
  String get iqamaSoundHint => 'Turn it off for a silent notice.';

  @override
  String get iqamaCountdownSwitch => 'Count down to the iqama';

  @override
  String get iqamaCountdownHint =>
      'From the adhan, a silent notification shows the time left to the iqama, to the second, and goes by itself then.';

  @override
  String get prayerSoonCountdownHintIos =>
      'Counts down to the adhan on the lock screen and Dynamic Island. Open the app daily so it keeps coming.';

  @override
  String get iqamaCountdownHintIos =>
      'From the adhan, the time to the iqama on the lock screen and Dynamic Island. Open the app daily so it keeps coming.';

  @override
  String get prayerActivityOff =>
      'Live Activities are off for this app in the iPhone’s settings. Turn them on to see the countdown.';

  @override
  String iqamaCountdownTitle(String prayer) {
    return 'The iqama of $prayer';
  }

  @override
  String iqamaCountdownBody(String time) {
    return 'Time left to the iqama · at $time';
  }

  @override
  String get iqamaCountdownChannelName => 'Count down to the iqama';

  @override
  String get iqamaTimesTitle => 'How long after the adhan?';

  @override
  String get iqamaTimesHint =>
      'Turn each prayer\'s iqama on or off by itself. It is usually longer after Fajr and shorter after Maghrib. Set each prayer to when it is established at your mosque.';

  @override
  String iqamaAfterLine(String minutes) {
    return '$minutes after the adhan';
  }

  @override
  String iqamaAt(String time) {
    return 'Iqama $time';
  }

  @override
  String get iqamaEarlierButton => 'One minute less';

  @override
  String get iqamaLaterButton => 'One minute more';

  @override
  String get iqamaPrayerOff => 'Off for this prayer';

  @override
  String get iqamaNoneOnFriday =>
      'Today is Friday: no iqama notice, as the sermon follows the adhan';

  @override
  String get iqamaResetAll => 'Put every prayer back to the usual';

  @override
  String get prayerSoonSoundSwitch => 'Reminder sound';

  @override
  String get prayerSoonSoundHint => 'Turn it off for a silent reminder.';

  @override
  String prayerTuningSummaryPlace(String place, String method) {
    return 'These are the times of $place, worked out by $method.';
  }

  @override
  String get prayerTuningSummaryNone =>
      'You have changed nothing: the times are as calculated. Change here what differs from the truth at your mosque or in your country.';

  @override
  String get prayerTuningSummaryChanged =>
      'What you changed from the calculation:';

  @override
  String prayerTuningChipOffset(String prayer, String change) {
    return '$prayer: $change';
  }

  @override
  String prayerTuningChipDaylight(String value) {
    return 'Time: $value';
  }

  @override
  String prayerTuningChipElevation(String metres) {
    return 'Height: $metres';
  }

  @override
  String prayerTuningChipHijri(String shift) {
    return 'Hijri: $shift';
  }

  @override
  String prayerTuningCalculated(String time) {
    return 'Calculated $time';
  }

  @override
  String get creditsAudioIqama =>
      'The sound of the iqama notice, the phrase «قد قامت الصلاة» twice: from the iqama of the Isha prayer by Sheikh Majed Abbas at the Grand Mosque in Makkah, from a recording on archive.org (https://archive.org/details/IqamaMakkahIsha3111434SheikhMajedAbbas). The clip was trimmed and its volume set; the recitation is unchanged.';

  @override
  String get creditsAudioNear =>
      'The sound of the reminder «اقتربت صلاة …» (the prayer is near): clips from a copy on archive.org (https://archive.org/details/20260909_20260909_2244, «تنبيه قبل الصلاة») whose author is not known. They were trimmed and their volume set.';

  @override
  String get creditsAudioSunrise =>
      'The birdsong at sunrise: a nightingale singing, «Nachtigall.ogg» by Membeth, CC0 (https://creativecommons.org/publicdomain/zero/1.0/), via Wikimedia Commons (https://commons.wikimedia.org/wiki/File:Nachtigall.ogg). One phrase of it, filtered, faded and its volume set.';

  @override
  String get creditsAudioAppSounds =>
      'The counting sounds were made for this app, built by its own script from plain tones. There is no recording and no one else\'s sample in them.';

  @override
  String get iqamaCardLabel => 'The iqama';

  @override
  String iqamaIn(String time) {
    return 'in $time';
  }

  @override
  String iqamaCardWhen(String time) {
    return 'Iqama at $time';
  }

  @override
  String iqamaCardSubtitle(String prayer, String left) {
    return '$prayer · iqama in $left';
  }

  @override
  String get alarmClockOffIos =>
      'The app may not set alarms, so they come only as notices. Allow it in Settings, to ring as an alarm clock with Stop and Snooze, even on Silent.';

  @override
  String readerNextPrayerIn(String prayer, String left) {
    return '$prayer in $left';
  }

  @override
  String get sunriseTitle => 'The sun has risen';

  @override
  String get sunriseBody => 'Fajr\'s time has ended.';

  @override
  String get sunriseChannelName => 'Sunrise';

  @override
  String get sunriseBirdsSwitch => 'Birdsong at sunrise';

  @override
  String get sunriseBirdsHint =>
      'A notice with birdsong when the sun rises and Fajr\'s time ends, while Fajr\'s alert is on.';

  @override
  String get toolsFeatures => 'Features';

  @override
  String get mosquesTitle => 'Nearest mosque';

  @override
  String get mosquesTileSubtitle => 'The mosques near you, and the way to each';

  @override
  String get mosquesKeywords =>
      'mosque, mosques, masjid, near, nearby, map, directions, way, wudu, prayer room';

  @override
  String get qiblaKeywords => 'qibla, compass, direction, kaaba, mecca';

  @override
  String get alarmsKeywords => 'alarm, alarms, wake, wake up, prayer, fajr';

  @override
  String get prayerCalendarKeywords =>
      'calendar, month, monthly, timetable, schedule, hijri, imsakiya, ramadan';

  @override
  String get mosquesPrivacyNote =>
      'To find mosques, your place, rounded to about 100 m, is sent to the free OpenStreetMap service, with nothing that says who you are.';

  @override
  String get mosquesPrivacyNoteGoogle =>
      'To find mosques, your place, rounded to about 100 m, is sent to OpenStreetMap and to Google Maps, with nothing that says who you are.\nOpening a mosque that Google Maps has also asks it what that mosque offers.';

  @override
  String get mosquesLoadError => 'Couldn\'t find the mosques';

  @override
  String get mosquesOffline =>
      'Check your internet connection, then try again.';

  @override
  String get mosquesServerBusy =>
      'The map service is busy. Try again in a moment.';

  @override
  String get mosquesNoneTitle => 'No mosque on the map near you';

  @override
  String mosquesNoneBody(String distance) {
    return 'None within $distance. If there is one near you, add it to the map.';
  }

  @override
  String get mosquesAttribution => 'Map data © OpenStreetMap contributors';

  @override
  String mosqueFromSource(String source) {
    return 'From $source';
  }

  @override
  String get mosqueUnnamed => 'Mosque';

  @override
  String mosqueDistanceMetres(String distance) {
    return '$distance m';
  }

  @override
  String mosqueDistanceKm(String distance) {
    return '$distance km';
  }

  @override
  String mosqueAway(String distance) {
    return '$distance away';
  }

  @override
  String get mosqueWalk => 'Walking directions';

  @override
  String get mosqueDrive => 'Driving directions';

  @override
  String get mosqueOnMap => 'Open in a maps app';

  @override
  String get mosqueOnGoogleMaps => 'Open in Google Maps';

  @override
  String get mosqueAddTitle => 'Add a missing mosque';

  @override
  String get mosqueAddTileSubtitle =>
      'A mosque near you isn\'t listed? Add it to the map';

  @override
  String get mosqueAddHint =>
      'What you send goes as a public note, without your name, to OpenStreetMap\'s volunteers, who add it to the map; it shows here once they have.';

  @override
  String get mosqueAddNameHint => 'The mosque\'s name';

  @override
  String get mosqueAddSend => 'Send';

  @override
  String get mosqueAddSent =>
      'Sent, thank you. The mosque shows here once the volunteers add it.';

  @override
  String get mosqueAddFailed =>
      'Couldn\'t send it. You can add it on the map\'s website instead.';

  @override
  String get mosqueAddOnWeb => 'Open the map\'s website';

  @override
  String get mosqueRadius => 'Search radius';

  @override
  String get mosqueRadiusAuto => 'Automatic';

  @override
  String get mosqueRadiusAutoHint =>
      'Starts at 500 m and widens until it finds 3 mosques';

  @override
  String get mosqueNotesTitle => 'Reports not yet on the map';

  @override
  String get mosqueNotesHint =>
      'Public notes on the map about mosques here, which the volunteers have not added yet.';

  @override
  String mosqueNoteLine(String distance, String date) {
    return '$distance · $date';
  }

  @override
  String get mosqueDetailsAdd => 'Add details about this mosque';

  @override
  String get mosqueDetailsHint =>
      'The details go as a public note, without your name, to OpenStreetMap\'s volunteers, who add them to the map; they show here once they have.';

  @override
  String get mosqueNoDetails =>
      'The map has no details about it yet. If you know it, add them.';

  @override
  String mosqueFacilityMissing(String facility) {
    return '$facility: no';
  }

  @override
  String mosqueCapacity(String count) {
    return 'Holds $count people';
  }

  @override
  String get mosqueFacilitiesAsk => 'What it has (optional)';

  @override
  String get mosqueCommentHint => 'Anything else (optional)';

  @override
  String get mosqueFacilityWudu => 'Place for wudu';

  @override
  String get mosqueFacilityToilets => 'Toilets';

  @override
  String get mosqueFacilityDrinkingWater => 'Drinking water';

  @override
  String get mosqueFacilityWomen => 'Women\'s prayer area';

  @override
  String get mosqueFacilityWheelchair => 'Wheelchair access';

  @override
  String get mosqueFacilityParking => 'Parking';

  @override
  String get mosqueFacilityFriday => 'Friday prayer';

  @override
  String get mosqueAddPinHint => 'Move the map until the pin is on the mosque';

  @override
  String mosquesWithin(String distance) {
    return 'Within $distance';
  }

  @override
  String mosquesCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted mosques',
      one: '1 mosque',
      zero: 'No mosques',
    );
    return '$_temp0';
  }

  @override
  String get mosqueMyLocation => 'My location';

  @override
  String get mosqueLocationFailed =>
      'Couldn\'t read your location. Move the map by hand instead.';

  @override
  String get mosqueMapExpand => 'Open the map full screen';

  @override
  String get mosqueMapTitle => 'Choose the place';

  @override
  String get mosqueMapConfirm => 'Use this place';

  @override
  String get mosquesPlaceApart =>
      'This place is only for finding mosques. Your adhan times have not changed.';

  @override
  String get mosquesPrayerPlace => 'Change the adhan place in Prayer times';

  @override
  String get mosquesNoPlaceTitle => 'Find the nearest mosque';

  @override
  String get mosquesNoPlaceBody =>
      'Choose where to look: where you are now, or a place on the map. Your adhan times do not change.';

  @override
  String get mosquePlaceTitle => 'Search around another place';

  @override
  String get mosquePlaceHint =>
      'Move the map until the tip of the pin points at where to search';

  @override
  String get mosquePlaceNote =>
      'Only for finding mosques. The place of your prayer times stays as it is.';

  @override
  String get mosquePlaceSearch => 'Find mosques here';

  @override
  String get mosqueAddNameLabel => 'The mosque\'s name';

  @override
  String get mosqueCommentLabel => 'A word for the volunteers';

  @override
  String get mosqueAbout => 'About the mosque';

  @override
  String mosquePhoto(String name) {
    return 'A photo of $name';
  }

  @override
  String get mosquePhotoCommons =>
      'Photo from Wikimedia Commons: its author and licence';

  @override
  String get mosquePhotoPanoramax =>
      'Photo from Panoramax: its author and licence';

  @override
  String get recitationChannelName => 'Quran recitation';

  @override
  String get recitationControlPrevious => 'Previous';

  @override
  String get recitationControlNext => 'Next';

  @override
  String recitationSleepMinutesLeft(String minutes) {
    return '$minutes min left';
  }

  @override
  String get recitationSleepEndOfSurah => 'Until the end of the surah';

  @override
  String get recitationSleepEndOfJuz => 'Until the end of the juz';

  @override
  String get listenToolsTitle => 'Listen to the Quran';

  @override
  String get listenToolsTileSubtitle =>
      'A surah, an ayah or a passage, in the voice you choose';

  @override
  String get listenToolsKeywords =>
      'listen, listening, recitation, recite, reciter, audio, sound, quran, surah, car, sleep';

  @override
  String listenRangeAyah(String number) {
    return 'Ayah $number';
  }

  @override
  String listenRangeAyahs(String from, String to) {
    return 'Ayahs $from–$to';
  }

  @override
  String get listenOnce => 'Once';

  @override
  String get listenRepeatAyah => 'Repeat each ayah';

  @override
  String get listenRepeatPassage => 'Repeat the passage';

  @override
  String get listenSpeed => 'Speed';

  @override
  String get listenPassage => 'Passage';

  @override
  String get listenPassageLabel =>
      'Play a passage: choose the first and last ayah';

  @override
  String get listenRepeatForeverMark => '∞';

  @override
  String get listenRangeHafsNote =>
      'The numbers here follow the Hafs numbering.';

  @override
  String playerTotalEstimated(String time) {
    return 'About $time';
  }

  @override
  String get listenSpanTitle => 'Play a passage';

  @override
  String get listenSpanFrom => 'From';

  @override
  String get listenSpanTo => 'To';

  @override
  String listenSpanSurahLabel(String which, String name) {
    return '$which: choose the surah, now $name';
  }

  @override
  String get listenSpanPickSurah => 'Choose a surah';

  @override
  String listenSpanFromTo(
    String fromName,
    String fromAyah,
    String toName,
    String toAyah,
  ) {
    return 'From $fromName $fromAyah to $toName $toAyah';
  }

  @override
  String get listenSpanAddToPlaylist => 'Add to a playlist';

  @override
  String get listenCarResume => 'Continue where you stopped';

  @override
  String get listenCarStart => 'Start from Al-Fatiha';

  @override
  String listenCarBack(String seconds) {
    return '−$seconds s';
  }

  @override
  String listenCarForward(String seconds) {
    return '+$seconds s';
  }

  @override
  String listenCarBackSpoken(int count, String seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Back $seconds seconds',
      one: 'Back $seconds second',
    );
    return '$_temp0';
  }

  @override
  String listenCarForwardSpoken(int count, String seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Forward $seconds seconds',
      one: 'Forward $seconds second',
    );
    return '$_temp0';
  }

  @override
  String get listenCarExit => 'Leave car mode';

  @override
  String get listenModeCar => 'Car';

  @override
  String get listenModeSleep => 'Sleep';

  @override
  String get listenModeCarLabel => 'Car mode: big controls for driving';

  @override
  String get listenModeSleepLabel => 'Sleep: play and set a timer';

  @override
  String get listenContinueTitle => 'Continue where you stopped';

  @override
  String get listenNowPlaying => 'Playing now';

  @override
  String listenPlace(String surah, String ayah) {
    return '$surah · ayah $ayah';
  }

  @override
  String get listenResume => 'Continue listening';

  @override
  String listenResumeLabel(String place) {
    return 'Continue listening: $place';
  }

  @override
  String get listenInvite =>
      'Pick something to hear, and your place will be kept here.';

  @override
  String listenReadingLabel(String reading, String reciter) {
    return 'Reading and reciter: $reading, $reciter. Tap to change';
  }

  @override
  String get listenQuickTitle => 'Quick start';

  @override
  String get listenQuickBeginning => 'From the beginning';

  @override
  String listenQuickSurah(String name) {
    return 'Surah $name';
  }

  @override
  String get listenQuickKursi => 'Ayat al-Kursi';

  @override
  String listenQuickLabel(String what) {
    return 'Listen now: $what';
  }

  @override
  String get listenSurahsTitle => 'Surahs';

  @override
  String get listenSearchHint => 'Search for a surah';

  @override
  String get listenNoMatch => 'No surah has this name.';

  @override
  String get listenSavedFull => 'Saved on this phone';

  @override
  String get listenSavedPartial => 'Partly saved';

  @override
  String listenPlaySurah(String name) {
    return 'Listen to $name';
  }

  @override
  String get listenFromAyah => 'Play a passage…';

  @override
  String get listenFromAyahPrevious => 'Previous ayah number';

  @override
  String get listenFromAyahNext => 'Next ayah number';

  @override
  String get listenStorage =>
      'What you listen to is kept on this phone, so it plays again without a connection.';

  @override
  String get recBarListen => 'Listen';

  @override
  String get recBarAyahOnly => 'This ayah';

  @override
  String get recBarToEnd => 'To the end';

  @override
  String get recBarModeLabel => 'What to play';

  @override
  String get recBarReciterTooltip => 'Change reciter';

  @override
  String recBarReciterLabel(String name) {
    return 'Reciter: $name';
  }

  @override
  String get recBarPlay => 'Play';

  @override
  String get recBarPause => 'Pause';

  @override
  String get recBarNext => 'Next ayah';

  @override
  String get recBarPrevious => 'Previous ayah';

  @override
  String get recBarStop => 'Stop';

  @override
  String get recBarLoading => 'Loading';

  @override
  String get recBarProgress => 'Progress of this ayah';

  @override
  String get recBarRepeatTooltip => 'Repeat each ayah';

  @override
  String recBarRepeatLabel(String times) {
    return 'Repeat each ayah: $times';
  }

  @override
  String recBarRepeatTimes(String times) {
    return '×$times';
  }

  @override
  String get recBarRepeatForever => 'Without end';

  @override
  String get recBarSpeedTooltip => 'Playback speed';

  @override
  String recBarSpeedLabel(String speed) {
    return 'Speed: $speed';
  }

  @override
  String recBarSpeedValue(String speed) {
    return '×$speed';
  }

  @override
  String get recBarErrorOffline => 'No connection, this ayah is not saved';

  @override
  String get recBarErrorNotFound =>
      'This recording is not available for this reciter';

  @override
  String get recBarErrorBusy => 'The server is busy, try again in a moment';

  @override
  String get recBarErrorOther => 'This ayah could not be played';

  @override
  String get recBarRetry => 'Retry';

  @override
  String get playerOpen => 'Open the player';

  @override
  String get playerSleep => 'Sleep timer';

  @override
  String playerSleepSet(String what) {
    return 'Sleep timer: $what';
  }

  @override
  String playerSleepMinutes(String minutes) {
    return '$minutes minutes';
  }

  @override
  String get playerSleepEndOfSurah => 'Until the end of the surah';

  @override
  String get playerSleepEndOfJuz => 'Until the end of the juz';

  @override
  String playerSleepRemaining(String time) {
    return 'Stops in $time';
  }

  @override
  String playerSleepStopsAt(String time) {
    return 'Stops at $time';
  }

  @override
  String playerSleepStopsAbout(String time) {
    return 'Stops about $time';
  }

  @override
  String get playerSleepLastAyah => 'Stops after this ayah';

  @override
  String playerSleepExtend(String minutes) {
    return '+$minutes minutes';
  }

  @override
  String get playerSleepCancel => 'Cancel the timer';

  @override
  String get playerSleepScreen => 'Sleep screen';

  @override
  String get playerSleepChipSurah => 'End of surah';

  @override
  String get playerSleepChipJuz => 'End of juz';

  @override
  String get playerSleepStop => 'Stop the timer';

  @override
  String get playerSleepTapHint => 'Tap anywhere to show the controls';

  @override
  String get playerQueue => 'Playlist';

  @override
  String playerAyahOf(String number, String count) {
    return 'Ayah $number of $count';
  }

  @override
  String get playerQueueAyahs => 'Ayahs';

  @override
  String get playerQueueHideAyahs => 'Hide the ayahs';

  @override
  String playerQueueNext(String surah) {
    return 'Then $surah';
  }

  @override
  String get playerSleepStops => 'Stops';

  @override
  String get playerQueueCurrent => 'Playing now';

  @override
  String playerQueueJump(String title) {
    return 'Play $title';
  }

  @override
  String playerPlaylistName(String name) {
    return 'Playlist: $name';
  }

  @override
  String get playerSeek => 'Place in the surah';

  @override
  String playerSeekValue(String position, String total) {
    return '$position of $total';
  }

  @override
  String get playerTimeUnknown => '--:--';

  @override
  String get recPickerTitle => 'Reciter';

  @override
  String get recPickerReadings => 'Reading';

  @override
  String get recPickerAudioOnly =>
      'The reading here is for the sound only, the Mushaf stays as it is';

  @override
  String get recPickerSearchHint => 'Search for a reciter';

  @override
  String get recPickerNoMatch => 'No reciter has this name.';

  @override
  String get recPickerFavourites => 'Favourites';

  @override
  String get recPickerAll => 'All reciters, most listened to first';

  @override
  String get recPickerStyles => 'Choose how it is recited';

  @override
  String recPickerAddFavourite(String name) {
    return 'Add $name to favourites';
  }

  @override
  String recPickerRemoveFavourite(String name) {
    return 'Remove $name from favourites';
  }

  @override
  String get recStyleMurattal => 'Murattal';

  @override
  String get recStyleMujawwad => 'Mujawwad';

  @override
  String get recStyleMuallim => 'Teacher, with a pause to repeat';

  @override
  String get recStyleMuallimChildren => 'Teacher, children repeating';

  @override
  String playlistPauseNamed(String name) {
    return 'Pause $name';
  }

  @override
  String get playlistFromStart => 'From the start';

  @override
  String playlistLeftAt(String place) {
    return 'You stopped at $place';
  }

  @override
  String get playlistResume => 'Continue';

  @override
  String playlistLength(String time) {
    return '$time long';
  }

  @override
  String get playlistPaused => 'Paused';

  @override
  String playlistOpenNamed(String name) {
    return 'Open the playlist $name';
  }

  @override
  String playlistEntryOf(String at, String count) {
    return 'Passage $at of $count';
  }

  @override
  String playlistWholeLength(String time) {
    return 'The whole list: $time';
  }

  @override
  String playlistRepeatValue(String value) {
    return 'Repeat the list: $value';
  }

  @override
  String get playlistCopyEntry => 'Copy to another playlist';

  @override
  String get playlistHolds => 'Already in it';

  @override
  String playlistIn(String names) {
    return 'In $names';
  }

  @override
  String playlistInMore(String names, String count) {
    return 'In $names and $count more';
  }

  @override
  String get playlistsTitle => 'My playlists';

  @override
  String get playlistNew => 'New playlist';

  @override
  String get playlistNewTitle => 'Name the playlist';

  @override
  String get playlistNameLabel => 'Name';

  @override
  String get playlistCreate => 'Create';

  @override
  String get playlistSave => 'Save';

  @override
  String get playlistCancel => 'Cancel';

  @override
  String get playlistRenameTitle => 'Rename the playlist';

  @override
  String get playlistSeeAll => 'See all';

  @override
  String get playlistEmptyTitle => 'Make a list of what you listen to';

  @override
  String get playlistEmptyMessage =>
      'Gather passages from any surah and play them in one go.';

  @override
  String playlistPassages(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted passages',
      one: '1 passage',
      zero: 'Empty',
    );
    return '$_temp0';
  }

  @override
  String get playlistPlay => 'Play';

  @override
  String playlistPlayNamed(String name) {
    return 'Play $name';
  }

  @override
  String get playlistShuffle => 'Shuffle';

  @override
  String get playlistRepeatTitle => 'Repeat the list';

  @override
  String get playlistRename => 'Rename';

  @override
  String get playlistDelete => 'Delete';

  @override
  String playlistDeleteTitle(String name) {
    return 'Delete “$name”?';
  }

  @override
  String get playlistDeleteMessage =>
      'The list is removed from your phone. The Quran is not touched.';

  @override
  String playlistMore(String name) {
    return 'More about $name';
  }

  @override
  String playlistRangeOne(String surah, String ayah) {
    return '$surah $ayah';
  }

  @override
  String playlistRangeSame(String surah, String from, String to) {
    return '$surah $from–$to';
  }

  @override
  String playlistRangeCross(
    String fromSurah,
    String fromAyah,
    String toSurah,
    String toAyah,
  ) {
    return '$fromSurah $fromAyah → $toSurah $toAyah';
  }

  @override
  String get playlistCurrentReciter => 'Current reciter';

  @override
  String playlistPlayFrom(String name) {
    return 'Play from $name';
  }

  @override
  String get playlistChangeReciter => 'Change reciter';

  @override
  String get playlistReciterTitle => 'Reciter of this passage';

  @override
  String get playlistRemoveEntry => 'Remove';

  @override
  String get playlistEntryRemoved => 'Passage removed';

  @override
  String get playlistMoveUp => 'Move up';

  @override
  String get playlistMoveDown => 'Move down';

  @override
  String get playlistDragHandle => 'Hold and drag to reorder';

  @override
  String get playlistAddPassage => 'Add a passage';

  @override
  String get playlistDetailEmptyTitle => 'No passages yet';

  @override
  String get playlistDetailEmptyMessage => 'Add a passage to start listening.';

  @override
  String get playlistNotFound => 'This playlist no longer exists';

  @override
  String get playlistAddTitle => 'Add to a playlist';

  @override
  String get playlistFull => 'This list is full';

  @override
  String get playlistLoadError => 'Couldn\'t load your playlists';

  @override
  String get playlistFailed => 'Couldn\'t save the change';

  @override
  String get playlistDefaultPrefix => 'Playlist';

  @override
  String get recStorageTitle => 'Recitation storage';

  @override
  String get recStorageTileSubtitle =>
      'What is saved on your phone and the space it takes';

  @override
  String get recStorageLink => 'Storage';

  @override
  String get recStorageTotalLabel => 'Space used by recitation';

  @override
  String recStorageKb(String n) {
    return '$n KB';
  }

  @override
  String recStorageMb(String n) {
    return '$n MB';
  }

  @override
  String recStorageGb(String n) {
    return '$n GB';
  }

  @override
  String get recStorageAgoNow => 'just now';

  @override
  String recStorageAgoMinutes(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted minutes ago',
      one: '1 minute ago',
    );
    return '$_temp0';
  }

  @override
  String recStorageAgoHours(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted hours ago',
      one: '1 hour ago',
    );
    return '$_temp0';
  }

  @override
  String recStorageAgoDays(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted days ago',
      one: '1 day ago',
    );
    return '$_temp0';
  }

  @override
  String recStorageAgoMonths(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted months ago',
      one: '1 month ago',
    );
    return '$_temp0';
  }

  @override
  String get basmalaName => 'Basmala';

  @override
  String get istiadhaName => 'Isti\'adha';

  @override
  String get recStorageSurahWhole => 'The whole surah, one recording';

  @override
  String get recStorageEmptyTitle => 'No recitation saved yet';

  @override
  String get recStorageEmptyMessage =>
      'Each ayah is saved automatically when you listen to it.';

  @override
  String get recStorageError => 'Could not read what is saved';

  @override
  String get recStorageLimitTitle => 'Space limit';

  @override
  String get recStorageLimitHint =>
      'When it is reached, what you listened to longest ago goes first. The current reciter stays. Downloads are never removed and do not count.';

  @override
  String get recStorageCapNone => 'No limit';

  @override
  String get recKeepShort => 'Auto-save';

  @override
  String get recKeepTitle => 'Keep what I listen to';

  @override
  String get recKeepOn =>
      'It stays on the phone, to play again with no internet';

  @override
  String get recKeepOff => 'Listening online only: nothing new is kept';

  @override
  String get recKeepOffTitle => 'Stop keeping what you listen to?';

  @override
  String get recKeepOffMessage =>
      'Nothing new will be kept, so every listen will need the internet and use your data.';

  @override
  String get recKeepOffStays =>
      'What is kept already, and your downloads, stay as they are.';

  @override
  String get recKeepOffConfirm => 'Stop keeping';

  @override
  String recHeardHintOff(String size) {
    return '$size · from earlier listening, nothing is added';
  }

  @override
  String get recHeardTitle => 'Kept from listening';

  @override
  String recHeardHint(String size) {
    return '$size · kept on its own, to play again with no internet';
  }

  @override
  String get recHeardClearTitle => 'Delete what was kept from listening?';

  @override
  String get recHeardClearMessage =>
      'It is fetched again when you listen. Downloads stay.';

  @override
  String recHeardPart(String from, String to) {
    return 'Kept from $from to $to';
  }

  @override
  String recHeardAyahs(String from, String to) {
    return 'Ayah $from to ayah $to';
  }

  @override
  String recHeardOneAyah(String ayah) {
    return 'Ayah $ayah';
  }

  @override
  String recHeardWithin(String ayah) {
    return 'Part of ayah $ayah';
  }

  @override
  String get recHeardInfo => 'Ayahs kept';

  @override
  String get recHeardInUse => 'It is playing now: delete it after you stop.';

  @override
  String recHeardSurahClearTitle(String surah) {
    return 'Delete what is kept of $surah?';
  }

  @override
  String get recLowSpace =>
      'Little space is left on the phone: the recitation plays, but what you hear is not kept.';

  @override
  String get recStorageCleanTitle => 'Clean up old recitation';

  @override
  String recStorageCleanHint(String days) {
    return 'Removes what you did not listen to for $days days';
  }

  @override
  String recStorageCleanFreed(String size) {
    return '$size freed';
  }

  @override
  String get recStorageCleanNothing => 'Nothing old to remove';

  @override
  String get recStorageDangerTitle => 'Delete';

  @override
  String recStorageDownloaded(String size) {
    return '$size · what you downloaded';
  }

  @override
  String recStorageVideos(String size) {
    return '$size · videos and their backgrounds';
  }

  @override
  String get recStorageCleanAsk => 'Delete the old ones?';

  @override
  String get recStorageLimitAsk => 'Lower the limit?';

  @override
  String recStorageLimitAskMessage(String size) {
    return 'What is kept takes $size, more than the new limit: the oldest is deleted.';
  }

  @override
  String get recListenedSurahs => 'Kept surahs';

  @override
  String get videosEmptyTitle => 'No videos yet';

  @override
  String get recStorageDeleteAll => 'Delete all saved recitation';

  @override
  String get recStorageDeleteAllTitle => 'Delete all saved recitation?';

  @override
  String recStorageDeleteAllMessage(String size) {
    return '$size will be freed, your downloads included. Ayahs are saved again as you listen.';
  }

  @override
  String recStorageDeleteSurahMessage(String size) {
    return '$size will be freed.';
  }

  @override
  String get recStorageDeleteConfirm => 'Delete';

  @override
  String get recStorageCancel => 'Cancel';

  @override
  String recStorageDeleted(String size) {
    return '$size freed';
  }

  @override
  String get recStorageDeleteFailed => 'Could not delete';

  @override
  String get playlistAddAction => 'Add';

  @override
  String playlistAddedCount(String count) {
    return 'Added ✓ ($count)';
  }

  @override
  String playlistReciterChip(String name) {
    return 'Reciter: $name';
  }

  @override
  String playlistSelectedCount(String count) {
    return '$count selected';
  }

  @override
  String get selectAll => 'Select all';

  @override
  String deletePickedTitle(String count) {
    return 'Delete the selected ($count)?';
  }

  @override
  String get playlistSelect => 'Select';

  @override
  String get playlistAddCurrentTitle => 'Add what is playing';

  @override
  String get playlistCurrentSurah => 'The current surah';

  @override
  String get playlistCurrentAyah => 'The current ayah';

  @override
  String playlistCurrentPassage(String span) {
    return 'The passage playing ($span)';
  }

  @override
  String get playlistAddCurrent => 'Add what is playing to a playlist';

  @override
  String get dlTitle => 'Downloads';

  @override
  String get dlTileHint => 'Listen without internet';

  @override
  String dlTileActive(String percent) {
    return 'Downloading… $percent%';
  }

  @override
  String get dlComing => 'Not finished yet';

  @override
  String get dlOnPhone => 'On your phone';

  @override
  String get dlShowAll => 'All';

  @override
  String get dlShowSurahs => 'Surahs';

  @override
  String get dlShowJuz => 'Juz';

  @override
  String get dlShowAyahs => 'Ayahs';

  @override
  String get dlShowPlaylists => 'In my playlists';

  @override
  String get dlPauseAll => 'Pause all';

  @override
  String get dlResumeAll => 'Resume all';

  @override
  String get dlDeleteAll => 'Delete all';

  @override
  String get dlDeleteAllMessage =>
      'What you downloaded in this voice goes from the phone. You can download it again.';

  @override
  String get savedMore => 'Show all';

  @override
  String get savedLess => 'Show less';

  @override
  String savedCount(int count, String number) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$number recitations',
      one: '1 recitation',
    );
    return '$_temp0';
  }

  @override
  String get dlNew => 'New download';

  @override
  String get dlDownload => 'Download';

  @override
  String get dlDownloadPlaylist => 'Download the playlist';

  @override
  String get dlPlaylistSaved => 'The playlist is downloaded';

  @override
  String dlDownloadName(String name) {
    return 'Download $name';
  }

  @override
  String get dlSaved => 'Downloaded';

  @override
  String get dlWhole => 'The whole Mushaf';

  @override
  String dlJuz(String number) {
    return 'Juz $number';
  }

  @override
  String get dlJuzPick => 'A juz';

  @override
  String get dlSurahs => 'Surahs I choose';

  @override
  String get dlPassage => 'A passage';

  @override
  String dlSurahsConfirm(String count) {
    return 'Download the chosen ($count)';
  }

  @override
  String dlStarted(String size) {
    return 'Downloading, about $size';
  }

  @override
  String get dlAlready => 'Already downloaded';

  @override
  String get dlOffline => 'No internet. Connect, then download.';

  @override
  String dlNoSpace(String size, String free) {
    return 'Not enough space on the phone: the download is about $size and $free are free.';
  }

  @override
  String dlConfirmTitle(String size) {
    return 'Download about $size?';
  }

  @override
  String get dlConfirmMobile =>
      'You are on mobile data, which you may pay for.';

  @override
  String get dlConfirmLarge =>
      'This is a large download. It can be paused at any time.';

  @override
  String dlStartedSurahs(String size) {
    return 'Downloading, about $size. This voice is kept as one recording for each whole surah, so the whole surah is saved.';
  }

  @override
  String get dlConfirmSurahs =>
      'This voice is kept as one recording for each whole surah, so the whole surah is downloaded even for a few ayahs.';

  @override
  String dlStatusDownloading(String at, String of, String percent) {
    return 'Downloading · surah $at of $of · $percent%';
  }

  @override
  String dlStatusWaiting(String percent) {
    return 'Waiting its turn · $percent%';
  }

  @override
  String dlStatusPaused(String percent) {
    return 'Paused · $percent%';
  }

  @override
  String dlStatusFailed(String percent) {
    return 'Not finished · $percent%. Check the internet and try again.';
  }

  @override
  String dlStatusNoSpace(String percent) {
    return 'Not finished · $percent%. The phone is out of space: free some and try again.';
  }

  @override
  String get dlPause => 'Pause';

  @override
  String get dlResume => 'Resume';

  @override
  String get dlRetry => 'Try again';

  @override
  String get dlDelete => 'Delete download';

  @override
  String dlDeleteTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get dlDeleteMessage =>
      'Its audio leaves the phone. You can download it again.';

  @override
  String dlPlayName(String name) {
    return 'Play $name';
  }

  @override
  String get dlEmptyTitle => 'Nothing downloaded yet';

  @override
  String get dlEmptyMessage =>
      'Download surahs, a juz or the whole Mushaf to listen without internet.';

  @override
  String get voiceNoticeTitle => 'Downloading the adhan voice';

  @override
  String get tafsirNoticeTitle => 'Downloading the tafsir';

  @override
  String get fileNoticeFailedTitle => 'The download stopped';

  @override
  String get dlBackgroundNote =>
      'Downloads go on when you leave the app. If the app is force-closed, they carry on when you open it again.';

  @override
  String dlVoiceTitle(String name) {
    return 'Change the reciter to $name?';
  }

  @override
  String dlVoiceMessage(String size) {
    return 'The voice will change. These ayahs are not downloaded in this voice, so they need the internet (about $size).';
  }

  @override
  String dlVoiceOffline(String name) {
    return 'These ayahs are not downloaded in the voice of $name and there is no internet, so the reciter cannot be changed now.';
  }

  @override
  String get dlVoiceChange => 'Change';

  @override
  String get dlVoiceChangeDownload => 'Change and download';

  @override
  String get dlCancel => 'Cancel';

  @override
  String get dlOk => 'OK';

  @override
  String get dlNoticeTitle => 'Downloading the recitation';

  @override
  String get dlNoticeBody => 'It goes on while you use your phone.';

  @override
  String get dlNoticeFailedTitle => 'The recitation download stopped';

  @override
  String get dlNoticeFailedBody => 'Open the app to try again.';

  @override
  String get privacyPolicyOpenBrowser => 'Open in browser';

  @override
  String get consentTitle => 'Before you start';

  @override
  String get consentIntro =>
      'Read the privacy policy and agree to it to use the app. Apart from fetching this page, nothing is sent before you agree.';

  @override
  String get consentAgree => 'Agree and continue';

  @override
  String get consentDecline => 'I do not agree';

  @override
  String get consentDeclinedTitle => 'We cannot go on without your agreement';

  @override
  String get consentDeclinedBody =>
      'The app can only be used once you agree to the privacy policy. You can close it now and come back whenever you like.';

  @override
  String get consentReadAgain => 'Back to the policy';

  @override
  String get consentCloseApp => 'Close the app';

  @override
  String get consentOtherLanguage => 'العربية';

  @override
  String get policyUpdatedTitle => 'The privacy policy was updated';

  @override
  String get policyUpdatedIntro =>
      'Please read the new text and agree to it to go on.';

  @override
  String dlPauseName(String name) {
    return 'Pause downloading $name';
  }

  @override
  String dlResumeName(String name) {
    return 'Resume downloading $name';
  }

  @override
  String dlPartOfName(String name) {
    return '$name is part of a larger download';
  }

  @override
  String get playlistAddSurahs => 'Add surahs';

  @override
  String playlistAddSurahsConfirm(String count) {
    return 'Add selected ($count)';
  }

  @override
  String get teachingTitle => 'Teaching children';

  @override
  String get teachingTileSubtitle =>
      'Every surah, repeated after a teacher, starting with Al-Fatiha and Juz Amma';

  @override
  String get teachingKeywords =>
      'child, children, kids, teach, teaching, learn, memorise, memorize, hifz, juz amma, repeat, surahs';

  @override
  String get teachingIntro =>
      'Listen together and let your child repeat after the teacher. A little every day is best.';

  @override
  String teachingMemorisedCount(String done, String total) {
    return 'Memorised $done of $total surahs';
  }

  @override
  String get teachingMemorised => 'Memorised';

  @override
  String get teachingMarkMemorised => 'This surah is memorised';

  @override
  String get teachingPlay => 'Listen and repeat';

  @override
  String get teachingPause => 'Pause';

  @override
  String get teachingFromStart => 'From the start of the surah';

  @override
  String teachingAyahOf(String ayah, String total) {
    return 'Ayah $ayah of $total';
  }

  @override
  String get teachingRepeatTitle => 'Times each ayah is repeated';

  @override
  String get teachingTeacherTitle => 'Teacher';

  @override
  String get teachingTeacherChildren => 'With children';

  @override
  String get teachingTeacherPause => 'With a pause';

  @override
  String get teachingTeacherChildrenNote =>
      'Sheikh Al-Minshawi recites and children repeat after each part.';

  @override
  String get teachingTeacherPauseNote =>
      'Sheikh Al-Husary recites, then stays silent for your child to repeat.';

  @override
  String get teachingOffline =>
      'Download this surah to hear it without internet';

  @override
  String get teachingLoadError => 'The surahs could not be loaded';

  @override
  String teachingContinue(String surah, String ayah) {
    return 'Continue: $surah, ayah $ayah';
  }

  @override
  String get teachingDoneTitle => 'Well done!';

  @override
  String teachingDoneMessage(String surah) {
    return 'You finished $surah.';
  }

  @override
  String get teachingDoneMemorised => 'Mark as memorised';

  @override
  String get teachingDoneAgain => 'Hear it again';

  @override
  String teachingDoneNext(String surah) {
    return 'Next surah: $surah';
  }

  @override
  String get teachingSearchHint => 'Search for a surah';

  @override
  String get teachingNoMatch => 'No surah has this name.';

  @override
  String get teachingStart => 'Start with Al-Fatiha';

  @override
  String get teachingGroupFirst => 'Start here';

  @override
  String get teachingGroupFirstNote =>
      'Al-Fatiha and Juz Amma, from An-Nas to An-Naba';

  @override
  String get teachingGroupRest => 'The other surahs';

  @override
  String get teachingGroupRestNote => 'From Al-Mursalat back to Al-Baqara';

  @override
  String get teachingGroupFirstNotePages =>
      'Al-Fatiha and Juz Amma, a page at a time from the end of the Mushaf';

  @override
  String get teachingOrderTitle => 'Order of the surahs';

  @override
  String get teachingOrderBackwards => 'Back from An-Nas';

  @override
  String get teachingOrderByPage => 'From the last page';

  @override
  String get teachingOrderBackwardsNote =>
      'Al-Fatiha first, then An-Nas, Al-Falaq and Al-Ikhlas, back to An-Naba.';

  @override
  String get teachingOrderByPageNote =>
      'Al-Fatiha first, then the page of Al-Ikhlas (Al-Ikhlas, Al-Falaq, An-Nas), then the page of Al-Kafirun (Al-Kafirun, An-Nasr, Al-Masad), and so on, a page at a time backwards.';

  @override
  String teachingGroupProgress(String note, String done, String total) {
    return '$note · $done of $total memorised';
  }

  @override
  String get offlineHubTitle => 'Offline';

  @override
  String get offlineHubSubtitle =>
      'The Mushaf, tafsirs and recitations kept on your phone';

  @override
  String get offlineHubMushaf => 'Printed Mushaf';

  @override
  String get offlineHubTafsir => 'Tafsirs';

  @override
  String get offlineHubTafsirSubtitle =>
      'Download a whole tafsir to read it without internet';

  @override
  String get tafsirDownloadsIntro =>
      'Download only the tafsir you read, and it opens without internet. Al-Muyassar is always in the app.';

  @override
  String tafsirDownloadSurahs(String done, String total) {
    return '$done of $total surahs on the phone';
  }

  @override
  String get tafsirDownloadOffline => 'No internet. What arrived is kept.';

  @override
  String get tafsirDownloadStopped => 'The download stopped. Try again.';

  @override
  String tafsirDeleteBody(String size) {
    return '$size MB will be deleted. You can download it again any time.';
  }

  @override
  String get textFallbackBar => 'No internet · typeset Mushaf';

  @override
  String get textFallbackPrinted => 'Printed';

  @override
  String get textFallbackStillOffline =>
      'Still no internet, and this page is not saved on your phone.';

  @override
  String get arbaeenTitle => 'Forty Hadith of an-Nawawi';

  @override
  String get arbaeenTileSubtitle =>
      'The great hadith of the religion: read them, learn them, test yourself';

  @override
  String get arbaeenKeywords =>
      'arbaeen, forty hadith, forty, nawawi, hadith, sunnah, memorise, memorize, learn, prophet';

  @override
  String get arbaeenIntro =>
      'Forty-two hadith that an-Nawawi gathered, each a foundation of the religion. Read one, learn it, then test yourself.';

  @override
  String get arbaeenSearchHint => 'Search the hadith';

  @override
  String get arbaeenNoMatch => 'No hadith has these words';

  @override
  String get arbaeenStart => 'Start with the first hadith';

  @override
  String arbaeenContinue(String number) {
    return 'Continue: hadith $number';
  }

  @override
  String arbaeenMemorisedCount(String done, String total) {
    return 'Learnt $done of $total hadith';
  }

  @override
  String get arbaeenTodayTitle => 'Hadith of the day';

  @override
  String get arbaeenListTitle => 'All the hadith';

  @override
  String arbaeenHadithTitle(String number) {
    return 'Hadith $number';
  }

  @override
  String get arbaeenLearnt => 'Learnt';

  @override
  String get arbaeenTakhrij => 'Where it is from';

  @override
  String get arbaeenCopied => 'Hadith copied';

  @override
  String get arbaeenMarkLearnt => 'I learnt it';

  @override
  String get arbaeenTest => 'Test myself';

  @override
  String get arbaeenTestEnd => 'End the test';

  @override
  String get arbaeenTestHint =>
      'Say each part from memory, then touch it to see if you were right.';

  @override
  String get arbaeenRevealAll => 'Show all';

  @override
  String get arbaeenHideAll => 'Hide all';

  @override
  String get arbaeenHiddenPart => 'A part to say, touch to show';

  @override
  String get arbaeenPrevious => 'Previous hadith';

  @override
  String get arbaeenNext => 'Next hadith';

  @override
  String get arbaeenLoadError => 'The hadith could not be opened';

  @override
  String get creditsArbaeen =>
      'Forty Hadith of an-Nawawi: the Arabic text of the edition in hadith-api (The Unlicense), https://github.com/fawazahmed0/hadith-api, as it is, cut into who narrated it, the words and who collected it. Bundled and checked by checksum.';

  @override
  String get creditsPrayerHadith =>
      'Prayer reminder hadith: the words of hadith in Sahih al-Bukhari and Sahih Muslim, cut from the Arabic editions in hadith-api (The Unlicense), https://github.com/fawazahmed0/hadith-api, with their narrators and numbers. Bundled and checked by checksum.';

  @override
  String get permNotificationsTitle => 'Notifications are off';

  @override
  String get permNotificationsPrayer =>
      'Without notifications, the prayer time alerts and «prayer is near» will not reach you.';

  @override
  String get permNotificationsAdhan =>
      'Without notifications, the adhan will not play when the prayer time comes in.';

  @override
  String get permNotificationsIqama =>
      'Without notifications, the iqama reminder will not reach you.';

  @override
  String get permNotificationsAlarms =>
      'Without notifications the alarm does not work: no screen, no Stop or Snooze.';

  @override
  String get permNotificationsReminders =>
      'Without notifications the reminders you turned on will not arrive: adhkar, reading, fasting and your own.';

  @override
  String get permNotificationsHadith =>
      'Without notifications the hadith reminder will not reach you.';

  @override
  String get permPrivacyPoint =>
      'The app sends only what you turn on, and no ads.';

  @override
  String get permChangePoint =>
      'You can turn it off again in Settings whenever you like.';

  @override
  String get permExactTitle => 'Exact timing is not allowed';

  @override
  String get permExactBody =>
      'Android needs the «Alarms & reminders» permission for alerts to come on the minute. Without it they can come late, most of all while the phone sleeps.';

  @override
  String get permExactAlarmsPoint =>
      'An alarm that comes more than ten minutes late does not ring: you get a notice that you missed it.';

  @override
  String get permFullScreenTitle => 'The alarm cannot fill the screen';

  @override
  String get permBatteryTitle => 'Battery saving can stop it';

  @override
  String get permBatteryBody =>
      'Your phone may stop the app to save battery, and the alert never comes. Set the app\'s battery use to Unrestricted.';

  @override
  String get permVolumeTitle => 'The alarm volume is off';

  @override
  String get permVolumeBody =>
      'The alarm volume on your phone is at zero, so the alarm would vibrate or fill the screen in silence.';

  @override
  String get permLocationTitle => 'The place could not be read';

  @override
  String get permLocationPrivacy =>
      'Your place is used for prayer times, the qibla and nearby mosques.';

  @override
  String get permLocationRetry => 'Try again';

  @override
  String get permAllow => 'Allow';

  @override
  String get permOpenSettings => 'Open settings';

  @override
  String get permSoundSettings => 'Open sound settings';

  @override
  String get permHowTo => 'I don\'t know how to turn it on';

  @override
  String get guideTitle => 'How to turn it on';

  @override
  String get guideVersionNote =>
      'Menu names can differ a little between versions. If you cannot find an option, search for its name in Settings.';

  @override
  String get guideOpenNotifications => 'Open notification settings';

  @override
  String get guideOpenExact => 'Open Alarms & reminders';

  @override
  String get guideOpenFullScreen => 'Open full screen settings';

  @override
  String get guideOpenBattery => 'Open the app\'s and battery settings';

  @override
  String get guideOpenAutostart => 'Open auto start';

  @override
  String get guideThisPhone => 'Your phone';

  @override
  String get guideAndroidGeneral => 'Android (general)';

  @override
  String get guideTopicNotifications => 'Allowing notifications';

  @override
  String get guideTopicExact => 'Alarms & reminders';

  @override
  String get guideTopicFullScreen => 'Full screen alarm';

  @override
  String get guideTopicBackground => 'Running in the background';

  @override
  String get guideTopicLocation => 'Allowing your place';

  @override
  String get guideTopicVolume => 'Raising the alarm volume';

  @override
  String guideNotificationsAndroid(String app) {
    return 'Open Settings, then Apps, then $app.\nTap Notifications and turn on Allow notifications.\nCheck that none of its notification categories is off.';
  }

  @override
  String guideNotificationsXiaomi(String app) {
    return 'Open Settings, then Apps, then Manage apps, then $app, then Notifications.\nTurn on Show notifications.\nIn Other permissions, turn on Show on Lock screen and Display pop-up windows while running in the background.';
  }

  @override
  String guideNotificationsIphone(String app) {
    return 'Open Settings, then Notifications, then $app.\nTurn on Allow Notifications, and keep Sounds and Banners on.';
  }

  @override
  String guideExactAndroid(String app) {
    return 'Open Settings, then Apps, then Special app access.\nTap Alarms & reminders.\nTurn on $app.';
  }

  @override
  String guideExactSamsung(String app) {
    return 'Open Settings, then Apps.\nTap the menu (⋮), then Special access, then Alarms and reminders.\nTurn on $app.';
  }

  @override
  String guideFullScreenAndroid(String app) {
    return 'Open Settings, then Apps, then Special app access.\nTap Full screen notifications.\nTurn on $app.';
  }

  @override
  String guideFullScreenXiaomi(String app) {
    return 'Open Settings, then Apps, then Manage apps, then $app.\nTap Other permissions.\nTurn on Show on Lock screen, and Display pop-up windows while running in the background.';
  }

  @override
  String guideFullScreenIphone(String app) {
    return 'Open Settings, then Apps, then $app.\nTurn on Alarms.';
  }

  @override
  String guideBackgroundSamsung(String app) {
    return 'Open Settings, then Apps, then $app, then Battery, and choose Unrestricted.\nGo back to Settings, then Battery, then Background usage limits.\nCheck $app is not in Sleeping apps or Deep sleeping apps, and add it to Never sleeping apps.';
  }

  @override
  String guideBackgroundXiaomi(String app) {
    return 'Open Settings, then Apps, then Manage apps, then $app.\nTurn on Autostart.\nTap Battery saver and choose No restrictions.\nOpen recent apps, press and hold $app and tap the lock, so it is not closed.';
  }

  @override
  String guideBackgroundHuawei(String app) {
    return 'Open Settings, then Battery, then App launch.\nFind $app and turn off Manage automatically.\nIn the window that opens, turn on Auto-launch, Secondary launch and Run in background, then confirm.';
  }

  @override
  String guideBackgroundHonor(String app) {
    return 'Open Settings and search for App launch.\nTurn off the switch of $app.\nIn the window that opens, choose Manage manually and turn on Auto-launch and Run in background.';
  }

  @override
  String guideBackgroundOppo(String app) {
    return 'Open Settings, then Apps, then App management, then $app.\nTap Battery usage and turn on Allow background activity and Allow auto launch.\nOn Realme phones you may find them under Battery, then App battery management.';
  }

  @override
  String guideBackgroundOneplus(String app) {
    return 'Open Settings, then Apps, then App management, then $app, then Battery usage, and turn on Allow background activity.\nThen Battery, then Battery optimization: choose $app, then Don\'t optimize.\nIf you see Auto-launch, turn it on.';
  }

  @override
  String guideBackgroundVivo(String app) {
    return 'Open Settings, then Apps, then Special app access, then Autostart, and turn it on for $app.\nThen Battery, then Background power consumption management, and allow $app.\nOn some versions these are in the i Manager app.';
  }

  @override
  String guideBackgroundPixel(String app) {
    return 'Open Settings, then Apps, then $app.\nTap App battery usage.\nTurn on Allow background usage and choose Unrestricted.';
  }

  @override
  String guideBackgroundAndroid(String app) {
    return 'Open Settings, then Apps, then $app, then Battery, and choose Unrestricted or No restrictions.\nIf you see Autostart or Battery optimization, allow $app there.';
  }

  @override
  String guideBackgroundIphone(String app) {
    return 'Open Settings, then General, then Background App Refresh, and turn it on for $app.\nDo not swipe $app away from the app switcher, and open it every day or two.';
  }

  @override
  String guideLocationAndroid(String app) {
    return 'Open Settings, then Apps, then $app, then Permissions, then Location.\nChoose Allow only while using the app.\nCheck that Location is on for the phone.';
  }

  @override
  String guideLocationIphone(String app) {
    return 'Open Settings, then Privacy & Security, then Location Services, and check it is on.\nChoose $app, then While Using the App.';
  }

  @override
  String get guideVolumeAndroid =>
      'Press the volume up button, open the sound sliders and raise Alarm.\nOr in Settings, then Sound, raise Alarm volume.';

  @override
  String get guideVolumeIphone =>
      'Open Settings, then Sounds & Haptics.\nRaise Ringtone and Alert Volume.';

  @override
  String get alarmVolumeOff =>
      'The alarm volume on your phone is at zero: you will not hear the alarm.';

  @override
  String get alarmsStopNote =>
      'If the app is force stopped, closed by a battery saver, or not let start by itself, every alarm is removed until you open the app again.';

  @override
  String get adhanStopNote =>
      'If the app is force stopped, closed by a battery saver, or not let start by itself, the adhan and prayer alerts stop until you open the app again.';

  @override
  String get alarmMissedTitle => 'You missed an alarm';

  @override
  String get alarmsMissedTitle => 'You missed alarms';

  @override
  String get alarmMissedHint =>
      'It did not ring on time: the phone was off, the app was stopped, or exact timing was not allowed. Open the app to check the permissions.';

  @override
  String get alarmMissedChannel => 'Missed alarms';

  @override
  String get permAlarmKitTitle => 'Alarms are not allowed';

  @override
  String get alarmsBatteryNote =>
      'Battery saving can stop an alarm or hold it back. Open the app\'s settings, then Battery, and choose Unrestricted (on some phones: No restrictions, or turn on Auto-start).';

  @override
  String get mushafCoverTitle => 'The Noble Quran';

  @override
  String get mushafCoverOpen => 'Open the Mushaf';

  @override
  String get fastingTimeShared => 'One time for all the fasting reminders';

  @override
  String get mushafCloseHintFront =>
      'Swipe right to left to close the Mushaf and see its cover';

  @override
  String get mushafCloseHintBack =>
      'Swipe left to right to close the Mushaf on its back';

  @override
  String get occasionsTitle => 'Occasions';

  @override
  String get occasionsTileSubtitle =>
      'How long until Ramadan, the Eids and the blessed days';

  @override
  String get occasionsKeywords =>
      'occasion, occasions, ramadan, eid, isra, miraj, dhul hijjah, arafah, ashura, hijri new year, zakat al-fitr';

  @override
  String get occasionNewYear => 'Hijri New Year';

  @override
  String get occasionAshura => 'Ashura';

  @override
  String get occasionIsraMiraj => 'Remembrance of al-Isra\' and al-Mi\'raj';

  @override
  String get occasionRamadan => 'First of Ramadan';

  @override
  String get occasionLastTen => 'The last ten nights of Ramadan';

  @override
  String get occasionZakatFitr => 'Zakat al-Fitr';

  @override
  String get occasionEidFitr => 'Eid al-Fitr';

  @override
  String get occasionDhulHijjah => 'The ten days of Dhu al-Hijjah';

  @override
  String get occasionArafah => 'The Day of Arafah';

  @override
  String get occasionEidAdha => 'Eid al-Adha';

  @override
  String get occasionNewYearNotice =>
      'Tomorrow is the first of Muharram, a new Hijri year.';

  @override
  String get occasionIsraMirajNotice =>
      'Tomorrow is 27 Rajab, the date al-Isra\' and al-Mi\'raj is commonly remembered on; the date is not established.';

  @override
  String get occasionRamadanNotice =>
      'By the calendar, Ramadan begins tomorrow. May Allah let you fast and pray through it.';

  @override
  String get occasionLastTenNotice =>
      'The last ten nights have begun, and Laylat al-Qadr is among them.';

  @override
  String get occasionZakatFitrNotice =>
      'Remember Zakat al-Fitr before the Eid prayer.';

  @override
  String get occasionDhulHijjahNotice =>
      'The ten days of Dhu al-Hijjah begin tomorrow; good deeds in them are dearest to Allah.';

  @override
  String occasionIn(int days, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'In $count days',
      one: 'Tomorrow',
      zero: 'Today',
    );
    return '$_temp0';
  }

  @override
  String get occasionsNote =>
      'The reminder comes at 9 pm the evening before. Dates follow the Umm al-Qura calendar and may differ by a day from the moon sighting where you are. Ashura and Arafah are reminded of with the fasting reminders, the Eids with the prayer alerts.';

  @override
  String fridayAyahSource(String number) {
    return 'Surat al-Jumu\'ah, ayah $number';
  }

  @override
  String get prayerAyahPageTitle => 'An ayah about the prayer';

  @override
  String get prayerAyahCopy => 'Copy the ayah';

  @override
  String playerSkipBack(int count, String seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Back $seconds seconds',
      one: 'Back $seconds second',
    );
    return '$_temp0';
  }

  @override
  String playerSkipForward(int count, String seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Forward $seconds seconds',
      one: 'Forward $seconds second',
    );
    return '$_temp0';
  }

  @override
  String get playerNextSurah => 'Next surah';

  @override
  String get playerPreviousSurah => 'Previous surah';

  @override
  String get playerButtons => 'Player buttons';

  @override
  String get playerSkipLength => 'Back and forward jump';

  @override
  String playerSeconds(String seconds) {
    return '${seconds}s';
  }

  @override
  String get playerStepUnit => 'Previous and next move by';

  @override
  String get playerStepAyah => 'Ayah';

  @override
  String get playerStepSurah => 'Surah';

  @override
  String indexPageShort(String page) {
    return 'p. $page';
  }

  @override
  String get playlistAddShort => 'Add to list';

  @override
  String get videoBackgroundChoose => 'Choose';

  @override
  String get videoBackgroundAdjust => 'Adjust';

  @override
  String get videoBrightness => 'Brightness';

  @override
  String get videoContrast => 'Contrast';

  @override
  String get videoSaturation => 'Saturation';

  @override
  String get videoAddPicture => 'Add picture';

  @override
  String videoPictureNumber(String number) {
    return 'Picture $number';
  }

  @override
  String get videoPictureHint =>
      'Drag it on the video; pinch or turn it with two fingers. Set when it shows on the timeline.';

  @override
  String get videoPictureScale => 'Picture size';

  @override
  String get videoPictureTilt => 'Picture tilt';

  @override
  String get videoPictureHeight => 'Picture height';

  @override
  String get videoPictureRemove => 'Remove this picture';

  @override
  String get timelineStickerShort => 'Sticker';

  @override
  String get videoMushaf => 'Mushaf page';

  @override
  String get videoMushafHint =>
      'No background: the Mushaf as you read it, the recited ayah highlighted';

  @override
  String get videoMushafFailed =>
      'The Mushaf pages could not be loaded. Check the connection and try again.';

  @override
  String get videoToolsTitle => 'Ayah video';

  @override
  String get videoToolsSubtitle =>
      'Make a video of ayahs with a reciter and share it';

  @override
  String get videoToolsKeywords =>
      'video, reel, story, clip, design, share, recitation, ayah, edit';

  @override
  String get toolsGroupPrayer => 'Prayer';

  @override
  String get toolsGroupDhikr => 'Adhkar and duas';

  @override
  String get toolsGroupLearn => 'Learning and occasions';

  @override
  String get videoAction => 'Video';

  @override
  String get videoTitle => 'Ayah video';

  @override
  String get videoTabAyahs => 'Ayahs';

  @override
  String get videoTabBackground => 'Background';

  @override
  String get videoTabSound => 'Sound';

  @override
  String get videoTabStyle => 'Style';

  @override
  String videoShare(String length) {
    return 'Share video · $length';
  }

  @override
  String get videoShareWaiting => 'Share video';

  @override
  String get videoPlay => 'Play preview';

  @override
  String get videoPause => 'Pause preview';

  @override
  String get videoCutTitle => 'Trim';

  @override
  String get videoStartsAt => 'Starts at';

  @override
  String get videoStopsAt => 'Stops at';

  @override
  String get videoStartLess => 'Start at the previous stop';

  @override
  String get videoStartMore => 'Start at the next stop';

  @override
  String get videoEndLess => 'Stop at the previous stop';

  @override
  String get videoEndMore => 'Stop at the next stop';

  @override
  String videoPhrase(String number) {
    return 'Part $number';
  }

  @override
  String get videoReading => 'Reading and script';

  @override
  String get videoReciter => 'Reciter';

  @override
  String get videoReciterPick => 'Choose a reciter';

  @override
  String videoVoiceFits(String name) {
    return 'Suggested voice: $name';
  }

  @override
  String get videoRecent => 'Your recent videos';

  @override
  String get videoFits => 'Suits these ayahs';

  @override
  String get videoFitsNone => 'Suggested backgrounds';

  @override
  String get videoAllBackgrounds => 'All backgrounds';

  @override
  String get videoOwn => 'My photos and videos';

  @override
  String get videoOwnChosen => 'From your phone';

  @override
  String get videoClipAdd => 'Add photos or videos';

  @override
  String get videoClipsHint =>
      'Shown in order and repeated until the recitation ends. Press one to cut, move or remove it.';

  @override
  String videoClipFilm(String number) {
    return 'Video $number';
  }

  @override
  String videoClipPicture(String number) {
    return 'Photo $number';
  }

  @override
  String get videoClipStays => 'Photo stays';

  @override
  String get videoClipWhole =>
      'Stays for the whole recitation. Add more to set how long each one stays.';

  @override
  String get videoClipCut => 'Part shown';

  @override
  String get videoClipEarlier => 'Move earlier';

  @override
  String get videoClipLater => 'Move later';

  @override
  String get videoClipRemove => 'Remove';

  @override
  String get videoClipUnread => 'Some of what you chose could not be read.';

  @override
  String get videoSave => 'Save';

  @override
  String get videoSaveToPhone => 'Save to phone';

  @override
  String get videoSavedToPhone => 'The video was saved to your gallery';

  @override
  String get videoSaveFailed => 'The video could not be saved';

  @override
  String get videoFavourite => 'Add to favourites';

  @override
  String get videoUnfavourite => 'Remove from favourites';

  @override
  String get videoFavourites => 'Favourites';

  @override
  String get videoMineTitle => 'My videos';

  @override
  String get videoBackgroundsTitle => 'Backgrounds';

  @override
  String get videoNoneLeft => 'No videos';

  @override
  String get videoResume => 'Play the video';

  @override
  String get videoStopPlaying => 'Pause';

  @override
  String videoDownloading(String percent) {
    return 'Downloading $percent%';
  }

  @override
  String get videoOnPhone => 'On your phone';

  @override
  String get videoUseBackground => 'Use this background';

  @override
  String get videoBrowse => 'Watch the backgrounds';

  @override
  String get videoFull => 'Full screen';

  @override
  String get videoFullClose => 'Leave full screen';

  @override
  String get videoShapeTitle => 'Video shape';

  @override
  String videoShape(String shape) {
    String _temp0 = intl.Intl.selectLogic(shape, {
      'tall': 'Tall 9:16',
      'post': 'Post 4:5',
      'square': 'Square',
      'wide': 'Wide 16:9',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get videoBorderTitle => 'Border';

  @override
  String videoBorder(String border) {
    String _temp0 = intl.Intl.selectLogic(border, {
      'none': 'No border',
      'whole': 'Whole picture',
      'glass': 'Glass',
      'black': 'Black',
      'white': 'White',
      'paper': 'Paper',
      'green': 'Green',
      'night': 'Navy',
      'custom': 'My colour',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get videoColourHue => 'Colour';

  @override
  String get videoColourStrength => 'Strength';

  @override
  String get videoColourLight => 'Lightness';

  @override
  String get videoWordsPlace => 'Place of the words';

  @override
  String get videoMoveHint =>
      'Drag the picture above to move it, and pinch to enlarge it.';

  @override
  String get videoClipSpeed => 'Speed';

  @override
  String get videoSplit => 'Send in parts';

  @override
  String get videoSplitTitle => 'Longest a part may be';

  @override
  String videoSplitCount(int count, String n) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$n parts',
      one: 'One part',
    );
    return '$_temp0';
  }

  @override
  String videoSplitSeconds(String n) {
    return '$n seconds';
  }

  @override
  String get videoSplitShare => 'Share the parts';

  @override
  String get videoSplitSave => 'Save to the phone';

  @override
  String get timelineSplit => 'Cut the clip at the line';

  @override
  String get timelineSplitShort => 'Cut';

  @override
  String get timelineSplitNowhere =>
      'Put the line inside a clip, away from its ends';

  @override
  String get timelineEdit => 'Edit';

  @override
  String get timelineCopy => 'Copy';

  @override
  String get timelineDelete => 'Delete';

  @override
  String get timelineDone => 'Done';

  @override
  String get videoBackgroundWatch => 'Watch';

  @override
  String get videoBackgroundDeleteTitle => 'Delete this background?';

  @override
  String get videoTextTilt => 'Tilt';

  @override
  String get videoZoom => 'Zoom';

  @override
  String get videoFilterTitle => 'Filter';

  @override
  String videoFilter(String filter) {
    String _temp0 = intl.Intl.selectLogic(filter, {
      'none': 'As it is',
      'warm': 'Warm',
      'cool': 'Cool',
      'vivid': 'Vivid',
      'soft': 'Soft',
      'mono': 'Black and white',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get videoCorner => 'Corner rounding';

  @override
  String get videoDraftDeleteMessage =>
      'The changes not yet made into a video will be lost.';

  @override
  String get videoDraftDeleteTitle => 'Delete this draft?';

  @override
  String get videoDrafts => 'Drafts · hold one to delete it';

  @override
  String get videoInner => 'Picture size inside the border';

  @override
  String get videoLookReset => 'Back to the original look';

  @override
  String get videoFitsAyahs => 'Ayahs that suit it';

  @override
  String videoBackgroundName(String section, String number) {
    return '$section $number';
  }

  @override
  String get videoFilmSound => 'Sound of your video';

  @override
  String get videoFilmSoundHint => 'Kept low, under the recitation.';

  @override
  String get videoNature => 'Sound of nature';

  @override
  String get videoNatureHint => 'Always quieter than the recitation.';

  @override
  String get videoSoundsFit => 'Suit the background';

  @override
  String get videoSoundsMore => 'Other sounds';

  @override
  String get videoInkTitle => 'Ayah colour';

  @override
  String get videoTextSize => 'Text size';

  @override
  String get videoShade => 'Background dimming';

  @override
  String get videoTabWriting => 'Writing';

  @override
  String get videoAddText => 'Add text';

  @override
  String videoTextNumber(String number) {
    return 'Text $number';
  }

  @override
  String get videoTextLabel => 'Text on the video';

  @override
  String get videoTextHint => 'Write anything';

  @override
  String get videoWritingHint =>
      'Drag the text on the preview to move it, and pinch to resize it.';

  @override
  String get videoFontTitle => 'Font';

  @override
  String videoFont(String font) {
    String _temp0 = intl.Intl.selectLogic(font, {
      'phone': 'Phone’s own',
      'cairo': 'Cairo',
      'amiri': 'Naskh',
      'kufi': 'Kufi',
      'ruqaa': 'Ruqaa',
      'mushaf': 'Mushaf',
      'lalezar': 'Lalezar',
      'marhey': 'Marhey',
      'messiri': 'El Messiri',
      'rakkas': 'Rakkas',
      'lateef': 'Lateef',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get videoBold => 'Bold';

  @override
  String get videoShadowTitle => 'Shadow';

  @override
  String videoShadow(String shadow) {
    String _temp0 = intl.Intl.selectLogic(shadow, {
      'none': 'None',
      'soft': 'Soft',
      'strong': 'Strong',
      'box': 'Plate',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get videoTextColour => 'Text colour';

  @override
  String videoColourName(String colour) {
    String _temp0 = intl.Intl.selectLogic(colour, {
      'white': 'White',
      'gold': 'Gold',
      'green': 'Light green',
      'blue': 'Light blue',
      'black': 'Black',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get videoTextScale => 'Size of the text';

  @override
  String get videoTextHeight => 'Height of the text';

  @override
  String get videoTextRemove => 'Remove this text';

  @override
  String get videoLoading => 'Loading…';

  @override
  String videoLoadingPercent(String percent) {
    return 'Loading $percent%';
  }

  @override
  String get videoOwnText => 'A line under the ayahs';

  @override
  String get videoOwnTextHint => 'Your name, for example';

  @override
  String get videoShowReciter => 'Reciter’s name';

  @override
  String videoMaking(String percent) {
    return 'Making the video $percent%';
  }

  @override
  String get videoMakingHint =>
      'Made on your phone, and kept so you can share it again.';

  @override
  String get videoStop => 'Cancel';

  @override
  String get videoVoiceFailed =>
      'The recitation could not be downloaded. Check your connection and try again.';

  @override
  String get videoBackgroundFailed =>
      'The background could not be downloaded. Check your connection or choose another.';

  @override
  String get videoMakeFailed => 'The video could not be made';

  @override
  String get videoLong => 'Longer than a minute; some apps cut long videos.';

  @override
  String get videoEdit => 'Edit';

  @override
  String get videoReshare => 'Share';

  @override
  String get videoDelete => 'Delete';

  @override
  String get videoDeleteTitle => 'Delete this video?';

  @override
  String get videoDeleteMessage =>
      'It will be deleted from the app. What you already shared is not affected.';

  @override
  String get videoStorageTitle => 'Ayah videos';

  @override
  String get videoBackgroundsSaved => 'Video backgrounds';

  @override
  String videoBackgroundsHint(String size) {
    return '$size · can be downloaded again';
  }

  @override
  String get videoBackgroundsDeleteMessage =>
      'The backgrounds that come with the app stay, and your videos are not affected.';

  @override
  String videoSection(String section) {
    String _temp0 = intl.Intl.selectLogic(section, {
      'majesty': 'Majesty',
      'sea': 'Sea',
      'sky': 'Sky and clouds',
      'night': 'Night and lightning',
      'mountains': 'Mountains',
      'water': 'Falls and rivers',
      'forest': 'Forests',
      'flowers': 'Flowers',
      'fields': 'Fields',
      'snow': 'Snow',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String videoSound(String sound) {
    String _temp0 = intl.Intl.selectLogic(sound, {
      'thunder': 'Thunder and rain',
      'rain': 'Rain',
      'waves': 'Sea waves',
      'river': 'Running water',
      'crickets': 'Quiet night',
      'birds': 'Birds',
      'breeze': 'Light breeze',
      'wind': 'Wind',
      'gale': 'Strong wind',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String videoInk(String ink) {
    String _temp0 = intl.Intl.selectLogic(ink, {
      'white': 'White',
      'gold': 'Gold',
      'green': 'Light green',
      'blue': 'Light blue',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String videoCaption(String surah, String ayahs) {
    return 'Surah $surah · $ayahs';
  }

  @override
  String get videoTabTimeline => 'Timeline';

  @override
  String get timelineUndo => 'Undo';

  @override
  String get timelineAddMedia => 'Photos and videos';

  @override
  String get timelineAddText => 'Words';

  @override
  String get timelineSpread => 'Spread photos over the recitation';

  @override
  String get timelineZoomIn => 'Stretch the timeline';

  @override
  String get timelineZoomOut => 'Shrink the timeline';

  @override
  String get timelineHint =>
      'Drag the strip to move in time, and pinch to zoom. Tap a clip to choose it, then drag its ends; tap it again for more. Hold it to move it. Tap anywhere to move the line.';

  @override
  String get timelineOwnHint =>
      'Add your photos to order them here, time each one and choose how one gives way to the next.';

  @override
  String get timelineTextHint =>
      'Drag the words to choose when they show, and their ends for how long.';

  @override
  String get transitionTitle => 'Transition';

  @override
  String get transitionAll => 'Use it everywhere';

  @override
  String videoTransition(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'cut': 'Cut',
      'fade': 'Fade',
      'black': 'Through black',
      'white': 'White flash',
      'slide': 'Slide',
      'zoom': 'Zoom',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get shareImageShort => 'Image';

  @override
  String get shareAudioShort => 'Audio';

  @override
  String get playerShare => 'Share what you hear';

  @override
  String get timelineMediaShort => 'Media';

  @override
  String get timelineSpreadShort => 'Spread';

  @override
  String get timelineZoomOutShort => 'Zoom −';

  @override
  String get timelineZoomInShort => 'Zoom +';
}
