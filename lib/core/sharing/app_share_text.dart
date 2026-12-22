import '../../l10n/generated/app_localizations.dart';
import '../config/store_links.dart';
import '../text/right_to_left.dart' as text;

/// What to put under anything the app shares: its name, and where to get it,
/// one line for each store that has the app. Null when no store has it yet:
/// there is nothing to point to, and a bare name would only be noise.
///
/// The wording is the ARB entry `shareGetApp`; the stores and their addresses
/// are [links] (`storeLinksProvider`: `AppConfig.stores` with the addresses
/// Remote Config sent over them, the App Store alone on an Apple install). Every share goes through [appShareMessage],
/// so this is the one place the footer is made.
String? appShareFooter(AppLocalizations l10n, List<StoreLink> links) {
  if (links.isEmpty) return null;
  return [
    l10n.shareGetApp(l10n.appTitle),
    for (final link in links) '${link.store}: ${link.url}',
  ].join('\n');
}

/// [body] followed by the app's footer ([appShareFooter]): what leaves the
/// phone when something is shared as text, and the text beside shared
/// pictures. With no store to point to it is [body] alone.
///
/// With [rightToLeft] (the default: what the app shares is Arabic, the Quran,
/// the hadith and the adhkar) the footer's lines start with a right-to-left
/// mark, so it is laid out from the right under the Arabic above it, as the
/// receiving app may take a line's direction from its first letter. Pass false
/// for a message written in English.
String appShareMessage(
  AppLocalizations l10n,
  List<StoreLink> links,
  String body, {
  bool rightToLeft = true,
}) {
  final footer = appShareFooter(l10n, links);
  if (footer == null) return body;
  return '$body\n${rightToLeft ? text.rightToLeft('\n$footer') : '\n$footer'}';
}

/// The words of sharing the app itself: a line about it and the stores. Null
/// when no store has it yet.
String? appShareText(AppLocalizations l10n, List<StoreLink> links) {
  final footer = appShareFooter(l10n, links);
  if (footer == null) return null;
  return '${l10n.shareAppMessage(l10n.appTitle)}\n\n$footer';
}
