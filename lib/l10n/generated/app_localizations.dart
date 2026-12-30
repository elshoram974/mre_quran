import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Mushafi'**
  String get appTitle;

  /// No description provided for @reader.
  ///
  /// In en, this message translates to:
  /// **'Mushaf'**
  String get reader;

  /// No description provided for @prayerTab.
  ///
  /// In en, this message translates to:
  /// **'Adhan'**
  String get prayerTab;

  /// No description provided for @listenTab.
  ///
  /// In en, this message translates to:
  /// **'Listen'**
  String get listenTab;

  /// No description provided for @bookmarks.
  ///
  /// In en, this message translates to:
  /// **'Bookmarks'**
  String get bookmarks;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @noBookmarksTitle.
  ///
  /// In en, this message translates to:
  /// **'No bookmarks yet'**
  String get noBookmarksTitle;

  /// No description provided for @noBookmarksBody.
  ///
  /// In en, this message translates to:
  /// **'Press and hold an ayah in the Mushaf to bookmark it.'**
  String get noBookmarksBody;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Cream'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Navy'**
  String get themeDark;

  /// No description provided for @themeSepia.
  ///
  /// In en, this message translates to:
  /// **'Sepia'**
  String get themeSepia;

  /// No description provided for @themeWhite.
  ///
  /// In en, this message translates to:
  /// **'White'**
  String get themeWhite;

  /// No description provided for @themeGreen.
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get themeGreen;

  /// No description provided for @themeBlack.
  ///
  /// In en, this message translates to:
  /// **'Black'**
  String get themeBlack;

  /// No description provided for @pageTheme.
  ///
  /// In en, this message translates to:
  /// **'Page colour'**
  String get pageTheme;

  /// No description provided for @accentColor.
  ///
  /// In en, this message translates to:
  /// **'Accent colour'**
  String get accentColor;

  /// No description provided for @accentColorHint.
  ///
  /// In en, this message translates to:
  /// **'For ayah numbers, highlights, and buttons'**
  String get accentColorHint;

  /// No description provided for @accentGold.
  ///
  /// In en, this message translates to:
  /// **'Gold'**
  String get accentGold;

  /// No description provided for @accentEmerald.
  ///
  /// In en, this message translates to:
  /// **'Emerald'**
  String get accentEmerald;

  /// No description provided for @accentTeal.
  ///
  /// In en, this message translates to:
  /// **'Teal'**
  String get accentTeal;

  /// No description provided for @accentBlue.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get accentBlue;

  /// No description provided for @accentIndigo.
  ///
  /// In en, this message translates to:
  /// **'Indigo'**
  String get accentIndigo;

  /// No description provided for @accentRose.
  ///
  /// In en, this message translates to:
  /// **'Rose'**
  String get accentRose;

  /// No description provided for @accentCrimson.
  ///
  /// In en, this message translates to:
  /// **'Crimson'**
  String get accentCrimson;

  /// No description provided for @accentBrown.
  ///
  /// In en, this message translates to:
  /// **'Brown'**
  String get accentBrown;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageArabic.
  ///
  /// In en, this message translates to:
  /// **'Arabic'**
  String get languageArabic;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @reduceMotion.
  ///
  /// In en, this message translates to:
  /// **'Reduce motion'**
  String get reduceMotion;

  /// No description provided for @reduceMotionDescription.
  ///
  /// In en, this message translates to:
  /// **'Keep interface motion minimal.'**
  String get reduceMotionDescription;

  /// No description provided for @arabicDigits.
  ///
  /// In en, this message translates to:
  /// **'Arabic-Indic digits'**
  String get arabicDigits;

  /// No description provided for @arabicDigitsDescription.
  ///
  /// In en, this message translates to:
  /// **'Use Arabic-Indic digits wherever Arabic is shown, in the app and its widgets. English always uses Western digits.'**
  String get arabicDigitsDescription;

  /// No description provided for @privacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get privacy;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get privacyPolicy;

  /// No description provided for @privacyPolicyDescription.
  ///
  /// In en, this message translates to:
  /// **'What the app keeps, what it sends, and why'**
  String get privacyPolicyDescription;

  /// No description provided for @crashReports.
  ///
  /// In en, this message translates to:
  /// **'Crash reports'**
  String get crashReports;

  /// No description provided for @crashReportsDescription.
  ///
  /// In en, this message translates to:
  /// **'Technical crash reports, with none of your personal data, are sent so we can fix bugs quickly. You can turn them off.'**
  String get crashReportsDescription;

  /// No description provided for @pushAnnouncements.
  ///
  /// In en, this message translates to:
  /// **'App news notifications'**
  String get pushAnnouncements;

  /// No description provided for @pushAnnouncementsDescription.
  ///
  /// In en, this message translates to:
  /// **'Occasional notices about the app and special days; prayer and adhkar alerts are not affected. Shown only while notifications are allowed.'**
  String get pushAnnouncementsDescription;

  /// No description provided for @pushChannelName.
  ///
  /// In en, this message translates to:
  /// **'App news'**
  String get pushChannelName;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @settingsLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load settings. Try again.'**
  String get settingsLoadError;

  /// No description provided for @contactUs.
  ///
  /// In en, this message translates to:
  /// **'Contact us'**
  String get contactUs;

  /// No description provided for @contactWhatsApp.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp'**
  String get contactWhatsApp;

  /// No description provided for @contactEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get contactEmail;

  /// No description provided for @contactFailed.
  ///
  /// In en, this message translates to:
  /// **'Nothing on this device can open that.'**
  String get contactFailed;

  /// No description provided for @appVersion.
  ///
  /// In en, this message translates to:
  /// **'{app} · Version {version}'**
  String appVersion(String app, String version);

  /// No description provided for @hintNever.
  ///
  /// In en, this message translates to:
  /// **'Don\'t remind me again'**
  String get hintNever;

  /// No description provided for @hintLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get hintLater;

  /// No description provided for @hintPermissionsTitle.
  ///
  /// In en, this message translates to:
  /// **'We will ask for two permissions'**
  String get hintPermissionsTitle;

  /// No description provided for @hintPermissionsBody.
  ///
  /// In en, this message translates to:
  /// **'Prayer alerts need notification permission and a location. You can choose approximate or precise location, or select a place on the map. Times are calculated on your device.'**
  String get hintPermissionsBody;

  /// No description provided for @hintPermissionsAction.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get hintPermissionsAction;

  /// No description provided for @notificationsOffNote.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off for this app, so what you have switched on will not arrive.'**
  String get notificationsOffNote;

  /// No description provided for @notificationsAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow notifications'**
  String get notificationsAllow;

  /// No description provided for @notificationsOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open app settings'**
  String get notificationsOpenSettings;

  /// No description provided for @hintAlertsTitle.
  ///
  /// In en, this message translates to:
  /// **'Alerts at prayer time'**
  String get hintAlertsTitle;

  /// No description provided for @hintAlertsBody.
  ///
  /// In en, this message translates to:
  /// **'To alert you at each prayer we need notification permission. You can turn any prayer off with the bell beside it.'**
  String get hintAlertsBody;

  /// No description provided for @hintAlertsAction.
  ///
  /// In en, this message translates to:
  /// **'Turn on alerts'**
  String get hintAlertsAction;

  /// No description provided for @hintTryAdhanTitle.
  ///
  /// In en, this message translates to:
  /// **'Try the adhan now'**
  String get hintTryAdhanTitle;

  /// No description provided for @hintTryAdhanBody.
  ///
  /// In en, this message translates to:
  /// **'Hear the alert as it will come at prayer time, and check that the sound is loud enough, before the first prayer.'**
  String get hintTryAdhanBody;

  /// No description provided for @hintTryAdhanAction.
  ///
  /// In en, this message translates to:
  /// **'Try it now'**
  String get hintTryAdhanAction;

  /// No description provided for @hintWidgetsTitle.
  ///
  /// In en, this message translates to:
  /// **'Prayer times on your home screen'**
  String get hintWidgetsTitle;

  /// No description provided for @hintWidgetsBody.
  ///
  /// In en, this message translates to:
  /// **'Put the prayer times, a tasbih or a dhikr on your home screen, to see them without opening the app.'**
  String get hintWidgetsBody;

  /// No description provided for @hintWidgetsAction.
  ///
  /// In en, this message translates to:
  /// **'Choose a widget'**
  String get hintWidgetsAction;

  /// No description provided for @hintWidgetsManual.
  ///
  /// In en, this message translates to:
  /// **'Touch and hold the home screen, tap Widgets, and search for Mushafi.'**
  String get hintWidgetsManual;

  /// No description provided for @widgetsTitle.
  ///
  /// In en, this message translates to:
  /// **'Home-screen widgets'**
  String get widgetsTitle;

  /// No description provided for @widgetsIntro.
  ///
  /// In en, this message translates to:
  /// **'See prayer times, count tasbih and follow your adhkar from the home screen.'**
  String get widgetsIntro;

  /// No description provided for @widgetsPreviewHint.
  ///
  /// In en, this message translates to:
  /// **'Previews show the default design. Your choices apply to the widgets on your home screen.'**
  String get widgetsPreviewHint;

  /// No description provided for @widgetAppearance.
  ///
  /// In en, this message translates to:
  /// **'Widget colours'**
  String get widgetAppearance;

  /// No description provided for @widgetDefaultStyle.
  ///
  /// In en, this message translates to:
  /// **'Original widget colours'**
  String get widgetDefaultStyle;

  /// No description provided for @widgetStyleSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the widget colour. Try again.'**
  String get widgetStyleSaveFailed;

  /// No description provided for @widgetSizeSmall.
  ///
  /// In en, this message translates to:
  /// **'Minimum Android size: two columns by one row.'**
  String get widgetSizeSmall;

  /// No description provided for @widgetSizeTall.
  ///
  /// In en, this message translates to:
  /// **'Recommended Android size: two columns by two rows; resizable.'**
  String get widgetSizeTall;

  /// No description provided for @widgetSizeWide.
  ///
  /// In en, this message translates to:
  /// **'Minimum Android size: three columns by two rows.'**
  String get widgetSizeWide;

  /// No description provided for @widgetIosTasbihHint.
  ///
  /// In en, this message translates to:
  /// **'Counting in the widget requires iOS 17 or later.'**
  String get widgetIosTasbihHint;

  /// No description provided for @widgetsAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get widgetsAdd;

  /// No description provided for @widgetsAddAsked.
  ///
  /// In en, this message translates to:
  /// **'Confirm on the screen that appears to place the widget.'**
  String get widgetsAddAsked;

  /// No description provided for @widgetsStepsIos.
  ///
  /// In en, this message translates to:
  /// **'To add a widget: touch and hold an empty spot on the home screen, tap + at the top, search for Mushafi, choose the widget and its size, then tap Add Widget.'**
  String get widgetsStepsIos;

  /// No description provided for @widgetPrayerCard.
  ///
  /// In en, this message translates to:
  /// **'Prayer card'**
  String get widgetPrayerCard;

  /// No description provided for @widgetPrayerCardDescription.
  ///
  /// In en, this message translates to:
  /// **'The next prayer and countdown, today\'s prayers, sunrise and date.'**
  String get widgetPrayerCardDescription;

  /// No description provided for @widgetNextPrayer.
  ///
  /// In en, this message translates to:
  /// **'Next prayer'**
  String get widgetNextPrayer;

  /// No description provided for @widgetNextPrayerDescription.
  ///
  /// In en, this message translates to:
  /// **'The next prayer, its time and how long until it.'**
  String get widgetNextPrayerDescription;

  /// No description provided for @widgetPrayerSchedule.
  ///
  /// In en, this message translates to:
  /// **'Today\'s prayer times'**
  String get widgetPrayerSchedule;

  /// No description provided for @widgetPrayerScheduleDescription.
  ///
  /// In en, this message translates to:
  /// **'Today\'s prayers, sunrise and the time until the next prayer. Smaller sizes show upcoming prayers. When the time needs refreshing, tap to update, then tap to open prayer times.'**
  String get widgetPrayerScheduleDescription;

  /// No description provided for @widgetScheduleSettings.
  ///
  /// In en, this message translates to:
  /// **'Prayer times widget settings'**
  String get widgetScheduleSettings;

  /// No description provided for @widgetScheduleSettingsHint.
  ///
  /// In en, this message translates to:
  /// **'Applies to all copies of the prayer times widget. Content adapts to the available space.'**
  String get widgetScheduleSettingsHint;

  /// No description provided for @widgetScheduleLayout.
  ///
  /// In en, this message translates to:
  /// **'Times shown'**
  String get widgetScheduleLayout;

  /// No description provided for @widgetScheduleAll.
  ///
  /// In en, this message translates to:
  /// **'Full schedule'**
  String get widgetScheduleAll;

  /// No description provided for @widgetScheduleUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Next three prayers'**
  String get widgetScheduleUpcoming;

  /// No description provided for @widgetScheduleSunrise.
  ///
  /// In en, this message translates to:
  /// **'Show sunrise'**
  String get widgetScheduleSunrise;

  /// No description provided for @widgetScheduleSunriseHint.
  ///
  /// In en, this message translates to:
  /// **'Sunrise is shown in the full daily schedule.'**
  String get widgetScheduleSunriseHint;

  /// No description provided for @widgetScheduleDate.
  ///
  /// In en, this message translates to:
  /// **'Show Gregorian and Hijri dates'**
  String get widgetScheduleDate;

  /// No description provided for @widgetScheduleCountdown.
  ///
  /// In en, this message translates to:
  /// **'Time until the next prayer'**
  String get widgetScheduleCountdown;

  /// No description provided for @widgetScheduleLargeText.
  ///
  /// In en, this message translates to:
  /// **'Larger text'**
  String get widgetScheduleLargeText;

  /// No description provided for @widgetScheduleLargeTextHint.
  ///
  /// In en, this message translates to:
  /// **'Fewer prayers may be shown when space is limited.'**
  String get widgetScheduleLargeTextHint;

  /// No description provided for @widgetScheduleSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save widget settings. Try again.'**
  String get widgetScheduleSaveFailed;

  /// No description provided for @widgetPreviewAdhkarTitle.
  ///
  /// In en, this message translates to:
  /// **'Morning adhkar'**
  String get widgetPreviewAdhkarTitle;

  /// No description provided for @widgetsGeneral.
  ///
  /// In en, this message translates to:
  /// **'Settings for all widgets'**
  String get widgetsGeneral;

  /// No description provided for @widgetsEach.
  ///
  /// In en, this message translates to:
  /// **'Each widget and its settings'**
  String get widgetsEach;

  /// No description provided for @widgetLanguage.
  ///
  /// In en, this message translates to:
  /// **'Widgets language'**
  String get widgetLanguage;

  /// No description provided for @widgetLanguageSameAsApp.
  ///
  /// In en, this message translates to:
  /// **'Same as the app'**
  String get widgetLanguageSameAsApp;

  /// No description provided for @widgetLanguageHint.
  ///
  /// In en, this message translates to:
  /// **'Changes the widgets\' words, dates and clock, and updates them on the home screen at once.'**
  String get widgetLanguageHint;

  /// No description provided for @widgetTasbih.
  ///
  /// In en, this message translates to:
  /// **'Tasbih'**
  String get widgetTasbih;

  /// No description provided for @widgetTasbihReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get widgetTasbihReset;

  /// No description provided for @widgetTasbihCount.
  ///
  /// In en, this message translates to:
  /// **'Add one to the tasbih count'**
  String get widgetTasbihCount;

  /// No description provided for @widgetTasbihDescription.
  ///
  /// In en, this message translates to:
  /// **'Tap the number to add one, or reset to start again.'**
  String get widgetTasbihDescription;

  /// No description provided for @widgetDhikr.
  ///
  /// In en, this message translates to:
  /// **'Suggested dhikr'**
  String get widgetDhikr;

  /// No description provided for @widgetDhikrDescription.
  ///
  /// In en, this message translates to:
  /// **'A suggested adhkar list and your progress; tap to open it.'**
  String get widgetDhikrDescription;

  /// No description provided for @printedReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'The printed Mushaf is saved page by page'**
  String get printedReminderTitle;

  /// No description provided for @printedReminderBody.
  ///
  /// In en, this message translates to:
  /// **'Every page you open while online is saved on your phone, and opens later without the internet. A page not saved cannot show printed offline: the typeset text takes its place. Download the whole {name} reading ({size} MB) to keep it printed always.'**
  String printedReminderBody(String name, String size);

  /// No description provided for @printedReminderBodyOther.
  ///
  /// In en, this message translates to:
  /// **'Every page you open while online is saved on your phone, and opens later without the internet. A page not saved does not show offline. Download the whole {name} reading ({size} MB) to open all of it at any time.'**
  String printedReminderBodyOther(String name, String size);

  /// No description provided for @printedReminderNoInternet.
  ///
  /// In en, this message translates to:
  /// **'There is no internet now: tap «Download the reading»; your request is kept and tried again once there is internet.'**
  String get printedReminderNoInternet;

  /// No description provided for @packQueued.
  ///
  /// In en, this message translates to:
  /// **'There is no internet now. Your request is saved and will be tried again once there is internet.'**
  String get packQueued;

  /// No description provided for @packWaitingState.
  ///
  /// In en, this message translates to:
  /// **'Request saved · waiting for the internet'**
  String get packWaitingState;

  /// No description provided for @printedVsTyped.
  ///
  /// In en, this message translates to:
  /// **'The printed Mushaf looks like the real Mushaf. The typeset text does not: its lines break differently, and the end of each page does not reach the full width of the page.'**
  String get printedVsTyped;

  /// No description provided for @printedDownload.
  ///
  /// In en, this message translates to:
  /// **'Download the reading'**
  String get printedDownload;

  /// No description provided for @printedWarningTitle.
  ///
  /// In en, this message translates to:
  /// **'Without the download, not all of it works offline'**
  String get printedWarningTitle;

  /// No description provided for @printedWarningBody.
  ///
  /// In en, this message translates to:
  /// **'Offline, only the pages you opened while online will show printed. At any other the Mushaf turns to the typeset text, unless you download the reading.'**
  String get printedWarningBody;

  /// No description provided for @printedWarningBodyOther.
  ///
  /// In en, this message translates to:
  /// **'Offline, only the pages you opened while online will show. The others do not show until the internet is back, unless you download the reading.'**
  String get printedWarningBodyOther;

  /// No description provided for @printedWarningContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue without it'**
  String get printedWarningContinue;

  /// No description provided for @licencesTitle.
  ///
  /// In en, this message translates to:
  /// **'Licences and sources'**
  String get licencesTitle;

  /// No description provided for @licencesTileHint.
  ///
  /// In en, this message translates to:
  /// **'Where every text, page, sound and font comes from, and under what licence'**
  String get licencesTileHint;

  /// No description provided for @licencesLegend.
  ///
  /// In en, this message translates to:
  /// **'A tag names a source\'s open licence, or «Publisher\'s terms» for what its publisher allows in digital use with credit.'**
  String get licencesLegend;

  /// No description provided for @licenceOpen.
  ///
  /// In en, this message translates to:
  /// **'Open licence'**
  String get licenceOpen;

  /// No description provided for @licencePublisher.
  ///
  /// In en, this message translates to:
  /// **'Publisher\'s terms'**
  String get licencePublisher;

  /// Tag on the licences page for a source that is in the public domain.
  ///
  /// In en, this message translates to:
  /// **'Public domain'**
  String get licencePublicDomain;

  /// No description provided for @creditsLibraries.
  ///
  /// In en, this message translates to:
  /// **'Licences of the software libraries'**
  String get creditsLibraries;

  /// No description provided for @creditsIcons.
  ///
  /// In en, this message translates to:
  /// **'Icons: Material Icons by Google (Apache License 2.0). The app icon and the launch star are the app\'s own design.'**
  String get creditsIcons;

  /// No description provided for @creditsPrayer.
  ///
  /// In en, this message translates to:
  /// **'Times are worked out on your device with the adhan library (MIT licence), and the Hijri date with the hijri library (BSD licence). Places are searched with Google Maps where it runs, and with OpenStreetMap data (© OpenStreetMap contributors, ODbL) through Photon by komoot. A place is named by Google Maps and by OpenStreetMap\'s Nominatim, and by your device\'s own service when neither can answer. The map is Google Maps, or OpenStreetMap where Google Maps cannot run. The nearest mosques come from OpenStreetMap, and from Google Maps too where it is available. Your location is never sent to any server of ours.'**
  String get creditsPrayer;

  /// Licences page: where the magnetic model behind the Qibla compass's true north comes from, with the notice that it is US Government material in the public domain.
  ///
  /// In en, this message translates to:
  /// **'True north on the Qibla compass comes from the World Magnetic Model 2025, made by NOAA\'s National Centers for Environmental Information and the British Geological Survey, https://www.ncei.noaa.gov/products/world-magnetic-model. Its coefficients are bundled as published and verified by checksum. They are United States Government material, in the public domain and not subject to copyright protection.'**
  String get creditsMagneticModel;

  /// No description provided for @creditsAudioVoicePlain.
  ///
  /// In en, this message translates to:
  /// **'{title}: {credit}. Source: {source}.'**
  String creditsAudioVoicePlain(String title, String credit, String source);

  /// No description provided for @creditsAudioVoice.
  ///
  /// In en, this message translates to:
  /// **'{title}: {credit}. Source: {source}. Licence: {license}.'**
  String creditsAudioVoice(
    String title,
    String credit,
    String source,
    String license,
  );

  /// No description provided for @creditsAudioDuaShaarawy.
  ///
  /// In en, this message translates to:
  /// **'The dua after the adhan by Sheikh Muhammad Metwalli Al-Shaarawy: archive.org (Sheikh Al-Shaarawy\'s duas, first file).'**
  String get creditsAudioDuaShaarawy;

  /// No description provided for @creditsAudioIntro.
  ///
  /// In en, this message translates to:
  /// **'The recordings come from the Internet Archive (archive.org) and the abodehq/Athan-MP3 repository on GitHub, cleaned (silence removed, loudness evened) without changing the recitation.'**
  String get creditsAudioIntro;

  /// No description provided for @creditsAudioFailed.
  ///
  /// In en, this message translates to:
  /// **'The list of recordings could not be read.'**
  String get creditsAudioFailed;

  /// No description provided for @creditsRiwayat.
  ///
  /// In en, this message translates to:
  /// **'Texts and fonts of the readings of Warsh, Qalun, Al-Duri and Shu\'bah: King Fahd Glorious Quran Printing Complex (its developer files, https://qurancomplex.gov.sa), version 2.1 for Warsh and Qalun and 2.0 for Al-Duri and Shu\'bah. Bundled unchanged and checked by checksum. The Complex offers them for digital use with credit; all rights remain with it.'**
  String get creditsRiwayat;

  /// No description provided for @sourcesDesign.
  ///
  /// In en, this message translates to:
  /// **'Fonts and icons'**
  String get sourcesDesign;

  /// No description provided for @sourcesPrayer.
  ///
  /// In en, this message translates to:
  /// **'Prayer times and the Qibla'**
  String get sourcesPrayer;

  /// No description provided for @sourcesAudio.
  ///
  /// In en, this message translates to:
  /// **'Adhan and dua recordings'**
  String get sourcesAudio;

  /// No description provided for @sourcesRecitation.
  ///
  /// In en, this message translates to:
  /// **'Recitations'**
  String get sourcesRecitation;

  /// No description provided for @creditsRecitation.
  ///
  /// In en, this message translates to:
  /// **'The recitations of Hafs and of Warsh: EveryAyah (everyayah.com), one recording for each ayah. The recitations of Shu\'bah, Qalun and Al-Duri: mp3quran.net (https://mp3quran.net), one recording for each surah, with the time at which each ayah begins, which the app adjusted to the pauses of the recitation without changing the sound.'**
  String get creditsRecitation;

  /// No description provided for @creditsVideoFonts.
  ///
  /// In en, this message translates to:
  /// **'Fonts for writing on videos: Cairo, Amiri, Reem Kufi, Aref Ruqaa, Lalezar, Marhey, El Messiri, Rakkas and Lateef, from Google Fonts.'**
  String get creditsVideoFonts;

  /// No description provided for @creditsVideo.
  ///
  /// In en, this message translates to:
  /// **'Ayah videos: word timings from the quran-align project (CC BY 4.0, converted). Scenes and sounds of nature: National Park Service, public domain.'**
  String get creditsVideo;

  /// No description provided for @sourcesAdhkar.
  ///
  /// In en, this message translates to:
  /// **'Adhkar and duas'**
  String get sourcesAdhkar;

  /// No description provided for @sourcesMushaf.
  ///
  /// In en, this message translates to:
  /// **'Printed Mushaf and the readings'**
  String get sourcesMushaf;

  /// No description provided for @sourcesQuran.
  ///
  /// In en, this message translates to:
  /// **'The Quran'**
  String get sourcesQuran;

  /// No description provided for @sourcesIntro.
  ///
  /// In en, this message translates to:
  /// **'Every text, font, page and sound in the app, and where it comes from. Every file is checked against its checksum before it is used.'**
  String get sourcesIntro;

  /// No description provided for @creditsTanzil.
  ///
  /// In en, this message translates to:
  /// **'Quran text and index data (surahs, juz, page starts): Tanzil Project, CC BY 3.0, https://tanzil.net. The files are bundled unmodified, with their copyright notice, and verified by checksum.'**
  String get creditsTanzil;

  /// No description provided for @creditsImages.
  ///
  /// In en, this message translates to:
  /// **'Printed Mushaf pages: artwork from the digital Madinah Mushaf (Hafs, 1441 AH) of the King Fahd Glorious Quran Printing Complex, https://qurancomplex.gov.sa; all rights remain with the Complex. Vector pages and ayah positions: the Quran.ws project (quran-svg), CC BY 4.0, https://quran.ws. Every page was compared with the Complex\'s master file, and the Complex\'s source files are kept with them, at https://github.com/elshoram974/mre_quran_mushaf. Pages are downloaded when needed, and every file is verified by checksum before it is shown.'**
  String get creditsImages;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @exitTitle.
  ///
  /// In en, this message translates to:
  /// **'Close the app?'**
  String get exitTitle;

  /// No description provided for @exitBody.
  ///
  /// In en, this message translates to:
  /// **'Your place in the Mushaf and today\'s adhkar are saved.'**
  String get exitBody;

  /// No description provided for @exitStay.
  ///
  /// In en, this message translates to:
  /// **'Stay'**
  String get exitStay;

  /// No description provided for @exitClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get exitClose;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// Announced by screen readers while a page's bar shows that the page is still loading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get loading;

  /// No description provided for @searchOptions.
  ///
  /// In en, this message translates to:
  /// **'Search options'**
  String get searchOptions;

  /// No description provided for @noResults.
  ///
  /// In en, this message translates to:
  /// **'No results found'**
  String get noResults;

  /// No description provided for @selectOption.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get selectOption;

  /// The tab that holds the prayer guide, the adhkar, and the duas.
  ///
  /// In en, this message translates to:
  /// **'Tools'**
  String get tools;

  /// The section of the Tools tab that explains the prayers.
  ///
  /// In en, this message translates to:
  /// **'Prayer guide'**
  String get toolsPrayer;

  /// No description provided for @toolsAdhkar.
  ///
  /// In en, this message translates to:
  /// **'Adhkar'**
  String get toolsAdhkar;

  /// No description provided for @toolsDuas.
  ///
  /// In en, this message translates to:
  /// **'Duas'**
  String get toolsDuas;

  /// No description provided for @toolsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search the adhkar, duas, and prayer'**
  String get toolsSearchHint;

  /// No description provided for @toolsSearchPrompt.
  ///
  /// In en, this message translates to:
  /// **'Type a name, or words from a dhikr, a dua, or the prayer guide.'**
  String get toolsSearchPrompt;

  /// No description provided for @adhkarSuggested.
  ///
  /// In en, this message translates to:
  /// **'Suggested now'**
  String get adhkarSuggested;

  /// No description provided for @adhkarSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search adhkar by name or words'**
  String get adhkarSearchHint;

  /// No description provided for @adhkarSearchPrompt.
  ///
  /// In en, this message translates to:
  /// **'Type a name, like \"sleep\", or words from a dhikr.'**
  String get adhkarSearchPrompt;

  /// No description provided for @duasSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search duas by name or words'**
  String get duasSearchHint;

  /// No description provided for @duasSearchPrompt.
  ///
  /// In en, this message translates to:
  /// **'Type a name, like \"travel\", or words from a dua.'**
  String get duasSearchPrompt;

  /// No description provided for @adhkarFavorites.
  ///
  /// In en, this message translates to:
  /// **'Favourites'**
  String get adhkarFavorites;

  /// No description provided for @adhkarSections.
  ///
  /// In en, this message translates to:
  /// **'Sections'**
  String get adhkarSections;

  /// No description provided for @adhkarFavoriteEntries.
  ///
  /// In en, this message translates to:
  /// **'Favourite adhkar and duas'**
  String get adhkarFavoriteEntries;

  /// No description provided for @adhkarFavoriteCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 dhikr or dua} other{{number} adhkar and duas}}'**
  String adhkarFavoriteCount(int count, String number);

  /// No description provided for @adhkarFavoriteNone.
  ///
  /// In en, this message translates to:
  /// **'No favourites yet'**
  String get adhkarFavoriteNone;

  /// No description provided for @adhkarFavoriteNoneHint.
  ///
  /// In en, this message translates to:
  /// **'Press the star at any dhikr or dua to find it here.'**
  String get adhkarFavoriteNoneHint;

  /// No description provided for @adhkarFavoriteAdd.
  ///
  /// In en, this message translates to:
  /// **'Add to favourites'**
  String get adhkarFavoriteAdd;

  /// No description provided for @adhkarFavoriteRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove from favourites'**
  String get adhkarFavoriteRemove;

  /// No description provided for @adhkarListCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{formatted} list} other{{formatted} lists}}'**
  String adhkarListCount(int count, String formatted);

  /// No description provided for @weeklyReminders.
  ///
  /// In en, this message translates to:
  /// **'Weekly reminders'**
  String get weeklyReminders;

  /// No description provided for @weeklyReminderWhen.
  ///
  /// In en, this message translates to:
  /// **'Every {day} · {time}'**
  String weeklyReminderWhen(String day, String time);

  /// No description provided for @adhkarPrayerSection.
  ///
  /// In en, this message translates to:
  /// **'After each prayer'**
  String get adhkarPrayerSection;

  /// No description provided for @adhkarPrayerSwitch.
  ///
  /// In en, this message translates to:
  /// **'Remind me after each prayer'**
  String get adhkarPrayerSwitch;

  /// No description provided for @adhkarPrayerSwitchHint.
  ///
  /// In en, this message translates to:
  /// **'Prayer times are worked out on your phone from your saved place.'**
  String get adhkarPrayerSwitchHint;

  /// No description provided for @adhkarPrayerMethod.
  ///
  /// In en, this message translates to:
  /// **'Calculation method'**
  String get adhkarPrayerMethod;

  /// No description provided for @adhkarPrayerAfter.
  ///
  /// In en, this message translates to:
  /// **'Reminder after the prayer'**
  String get adhkarPrayerAfter;

  /// No description provided for @adhkarPrayerAfterAuto.
  ///
  /// In en, this message translates to:
  /// **'After the iqama and the prayer, about'**
  String get adhkarPrayerAfterAuto;

  /// No description provided for @adhkarPrayerAfterAutoHint.
  ///
  /// In en, this message translates to:
  /// **'Counts your iqama if you set it, otherwise a typical mosque, plus the length of the prayer. Choose a number of minutes to set it yourself.'**
  String get adhkarPrayerAfterAutoHint;

  /// No description provided for @adhkarPrayerAfterAutoRow.
  ///
  /// In en, this message translates to:
  /// **'About {minutes} minutes after the adhan'**
  String adhkarPrayerAfterAutoRow(String minutes);

  /// No description provided for @adhkarPrayerMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} minutes'**
  String adhkarPrayerMinutes(String minutes);

  /// No description provided for @reminderDelayMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 minute} other{{number} minutes}}'**
  String reminderDelayMinutes(int count, String number);

  /// No description provided for @reminderAtPrayer.
  ///
  /// In en, this message translates to:
  /// **'At {prayer}'**
  String reminderAtPrayer(String prayer);

  /// No description provided for @reminderAfterPrayer.
  ///
  /// In en, this message translates to:
  /// **'{delay} after {prayer}'**
  String reminderAfterPrayer(String prayer, String delay);

  /// No description provided for @reminderBeforePrayer.
  ///
  /// In en, this message translates to:
  /// **'{delay} before {prayer}'**
  String reminderBeforePrayer(String prayer, String delay);

  /// No description provided for @reminderTimingDefault.
  ///
  /// In en, this message translates to:
  /// **'{timing} · default'**
  String reminderTimingDefault(String timing);

  /// No description provided for @reminderOffsetAt.
  ///
  /// In en, this message translates to:
  /// **'At the prayer'**
  String get reminderOffsetAt;

  /// No description provided for @reminderOffsetAfter.
  ///
  /// In en, this message translates to:
  /// **'{delay} after'**
  String reminderOffsetAfter(String delay);

  /// No description provided for @reminderOffsetBefore.
  ///
  /// In en, this message translates to:
  /// **'{delay} before'**
  String reminderOffsetBefore(String delay);

  /// No description provided for @reminderModeLabel.
  ///
  /// In en, this message translates to:
  /// **'When it comes'**
  String get reminderModeLabel;

  /// No description provided for @reminderModePrayer.
  ///
  /// In en, this message translates to:
  /// **'Tied to a prayer'**
  String get reminderModePrayer;

  /// No description provided for @reminderModeFixed.
  ///
  /// In en, this message translates to:
  /// **'At a fixed time'**
  String get reminderModeFixed;

  /// No description provided for @reminderPrayerLabel.
  ///
  /// In en, this message translates to:
  /// **'Prayer'**
  String get reminderPrayerLabel;

  /// No description provided for @reminderOffsetLabel.
  ///
  /// In en, this message translates to:
  /// **'Time from the prayer'**
  String get reminderOffsetLabel;

  /// No description provided for @adhkarLocationDenied.
  ///
  /// In en, this message translates to:
  /// **'Location is off for this app, so prayer times cannot be worked out. Allow it in the system settings.'**
  String get adhkarLocationDenied;

  /// No description provided for @adhkarPrayerReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Time for adhkar after prayer'**
  String get adhkarPrayerReminderTitle;

  /// No description provided for @adhkarPrayerReminderBody.
  ///
  /// In en, this message translates to:
  /// **'After the {prayer} prayer. Tap to read.'**
  String adhkarPrayerReminderBody(String prayer);

  /// No description provided for @prayerFajr.
  ///
  /// In en, this message translates to:
  /// **'Fajr'**
  String get prayerFajr;

  /// No description provided for @prayerDhuhr.
  ///
  /// In en, this message translates to:
  /// **'Dhuhr'**
  String get prayerDhuhr;

  /// No description provided for @prayerAsr.
  ///
  /// In en, this message translates to:
  /// **'Asr'**
  String get prayerAsr;

  /// No description provided for @prayerMaghrib.
  ///
  /// In en, this message translates to:
  /// **'Maghrib'**
  String get prayerMaghrib;

  /// No description provided for @prayerIsha.
  ///
  /// In en, this message translates to:
  /// **'Isha'**
  String get prayerIsha;

  /// No description provided for @methodEgyptian.
  ///
  /// In en, this message translates to:
  /// **'Egyptian General Authority of Survey'**
  String get methodEgyptian;

  /// No description provided for @methodMuslimWorldLeague.
  ///
  /// In en, this message translates to:
  /// **'Muslim World League'**
  String get methodMuslimWorldLeague;

  /// No description provided for @methodUmmAlQura.
  ///
  /// In en, this message translates to:
  /// **'Umm al-Qura, Makkah'**
  String get methodUmmAlQura;

  /// No description provided for @methodKarachi.
  ///
  /// In en, this message translates to:
  /// **'University of Islamic Sciences, Karachi'**
  String get methodKarachi;

  /// No description provided for @methodNorthAmerica.
  ///
  /// In en, this message translates to:
  /// **'Islamic Society of North America'**
  String get methodNorthAmerica;

  /// No description provided for @methodDubai.
  ///
  /// In en, this message translates to:
  /// **'Dubai'**
  String get methodDubai;

  /// No description provided for @methodKuwait.
  ///
  /// In en, this message translates to:
  /// **'Kuwait'**
  String get methodKuwait;

  /// No description provided for @methodQatar.
  ///
  /// In en, this message translates to:
  /// **'Qatar'**
  String get methodQatar;

  /// No description provided for @methodTurkey.
  ///
  /// In en, this message translates to:
  /// **'Turkey (Diyanet)'**
  String get methodTurkey;

  /// No description provided for @methodSingapore.
  ///
  /// In en, this message translates to:
  /// **'Singapore'**
  String get methodSingapore;

  /// No description provided for @prayerTimesTitle.
  ///
  /// In en, this message translates to:
  /// **'Prayer times'**
  String get prayerTimesTitle;

  /// No description provided for @prayerCalendarTitle.
  ///
  /// In en, this message translates to:
  /// **'Prayer calendar'**
  String get prayerCalendarTitle;

  /// No description provided for @prayerCalendarTileSubtitle.
  ///
  /// In en, this message translates to:
  /// **'The times for every day of the Hijri month'**
  String get prayerCalendarTileSubtitle;

  /// No description provided for @calendarToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get calendarToday;

  /// No description provided for @calendarPreviousMonth.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get calendarPreviousMonth;

  /// No description provided for @calendarNextMonth.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get calendarNextMonth;

  /// No description provided for @calendarGoTo.
  ///
  /// In en, this message translates to:
  /// **'Go to date'**
  String get calendarGoTo;

  /// No description provided for @calendarHijri.
  ///
  /// In en, this message translates to:
  /// **'Hijri'**
  String get calendarHijri;

  /// No description provided for @calendarGregorian.
  ///
  /// In en, this message translates to:
  /// **'Gregorian'**
  String get calendarGregorian;

  /// No description provided for @calendarMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get calendarMonth;

  /// No description provided for @calendarYear.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get calendarYear;

  /// No description provided for @calendarShowDay.
  ///
  /// In en, this message translates to:
  /// **'Show this day\'s times'**
  String get calendarShowDay;

  /// No description provided for @calendarChosen.
  ///
  /// In en, this message translates to:
  /// **'Chosen'**
  String get calendarChosen;

  /// No description provided for @prayerSunrise.
  ///
  /// In en, this message translates to:
  /// **'Sunrise'**
  String get prayerSunrise;

  /// No description provided for @prayerNext.
  ///
  /// In en, this message translates to:
  /// **'Next prayer'**
  String get prayerNext;

  /// No description provided for @prayerTimeLeft.
  ///
  /// In en, this message translates to:
  /// **'left'**
  String get prayerTimeLeft;

  /// No description provided for @prayerFajrEnds.
  ///
  /// In en, this message translates to:
  /// **'Fajr\'s time ends'**
  String get prayerFajrEnds;

  /// No description provided for @prayerThenIn.
  ///
  /// In en, this message translates to:
  /// **'{prayer} in {left} ({time})'**
  String prayerThenIn(String prayer, String left, String time);

  /// No description provided for @prayerMidnightIn.
  ///
  /// In en, this message translates to:
  /// **'Middle of the night in {left} ({time})'**
  String prayerMidnightIn(String left, String time);

  /// No description provided for @prayerLastThirdIn.
  ///
  /// In en, this message translates to:
  /// **'Last third of the night in {left} ({time})'**
  String prayerLastThirdIn(String left, String time);

  /// No description provided for @prayerMidnightPassed.
  ///
  /// In en, this message translates to:
  /// **'The middle of the night was at {time}'**
  String prayerMidnightPassed(String time);

  /// No description provided for @prayerLastThirdBegun.
  ///
  /// In en, this message translates to:
  /// **'The last third of the night began at {time} and runs until Fajr'**
  String prayerLastThirdBegun(String time);

  /// No description provided for @prayerIn.
  ///
  /// In en, this message translates to:
  /// **'in {duration}'**
  String prayerIn(String duration);

  /// No description provided for @prayerDuration.
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String prayerDuration(String hours, String minutes);

  /// No description provided for @prayerDurationMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String prayerDurationMinutes(String minutes);

  /// No description provided for @qiblaNoPlaceTitle.
  ///
  /// In en, this message translates to:
  /// **'Find the Qibla'**
  String get qiblaNoPlaceTitle;

  /// No description provided for @qiblaNoPlaceBody.
  ///
  /// In en, this message translates to:
  /// **'Use your location, or set it on the map, to see the Qibla from where you are. It is worked out on your phone.'**
  String get qiblaNoPlaceBody;

  /// No description provided for @calendarNoPlaceTitle.
  ///
  /// In en, this message translates to:
  /// **'Prayer calendar'**
  String get calendarNoPlaceTitle;

  /// No description provided for @calendarNoPlaceBody.
  ///
  /// In en, this message translates to:
  /// **'Use your location, or set it on the map, to see the times of every day of the month.'**
  String get calendarNoPlaceBody;

  /// No description provided for @prayerNoPlaceTitle.
  ///
  /// In en, this message translates to:
  /// **'Find prayer times'**
  String get prayerNoPlaceTitle;

  /// No description provided for @prayerNoPlaceBody.
  ///
  /// In en, this message translates to:
  /// **'Choose approximate or precise location, or select a place on the map. Times are calculated on your phone.'**
  String get prayerNoPlaceBody;

  /// No description provided for @prayerLoadError.
  ///
  /// In en, this message translates to:
  /// **'The prayer times could not be loaded.'**
  String get prayerLoadError;

  /// No description provided for @prayerLoadErrorBody.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong while reading them. Try again.'**
  String get prayerLoadErrorBody;

  /// No description provided for @prayerLocate.
  ///
  /// In en, this message translates to:
  /// **'Use my location'**
  String get prayerLocate;

  /// No description provided for @prayerUpdateLocation.
  ///
  /// In en, this message translates to:
  /// **'Update my location'**
  String get prayerUpdateLocation;

  /// No description provided for @prayerLocating.
  ///
  /// In en, this message translates to:
  /// **'Finding your location…'**
  String get prayerLocating;

  /// No description provided for @prayerChooseMap.
  ///
  /// In en, this message translates to:
  /// **'Choose a place on the map'**
  String get prayerChooseMap;

  /// No description provided for @prayerChooseMapHint.
  ///
  /// In en, this message translates to:
  /// **'Set the place of your prayer times and adhan on the map'**
  String get prayerChooseMapHint;

  /// No description provided for @prayerMapTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your place'**
  String get prayerMapTitle;

  /// No description provided for @prayerMapHint.
  ///
  /// In en, this message translates to:
  /// **'Move the map until the tip of the pin points at your place'**
  String get prayerMapHint;

  /// Under the coordinates of a chosen point that could not be named.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t find the name of this place. You can still use this point.'**
  String get prayerMapNameFailed;

  /// No description provided for @prayerMapOnline.
  ///
  /// In en, this message translates to:
  /// **'The map and search need the internet.'**
  String get prayerMapOnline;

  /// No description provided for @prayerMapNoPlace.
  ///
  /// In en, this message translates to:
  /// **'No place chosen yet'**
  String get prayerMapNoPlace;

  /// No description provided for @prayerMapNaming.
  ///
  /// In en, this message translates to:
  /// **'Finding the place\'s name…'**
  String get prayerMapNaming;

  /// No description provided for @prayerMapCurrentLocation.
  ///
  /// In en, this message translates to:
  /// **'Use my current location'**
  String get prayerMapCurrentLocation;

  /// No description provided for @prayerMapSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search for a city or address'**
  String get prayerMapSearchHint;

  /// No description provided for @prayerMapSearch.
  ///
  /// In en, this message translates to:
  /// **'Search for a place'**
  String get prayerMapSearch;

  /// No description provided for @prayerMapNoResults.
  ///
  /// In en, this message translates to:
  /// **'No place matched that name.'**
  String get prayerMapNoResults;

  /// No description provided for @placeSearching.
  ///
  /// In en, this message translates to:
  /// **'Searching…'**
  String get placeSearching;

  /// No description provided for @placeSearchFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t search. Check your internet connection.'**
  String get placeSearchFailed;

  /// No description provided for @mapCreditTooltip.
  ///
  /// In en, this message translates to:
  /// **'About the map data'**
  String get mapCreditTooltip;

  /// No description provided for @mapZoomIn.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get mapZoomIn;

  /// No description provided for @mapZoomOut.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get mapZoomOut;

  /// No description provided for @prayerLocationUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Could not find your location. Check location services and permission, or choose a place on the map.'**
  String get prayerLocationUnavailable;

  /// No description provided for @prayerMapSave.
  ///
  /// In en, this message translates to:
  /// **'Use this place'**
  String get prayerMapSave;

  /// No description provided for @prayerMapSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get prayerMapSaving;

  /// No description provided for @locationOffMessage.
  ///
  /// In en, this message translates to:
  /// **'Location is switched off on your phone. Turn it on, then come back here.'**
  String get locationOffMessage;

  /// No description provided for @locationOffAction.
  ///
  /// In en, this message translates to:
  /// **'Turn on location'**
  String get locationOffAction;

  /// No description provided for @locationDeniedMessage.
  ///
  /// In en, this message translates to:
  /// **'The app needs your OK to know where you are. Press the button again and choose “Allow”.'**
  String get locationDeniedMessage;

  /// No description provided for @locationBlockedMessage.
  ///
  /// In en, this message translates to:
  /// **'Location is blocked for this app. Open settings and allow it.'**
  String get locationBlockedMessage;

  /// No description provided for @locationBlockedAction.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get locationBlockedAction;

  /// No description provided for @locationNoFixMessage.
  ///
  /// In en, this message translates to:
  /// **'Your phone could not find where you are just now. Try again in the open or near a window, or choose a place on the map.'**
  String get locationNoFixMessage;

  /// No description provided for @prayerPlaceLine.
  ///
  /// In en, this message translates to:
  /// **'Coordinates: {latitude}, {longitude}'**
  String prayerPlaceLine(String latitude, String longitude);

  /// No description provided for @prayerEstimatedNotice.
  ///
  /// In en, this message translates to:
  /// **'The sun does not rise or set at your place today, so these times are worked out for latitude {latitude} with your longitude.'**
  String prayerEstimatedNotice(String latitude);

  /// No description provided for @prayerMethodAuto.
  ///
  /// In en, this message translates to:
  /// **'Automatic for your place'**
  String get prayerMethodAuto;

  /// No description provided for @prayerMethodAutoWith.
  ///
  /// In en, this message translates to:
  /// **'Automatic: {method}'**
  String prayerMethodAutoWith(String method);

  /// No description provided for @prayerAlertsAll.
  ///
  /// In en, this message translates to:
  /// **'Alert for all five'**
  String get prayerAlertsAll;

  /// No description provided for @prayerAlertsHint.
  ///
  /// In en, this message translates to:
  /// **'A notification when the time comes. With the Adhan settings on, the adhan plays by itself; otherwise it uses your phone\'s notification sound.'**
  String get prayerAlertsHint;

  /// No description provided for @prayerAlertOnFor.
  ///
  /// In en, this message translates to:
  /// **'{prayer} alert on'**
  String prayerAlertOnFor(String prayer);

  /// No description provided for @prayerAlertOffFor.
  ///
  /// In en, this message translates to:
  /// **'{prayer} alert off'**
  String prayerAlertOffFor(String prayer);

  /// No description provided for @prayerExactNote.
  ///
  /// In en, this message translates to:
  /// **'Android may delay the alert, sometimes by a long while, unless exact alarms are allowed.'**
  String get prayerExactNote;

  /// No description provided for @prayerExactAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow exact timing'**
  String get prayerExactAllow;

  /// No description provided for @prayerAlertTitle.
  ///
  /// In en, this message translates to:
  /// **'Time for the {prayer} prayer'**
  String prayerAlertTitle(String prayer);

  /// No description provided for @prayerAlertBody.
  ///
  /// In en, this message translates to:
  /// **'Tap to see the prayer times.'**
  String get prayerAlertBody;

  /// No description provided for @prayerHadithSwitch.
  ///
  /// In en, this message translates to:
  /// **'A hadith about the prayer'**
  String get prayerHadithSwitch;

  /// No description provided for @prayerHadithHint.
  ///
  /// In en, this message translates to:
  /// **'A hadith from al-Bukhari or Muslim where it can be acted on: about wudu and going to the mosque in the reminder before a prayer, about praying at the adhan, and about the dhikr in the reminder after it.'**
  String get prayerHadithHint;

  /// No description provided for @prayerHadithNarrator.
  ///
  /// In en, this message translates to:
  /// **'Narrated by {name}'**
  String prayerHadithNarrator(String name);

  /// No description provided for @prayerHadithSource.
  ///
  /// In en, this message translates to:
  /// **'Recorded by {books}'**
  String prayerHadithSource(String books);

  /// No description provided for @prayerHadithBukhari.
  ///
  /// In en, this message translates to:
  /// **'al-Bukhari ({number})'**
  String prayerHadithBukhari(String number);

  /// No description provided for @prayerHadithMuslim.
  ///
  /// In en, this message translates to:
  /// **'Muslim ({number})'**
  String prayerHadithMuslim(String number);

  /// No description provided for @prayerHadithTwoBooks.
  ///
  /// In en, this message translates to:
  /// **'{first} and {second}'**
  String prayerHadithTwoBooks(String first, String second);

  /// No description provided for @prayerHadithPageTitle.
  ///
  /// In en, this message translates to:
  /// **'A hadith about the prayer'**
  String get prayerHadithPageTitle;

  /// No description provided for @prayerHadithCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy the hadith'**
  String get prayerHadithCopy;

  /// No description provided for @prayerHadithMissing.
  ///
  /// In en, this message translates to:
  /// **'This hadith is not in the list.'**
  String get prayerHadithMissing;

  /// No description provided for @sunnahBeforeFajr.
  ///
  /// In en, this message translates to:
  /// **'Sunnah of Fajr: two rak\'ahs before the obligatory prayer, «better than the world and all it holds».'**
  String get sunnahBeforeFajr;

  /// No description provided for @sunnahBeforeDhuhr.
  ///
  /// In en, this message translates to:
  /// **'Sunnah before Dhuhr: four rak\'ahs before the obligatory prayer.'**
  String get sunnahBeforeDhuhr;

  /// No description provided for @sunnahAfterDhuhr.
  ///
  /// In en, this message translates to:
  /// **'Sunnah after Dhuhr: two rak\'ahs after the obligatory prayer.'**
  String get sunnahAfterDhuhr;

  /// No description provided for @sunnahAfterMaghrib.
  ///
  /// In en, this message translates to:
  /// **'Sunnah after Maghrib: two rak\'ahs after the obligatory prayer.'**
  String get sunnahAfterMaghrib;

  /// No description provided for @sunnahAfterIsha.
  ///
  /// In en, this message translates to:
  /// **'Sunnah after Isha: two rak\'ahs after the obligatory prayer.'**
  String get sunnahAfterIsha;

  /// No description provided for @sunnahAfterJumuah.
  ///
  /// In en, this message translates to:
  /// **'Sunnah after Jumu\'ah: four rak\'ahs in the mosque, or two at home.'**
  String get sunnahAfterJumuah;

  /// No description provided for @prayerRenewTitle.
  ///
  /// In en, this message translates to:
  /// **'Open the app to keep the prayer alerts'**
  String get prayerRenewTitle;

  /// No description provided for @prayerRenewBody.
  ///
  /// In en, this message translates to:
  /// **'This is the last alert planned. Open the app to plan the coming days.'**
  String get prayerRenewBody;

  /// No description provided for @eidFitr.
  ///
  /// In en, this message translates to:
  /// **'Eid al-Fitr'**
  String get eidFitr;

  /// No description provided for @eidAdha.
  ///
  /// In en, this message translates to:
  /// **'Eid al-Adha'**
  String get eidAdha;

  /// No description provided for @eidPrayerName.
  ///
  /// In en, this message translates to:
  /// **'{eid} prayer'**
  String eidPrayerName(String eid);

  /// No description provided for @eidPrayerAbout.
  ///
  /// In en, this message translates to:
  /// **'About {time}'**
  String eidPrayerAbout(String time);

  /// No description provided for @eidMorningBody.
  ///
  /// In en, this message translates to:
  /// **'Today is {eid}: the Eid prayer begins once the sun has risen, about {time}, and mosques differ in its time. Saying the takbeer until the prayer is sunnah.'**
  String eidMorningBody(String eid, String time);

  /// No description provided for @takbeerFitrEve.
  ///
  /// In en, this message translates to:
  /// **'Tonight is the eve of Eid al-Fitr: say the takbeer from sunset until the Eid prayer: «Allahu akbar, Allahu akbar, la ilaha illallah, wallahu akbar, Allahu akbar, wa lillahil-hamd».'**
  String get takbeerFitrEve;

  /// No description provided for @takbeerAfterPrayer.
  ///
  /// In en, this message translates to:
  /// **'The takbeer after the prayer, from Fajr of the day of Arafah to Asr of the last day of Tashreeq: «Allahu akbar, Allahu akbar, la ilaha illallah, wallahu akbar, Allahu akbar, wa lillahil-hamd».'**
  String get takbeerAfterPrayer;

  /// No description provided for @takbeerTenDays.
  ///
  /// In en, this message translates to:
  /// **'The ten days of Dhul-Hijjah, the best days of the year, have begun: say much takbeer, tahleel and tahmeed in them.'**
  String get takbeerTenDays;

  /// No description provided for @alarmsTitle.
  ///
  /// In en, this message translates to:
  /// **'Prayer alarms'**
  String get alarmsTitle;

  /// No description provided for @alarmsTileSubtitle.
  ///
  /// In en, this message translates to:
  /// **'An alarm before or after any prayer, as long as you choose'**
  String get alarmsTileSubtitle;

  /// No description provided for @alarmsIntro.
  ///
  /// In en, this message translates to:
  /// **'The alarm rings like an alarm clock, the hours and minutes you choose before or after the prayer, and follows your place\'s prayer times every day: when the time moves, it moves too.'**
  String get alarmsIntro;

  /// No description provided for @alarmsIosNote.
  ///
  /// In en, this message translates to:
  /// **'On this iPhone (before iOS 26) the alarm does not ring like an alarm clock: it comes as a notification with sound that gets through Focus, planned only two days ahead. Open the app every day or two so it keeps coming.'**
  String get alarmsIosNote;

  /// No description provided for @alarmsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No alarms yet'**
  String get alarmsEmpty;

  /// No description provided for @alarmsEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Add one to wake you before Fajr, or to remind you after Isha.'**
  String get alarmsEmptyHint;

  /// No description provided for @alarmAdd.
  ///
  /// In en, this message translates to:
  /// **'Add an alarm'**
  String get alarmAdd;

  /// No description provided for @alarmNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New alarm'**
  String get alarmNewTitle;

  /// No description provided for @alarmEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit alarm'**
  String get alarmEditTitle;

  /// No description provided for @alarmPrayerField.
  ///
  /// In en, this message translates to:
  /// **'Prayer'**
  String get alarmPrayerField;

  /// No description provided for @alarmBeforeOption.
  ///
  /// In en, this message translates to:
  /// **'Before'**
  String get alarmBeforeOption;

  /// No description provided for @alarmAfterOption.
  ///
  /// In en, this message translates to:
  /// **'After'**
  String get alarmAfterOption;

  /// No description provided for @alarmLengthLabel.
  ///
  /// In en, this message translates to:
  /// **'How long before or after?'**
  String get alarmLengthLabel;

  /// No description provided for @alarmHoursLine.
  ///
  /// In en, this message translates to:
  /// **'Hours: {number}'**
  String alarmHoursLine(String number);

  /// No description provided for @alarmMinutesLine.
  ///
  /// In en, this message translates to:
  /// **'Minutes: {number}'**
  String alarmMinutesLine(String number);

  /// No description provided for @alarmLess.
  ///
  /// In en, this message translates to:
  /// **'Less'**
  String get alarmLess;

  /// No description provided for @alarmMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get alarmMore;

  /// No description provided for @alarmDaysLabel.
  ///
  /// In en, this message translates to:
  /// **'Days'**
  String get alarmDaysLabel;

  /// No description provided for @alarmDaysHint.
  ///
  /// In en, this message translates to:
  /// **'With none chosen it rings every day.'**
  String get alarmDaysHint;

  /// No description provided for @alarmEveryDay.
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get alarmEveryDay;

  /// No description provided for @alarmLabelField.
  ///
  /// In en, this message translates to:
  /// **'Alarm name (optional)'**
  String get alarmLabelField;

  /// No description provided for @alarmSave.
  ///
  /// In en, this message translates to:
  /// **'Save alarm'**
  String get alarmSave;

  /// No description provided for @alarmDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete alarm'**
  String get alarmDelete;

  /// No description provided for @alarmDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'This alarm is deleted and won\'t ring again.'**
  String get alarmDeleteConfirm;

  /// No description provided for @alarmDeleteYes.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get alarmDeleteYes;

  /// No description provided for @alarmKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep'**
  String get alarmKeep;

  /// No description provided for @alarmNextRing.
  ///
  /// In en, this message translates to:
  /// **'Next rings {when}'**
  String alarmNextRing(String when);

  /// No description provided for @alarmLimit.
  ///
  /// In en, this message translates to:
  /// **'You have the most alarms allowed ({count}).'**
  String alarmLimit(String count);

  /// No description provided for @alarmPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Notifications aren\'t allowed, so the alarm was saved off.'**
  String get alarmPermissionDenied;

  /// No description provided for @alarmNoPlace.
  ///
  /// In en, this message translates to:
  /// **'Choose your place first, so the alarms\' times can be worked out.'**
  String get alarmNoPlace;

  /// No description provided for @alarmJumuahOnly.
  ///
  /// In en, this message translates to:
  /// **'Rings on Fridays only.'**
  String get alarmJumuahOnly;

  /// No description provided for @alarmEidOnly.
  ///
  /// In en, this message translates to:
  /// **'Rings on the two Eids only.'**
  String get alarmEidOnly;

  /// No description provided for @alarmStopTitle.
  ///
  /// In en, this message translates to:
  /// **'Turn off the alarm'**
  String get alarmStopTitle;

  /// No description provided for @alarmStopOnce.
  ///
  /// In en, this message translates to:
  /// **'The next ring only'**
  String get alarmStopOnce;

  /// No description provided for @alarmStopOnceHint.
  ///
  /// In en, this message translates to:
  /// **'It will not ring {when}, and rings as usual after that.'**
  String alarmStopOnceHint(String when);

  /// No description provided for @alarmStopAlways.
  ///
  /// In en, this message translates to:
  /// **'Turn it off altogether'**
  String get alarmStopAlways;

  /// No description provided for @alarmStopAlwaysHint.
  ///
  /// In en, this message translates to:
  /// **'It stays off until you turn it on again.'**
  String get alarmStopAlwaysHint;

  /// No description provided for @alarmOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get alarmOff;

  /// No description provided for @alarmAnchorEid.
  ///
  /// In en, this message translates to:
  /// **'Eid prayer'**
  String get alarmAnchorEid;

  /// No description provided for @alarmBefore.
  ///
  /// In en, this message translates to:
  /// **'{length} before {prayer}'**
  String alarmBefore(String prayer, String length);

  /// No description provided for @alarmAfter.
  ///
  /// In en, this message translates to:
  /// **'{length} after {prayer}'**
  String alarmAfter(String prayer, String length);

  /// No description provided for @alarmAt.
  ///
  /// In en, this message translates to:
  /// **'At {prayer}'**
  String alarmAt(String prayer);

  /// No description provided for @alarmAnd.
  ///
  /// In en, this message translates to:
  /// **' and '**
  String get alarmAnd;

  /// No description provided for @hoursCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 hour} other{{number} hours}}'**
  String hoursCount(int count, String number);

  /// No description provided for @alarmRingBody.
  ///
  /// In en, this message translates to:
  /// **'{prayer} {time}'**
  String alarmRingBody(String prayer, String time);

  /// No description provided for @alarmStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get alarmStop;

  /// No description provided for @alarmSnoozeFor.
  ///
  /// In en, this message translates to:
  /// **'Snooze {length}'**
  String alarmSnoozeFor(String length);

  /// No description provided for @alarmSnoozedUntil.
  ///
  /// In en, this message translates to:
  /// **'Snoozed. It rings again at {time}'**
  String alarmSnoozedUntil(String time);

  /// No description provided for @alarmRingNow.
  ///
  /// In en, this message translates to:
  /// **'Ring now'**
  String get alarmRingNow;

  /// No description provided for @alarmSnoozeDismiss.
  ///
  /// In en, this message translates to:
  /// **'Cancel snooze'**
  String get alarmSnoozeDismiss;

  /// No description provided for @alarmNotificationsOff.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off for the app, so a ringing alarm cannot show its screen or its Stop and Snooze buttons. Allow notifications.'**
  String get alarmNotificationsOff;

  /// No description provided for @alarmNotificationsAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow notifications'**
  String get alarmNotificationsAllow;

  /// No description provided for @alarmExactOff.
  ///
  /// In en, this message translates to:
  /// **'Without the exact alarms permission an alarm may ring late, possibly by a long while, and some phones only show a notification. Allow it so the alarm rings on the minute like your clock app.'**
  String get alarmExactOff;

  /// No description provided for @alarmExactAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow exact alarms'**
  String get alarmExactAllow;

  /// No description provided for @alarmToneBeeps.
  ///
  /// In en, this message translates to:
  /// **'Alarm beeps'**
  String get alarmToneBeeps;

  /// No description provided for @alarmToneSoft.
  ///
  /// In en, this message translates to:
  /// **'Soft tone'**
  String get alarmToneSoft;

  /// No description provided for @alarmToneFromFile.
  ///
  /// In en, this message translates to:
  /// **'Choose a sound file'**
  String get alarmToneFromFile;

  /// No description provided for @alarmToneFile.
  ///
  /// In en, this message translates to:
  /// **'Sound file'**
  String get alarmToneFile;

  /// No description provided for @alarmToneBad.
  ///
  /// In en, this message translates to:
  /// **'That file cannot be played. Choose another sound.'**
  String get alarmToneBad;

  /// No description provided for @alarmVolumeLabel.
  ///
  /// In en, this message translates to:
  /// **'Alarm volume'**
  String get alarmVolumeLabel;

  /// No description provided for @alarmVolumeAsPhone.
  ///
  /// In en, this message translates to:
  /// **'As the phone is'**
  String get alarmVolumeAsPhone;

  /// No description provided for @alarmVolumePercent.
  ///
  /// In en, this message translates to:
  /// **'{percent}%'**
  String alarmVolumePercent(String percent);

  /// No description provided for @alarmRiseLabel.
  ///
  /// In en, this message translates to:
  /// **'Sound rises'**
  String get alarmRiseLabel;

  /// No description provided for @alarmRiseNone.
  ///
  /// In en, this message translates to:
  /// **'Loud at once'**
  String get alarmRiseNone;

  /// No description provided for @alarmRiseOver.
  ///
  /// In en, this message translates to:
  /// **'Rises over {seconds} seconds'**
  String alarmRiseOver(String seconds);

  /// No description provided for @alarmRingLengthLabel.
  ///
  /// In en, this message translates to:
  /// **'Rings for, if unanswered'**
  String get alarmRingLengthLabel;

  /// No description provided for @alarmReset.
  ///
  /// In en, this message translates to:
  /// **'Restore the defaults'**
  String get alarmReset;

  /// No description provided for @alarmTryNow.
  ///
  /// In en, this message translates to:
  /// **'Try the alarm now'**
  String get alarmTryNow;

  /// No description provided for @alarmTryTitle.
  ///
  /// In en, this message translates to:
  /// **'Trying the alarm'**
  String get alarmTryTitle;

  /// No description provided for @alarmTryFailed.
  ///
  /// In en, this message translates to:
  /// **'The trial could not start.'**
  String get alarmTryFailed;

  /// No description provided for @alarmToneLabel.
  ///
  /// In en, this message translates to:
  /// **'Sound'**
  String get alarmToneLabel;

  /// No description provided for @alarmToneTakbir.
  ///
  /// In en, this message translates to:
  /// **'Takbir (default)'**
  String get alarmToneTakbir;

  /// No description provided for @alarmTonePhoneDefault.
  ///
  /// In en, this message translates to:
  /// **'The phone\'s alarm sound'**
  String get alarmTonePhoneDefault;

  /// No description provided for @alarmTonePick.
  ///
  /// In en, this message translates to:
  /// **'Choose from the phone\'s sounds'**
  String get alarmTonePick;

  /// No description provided for @alarmTonePhoneUnnamed.
  ///
  /// In en, this message translates to:
  /// **'A sound from the phone'**
  String get alarmTonePhoneUnnamed;

  /// No description provided for @alarmToneHint.
  ///
  /// In en, this message translates to:
  /// **'The takbir is a voice without music. The phone\'s sounds are its alarm sounds and ringtones.'**
  String get alarmToneHint;

  /// No description provided for @alarmToneListen.
  ///
  /// In en, this message translates to:
  /// **'Listen'**
  String get alarmToneListen;

  /// No description provided for @alarmToneStopListening.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get alarmToneStopListening;

  /// No description provided for @alarmOptionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Alarm settings'**
  String get alarmOptionsTitle;

  /// No description provided for @alarmOptionsHint.
  ///
  /// In en, this message translates to:
  /// **'For every prayer alarm.'**
  String get alarmOptionsHint;

  /// No description provided for @alarmSnoozeLength.
  ///
  /// In en, this message translates to:
  /// **'Snooze length'**
  String get alarmSnoozeLength;

  /// No description provided for @alarmUpcomingLabel.
  ///
  /// In en, this message translates to:
  /// **'Notice before an alarm'**
  String get alarmUpcomingLabel;

  /// No description provided for @alarmUpcomingHint.
  ///
  /// In en, this message translates to:
  /// **'A notice that the next alarm is coming, with no banner over the screen. It has a button to stop today\'s alarm only. To remove the notice and keep the alarm, use its hide button on Android, or swipe it away on iPhone. A tap opens the alarms page.'**
  String get alarmUpcomingHint;

  /// No description provided for @alarmUpcomingOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get alarmUpcomingOff;

  /// No description provided for @alarmUpcomingTitle.
  ///
  /// In en, this message translates to:
  /// **'Upcoming alarm'**
  String get alarmUpcomingTitle;

  /// No description provided for @alarmUpcomingSkip.
  ///
  /// In en, this message translates to:
  /// **'Stop today\'s alarm'**
  String get alarmUpcomingSkip;

  /// No description provided for @alarmUpcomingDismiss.
  ///
  /// In en, this message translates to:
  /// **'Hide notice'**
  String get alarmUpcomingDismiss;

  /// No description provided for @alarmUpcomingBody.
  ///
  /// In en, this message translates to:
  /// **'{name} alarm at {time}'**
  String alarmUpcomingBody(String name, String time);

  /// No description provided for @alarmDismissed.
  ///
  /// In en, this message translates to:
  /// **'Dismissed: {when} will not ring'**
  String alarmDismissed(String when);

  /// No description provided for @alarmTurnBackOn.
  ///
  /// In en, this message translates to:
  /// **'Turn back on'**
  String get alarmTurnBackOn;

  /// No description provided for @alarmVolumeKeysLabel.
  ///
  /// In en, this message translates to:
  /// **'Volume buttons while it rings'**
  String get alarmVolumeKeysLabel;

  /// No description provided for @alarmVolumeKeysSnooze.
  ///
  /// In en, this message translates to:
  /// **'Snooze'**
  String get alarmVolumeKeysSnooze;

  /// No description provided for @alarmVolumeKeysStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get alarmVolumeKeysStop;

  /// No description provided for @alarmVolumeKeysNone.
  ///
  /// In en, this message translates to:
  /// **'Change the volume'**
  String get alarmVolumeKeysNone;

  /// No description provided for @alarmVibrate.
  ///
  /// In en, this message translates to:
  /// **'Vibrate'**
  String get alarmVibrate;

  /// No description provided for @alarmVibrateHint.
  ///
  /// In en, this message translates to:
  /// **'The phone vibrates while the alarm rings.'**
  String get alarmVibrateHint;

  /// No description provided for @alarmFillScreenOff.
  ///
  /// In en, this message translates to:
  /// **'A ringing alarm can\'t fill the screen, so it comes only as a notice. Allow it, to stop or snooze the alarm from a full screen, even on the lock screen.'**
  String get alarmFillScreenOff;

  /// No description provided for @alarmFillScreenAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get alarmFillScreenAllow;

  /// No description provided for @alarmChannelName.
  ///
  /// In en, this message translates to:
  /// **'Prayer alarms'**
  String get alarmChannelName;

  /// No description provided for @updateRequiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Update required'**
  String get updateRequiredTitle;

  /// No description provided for @updateRequiredBody.
  ///
  /// In en, this message translates to:
  /// **'This version of the app is no longer supported. Update it from the store to go on.'**
  String get updateRequiredBody;

  /// No description provided for @updateRequiredByHand.
  ///
  /// In en, this message translates to:
  /// **'This version of the app is no longer supported. Open the app store on your phone, search for {app}, and tap Update.'**
  String updateRequiredByHand(String app);

  /// No description provided for @updateAvailableTitle.
  ///
  /// In en, this message translates to:
  /// **'A new update'**
  String get updateAvailableTitle;

  /// No description provided for @updateAvailableBody.
  ///
  /// In en, this message translates to:
  /// **'A newer version of the app is in the store.'**
  String get updateAvailableBody;

  /// No description provided for @updateNow.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get updateNow;

  /// No description provided for @updateLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get updateLater;

  /// No description provided for @prayerChannelName.
  ///
  /// In en, this message translates to:
  /// **'Prayer time alerts'**
  String get prayerChannelName;

  /// No description provided for @prayerJumuah.
  ///
  /// In en, this message translates to:
  /// **'Jumu\'ah'**
  String get prayerJumuah;

  /// No description provided for @prayerGuideSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search the prayer guide'**
  String get prayerGuideSearchHint;

  /// No description provided for @prayerGuideSearchPrompt.
  ///
  /// In en, this message translates to:
  /// **'Type a prayer\'s name, like \"Witr\", or words from the guide.'**
  String get prayerGuideSearchPrompt;

  /// No description provided for @prayerGuideCompare.
  ///
  /// In en, this message translates to:
  /// **'The five prayers at a glance'**
  String get prayerGuideCompare;

  /// No description provided for @prayerGuideCompareHint.
  ///
  /// In en, this message translates to:
  /// **'Rak\'at, aloud or silent, and the Sunnahs before and after'**
  String get prayerGuideCompareHint;

  /// No description provided for @prayerGuideColumnPrayer.
  ///
  /// In en, this message translates to:
  /// **'Prayer'**
  String get prayerGuideColumnPrayer;

  /// No description provided for @prayerGuideColumnRakat.
  ///
  /// In en, this message translates to:
  /// **'Rak\'at'**
  String get prayerGuideColumnRakat;

  /// No description provided for @prayerGuideColumnRecitation.
  ///
  /// In en, this message translates to:
  /// **'Recitation'**
  String get prayerGuideColumnRecitation;

  /// No description provided for @prayerGuideColumnBefore.
  ///
  /// In en, this message translates to:
  /// **'Sunnah before'**
  String get prayerGuideColumnBefore;

  /// No description provided for @prayerGuideColumnAfter.
  ///
  /// In en, this message translates to:
  /// **'Sunnah after'**
  String get prayerGuideColumnAfter;

  /// No description provided for @prayerGuideAloud.
  ///
  /// In en, this message translates to:
  /// **'Aloud'**
  String get prayerGuideAloud;

  /// No description provided for @prayerGuideSilent.
  ///
  /// In en, this message translates to:
  /// **'Silent'**
  String get prayerGuideSilent;

  /// No description provided for @prayerGuideAloudFirstTwo.
  ///
  /// In en, this message translates to:
  /// **'Aloud in the first two'**
  String get prayerGuideAloudFirstTwo;

  /// No description provided for @prayerGuideConfirmed.
  ///
  /// In en, this message translates to:
  /// **'confirmed'**
  String get prayerGuideConfirmed;

  /// No description provided for @prayerGuideOptional.
  ///
  /// In en, this message translates to:
  /// **'not confirmed'**
  String get prayerGuideOptional;

  /// No description provided for @prayerGuideNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get prayerGuideNone;

  /// No description provided for @prayerGuideCountOr.
  ///
  /// In en, this message translates to:
  /// **'{first} or {second}'**
  String prayerGuideCountOr(String first, String second);

  /// No description provided for @prayerGuideRowHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a prayer to read about it.'**
  String get prayerGuideRowHint;

  /// No description provided for @prayerGuideNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get prayerGuideNotes;

  /// No description provided for @prayerGuideEvidence.
  ///
  /// In en, this message translates to:
  /// **'Evidence'**
  String get prayerGuideEvidence;

  /// No description provided for @prayerGuideRelated.
  ///
  /// In en, this message translates to:
  /// **'Related adhkar and duas'**
  String get prayerGuideRelated;

  /// No description provided for @prayerGuideLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load the prayer guide. Try again.'**
  String get prayerGuideLoadError;

  /// No description provided for @prayerGuideAbout.
  ///
  /// In en, this message translates to:
  /// **'Written for the app from the Quran and authentic hadith. Every topic lists its evidence and says where the schools of law differ. The explanations are in Arabic.'**
  String get prayerGuideAbout;

  /// No description provided for @prayerGuideStartHere.
  ///
  /// In en, this message translates to:
  /// **'Start here'**
  String get prayerGuideStartHere;

  /// No description provided for @prayerGuideStepByStep.
  ///
  /// In en, this message translates to:
  /// **'Go step by step'**
  String get prayerGuideStepByStep;

  /// No description provided for @prayerGuideNextTopic.
  ///
  /// In en, this message translates to:
  /// **'Next topic'**
  String get prayerGuideNextTopic;

  /// No description provided for @prayerGuideEvidenceCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 source from the Quran and Sunnah} other{{formatted} sources from the Quran and Sunnah}}'**
  String prayerGuideEvidenceCount(int count, String formatted);

  /// No description provided for @prayerSoonTitle.
  ///
  /// In en, this message translates to:
  /// **'{prayer} is near'**
  String prayerSoonTitle(String prayer);

  /// No description provided for @prayerSoonBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 minute to the adhan} other{{number} minutes to the adhan}}'**
  String prayerSoonBody(int count, String number);

  /// No description provided for @prayerSoonChannelNamed.
  ///
  /// In en, this message translates to:
  /// **'Before the prayer · {prayer}'**
  String prayerSoonChannelNamed(String prayer);

  /// No description provided for @prayerSoonSwitch.
  ///
  /// In en, this message translates to:
  /// **'Reminder before the prayer'**
  String get prayerSoonSwitch;

  /// No description provided for @prayerSoonHint.
  ///
  /// In en, this message translates to:
  /// **'A notification a while before the adhan, for the prayers whose alert is on.'**
  String get prayerSoonHint;

  /// No description provided for @prayerSoonMinutes.
  ///
  /// In en, this message translates to:
  /// **'Before the adhan'**
  String get prayerSoonMinutes;

  /// No description provided for @minutesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 minute} other{{number} minutes}}'**
  String minutesCount(int count, String number);

  /// No description provided for @qiblaTitle.
  ///
  /// In en, this message translates to:
  /// **'Qibla'**
  String get qiblaTitle;

  /// No description provided for @shortcutPrayer.
  ///
  /// In en, this message translates to:
  /// **'Prayer times and adhan'**
  String get shortcutPrayer;

  /// No description provided for @shortcutReader.
  ///
  /// In en, this message translates to:
  /// **'Continue reading'**
  String get shortcutReader;

  /// No description provided for @qiblaTileSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A compass that points to the Kaaba'**
  String get qiblaTileSubtitle;

  /// No description provided for @qiblaDirectionLine.
  ///
  /// In en, this message translates to:
  /// **'Qibla: {degrees}° · {direction}'**
  String qiblaDirectionLine(String degrees, String direction);

  /// No description provided for @qiblaSemantics.
  ///
  /// In en, this message translates to:
  /// **'Qibla compass. The Qibla is {degrees} degrees from north, towards the {direction}.'**
  String qiblaSemantics(String degrees, String direction);

  /// No description provided for @qiblaAligned.
  ///
  /// In en, this message translates to:
  /// **'You are facing the Qibla'**
  String get qiblaAligned;

  /// No description provided for @qiblaTurnRight.
  ///
  /// In en, this message translates to:
  /// **'Turn right {degrees}°'**
  String qiblaTurnRight(String degrees);

  /// No description provided for @qiblaTurnLeft.
  ///
  /// In en, this message translates to:
  /// **'Turn left {degrees}°'**
  String qiblaTurnLeft(String degrees);

  /// No description provided for @qiblaHintFlat.
  ///
  /// In en, this message translates to:
  /// **'Hold the phone flat, away from metal, speakers and magnetic cases.'**
  String get qiblaHintFlat;

  /// Takes the place of the hold-flat hint on the Qibla page while the phone's sensors say it is lying level.
  ///
  /// In en, this message translates to:
  /// **'The phone is level. Keep it away from metal, speakers and magnetic cases.'**
  String get qiblaLevel;

  /// Line under the Qibla dial when the phone points at the Qibla but is tilted, so facing it cannot be confirmed yet.
  ///
  /// In en, this message translates to:
  /// **'Hold the phone flat to confirm the direction'**
  String get qiblaHoldFlat;

  /// Line under the Qibla dial when the phone points at the Qibla but the compass cannot be trusted there: next to a magnetic pole.
  ///
  /// In en, this message translates to:
  /// **'The direction cannot be confirmed here'**
  String get qiblaUnconfirmed;

  /// Notice on the Qibla page where the Earth's horizontal magnetic field is weak (the World Magnetic Model's caution zone).
  ///
  /// In en, this message translates to:
  /// **'You are near the magnetic pole, where a compass may be several degrees off. Check the direction against the sun or a map.'**
  String get qiblaZoneCaution;

  /// Notice on the Qibla page where the Earth's horizontal magnetic field is too weak for any compass (the World Magnetic Model's blackout zone).
  ///
  /// In en, this message translates to:
  /// **'This close to the magnetic pole a compass does not work, and the dial cannot show the Qibla. Find north by the sun or on a map and turn by the angle above.'**
  String get qiblaZoneBlackout;

  /// No description provided for @qiblaHintCalibrate.
  ///
  /// In en, this message translates to:
  /// **'If the dial jumps, move the phone in a figure 8 to calibrate it.'**
  String get qiblaHintCalibrate;

  /// No description provided for @adhanSuggestionTitle.
  ///
  /// In en, this message translates to:
  /// **'Set up prayer alerts and adhan'**
  String get adhanSuggestionTitle;

  /// No description provided for @adhanSuggestionBody.
  ///
  /// In en, this message translates to:
  /// **'Choose your location and prayer alerts, then choose the adhan voice you prefer.'**
  String get adhanSuggestionBody;

  /// No description provided for @adhanSuggestionAction.
  ///
  /// In en, this message translates to:
  /// **'Set up prayer times'**
  String get adhanSuggestionAction;

  /// Note on the Qibla page of a device with no compass sensor. The dial's angle is from true north; {degrees} is the same direction as a hand compass reads it, from magnetic north.
  ///
  /// In en, this message translates to:
  /// **'This device has no compass sensor. The dial shows the Qibla measured from true north: find north by the sun or on a map, then turn by that angle. On a magnetic compass the Qibla is at {degrees}°.'**
  String qiblaNoSensor(String degrees);

  /// No description provided for @placeNow.
  ///
  /// In en, this message translates to:
  /// **'Where you are now'**
  String get placeNow;

  /// No description provided for @placeSaved.
  ///
  /// In en, this message translates to:
  /// **'Last saved location'**
  String get placeSaved;

  /// No description provided for @placePicked.
  ///
  /// In en, this message translates to:
  /// **'A place you chose on the map'**
  String get placePicked;

  /// No description provided for @placeFromAdhan.
  ///
  /// In en, this message translates to:
  /// **'Your prayer times location'**
  String get placeFromAdhan;

  /// No description provided for @placeFromQibla.
  ///
  /// In en, this message translates to:
  /// **'Your Qibla page location'**
  String get placeFromQibla;

  /// No description provided for @placeFromMosques.
  ///
  /// In en, this message translates to:
  /// **'Your nearest mosque location'**
  String get placeFromMosques;

  /// No description provided for @placeAccuracy.
  ///
  /// In en, this message translates to:
  /// **'Location accurate to about {meters} m'**
  String placeAccuracy(String meters);

  /// No description provided for @placeTakenAt.
  ///
  /// In en, this message translates to:
  /// **'Found on {date} at {time}'**
  String placeTakenAt(String date, String time);

  /// No description provided for @placeOpenMap.
  ///
  /// In en, this message translates to:
  /// **'Enlarge the map and choose a place'**
  String get placeOpenMap;

  /// No description provided for @qiblaPlaceTitle.
  ///
  /// In en, this message translates to:
  /// **'Qibla location'**
  String get qiblaPlaceTitle;

  /// No description provided for @qiblaPlaceHint.
  ///
  /// In en, this message translates to:
  /// **'Move the map until the tip of the pin points at where you are'**
  String get qiblaPlaceHint;

  /// No description provided for @qiblaPlaceMapNote.
  ///
  /// In en, this message translates to:
  /// **'Only for the Qibla. The place of your prayer times stays as it is.'**
  String get qiblaPlaceMapNote;

  /// No description provided for @qiblaPlaceUse.
  ///
  /// In en, this message translates to:
  /// **'Show the Qibla from here'**
  String get qiblaPlaceUse;

  /// No description provided for @qiblaNotHere.
  ///
  /// In en, this message translates to:
  /// **'This direction is from a saved or chosen place, not from where you are now. Update your location for the right one.'**
  String get qiblaNotHere;

  /// No description provided for @qiblaUpdatePlace.
  ///
  /// In en, this message translates to:
  /// **'Update my location'**
  String get qiblaUpdatePlace;

  /// No description provided for @qiblaNearKaaba.
  ///
  /// In en, this message translates to:
  /// **'You are very close to the Kaaba, where a small location error turns the direction. If you can see the Kaaba, face it.'**
  String get qiblaNearKaaba;

  /// No description provided for @qiblaPlaceNote.
  ///
  /// In en, this message translates to:
  /// **'The direction is worked out on your phone; the small map comes from the map service.'**
  String get qiblaPlaceNote;

  /// No description provided for @compassNorth.
  ///
  /// In en, this message translates to:
  /// **'north'**
  String get compassNorth;

  /// No description provided for @compassNorthEast.
  ///
  /// In en, this message translates to:
  /// **'north-east'**
  String get compassNorthEast;

  /// No description provided for @compassEast.
  ///
  /// In en, this message translates to:
  /// **'east'**
  String get compassEast;

  /// No description provided for @compassSouthEast.
  ///
  /// In en, this message translates to:
  /// **'south-east'**
  String get compassSouthEast;

  /// No description provided for @compassSouth.
  ///
  /// In en, this message translates to:
  /// **'south'**
  String get compassSouth;

  /// No description provided for @compassSouthWest.
  ///
  /// In en, this message translates to:
  /// **'south-west'**
  String get compassSouthWest;

  /// No description provided for @compassWest.
  ///
  /// In en, this message translates to:
  /// **'west'**
  String get compassWest;

  /// No description provided for @compassNorthWest.
  ///
  /// In en, this message translates to:
  /// **'north-west'**
  String get compassNorthWest;

  /// No description provided for @compassLetterNorth.
  ///
  /// In en, this message translates to:
  /// **'N'**
  String get compassLetterNorth;

  /// No description provided for @compassLetterEast.
  ///
  /// In en, this message translates to:
  /// **'E'**
  String get compassLetterEast;

  /// No description provided for @compassLetterSouth.
  ///
  /// In en, this message translates to:
  /// **'S'**
  String get compassLetterSouth;

  /// No description provided for @compassLetterWest.
  ///
  /// In en, this message translates to:
  /// **'W'**
  String get compassLetterWest;

  /// No description provided for @hijriMonth1.
  ///
  /// In en, this message translates to:
  /// **'Muharram'**
  String get hijriMonth1;

  /// No description provided for @hijriMonth2.
  ///
  /// In en, this message translates to:
  /// **'Safar'**
  String get hijriMonth2;

  /// No description provided for @hijriMonth3.
  ///
  /// In en, this message translates to:
  /// **'Rabi\' al-Awwal'**
  String get hijriMonth3;

  /// No description provided for @hijriMonth4.
  ///
  /// In en, this message translates to:
  /// **'Rabi\' al-Thani'**
  String get hijriMonth4;

  /// No description provided for @hijriMonth5.
  ///
  /// In en, this message translates to:
  /// **'Jumada al-Awwal'**
  String get hijriMonth5;

  /// No description provided for @hijriMonth6.
  ///
  /// In en, this message translates to:
  /// **'Jumada al-Thani'**
  String get hijriMonth6;

  /// No description provided for @hijriMonth7.
  ///
  /// In en, this message translates to:
  /// **'Rajab'**
  String get hijriMonth7;

  /// No description provided for @hijriMonth8.
  ///
  /// In en, this message translates to:
  /// **'Sha\'ban'**
  String get hijriMonth8;

  /// No description provided for @hijriMonth9.
  ///
  /// In en, this message translates to:
  /// **'Ramadan'**
  String get hijriMonth9;

  /// No description provided for @hijriMonth10.
  ///
  /// In en, this message translates to:
  /// **'Shawwal'**
  String get hijriMonth10;

  /// No description provided for @hijriMonth11.
  ///
  /// In en, this message translates to:
  /// **'Dhu al-Qi\'dah'**
  String get hijriMonth11;

  /// No description provided for @hijriMonth12.
  ///
  /// In en, this message translates to:
  /// **'Dhu al-Hijjah'**
  String get hijriMonth12;

  /// No description provided for @hijriDateLine.
  ///
  /// In en, this message translates to:
  /// **'{day} {month} {year} AH'**
  String hijriDateLine(String day, String month, String year);

  /// No description provided for @hijriMonthYear.
  ///
  /// In en, this message translates to:
  /// **'{month} {year} AH'**
  String hijriMonthYear(String month, String year);

  /// No description provided for @calendarSpan.
  ///
  /// In en, this message translates to:
  /// **'{from} – {to}'**
  String calendarSpan(String from, String to);

  /// No description provided for @prayerWidgetEmpty.
  ///
  /// In en, this message translates to:
  /// **'Open Mushafi to refresh prayer times'**
  String get prayerWidgetEmpty;

  /// No description provided for @adhanTitle.
  ///
  /// In en, this message translates to:
  /// **'Adhan sound'**
  String get adhanTitle;

  /// No description provided for @adhanLoadError.
  ///
  /// In en, this message translates to:
  /// **'The adhan settings could not be loaded.'**
  String get adhanLoadError;

  /// No description provided for @adhanTileSubtitle.
  ///
  /// In en, this message translates to:
  /// **'The voice and how the alert behaves'**
  String get adhanTileSubtitle;

  /// No description provided for @adhanSectionAlert.
  ///
  /// In en, this message translates to:
  /// **'Alert'**
  String get adhanSectionAlert;

  /// No description provided for @adhanPlaySwitch.
  ///
  /// In en, this message translates to:
  /// **'Play the adhan at prayer time'**
  String get adhanPlaySwitch;

  /// No description provided for @adhanPlayHint.
  ///
  /// In en, this message translates to:
  /// **'It starts by itself, with a notice that stays on screen until you stop it, like a call.'**
  String get adhanPlayHint;

  /// No description provided for @adhanFlipSwitch.
  ///
  /// In en, this message translates to:
  /// **'Stop when the phone is turned face down'**
  String get adhanFlipSwitch;

  /// No description provided for @adhanFlipHint.
  ///
  /// In en, this message translates to:
  /// **'Put the screen against the table to silence the adhan, and the voice of the iqama and prayer-soon notices too.'**
  String get adhanFlipHint;

  /// No description provided for @adhanVolumeKeysSwitch.
  ///
  /// In en, this message translates to:
  /// **'Stop the adhan with the volume buttons'**
  String get adhanVolumeKeysSwitch;

  /// No description provided for @adhanVolumeKeysHint.
  ///
  /// In en, this message translates to:
  /// **'A press of volume up or down stops the adhan and silences the voice of the iqama and prayer-soon notices, as it silences a ringing call.'**
  String get adhanVolumeKeysHint;

  /// No description provided for @adhanAnnounceSwitch.
  ///
  /// In en, this message translates to:
  /// **'Announce the prayer before the adhan'**
  String get adhanAnnounceSwitch;

  /// No description provided for @adhanAnnounceHint.
  ///
  /// In en, this message translates to:
  /// **'\"It is now time for the Dhuhr adhan\", then the adhan.'**
  String get adhanAnnounceHint;

  /// No description provided for @adhanDuaSwitch.
  ///
  /// In en, this message translates to:
  /// **'Dua after the adhan'**
  String get adhanDuaSwitch;

  /// No description provided for @adhanDuaHint.
  ///
  /// In en, this message translates to:
  /// **'\"O Allah, Lord of this perfect call…\" once the adhan ends.'**
  String get adhanDuaHint;

  /// No description provided for @adhanDuaShaarawy.
  ///
  /// In en, this message translates to:
  /// **'Sheikh Muhammad Metwalli Al-Shaarawy'**
  String get adhanDuaShaarawy;

  /// No description provided for @adhanDuaMishary.
  ///
  /// In en, this message translates to:
  /// **'Sheikh Mishary Rashid Alafasy'**
  String get adhanDuaMishary;

  /// No description provided for @adhanDuaToDownload.
  ///
  /// In en, this message translates to:
  /// **'Downloaded when chosen ({size})'**
  String adhanDuaToDownload(String size);

  /// No description provided for @adhanDuaOnPhone.
  ///
  /// In en, this message translates to:
  /// **'On the phone ({size})'**
  String adhanDuaOnPhone(String size);

  /// No description provided for @adhanFajrVoices.
  ///
  /// In en, this message translates to:
  /// **'Fajr adhan'**
  String get adhanFajrVoices;

  /// No description provided for @adhanFajrVoicesHint.
  ///
  /// In en, this message translates to:
  /// **'Fajr has its own adhan, with \"Prayer is better than sleep\".'**
  String get adhanFajrVoicesHint;

  /// No description provided for @adhanTest.
  ///
  /// In en, this message translates to:
  /// **'Try the alert now'**
  String get adhanTest;

  /// No description provided for @adhanTestHint.
  ///
  /// In en, this message translates to:
  /// **'Plays the chosen voice and shows the notice.'**
  String get adhanTestHint;

  /// No description provided for @adhanTestDenied.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off for this app, so the alert cannot be tried. Allow them in the system settings.'**
  String get adhanTestDenied;

  /// No description provided for @adhanTestTitle.
  ///
  /// In en, this message translates to:
  /// **'Test: time for prayer'**
  String get adhanTestTitle;

  /// No description provided for @adhanTestBody.
  ///
  /// In en, this message translates to:
  /// **'This is how the alert will look. Tap Stop to end it.'**
  String get adhanTestBody;

  /// No description provided for @adhanVoices.
  ///
  /// In en, this message translates to:
  /// **'Voices'**
  String get adhanVoices;

  /// No description provided for @adhanVoicesHint.
  ///
  /// In en, this message translates to:
  /// **'Listen before you download. A downloaded voice works without internet.'**
  String get adhanVoicesHint;

  /// No description provided for @adhanListen.
  ///
  /// In en, this message translates to:
  /// **'Listen'**
  String get adhanListen;

  /// No description provided for @adhanPreviewFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not play the preview. Check your connection, or download the voice to hear it from your phone.'**
  String get adhanPreviewFailed;

  /// No description provided for @adhanStopListening.
  ///
  /// In en, this message translates to:
  /// **'Stop listening'**
  String get adhanStopListening;

  /// No description provided for @adhanDownload.
  ///
  /// In en, this message translates to:
  /// **'Download ({size})'**
  String adhanDownload(String size);

  /// No description provided for @adhanDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading {percent}%'**
  String adhanDownloading(String percent);

  /// No description provided for @adhanCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get adhanCancel;

  /// No description provided for @adhanDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete download'**
  String get adhanDelete;

  /// No description provided for @adhanDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this sound?'**
  String get adhanDeleteTitle;

  /// No description provided for @adhanDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'It is removed from your phone.'**
  String get adhanDeleteMessage;

  /// No description provided for @adhanDeleteOwnMessage.
  ///
  /// In en, this message translates to:
  /// **'The copy kept in the app is deleted. Your own file stays.'**
  String get adhanDeleteOwnMessage;

  /// No description provided for @adhanUse.
  ///
  /// In en, this message translates to:
  /// **'Use this voice'**
  String get adhanUse;

  /// No description provided for @adhanInUse.
  ///
  /// In en, this message translates to:
  /// **'In use'**
  String get adhanInUse;

  /// No description provided for @adhanBuiltIn.
  ///
  /// In en, this message translates to:
  /// **'Built in'**
  String get adhanBuiltIn;

  /// No description provided for @adhanSizeMb.
  ///
  /// In en, this message translates to:
  /// **'{size} MB'**
  String adhanSizeMb(String size);

  /// No description provided for @adhanInfo.
  ///
  /// In en, this message translates to:
  /// **'About the recording'**
  String get adhanInfo;

  /// No description provided for @adhanCreditLine.
  ///
  /// In en, this message translates to:
  /// **'Credit: {credit}'**
  String adhanCreditLine(String credit);

  /// No description provided for @adhanLicenseLine.
  ///
  /// In en, this message translates to:
  /// **'Licence: {license}'**
  String adhanLicenseLine(String license);

  /// No description provided for @adhanSourceLine.
  ///
  /// In en, this message translates to:
  /// **'Source: {source}'**
  String adhanSourceLine(String source);

  /// No description provided for @adhanDownloadNetwork.
  ///
  /// In en, this message translates to:
  /// **'Could not download. Check your connection and try again.'**
  String get adhanDownloadNetwork;

  /// No description provided for @adhanDownloadIntegrity.
  ///
  /// In en, this message translates to:
  /// **'The file was not what was expected, so it was not saved.'**
  String get adhanDownloadIntegrity;

  /// No description provided for @adhanDownloadBusy.
  ///
  /// In en, this message translates to:
  /// **'The server is busy right now. Try again in a few minutes.'**
  String get adhanDownloadBusy;

  /// No description provided for @adhanCustomTitle.
  ///
  /// In en, this message translates to:
  /// **'From your phone'**
  String get adhanCustomTitle;

  /// No description provided for @adhanCustomHint.
  ///
  /// In en, this message translates to:
  /// **'Pick an adhan recording you already have, such as the voice of a muezzin you love. It is copied into the app and stays on this phone. Use only recordings you have the right to use.'**
  String get adhanCustomHint;

  /// No description provided for @adhanCustomChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose a file'**
  String get adhanCustomChoose;

  /// No description provided for @adhanCustomReplace.
  ///
  /// In en, this message translates to:
  /// **'Choose another file'**
  String get adhanCustomReplace;

  /// No description provided for @adhanCustomTooLarge.
  ///
  /// In en, this message translates to:
  /// **'That file is too large. Pick one under {size} MB.'**
  String adhanCustomTooLarge(String size);

  /// No description provided for @adhanUnsupported.
  ///
  /// In en, this message translates to:
  /// **'On iPhone, the system lets no app start a long sound by itself. So the prayer-time alert rings with the first 30 seconds of the adhan (the Fajr adhan at Fajr), and it comes through Focus.'**
  String get adhanUnsupported;

  /// No description provided for @adhanStopAction.
  ///
  /// In en, this message translates to:
  /// **'Stop the adhan'**
  String get adhanStopAction;

  /// No description provided for @adhanWholeHint.
  ///
  /// In en, this message translates to:
  /// **'On iPhone the notification plays only about 30 seconds. Tap it to hear the whole adhan and then the dua; with the app open, the whole adhan plays by itself.'**
  String get adhanWholeHint;

  /// No description provided for @adhanPlayingNow.
  ///
  /// In en, this message translates to:
  /// **'The adhan is playing'**
  String get adhanPlayingNow;

  /// No description provided for @adhanPlayingStopHint.
  ///
  /// In en, this message translates to:
  /// **'Tap here to stop it'**
  String get adhanPlayingStopHint;

  /// No description provided for @adhanChannelName.
  ///
  /// In en, this message translates to:
  /// **'Adhan'**
  String get adhanChannelName;

  /// No description provided for @settingsHaptics.
  ///
  /// In en, this message translates to:
  /// **'Vibration'**
  String get settingsHaptics;

  /// No description provided for @settingsHapticsHint.
  ///
  /// In en, this message translates to:
  /// **'A light tick for each count, a firmer one when a dhikr is done.'**
  String get settingsHapticsHint;

  /// No description provided for @settingsCountingSounds.
  ///
  /// In en, this message translates to:
  /// **'Counting sounds'**
  String get settingsCountingSounds;

  /// No description provided for @settingsCountingSoundsHint.
  ///
  /// In en, this message translates to:
  /// **'A soft tap for each count of the adhkar, duas and tasbih, and a chime when one is done. Follows the phone\'s silent and touch-sound settings.'**
  String get settingsCountingSoundsHint;

  /// No description provided for @settingsWidgetSeconds.
  ///
  /// In en, this message translates to:
  /// **'Seconds on the prayer widgets'**
  String get settingsWidgetSeconds;

  /// No description provided for @settingsWidgetSecondsHint.
  ///
  /// In en, this message translates to:
  /// **'The home-screen widgets count the time left to the second. This uses a little battery while they are on screen.'**
  String get settingsWidgetSecondsHint;

  /// No description provided for @adhkarOnlyAfter.
  ///
  /// In en, this message translates to:
  /// **'After {prayers} only'**
  String adhkarOnlyAfter(String prayers);

  /// No description provided for @adhkarAnd.
  ///
  /// In en, this message translates to:
  /// **'{first} and {second}'**
  String adhkarAnd(String first, String second);

  /// Put between the items of a list before its last "and", such as the prayers a dhikr is said after.
  ///
  /// In en, this message translates to:
  /// **', '**
  String get listSeparator;

  /// No description provided for @adhkarStep.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total}'**
  String adhkarStep(String step, String total);

  /// No description provided for @adhkarStepPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get adhkarStepPrevious;

  /// No description provided for @adhkarStepNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get adhkarStepNext;

  /// No description provided for @adhkarShowList.
  ///
  /// In en, this message translates to:
  /// **'Show as a list'**
  String get adhkarShowList;

  /// No description provided for @settingsOfflineHint.
  ///
  /// In en, this message translates to:
  /// **'Download Mushaf pages to read without internet'**
  String get settingsOfflineHint;

  /// No description provided for @settingsRemindersHint.
  ///
  /// In en, this message translates to:
  /// **'The adhkar, and Surat Al-Kahf on Friday'**
  String get settingsRemindersHint;

  /// No description provided for @settingsGroupQuran.
  ///
  /// In en, this message translates to:
  /// **'Mushaf and display'**
  String get settingsGroupQuran;

  /// No description provided for @settingsGroupPrayer.
  ///
  /// In en, this message translates to:
  /// **'Prayer'**
  String get settingsGroupPrayer;

  /// No description provided for @settingsGroupGeneral.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get settingsGroupGeneral;

  /// No description provided for @settingsPrayerTimes.
  ///
  /// In en, this message translates to:
  /// **'Times and alerts'**
  String get settingsPrayerTimes;

  /// No description provided for @settingsPrayerTimesHint.
  ///
  /// In en, this message translates to:
  /// **'Location, calculation method and each prayer\'s alert'**
  String get settingsPrayerTimesHint;

  /// No description provided for @settingsViewHint.
  ///
  /// In en, this message translates to:
  /// **'Colours, language, text size and how the Mushaf is shown'**
  String get settingsViewHint;

  /// No description provided for @settingsFeel.
  ///
  /// In en, this message translates to:
  /// **'Motion and touch'**
  String get settingsFeel;

  /// No description provided for @settingsPrivacyHint.
  ///
  /// In en, this message translates to:
  /// **'Crash reports and the privacy policy, licences'**
  String get settingsPrivacyHint;

  /// No description provided for @settingsHapticsUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This device cannot vibrate.'**
  String get settingsHapticsUnsupported;

  /// No description provided for @adhkarResume.
  ///
  /// In en, this message translates to:
  /// **'Pick up where you left off'**
  String get adhkarResume;

  /// No description provided for @adhkarNext.
  ///
  /// In en, this message translates to:
  /// **'Next: {title}'**
  String adhkarNext(String title);

  /// No description provided for @adhkarStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get adhkarStart;

  /// No description provided for @adhkarContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get adhkarContinue;

  /// No description provided for @adhkarDoneToday.
  ///
  /// In en, this message translates to:
  /// **'Done today'**
  String get adhkarDoneToday;

  /// No description provided for @adhkarProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total}'**
  String adhkarProgress(String done, String total);

  /// No description provided for @adhkarCounterLabel.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total}. Tap to count.'**
  String adhkarCounterLabel(String done, String total);

  /// No description provided for @adhkarUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo one'**
  String get adhkarUndo;

  /// No description provided for @adhkarResetEntry.
  ///
  /// In en, this message translates to:
  /// **'Restart this dhikr'**
  String get adhkarResetEntry;

  /// No description provided for @adhkarEvidence.
  ///
  /// In en, this message translates to:
  /// **'Evidence'**
  String get adhkarEvidence;

  /// No description provided for @adhkarSourceLabel.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get adhkarSourceLabel;

  /// No description provided for @adhkarQuranLabel.
  ///
  /// In en, this message translates to:
  /// **'From the Quran'**
  String get adhkarQuranLabel;

  /// No description provided for @adhkarVirtueLabel.
  ///
  /// In en, this message translates to:
  /// **'Virtue'**
  String get adhkarVirtueLabel;

  /// Choice above a dua said for another person (the deceased, the sick): say it for a man.
  ///
  /// In en, this message translates to:
  /// **'Masculine'**
  String get adhkarForMan;

  /// Choice above a dua said for another person: say it for a woman, with feminine pronouns.
  ///
  /// In en, this message translates to:
  /// **'Feminine'**
  String get adhkarForWoman;

  /// No description provided for @adhkarHadithLabel.
  ///
  /// In en, this message translates to:
  /// **'The hadith'**
  String get adhkarHadithLabel;

  /// No description provided for @adhkarVocabularyLabel.
  ///
  /// In en, this message translates to:
  /// **'Word meanings'**
  String get adhkarVocabularyLabel;

  /// No description provided for @adhkarCompleteTitle.
  ///
  /// In en, this message translates to:
  /// **'May Allah accept from you'**
  String get adhkarCompleteTitle;

  /// No description provided for @adhkarCompleteBody.
  ///
  /// In en, this message translates to:
  /// **'You finished {title} for today.'**
  String adhkarCompleteBody(String title);

  /// No description provided for @adhkarRestart.
  ///
  /// In en, this message translates to:
  /// **'Start over'**
  String get adhkarRestart;

  /// No description provided for @adhkarFinish.
  ///
  /// In en, this message translates to:
  /// **'Mark all as read'**
  String get adhkarFinish;

  /// No description provided for @adhkarAllDoneToday.
  ///
  /// In en, this message translates to:
  /// **'Today\'s adhkar are done'**
  String get adhkarAllDoneToday;

  /// No description provided for @adhkarAllDoneHint.
  ///
  /// In en, this message translates to:
  /// **'Nothing left to suggest now. Open the adhkar to read any list again.'**
  String get adhkarAllDoneHint;

  /// No description provided for @adhkarLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load the adhkar. Try again.'**
  String get adhkarLoadError;

  /// No description provided for @adhkarReminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get adhkarReminders;

  /// No description provided for @adhkarRemindersNone.
  ///
  /// In en, this message translates to:
  /// **'No reminder is on'**
  String get adhkarRemindersNone;

  /// No description provided for @adhkarRemindersSome.
  ///
  /// In en, this message translates to:
  /// **'{count} on'**
  String adhkarRemindersSome(String count);

  /// No description provided for @adhkarReminderTime.
  ///
  /// In en, this message translates to:
  /// **'Reminder time'**
  String get adhkarReminderTime;

  /// No description provided for @adhkarReminderBody.
  ///
  /// In en, this message translates to:
  /// **'Time for your adhkar. Tap to read.'**
  String get adhkarReminderBody;

  /// No description provided for @adhkarReminderChannel.
  ///
  /// In en, this message translates to:
  /// **'Adhkar reminders'**
  String get adhkarReminderChannel;

  /// No description provided for @adhkarPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off for this app. Allow them in the system settings to get reminders.'**
  String get adhkarPermissionDenied;

  /// No description provided for @creditsAdhkar.
  ///
  /// In en, this message translates to:
  /// **'Adhkar and duas: morning and evening adhkar from the Seen Arabic database (MIT licence), https://github.com/Seen-Arabic/Morning-And-Evening-Adhkar-DB. The others are cut from the hadiths\' own text in the hadith-api editions (The Unlicense), https://github.com/fawazahmed0/hadith-api, with their references and Al-Albani\'s grading. The order of Hisn al-Muslim\'s chapters (Sa\'id al-Qahtani) comes from the rn0x/Adhkar-json index; its text is not copied. All bundled and checked by checksum.'**
  String get creditsAdhkar;

  /// No description provided for @startup.
  ///
  /// In en, this message translates to:
  /// **'On launch'**
  String get startup;

  /// No description provided for @startupLastTab.
  ///
  /// In en, this message translates to:
  /// **'Last tab'**
  String get startupLastTab;

  /// No description provided for @startupMushaf.
  ///
  /// In en, this message translates to:
  /// **'Mushaf'**
  String get startupMushaf;

  /// No description provided for @quranIndex.
  ///
  /// In en, this message translates to:
  /// **'Index'**
  String get quranIndex;

  /// No description provided for @indexSurahs.
  ///
  /// In en, this message translates to:
  /// **'Surahs'**
  String get indexSurahs;

  /// No description provided for @indexJuz.
  ///
  /// In en, this message translates to:
  /// **'Juz'**
  String get indexJuz;

  /// No description provided for @indexHizb.
  ///
  /// In en, this message translates to:
  /// **'Hizb'**
  String get indexHizb;

  /// No description provided for @indexSajda.
  ///
  /// In en, this message translates to:
  /// **'Sajdas'**
  String get indexSajda;

  /// No description provided for @pinchLandscapeHint.
  ///
  /// In en, this message translates to:
  /// **'For bigger text, turn your phone sideways'**
  String get pinchLandscapeHint;

  /// No description provided for @pinchLandscapeAction.
  ///
  /// In en, this message translates to:
  /// **'Rotate'**
  String get pinchLandscapeAction;

  /// No description provided for @pinchTextHint.
  ///
  /// In en, this message translates to:
  /// **'For bigger text, show the page as text'**
  String get pinchTextHint;

  /// No description provided for @pinchTextAction.
  ///
  /// In en, this message translates to:
  /// **'Show text'**
  String get pinchTextAction;

  /// No description provided for @indexSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by name or number'**
  String get indexSearchHint;

  /// No description provided for @revelationMeccan.
  ///
  /// In en, this message translates to:
  /// **'Meccan'**
  String get revelationMeccan;

  /// No description provided for @revelationMedinan.
  ///
  /// In en, this message translates to:
  /// **'Medinan'**
  String get revelationMedinan;

  /// Tag on the index row of the surah, juz or hizb the reader is in now.
  ///
  /// In en, this message translates to:
  /// **'You are here'**
  String get indexYouAreHere;

  /// No description provided for @revelationOrderTag.
  ///
  /// In en, this message translates to:
  /// **'Revelation order {order}'**
  String revelationOrderTag(String order);

  /// No description provided for @surahInfo.
  ///
  /// In en, this message translates to:
  /// **'About surah {surah}'**
  String surahInfo(String surah);

  /// No description provided for @indexFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get indexFilterAll;

  /// No description provided for @indexFilterCount.
  ///
  /// In en, this message translates to:
  /// **'{label} {count}'**
  String indexFilterCount(String label, String count);

  /// No description provided for @indexSortRevelation.
  ///
  /// In en, this message translates to:
  /// **'By revelation'**
  String get indexSortRevelation;

  /// No description provided for @surahInfoMushafOrder.
  ///
  /// In en, this message translates to:
  /// **'Place in the Mushaf'**
  String get surahInfoMushafOrder;

  /// No description provided for @surahInfoRevelationOrder.
  ///
  /// In en, this message translates to:
  /// **'Place in the revelation'**
  String get surahInfoRevelationOrder;

  /// No description provided for @surahInfoPlace.
  ///
  /// In en, this message translates to:
  /// **'Revealed in'**
  String get surahInfoPlace;

  /// No description provided for @surahInfoAyahs.
  ///
  /// In en, this message translates to:
  /// **'Ayahs'**
  String get surahInfoAyahs;

  /// No description provided for @surahInfoPages.
  ///
  /// In en, this message translates to:
  /// **'Pages'**
  String get surahInfoPages;

  /// No description provided for @surahInfoJuz.
  ///
  /// In en, this message translates to:
  /// **'Juz'**
  String get surahInfoJuz;

  /// No description provided for @surahInfoRange.
  ///
  /// In en, this message translates to:
  /// **'{from} – {to}'**
  String surahInfoRange(String from, String to);

  /// No description provided for @surahInfoAfter.
  ///
  /// In en, this message translates to:
  /// **'Revealed after'**
  String get surahInfoAfter;

  /// No description provided for @surahInfoBefore.
  ///
  /// In en, this message translates to:
  /// **'Followed by'**
  String get surahInfoBefore;

  /// No description provided for @surahInfoFirst.
  ///
  /// In en, this message translates to:
  /// **'The first of the Quran revealed'**
  String get surahInfoFirst;

  /// No description provided for @surahInfoLast.
  ///
  /// In en, this message translates to:
  /// **'The last surah revealed whole'**
  String get surahInfoLast;

  /// No description provided for @surahInfoOpen.
  ///
  /// In en, this message translates to:
  /// **'Read the surah'**
  String get surahInfoOpen;

  /// No description provided for @surahInfoInMushaf.
  ///
  /// In en, this message translates to:
  /// **'In the Mushaf'**
  String get surahInfoInMushaf;

  /// No description provided for @surahInfoRevelationGroup.
  ///
  /// In en, this message translates to:
  /// **'Its revelation'**
  String get surahInfoRevelationGroup;

  /// No description provided for @surahInfoOrderNote.
  ///
  /// In en, this message translates to:
  /// **'The order of revelation as Tanzil\'s quran-data file gives it; scholars differ on it, so read it as approximate.'**
  String get surahInfoOrderNote;

  /// No description provided for @ayahCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 ayah} other{{formatted} ayahs}}'**
  String ayahCount(int count, String formatted);

  /// No description provided for @pageNumber.
  ///
  /// In en, this message translates to:
  /// **'Page {page}'**
  String pageNumber(String page);

  /// No description provided for @juzTitle.
  ///
  /// In en, this message translates to:
  /// **'Juz {number}'**
  String juzTitle(String number);

  /// No description provided for @sajdaTitle.
  ///
  /// In en, this message translates to:
  /// **'Sajda in {surah}'**
  String sajdaTitle(String surah);

  /// No description provided for @sajdaAt.
  ///
  /// In en, this message translates to:
  /// **'Ayah {ayah} · Juz {juz}'**
  String sajdaAt(String ayah, String juz);

  /// No description provided for @juzStartsAt.
  ///
  /// In en, this message translates to:
  /// **'Starts at {surah}, ayah {ayah}'**
  String juzStartsAt(String surah, String ayah);

  /// No description provided for @indexLoadError.
  ///
  /// In en, this message translates to:
  /// **'The index could not be loaded.'**
  String get indexLoadError;

  /// No description provided for @searchQuran.
  ///
  /// In en, this message translates to:
  /// **'Search the Quran'**
  String get searchQuran;

  /// No description provided for @searchQuranHint.
  ///
  /// In en, this message translates to:
  /// **'Surah, ayah, or words'**
  String get searchQuranHint;

  /// No description provided for @searchGoTo.
  ///
  /// In en, this message translates to:
  /// **'Go to'**
  String get searchGoTo;

  /// No description provided for @searchTextResults.
  ///
  /// In en, this message translates to:
  /// **'Results in the text'**
  String get searchTextResults;

  /// No description provided for @searchTextCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 result} other{{formatted} results}}'**
  String searchTextCount(int count, String formatted);

  /// No description provided for @searchShowingFirst.
  ///
  /// In en, this message translates to:
  /// **'Showing the first {shown} of {total}'**
  String searchShowingFirst(String shown, String total);

  /// No description provided for @searchPromptTitle.
  ///
  /// In en, this message translates to:
  /// **'Find a surah, an ayah, or words'**
  String get searchPromptTitle;

  /// No description provided for @searchPromptBody.
  ///
  /// In en, this message translates to:
  /// **'Try “2:255”, “Al-Baqara 255”, or words without tashkeel such as “الحمد لله”.'**
  String get searchPromptBody;

  /// No description provided for @searchNoResultsTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing matched'**
  String get searchNoResultsTitle;

  /// No description provided for @searchNoResultsBody.
  ///
  /// In en, this message translates to:
  /// **'Check the spelling, or try fewer words.'**
  String get searchNoResultsBody;

  /// No description provided for @searchLoadError.
  ///
  /// In en, this message translates to:
  /// **'The Quran text could not be loaded.'**
  String get searchLoadError;

  /// No description provided for @ayahNumber.
  ///
  /// In en, this message translates to:
  /// **'Ayah {number}'**
  String ayahNumber(String number);

  /// No description provided for @surahTitle.
  ///
  /// In en, this message translates to:
  /// **'Surah {name}'**
  String surahTitle(String name);

  /// No description provided for @readerMenu.
  ///
  /// In en, this message translates to:
  /// **'Index'**
  String get readerMenu;

  /// No description provided for @displayOptions.
  ///
  /// In en, this message translates to:
  /// **'Display'**
  String get displayOptions;

  /// No description provided for @textSize.
  ///
  /// In en, this message translates to:
  /// **'Text size'**
  String get textSize;

  /// No description provided for @textSizeMushaf.
  ///
  /// In en, this message translates to:
  /// **'Mushaf text size'**
  String get textSizeMushaf;

  /// No description provided for @textSizeAdhkar.
  ///
  /// In en, this message translates to:
  /// **'Adhkar, tafsir and prayer guide text size'**
  String get textSizeAdhkar;

  /// No description provided for @textSizeHint.
  ///
  /// In en, this message translates to:
  /// **'You can also change it with two fingers on the text.'**
  String get textSizeHint;

  /// No description provided for @textSizePercent.
  ///
  /// In en, this message translates to:
  /// **'{percent}%'**
  String textSizePercent(String percent);

  /// No description provided for @readerLoadError.
  ///
  /// In en, this message translates to:
  /// **'The Mushaf could not be loaded.'**
  String get readerLoadError;

  /// No description provided for @creditsQuranFont.
  ///
  /// In en, this message translates to:
  /// **'Quran font: Amiri Quran by Khaled Hosny and Sebastian Kosch, SIL Open Font License 1.1, https://github.com/aliftype/amiri.'**
  String get creditsQuranFont;

  /// No description provided for @creditsMushafScript.
  ///
  /// In en, this message translates to:
  /// **'Mushaf text, script and Al-Tafsir Al-Muyassar: King Fahd Glorious Quran Printing Complex, Madinah (Uthmanic Hafs script, version 2.0, and the Tafseer Mouaser data, version 3), https://qurancomplex.gov.sa. Bundled unchanged and checked by checksum. The Complex offers them for digital use with credit; all rights remain with it.'**
  String get creditsMushafScript;

  /// No description provided for @hizbTitle.
  ///
  /// In en, this message translates to:
  /// **'Hizb {number}'**
  String hizbTitle(String number);

  /// Label of a Mushaf page from the first quarter mark of a hizb, worded as the Mushaf's margin marks it.
  ///
  /// In en, this message translates to:
  /// **'¼ Hizb {number}'**
  String hizbQuarter(String number);

  /// Label of a Mushaf page from the half mark of a hizb, worded as the Mushaf's margin marks it.
  ///
  /// In en, this message translates to:
  /// **'½ Hizb {number}'**
  String hizbHalf(String number);

  /// Label of a Mushaf page from the three-quarter mark of a hizb, worded as the Mushaf's margin marks it.
  ///
  /// In en, this message translates to:
  /// **'¾ Hizb {number}'**
  String hizbThreeQuarters(String number);

  /// Shorter label of a Mushaf page from the first quarter mark of a hizb, written above the page when its row is too short for the whole one.
  ///
  /// In en, this message translates to:
  /// **'¼ Hizb {number}'**
  String hizbQuarterShort(String number);

  /// Shorter label of a Mushaf page from the half mark of a hizb, written above the page when its row is too short for the whole one.
  ///
  /// In en, this message translates to:
  /// **'½ Hizb {number}'**
  String hizbHalfShort(String number);

  /// Shorter label of a Mushaf page from the three-quarter mark of a hizb, written above the page when its row is too short for the whole one.
  ///
  /// In en, this message translates to:
  /// **'¾ Hizb {number}'**
  String hizbThreeQuartersShort(String number);

  /// The line under the page number in the page scrubber: the page's surah, juz and hizb, each already worded.
  ///
  /// In en, this message translates to:
  /// **'{surah} · {juz} · {hizb}'**
  String scrubberPlaceHizb(String surah, String juz, String hizb);

  /// No description provided for @copyAyah.
  ///
  /// In en, this message translates to:
  /// **'Copy ayah'**
  String get copyAyah;

  /// Under a basmala held on a Mushaf page: the surah it opens.
  ///
  /// In en, this message translates to:
  /// **'Basmala of Surah {name}'**
  String basmalaOfSurah(String name);

  /// No description provided for @tafsirAction.
  ///
  /// In en, this message translates to:
  /// **'Tafsir'**
  String get tafsirAction;

  /// No description provided for @tafsirTitle.
  ///
  /// In en, this message translates to:
  /// **'Al-Tafsir Al-Muyassar'**
  String get tafsirTitle;

  /// No description provided for @asbabAction.
  ///
  /// In en, this message translates to:
  /// **'Occasion of revelation'**
  String get asbabAction;

  /// No description provided for @asbabTitle.
  ///
  /// In en, this message translates to:
  /// **'Occasions of revelation'**
  String get asbabTitle;

  /// No description provided for @asbabNone.
  ///
  /// In en, this message translates to:
  /// **'No occasion of revelation is recorded here for this ayah.'**
  String get asbabNone;

  /// No description provided for @tafsirNone.
  ///
  /// In en, this message translates to:
  /// **'No tafsir is recorded here for this ayah.'**
  String get tafsirNone;

  /// No description provided for @asbabAyah.
  ///
  /// In en, this message translates to:
  /// **'Ayah {ayah}'**
  String asbabAyah(String ayah);

  /// No description provided for @asbabAyahRange.
  ///
  /// In en, this message translates to:
  /// **'Ayahs {from}–{to}'**
  String asbabAyahRange(String from, String to);

  /// No description provided for @asbabAyahList.
  ///
  /// In en, this message translates to:
  /// **'Ayahs {ayahs}'**
  String asbabAyahList(String ayahs);

  /// No description provided for @asbabSource.
  ///
  /// In en, this message translates to:
  /// **'From Imam Al-Wahidi\'s «أسباب نزول القرآن», by way of Quranpedia (quranpedia.net), version {version}.'**
  String asbabSource(String version);

  /// No description provided for @surahAsbab.
  ///
  /// In en, this message translates to:
  /// **'Occasions of revelation'**
  String get surahAsbab;

  /// No description provided for @surahAsbabCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{For 1 of its ayahs} other{For {formatted} of its ayahs}}'**
  String surahAsbabCount(int count, String formatted);

  /// No description provided for @creditsAsbab.
  ///
  /// In en, this message translates to:
  /// **'Occasions of revelation: Imam Abu al-Hasan Al-Wahidi\'s «أسباب نزول القرآن» (d. 468 AH), from Quranpedia\'s data (quranpedia.net, version 2026-08-10), under its data licence: free to use inside apps. The text is as given, only its formatting removed, and is checked by its checksum.'**
  String get creditsAsbab;

  /// No description provided for @tafsirOfHafsAyah.
  ///
  /// In en, this message translates to:
  /// **'Tafsir of ayah {number} as Hafs numbers it'**
  String tafsirOfHafsAyah(String number);

  /// No description provided for @tafsirCredit.
  ///
  /// In en, this message translates to:
  /// **'Al-Tafsir Al-Muyassar, by a group of scholars of tafsir, from the King Fahd Glorious Quran Printing Complex\'s data (version 3), unchanged. It is in Arabic.'**
  String get tafsirCredit;

  /// No description provided for @tafsirNameMuyassar.
  ///
  /// In en, this message translates to:
  /// **'Muyassar'**
  String get tafsirNameMuyassar;

  /// No description provided for @tafsirNameTabari.
  ///
  /// In en, this message translates to:
  /// **'Tabari'**
  String get tafsirNameTabari;

  /// No description provided for @tafsirNameIbnKathir.
  ///
  /// In en, this message translates to:
  /// **'Ibn Kathir'**
  String get tafsirNameIbnKathir;

  /// No description provided for @tafsirNameBaghawi.
  ///
  /// In en, this message translates to:
  /// **'Baghawi'**
  String get tafsirNameBaghawi;

  /// No description provided for @tafsirNameQurtubi.
  ///
  /// In en, this message translates to:
  /// **'Qurtubi'**
  String get tafsirNameQurtubi;

  /// No description provided for @tafsirNameJalalayn.
  ///
  /// In en, this message translates to:
  /// **'Jalalayn'**
  String get tafsirNameJalalayn;

  /// No description provided for @tafsirSharedAyahs.
  ///
  /// In en, this message translates to:
  /// **'Explains ayahs {from}–{to} together'**
  String tafsirSharedAyahs(String from, String to);

  /// No description provided for @tafsirDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading this surah’s tafsir once; after that it opens offline.'**
  String get tafsirDownloading;

  /// No description provided for @tafsirOffline.
  ///
  /// In en, this message translates to:
  /// **'No internet connection. A surah’s tafsir is downloaded once, then opens offline.'**
  String get tafsirOffline;

  /// No description provided for @tafsirDownloadFailed.
  ///
  /// In en, this message translates to:
  /// **'The tafsir could not be downloaded. Try again in a while.'**
  String get tafsirDownloadFailed;

  /// No description provided for @tafsirBookCredit.
  ///
  /// In en, this message translates to:
  /// **'«{title}», by {author}. {edition}. From Quranpedia’s data (quranpedia.net), version {version}. The text is unchanged, without the editor’s introductions and footnotes. It is in Arabic.'**
  String tafsirBookCredit(
    String title,
    String author,
    String edition,
    String version,
  );

  /// No description provided for @tafsirOpenSource.
  ///
  /// In en, this message translates to:
  /// **'Quranpedia website'**
  String get tafsirOpenSource;

  /// No description provided for @creditsTafsirBooks.
  ///
  /// In en, this message translates to:
  /// **'Classical tafsirs from Quranpedia’s data (quranpedia.net), under its data licence, which allows use inside apps. The editors’ introductions and footnotes are left out; each surah is downloaded when it is read and checked by its checksum.\n{books}'**
  String creditsTafsirBooks(String books);

  /// No description provided for @tafsirCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy the tafsir'**
  String get tafsirCopy;

  /// No description provided for @tafsirCopied.
  ///
  /// In en, this message translates to:
  /// **'Tafsir copied'**
  String get tafsirCopied;

  /// No description provided for @tafsirLoadError.
  ///
  /// In en, this message translates to:
  /// **'The tafsir could not be loaded.'**
  String get tafsirLoadError;

  /// No description provided for @ayahCopied.
  ///
  /// In en, this message translates to:
  /// **'Ayah copied'**
  String get ayahCopied;

  /// No description provided for @shareAyah.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get shareAyah;

  /// No description provided for @shareAyahsTitle.
  ///
  /// In en, this message translates to:
  /// **'Share ayahs'**
  String get shareAyahsTitle;

  /// No description provided for @shareAsText.
  ///
  /// In en, this message translates to:
  /// **'Share as text'**
  String get shareAsText;

  /// No description provided for @shareAsImage.
  ///
  /// In en, this message translates to:
  /// **'Share as image'**
  String get shareAsImage;

  /// No description provided for @printAyahs.
  ///
  /// In en, this message translates to:
  /// **'Print verses'**
  String get printAyahs;

  /// No description provided for @printFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not print. Please try again.'**
  String get printFailed;

  /// No description provided for @widgetPreviewIosHint.
  ///
  /// In en, this message translates to:
  /// **'Previews show the default designs. On iPhone, widgets follow your choices and Home Screen appearance.'**
  String get widgetPreviewIosHint;

  /// No description provided for @rangeStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get rangeStart;

  /// No description provided for @rangeEnd.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get rangeEnd;

  /// No description provided for @rangeStartMore.
  ///
  /// In en, this message translates to:
  /// **'One ayah before'**
  String get rangeStartMore;

  /// No description provided for @rangeStartLess.
  ///
  /// In en, this message translates to:
  /// **'Without the first ayah'**
  String get rangeStartLess;

  /// No description provided for @rangeEndMore.
  ///
  /// In en, this message translates to:
  /// **'One ayah after'**
  String get rangeEndMore;

  /// No description provided for @rangeEndLess.
  ///
  /// In en, this message translates to:
  /// **'Without the last ayah'**
  String get rangeEndLess;

  /// No description provided for @rangeOpen.
  ///
  /// In en, this message translates to:
  /// **'choose from the text'**
  String get rangeOpen;

  /// No description provided for @rangePickTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose ayahs'**
  String get rangePickTitle;

  /// No description provided for @rangeGoTo.
  ///
  /// In en, this message translates to:
  /// **'Go to ayah'**
  String get rangeGoTo;

  /// No description provided for @rangePickHint.
  ///
  /// In en, this message translates to:
  /// **'Press ayahs in a row'**
  String get rangePickHint;

  /// No description provided for @rangeApartTitle.
  ///
  /// In en, this message translates to:
  /// **'The ayahs must follow one another'**
  String get rangeApartTitle;

  /// No description provided for @rangeApartBody.
  ///
  /// In en, this message translates to:
  /// **'Your choice will be given up for ayah {ayah} of {surah} alone. You can then go on choosing from it.'**
  String rangeApartBody(String surah, String ayah);

  /// No description provided for @rangeApartOnly.
  ///
  /// In en, this message translates to:
  /// **'Choose ayah {ayah} only'**
  String rangeApartOnly(String ayah);

  /// No description provided for @rangeApartKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep my choice'**
  String get rangeApartKeep;

  /// No description provided for @rangeDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get rangeDone;

  /// No description provided for @shareTextShort.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get shareTextShort;

  /// No description provided for @printShort.
  ///
  /// In en, this message translates to:
  /// **'Print'**
  String get printShort;

  /// No description provided for @copyText.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copyText;

  /// No description provided for @ayahsCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get ayahsCopied;

  /// No description provided for @shareFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not share'**
  String get shareFailed;

  /// No description provided for @shareGetApp.
  ///
  /// In en, this message translates to:
  /// **'Get {app}:'**
  String shareGetApp(String app);

  /// No description provided for @shareAppMessage.
  ///
  /// In en, this message translates to:
  /// **'I recommend {app}: the Mushaf, adhkar and prayer times in one place.'**
  String shareAppMessage(String app);

  /// No description provided for @shareApp.
  ///
  /// In en, this message translates to:
  /// **'Share the app'**
  String get shareApp;

  /// No description provided for @shareAppHint.
  ///
  /// In en, this message translates to:
  /// **'Send the app\'s link to someone you love'**
  String get shareAppHint;

  /// No description provided for @rateApp.
  ///
  /// In en, this message translates to:
  /// **'Rate the app'**
  String get rateApp;

  /// No description provided for @rateAppHint.
  ///
  /// In en, this message translates to:
  /// **'Tell others what you think, on the app\'s page in the store'**
  String get rateAppHint;

  /// No description provided for @ratePageFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open the store page'**
  String get ratePageFailed;

  /// No description provided for @ratePromptTitle.
  ///
  /// In en, this message translates to:
  /// **'Enjoying {app}?'**
  String ratePromptTitle(String app);

  /// No description provided for @ratePromptBody.
  ///
  /// In en, this message translates to:
  /// **'A rating in the store helps others find the app.'**
  String get ratePromptBody;

  /// No description provided for @ratePromptRate.
  ///
  /// In en, this message translates to:
  /// **'Rate'**
  String get ratePromptRate;

  /// No description provided for @ratePromptLater.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get ratePromptLater;

  /// No description provided for @ratePromptNever.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get ratePromptNever;

  /// No description provided for @tasbihTitle.
  ///
  /// In en, this message translates to:
  /// **'Tasbih'**
  String get tasbihTitle;

  /// No description provided for @tasbihTileSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Count your dhikr with targets, laps and the day\'s total'**
  String get tasbihTileSubtitle;

  /// No description provided for @tasbihKeywords.
  ///
  /// In en, this message translates to:
  /// **'tasbih, tasbeeh, tasbeh, counter, count, dhikr, zikr, rosary, subha, misbaha, istighfar'**
  String get tasbihKeywords;

  /// No description provided for @tasbihFreeName.
  ///
  /// In en, this message translates to:
  /// **'Free count'**
  String get tasbihFreeName;

  /// No description provided for @tasbihChooseDhikr.
  ///
  /// In en, this message translates to:
  /// **'Choose a dhikr'**
  String get tasbihChooseDhikr;

  /// No description provided for @tasbihChooseHint.
  ///
  /// In en, this message translates to:
  /// **'Touch to choose a dhikr, or to write your own'**
  String get tasbihChooseHint;

  /// No description provided for @tasbihCountLabel.
  ///
  /// In en, this message translates to:
  /// **'Count {count}. Touch to add one.'**
  String tasbihCountLabel(String count);

  /// No description provided for @tasbihOutOf.
  ///
  /// In en, this message translates to:
  /// **'of {target}'**
  String tasbihOutOf(String target);

  /// No description provided for @tasbihLapsDone.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No full lap yet} =1{1 full lap} other{{number} full laps}}'**
  String tasbihLapsDone(int count, String number);

  /// No description provided for @tasbihTodayLabel.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get tasbihTodayLabel;

  /// No description provided for @tasbihToday.
  ///
  /// In en, this message translates to:
  /// **'Today: {count}'**
  String tasbihToday(String count);

  /// No description provided for @tasbihTargetFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get tasbihTargetFree;

  /// No description provided for @tasbihTargetLabel.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get tasbihTargetLabel;

  /// No description provided for @tasbihUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo the last count'**
  String get tasbihUndo;

  /// No description provided for @tasbihReset.
  ///
  /// In en, this message translates to:
  /// **'Start again'**
  String get tasbihReset;

  /// No description provided for @tasbihResetTitle.
  ///
  /// In en, this message translates to:
  /// **'Start this count again?'**
  String get tasbihResetTitle;

  /// No description provided for @tasbihResetMessage.
  ///
  /// In en, this message translates to:
  /// **'This dhikr\'s count goes back to zero. The day\'s total is kept.'**
  String get tasbihResetMessage;

  /// No description provided for @tasbihResetKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep the count'**
  String get tasbihResetKeep;

  /// No description provided for @tasbihShare.
  ///
  /// In en, this message translates to:
  /// **'Share the count'**
  String get tasbihShare;

  /// No description provided for @tasbihShareMessage.
  ///
  /// In en, this message translates to:
  /// **'{dhikr}\nCounted {count} times.'**
  String tasbihShareMessage(String dhikr, String count);

  /// No description provided for @tasbihStats.
  ///
  /// In en, this message translates to:
  /// **'Statistics and options'**
  String get tasbihStats;

  /// No description provided for @tasbihStreak.
  ///
  /// In en, this message translates to:
  /// **'Days in a row'**
  String get tasbihStreak;

  /// No description provided for @tasbihStreakDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{None yet} =1{1 day} other{{number} days}}'**
  String tasbihStreakDays(int count, String number);

  /// No description provided for @tasbihGoal.
  ///
  /// In en, this message translates to:
  /// **'Daily goal'**
  String get tasbihGoal;

  /// No description provided for @tasbihGoalOff.
  ///
  /// In en, this message translates to:
  /// **'No goal'**
  String get tasbihGoalOff;

  /// No description provided for @tasbihGoalValue.
  ///
  /// In en, this message translates to:
  /// **'{count} a day'**
  String tasbihGoalValue(String count);

  /// No description provided for @tasbihGoalMore.
  ///
  /// In en, this message translates to:
  /// **'Raise the goal'**
  String get tasbihGoalMore;

  /// No description provided for @tasbihGoalLess.
  ///
  /// In en, this message translates to:
  /// **'Lower the goal'**
  String get tasbihGoalLess;

  /// No description provided for @tasbihGoalReached.
  ///
  /// In en, this message translates to:
  /// **'You reached today\'s goal'**
  String get tasbihGoalReached;

  /// No description provided for @tasbihLastWeek.
  ///
  /// In en, this message translates to:
  /// **'The last seven days'**
  String get tasbihLastWeek;

  /// No description provided for @tasbihEachDhikr.
  ///
  /// In en, this message translates to:
  /// **'Each dhikr\'s count'**
  String get tasbihEachDhikr;

  /// No description provided for @tasbihKeepAwake.
  ///
  /// In en, this message translates to:
  /// **'Keep the screen on'**
  String get tasbihKeepAwake;

  /// No description provided for @tasbihKeepAwakeHint.
  ///
  /// In en, this message translates to:
  /// **'While the tasbih is open'**
  String get tasbihKeepAwakeHint;

  /// No description provided for @tasbihSound.
  ///
  /// In en, this message translates to:
  /// **'Click for each count'**
  String get tasbihSound;

  /// No description provided for @tasbihSoundHint.
  ///
  /// In en, this message translates to:
  /// **'A soft tap, and a chime when a lap or the goal is done. Follows the phone\'s silent and touch-sound settings'**
  String get tasbihSoundHint;

  /// No description provided for @tasbihSoundFromSettings.
  ///
  /// In en, this message translates to:
  /// **'On for all counting, from the app\'s settings'**
  String get tasbihSoundFromSettings;

  /// No description provided for @tasbihOnThisPhone.
  ///
  /// In en, this message translates to:
  /// **'Counts are kept on this phone only.'**
  String get tasbihOnThisPhone;

  /// No description provided for @tasbihFromAdhkar.
  ///
  /// In en, this message translates to:
  /// **'From the adhkar'**
  String get tasbihFromAdhkar;

  /// No description provided for @tasbihOwnHint.
  ///
  /// In en, this message translates to:
  /// **'Write a dhikr'**
  String get tasbihOwnHint;

  /// No description provided for @tasbihUseOwn.
  ///
  /// In en, this message translates to:
  /// **'Use it'**
  String get tasbihUseOwn;

  /// No description provided for @tasbihSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search the adhkar'**
  String get tasbihSearchHint;

  /// No description provided for @tasbihNothingFound.
  ///
  /// In en, this message translates to:
  /// **'Nothing found'**
  String get tasbihNothingFound;

  /// No description provided for @shareLimit.
  ///
  /// In en, this message translates to:
  /// **'Up to {count} ayahs at a time'**
  String shareLimit(String count);

  /// No description provided for @shareSurah.
  ///
  /// In en, this message translates to:
  /// **'Surah'**
  String get shareSurah;

  /// No description provided for @sharePicture.
  ///
  /// In en, this message translates to:
  /// **'Picture {index} of {count}'**
  String sharePicture(String index, String count);

  /// No description provided for @sharePicturesField.
  ///
  /// In en, this message translates to:
  /// **'Pictures'**
  String get sharePicturesField;

  /// No description provided for @sharePicturesFewer.
  ///
  /// In en, this message translates to:
  /// **'One picture fewer'**
  String get sharePicturesFewer;

  /// No description provided for @sharePicturesMore.
  ///
  /// In en, this message translates to:
  /// **'One picture more'**
  String get sharePicturesMore;

  /// No description provided for @sharePicturesAuto.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get sharePicturesAuto;

  /// No description provided for @surahAyah.
  ///
  /// In en, this message translates to:
  /// **'{surah} {ayah}'**
  String surahAyah(String surah, String ayah);

  /// No description provided for @readerListenFollow.
  ///
  /// In en, this message translates to:
  /// **'Follow along'**
  String get readerListenFollow;

  /// No description provided for @readerFollowReciter.
  ///
  /// In en, this message translates to:
  /// **'Follow the reciter'**
  String get readerFollowReciter;

  /// Opens the Mushaf on the ayah being recited; its pages then turn by themselves.
  ///
  /// In en, this message translates to:
  /// **'Follow in the Mushaf'**
  String get playerFollowInMushaf;

  /// No description provided for @ayahListenFromHere.
  ///
  /// In en, this message translates to:
  /// **'Listen from here'**
  String get ayahListenFromHere;

  /// No description provided for @readerListenAction.
  ///
  /// In en, this message translates to:
  /// **'Listen'**
  String get readerListenAction;

  /// No description provided for @selectAyahs.
  ///
  /// In en, this message translates to:
  /// **'Select more ayahs'**
  String get selectAyahs;

  /// No description provided for @selectionHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the last ayah you want, even on another page'**
  String get selectionHint;

  /// No description provided for @selectionCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 ayah} other{{number} ayahs}}'**
  String selectionCount(int count, String number);

  /// No description provided for @cancelSelection.
  ///
  /// In en, this message translates to:
  /// **'Cancel selection'**
  String get cancelSelection;

  /// No description provided for @selectionLimitReached.
  ///
  /// In en, this message translates to:
  /// **'That is the most at once: {count} ayahs'**
  String selectionLimitReached(String count);

  /// No description provided for @ayahRange.
  ///
  /// In en, this message translates to:
  /// **'{first}–{last}'**
  String ayahRange(String first, String last);

  /// No description provided for @pageRange.
  ///
  /// In en, this message translates to:
  /// **'Pages {first}–{last}'**
  String pageRange(String first, String last);

  /// No description provided for @ayahShareReference.
  ///
  /// In en, this message translates to:
  /// **'[{surah}: {ayahs} · {page}]'**
  String ayahShareReference(String surah, String ayahs, String page);

  /// No description provided for @previousAyah.
  ///
  /// In en, this message translates to:
  /// **'Previous ayah'**
  String get previousAyah;

  /// No description provided for @nextAyah.
  ///
  /// In en, this message translates to:
  /// **'Next ayah'**
  String get nextAyah;

  /// No description provided for @addBookmark.
  ///
  /// In en, this message translates to:
  /// **'Add bookmark'**
  String get addBookmark;

  /// No description provided for @removeBookmark.
  ///
  /// In en, this message translates to:
  /// **'Remove bookmark'**
  String get removeBookmark;

  /// No description provided for @bookmarkAdded.
  ///
  /// In en, this message translates to:
  /// **'Bookmark added'**
  String get bookmarkAdded;

  /// No description provided for @bookmarkRemoved.
  ///
  /// In en, this message translates to:
  /// **'Bookmark removed'**
  String get bookmarkRemoved;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @nextPage.
  ///
  /// In en, this message translates to:
  /// **'Next page'**
  String get nextPage;

  /// No description provided for @previousPage.
  ///
  /// In en, this message translates to:
  /// **'Previous page'**
  String get previousPage;

  /// No description provided for @realisticPageTurn.
  ///
  /// In en, this message translates to:
  /// **'Realistic page turning'**
  String get realisticPageTurn;

  /// No description provided for @pageTurnAuto.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get pageTurnAuto;

  /// No description provided for @pageTurnAutoDescription.
  ///
  /// In en, this message translates to:
  /// **'Like paper with two facing pages or on a tablet; a simple slide on a phone.'**
  String get pageTurnAutoDescription;

  /// No description provided for @pageTurnOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get pageTurnOn;

  /// No description provided for @pageTurnOnDescription.
  ///
  /// In en, this message translates to:
  /// **'Pages always bend and turn like paper.'**
  String get pageTurnOnDescription;

  /// No description provided for @pageTurnOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get pageTurnOff;

  /// No description provided for @pageTurnOffDescription.
  ///
  /// In en, this message translates to:
  /// **'Pages always slide simply.'**
  String get pageTurnOffDescription;

  /// No description provided for @readerMode.
  ///
  /// In en, this message translates to:
  /// **'Display'**
  String get readerMode;

  /// No description provided for @readerModeText.
  ///
  /// In en, this message translates to:
  /// **'Typeset text'**
  String get readerModeText;

  /// No description provided for @readerModePrinted.
  ///
  /// In en, this message translates to:
  /// **'Printed Mushaf'**
  String get readerModePrinted;

  /// No description provided for @readerModeDescription.
  ///
  /// In en, this message translates to:
  /// **'The printed Mushaf downloads page by page and is kept on the device. The typeset text is in the app, in every reading.'**
  String get readerModeDescription;

  /// No description provided for @readerPageLayout.
  ///
  /// In en, this message translates to:
  /// **'Page layout'**
  String get readerPageLayout;

  /// No description provided for @readerPageLayoutAuto.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get readerPageLayoutAuto;

  /// No description provided for @readerPageLayoutSingle.
  ///
  /// In en, this message translates to:
  /// **'Single page'**
  String get readerPageLayoutSingle;

  /// No description provided for @readerPageLayoutSpread.
  ///
  /// In en, this message translates to:
  /// **'Two-page spread'**
  String get readerPageLayoutSpread;

  /// No description provided for @surahFrame.
  ///
  /// In en, this message translates to:
  /// **'Surah name frame'**
  String get surahFrame;

  /// No description provided for @surahFrameCartouche.
  ///
  /// In en, this message translates to:
  /// **'Pointed'**
  String get surahFrameCartouche;

  /// No description provided for @surahFrameClassic.
  ///
  /// In en, this message translates to:
  /// **'Classic'**
  String get surahFrameClassic;

  /// No description provided for @surahFrameArch.
  ///
  /// In en, this message translates to:
  /// **'Scalloped'**
  String get surahFrameArch;

  /// No description provided for @surahFrameMinimal.
  ///
  /// In en, this message translates to:
  /// **'Simple'**
  String get surahFrameMinimal;

  /// No description provided for @readerOrientation.
  ///
  /// In en, this message translates to:
  /// **'Reading orientation'**
  String get readerOrientation;

  /// No description provided for @readerOrientationAuto.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get readerOrientationAuto;

  /// No description provided for @readerOrientationPortrait.
  ///
  /// In en, this message translates to:
  /// **'Upright'**
  String get readerOrientationPortrait;

  /// No description provided for @readerOrientationLandscape.
  ///
  /// In en, this message translates to:
  /// **'Sideways'**
  String get readerOrientationLandscape;

  /// No description provided for @readerOrientationDescription.
  ///
  /// In en, this message translates to:
  /// **'Automatic turns the Mushaf as the phone turns.'**
  String get readerOrientationDescription;

  /// No description provided for @printedPageError.
  ///
  /// In en, this message translates to:
  /// **'The page could not be loaded from the server. Try again in a moment.'**
  String get printedPageError;

  /// No description provided for @printedPageDownload.
  ///
  /// In en, this message translates to:
  /// **'Download the whole reading'**
  String get printedPageDownload;

  /// No description provided for @printedPageOffline.
  ///
  /// In en, this message translates to:
  /// **'There is no internet right now, and this page is not saved on your phone yet. Pages you opened before work without the internet. Connect and try again, or download the whole reading.'**
  String get printedPageOffline;

  /// No description provided for @printedPageLabel.
  ///
  /// In en, this message translates to:
  /// **'Page {number} of the printed Mushaf'**
  String printedPageLabel(String number);

  /// No description provided for @offlineMushaf.
  ///
  /// In en, this message translates to:
  /// **'Offline Mushaf'**
  String get offlineMushaf;

  /// No description provided for @offlineMushafIntro.
  ///
  /// In en, this message translates to:
  /// **'Download the printed Mushaf pages to read without internet. The download carries on after you close the app, and every page is verified before it is shown.'**
  String get offlineMushafIntro;

  /// No description provided for @packNotDownloaded.
  ///
  /// In en, this message translates to:
  /// **'Not downloaded · about {size} MB'**
  String packNotDownloaded(String size);

  /// No description provided for @packStateError.
  ///
  /// In en, this message translates to:
  /// **'Could not read the download state'**
  String get packStateError;

  /// No description provided for @mushafEdition.
  ///
  /// In en, this message translates to:
  /// **'Reading'**
  String get mushafEdition;

  /// No description provided for @editionLimitedNote.
  ///
  /// In en, this message translates to:
  /// **'Bookmarks and search follow the Hafs reading. In the other readings, an ayah can be copied, shared and explained by its tafsir.'**
  String get editionLimitedNote;

  /// No description provided for @editionInUse.
  ///
  /// In en, this message translates to:
  /// **'Reading now'**
  String get editionInUse;

  /// No description provided for @offlinePickHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a reading to read with it. It works without downloading while you are online.'**
  String get offlinePickHint;

  /// No description provided for @packChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking what is on the device…'**
  String get packChecking;

  /// No description provided for @packDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading · {percent}%'**
  String packDownloading(String percent);

  /// No description provided for @packPartial.
  ///
  /// In en, this message translates to:
  /// **'Partly downloaded · {percent}%'**
  String packPartial(String percent);

  /// No description provided for @packReady.
  ///
  /// In en, this message translates to:
  /// **'Ready offline'**
  String get packReady;

  /// No description provided for @packDownload.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get packDownload;

  /// No description provided for @packResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get packResume;

  /// No description provided for @packCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get packCancel;

  /// No description provided for @packPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get packPause;

  /// No description provided for @packPausedState.
  ///
  /// In en, this message translates to:
  /// **'Paused · {percent}% · {size} MB on this device'**
  String packPausedState(String percent, String size);

  /// No description provided for @packFailedState.
  ///
  /// In en, this message translates to:
  /// **'Download stopped · request saved · {size} MB on this device'**
  String packFailedState(String size);

  /// No description provided for @packNoInternetState.
  ///
  /// In en, this message translates to:
  /// **'No internet · request saved · {size} MB on this device'**
  String packNoInternetState(String size);

  /// No description provided for @packNoInternetMessage.
  ///
  /// In en, this message translates to:
  /// **'{name} stopped: there is a problem with the internet. Your request is saved and will be tried again once there is internet.'**
  String packNoInternetMessage(String name);

  /// No description provided for @packStoppedMessage.
  ///
  /// In en, this message translates to:
  /// **'{name} stopped. Your request is saved and will be tried again.'**
  String packStoppedMessage(String name);

  /// No description provided for @packDownloadingSize.
  ///
  /// In en, this message translates to:
  /// **'Downloading · {percent}% of {size} MB'**
  String packDownloadingSize(String percent, String size);

  /// No description provided for @packStopTitle.
  ///
  /// In en, this message translates to:
  /// **'Stop downloading {name}?'**
  String packStopTitle(String name);

  /// No description provided for @packStopBody.
  ///
  /// In en, this message translates to:
  /// **'The {pages} files ({size} MB) already downloaded are kept and still work offline. Nothing is deleted, and you can continue later from where it stopped.'**
  String packStopBody(String pages, String size);

  /// No description provided for @packStopConfirm.
  ///
  /// In en, this message translates to:
  /// **'Stop the download'**
  String get packStopConfirm;

  /// No description provided for @packStopKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep downloading'**
  String get packStopKeep;

  /// No description provided for @packProgressLabel.
  ///
  /// In en, this message translates to:
  /// **'{name}, {state}'**
  String packProgressLabel(String name, String state);

  /// No description provided for @packDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get packDelete;

  /// No description provided for @packDownloadTitle.
  ///
  /// In en, this message translates to:
  /// **'Download {name}?'**
  String packDownloadTitle(String name);

  /// No description provided for @packDownloadBody.
  ///
  /// In en, this message translates to:
  /// **'It takes about {size} MB of data and storage. The download continues in the background, even after you close the app.'**
  String packDownloadBody(String size);

  /// No description provided for @packStartError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t start the download. Check your internet connection and try again.'**
  String get packStartError;

  /// No description provided for @packNotifyRunningTitle.
  ///
  /// In en, this message translates to:
  /// **'Downloading {name}'**
  String packNotifyRunningTitle(String name);

  /// No description provided for @packNotifyRunningBody.
  ///
  /// In en, this message translates to:
  /// **'Each part is kept as it arrives, so its pages work even if the download stops.'**
  String get packNotifyRunningBody;

  /// No description provided for @packNotifyCompleteTitle.
  ///
  /// In en, this message translates to:
  /// **'{name} downloaded'**
  String packNotifyCompleteTitle(String name);

  /// No description provided for @packNotifyCompleteBody.
  ///
  /// In en, this message translates to:
  /// **'It now works without internet.'**
  String get packNotifyCompleteBody;

  /// No description provided for @packNotifyErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t finish {name}'**
  String packNotifyErrorTitle(String name);

  /// No description provided for @packNotifyErrorBody.
  ///
  /// In en, this message translates to:
  /// **'Your request is saved and will be tried again once there is internet.'**
  String get packNotifyErrorBody;

  /// No description provided for @packInstallingProgress.
  ///
  /// In en, this message translates to:
  /// **'Checking and preparing the pages · {percent}%'**
  String packInstallingProgress(String percent);

  /// No description provided for @nextSurah.
  ///
  /// In en, this message translates to:
  /// **'Next surah'**
  String get nextSurah;

  /// No description provided for @goToPage.
  ///
  /// In en, this message translates to:
  /// **'Go to page'**
  String get goToPage;

  /// No description provided for @goToPageAction.
  ///
  /// In en, this message translates to:
  /// **'Go'**
  String get goToPageAction;

  /// No description provided for @goToPageAll.
  ///
  /// In en, this message translates to:
  /// **'All pages'**
  String get goToPageAll;

  /// No description provided for @goToPageSaved.
  ///
  /// In en, this message translates to:
  /// **'On this phone'**
  String get goToPageSaved;

  /// No description provided for @fineScrub.
  ///
  /// In en, this message translates to:
  /// **'Fine scroll'**
  String get fineScrub;

  /// No description provided for @scrubCancelHint.
  ///
  /// In en, this message translates to:
  /// **'Drag up to cancel'**
  String get scrubCancelHint;

  /// No description provided for @scrubCancelNow.
  ///
  /// In en, this message translates to:
  /// **'Lift to cancel'**
  String get scrubCancelNow;

  /// No description provided for @scrubberOpen.
  ///
  /// In en, this message translates to:
  /// **'Browse pages'**
  String get scrubberOpen;

  /// No description provided for @scrubberClose.
  ///
  /// In en, this message translates to:
  /// **'Close the page bar'**
  String get scrubberClose;

  /// No description provided for @scrubberPlace.
  ///
  /// In en, this message translates to:
  /// **'{surah} · {juz}'**
  String scrubberPlace(String surah, String juz);

  /// No description provided for @pageOfTotal.
  ///
  /// In en, this message translates to:
  /// **'Page {page} of {total}'**
  String pageOfTotal(String page, String total);

  /// No description provided for @bookmarkPage.
  ///
  /// In en, this message translates to:
  /// **'Bookmark this page'**
  String get bookmarkPage;

  /// No description provided for @removePageBookmark.
  ///
  /// In en, this message translates to:
  /// **'Remove this page\'s bookmark'**
  String get removePageBookmark;

  /// No description provided for @packStorageInfo.
  ///
  /// In en, this message translates to:
  /// **'Downloaded Mushafs are kept in the app\'s own private storage, not in the cache, so clearing the cache does not remove them. They stay out of backups, and are removed when you delete them here or uninstall the app.'**
  String get packStorageInfo;

  /// No description provided for @packOnDevice.
  ///
  /// In en, this message translates to:
  /// **'On this device: {size} MB'**
  String packOnDevice(String size);

  /// No description provided for @savedPagesOf.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No pages on your phone yet} =1{1 page of {total} on your phone} other{{formatted} pages of {total} on your phone}}'**
  String savedPagesOf(int count, String formatted, String total);

  /// No description provided for @savedPagesWhole.
  ///
  /// In en, this message translates to:
  /// **'All on your phone'**
  String get savedPagesWhole;

  /// No description provided for @savedPagesWholeNote.
  ///
  /// In en, this message translates to:
  /// **'Every page is on your phone, so all of it reads without internet.'**
  String get savedPagesWholeNote;

  /// No description provided for @savedPagesSize.
  ///
  /// In en, this message translates to:
  /// **'{size} MB'**
  String savedPagesSize(String size);

  /// No description provided for @savedPagesManage.
  ///
  /// In en, this message translates to:
  /// **'Manage downloads'**
  String get savedPagesManage;

  /// No description provided for @savedPagesError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t tell which pages are on your phone.'**
  String get savedPagesError;

  /// No description provided for @savedPagesNoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing of {reading} is on your phone yet'**
  String savedPagesNoneTitle(String reading);

  /// No description provided for @savedPagesNoneBody.
  ///
  /// In en, this message translates to:
  /// **'Every page you open is kept on your phone, to read later without internet. You can also download the whole reading at once.'**
  String get savedPagesNoneBody;

  /// No description provided for @savedPagesDownloadRest.
  ///
  /// In en, this message translates to:
  /// **'Download the rest'**
  String get savedPagesDownloadRest;

  /// No description provided for @savedPagesByJuz.
  ///
  /// In en, this message translates to:
  /// **'By juz'**
  String get savedPagesByJuz;

  /// No description provided for @savedJuzLabel.
  ///
  /// In en, this message translates to:
  /// **'Juz {juz}, {saved} of {total} pages saved'**
  String savedJuzLabel(String juz, String saved, String total);

  /// No description provided for @savedPagesRuns.
  ///
  /// In en, this message translates to:
  /// **'Saved pages'**
  String get savedPagesRuns;

  /// No description provided for @savedRunCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 page} other{{formatted} pages}}'**
  String savedRunCount(int count, String formatted);

  /// No description provided for @savedHere.
  ///
  /// In en, this message translates to:
  /// **'You are here'**
  String get savedHere;

  /// No description provided for @packDeleteWarnTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name} from this device?'**
  String packDeleteWarnTitle(String name);

  /// No description provided for @packDeleteWarnBody.
  ///
  /// In en, this message translates to:
  /// **'{pages} files ({size} MB) will be deleted for good. The printed Mushaf will not work offline until you download it again.'**
  String packDeleteWarnBody(String pages, String size);

  /// No description provided for @packDeleteAck.
  ///
  /// In en, this message translates to:
  /// **'I understand and want to delete it'**
  String get packDeleteAck;

  /// No description provided for @packDeletePermanently.
  ///
  /// In en, this message translates to:
  /// **'Delete permanently'**
  String get packDeletePermanently;

  /// No description provided for @printedFallbackNotice.
  ///
  /// In en, this message translates to:
  /// **'The printed page could not be loaded, so its text is shown.'**
  String get printedFallbackNotice;

  /// No description provided for @printedBackOnline.
  ///
  /// In en, this message translates to:
  /// **'The internet is back, and so is the printed Mushaf.'**
  String get printedBackOnline;

  /// No description provided for @readerTextUntilOnline.
  ///
  /// In en, this message translates to:
  /// **'Text is shown because the printed pages need the internet. The printed Mushaf comes back when the internet does. To read it printed without the internet, download it under Offline Mushaf.'**
  String get readerTextUntilOnline;

  /// No description provided for @adhanExactNote.
  ///
  /// In en, this message translates to:
  /// **'Without exact alarms the adhan does not play; a normal notification comes instead and may be very late.'**
  String get adhanExactNote;

  /// No description provided for @adhanBatteryNote.
  ///
  /// In en, this message translates to:
  /// **'Battery saving can stop the adhan or hold it back. Open the app\'s settings, then Battery, and choose Unrestricted (on some phones: No restrictions, or turn on Auto-start).'**
  String get adhanBatteryNote;

  /// No description provided for @adhanBatteryAction.
  ///
  /// In en, this message translates to:
  /// **'Open the app\'s settings'**
  String get adhanBatteryAction;

  /// No description provided for @adhanAutostartNote.
  ///
  /// In en, this message translates to:
  /// **'On Huawei, Xiaomi, OPPO, vivo and similar phones, also let the app start by itself and run in the background, or the adhan and the alerts stop after the phone restarts until you open the app.'**
  String get adhanAutostartNote;

  /// No description provided for @alarmsAutostartNote.
  ///
  /// In en, this message translates to:
  /// **'On Huawei, Xiaomi, OPPO, vivo and similar phones, also let the app start by itself and run in the background, or the alarms stop after the phone restarts until you open the app.'**
  String get alarmsAutostartNote;

  /// No description provided for @adhanAutostartAction.
  ///
  /// In en, this message translates to:
  /// **'Allow auto-start'**
  String get adhanAutostartAction;

  /// No description provided for @prayerSoonCountdownSwitch.
  ///
  /// In en, this message translates to:
  /// **'Count down to the adhan'**
  String get prayerSoonCountdownSwitch;

  /// No description provided for @prayerSoonCountdownHint.
  ///
  /// In en, this message translates to:
  /// **'The reminder stays, with a large countdown of the time left to the second until the adhan, then goes by itself. Its Remove button takes it away at once.'**
  String get prayerSoonCountdownHint;

  /// No description provided for @prayerSoonCountdownBody.
  ///
  /// In en, this message translates to:
  /// **'Left until the adhan · {time}'**
  String prayerSoonCountdownBody(String time);

  /// No description provided for @prayerSoonDismiss.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get prayerSoonDismiss;

  /// No description provided for @fastingChannelName.
  ///
  /// In en, this message translates to:
  /// **'Sunnah fasts'**
  String get fastingChannelName;

  /// No description provided for @fastingReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'A sunnah fast tomorrow'**
  String get fastingReminderTitle;

  /// No description provided for @fastingMonday.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow is Monday, and fasting it is sunnah.'**
  String get fastingMonday;

  /// No description provided for @fastingThursday.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow is Thursday, and fasting it is sunnah.'**
  String get fastingThursday;

  /// No description provided for @fastingWhiteDay.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow, day {day} of the Hijri month, is one of the white days, and fasting them is sunnah.'**
  String fastingWhiteDay(String day);

  /// No description provided for @fastingArafah.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow is the Day of Arafah, and fasting it is sunnah for those not on Hajj.'**
  String get fastingArafah;

  /// No description provided for @fastingTasua.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow is Tasu\'a, the ninth of Muharram, and fasting it with Ashura is sunnah.'**
  String get fastingTasua;

  /// No description provided for @fastingAshura.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow is Ashura, the tenth of Muharram, and fasting it is sunnah.'**
  String get fastingAshura;

  /// No description provided for @fastingShawwal.
  ///
  /// In en, this message translates to:
  /// **'Fasting six days of Shawwal after the Eid is sunnah, and you can begin tomorrow.'**
  String get fastingShawwal;

  /// No description provided for @fastingSection.
  ///
  /// In en, this message translates to:
  /// **'Sunnah fasts'**
  String get fastingSection;

  /// No description provided for @fastingSectionHint.
  ///
  /// In en, this message translates to:
  /// **'A reminder the evening before. Hijri dates follow the Umm al-Qura calendar and may be a day off the moon sighting where you are, so no reminder falls on a day that could be the Eid there.'**
  String get fastingSectionHint;

  /// No description provided for @fastingMondayThursday.
  ///
  /// In en, this message translates to:
  /// **'Mondays and Thursdays'**
  String get fastingMondayThursday;

  /// No description provided for @fastingWhiteDays.
  ///
  /// In en, this message translates to:
  /// **'The white days'**
  String get fastingWhiteDays;

  /// No description provided for @fastingWhiteDaysHint.
  ///
  /// In en, this message translates to:
  /// **'The {first}th, {second}th and {third}th of each Hijri month'**
  String fastingWhiteDaysHint(String first, String second, String third);

  /// No description provided for @fastingArafahSwitch.
  ///
  /// In en, this message translates to:
  /// **'The Day of Arafah'**
  String get fastingArafahSwitch;

  /// No description provided for @fastingAshuraSwitch.
  ///
  /// In en, this message translates to:
  /// **'Tasu\'a and Ashura'**
  String get fastingAshuraSwitch;

  /// No description provided for @fastingShawwalSwitch.
  ///
  /// In en, this message translates to:
  /// **'Six days of Shawwal'**
  String get fastingShawwalSwitch;

  /// No description provided for @fastingNext.
  ///
  /// In en, this message translates to:
  /// **'Next: {date}'**
  String fastingNext(String date);

  /// No description provided for @notificationSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get notificationSettings;

  /// No description provided for @printedBackSaved.
  ///
  /// In en, this message translates to:
  /// **'Every page of the printed Mushaf is on your phone now, so it is back, internet or not.'**
  String get printedBackSaved;

  /// No description provided for @printedReadText.
  ///
  /// In en, this message translates to:
  /// **'Read the typeset text'**
  String get printedReadText;

  /// No description provided for @printedSlowNotice.
  ///
  /// In en, this message translates to:
  /// **'The printed page is slow to come, so its text is shown until it does.'**
  String get printedSlowNotice;

  /// No description provided for @printedPageSlowTitle.
  ///
  /// In en, this message translates to:
  /// **'The page is slow to come'**
  String get printedPageSlowTitle;

  /// No description provided for @printedPageSlow.
  ///
  /// In en, this message translates to:
  /// **'It is still on its way. Wait a moment, or try again.'**
  String get printedPageSlow;

  /// No description provided for @printedSavedIn.
  ///
  /// In en, this message translates to:
  /// **'This page is saved in {reading}: show it'**
  String printedSavedIn(String reading);

  /// No description provided for @printedNearestSaved.
  ///
  /// In en, this message translates to:
  /// **'Go to the nearest saved page ({page})'**
  String printedNearestSaved(String page);

  /// No description provided for @printedAllSaved.
  ///
  /// In en, this message translates to:
  /// **'Show the saved pages'**
  String get printedAllSaved;

  /// No description provided for @printedShownIn.
  ///
  /// In en, this message translates to:
  /// **'Now showing {reading}, whose copy of this page is on your phone.'**
  String printedShownIn(String reading);

  /// No description provided for @printedPageSavedIn.
  ///
  /// In en, this message translates to:
  /// **'This page is saved in {reading}.'**
  String printedPageSavedIn(String reading);

  /// No description provided for @printedShowSaved.
  ///
  /// In en, this message translates to:
  /// **'Show it'**
  String get printedShowSaved;

  /// No description provided for @prayerTuningTitle.
  ///
  /// In en, this message translates to:
  /// **'Adjust the times'**
  String get prayerTuningTitle;

  /// No description provided for @prayerTuningTileSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Move each prayer, summer time, height and the Hijri date'**
  String get prayerTuningTileSubtitle;

  /// No description provided for @prayerTuningOffsetsTitle.
  ///
  /// In en, this message translates to:
  /// **'Move the prayers'**
  String get prayerTuningOffsetsTitle;

  /// No description provided for @prayerTuningOffsetsHint.
  ///
  /// In en, this message translates to:
  /// **'Minutes added to or taken from each prayer\'s time. The alerts, the adhan and the widgets follow them. Zero is the calculated time.'**
  String get prayerTuningOffsetsHint;

  /// No description provided for @prayerTuningAsCalculated.
  ///
  /// In en, this message translates to:
  /// **'As calculated'**
  String get prayerTuningAsCalculated;

  /// No description provided for @prayerTuningEarlier.
  ///
  /// In en, this message translates to:
  /// **'{minutes} earlier'**
  String prayerTuningEarlier(String minutes);

  /// No description provided for @prayerTuningLater.
  ///
  /// In en, this message translates to:
  /// **'{minutes} later'**
  String prayerTuningLater(String minutes);

  /// No description provided for @prayerTuningEarlierButton.
  ///
  /// In en, this message translates to:
  /// **'One minute earlier'**
  String get prayerTuningEarlierButton;

  /// No description provided for @prayerTuningLaterButton.
  ///
  /// In en, this message translates to:
  /// **'One minute later'**
  String get prayerTuningLaterButton;

  /// No description provided for @prayerTuningResetAll.
  ///
  /// In en, this message translates to:
  /// **'Put every prayer back to the calculated time'**
  String get prayerTuningResetAll;

  /// No description provided for @prayerTuningDaylightTitle.
  ///
  /// In en, this message translates to:
  /// **'Summer time'**
  String get prayerTuningDaylightTitle;

  /// No description provided for @prayerTuningDaylightHint.
  ///
  /// In en, this message translates to:
  /// **'The times follow your phone\'s clock. If it is not on your place\'s time (on summer time when it is winter, or the other way round), choose the right one here.'**
  String get prayerTuningDaylightHint;

  /// No description provided for @prayerTuningDaylightAuto.
  ///
  /// In en, this message translates to:
  /// **'Follow the phone'**
  String get prayerTuningDaylightAuto;

  /// No description provided for @prayerTuningDaylightSummer.
  ///
  /// In en, this message translates to:
  /// **'Summer'**
  String get prayerTuningDaylightSummer;

  /// No description provided for @prayerTuningDaylightWinter.
  ///
  /// In en, this message translates to:
  /// **'Winter'**
  String get prayerTuningDaylightWinter;

  /// No description provided for @prayerTuningPhoneSummer.
  ///
  /// In en, this message translates to:
  /// **'Your phone\'s clock is on summer time now.'**
  String get prayerTuningPhoneSummer;

  /// No description provided for @prayerTuningPhoneWinter.
  ///
  /// In en, this message translates to:
  /// **'Your phone\'s clock is on winter (standard) time now.'**
  String get prayerTuningPhoneWinter;

  /// No description provided for @prayerTuningDaylightShifted.
  ///
  /// In en, this message translates to:
  /// **'The times are shifted a whole hour from your phone\'s clock.'**
  String get prayerTuningDaylightShifted;

  /// No description provided for @prayerTuningElevationTitle.
  ///
  /// In en, this message translates to:
  /// **'Height above sea level'**
  String get prayerTuningElevationTitle;

  /// No description provided for @prayerTuningElevationHint.
  ///
  /// In en, this message translates to:
  /// **'It moves sunrise and Maghrib (and Isha in Umm al-Qura and Qatar). What counts is your height above the horizon you see, not above the sea, so keep it off unless you see the horizon from somewhere high, such as a peak or a tower.'**
  String get prayerTuningElevationHint;

  /// No description provided for @prayerTuningElevationStatus.
  ///
  /// In en, this message translates to:
  /// **'In the times'**
  String get prayerTuningElevationStatus;

  /// No description provided for @prayerTuningElevationOff.
  ///
  /// In en, this message translates to:
  /// **'Not counted'**
  String get prayerTuningElevationOff;

  /// No description provided for @prayerTuningElevationAuto.
  ///
  /// In en, this message translates to:
  /// **'Automatic: {metres}'**
  String prayerTuningElevationAuto(String metres);

  /// No description provided for @prayerTuningElevationAutoUnknown.
  ///
  /// In en, this message translates to:
  /// **'Automatic, no reading'**
  String get prayerTuningElevationAutoUnknown;

  /// No description provided for @prayerTuningElevationEdit.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get prayerTuningElevationEdit;

  /// No description provided for @prayerTuningElevationChoiceOff.
  ///
  /// In en, this message translates to:
  /// **'Don\'t count it'**
  String get prayerTuningElevationChoiceOff;

  /// No description provided for @prayerTuningElevationChoiceOffHint.
  ///
  /// In en, this message translates to:
  /// **'The times of sea level'**
  String get prayerTuningElevationChoiceOffHint;

  /// No description provided for @prayerTuningElevationChoiceAuto.
  ///
  /// In en, this message translates to:
  /// **'Automatic from the phone'**
  String get prayerTuningElevationChoiceAuto;

  /// No description provided for @prayerTuningElevationChoiceManual.
  ///
  /// In en, this message translates to:
  /// **'I type the height'**
  String get prayerTuningElevationChoiceManual;

  /// No description provided for @prayerTuningElevationField.
  ///
  /// In en, this message translates to:
  /// **'Height in metres'**
  String get prayerTuningElevationField;

  /// No description provided for @prayerTuningElevationDevice.
  ///
  /// In en, this message translates to:
  /// **'GPS reading: {metres} (approximate)'**
  String prayerTuningElevationDevice(String metres);

  /// No description provided for @prayerTuningElevationNone.
  ///
  /// In en, this message translates to:
  /// **'The phone gave no height, so the times stay those of sea level.'**
  String get prayerTuningElevationNone;

  /// No description provided for @prayerTuningElevationSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get prayerTuningElevationSave;

  /// No description provided for @prayerTuningElevationInvalid.
  ///
  /// In en, this message translates to:
  /// **'Type a number from {min} to {max}'**
  String prayerTuningElevationInvalid(String min, String max);

  /// No description provided for @prayerTuningElevationEffect.
  ///
  /// In en, this message translates to:
  /// **'Sunrise is about {minutes} earlier and Maghrib about {minutes} later.'**
  String prayerTuningElevationEffect(String minutes);

  /// No description provided for @metersCount.
  ///
  /// In en, this message translates to:
  /// **'{number} m'**
  String metersCount(String number);

  /// No description provided for @prayerTuningHijriTitle.
  ///
  /// In en, this message translates to:
  /// **'Adjust the Hijri date'**
  String get prayerTuningHijriTitle;

  /// No description provided for @prayerTuningHijriHint.
  ///
  /// In en, this message translates to:
  /// **'The calculated calendar can be a day or two off the moon sighting in your country. This changes the date shown and the fasting reminders.'**
  String get prayerTuningHijriHint;

  /// No description provided for @prayerTuningHijriToday.
  ///
  /// In en, this message translates to:
  /// **'Today: {date}'**
  String prayerTuningHijriToday(String date);

  /// No description provided for @prayerTuningHijriNone.
  ///
  /// In en, this message translates to:
  /// **'As in the calendar'**
  String get prayerTuningHijriNone;

  /// No description provided for @prayerTuningHijriForward.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day forward} other{{count} days forward}}'**
  String prayerTuningHijriForward(int count);

  /// No description provided for @prayerTuningHijriBack.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day back} other{{count} days back}}'**
  String prayerTuningHijriBack(int count);

  /// No description provided for @prayerTuningHijriBackButton.
  ///
  /// In en, this message translates to:
  /// **'One day back'**
  String get prayerTuningHijriBackButton;

  /// No description provided for @prayerTuningHijriForwardButton.
  ///
  /// In en, this message translates to:
  /// **'One day forward'**
  String get prayerTuningHijriForwardButton;

  /// No description provided for @prayerTuningNeedsPlace.
  ///
  /// In en, this message translates to:
  /// **'Choose your place first: the adjustments are made to the times of your place.'**
  String get prayerTuningNeedsPlace;

  /// No description provided for @customReminderBody.
  ///
  /// In en, this message translates to:
  /// **'A reminder you made.'**
  String get customReminderBody;

  /// No description provided for @customReminderChannel.
  ///
  /// In en, this message translates to:
  /// **'My reminders'**
  String get customReminderChannel;

  /// No description provided for @myRemindersTitle.
  ///
  /// In en, this message translates to:
  /// **'My reminders'**
  String get myRemindersTitle;

  /// No description provided for @myRemindersHint.
  ///
  /// In en, this message translates to:
  /// **'Reminders you write yourself: daily, weekly or monthly, at one time or more.'**
  String get myRemindersHint;

  /// No description provided for @myRemindersEmpty.
  ///
  /// In en, this message translates to:
  /// **'You have not added a reminder yet. Add the first: a medicine, a daily reading, an appointment, a visit to family.'**
  String get myRemindersEmpty;

  /// No description provided for @reminderAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a reminder'**
  String get reminderAdd;

  /// No description provided for @reminderLimit.
  ///
  /// In en, this message translates to:
  /// **'You have reached the limit ({count} reminders). Delete one to add another.'**
  String reminderLimit(String count);

  /// No description provided for @remindersAdhkarSection.
  ///
  /// In en, this message translates to:
  /// **'Daily adhkar'**
  String get remindersAdhkarSection;

  /// No description provided for @reminderEveryDay.
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get reminderEveryDay;

  /// No description provided for @reminderWeeklyOn.
  ///
  /// In en, this message translates to:
  /// **'Every {days}'**
  String reminderWeeklyOn(String days);

  /// No description provided for @reminderMonthlyOn.
  ///
  /// In en, this message translates to:
  /// **'On day {day} of every month'**
  String reminderMonthlyOn(String day);

  /// No description provided for @reminderSummary.
  ///
  /// In en, this message translates to:
  /// **'{when} · {times}'**
  String reminderSummary(String when, String times);

  /// No description provided for @reminderNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New reminder'**
  String get reminderNewTitle;

  /// No description provided for @reminderEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit the reminder'**
  String get reminderEditTitle;

  /// No description provided for @reminderTitleField.
  ///
  /// In en, this message translates to:
  /// **'Reminder title'**
  String get reminderTitleField;

  /// No description provided for @reminderTitleHint.
  ///
  /// In en, this message translates to:
  /// **'For example: medicine, daily reading, visiting family'**
  String get reminderTitleHint;

  /// No description provided for @reminderNoteField.
  ///
  /// In en, this message translates to:
  /// **'What shows under the title (optional)'**
  String get reminderNoteField;

  /// No description provided for @reminderRepeatLabel.
  ///
  /// In en, this message translates to:
  /// **'How often?'**
  String get reminderRepeatLabel;

  /// No description provided for @reminderRepeatDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get reminderRepeatDaily;

  /// No description provided for @reminderRepeatWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get reminderRepeatWeekly;

  /// No description provided for @reminderRepeatMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get reminderRepeatMonthly;

  /// No description provided for @reminderDaysLabel.
  ///
  /// In en, this message translates to:
  /// **'On which days?'**
  String get reminderDaysLabel;

  /// No description provided for @reminderMonthDayLabel.
  ///
  /// In en, this message translates to:
  /// **'On which day of the month?'**
  String get reminderMonthDayLabel;

  /// No description provided for @reminderMonthDayHint.
  ///
  /// In en, this message translates to:
  /// **'Only days up to {max}, so that every month has them.'**
  String reminderMonthDayHint(String max);

  /// No description provided for @reminderTimesLabel.
  ///
  /// In en, this message translates to:
  /// **'At what time?'**
  String get reminderTimesLabel;

  /// No description provided for @reminderTimesHint.
  ///
  /// In en, this message translates to:
  /// **'You can add more than one time in a day.'**
  String get reminderTimesHint;

  /// No description provided for @reminderAddTime.
  ///
  /// In en, this message translates to:
  /// **'Add a time'**
  String get reminderAddTime;

  /// No description provided for @reminderRemoveTime.
  ///
  /// In en, this message translates to:
  /// **'Remove this time'**
  String get reminderRemoveTime;

  /// No description provided for @reminderTimesLimit.
  ///
  /// In en, this message translates to:
  /// **'At most {count} times a day.'**
  String reminderTimesLimit(String count);

  /// No description provided for @reminderFirstAt.
  ///
  /// In en, this message translates to:
  /// **'First reminder: {when}'**
  String reminderFirstAt(String when);

  /// No description provided for @reminderSave.
  ///
  /// In en, this message translates to:
  /// **'Save the reminder'**
  String get reminderSave;

  /// No description provided for @reminderAtTimes.
  ///
  /// In en, this message translates to:
  /// **'At set times'**
  String get reminderAtTimes;

  /// No description provided for @reminderEverySoOften.
  ///
  /// In en, this message translates to:
  /// **'Every so often'**
  String get reminderEverySoOften;

  /// No description provided for @reminderEveryLabel.
  ///
  /// In en, this message translates to:
  /// **'Every'**
  String get reminderEveryLabel;

  /// No description provided for @reminderEvery30.
  ///
  /// In en, this message translates to:
  /// **'30 minutes'**
  String get reminderEvery30;

  /// No description provided for @reminderEvery60.
  ///
  /// In en, this message translates to:
  /// **'1 hour'**
  String get reminderEvery60;

  /// No description provided for @reminderEvery120.
  ///
  /// In en, this message translates to:
  /// **'2 hours'**
  String get reminderEvery120;

  /// No description provided for @reminderEvery180.
  ///
  /// In en, this message translates to:
  /// **'3 hours'**
  String get reminderEvery180;

  /// No description provided for @reminderFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get reminderFrom;

  /// No description provided for @reminderUntil.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get reminderUntil;

  /// No description provided for @reminderRepeatsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} times a day'**
  String reminderRepeatsCount(String count);

  /// No description provided for @reminderProblemRepeats.
  ///
  /// In en, this message translates to:
  /// **'Too many for a phone. Shorten the hours or space them out (at most {count} a day).'**
  String reminderProblemRepeats(String count);

  /// No description provided for @reminderEveryRange.
  ///
  /// In en, this message translates to:
  /// **'every {every}, {from} to {until}'**
  String reminderEveryRange(String every, String from, String until);

  /// No description provided for @reminderIphoneShare.
  ///
  /// In en, this message translates to:
  /// **'An iPhone holds a limited number of notifications: your reminders may come at most {count} times a day in all.'**
  String reminderIphoneShare(String count);

  /// No description provided for @reminderSoundLabel.
  ///
  /// In en, this message translates to:
  /// **'Its sound'**
  String get reminderSoundLabel;

  /// No description provided for @reminderSoundPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get reminderSoundPhone;

  /// No description provided for @reminderSoundSpoken.
  ///
  /// In en, this message translates to:
  /// **'Read aloud'**
  String get reminderSoundSpoken;

  /// No description provided for @reminderSoundFile.
  ///
  /// In en, this message translates to:
  /// **'A file'**
  String get reminderSoundFile;

  /// No description provided for @reminderSpokenField.
  ///
  /// In en, this message translates to:
  /// **'What is read aloud'**
  String get reminderSpokenField;

  /// No description provided for @reminderSpokenHint.
  ///
  /// In en, this message translates to:
  /// **'Add tashkeel if it reads a word wrong.'**
  String get reminderSpokenHint;

  /// No description provided for @reminderListen.
  ///
  /// In en, this message translates to:
  /// **'Listen'**
  String get reminderListen;

  /// No description provided for @reminderPickFile.
  ///
  /// In en, this message translates to:
  /// **'Pick a sound from the phone'**
  String get reminderPickFile;

  /// No description provided for @reminderSoundNoVoice.
  ///
  /// In en, this message translates to:
  /// **'Your phone has no Arabic voice to read with. Pick a sound file instead.'**
  String get reminderSoundNoVoice;

  /// No description provided for @reminderSoundFailed.
  ///
  /// In en, this message translates to:
  /// **'The sound could not be made. Try another.'**
  String get reminderSoundFailed;

  /// No description provided for @reminderSoundMissing.
  ///
  /// In en, this message translates to:
  /// **'Pick a sound first.'**
  String get reminderSoundMissing;

  /// No description provided for @reminderSoundIphoneLimit.
  ///
  /// In en, this message translates to:
  /// **'An iPhone plays the first 30 seconds only.'**
  String get reminderSoundIphoneLimit;

  /// No description provided for @reminderDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete the reminder'**
  String get reminderDelete;

  /// No description provided for @reminderDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete the reminder “{title}”?'**
  String reminderDeleteConfirm(String title);

  /// No description provided for @reminderDeleteYes.
  ///
  /// In en, this message translates to:
  /// **'Yes, delete it'**
  String get reminderDeleteYes;

  /// No description provided for @reminderProblemTitle.
  ///
  /// In en, this message translates to:
  /// **'Write a title for the reminder.'**
  String get reminderProblemTitle;

  /// No description provided for @reminderProblemTime.
  ///
  /// In en, this message translates to:
  /// **'Add at least one time.'**
  String get reminderProblemTime;

  /// No description provided for @reminderProblemDay.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one day.'**
  String get reminderProblemDay;

  /// No description provided for @reminderProblemMoments.
  ///
  /// In en, this message translates to:
  /// **'Too many times on too many days. Use fewer (at most {count} a week or month).'**
  String reminderProblemMoments(String count);

  /// No description provided for @reminderOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get reminderOff;

  /// No description provided for @reminderKeep.
  ///
  /// In en, this message translates to:
  /// **'No, keep it'**
  String get reminderKeep;

  /// No description provided for @iqamaTitle.
  ///
  /// In en, this message translates to:
  /// **'The iqama of {prayer}'**
  String iqamaTitle(String prayer);

  /// No description provided for @iqamaBody.
  ///
  /// In en, this message translates to:
  /// **'The prayer is established, the prayer is established'**
  String get iqamaBody;

  /// No description provided for @iqamaChannelName.
  ///
  /// In en, this message translates to:
  /// **'The iqama'**
  String get iqamaChannelName;

  /// No description provided for @iqamaPageTitle.
  ///
  /// In en, this message translates to:
  /// **'The iqama'**
  String get iqamaPageTitle;

  /// No description provided for @iqamaTileSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A notice at each prayer\'s iqama, set to a time after the adhan'**
  String get iqamaTileSubtitle;

  /// No description provided for @iqamaIntro.
  ///
  /// In en, this message translates to:
  /// **'At the iqama you get a notice with «قد قامت الصلاة، قد قامت الصلاة» (the prayer is established), not the whole iqama. Set here how many minutes after the adhan each prayer is established at your mosque, counted from the time of the adhan, not from when its sound ends.'**
  String get iqamaIntro;

  /// No description provided for @iqamaSwitch.
  ///
  /// In en, this message translates to:
  /// **'Iqama notice'**
  String get iqamaSwitch;

  /// No description provided for @iqamaSwitchHint.
  ///
  /// In en, this message translates to:
  /// **'It comes at the iqama of the five prayers.'**
  String get iqamaSwitchHint;

  /// No description provided for @iqamaSoundSwitch.
  ///
  /// In en, this message translates to:
  /// **'Notice sound'**
  String get iqamaSoundSwitch;

  /// No description provided for @iqamaSoundHint.
  ///
  /// In en, this message translates to:
  /// **'Turn it off for a silent notice.'**
  String get iqamaSoundHint;

  /// No description provided for @iqamaCountdownSwitch.
  ///
  /// In en, this message translates to:
  /// **'Count down to the iqama'**
  String get iqamaCountdownSwitch;

  /// No description provided for @iqamaCountdownHint.
  ///
  /// In en, this message translates to:
  /// **'From the adhan, a silent notification shows the time left to the iqama, to the second, and goes by itself then.'**
  String get iqamaCountdownHint;

  /// No description provided for @prayerSoonCountdownHintIos.
  ///
  /// In en, this message translates to:
  /// **'Counts down to the adhan on the lock screen and Dynamic Island. Open the app daily so it keeps coming.'**
  String get prayerSoonCountdownHintIos;

  /// No description provided for @iqamaCountdownHintIos.
  ///
  /// In en, this message translates to:
  /// **'From the adhan, the time to the iqama on the lock screen and Dynamic Island. Open the app daily so it keeps coming.'**
  String get iqamaCountdownHintIos;

  /// No description provided for @prayerActivityOff.
  ///
  /// In en, this message translates to:
  /// **'Live Activities are off for this app in the iPhone’s settings. Turn them on to see the countdown.'**
  String get prayerActivityOff;

  /// No description provided for @iqamaCountdownTitle.
  ///
  /// In en, this message translates to:
  /// **'The iqama of {prayer}'**
  String iqamaCountdownTitle(String prayer);

  /// No description provided for @iqamaCountdownBody.
  ///
  /// In en, this message translates to:
  /// **'Time left to the iqama · at {time}'**
  String iqamaCountdownBody(String time);

  /// No description provided for @iqamaCountdownChannelName.
  ///
  /// In en, this message translates to:
  /// **'Count down to the iqama'**
  String get iqamaCountdownChannelName;

  /// No description provided for @iqamaTimesTitle.
  ///
  /// In en, this message translates to:
  /// **'How long after the adhan?'**
  String get iqamaTimesTitle;

  /// No description provided for @iqamaTimesHint.
  ///
  /// In en, this message translates to:
  /// **'Turn each prayer\'s iqama on or off by itself. It is usually longer after Fajr and shorter after Maghrib. Set each prayer to when it is established at your mosque.'**
  String get iqamaTimesHint;

  /// No description provided for @iqamaAfterLine.
  ///
  /// In en, this message translates to:
  /// **'{minutes} after the adhan'**
  String iqamaAfterLine(String minutes);

  /// No description provided for @iqamaAt.
  ///
  /// In en, this message translates to:
  /// **'Iqama {time}'**
  String iqamaAt(String time);

  /// No description provided for @iqamaEarlierButton.
  ///
  /// In en, this message translates to:
  /// **'One minute less'**
  String get iqamaEarlierButton;

  /// No description provided for @iqamaLaterButton.
  ///
  /// In en, this message translates to:
  /// **'One minute more'**
  String get iqamaLaterButton;

  /// No description provided for @iqamaPrayerOff.
  ///
  /// In en, this message translates to:
  /// **'Off for this prayer'**
  String get iqamaPrayerOff;

  /// No description provided for @iqamaNoneOnFriday.
  ///
  /// In en, this message translates to:
  /// **'Today is Friday: no iqama notice, as the sermon follows the adhan'**
  String get iqamaNoneOnFriday;

  /// No description provided for @iqamaResetAll.
  ///
  /// In en, this message translates to:
  /// **'Put every prayer back to the usual'**
  String get iqamaResetAll;

  /// No description provided for @prayerSoonSoundSwitch.
  ///
  /// In en, this message translates to:
  /// **'Reminder sound'**
  String get prayerSoonSoundSwitch;

  /// No description provided for @prayerSoonSoundHint.
  ///
  /// In en, this message translates to:
  /// **'Turn it off for a silent reminder.'**
  String get prayerSoonSoundHint;

  /// No description provided for @prayerTuningSummaryPlace.
  ///
  /// In en, this message translates to:
  /// **'These are the times of {place}, worked out by {method}.'**
  String prayerTuningSummaryPlace(String place, String method);

  /// No description provided for @prayerTuningSummaryNone.
  ///
  /// In en, this message translates to:
  /// **'You have changed nothing: the times are as calculated. Change here what differs from the truth at your mosque or in your country.'**
  String get prayerTuningSummaryNone;

  /// No description provided for @prayerTuningSummaryChanged.
  ///
  /// In en, this message translates to:
  /// **'What you changed from the calculation:'**
  String get prayerTuningSummaryChanged;

  /// No description provided for @prayerTuningChipOffset.
  ///
  /// In en, this message translates to:
  /// **'{prayer}: {change}'**
  String prayerTuningChipOffset(String prayer, String change);

  /// No description provided for @prayerTuningChipDaylight.
  ///
  /// In en, this message translates to:
  /// **'Time: {value}'**
  String prayerTuningChipDaylight(String value);

  /// No description provided for @prayerTuningChipElevation.
  ///
  /// In en, this message translates to:
  /// **'Height: {metres}'**
  String prayerTuningChipElevation(String metres);

  /// No description provided for @prayerTuningChipHijri.
  ///
  /// In en, this message translates to:
  /// **'Hijri: {shift}'**
  String prayerTuningChipHijri(String shift);

  /// No description provided for @prayerTuningCalculated.
  ///
  /// In en, this message translates to:
  /// **'Calculated {time}'**
  String prayerTuningCalculated(String time);

  /// No description provided for @creditsAudioIqama.
  ///
  /// In en, this message translates to:
  /// **'The sound of the iqama notice, the phrase «قد قامت الصلاة» twice: from the iqama of the Isha prayer by Sheikh Majed Abbas at the Grand Mosque in Makkah, from a recording on archive.org (https://archive.org/details/IqamaMakkahIsha3111434SheikhMajedAbbas). The clip was trimmed and its volume set; the recitation is unchanged.'**
  String get creditsAudioIqama;

  /// No description provided for @creditsAudioNear.
  ///
  /// In en, this message translates to:
  /// **'The sound of the reminder «اقتربت صلاة …» (the prayer is near): clips from a copy on archive.org (https://archive.org/details/20260909_20260909_2244, «تنبيه قبل الصلاة») whose author is not known. They were trimmed and their volume set.'**
  String get creditsAudioNear;

  /// No description provided for @creditsAudioSunrise.
  ///
  /// In en, this message translates to:
  /// **'The birdsong at sunrise: a nightingale singing, «Nachtigall.ogg» by Membeth, CC0 (https://creativecommons.org/publicdomain/zero/1.0/), via Wikimedia Commons (https://commons.wikimedia.org/wiki/File:Nachtigall.ogg). One phrase of it, filtered, faded and its volume set.'**
  String get creditsAudioSunrise;

  /// No description provided for @creditsAudioAppSounds.
  ///
  /// In en, this message translates to:
  /// **'The counting sounds were made for this app, built by its own script from plain tones. There is no recording and no one else\'s sample in them.'**
  String get creditsAudioAppSounds;

  /// No description provided for @iqamaCardLabel.
  ///
  /// In en, this message translates to:
  /// **'The iqama'**
  String get iqamaCardLabel;

  /// No description provided for @iqamaIn.
  ///
  /// In en, this message translates to:
  /// **'in {time}'**
  String iqamaIn(String time);

  /// No description provided for @iqamaCardWhen.
  ///
  /// In en, this message translates to:
  /// **'Iqama at {time}'**
  String iqamaCardWhen(String time);

  /// No description provided for @iqamaCardSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{prayer} · iqama in {left}'**
  String iqamaCardSubtitle(String prayer, String left);

  /// iOS 26+: shown when the person refused the app's alarms (AlarmKit).
  ///
  /// In en, this message translates to:
  /// **'The app may not set alarms, so they come only as notices. Allow it in Settings, to ring as an alarm clock with Stop and Snooze, even on Silent.'**
  String get alarmClockOffIos;

  /// Reader's floating pill: the next prayer and the h:mm:ss left.
  ///
  /// In en, this message translates to:
  /// **'{prayer} in {left}'**
  String readerNextPrayerIn(String prayer, String left);

  /// Notice at sunrise, with birdsong: Fajr's time has ended.
  ///
  /// In en, this message translates to:
  /// **'The sun has risen'**
  String get sunriseTitle;

  /// No description provided for @sunriseBody.
  ///
  /// In en, this message translates to:
  /// **'Fajr\'s time has ended.'**
  String get sunriseBody;

  /// No description provided for @sunriseChannelName.
  ///
  /// In en, this message translates to:
  /// **'Sunrise'**
  String get sunriseChannelName;

  /// No description provided for @sunriseBirdsSwitch.
  ///
  /// In en, this message translates to:
  /// **'Birdsong at sunrise'**
  String get sunriseBirdsSwitch;

  /// No description provided for @sunriseBirdsHint.
  ///
  /// In en, this message translates to:
  /// **'A notice with birdsong when the sun rises and Fajr\'s time ends, while Fajr\'s alert is on.'**
  String get sunriseBirdsHint;

  /// No description provided for @toolsFeatures.
  ///
  /// In en, this message translates to:
  /// **'Features'**
  String get toolsFeatures;

  /// No description provided for @mosquesTitle.
  ///
  /// In en, this message translates to:
  /// **'Nearest mosque'**
  String get mosquesTitle;

  /// No description provided for @mosquesTileSubtitle.
  ///
  /// In en, this message translates to:
  /// **'The mosques near you, and the way to each'**
  String get mosquesTileSubtitle;

  /// No description provided for @mosquesKeywords.
  ///
  /// In en, this message translates to:
  /// **'mosque, mosques, masjid, near, nearby, map, directions, way, wudu, prayer room'**
  String get mosquesKeywords;

  /// No description provided for @qiblaKeywords.
  ///
  /// In en, this message translates to:
  /// **'qibla, compass, direction, kaaba, mecca'**
  String get qiblaKeywords;

  /// No description provided for @alarmsKeywords.
  ///
  /// In en, this message translates to:
  /// **'alarm, alarms, wake, wake up, prayer, fajr'**
  String get alarmsKeywords;

  /// No description provided for @prayerCalendarKeywords.
  ///
  /// In en, this message translates to:
  /// **'calendar, month, monthly, timetable, schedule, hijri, imsakiya, ramadan'**
  String get prayerCalendarKeywords;

  /// No description provided for @mosquesPrivacyNote.
  ///
  /// In en, this message translates to:
  /// **'To find mosques, your place, rounded to about 100 m, is sent to the free OpenStreetMap service, with nothing that says who you are.'**
  String get mosquesPrivacyNote;

  /// No description provided for @mosquesPrivacyNoteGoogle.
  ///
  /// In en, this message translates to:
  /// **'To find mosques, your place, rounded to about 100 m, is sent to OpenStreetMap and to Google Maps, with nothing that says who you are.\nOpening a mosque that Google Maps has also asks it what that mosque offers.'**
  String get mosquesPrivacyNoteGoogle;

  /// No description provided for @mosquesLoadError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t find the mosques'**
  String get mosquesLoadError;

  /// No description provided for @mosquesOffline.
  ///
  /// In en, this message translates to:
  /// **'Check your internet connection, then try again.'**
  String get mosquesOffline;

  /// No description provided for @mosquesServerBusy.
  ///
  /// In en, this message translates to:
  /// **'The map service is busy. Try again in a moment.'**
  String get mosquesServerBusy;

  /// No description provided for @mosquesNoneTitle.
  ///
  /// In en, this message translates to:
  /// **'No mosque on the map near you'**
  String get mosquesNoneTitle;

  /// No description provided for @mosquesNoneBody.
  ///
  /// In en, this message translates to:
  /// **'None within {distance}. If there is one near you, add it to the map.'**
  String mosquesNoneBody(String distance);

  /// No description provided for @mosquesAttribution.
  ///
  /// In en, this message translates to:
  /// **'Map data © OpenStreetMap contributors'**
  String get mosquesAttribution;

  /// No description provided for @mosqueFromSource.
  ///
  /// In en, this message translates to:
  /// **'From {source}'**
  String mosqueFromSource(String source);

  /// No description provided for @mosqueUnnamed.
  ///
  /// In en, this message translates to:
  /// **'Mosque'**
  String get mosqueUnnamed;

  /// No description provided for @mosqueDistanceMetres.
  ///
  /// In en, this message translates to:
  /// **'{distance} m'**
  String mosqueDistanceMetres(String distance);

  /// No description provided for @mosqueDistanceKm.
  ///
  /// In en, this message translates to:
  /// **'{distance} km'**
  String mosqueDistanceKm(String distance);

  /// No description provided for @mosqueAway.
  ///
  /// In en, this message translates to:
  /// **'{distance} away'**
  String mosqueAway(String distance);

  /// No description provided for @mosqueWalk.
  ///
  /// In en, this message translates to:
  /// **'Walking directions'**
  String get mosqueWalk;

  /// No description provided for @mosqueDrive.
  ///
  /// In en, this message translates to:
  /// **'Driving directions'**
  String get mosqueDrive;

  /// No description provided for @mosqueOnMap.
  ///
  /// In en, this message translates to:
  /// **'Open in a maps app'**
  String get mosqueOnMap;

  /// No description provided for @mosqueOnGoogleMaps.
  ///
  /// In en, this message translates to:
  /// **'Open in Google Maps'**
  String get mosqueOnGoogleMaps;

  /// No description provided for @mosqueAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add a missing mosque'**
  String get mosqueAddTitle;

  /// No description provided for @mosqueAddTileSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A mosque near you isn\'t listed? Add it to the map'**
  String get mosqueAddTileSubtitle;

  /// No description provided for @mosqueAddHint.
  ///
  /// In en, this message translates to:
  /// **'What you send goes as a public note, without your name, to OpenStreetMap\'s volunteers, who add it to the map; it shows here once they have.'**
  String get mosqueAddHint;

  /// No description provided for @mosqueAddNameHint.
  ///
  /// In en, this message translates to:
  /// **'The mosque\'s name'**
  String get mosqueAddNameHint;

  /// No description provided for @mosqueAddSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get mosqueAddSend;

  /// No description provided for @mosqueAddSent.
  ///
  /// In en, this message translates to:
  /// **'Sent, thank you. The mosque shows here once the volunteers add it.'**
  String get mosqueAddSent;

  /// No description provided for @mosqueAddFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t send it. You can add it on the map\'s website instead.'**
  String get mosqueAddFailed;

  /// No description provided for @mosqueAddOnWeb.
  ///
  /// In en, this message translates to:
  /// **'Open the map\'s website'**
  String get mosqueAddOnWeb;

  /// No description provided for @mosqueRadius.
  ///
  /// In en, this message translates to:
  /// **'Search radius'**
  String get mosqueRadius;

  /// No description provided for @mosqueRadiusAuto.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get mosqueRadiusAuto;

  /// No description provided for @mosqueRadiusAutoHint.
  ///
  /// In en, this message translates to:
  /// **'Starts at 500 m and widens until it finds 3 mosques'**
  String get mosqueRadiusAutoHint;

  /// No description provided for @mosqueNotesTitle.
  ///
  /// In en, this message translates to:
  /// **'Reports not yet on the map'**
  String get mosqueNotesTitle;

  /// No description provided for @mosqueNotesHint.
  ///
  /// In en, this message translates to:
  /// **'Public notes on the map about mosques here, which the volunteers have not added yet.'**
  String get mosqueNotesHint;

  /// No description provided for @mosqueNoteLine.
  ///
  /// In en, this message translates to:
  /// **'{distance} · {date}'**
  String mosqueNoteLine(String distance, String date);

  /// No description provided for @mosqueDetailsAdd.
  ///
  /// In en, this message translates to:
  /// **'Add details about this mosque'**
  String get mosqueDetailsAdd;

  /// No description provided for @mosqueDetailsHint.
  ///
  /// In en, this message translates to:
  /// **'The details go as a public note, without your name, to OpenStreetMap\'s volunteers, who add them to the map; they show here once they have.'**
  String get mosqueDetailsHint;

  /// No description provided for @mosqueNoDetails.
  ///
  /// In en, this message translates to:
  /// **'The map has no details about it yet. If you know it, add them.'**
  String get mosqueNoDetails;

  /// No description provided for @mosqueFacilityMissing.
  ///
  /// In en, this message translates to:
  /// **'{facility}: no'**
  String mosqueFacilityMissing(String facility);

  /// No description provided for @mosqueCapacity.
  ///
  /// In en, this message translates to:
  /// **'Holds {count} people'**
  String mosqueCapacity(String count);

  /// No description provided for @mosqueFacilitiesAsk.
  ///
  /// In en, this message translates to:
  /// **'What it has (optional)'**
  String get mosqueFacilitiesAsk;

  /// No description provided for @mosqueCommentHint.
  ///
  /// In en, this message translates to:
  /// **'Anything else (optional)'**
  String get mosqueCommentHint;

  /// No description provided for @mosqueFacilityWudu.
  ///
  /// In en, this message translates to:
  /// **'Place for wudu'**
  String get mosqueFacilityWudu;

  /// No description provided for @mosqueFacilityToilets.
  ///
  /// In en, this message translates to:
  /// **'Toilets'**
  String get mosqueFacilityToilets;

  /// No description provided for @mosqueFacilityDrinkingWater.
  ///
  /// In en, this message translates to:
  /// **'Drinking water'**
  String get mosqueFacilityDrinkingWater;

  /// No description provided for @mosqueFacilityWomen.
  ///
  /// In en, this message translates to:
  /// **'Women\'s prayer area'**
  String get mosqueFacilityWomen;

  /// No description provided for @mosqueFacilityWheelchair.
  ///
  /// In en, this message translates to:
  /// **'Wheelchair access'**
  String get mosqueFacilityWheelchair;

  /// No description provided for @mosqueFacilityParking.
  ///
  /// In en, this message translates to:
  /// **'Parking'**
  String get mosqueFacilityParking;

  /// No description provided for @mosqueFacilityFriday.
  ///
  /// In en, this message translates to:
  /// **'Friday prayer'**
  String get mosqueFacilityFriday;

  /// No description provided for @mosqueAddPinHint.
  ///
  /// In en, this message translates to:
  /// **'Move the map until the pin is on the mosque'**
  String get mosqueAddPinHint;

  /// No description provided for @mosquesWithin.
  ///
  /// In en, this message translates to:
  /// **'Within {distance}'**
  String mosquesWithin(String distance);

  /// No description provided for @mosquesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No mosques} =1{1 mosque} other{{formatted} mosques}}'**
  String mosquesCount(int count, String formatted);

  /// No description provided for @mosqueMyLocation.
  ///
  /// In en, this message translates to:
  /// **'My location'**
  String get mosqueMyLocation;

  /// No description provided for @mosqueLocationFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read your location. Move the map by hand instead.'**
  String get mosqueLocationFailed;

  /// No description provided for @mosqueMapExpand.
  ///
  /// In en, this message translates to:
  /// **'Open the map full screen'**
  String get mosqueMapExpand;

  /// No description provided for @mosqueMapTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose the place'**
  String get mosqueMapTitle;

  /// No description provided for @mosqueMapConfirm.
  ///
  /// In en, this message translates to:
  /// **'Use this place'**
  String get mosqueMapConfirm;

  /// No description provided for @mosquesPlaceApart.
  ///
  /// In en, this message translates to:
  /// **'This place is only for finding mosques. Your adhan times have not changed.'**
  String get mosquesPlaceApart;

  /// No description provided for @mosquesPrayerPlace.
  ///
  /// In en, this message translates to:
  /// **'Change the adhan place in Prayer times'**
  String get mosquesPrayerPlace;

  /// No description provided for @mosquesNoPlaceTitle.
  ///
  /// In en, this message translates to:
  /// **'Find the nearest mosque'**
  String get mosquesNoPlaceTitle;

  /// No description provided for @mosquesNoPlaceBody.
  ///
  /// In en, this message translates to:
  /// **'Choose where to look: where you are now, or a place on the map. Your adhan times do not change.'**
  String get mosquesNoPlaceBody;

  /// No description provided for @mosquePlaceTitle.
  ///
  /// In en, this message translates to:
  /// **'Search around another place'**
  String get mosquePlaceTitle;

  /// No description provided for @mosquePlaceHint.
  ///
  /// In en, this message translates to:
  /// **'Move the map until the tip of the pin points at where to search'**
  String get mosquePlaceHint;

  /// No description provided for @mosquePlaceNote.
  ///
  /// In en, this message translates to:
  /// **'Only for finding mosques. The place of your prayer times stays as it is.'**
  String get mosquePlaceNote;

  /// No description provided for @mosquePlaceSearch.
  ///
  /// In en, this message translates to:
  /// **'Find mosques here'**
  String get mosquePlaceSearch;

  /// No description provided for @mosqueAddNameLabel.
  ///
  /// In en, this message translates to:
  /// **'The mosque\'s name'**
  String get mosqueAddNameLabel;

  /// No description provided for @mosqueCommentLabel.
  ///
  /// In en, this message translates to:
  /// **'A word for the volunteers'**
  String get mosqueCommentLabel;

  /// No description provided for @mosqueAbout.
  ///
  /// In en, this message translates to:
  /// **'About the mosque'**
  String get mosqueAbout;

  /// No description provided for @mosquePhoto.
  ///
  /// In en, this message translates to:
  /// **'A photo of {name}'**
  String mosquePhoto(String name);

  /// No description provided for @mosquePhotoCommons.
  ///
  /// In en, this message translates to:
  /// **'Photo from Wikimedia Commons: its author and licence'**
  String get mosquePhotoCommons;

  /// No description provided for @mosquePhotoPanoramax.
  ///
  /// In en, this message translates to:
  /// **'Photo from Panoramax: its author and licence'**
  String get mosquePhotoPanoramax;

  /// No description provided for @recitationChannelName.
  ///
  /// In en, this message translates to:
  /// **'Quran recitation'**
  String get recitationChannelName;

  /// No description provided for @recitationControlPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get recitationControlPrevious;

  /// No description provided for @recitationControlNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get recitationControlNext;

  /// Shown in the media notification while a sleep timer of minutes runs.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min left'**
  String recitationSleepMinutesLeft(String minutes);

  /// No description provided for @recitationSleepEndOfSurah.
  ///
  /// In en, this message translates to:
  /// **'Until the end of the surah'**
  String get recitationSleepEndOfSurah;

  /// No description provided for @recitationSleepEndOfJuz.
  ///
  /// In en, this message translates to:
  /// **'Until the end of the juz'**
  String get recitationSleepEndOfJuz;

  /// No description provided for @listenToolsTitle.
  ///
  /// In en, this message translates to:
  /// **'Listen to the Quran'**
  String get listenToolsTitle;

  /// No description provided for @listenToolsTileSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A surah, an ayah or a passage, in the voice you choose'**
  String get listenToolsTileSubtitle;

  /// No description provided for @listenToolsKeywords.
  ///
  /// In en, this message translates to:
  /// **'listen, listening, recitation, recite, reciter, audio, sound, quran, surah, car, sleep'**
  String get listenToolsKeywords;

  /// No description provided for @listenRangeAyah.
  ///
  /// In en, this message translates to:
  /// **'Ayah {number}'**
  String listenRangeAyah(String number);

  /// No description provided for @listenRangeAyahs.
  ///
  /// In en, this message translates to:
  /// **'Ayahs {from}–{to}'**
  String listenRangeAyahs(String from, String to);

  /// No description provided for @listenOnce.
  ///
  /// In en, this message translates to:
  /// **'Once'**
  String get listenOnce;

  /// No description provided for @listenRepeatAyah.
  ///
  /// In en, this message translates to:
  /// **'Repeat each ayah'**
  String get listenRepeatAyah;

  /// No description provided for @listenRepeatPassage.
  ///
  /// In en, this message translates to:
  /// **'Repeat the passage'**
  String get listenRepeatPassage;

  /// No description provided for @listenSpeed.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get listenSpeed;

  /// No description provided for @listenPassage.
  ///
  /// In en, this message translates to:
  /// **'Passage'**
  String get listenPassage;

  /// No description provided for @listenPassageLabel.
  ///
  /// In en, this message translates to:
  /// **'Play a passage: choose the first and last ayah'**
  String get listenPassageLabel;

  /// No description provided for @listenRepeatForeverMark.
  ///
  /// In en, this message translates to:
  /// **'∞'**
  String get listenRepeatForeverMark;

  /// No description provided for @listenRangeHafsNote.
  ///
  /// In en, this message translates to:
  /// **'The numbers here follow the Hafs numbering.'**
  String get listenRangeHafsNote;

  /// No description provided for @playerTotalEstimated.
  ///
  /// In en, this message translates to:
  /// **'About {time}'**
  String playerTotalEstimated(String time);

  /// No description provided for @listenSpanTitle.
  ///
  /// In en, this message translates to:
  /// **'Play a passage'**
  String get listenSpanTitle;

  /// No description provided for @listenSpanFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get listenSpanFrom;

  /// No description provided for @listenSpanTo.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get listenSpanTo;

  /// No description provided for @listenSpanSurahLabel.
  ///
  /// In en, this message translates to:
  /// **'{which}: choose the surah, now {name}'**
  String listenSpanSurahLabel(String which, String name);

  /// No description provided for @listenSpanPickSurah.
  ///
  /// In en, this message translates to:
  /// **'Choose a surah'**
  String get listenSpanPickSurah;

  /// No description provided for @listenSpanFromTo.
  ///
  /// In en, this message translates to:
  /// **'From {fromName} {fromAyah} to {toName} {toAyah}'**
  String listenSpanFromTo(
    String fromName,
    String fromAyah,
    String toName,
    String toAyah,
  );

  /// No description provided for @listenSpanAddToPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Add to a playlist'**
  String get listenSpanAddToPlaylist;

  /// No description provided for @listenCarResume.
  ///
  /// In en, this message translates to:
  /// **'Continue where you stopped'**
  String get listenCarResume;

  /// No description provided for @listenCarStart.
  ///
  /// In en, this message translates to:
  /// **'Start from Al-Fatiha'**
  String get listenCarStart;

  /// No description provided for @listenCarBack.
  ///
  /// In en, this message translates to:
  /// **'−{seconds} s'**
  String listenCarBack(String seconds);

  /// No description provided for @listenCarForward.
  ///
  /// In en, this message translates to:
  /// **'+{seconds} s'**
  String listenCarForward(String seconds);

  /// No description provided for @listenCarBackSpoken.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Back {seconds} second} other{Back {seconds} seconds}}'**
  String listenCarBackSpoken(int count, String seconds);

  /// No description provided for @listenCarForwardSpoken.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Forward {seconds} second} other{Forward {seconds} seconds}}'**
  String listenCarForwardSpoken(int count, String seconds);

  /// No description provided for @listenCarExit.
  ///
  /// In en, this message translates to:
  /// **'Leave car mode'**
  String get listenCarExit;

  /// No description provided for @listenModeCar.
  ///
  /// In en, this message translates to:
  /// **'Car'**
  String get listenModeCar;

  /// No description provided for @listenModeSleep.
  ///
  /// In en, this message translates to:
  /// **'Sleep'**
  String get listenModeSleep;

  /// No description provided for @listenModeCarLabel.
  ///
  /// In en, this message translates to:
  /// **'Car mode: big controls for driving'**
  String get listenModeCarLabel;

  /// No description provided for @listenModeSleepLabel.
  ///
  /// In en, this message translates to:
  /// **'Sleep: play and set a timer'**
  String get listenModeSleepLabel;

  /// No description provided for @listenContinueTitle.
  ///
  /// In en, this message translates to:
  /// **'Continue where you stopped'**
  String get listenContinueTitle;

  /// No description provided for @listenNowPlaying.
  ///
  /// In en, this message translates to:
  /// **'Playing now'**
  String get listenNowPlaying;

  /// No description provided for @listenPlace.
  ///
  /// In en, this message translates to:
  /// **'{surah} · ayah {ayah}'**
  String listenPlace(String surah, String ayah);

  /// No description provided for @listenResume.
  ///
  /// In en, this message translates to:
  /// **'Continue listening'**
  String get listenResume;

  /// No description provided for @listenResumeLabel.
  ///
  /// In en, this message translates to:
  /// **'Continue listening: {place}'**
  String listenResumeLabel(String place);

  /// No description provided for @listenInvite.
  ///
  /// In en, this message translates to:
  /// **'Pick something to hear, and your place will be kept here.'**
  String get listenInvite;

  /// No description provided for @listenReadingLabel.
  ///
  /// In en, this message translates to:
  /// **'Reading and reciter: {reading}, {reciter}. Tap to change'**
  String listenReadingLabel(String reading, String reciter);

  /// No description provided for @listenQuickTitle.
  ///
  /// In en, this message translates to:
  /// **'Quick start'**
  String get listenQuickTitle;

  /// No description provided for @listenQuickBeginning.
  ///
  /// In en, this message translates to:
  /// **'From the beginning'**
  String get listenQuickBeginning;

  /// No description provided for @listenQuickSurah.
  ///
  /// In en, this message translates to:
  /// **'Surah {name}'**
  String listenQuickSurah(String name);

  /// No description provided for @listenQuickKursi.
  ///
  /// In en, this message translates to:
  /// **'Ayat al-Kursi'**
  String get listenQuickKursi;

  /// No description provided for @listenQuickLabel.
  ///
  /// In en, this message translates to:
  /// **'Listen now: {what}'**
  String listenQuickLabel(String what);

  /// No description provided for @listenSurahsTitle.
  ///
  /// In en, this message translates to:
  /// **'Surahs'**
  String get listenSurahsTitle;

  /// No description provided for @listenSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search for a surah'**
  String get listenSearchHint;

  /// No description provided for @listenNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No surah has this name.'**
  String get listenNoMatch;

  /// No description provided for @listenSavedFull.
  ///
  /// In en, this message translates to:
  /// **'Saved on this phone'**
  String get listenSavedFull;

  /// No description provided for @listenSavedPartial.
  ///
  /// In en, this message translates to:
  /// **'Partly saved'**
  String get listenSavedPartial;

  /// No description provided for @listenPlaySurah.
  ///
  /// In en, this message translates to:
  /// **'Listen to {name}'**
  String listenPlaySurah(String name);

  /// No description provided for @listenFromAyah.
  ///
  /// In en, this message translates to:
  /// **'Play a passage…'**
  String get listenFromAyah;

  /// No description provided for @listenFromAyahPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous ayah number'**
  String get listenFromAyahPrevious;

  /// No description provided for @listenFromAyahNext.
  ///
  /// In en, this message translates to:
  /// **'Next ayah number'**
  String get listenFromAyahNext;

  /// No description provided for @listenStorage.
  ///
  /// In en, this message translates to:
  /// **'What you listen to is kept on this phone, so it plays again without a connection.'**
  String get listenStorage;

  /// No description provided for @recBarListen.
  ///
  /// In en, this message translates to:
  /// **'Listen'**
  String get recBarListen;

  /// No description provided for @recBarAyahOnly.
  ///
  /// In en, this message translates to:
  /// **'This ayah'**
  String get recBarAyahOnly;

  /// No description provided for @recBarToEnd.
  ///
  /// In en, this message translates to:
  /// **'To the end'**
  String get recBarToEnd;

  /// No description provided for @recBarModeLabel.
  ///
  /// In en, this message translates to:
  /// **'What to play'**
  String get recBarModeLabel;

  /// No description provided for @recBarReciterTooltip.
  ///
  /// In en, this message translates to:
  /// **'Change reciter'**
  String get recBarReciterTooltip;

  /// No description provided for @recBarReciterLabel.
  ///
  /// In en, this message translates to:
  /// **'Reciter: {name}'**
  String recBarReciterLabel(String name);

  /// No description provided for @recBarPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get recBarPlay;

  /// No description provided for @recBarPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get recBarPause;

  /// No description provided for @recBarNext.
  ///
  /// In en, this message translates to:
  /// **'Next ayah'**
  String get recBarNext;

  /// No description provided for @recBarPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous ayah'**
  String get recBarPrevious;

  /// No description provided for @recBarStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get recBarStop;

  /// No description provided for @recBarLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get recBarLoading;

  /// No description provided for @recBarProgress.
  ///
  /// In en, this message translates to:
  /// **'Progress of this ayah'**
  String get recBarProgress;

  /// No description provided for @recBarRepeatTooltip.
  ///
  /// In en, this message translates to:
  /// **'Repeat each ayah'**
  String get recBarRepeatTooltip;

  /// No description provided for @recBarRepeatLabel.
  ///
  /// In en, this message translates to:
  /// **'Repeat each ayah: {times}'**
  String recBarRepeatLabel(String times);

  /// No description provided for @recBarRepeatTimes.
  ///
  /// In en, this message translates to:
  /// **'×{times}'**
  String recBarRepeatTimes(String times);

  /// No description provided for @recBarRepeatForever.
  ///
  /// In en, this message translates to:
  /// **'Without end'**
  String get recBarRepeatForever;

  /// No description provided for @recBarSpeedTooltip.
  ///
  /// In en, this message translates to:
  /// **'Playback speed'**
  String get recBarSpeedTooltip;

  /// No description provided for @recBarSpeedLabel.
  ///
  /// In en, this message translates to:
  /// **'Speed: {speed}'**
  String recBarSpeedLabel(String speed);

  /// No description provided for @recBarSpeedValue.
  ///
  /// In en, this message translates to:
  /// **'×{speed}'**
  String recBarSpeedValue(String speed);

  /// No description provided for @recBarErrorOffline.
  ///
  /// In en, this message translates to:
  /// **'No connection, this ayah is not saved'**
  String get recBarErrorOffline;

  /// No description provided for @recBarErrorNotFound.
  ///
  /// In en, this message translates to:
  /// **'This recording is not available for this reciter'**
  String get recBarErrorNotFound;

  /// No description provided for @recBarErrorBusy.
  ///
  /// In en, this message translates to:
  /// **'The server is busy, try again in a moment'**
  String get recBarErrorBusy;

  /// No description provided for @recBarErrorOther.
  ///
  /// In en, this message translates to:
  /// **'This ayah could not be played'**
  String get recBarErrorOther;

  /// No description provided for @recBarRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get recBarRetry;

  /// No description provided for @playerOpen.
  ///
  /// In en, this message translates to:
  /// **'Open the player'**
  String get playerOpen;

  /// No description provided for @playerSleep.
  ///
  /// In en, this message translates to:
  /// **'Sleep timer'**
  String get playerSleep;

  /// No description provided for @playerSleepSet.
  ///
  /// In en, this message translates to:
  /// **'Sleep timer: {what}'**
  String playerSleepSet(String what);

  /// No description provided for @playerSleepMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} minutes'**
  String playerSleepMinutes(String minutes);

  /// No description provided for @playerSleepEndOfSurah.
  ///
  /// In en, this message translates to:
  /// **'Until the end of the surah'**
  String get playerSleepEndOfSurah;

  /// No description provided for @playerSleepEndOfJuz.
  ///
  /// In en, this message translates to:
  /// **'Until the end of the juz'**
  String get playerSleepEndOfJuz;

  /// No description provided for @playerSleepRemaining.
  ///
  /// In en, this message translates to:
  /// **'Stops in {time}'**
  String playerSleepRemaining(String time);

  /// No description provided for @playerSleepStopsAt.
  ///
  /// In en, this message translates to:
  /// **'Stops at {time}'**
  String playerSleepStopsAt(String time);

  /// No description provided for @playerSleepStopsAbout.
  ///
  /// In en, this message translates to:
  /// **'Stops about {time}'**
  String playerSleepStopsAbout(String time);

  /// No description provided for @playerSleepLastAyah.
  ///
  /// In en, this message translates to:
  /// **'Stops after this ayah'**
  String get playerSleepLastAyah;

  /// No description provided for @playerSleepExtend.
  ///
  /// In en, this message translates to:
  /// **'+{minutes} minutes'**
  String playerSleepExtend(String minutes);

  /// No description provided for @playerSleepCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel the timer'**
  String get playerSleepCancel;

  /// No description provided for @playerSleepScreen.
  ///
  /// In en, this message translates to:
  /// **'Sleep screen'**
  String get playerSleepScreen;

  /// No description provided for @playerSleepChipSurah.
  ///
  /// In en, this message translates to:
  /// **'End of surah'**
  String get playerSleepChipSurah;

  /// No description provided for @playerSleepChipJuz.
  ///
  /// In en, this message translates to:
  /// **'End of juz'**
  String get playerSleepChipJuz;

  /// No description provided for @playerSleepStop.
  ///
  /// In en, this message translates to:
  /// **'Stop the timer'**
  String get playerSleepStop;

  /// No description provided for @playerSleepTapHint.
  ///
  /// In en, this message translates to:
  /// **'Tap anywhere to show the controls'**
  String get playerSleepTapHint;

  /// No description provided for @playerQueue.
  ///
  /// In en, this message translates to:
  /// **'Playlist'**
  String get playerQueue;

  /// No description provided for @playerAyahOf.
  ///
  /// In en, this message translates to:
  /// **'Ayah {number} of {count}'**
  String playerAyahOf(String number, String count);

  /// No description provided for @playerQueueAyahs.
  ///
  /// In en, this message translates to:
  /// **'Ayahs'**
  String get playerQueueAyahs;

  /// No description provided for @playerQueueHideAyahs.
  ///
  /// In en, this message translates to:
  /// **'Hide the ayahs'**
  String get playerQueueHideAyahs;

  /// No description provided for @playerQueueNext.
  ///
  /// In en, this message translates to:
  /// **'Then {surah}'**
  String playerQueueNext(String surah);

  /// No description provided for @playerSleepStops.
  ///
  /// In en, this message translates to:
  /// **'Stops'**
  String get playerSleepStops;

  /// No description provided for @playerQueueCurrent.
  ///
  /// In en, this message translates to:
  /// **'Playing now'**
  String get playerQueueCurrent;

  /// No description provided for @playerQueueJump.
  ///
  /// In en, this message translates to:
  /// **'Play {title}'**
  String playerQueueJump(String title);

  /// No description provided for @playerPlaylistName.
  ///
  /// In en, this message translates to:
  /// **'Playlist: {name}'**
  String playerPlaylistName(String name);

  /// No description provided for @playerSeek.
  ///
  /// In en, this message translates to:
  /// **'Place in the surah'**
  String get playerSeek;

  /// No description provided for @playerSeekValue.
  ///
  /// In en, this message translates to:
  /// **'{position} of {total}'**
  String playerSeekValue(String position, String total);

  /// No description provided for @playerTimeUnknown.
  ///
  /// In en, this message translates to:
  /// **'--:--'**
  String get playerTimeUnknown;

  /// No description provided for @recPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Reciter'**
  String get recPickerTitle;

  /// No description provided for @recPickerReadings.
  ///
  /// In en, this message translates to:
  /// **'Reading'**
  String get recPickerReadings;

  /// No description provided for @recPickerAudioOnly.
  ///
  /// In en, this message translates to:
  /// **'The reading here is for the sound only, the Mushaf stays as it is'**
  String get recPickerAudioOnly;

  /// No description provided for @recPickerSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search for a reciter'**
  String get recPickerSearchHint;

  /// No description provided for @recPickerNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No reciter has this name.'**
  String get recPickerNoMatch;

  /// No description provided for @recPickerFavourites.
  ///
  /// In en, this message translates to:
  /// **'Favourites'**
  String get recPickerFavourites;

  /// No description provided for @recPickerAll.
  ///
  /// In en, this message translates to:
  /// **'All reciters, most listened to first'**
  String get recPickerAll;

  /// No description provided for @recPickerStyles.
  ///
  /// In en, this message translates to:
  /// **'Choose how it is recited'**
  String get recPickerStyles;

  /// No description provided for @recPickerAddFavourite.
  ///
  /// In en, this message translates to:
  /// **'Add {name} to favourites'**
  String recPickerAddFavourite(String name);

  /// No description provided for @recPickerRemoveFavourite.
  ///
  /// In en, this message translates to:
  /// **'Remove {name} from favourites'**
  String recPickerRemoveFavourite(String name);

  /// No description provided for @recStyleMurattal.
  ///
  /// In en, this message translates to:
  /// **'Murattal'**
  String get recStyleMurattal;

  /// No description provided for @recStyleMujawwad.
  ///
  /// In en, this message translates to:
  /// **'Mujawwad'**
  String get recStyleMujawwad;

  /// No description provided for @recStyleMuallim.
  ///
  /// In en, this message translates to:
  /// **'Teacher, with a pause to repeat'**
  String get recStyleMuallim;

  /// No description provided for @recStyleMuallimChildren.
  ///
  /// In en, this message translates to:
  /// **'Teacher, children repeating'**
  String get recStyleMuallimChildren;

  /// No description provided for @playlistPauseNamed.
  ///
  /// In en, this message translates to:
  /// **'Pause {name}'**
  String playlistPauseNamed(String name);

  /// No description provided for @playlistFromStart.
  ///
  /// In en, this message translates to:
  /// **'From the start'**
  String get playlistFromStart;

  /// No description provided for @playlistLeftAt.
  ///
  /// In en, this message translates to:
  /// **'You stopped at {place}'**
  String playlistLeftAt(String place);

  /// No description provided for @playlistResume.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get playlistResume;

  /// No description provided for @playlistLength.
  ///
  /// In en, this message translates to:
  /// **'{time} long'**
  String playlistLength(String time);

  /// No description provided for @playlistPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get playlistPaused;

  /// No description provided for @playlistOpenNamed.
  ///
  /// In en, this message translates to:
  /// **'Open the playlist {name}'**
  String playlistOpenNamed(String name);

  /// No description provided for @playlistEntryOf.
  ///
  /// In en, this message translates to:
  /// **'Passage {at} of {count}'**
  String playlistEntryOf(String at, String count);

  /// No description provided for @playlistWholeLength.
  ///
  /// In en, this message translates to:
  /// **'The whole list: {time}'**
  String playlistWholeLength(String time);

  /// No description provided for @playlistRepeatValue.
  ///
  /// In en, this message translates to:
  /// **'Repeat the list: {value}'**
  String playlistRepeatValue(String value);

  /// No description provided for @playlistCopyEntry.
  ///
  /// In en, this message translates to:
  /// **'Copy to another playlist'**
  String get playlistCopyEntry;

  /// No description provided for @playlistHolds.
  ///
  /// In en, this message translates to:
  /// **'Already in it'**
  String get playlistHolds;

  /// No description provided for @playlistIn.
  ///
  /// In en, this message translates to:
  /// **'In {names}'**
  String playlistIn(String names);

  /// No description provided for @playlistInMore.
  ///
  /// In en, this message translates to:
  /// **'In {names} and {count} more'**
  String playlistInMore(String names, String count);

  /// No description provided for @playlistsTitle.
  ///
  /// In en, this message translates to:
  /// **'My playlists'**
  String get playlistsTitle;

  /// No description provided for @playlistNew.
  ///
  /// In en, this message translates to:
  /// **'New playlist'**
  String get playlistNew;

  /// No description provided for @playlistNewTitle.
  ///
  /// In en, this message translates to:
  /// **'Name the playlist'**
  String get playlistNewTitle;

  /// No description provided for @playlistNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get playlistNameLabel;

  /// No description provided for @playlistCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get playlistCreate;

  /// No description provided for @playlistSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get playlistSave;

  /// No description provided for @playlistCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get playlistCancel;

  /// No description provided for @playlistRenameTitle.
  ///
  /// In en, this message translates to:
  /// **'Rename the playlist'**
  String get playlistRenameTitle;

  /// No description provided for @playlistSeeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get playlistSeeAll;

  /// No description provided for @playlistEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Make a list of what you listen to'**
  String get playlistEmptyTitle;

  /// No description provided for @playlistEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Gather passages from any surah and play them in one go.'**
  String get playlistEmptyMessage;

  /// No description provided for @playlistPassages.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Empty} =1{1 passage} other{{formatted} passages}}'**
  String playlistPassages(int count, String formatted);

  /// No description provided for @playlistPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get playlistPlay;

  /// No description provided for @playlistPlayNamed.
  ///
  /// In en, this message translates to:
  /// **'Play {name}'**
  String playlistPlayNamed(String name);

  /// No description provided for @playlistShuffle.
  ///
  /// In en, this message translates to:
  /// **'Shuffle'**
  String get playlistShuffle;

  /// No description provided for @playlistRepeatTitle.
  ///
  /// In en, this message translates to:
  /// **'Repeat the list'**
  String get playlistRepeatTitle;

  /// No description provided for @playlistRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get playlistRename;

  /// No description provided for @playlistDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get playlistDelete;

  /// No description provided for @playlistDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete “{name}”?'**
  String playlistDeleteTitle(String name);

  /// No description provided for @playlistDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'The list is removed from your phone. The Quran is not touched.'**
  String get playlistDeleteMessage;

  /// No description provided for @playlistMore.
  ///
  /// In en, this message translates to:
  /// **'More about {name}'**
  String playlistMore(String name);

  /// No description provided for @playlistRangeOne.
  ///
  /// In en, this message translates to:
  /// **'{surah} {ayah}'**
  String playlistRangeOne(String surah, String ayah);

  /// No description provided for @playlistRangeSame.
  ///
  /// In en, this message translates to:
  /// **'{surah} {from}–{to}'**
  String playlistRangeSame(String surah, String from, String to);

  /// No description provided for @playlistRangeCross.
  ///
  /// In en, this message translates to:
  /// **'{fromSurah} {fromAyah} → {toSurah} {toAyah}'**
  String playlistRangeCross(
    String fromSurah,
    String fromAyah,
    String toSurah,
    String toAyah,
  );

  /// No description provided for @playlistCurrentReciter.
  ///
  /// In en, this message translates to:
  /// **'Current reciter'**
  String get playlistCurrentReciter;

  /// No description provided for @playlistPlayFrom.
  ///
  /// In en, this message translates to:
  /// **'Play from {name}'**
  String playlistPlayFrom(String name);

  /// No description provided for @playlistChangeReciter.
  ///
  /// In en, this message translates to:
  /// **'Change reciter'**
  String get playlistChangeReciter;

  /// No description provided for @playlistReciterTitle.
  ///
  /// In en, this message translates to:
  /// **'Reciter of this passage'**
  String get playlistReciterTitle;

  /// No description provided for @playlistRemoveEntry.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get playlistRemoveEntry;

  /// No description provided for @playlistEntryRemoved.
  ///
  /// In en, this message translates to:
  /// **'Passage removed'**
  String get playlistEntryRemoved;

  /// No description provided for @playlistMoveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get playlistMoveUp;

  /// No description provided for @playlistMoveDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get playlistMoveDown;

  /// No description provided for @playlistDragHandle.
  ///
  /// In en, this message translates to:
  /// **'Hold and drag to reorder'**
  String get playlistDragHandle;

  /// No description provided for @playlistAddPassage.
  ///
  /// In en, this message translates to:
  /// **'Add a passage'**
  String get playlistAddPassage;

  /// No description provided for @playlistDetailEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No passages yet'**
  String get playlistDetailEmptyTitle;

  /// No description provided for @playlistDetailEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Add a passage to start listening.'**
  String get playlistDetailEmptyMessage;

  /// No description provided for @playlistNotFound.
  ///
  /// In en, this message translates to:
  /// **'This playlist no longer exists'**
  String get playlistNotFound;

  /// No description provided for @playlistAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add to a playlist'**
  String get playlistAddTitle;

  /// No description provided for @playlistFull.
  ///
  /// In en, this message translates to:
  /// **'This list is full'**
  String get playlistFull;

  /// No description provided for @playlistLoadError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your playlists'**
  String get playlistLoadError;

  /// No description provided for @playlistFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the change'**
  String get playlistFailed;

  /// No description provided for @playlistDefaultPrefix.
  ///
  /// In en, this message translates to:
  /// **'Playlist'**
  String get playlistDefaultPrefix;

  /// No description provided for @recStorageTitle.
  ///
  /// In en, this message translates to:
  /// **'Recitation storage'**
  String get recStorageTitle;

  /// No description provided for @recStorageTileSubtitle.
  ///
  /// In en, this message translates to:
  /// **'What is saved on your phone and the space it takes'**
  String get recStorageTileSubtitle;

  /// No description provided for @recStorageLink.
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get recStorageLink;

  /// No description provided for @recStorageTotalLabel.
  ///
  /// In en, this message translates to:
  /// **'Space used by recitation'**
  String get recStorageTotalLabel;

  /// No description provided for @recStorageKb.
  ///
  /// In en, this message translates to:
  /// **'{n} KB'**
  String recStorageKb(String n);

  /// No description provided for @recStorageMb.
  ///
  /// In en, this message translates to:
  /// **'{n} MB'**
  String recStorageMb(String n);

  /// No description provided for @recStorageGb.
  ///
  /// In en, this message translates to:
  /// **'{n} GB'**
  String recStorageGb(String n);

  /// No description provided for @recStorageAgoNow.
  ///
  /// In en, this message translates to:
  /// **'just now'**
  String get recStorageAgoNow;

  /// No description provided for @recStorageAgoMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 minute ago} other{{formatted} minutes ago}}'**
  String recStorageAgoMinutes(int count, String formatted);

  /// No description provided for @recStorageAgoHours.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 hour ago} other{{formatted} hours ago}}'**
  String recStorageAgoHours(int count, String formatted);

  /// No description provided for @recStorageAgoDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day ago} other{{formatted} days ago}}'**
  String recStorageAgoDays(int count, String formatted);

  /// No description provided for @recStorageAgoMonths.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 month ago} other{{formatted} months ago}}'**
  String recStorageAgoMonths(int count, String formatted);

  /// No description provided for @basmalaName.
  ///
  /// In en, this message translates to:
  /// **'Basmala'**
  String get basmalaName;

  /// No description provided for @istiadhaName.
  ///
  /// In en, this message translates to:
  /// **'Isti\'adha'**
  String get istiadhaName;

  /// No description provided for @recStorageSurahWhole.
  ///
  /// In en, this message translates to:
  /// **'The whole surah, one recording'**
  String get recStorageSurahWhole;

  /// No description provided for @recStorageEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No recitation saved yet'**
  String get recStorageEmptyTitle;

  /// No description provided for @recStorageEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Each ayah is saved automatically when you listen to it.'**
  String get recStorageEmptyMessage;

  /// No description provided for @recStorageError.
  ///
  /// In en, this message translates to:
  /// **'Could not read what is saved'**
  String get recStorageError;

  /// No description provided for @recStorageLimitTitle.
  ///
  /// In en, this message translates to:
  /// **'Space limit'**
  String get recStorageLimitTitle;

  /// No description provided for @recStorageLimitHint.
  ///
  /// In en, this message translates to:
  /// **'When it is reached, what you listened to longest ago goes first. The current reciter stays. Downloads are never removed and do not count.'**
  String get recStorageLimitHint;

  /// No description provided for @recStorageCapNone.
  ///
  /// In en, this message translates to:
  /// **'No limit'**
  String get recStorageCapNone;

  /// No description provided for @recKeepShort.
  ///
  /// In en, this message translates to:
  /// **'Auto-save'**
  String get recKeepShort;

  /// No description provided for @recKeepTitle.
  ///
  /// In en, this message translates to:
  /// **'Keep what I listen to'**
  String get recKeepTitle;

  /// No description provided for @recKeepOn.
  ///
  /// In en, this message translates to:
  /// **'It stays on the phone, to play again with no internet'**
  String get recKeepOn;

  /// No description provided for @recKeepOff.
  ///
  /// In en, this message translates to:
  /// **'Listening online only: nothing new is kept'**
  String get recKeepOff;

  /// No description provided for @recKeepOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Stop keeping what you listen to?'**
  String get recKeepOffTitle;

  /// No description provided for @recKeepOffMessage.
  ///
  /// In en, this message translates to:
  /// **'Nothing new will be kept, so every listen will need the internet and use your data.'**
  String get recKeepOffMessage;

  /// No description provided for @recKeepOffStays.
  ///
  /// In en, this message translates to:
  /// **'What is kept already, and your downloads, stay as they are.'**
  String get recKeepOffStays;

  /// No description provided for @recKeepOffConfirm.
  ///
  /// In en, this message translates to:
  /// **'Stop keeping'**
  String get recKeepOffConfirm;

  /// No description provided for @recHeardHintOff.
  ///
  /// In en, this message translates to:
  /// **'{size} · from earlier listening, nothing is added'**
  String recHeardHintOff(String size);

  /// No description provided for @recHeardTitle.
  ///
  /// In en, this message translates to:
  /// **'Kept from listening'**
  String get recHeardTitle;

  /// No description provided for @recHeardHint.
  ///
  /// In en, this message translates to:
  /// **'{size} · kept on its own, to play again with no internet'**
  String recHeardHint(String size);

  /// No description provided for @recHeardClearTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete what was kept from listening?'**
  String get recHeardClearTitle;

  /// No description provided for @recHeardClearMessage.
  ///
  /// In en, this message translates to:
  /// **'It is fetched again when you listen. Downloads stay.'**
  String get recHeardClearMessage;

  /// No description provided for @recHeardPart.
  ///
  /// In en, this message translates to:
  /// **'Kept from {from} to {to}'**
  String recHeardPart(String from, String to);

  /// No description provided for @recHeardAyahs.
  ///
  /// In en, this message translates to:
  /// **'Ayah {from} to ayah {to}'**
  String recHeardAyahs(String from, String to);

  /// No description provided for @recHeardOneAyah.
  ///
  /// In en, this message translates to:
  /// **'Ayah {ayah}'**
  String recHeardOneAyah(String ayah);

  /// No description provided for @recHeardWithin.
  ///
  /// In en, this message translates to:
  /// **'Part of ayah {ayah}'**
  String recHeardWithin(String ayah);

  /// No description provided for @recHeardInfo.
  ///
  /// In en, this message translates to:
  /// **'Ayahs kept'**
  String get recHeardInfo;

  /// No description provided for @recHeardInUse.
  ///
  /// In en, this message translates to:
  /// **'It is playing now: delete it after you stop.'**
  String get recHeardInUse;

  /// No description provided for @recHeardSurahClearTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete what is kept of {surah}?'**
  String recHeardSurahClearTitle(String surah);

  /// No description provided for @recLowSpace.
  ///
  /// In en, this message translates to:
  /// **'Little space is left on the phone: the recitation plays, but what you hear is not kept.'**
  String get recLowSpace;

  /// No description provided for @recStorageCleanTitle.
  ///
  /// In en, this message translates to:
  /// **'Clean up old recitation'**
  String get recStorageCleanTitle;

  /// No description provided for @recStorageCleanHint.
  ///
  /// In en, this message translates to:
  /// **'Removes what you did not listen to for {days} days'**
  String recStorageCleanHint(String days);

  /// No description provided for @recStorageCleanFreed.
  ///
  /// In en, this message translates to:
  /// **'{size} freed'**
  String recStorageCleanFreed(String size);

  /// No description provided for @recStorageCleanNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing old to remove'**
  String get recStorageCleanNothing;

  /// No description provided for @recStorageDangerTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get recStorageDangerTitle;

  /// No description provided for @recStorageDownloaded.
  ///
  /// In en, this message translates to:
  /// **'{size} · what you downloaded'**
  String recStorageDownloaded(String size);

  /// No description provided for @recStorageVideos.
  ///
  /// In en, this message translates to:
  /// **'{size} · videos and their backgrounds'**
  String recStorageVideos(String size);

  /// No description provided for @recStorageCleanAsk.
  ///
  /// In en, this message translates to:
  /// **'Delete the old ones?'**
  String get recStorageCleanAsk;

  /// No description provided for @recStorageLimitAsk.
  ///
  /// In en, this message translates to:
  /// **'Lower the limit?'**
  String get recStorageLimitAsk;

  /// No description provided for @recStorageLimitAskMessage.
  ///
  /// In en, this message translates to:
  /// **'What is kept takes {size}, more than the new limit: the oldest is deleted.'**
  String recStorageLimitAskMessage(String size);

  /// No description provided for @recListenedSurahs.
  ///
  /// In en, this message translates to:
  /// **'Kept surahs'**
  String get recListenedSurahs;

  /// No description provided for @videosEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No videos yet'**
  String get videosEmptyTitle;

  /// No description provided for @recStorageDeleteAll.
  ///
  /// In en, this message translates to:
  /// **'Delete all saved recitation'**
  String get recStorageDeleteAll;

  /// No description provided for @recStorageDeleteAllTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete all saved recitation?'**
  String get recStorageDeleteAllTitle;

  /// No description provided for @recStorageDeleteAllMessage.
  ///
  /// In en, this message translates to:
  /// **'{size} will be freed, your downloads included. Ayahs are saved again as you listen.'**
  String recStorageDeleteAllMessage(String size);

  /// No description provided for @recStorageDeleteSurahMessage.
  ///
  /// In en, this message translates to:
  /// **'{size} will be freed.'**
  String recStorageDeleteSurahMessage(String size);

  /// No description provided for @recStorageDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get recStorageDeleteConfirm;

  /// No description provided for @recStorageCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get recStorageCancel;

  /// No description provided for @recStorageDeleted.
  ///
  /// In en, this message translates to:
  /// **'{size} freed'**
  String recStorageDeleted(String size);

  /// No description provided for @recStorageDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete'**
  String get recStorageDeleteFailed;

  /// No description provided for @playlistAddAction.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get playlistAddAction;

  /// No description provided for @playlistAddedCount.
  ///
  /// In en, this message translates to:
  /// **'Added ✓ ({count})'**
  String playlistAddedCount(String count);

  /// No description provided for @playlistReciterChip.
  ///
  /// In en, this message translates to:
  /// **'Reciter: {name}'**
  String playlistReciterChip(String name);

  /// No description provided for @playlistSelectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String playlistSelectedCount(String count);

  /// No description provided for @selectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get selectAll;

  /// No description provided for @deletePickedTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete the selected ({count})?'**
  String deletePickedTitle(String count);

  /// No description provided for @playlistSelect.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get playlistSelect;

  /// No description provided for @playlistAddCurrentTitle.
  ///
  /// In en, this message translates to:
  /// **'Add what is playing'**
  String get playlistAddCurrentTitle;

  /// No description provided for @playlistCurrentSurah.
  ///
  /// In en, this message translates to:
  /// **'The current surah'**
  String get playlistCurrentSurah;

  /// No description provided for @playlistCurrentAyah.
  ///
  /// In en, this message translates to:
  /// **'The current ayah'**
  String get playlistCurrentAyah;

  /// No description provided for @playlistCurrentPassage.
  ///
  /// In en, this message translates to:
  /// **'The passage playing ({span})'**
  String playlistCurrentPassage(String span);

  /// No description provided for @playlistAddCurrent.
  ///
  /// In en, this message translates to:
  /// **'Add what is playing to a playlist'**
  String get playlistAddCurrent;

  /// No description provided for @dlTitle.
  ///
  /// In en, this message translates to:
  /// **'Downloads'**
  String get dlTitle;

  /// No description provided for @dlTileHint.
  ///
  /// In en, this message translates to:
  /// **'Listen without internet'**
  String get dlTileHint;

  /// No description provided for @dlTileActive.
  ///
  /// In en, this message translates to:
  /// **'Downloading… {percent}%'**
  String dlTileActive(String percent);

  /// No description provided for @dlComing.
  ///
  /// In en, this message translates to:
  /// **'Not finished yet'**
  String get dlComing;

  /// No description provided for @dlOnPhone.
  ///
  /// In en, this message translates to:
  /// **'On your phone'**
  String get dlOnPhone;

  /// No description provided for @dlShowAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get dlShowAll;

  /// No description provided for @dlShowSurahs.
  ///
  /// In en, this message translates to:
  /// **'Surahs'**
  String get dlShowSurahs;

  /// No description provided for @dlShowJuz.
  ///
  /// In en, this message translates to:
  /// **'Juz'**
  String get dlShowJuz;

  /// No description provided for @dlShowAyahs.
  ///
  /// In en, this message translates to:
  /// **'Ayahs'**
  String get dlShowAyahs;

  /// No description provided for @dlShowPlaylists.
  ///
  /// In en, this message translates to:
  /// **'In my playlists'**
  String get dlShowPlaylists;

  /// No description provided for @dlPauseAll.
  ///
  /// In en, this message translates to:
  /// **'Pause all'**
  String get dlPauseAll;

  /// No description provided for @dlResumeAll.
  ///
  /// In en, this message translates to:
  /// **'Resume all'**
  String get dlResumeAll;

  /// No description provided for @dlDeleteAll.
  ///
  /// In en, this message translates to:
  /// **'Delete all'**
  String get dlDeleteAll;

  /// No description provided for @dlDeleteAllMessage.
  ///
  /// In en, this message translates to:
  /// **'What you downloaded in this voice goes from the phone. You can download it again.'**
  String get dlDeleteAllMessage;

  /// No description provided for @savedMore.
  ///
  /// In en, this message translates to:
  /// **'Show all'**
  String get savedMore;

  /// No description provided for @savedLess.
  ///
  /// In en, this message translates to:
  /// **'Show less'**
  String get savedLess;

  /// No description provided for @savedCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 recitation} other{{number} recitations}}'**
  String savedCount(int count, String number);

  /// No description provided for @dlNew.
  ///
  /// In en, this message translates to:
  /// **'New download'**
  String get dlNew;

  /// No description provided for @dlDownload.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get dlDownload;

  /// No description provided for @dlDownloadPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Download the playlist'**
  String get dlDownloadPlaylist;

  /// No description provided for @dlPlaylistSaved.
  ///
  /// In en, this message translates to:
  /// **'The playlist is downloaded'**
  String get dlPlaylistSaved;

  /// No description provided for @dlDownloadName.
  ///
  /// In en, this message translates to:
  /// **'Download {name}'**
  String dlDownloadName(String name);

  /// No description provided for @dlSaved.
  ///
  /// In en, this message translates to:
  /// **'Downloaded'**
  String get dlSaved;

  /// No description provided for @dlWhole.
  ///
  /// In en, this message translates to:
  /// **'The whole Mushaf'**
  String get dlWhole;

  /// No description provided for @dlJuz.
  ///
  /// In en, this message translates to:
  /// **'Juz {number}'**
  String dlJuz(String number);

  /// No description provided for @dlJuzPick.
  ///
  /// In en, this message translates to:
  /// **'A juz'**
  String get dlJuzPick;

  /// No description provided for @dlSurahs.
  ///
  /// In en, this message translates to:
  /// **'Surahs I choose'**
  String get dlSurahs;

  /// No description provided for @dlPassage.
  ///
  /// In en, this message translates to:
  /// **'A passage'**
  String get dlPassage;

  /// No description provided for @dlSurahsConfirm.
  ///
  /// In en, this message translates to:
  /// **'Download the chosen ({count})'**
  String dlSurahsConfirm(String count);

  /// No description provided for @dlStarted.
  ///
  /// In en, this message translates to:
  /// **'Downloading, about {size}'**
  String dlStarted(String size);

  /// No description provided for @dlAlready.
  ///
  /// In en, this message translates to:
  /// **'Already downloaded'**
  String get dlAlready;

  /// No description provided for @dlOffline.
  ///
  /// In en, this message translates to:
  /// **'No internet. Connect, then download.'**
  String get dlOffline;

  /// No description provided for @dlNoSpace.
  ///
  /// In en, this message translates to:
  /// **'Not enough space on the phone: the download is about {size} and {free} are free.'**
  String dlNoSpace(String size, String free);

  /// No description provided for @dlConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Download about {size}?'**
  String dlConfirmTitle(String size);

  /// No description provided for @dlConfirmMobile.
  ///
  /// In en, this message translates to:
  /// **'You are on mobile data, which you may pay for.'**
  String get dlConfirmMobile;

  /// No description provided for @dlConfirmLarge.
  ///
  /// In en, this message translates to:
  /// **'This is a large download. It can be paused at any time.'**
  String get dlConfirmLarge;

  /// No description provided for @dlStartedSurahs.
  ///
  /// In en, this message translates to:
  /// **'Downloading, about {size}. This voice is kept as one recording for each whole surah, so the whole surah is saved.'**
  String dlStartedSurahs(String size);

  /// No description provided for @dlConfirmSurahs.
  ///
  /// In en, this message translates to:
  /// **'This voice is kept as one recording for each whole surah, so the whole surah is downloaded even for a few ayahs.'**
  String get dlConfirmSurahs;

  /// No description provided for @dlStatusDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading · surah {at} of {of} · {percent}%'**
  String dlStatusDownloading(String at, String of, String percent);

  /// No description provided for @dlStatusWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting its turn · {percent}%'**
  String dlStatusWaiting(String percent);

  /// No description provided for @dlStatusPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused · {percent}%'**
  String dlStatusPaused(String percent);

  /// No description provided for @dlStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'Not finished · {percent}%. Check the internet and try again.'**
  String dlStatusFailed(String percent);

  /// No description provided for @dlStatusNoSpace.
  ///
  /// In en, this message translates to:
  /// **'Not finished · {percent}%. The phone is out of space: free some and try again.'**
  String dlStatusNoSpace(String percent);

  /// No description provided for @dlPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get dlPause;

  /// No description provided for @dlResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get dlResume;

  /// No description provided for @dlRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get dlRetry;

  /// No description provided for @dlDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete download'**
  String get dlDelete;

  /// No description provided for @dlDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String dlDeleteTitle(String name);

  /// No description provided for @dlDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'Its audio leaves the phone. You can download it again.'**
  String get dlDeleteMessage;

  /// No description provided for @dlPlayName.
  ///
  /// In en, this message translates to:
  /// **'Play {name}'**
  String dlPlayName(String name);

  /// No description provided for @dlEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing downloaded yet'**
  String get dlEmptyTitle;

  /// No description provided for @dlEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Download surahs, a juz or the whole Mushaf to listen without internet.'**
  String get dlEmptyMessage;

  /// No description provided for @voiceNoticeTitle.
  ///
  /// In en, this message translates to:
  /// **'Downloading the adhan voice'**
  String get voiceNoticeTitle;

  /// No description provided for @tafsirNoticeTitle.
  ///
  /// In en, this message translates to:
  /// **'Downloading the tafsir'**
  String get tafsirNoticeTitle;

  /// No description provided for @fileNoticeFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'The download stopped'**
  String get fileNoticeFailedTitle;

  /// No description provided for @dlBackgroundNote.
  ///
  /// In en, this message translates to:
  /// **'Downloads go on when you leave the app. If the app is force-closed, they carry on when you open it again.'**
  String get dlBackgroundNote;

  /// No description provided for @dlVoiceTitle.
  ///
  /// In en, this message translates to:
  /// **'Change the reciter to {name}?'**
  String dlVoiceTitle(String name);

  /// No description provided for @dlVoiceMessage.
  ///
  /// In en, this message translates to:
  /// **'The voice will change. These ayahs are not downloaded in this voice, so they need the internet (about {size}).'**
  String dlVoiceMessage(String size);

  /// No description provided for @dlVoiceOffline.
  ///
  /// In en, this message translates to:
  /// **'These ayahs are not downloaded in the voice of {name} and there is no internet, so the reciter cannot be changed now.'**
  String dlVoiceOffline(String name);

  /// No description provided for @dlVoiceChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get dlVoiceChange;

  /// No description provided for @dlVoiceChangeDownload.
  ///
  /// In en, this message translates to:
  /// **'Change and download'**
  String get dlVoiceChangeDownload;

  /// No description provided for @dlCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get dlCancel;

  /// No description provided for @dlOk.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get dlOk;

  /// No description provided for @dlNoticeTitle.
  ///
  /// In en, this message translates to:
  /// **'Downloading the recitation'**
  String get dlNoticeTitle;

  /// No description provided for @dlNoticeBody.
  ///
  /// In en, this message translates to:
  /// **'It goes on while you use your phone.'**
  String get dlNoticeBody;

  /// No description provided for @dlNoticeFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'The recitation download stopped'**
  String get dlNoticeFailedTitle;

  /// No description provided for @dlNoticeFailedBody.
  ///
  /// In en, this message translates to:
  /// **'Open the app to try again.'**
  String get dlNoticeFailedBody;

  /// No description provided for @privacyPolicyOpenBrowser.
  ///
  /// In en, this message translates to:
  /// **'Open in browser'**
  String get privacyPolicyOpenBrowser;

  /// No description provided for @consentTitle.
  ///
  /// In en, this message translates to:
  /// **'Before you start'**
  String get consentTitle;

  /// No description provided for @consentIntro.
  ///
  /// In en, this message translates to:
  /// **'Read the privacy policy and agree to it to use the app. Apart from fetching this page, nothing is sent before you agree.'**
  String get consentIntro;

  /// No description provided for @consentAgree.
  ///
  /// In en, this message translates to:
  /// **'Agree and continue'**
  String get consentAgree;

  /// No description provided for @consentDecline.
  ///
  /// In en, this message translates to:
  /// **'I do not agree'**
  String get consentDecline;

  /// No description provided for @consentDeclinedTitle.
  ///
  /// In en, this message translates to:
  /// **'We cannot go on without your agreement'**
  String get consentDeclinedTitle;

  /// No description provided for @consentDeclinedBody.
  ///
  /// In en, this message translates to:
  /// **'The app can only be used once you agree to the privacy policy. You can close it now and come back whenever you like.'**
  String get consentDeclinedBody;

  /// No description provided for @consentReadAgain.
  ///
  /// In en, this message translates to:
  /// **'Back to the policy'**
  String get consentReadAgain;

  /// No description provided for @consentCloseApp.
  ///
  /// In en, this message translates to:
  /// **'Close the app'**
  String get consentCloseApp;

  /// No description provided for @consentOtherLanguage.
  ///
  /// In en, this message translates to:
  /// **'العربية'**
  String get consentOtherLanguage;

  /// No description provided for @policyUpdatedTitle.
  ///
  /// In en, this message translates to:
  /// **'The privacy policy was updated'**
  String get policyUpdatedTitle;

  /// No description provided for @policyUpdatedIntro.
  ///
  /// In en, this message translates to:
  /// **'Please read the new text and agree to it to go on.'**
  String get policyUpdatedIntro;

  /// No description provided for @dlPauseName.
  ///
  /// In en, this message translates to:
  /// **'Pause downloading {name}'**
  String dlPauseName(String name);

  /// No description provided for @dlResumeName.
  ///
  /// In en, this message translates to:
  /// **'Resume downloading {name}'**
  String dlResumeName(String name);

  /// No description provided for @dlPartOfName.
  ///
  /// In en, this message translates to:
  /// **'{name} is part of a larger download'**
  String dlPartOfName(String name);

  /// No description provided for @playlistAddSurahs.
  ///
  /// In en, this message translates to:
  /// **'Add surahs'**
  String get playlistAddSurahs;

  /// No description provided for @playlistAddSurahsConfirm.
  ///
  /// In en, this message translates to:
  /// **'Add selected ({count})'**
  String playlistAddSurahsConfirm(String count);

  /// No description provided for @teachingTitle.
  ///
  /// In en, this message translates to:
  /// **'Teaching children'**
  String get teachingTitle;

  /// No description provided for @teachingTileSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Every surah, repeated after a teacher, starting with Al-Fatiha and Juz Amma'**
  String get teachingTileSubtitle;

  /// No description provided for @teachingKeywords.
  ///
  /// In en, this message translates to:
  /// **'child, children, kids, teach, teaching, learn, memorise, memorize, hifz, juz amma, repeat, surahs'**
  String get teachingKeywords;

  /// No description provided for @teachingIntro.
  ///
  /// In en, this message translates to:
  /// **'Listen together and let your child repeat after the teacher. A little every day is best.'**
  String get teachingIntro;

  /// No description provided for @teachingMemorisedCount.
  ///
  /// In en, this message translates to:
  /// **'Memorised {done} of {total} surahs'**
  String teachingMemorisedCount(String done, String total);

  /// No description provided for @teachingMemorised.
  ///
  /// In en, this message translates to:
  /// **'Memorised'**
  String get teachingMemorised;

  /// No description provided for @teachingMarkMemorised.
  ///
  /// In en, this message translates to:
  /// **'This surah is memorised'**
  String get teachingMarkMemorised;

  /// No description provided for @teachingPlay.
  ///
  /// In en, this message translates to:
  /// **'Listen and repeat'**
  String get teachingPlay;

  /// No description provided for @teachingPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get teachingPause;

  /// No description provided for @teachingFromStart.
  ///
  /// In en, this message translates to:
  /// **'From the start of the surah'**
  String get teachingFromStart;

  /// No description provided for @teachingAyahOf.
  ///
  /// In en, this message translates to:
  /// **'Ayah {ayah} of {total}'**
  String teachingAyahOf(String ayah, String total);

  /// No description provided for @teachingRepeatTitle.
  ///
  /// In en, this message translates to:
  /// **'Times each ayah is repeated'**
  String get teachingRepeatTitle;

  /// No description provided for @teachingTeacherTitle.
  ///
  /// In en, this message translates to:
  /// **'Teacher'**
  String get teachingTeacherTitle;

  /// No description provided for @teachingTeacherChildren.
  ///
  /// In en, this message translates to:
  /// **'With children'**
  String get teachingTeacherChildren;

  /// No description provided for @teachingTeacherPause.
  ///
  /// In en, this message translates to:
  /// **'With a pause'**
  String get teachingTeacherPause;

  /// No description provided for @teachingTeacherChildrenNote.
  ///
  /// In en, this message translates to:
  /// **'Sheikh Al-Minshawi recites and children repeat after each part.'**
  String get teachingTeacherChildrenNote;

  /// No description provided for @teachingTeacherPauseNote.
  ///
  /// In en, this message translates to:
  /// **'Sheikh Al-Husary recites, then stays silent for your child to repeat.'**
  String get teachingTeacherPauseNote;

  /// No description provided for @teachingOffline.
  ///
  /// In en, this message translates to:
  /// **'Download this surah to hear it without internet'**
  String get teachingOffline;

  /// No description provided for @teachingLoadError.
  ///
  /// In en, this message translates to:
  /// **'The surahs could not be loaded'**
  String get teachingLoadError;

  /// No description provided for @teachingContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue: {surah}, ayah {ayah}'**
  String teachingContinue(String surah, String ayah);

  /// No description provided for @teachingDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Well done!'**
  String get teachingDoneTitle;

  /// No description provided for @teachingDoneMessage.
  ///
  /// In en, this message translates to:
  /// **'You finished {surah}.'**
  String teachingDoneMessage(String surah);

  /// No description provided for @teachingDoneMemorised.
  ///
  /// In en, this message translates to:
  /// **'Mark as memorised'**
  String get teachingDoneMemorised;

  /// No description provided for @teachingDoneAgain.
  ///
  /// In en, this message translates to:
  /// **'Hear it again'**
  String get teachingDoneAgain;

  /// No description provided for @teachingDoneNext.
  ///
  /// In en, this message translates to:
  /// **'Next surah: {surah}'**
  String teachingDoneNext(String surah);

  /// No description provided for @teachingSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search for a surah'**
  String get teachingSearchHint;

  /// No description provided for @teachingNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No surah has this name.'**
  String get teachingNoMatch;

  /// No description provided for @teachingStart.
  ///
  /// In en, this message translates to:
  /// **'Start with Al-Fatiha'**
  String get teachingStart;

  /// No description provided for @teachingGroupFirst.
  ///
  /// In en, this message translates to:
  /// **'Start here'**
  String get teachingGroupFirst;

  /// No description provided for @teachingGroupFirstNote.
  ///
  /// In en, this message translates to:
  /// **'Al-Fatiha and Juz Amma, from An-Nas to An-Naba'**
  String get teachingGroupFirstNote;

  /// No description provided for @teachingGroupRest.
  ///
  /// In en, this message translates to:
  /// **'The other surahs'**
  String get teachingGroupRest;

  /// No description provided for @teachingGroupRestNote.
  ///
  /// In en, this message translates to:
  /// **'From Al-Mursalat back to Al-Baqara'**
  String get teachingGroupRestNote;

  /// No description provided for @teachingGroupFirstNotePages.
  ///
  /// In en, this message translates to:
  /// **'Al-Fatiha and Juz Amma, a page at a time from the end of the Mushaf'**
  String get teachingGroupFirstNotePages;

  /// No description provided for @teachingOrderTitle.
  ///
  /// In en, this message translates to:
  /// **'Order of the surahs'**
  String get teachingOrderTitle;

  /// No description provided for @teachingOrderBackwards.
  ///
  /// In en, this message translates to:
  /// **'Back from An-Nas'**
  String get teachingOrderBackwards;

  /// No description provided for @teachingOrderByPage.
  ///
  /// In en, this message translates to:
  /// **'From the last page'**
  String get teachingOrderByPage;

  /// No description provided for @teachingOrderBackwardsNote.
  ///
  /// In en, this message translates to:
  /// **'Al-Fatiha first, then An-Nas, Al-Falaq and Al-Ikhlas, back to An-Naba.'**
  String get teachingOrderBackwardsNote;

  /// No description provided for @teachingOrderByPageNote.
  ///
  /// In en, this message translates to:
  /// **'Al-Fatiha first, then the page of Al-Ikhlas (Al-Ikhlas, Al-Falaq, An-Nas), then the page of Al-Kafirun (Al-Kafirun, An-Nasr, Al-Masad), and so on, a page at a time backwards.'**
  String get teachingOrderByPageNote;

  /// No description provided for @teachingGroupProgress.
  ///
  /// In en, this message translates to:
  /// **'{note} · {done} of {total} memorised'**
  String teachingGroupProgress(String note, String done, String total);

  /// No description provided for @offlineHubTitle.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get offlineHubTitle;

  /// No description provided for @offlineHubSubtitle.
  ///
  /// In en, this message translates to:
  /// **'The Mushaf, tafsirs and recitations kept on your phone'**
  String get offlineHubSubtitle;

  /// No description provided for @offlineHubMushaf.
  ///
  /// In en, this message translates to:
  /// **'Printed Mushaf'**
  String get offlineHubMushaf;

  /// No description provided for @offlineHubTafsir.
  ///
  /// In en, this message translates to:
  /// **'Tafsirs'**
  String get offlineHubTafsir;

  /// No description provided for @offlineHubTafsirSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Download a whole tafsir to read it without internet'**
  String get offlineHubTafsirSubtitle;

  /// No description provided for @tafsirDownloadsIntro.
  ///
  /// In en, this message translates to:
  /// **'Download only the tafsir you read, and it opens without internet. Al-Muyassar is always in the app.'**
  String get tafsirDownloadsIntro;

  /// No description provided for @tafsirDownloadSurahs.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} surahs on the phone'**
  String tafsirDownloadSurahs(String done, String total);

  /// No description provided for @tafsirDownloadOffline.
  ///
  /// In en, this message translates to:
  /// **'No internet. What arrived is kept.'**
  String get tafsirDownloadOffline;

  /// No description provided for @tafsirDownloadStopped.
  ///
  /// In en, this message translates to:
  /// **'The download stopped. Try again.'**
  String get tafsirDownloadStopped;

  /// No description provided for @tafsirDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'{size} MB will be deleted. You can download it again any time.'**
  String tafsirDeleteBody(String size);

  /// No description provided for @textFallbackBar.
  ///
  /// In en, this message translates to:
  /// **'No internet · typeset Mushaf'**
  String get textFallbackBar;

  /// No description provided for @textFallbackPrinted.
  ///
  /// In en, this message translates to:
  /// **'Printed'**
  String get textFallbackPrinted;

  /// No description provided for @textFallbackStillOffline.
  ///
  /// In en, this message translates to:
  /// **'Still no internet, and this page is not saved on your phone.'**
  String get textFallbackStillOffline;

  /// No description provided for @arbaeenTitle.
  ///
  /// In en, this message translates to:
  /// **'Forty Hadith of an-Nawawi'**
  String get arbaeenTitle;

  /// No description provided for @arbaeenTileSubtitle.
  ///
  /// In en, this message translates to:
  /// **'The great hadith of the religion: read them, learn them, test yourself'**
  String get arbaeenTileSubtitle;

  /// No description provided for @arbaeenKeywords.
  ///
  /// In en, this message translates to:
  /// **'arbaeen, forty hadith, forty, nawawi, hadith, sunnah, memorise, memorize, learn, prophet'**
  String get arbaeenKeywords;

  /// No description provided for @arbaeenIntro.
  ///
  /// In en, this message translates to:
  /// **'Forty-two hadith that an-Nawawi gathered, each a foundation of the religion. Read one, learn it, then test yourself.'**
  String get arbaeenIntro;

  /// No description provided for @arbaeenSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search the hadith'**
  String get arbaeenSearchHint;

  /// No description provided for @arbaeenNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No hadith has these words'**
  String get arbaeenNoMatch;

  /// No description provided for @arbaeenStart.
  ///
  /// In en, this message translates to:
  /// **'Start with the first hadith'**
  String get arbaeenStart;

  /// No description provided for @arbaeenContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue: hadith {number}'**
  String arbaeenContinue(String number);

  /// No description provided for @arbaeenMemorisedCount.
  ///
  /// In en, this message translates to:
  /// **'Learnt {done} of {total} hadith'**
  String arbaeenMemorisedCount(String done, String total);

  /// No description provided for @arbaeenTodayTitle.
  ///
  /// In en, this message translates to:
  /// **'Hadith of the day'**
  String get arbaeenTodayTitle;

  /// No description provided for @arbaeenListTitle.
  ///
  /// In en, this message translates to:
  /// **'All the hadith'**
  String get arbaeenListTitle;

  /// No description provided for @arbaeenHadithTitle.
  ///
  /// In en, this message translates to:
  /// **'Hadith {number}'**
  String arbaeenHadithTitle(String number);

  /// No description provided for @arbaeenLearnt.
  ///
  /// In en, this message translates to:
  /// **'Learnt'**
  String get arbaeenLearnt;

  /// No description provided for @arbaeenTakhrij.
  ///
  /// In en, this message translates to:
  /// **'Where it is from'**
  String get arbaeenTakhrij;

  /// No description provided for @arbaeenCopied.
  ///
  /// In en, this message translates to:
  /// **'Hadith copied'**
  String get arbaeenCopied;

  /// No description provided for @arbaeenMarkLearnt.
  ///
  /// In en, this message translates to:
  /// **'I learnt it'**
  String get arbaeenMarkLearnt;

  /// No description provided for @arbaeenTest.
  ///
  /// In en, this message translates to:
  /// **'Test myself'**
  String get arbaeenTest;

  /// No description provided for @arbaeenTestEnd.
  ///
  /// In en, this message translates to:
  /// **'End the test'**
  String get arbaeenTestEnd;

  /// No description provided for @arbaeenTestHint.
  ///
  /// In en, this message translates to:
  /// **'Say each part from memory, then touch it to see if you were right.'**
  String get arbaeenTestHint;

  /// No description provided for @arbaeenRevealAll.
  ///
  /// In en, this message translates to:
  /// **'Show all'**
  String get arbaeenRevealAll;

  /// No description provided for @arbaeenHideAll.
  ///
  /// In en, this message translates to:
  /// **'Hide all'**
  String get arbaeenHideAll;

  /// No description provided for @arbaeenHiddenPart.
  ///
  /// In en, this message translates to:
  /// **'A part to say, touch to show'**
  String get arbaeenHiddenPart;

  /// No description provided for @arbaeenPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous hadith'**
  String get arbaeenPrevious;

  /// No description provided for @arbaeenNext.
  ///
  /// In en, this message translates to:
  /// **'Next hadith'**
  String get arbaeenNext;

  /// No description provided for @arbaeenLoadError.
  ///
  /// In en, this message translates to:
  /// **'The hadith could not be opened'**
  String get arbaeenLoadError;

  /// No description provided for @creditsArbaeen.
  ///
  /// In en, this message translates to:
  /// **'Forty Hadith of an-Nawawi: the Arabic text of the edition in hadith-api (The Unlicense), https://github.com/fawazahmed0/hadith-api, as it is, cut into who narrated it, the words and who collected it. Bundled and checked by checksum.'**
  String get creditsArbaeen;

  /// No description provided for @creditsPrayerHadith.
  ///
  /// In en, this message translates to:
  /// **'Prayer reminder hadith: the words of hadith in Sahih al-Bukhari and Sahih Muslim, cut from the Arabic editions in hadith-api (The Unlicense), https://github.com/fawazahmed0/hadith-api, with their narrators and numbers. Bundled and checked by checksum.'**
  String get creditsPrayerHadith;

  /// No description provided for @permNotificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off'**
  String get permNotificationsTitle;

  /// No description provided for @permNotificationsPrayer.
  ///
  /// In en, this message translates to:
  /// **'Without notifications, the prayer time alerts and «prayer is near» will not reach you.'**
  String get permNotificationsPrayer;

  /// No description provided for @permNotificationsAdhan.
  ///
  /// In en, this message translates to:
  /// **'Without notifications, the adhan will not play when the prayer time comes in.'**
  String get permNotificationsAdhan;

  /// No description provided for @permNotificationsIqama.
  ///
  /// In en, this message translates to:
  /// **'Without notifications, the iqama reminder will not reach you.'**
  String get permNotificationsIqama;

  /// No description provided for @permNotificationsAlarms.
  ///
  /// In en, this message translates to:
  /// **'Without notifications the alarm does not work: no screen, no Stop or Snooze.'**
  String get permNotificationsAlarms;

  /// No description provided for @permNotificationsReminders.
  ///
  /// In en, this message translates to:
  /// **'Without notifications the reminders you turned on will not arrive: adhkar, reading, fasting and your own.'**
  String get permNotificationsReminders;

  /// No description provided for @permNotificationsHadith.
  ///
  /// In en, this message translates to:
  /// **'Without notifications the hadith reminder will not reach you.'**
  String get permNotificationsHadith;

  /// No description provided for @permPrivacyPoint.
  ///
  /// In en, this message translates to:
  /// **'The app sends only what you turn on, and no ads.'**
  String get permPrivacyPoint;

  /// No description provided for @permChangePoint.
  ///
  /// In en, this message translates to:
  /// **'You can turn it off again in Settings whenever you like.'**
  String get permChangePoint;

  /// No description provided for @permExactTitle.
  ///
  /// In en, this message translates to:
  /// **'Exact timing is not allowed'**
  String get permExactTitle;

  /// No description provided for @permExactBody.
  ///
  /// In en, this message translates to:
  /// **'Android needs the «Alarms & reminders» permission for alerts to come on the minute. Without it they can come late, most of all while the phone sleeps.'**
  String get permExactBody;

  /// No description provided for @permExactAlarmsPoint.
  ///
  /// In en, this message translates to:
  /// **'An alarm that comes more than ten minutes late does not ring: you get a notice that you missed it.'**
  String get permExactAlarmsPoint;

  /// No description provided for @permFullScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'The alarm cannot fill the screen'**
  String get permFullScreenTitle;

  /// No description provided for @permBatteryTitle.
  ///
  /// In en, this message translates to:
  /// **'Battery saving can stop it'**
  String get permBatteryTitle;

  /// No description provided for @permBatteryBody.
  ///
  /// In en, this message translates to:
  /// **'Your phone may stop the app to save battery, and the alert never comes. Set the app\'s battery use to Unrestricted.'**
  String get permBatteryBody;

  /// No description provided for @permVolumeTitle.
  ///
  /// In en, this message translates to:
  /// **'The alarm volume is off'**
  String get permVolumeTitle;

  /// No description provided for @permVolumeBody.
  ///
  /// In en, this message translates to:
  /// **'The alarm volume on your phone is at zero, so the alarm would vibrate or fill the screen in silence.'**
  String get permVolumeBody;

  /// No description provided for @permLocationTitle.
  ///
  /// In en, this message translates to:
  /// **'The place could not be read'**
  String get permLocationTitle;

  /// No description provided for @permLocationPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Your place is used for prayer times, the qibla and nearby mosques.'**
  String get permLocationPrivacy;

  /// No description provided for @permLocationRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get permLocationRetry;

  /// No description provided for @permAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get permAllow;

  /// No description provided for @permOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get permOpenSettings;

  /// No description provided for @permSoundSettings.
  ///
  /// In en, this message translates to:
  /// **'Open sound settings'**
  String get permSoundSettings;

  /// No description provided for @permHowTo.
  ///
  /// In en, this message translates to:
  /// **'I don\'t know how to turn it on'**
  String get permHowTo;

  /// No description provided for @guideTitle.
  ///
  /// In en, this message translates to:
  /// **'How to turn it on'**
  String get guideTitle;

  /// No description provided for @guideVersionNote.
  ///
  /// In en, this message translates to:
  /// **'Menu names can differ a little between versions. If you cannot find an option, search for its name in Settings.'**
  String get guideVersionNote;

  /// No description provided for @guideOpenNotifications.
  ///
  /// In en, this message translates to:
  /// **'Open notification settings'**
  String get guideOpenNotifications;

  /// No description provided for @guideOpenExact.
  ///
  /// In en, this message translates to:
  /// **'Open Alarms & reminders'**
  String get guideOpenExact;

  /// No description provided for @guideOpenFullScreen.
  ///
  /// In en, this message translates to:
  /// **'Open full screen settings'**
  String get guideOpenFullScreen;

  /// No description provided for @guideOpenBattery.
  ///
  /// In en, this message translates to:
  /// **'Open the app\'s and battery settings'**
  String get guideOpenBattery;

  /// No description provided for @guideOpenAutostart.
  ///
  /// In en, this message translates to:
  /// **'Open auto start'**
  String get guideOpenAutostart;

  /// No description provided for @guideThisPhone.
  ///
  /// In en, this message translates to:
  /// **'Your phone'**
  String get guideThisPhone;

  /// No description provided for @guideAndroidGeneral.
  ///
  /// In en, this message translates to:
  /// **'Android (general)'**
  String get guideAndroidGeneral;

  /// No description provided for @guideTopicNotifications.
  ///
  /// In en, this message translates to:
  /// **'Allowing notifications'**
  String get guideTopicNotifications;

  /// No description provided for @guideTopicExact.
  ///
  /// In en, this message translates to:
  /// **'Alarms & reminders'**
  String get guideTopicExact;

  /// No description provided for @guideTopicFullScreen.
  ///
  /// In en, this message translates to:
  /// **'Full screen alarm'**
  String get guideTopicFullScreen;

  /// No description provided for @guideTopicBackground.
  ///
  /// In en, this message translates to:
  /// **'Running in the background'**
  String get guideTopicBackground;

  /// No description provided for @guideTopicLocation.
  ///
  /// In en, this message translates to:
  /// **'Allowing your place'**
  String get guideTopicLocation;

  /// No description provided for @guideTopicVolume.
  ///
  /// In en, this message translates to:
  /// **'Raising the alarm volume'**
  String get guideTopicVolume;

  /// No description provided for @guideNotificationsAndroid.
  ///
  /// In en, this message translates to:
  /// **'Open Settings, then Apps, then {app}.\nTap Notifications and turn on Allow notifications.\nCheck that none of its notification categories is off.'**
  String guideNotificationsAndroid(String app);

  /// No description provided for @guideNotificationsXiaomi.
  ///
  /// In en, this message translates to:
  /// **'Open Settings, then Apps, then Manage apps, then {app}, then Notifications.\nTurn on Show notifications.\nIn Other permissions, turn on Show on Lock screen and Display pop-up windows while running in the background.'**
  String guideNotificationsXiaomi(String app);

  /// No description provided for @guideNotificationsIphone.
  ///
  /// In en, this message translates to:
  /// **'Open Settings, then Notifications, then {app}.\nTurn on Allow Notifications, and keep Sounds and Banners on.'**
  String guideNotificationsIphone(String app);

  /// No description provided for @guideExactAndroid.
  ///
  /// In en, this message translates to:
  /// **'Open Settings, then Apps, then Special app access.\nTap Alarms & reminders.\nTurn on {app}.'**
  String guideExactAndroid(String app);

  /// No description provided for @guideExactSamsung.
  ///
  /// In en, this message translates to:
  /// **'Open Settings, then Apps.\nTap the menu (⋮), then Special access, then Alarms and reminders.\nTurn on {app}.'**
  String guideExactSamsung(String app);

  /// No description provided for @guideFullScreenAndroid.
  ///
  /// In en, this message translates to:
  /// **'Open Settings, then Apps, then Special app access.\nTap Full screen notifications.\nTurn on {app}.'**
  String guideFullScreenAndroid(String app);

  /// No description provided for @guideFullScreenXiaomi.
  ///
  /// In en, this message translates to:
  /// **'Open Settings, then Apps, then Manage apps, then {app}.\nTap Other permissions.\nTurn on Show on Lock screen, and Display pop-up windows while running in the background.'**
  String guideFullScreenXiaomi(String app);

  /// No description provided for @guideFullScreenIphone.
  ///
  /// In en, this message translates to:
  /// **'Open Settings, then Apps, then {app}.\nTurn on Alarms.'**
  String guideFullScreenIphone(String app);

  /// No description provided for @guideBackgroundSamsung.
  ///
  /// In en, this message translates to:
  /// **'Open Settings, then Apps, then {app}, then Battery, and choose Unrestricted.\nGo back to Settings, then Battery, then Background usage limits.\nCheck {app} is not in Sleeping apps or Deep sleeping apps, and add it to Never sleeping apps.'**
  String guideBackgroundSamsung(String app);

  /// No description provided for @guideBackgroundXiaomi.
  ///
  /// In en, this message translates to:
  /// **'Open Settings, then Apps, then Manage apps, then {app}.\nTurn on Autostart.\nTap Battery saver and choose No restrictions.\nOpen recent apps, press and hold {app} and tap the lock, so it is not closed.'**
  String guideBackgroundXiaomi(String app);

  /// No description provided for @guideBackgroundHuawei.
  ///
  /// In en, this message translates to:
  /// **'Open Settings, then Battery, then App launch.\nFind {app} and turn off Manage automatically.\nIn the window that opens, turn on Auto-launch, Secondary launch and Run in background, then confirm.'**
  String guideBackgroundHuawei(String app);

  /// No description provided for @guideBackgroundHonor.
  ///
  /// In en, this message translates to:
  /// **'Open Settings and search for App launch.\nTurn off the switch of {app}.\nIn the window that opens, choose Manage manually and turn on Auto-launch and Run in background.'**
  String guideBackgroundHonor(String app);

  /// No description provided for @guideBackgroundOppo.
  ///
  /// In en, this message translates to:
  /// **'Open Settings, then Apps, then App management, then {app}.\nTap Battery usage and turn on Allow background activity and Allow auto launch.\nOn Realme phones you may find them under Battery, then App battery management.'**
  String guideBackgroundOppo(String app);

  /// No description provided for @guideBackgroundOneplus.
  ///
  /// In en, this message translates to:
  /// **'Open Settings, then Apps, then App management, then {app}, then Battery usage, and turn on Allow background activity.\nThen Battery, then Battery optimization: choose {app}, then Don\'t optimize.\nIf you see Auto-launch, turn it on.'**
  String guideBackgroundOneplus(String app);

  /// No description provided for @guideBackgroundVivo.
  ///
  /// In en, this message translates to:
  /// **'Open Settings, then Apps, then Special app access, then Autostart, and turn it on for {app}.\nThen Battery, then Background power consumption management, and allow {app}.\nOn some versions these are in the i Manager app.'**
  String guideBackgroundVivo(String app);

  /// No description provided for @guideBackgroundPixel.
  ///
  /// In en, this message translates to:
  /// **'Open Settings, then Apps, then {app}.\nTap App battery usage.\nTurn on Allow background usage and choose Unrestricted.'**
  String guideBackgroundPixel(String app);

  /// No description provided for @guideBackgroundAndroid.
  ///
  /// In en, this message translates to:
  /// **'Open Settings, then Apps, then {app}, then Battery, and choose Unrestricted or No restrictions.\nIf you see Autostart or Battery optimization, allow {app} there.'**
  String guideBackgroundAndroid(String app);

  /// No description provided for @guideBackgroundIphone.
  ///
  /// In en, this message translates to:
  /// **'Open Settings, then General, then Background App Refresh, and turn it on for {app}.\nDo not swipe {app} away from the app switcher, and open it every day or two.'**
  String guideBackgroundIphone(String app);

  /// No description provided for @guideLocationAndroid.
  ///
  /// In en, this message translates to:
  /// **'Open Settings, then Apps, then {app}, then Permissions, then Location.\nChoose Allow only while using the app.\nCheck that Location is on for the phone.'**
  String guideLocationAndroid(String app);

  /// No description provided for @guideLocationIphone.
  ///
  /// In en, this message translates to:
  /// **'Open Settings, then Privacy & Security, then Location Services, and check it is on.\nChoose {app}, then While Using the App.'**
  String guideLocationIphone(String app);

  /// No description provided for @guideVolumeAndroid.
  ///
  /// In en, this message translates to:
  /// **'Press the volume up button, open the sound sliders and raise Alarm.\nOr in Settings, then Sound, raise Alarm volume.'**
  String get guideVolumeAndroid;

  /// No description provided for @guideVolumeIphone.
  ///
  /// In en, this message translates to:
  /// **'Open Settings, then Sounds & Haptics.\nRaise Ringtone and Alert Volume.'**
  String get guideVolumeIphone;

  /// No description provided for @alarmVolumeOff.
  ///
  /// In en, this message translates to:
  /// **'The alarm volume on your phone is at zero: you will not hear the alarm.'**
  String get alarmVolumeOff;

  /// No description provided for @alarmsStopNote.
  ///
  /// In en, this message translates to:
  /// **'If the app is force stopped, closed by a battery saver, or not let start by itself, every alarm is removed until you open the app again.'**
  String get alarmsStopNote;

  /// No description provided for @adhanStopNote.
  ///
  /// In en, this message translates to:
  /// **'If the app is force stopped, closed by a battery saver, or not let start by itself, the adhan and prayer alerts stop until you open the app again.'**
  String get adhanStopNote;

  /// No description provided for @alarmMissedTitle.
  ///
  /// In en, this message translates to:
  /// **'You missed an alarm'**
  String get alarmMissedTitle;

  /// No description provided for @alarmsMissedTitle.
  ///
  /// In en, this message translates to:
  /// **'You missed alarms'**
  String get alarmsMissedTitle;

  /// No description provided for @alarmMissedHint.
  ///
  /// In en, this message translates to:
  /// **'It did not ring on time: the phone was off, the app was stopped, or exact timing was not allowed. Open the app to check the permissions.'**
  String get alarmMissedHint;

  /// No description provided for @alarmMissedChannel.
  ///
  /// In en, this message translates to:
  /// **'Missed alarms'**
  String get alarmMissedChannel;

  /// No description provided for @permAlarmKitTitle.
  ///
  /// In en, this message translates to:
  /// **'Alarms are not allowed'**
  String get permAlarmKitTitle;

  /// No description provided for @alarmsBatteryNote.
  ///
  /// In en, this message translates to:
  /// **'Battery saving can stop an alarm or hold it back. Open the app\'s settings, then Battery, and choose Unrestricted (on some phones: No restrictions, or turn on Auto-start).'**
  String get alarmsBatteryNote;

  /// No description provided for @mushafCoverTitle.
  ///
  /// In en, this message translates to:
  /// **'The Noble Quran'**
  String get mushafCoverTitle;

  /// No description provided for @mushafCoverOpen.
  ///
  /// In en, this message translates to:
  /// **'Open the Mushaf'**
  String get mushafCoverOpen;

  /// No description provided for @fastingTimeShared.
  ///
  /// In en, this message translates to:
  /// **'One time for all the fasting reminders'**
  String get fastingTimeShared;

  /// No description provided for @mushafCloseHintFront.
  ///
  /// In en, this message translates to:
  /// **'Swipe right to left to close the Mushaf and see its cover'**
  String get mushafCloseHintFront;

  /// No description provided for @mushafCloseHintBack.
  ///
  /// In en, this message translates to:
  /// **'Swipe left to right to close the Mushaf on its back'**
  String get mushafCloseHintBack;

  /// No description provided for @occasionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Occasions'**
  String get occasionsTitle;

  /// No description provided for @occasionsTileSubtitle.
  ///
  /// In en, this message translates to:
  /// **'How long until Ramadan, the Eids and the blessed days'**
  String get occasionsTileSubtitle;

  /// No description provided for @occasionsKeywords.
  ///
  /// In en, this message translates to:
  /// **'occasion, occasions, ramadan, eid, isra, miraj, dhul hijjah, arafah, ashura, hijri new year, zakat al-fitr'**
  String get occasionsKeywords;

  /// No description provided for @occasionNewYear.
  ///
  /// In en, this message translates to:
  /// **'Hijri New Year'**
  String get occasionNewYear;

  /// No description provided for @occasionAshura.
  ///
  /// In en, this message translates to:
  /// **'Ashura'**
  String get occasionAshura;

  /// No description provided for @occasionIsraMiraj.
  ///
  /// In en, this message translates to:
  /// **'Remembrance of al-Isra\' and al-Mi\'raj'**
  String get occasionIsraMiraj;

  /// No description provided for @occasionRamadan.
  ///
  /// In en, this message translates to:
  /// **'First of Ramadan'**
  String get occasionRamadan;

  /// No description provided for @occasionLastTen.
  ///
  /// In en, this message translates to:
  /// **'The last ten nights of Ramadan'**
  String get occasionLastTen;

  /// No description provided for @occasionZakatFitr.
  ///
  /// In en, this message translates to:
  /// **'Zakat al-Fitr'**
  String get occasionZakatFitr;

  /// No description provided for @occasionEidFitr.
  ///
  /// In en, this message translates to:
  /// **'Eid al-Fitr'**
  String get occasionEidFitr;

  /// No description provided for @occasionDhulHijjah.
  ///
  /// In en, this message translates to:
  /// **'The ten days of Dhu al-Hijjah'**
  String get occasionDhulHijjah;

  /// No description provided for @occasionArafah.
  ///
  /// In en, this message translates to:
  /// **'The Day of Arafah'**
  String get occasionArafah;

  /// No description provided for @occasionEidAdha.
  ///
  /// In en, this message translates to:
  /// **'Eid al-Adha'**
  String get occasionEidAdha;

  /// No description provided for @occasionNewYearNotice.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow is the first of Muharram, a new Hijri year.'**
  String get occasionNewYearNotice;

  /// No description provided for @occasionIsraMirajNotice.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow is 27 Rajab, the date al-Isra\' and al-Mi\'raj is commonly remembered on; the date is not established.'**
  String get occasionIsraMirajNotice;

  /// No description provided for @occasionRamadanNotice.
  ///
  /// In en, this message translates to:
  /// **'By the calendar, Ramadan begins tomorrow. May Allah let you fast and pray through it.'**
  String get occasionRamadanNotice;

  /// No description provided for @occasionLastTenNotice.
  ///
  /// In en, this message translates to:
  /// **'The last ten nights have begun, and Laylat al-Qadr is among them.'**
  String get occasionLastTenNotice;

  /// No description provided for @occasionZakatFitrNotice.
  ///
  /// In en, this message translates to:
  /// **'Remember Zakat al-Fitr before the Eid prayer.'**
  String get occasionZakatFitrNotice;

  /// No description provided for @occasionDhulHijjahNotice.
  ///
  /// In en, this message translates to:
  /// **'The ten days of Dhu al-Hijjah begin tomorrow; good deeds in them are dearest to Allah.'**
  String get occasionDhulHijjahNotice;

  /// No description provided for @occasionIn.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =0{Today} =1{Tomorrow} other{In {count} days}}'**
  String occasionIn(int days, String count);

  /// No description provided for @occasionsNote.
  ///
  /// In en, this message translates to:
  /// **'The reminder comes at 9 pm the evening before. Dates follow the Umm al-Qura calendar and may differ by a day from the moon sighting where you are. Ashura and Arafah are reminded of with the fasting reminders, the Eids with the prayer alerts.'**
  String get occasionsNote;

  /// No description provided for @fridayAyahSource.
  ///
  /// In en, this message translates to:
  /// **'Surat al-Jumu\'ah, ayah {number}'**
  String fridayAyahSource(String number);

  /// No description provided for @prayerAyahPageTitle.
  ///
  /// In en, this message translates to:
  /// **'An ayah about the prayer'**
  String get prayerAyahPageTitle;

  /// No description provided for @prayerAyahCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy the ayah'**
  String get prayerAyahCopy;

  /// No description provided for @playerSkipBack.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Back {seconds} second} other{Back {seconds} seconds}}'**
  String playerSkipBack(int count, String seconds);

  /// No description provided for @playerSkipForward.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Forward {seconds} second} other{Forward {seconds} seconds}}'**
  String playerSkipForward(int count, String seconds);

  /// No description provided for @playerNextSurah.
  ///
  /// In en, this message translates to:
  /// **'Next surah'**
  String get playerNextSurah;

  /// No description provided for @playerPreviousSurah.
  ///
  /// In en, this message translates to:
  /// **'Previous surah'**
  String get playerPreviousSurah;

  /// No description provided for @playerButtons.
  ///
  /// In en, this message translates to:
  /// **'Player buttons'**
  String get playerButtons;

  /// No description provided for @playerSkipLength.
  ///
  /// In en, this message translates to:
  /// **'Back and forward jump'**
  String get playerSkipLength;

  /// No description provided for @playerSeconds.
  ///
  /// In en, this message translates to:
  /// **'{seconds}s'**
  String playerSeconds(String seconds);

  /// No description provided for @playerStepUnit.
  ///
  /// In en, this message translates to:
  /// **'Previous and next move by'**
  String get playerStepUnit;

  /// No description provided for @playerStepAyah.
  ///
  /// In en, this message translates to:
  /// **'Ayah'**
  String get playerStepAyah;

  /// No description provided for @playerStepSurah.
  ///
  /// In en, this message translates to:
  /// **'Surah'**
  String get playerStepSurah;

  /// No description provided for @indexPageShort.
  ///
  /// In en, this message translates to:
  /// **'p. {page}'**
  String indexPageShort(String page);

  /// No description provided for @playlistAddShort.
  ///
  /// In en, this message translates to:
  /// **'Add to list'**
  String get playlistAddShort;

  /// No description provided for @videoBackgroundChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose'**
  String get videoBackgroundChoose;

  /// No description provided for @videoBackgroundAdjust.
  ///
  /// In en, this message translates to:
  /// **'Adjust'**
  String get videoBackgroundAdjust;

  /// No description provided for @videoBrightness.
  ///
  /// In en, this message translates to:
  /// **'Brightness'**
  String get videoBrightness;

  /// No description provided for @videoContrast.
  ///
  /// In en, this message translates to:
  /// **'Contrast'**
  String get videoContrast;

  /// No description provided for @videoSaturation.
  ///
  /// In en, this message translates to:
  /// **'Saturation'**
  String get videoSaturation;

  /// No description provided for @videoAddPicture.
  ///
  /// In en, this message translates to:
  /// **'Add picture'**
  String get videoAddPicture;

  /// No description provided for @videoPictureNumber.
  ///
  /// In en, this message translates to:
  /// **'Picture {number}'**
  String videoPictureNumber(String number);

  /// No description provided for @videoPictureHint.
  ///
  /// In en, this message translates to:
  /// **'Drag it on the video; pinch or turn it with two fingers. Set when it shows on the timeline.'**
  String get videoPictureHint;

  /// No description provided for @videoPictureScale.
  ///
  /// In en, this message translates to:
  /// **'Picture size'**
  String get videoPictureScale;

  /// No description provided for @videoPictureTilt.
  ///
  /// In en, this message translates to:
  /// **'Picture tilt'**
  String get videoPictureTilt;

  /// No description provided for @videoPictureHeight.
  ///
  /// In en, this message translates to:
  /// **'Picture height'**
  String get videoPictureHeight;

  /// No description provided for @videoPictureRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove this picture'**
  String get videoPictureRemove;

  /// No description provided for @timelineStickerShort.
  ///
  /// In en, this message translates to:
  /// **'Sticker'**
  String get timelineStickerShort;

  /// No description provided for @videoMushaf.
  ///
  /// In en, this message translates to:
  /// **'Mushaf page'**
  String get videoMushaf;

  /// No description provided for @videoMushafHint.
  ///
  /// In en, this message translates to:
  /// **'No background: the Mushaf as you read it, the recited ayah highlighted'**
  String get videoMushafHint;

  /// No description provided for @videoMushafFailed.
  ///
  /// In en, this message translates to:
  /// **'The Mushaf pages could not be loaded. Check the connection and try again.'**
  String get videoMushafFailed;

  /// No description provided for @videoToolsTitle.
  ///
  /// In en, this message translates to:
  /// **'Ayah video'**
  String get videoToolsTitle;

  /// No description provided for @videoToolsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Make a video of ayahs with a reciter and share it'**
  String get videoToolsSubtitle;

  /// Words people look for the video maker by, separated by commas
  ///
  /// In en, this message translates to:
  /// **'video, reel, story, clip, design, share, recitation, ayah, edit'**
  String get videoToolsKeywords;

  /// No description provided for @toolsGroupPrayer.
  ///
  /// In en, this message translates to:
  /// **'Prayer'**
  String get toolsGroupPrayer;

  /// No description provided for @toolsGroupDhikr.
  ///
  /// In en, this message translates to:
  /// **'Adhkar and duas'**
  String get toolsGroupDhikr;

  /// No description provided for @toolsGroupLearn.
  ///
  /// In en, this message translates to:
  /// **'Learning and occasions'**
  String get toolsGroupLearn;

  /// No description provided for @videoAction.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get videoAction;

  /// No description provided for @videoTitle.
  ///
  /// In en, this message translates to:
  /// **'Ayah video'**
  String get videoTitle;

  /// No description provided for @videoTabAyahs.
  ///
  /// In en, this message translates to:
  /// **'Ayahs'**
  String get videoTabAyahs;

  /// No description provided for @videoTabBackground.
  ///
  /// In en, this message translates to:
  /// **'Background'**
  String get videoTabBackground;

  /// No description provided for @videoTabSound.
  ///
  /// In en, this message translates to:
  /// **'Sound'**
  String get videoTabSound;

  /// No description provided for @videoTabStyle.
  ///
  /// In en, this message translates to:
  /// **'Style'**
  String get videoTabStyle;

  /// No description provided for @videoShare.
  ///
  /// In en, this message translates to:
  /// **'Share video · {length}'**
  String videoShare(String length);

  /// No description provided for @videoShareWaiting.
  ///
  /// In en, this message translates to:
  /// **'Share video'**
  String get videoShareWaiting;

  /// No description provided for @videoPlay.
  ///
  /// In en, this message translates to:
  /// **'Play preview'**
  String get videoPlay;

  /// No description provided for @videoPause.
  ///
  /// In en, this message translates to:
  /// **'Pause preview'**
  String get videoPause;

  /// No description provided for @videoCutTitle.
  ///
  /// In en, this message translates to:
  /// **'Trim'**
  String get videoCutTitle;

  /// No description provided for @videoStartsAt.
  ///
  /// In en, this message translates to:
  /// **'Starts at'**
  String get videoStartsAt;

  /// No description provided for @videoStopsAt.
  ///
  /// In en, this message translates to:
  /// **'Stops at'**
  String get videoStopsAt;

  /// No description provided for @videoStartLess.
  ///
  /// In en, this message translates to:
  /// **'Start at the previous stop'**
  String get videoStartLess;

  /// No description provided for @videoStartMore.
  ///
  /// In en, this message translates to:
  /// **'Start at the next stop'**
  String get videoStartMore;

  /// No description provided for @videoEndLess.
  ///
  /// In en, this message translates to:
  /// **'Stop at the previous stop'**
  String get videoEndLess;

  /// No description provided for @videoEndMore.
  ///
  /// In en, this message translates to:
  /// **'Stop at the next stop'**
  String get videoEndMore;

  /// No description provided for @videoPhrase.
  ///
  /// In en, this message translates to:
  /// **'Part {number}'**
  String videoPhrase(String number);

  /// No description provided for @videoReading.
  ///
  /// In en, this message translates to:
  /// **'Reading and script'**
  String get videoReading;

  /// No description provided for @videoReciter.
  ///
  /// In en, this message translates to:
  /// **'Reciter'**
  String get videoReciter;

  /// No description provided for @videoReciterPick.
  ///
  /// In en, this message translates to:
  /// **'Choose a reciter'**
  String get videoReciterPick;

  /// No description provided for @videoVoiceFits.
  ///
  /// In en, this message translates to:
  /// **'Suggested voice: {name}'**
  String videoVoiceFits(String name);

  /// No description provided for @videoRecent.
  ///
  /// In en, this message translates to:
  /// **'Your recent videos'**
  String get videoRecent;

  /// No description provided for @videoFits.
  ///
  /// In en, this message translates to:
  /// **'Suits these ayahs'**
  String get videoFits;

  /// No description provided for @videoFitsNone.
  ///
  /// In en, this message translates to:
  /// **'Suggested backgrounds'**
  String get videoFitsNone;

  /// No description provided for @videoAllBackgrounds.
  ///
  /// In en, this message translates to:
  /// **'All backgrounds'**
  String get videoAllBackgrounds;

  /// No description provided for @videoOwn.
  ///
  /// In en, this message translates to:
  /// **'My photos and videos'**
  String get videoOwn;

  /// No description provided for @videoOwnChosen.
  ///
  /// In en, this message translates to:
  /// **'From your phone'**
  String get videoOwnChosen;

  /// No description provided for @videoClipAdd.
  ///
  /// In en, this message translates to:
  /// **'Add photos or videos'**
  String get videoClipAdd;

  /// No description provided for @videoClipsHint.
  ///
  /// In en, this message translates to:
  /// **'Shown in order and repeated until the recitation ends. Press one to cut, move or remove it.'**
  String get videoClipsHint;

  /// No description provided for @videoClipFilm.
  ///
  /// In en, this message translates to:
  /// **'Video {number}'**
  String videoClipFilm(String number);

  /// No description provided for @videoClipPicture.
  ///
  /// In en, this message translates to:
  /// **'Photo {number}'**
  String videoClipPicture(String number);

  /// No description provided for @videoClipStays.
  ///
  /// In en, this message translates to:
  /// **'Photo stays'**
  String get videoClipStays;

  /// No description provided for @videoClipWhole.
  ///
  /// In en, this message translates to:
  /// **'Stays for the whole recitation. Add more to set how long each one stays.'**
  String get videoClipWhole;

  /// No description provided for @videoClipCut.
  ///
  /// In en, this message translates to:
  /// **'Part shown'**
  String get videoClipCut;

  /// No description provided for @videoClipEarlier.
  ///
  /// In en, this message translates to:
  /// **'Move earlier'**
  String get videoClipEarlier;

  /// No description provided for @videoClipLater.
  ///
  /// In en, this message translates to:
  /// **'Move later'**
  String get videoClipLater;

  /// No description provided for @videoClipRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get videoClipRemove;

  /// No description provided for @videoClipUnread.
  ///
  /// In en, this message translates to:
  /// **'Some of what you chose could not be read.'**
  String get videoClipUnread;

  /// No description provided for @videoSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get videoSave;

  /// No description provided for @videoSaveToPhone.
  ///
  /// In en, this message translates to:
  /// **'Save to phone'**
  String get videoSaveToPhone;

  /// No description provided for @videoSavedToPhone.
  ///
  /// In en, this message translates to:
  /// **'The video was saved to your gallery'**
  String get videoSavedToPhone;

  /// No description provided for @videoSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'The video could not be saved'**
  String get videoSaveFailed;

  /// No description provided for @videoFavourite.
  ///
  /// In en, this message translates to:
  /// **'Add to favourites'**
  String get videoFavourite;

  /// No description provided for @videoUnfavourite.
  ///
  /// In en, this message translates to:
  /// **'Remove from favourites'**
  String get videoUnfavourite;

  /// No description provided for @videoFavourites.
  ///
  /// In en, this message translates to:
  /// **'Favourites'**
  String get videoFavourites;

  /// No description provided for @videoMineTitle.
  ///
  /// In en, this message translates to:
  /// **'My videos'**
  String get videoMineTitle;

  /// No description provided for @videoBackgroundsTitle.
  ///
  /// In en, this message translates to:
  /// **'Backgrounds'**
  String get videoBackgroundsTitle;

  /// No description provided for @videoNoneLeft.
  ///
  /// In en, this message translates to:
  /// **'No videos'**
  String get videoNoneLeft;

  /// No description provided for @videoResume.
  ///
  /// In en, this message translates to:
  /// **'Play the video'**
  String get videoResume;

  /// No description provided for @videoStopPlaying.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get videoStopPlaying;

  /// No description provided for @videoDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading {percent}%'**
  String videoDownloading(String percent);

  /// No description provided for @videoOnPhone.
  ///
  /// In en, this message translates to:
  /// **'On your phone'**
  String get videoOnPhone;

  /// No description provided for @videoUseBackground.
  ///
  /// In en, this message translates to:
  /// **'Use this background'**
  String get videoUseBackground;

  /// No description provided for @videoBrowse.
  ///
  /// In en, this message translates to:
  /// **'Watch the backgrounds'**
  String get videoBrowse;

  /// No description provided for @videoFull.
  ///
  /// In en, this message translates to:
  /// **'Full screen'**
  String get videoFull;

  /// No description provided for @videoFullClose.
  ///
  /// In en, this message translates to:
  /// **'Leave full screen'**
  String get videoFullClose;

  /// No description provided for @videoShapeTitle.
  ///
  /// In en, this message translates to:
  /// **'Video shape'**
  String get videoShapeTitle;

  /// No description provided for @videoShape.
  ///
  /// In en, this message translates to:
  /// **'{shape, select, tall{Tall 9:16} post{Post 4:5} square{Square} wide{Wide 16:9} other{}}'**
  String videoShape(String shape);

  /// No description provided for @videoBorderTitle.
  ///
  /// In en, this message translates to:
  /// **'Border'**
  String get videoBorderTitle;

  /// No description provided for @videoBorder.
  ///
  /// In en, this message translates to:
  /// **'{border, select, none{No border} whole{Whole picture} glass{Glass} black{Black} white{White} paper{Paper} green{Green} night{Navy} custom{My colour} other{}}'**
  String videoBorder(String border);

  /// No description provided for @videoColourHue.
  ///
  /// In en, this message translates to:
  /// **'Colour'**
  String get videoColourHue;

  /// No description provided for @videoColourStrength.
  ///
  /// In en, this message translates to:
  /// **'Strength'**
  String get videoColourStrength;

  /// No description provided for @videoColourLight.
  ///
  /// In en, this message translates to:
  /// **'Lightness'**
  String get videoColourLight;

  /// No description provided for @videoWordsPlace.
  ///
  /// In en, this message translates to:
  /// **'Place of the words'**
  String get videoWordsPlace;

  /// No description provided for @videoMoveHint.
  ///
  /// In en, this message translates to:
  /// **'Drag the picture above to move it, and pinch to enlarge it.'**
  String get videoMoveHint;

  /// No description provided for @videoClipSpeed.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get videoClipSpeed;

  /// No description provided for @videoSplit.
  ///
  /// In en, this message translates to:
  /// **'Send in parts'**
  String get videoSplit;

  /// No description provided for @videoSplitTitle.
  ///
  /// In en, this message translates to:
  /// **'Longest a part may be'**
  String get videoSplitTitle;

  /// No description provided for @videoSplitCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{One part} other{{n} parts}}'**
  String videoSplitCount(int count, String n);

  /// No description provided for @videoSplitSeconds.
  ///
  /// In en, this message translates to:
  /// **'{n} seconds'**
  String videoSplitSeconds(String n);

  /// No description provided for @videoSplitShare.
  ///
  /// In en, this message translates to:
  /// **'Share the parts'**
  String get videoSplitShare;

  /// No description provided for @videoSplitSave.
  ///
  /// In en, this message translates to:
  /// **'Save to the phone'**
  String get videoSplitSave;

  /// No description provided for @timelineSplit.
  ///
  /// In en, this message translates to:
  /// **'Cut the clip at the line'**
  String get timelineSplit;

  /// No description provided for @timelineSplitShort.
  ///
  /// In en, this message translates to:
  /// **'Cut'**
  String get timelineSplitShort;

  /// No description provided for @timelineSplitNowhere.
  ///
  /// In en, this message translates to:
  /// **'Put the line inside a clip, away from its ends'**
  String get timelineSplitNowhere;

  /// No description provided for @timelineEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get timelineEdit;

  /// No description provided for @timelineCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get timelineCopy;

  /// No description provided for @timelineDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get timelineDelete;

  /// No description provided for @timelineDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get timelineDone;

  /// No description provided for @videoBackgroundWatch.
  ///
  /// In en, this message translates to:
  /// **'Watch'**
  String get videoBackgroundWatch;

  /// No description provided for @videoBackgroundDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this background?'**
  String get videoBackgroundDeleteTitle;

  /// No description provided for @videoTextTilt.
  ///
  /// In en, this message translates to:
  /// **'Tilt'**
  String get videoTextTilt;

  /// No description provided for @videoZoom.
  ///
  /// In en, this message translates to:
  /// **'Zoom'**
  String get videoZoom;

  /// No description provided for @videoFilterTitle.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get videoFilterTitle;

  /// No description provided for @videoFilter.
  ///
  /// In en, this message translates to:
  /// **'{filter, select, none{As it is} warm{Warm} cool{Cool} vivid{Vivid} soft{Soft} mono{Black and white} other{}}'**
  String videoFilter(String filter);

  /// No description provided for @videoCorner.
  ///
  /// In en, this message translates to:
  /// **'Corner rounding'**
  String get videoCorner;

  /// No description provided for @videoDraftDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'The changes not yet made into a video will be lost.'**
  String get videoDraftDeleteMessage;

  /// No description provided for @videoDraftDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this draft?'**
  String get videoDraftDeleteTitle;

  /// No description provided for @videoDrafts.
  ///
  /// In en, this message translates to:
  /// **'Drafts · hold one to delete it'**
  String get videoDrafts;

  /// No description provided for @videoInner.
  ///
  /// In en, this message translates to:
  /// **'Picture size inside the border'**
  String get videoInner;

  /// No description provided for @videoLookReset.
  ///
  /// In en, this message translates to:
  /// **'Back to the original look'**
  String get videoLookReset;

  /// No description provided for @videoFitsAyahs.
  ///
  /// In en, this message translates to:
  /// **'Ayahs that suit it'**
  String get videoFitsAyahs;

  /// No description provided for @videoBackgroundName.
  ///
  /// In en, this message translates to:
  /// **'{section} {number}'**
  String videoBackgroundName(String section, String number);

  /// No description provided for @videoFilmSound.
  ///
  /// In en, this message translates to:
  /// **'Sound of your video'**
  String get videoFilmSound;

  /// No description provided for @videoFilmSoundHint.
  ///
  /// In en, this message translates to:
  /// **'Kept low, under the recitation.'**
  String get videoFilmSoundHint;

  /// No description provided for @videoNature.
  ///
  /// In en, this message translates to:
  /// **'Sound of nature'**
  String get videoNature;

  /// No description provided for @videoNatureHint.
  ///
  /// In en, this message translates to:
  /// **'Always quieter than the recitation.'**
  String get videoNatureHint;

  /// No description provided for @videoSoundsFit.
  ///
  /// In en, this message translates to:
  /// **'Suit the background'**
  String get videoSoundsFit;

  /// No description provided for @videoSoundsMore.
  ///
  /// In en, this message translates to:
  /// **'Other sounds'**
  String get videoSoundsMore;

  /// No description provided for @videoInkTitle.
  ///
  /// In en, this message translates to:
  /// **'Ayah colour'**
  String get videoInkTitle;

  /// No description provided for @videoTextSize.
  ///
  /// In en, this message translates to:
  /// **'Text size'**
  String get videoTextSize;

  /// No description provided for @videoShade.
  ///
  /// In en, this message translates to:
  /// **'Background dimming'**
  String get videoShade;

  /// No description provided for @videoTabWriting.
  ///
  /// In en, this message translates to:
  /// **'Writing'**
  String get videoTabWriting;

  /// No description provided for @videoAddText.
  ///
  /// In en, this message translates to:
  /// **'Add text'**
  String get videoAddText;

  /// No description provided for @videoTextNumber.
  ///
  /// In en, this message translates to:
  /// **'Text {number}'**
  String videoTextNumber(String number);

  /// No description provided for @videoTextLabel.
  ///
  /// In en, this message translates to:
  /// **'Text on the video'**
  String get videoTextLabel;

  /// No description provided for @videoTextHint.
  ///
  /// In en, this message translates to:
  /// **'Write anything'**
  String get videoTextHint;

  /// No description provided for @videoWritingHint.
  ///
  /// In en, this message translates to:
  /// **'Drag the text on the preview to move it, and pinch to resize it.'**
  String get videoWritingHint;

  /// No description provided for @videoFontTitle.
  ///
  /// In en, this message translates to:
  /// **'Font'**
  String get videoFontTitle;

  /// No description provided for @videoFont.
  ///
  /// In en, this message translates to:
  /// **'{font, select, phone{Phone’s own} cairo{Cairo} amiri{Naskh} kufi{Kufi} ruqaa{Ruqaa} mushaf{Mushaf} lalezar{Lalezar} marhey{Marhey} messiri{El Messiri} rakkas{Rakkas} lateef{Lateef} other{}}'**
  String videoFont(String font);

  /// No description provided for @videoBold.
  ///
  /// In en, this message translates to:
  /// **'Bold'**
  String get videoBold;

  /// No description provided for @videoShadowTitle.
  ///
  /// In en, this message translates to:
  /// **'Shadow'**
  String get videoShadowTitle;

  /// No description provided for @videoShadow.
  ///
  /// In en, this message translates to:
  /// **'{shadow, select, none{None} soft{Soft} strong{Strong} box{Plate} other{}}'**
  String videoShadow(String shadow);

  /// No description provided for @videoTextColour.
  ///
  /// In en, this message translates to:
  /// **'Text colour'**
  String get videoTextColour;

  /// No description provided for @videoColourName.
  ///
  /// In en, this message translates to:
  /// **'{colour, select, white{White} gold{Gold} green{Light green} blue{Light blue} black{Black} other{}}'**
  String videoColourName(String colour);

  /// No description provided for @videoTextScale.
  ///
  /// In en, this message translates to:
  /// **'Size of the text'**
  String get videoTextScale;

  /// No description provided for @videoTextHeight.
  ///
  /// In en, this message translates to:
  /// **'Height of the text'**
  String get videoTextHeight;

  /// No description provided for @videoTextRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove this text'**
  String get videoTextRemove;

  /// No description provided for @videoLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get videoLoading;

  /// No description provided for @videoLoadingPercent.
  ///
  /// In en, this message translates to:
  /// **'Loading {percent}%'**
  String videoLoadingPercent(String percent);

  /// No description provided for @videoOwnText.
  ///
  /// In en, this message translates to:
  /// **'A line under the ayahs'**
  String get videoOwnText;

  /// No description provided for @videoOwnTextHint.
  ///
  /// In en, this message translates to:
  /// **'Your name, for example'**
  String get videoOwnTextHint;

  /// No description provided for @videoShowReciter.
  ///
  /// In en, this message translates to:
  /// **'Reciter’s name'**
  String get videoShowReciter;

  /// No description provided for @videoMaking.
  ///
  /// In en, this message translates to:
  /// **'Making the video {percent}%'**
  String videoMaking(String percent);

  /// No description provided for @videoMakingHint.
  ///
  /// In en, this message translates to:
  /// **'Made on your phone, and kept so you can share it again.'**
  String get videoMakingHint;

  /// No description provided for @videoStop.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get videoStop;

  /// No description provided for @videoVoiceFailed.
  ///
  /// In en, this message translates to:
  /// **'The recitation could not be downloaded. Check your connection and try again.'**
  String get videoVoiceFailed;

  /// No description provided for @videoBackgroundFailed.
  ///
  /// In en, this message translates to:
  /// **'The background could not be downloaded. Check your connection or choose another.'**
  String get videoBackgroundFailed;

  /// No description provided for @videoMakeFailed.
  ///
  /// In en, this message translates to:
  /// **'The video could not be made'**
  String get videoMakeFailed;

  /// No description provided for @videoLong.
  ///
  /// In en, this message translates to:
  /// **'Longer than a minute; some apps cut long videos.'**
  String get videoLong;

  /// No description provided for @videoEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get videoEdit;

  /// No description provided for @videoReshare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get videoReshare;

  /// No description provided for @videoDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get videoDelete;

  /// No description provided for @videoDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this video?'**
  String get videoDeleteTitle;

  /// No description provided for @videoDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'It will be deleted from the app. What you already shared is not affected.'**
  String get videoDeleteMessage;

  /// No description provided for @videoStorageTitle.
  ///
  /// In en, this message translates to:
  /// **'Ayah videos'**
  String get videoStorageTitle;

  /// No description provided for @videoBackgroundsSaved.
  ///
  /// In en, this message translates to:
  /// **'Video backgrounds'**
  String get videoBackgroundsSaved;

  /// No description provided for @videoBackgroundsHint.
  ///
  /// In en, this message translates to:
  /// **'{size} · can be downloaded again'**
  String videoBackgroundsHint(String size);

  /// No description provided for @videoBackgroundsDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'The backgrounds that come with the app stay, and your videos are not affected.'**
  String get videoBackgroundsDeleteMessage;

  /// No description provided for @videoSection.
  ///
  /// In en, this message translates to:
  /// **'{section, select, majesty{Majesty} sea{Sea} sky{Sky and clouds} night{Night and lightning} mountains{Mountains} water{Falls and rivers} forest{Forests} flowers{Flowers} fields{Fields} snow{Snow} other{}}'**
  String videoSection(String section);

  /// No description provided for @videoSound.
  ///
  /// In en, this message translates to:
  /// **'{sound, select, thunder{Thunder and rain} rain{Rain} waves{Sea waves} river{Running water} crickets{Quiet night} birds{Birds} breeze{Light breeze} wind{Wind} gale{Strong wind} other{}}'**
  String videoSound(String sound);

  /// No description provided for @videoInk.
  ///
  /// In en, this message translates to:
  /// **'{ink, select, white{White} gold{Gold} green{Light green} blue{Light blue} other{}}'**
  String videoInk(String ink);

  /// No description provided for @videoCaption.
  ///
  /// In en, this message translates to:
  /// **'Surah {surah} · {ayahs}'**
  String videoCaption(String surah, String ayahs);

  /// No description provided for @videoTabTimeline.
  ///
  /// In en, this message translates to:
  /// **'Timeline'**
  String get videoTabTimeline;

  /// No description provided for @timelineUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get timelineUndo;

  /// No description provided for @timelineAddMedia.
  ///
  /// In en, this message translates to:
  /// **'Photos and videos'**
  String get timelineAddMedia;

  /// No description provided for @timelineAddText.
  ///
  /// In en, this message translates to:
  /// **'Words'**
  String get timelineAddText;

  /// No description provided for @timelineSpread.
  ///
  /// In en, this message translates to:
  /// **'Spread photos over the recitation'**
  String get timelineSpread;

  /// No description provided for @timelineZoomIn.
  ///
  /// In en, this message translates to:
  /// **'Stretch the timeline'**
  String get timelineZoomIn;

  /// No description provided for @timelineZoomOut.
  ///
  /// In en, this message translates to:
  /// **'Shrink the timeline'**
  String get timelineZoomOut;

  /// No description provided for @timelineHint.
  ///
  /// In en, this message translates to:
  /// **'Drag the strip to move in time, and pinch to zoom. Tap a clip to choose it, then drag its ends; tap it again for more. Hold it to move it. Tap anywhere to move the line.'**
  String get timelineHint;

  /// No description provided for @timelineOwnHint.
  ///
  /// In en, this message translates to:
  /// **'Add your photos to order them here, time each one and choose how one gives way to the next.'**
  String get timelineOwnHint;

  /// No description provided for @timelineTextHint.
  ///
  /// In en, this message translates to:
  /// **'Drag the words to choose when they show, and their ends for how long.'**
  String get timelineTextHint;

  /// No description provided for @transitionTitle.
  ///
  /// In en, this message translates to:
  /// **'Transition'**
  String get transitionTitle;

  /// No description provided for @transitionAll.
  ///
  /// In en, this message translates to:
  /// **'Use it everywhere'**
  String get transitionAll;

  /// No description provided for @videoTransition.
  ///
  /// In en, this message translates to:
  /// **'{kind, select, cut{Cut} fade{Fade} black{Through black} white{White flash} slide{Slide} zoom{Zoom} other{}}'**
  String videoTransition(String kind);

  /// No description provided for @shareImageShort.
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get shareImageShort;

  /// No description provided for @shareAudioShort.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get shareAudioShort;

  /// No description provided for @playerShare.
  ///
  /// In en, this message translates to:
  /// **'Share what you hear'**
  String get playerShare;

  /// No description provided for @timelineMediaShort.
  ///
  /// In en, this message translates to:
  /// **'Media'**
  String get timelineMediaShort;

  /// No description provided for @timelineSpreadShort.
  ///
  /// In en, this message translates to:
  /// **'Spread'**
  String get timelineSpreadShort;

  /// No description provided for @timelineZoomOutShort.
  ///
  /// In en, this message translates to:
  /// **'Zoom −'**
  String get timelineZoomOutShort;

  /// No description provided for @timelineZoomInShort.
  ///
  /// In en, this message translates to:
  /// **'Zoom +'**
  String get timelineZoomInShort;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
