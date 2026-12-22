import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/config/app_config.dart';
import '../../../core/config/app_version.dart';
import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../../core/remote_config/remote_values_provider.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/config/store_links.dart';
import '../../../core/links/link_opener.dart';
import '../../../core/sharing/app_share_text.dart';
import '../../../core/sharing/sharer.dart';
import '../../../core/widgets/app_brand.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../rating/application/rating_providers.dart';
import '../../rating/application/store_rating.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_tile_card.dart';

/// The settings, as a list of the things that can be set: each opens a page of
/// its own, so no page is long, and a person finds what they came for by its
/// name.
class SettingsPage extends ConsumerWidget {
  /// Creates the page.
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final features = ref.watch(featuresProvider);
    final (email, phone) = ref.watch(
      remoteValuesProvider.select(
        (values) => (values.contactEmail, values.contactWhatsApp),
      ),
    );
    // What is set is grouped by what it is for; a group with nothing in it
    // says nothing.
    List<Widget> group(String title, List<Widget> tiles) => [
      if (tiles.isNotEmpty) ...[
        AppSectionHeader(title: title),
        for (final (index, tile) in tiles.indexed) ...[
          if (index > 0) const SizedBox(height: AppTokens.spaceMedium),
          tile,
        ],
        const SizedBox(height: AppTokens.spaceSection),
      ],
    ];
    return ListView(
      padding: pagePadding(context),
      children: [
        ...group(l10n.settingsGroupQuran, [
          AppTileCard(
            icon: Icons.palette_outlined,
            title: l10n.displayOptions,
            subtitle: l10n.settingsViewHint,
            onTap: () => context.push(AppRoute.settingsView.path),
          ),
          if (features.has(AppFeature.offlineMushaf) ||
              features.has(AppFeature.tafsir) ||
              features.recites)
            AppTileCard(
              icon: Icons.download_for_offline_outlined,
              title: l10n.offlineHubTitle,
              subtitle: l10n.offlineHubSubtitle,
              onTap: () => context.push(AppRoute.settingsDownloads.path),
            ),
        ]),
        ...group(l10n.settingsGroupPrayer, [
          if (features.has(AppFeature.prayerTimes))
            AppTileCard(
              icon: Icons.schedule,
              title: l10n.settingsPrayerTimes,
              subtitle: l10n.settingsPrayerTimesHint,
              onTap: () => context.go(AppRoute.prayerTimes.path),
            ),
          if (features.has(AppFeature.adhan))
            AppTileCard(
              icon: Icons.volume_up_outlined,
              title: l10n.adhanTitle,
              subtitle: l10n.adhanTileSubtitle,
              onTap: () => context.push(AppRoute.adhan.path),
            ),
          // Right under the adhan's. It comes with the prayer times, as its page
          // does, whether or not the adhan's sound is on.
          if (features.has(AppFeature.prayerTimes))
            AppTileCard(
              icon: Icons.record_voice_over_outlined,
              title: l10n.iqamaPageTitle,
              subtitle: l10n.iqamaTileSubtitle,
              onTap: () => context.push(AppRoute.iqama.path),
            ),
          if (features.has(AppFeature.prayerAlarms))
            AppTileCard(
              icon: Icons.alarm_outlined,
              title: l10n.alarmsTitle,
              subtitle: l10n.alarmsTileSubtitle,
              onTap: () => context.push(AppRoute.prayerAlarms.path),
            ),
          if (features.has(AppFeature.mosques))
            AppTileCard(
              icon: Icons.place_outlined,
              title: l10n.mosquesTitle,
              subtitle: l10n.mosquesTileSubtitle,
              onTap: () => context.push(AppRoute.mosques.path),
            ),
        ]),
        ...group(l10n.settingsGroupGeneral, [
          if (features.has(AppFeature.reminders))
            AppTileCard(
              icon: Icons.notifications_none_outlined,
              title: l10n.adhkarReminders,
              subtitle: l10n.settingsRemindersHint,
              onTap: () => context.push(AppRoute.reminders.path),
            ),
          if (features.has(AppFeature.homeWidgets))
            AppTileCard(
              icon: Icons.widgets_outlined,
              title: l10n.widgetsTitle,
              subtitle: l10n.widgetsIntro,
              onTap: () => context.push(AppRoute.widgets.path),
            ),
          AppTileCard(
            icon: Icons.shield_outlined,
            title: l10n.privacy,
            subtitle: l10n.settingsPrivacyHint,
            onTap: () => context.push(AppRoute.settingsPrivacy.path),
          ),
        ]),
        if (email.isNotEmpty || phone.isNotEmpty) ...[
          AppSectionHeader(title: l10n.contactUs),
          if (phone.isNotEmpty)
            AppTileCard(
              icon: Icons.chat_outlined,
              title: l10n.contactWhatsApp,
              subtitle: '\u2066+$phone\u2069',
              onTap: () =>
                  openLinkOrSay(context, ref, AppConfig.whatsApp(phone)),
            ),
          if (phone.isNotEmpty && email.isNotEmpty)
            const SizedBox(height: AppTokens.spaceMedium),
          if (email.isNotEmpty)
            AppTileCard(
              icon: Icons.mail_outline,
              title: l10n.contactEmail,
              subtitle: '\u2066$email\u2069',
              onTap: () => openLinkOrSay(context, ref, AppConfig.mail(email)),
            ),
        ],
        const SizedBox(height: AppTokens.spaceMedium),
        // To the page of the store this install came from; hidden when that
        // store has no page for the app yet.
        if (ref.watch(canRateProvider)) ...[
          AppTileCard(
            icon: Icons.star_outline,
            title: l10n.rateApp,
            subtitle: l10n.rateAppHint,
            onTap: () => unawaited(_rate(context, ref)),
          ),
          const SizedBox(height: AppTokens.spaceMedium),
        ],
        // Only when a store has the app: otherwise there is nothing to send.
        if (appShareText(l10n, ref.watch(storeLinksProvider)) case final text?
            when features.has(AppFeature.shareApp)) ...[
          AppTileCard(
            icon: Icons.ios_share_outlined,
            title: l10n.shareApp,
            subtitle: l10n.shareAppHint,
            onTap: () => unawaited(ref.read(sharerProvider).shareText(text)),
          ),
          const SizedBox(height: AppTokens.spaceMedium),
        ],
        // The version, to quote when writing to us. The licences and sources
        // are under Privacy.
        if (ref.watch(appVersionProvider).value case final version?)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppTokens.spaceSmall),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: AppTokens.spaceSmall,
              children: [
                const AppIcon(size: AppTokens.iconInButton),
                Flexible(
                  child: Text(
                    l10n.appVersion(l10n.appTitle, version.version),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Opens the rating page of the store this install came from, and says so in
/// a snack bar when nothing on the phone could. A rating given marks the card
/// as answered for good.
Future<void> _rate(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final failed = context.l10n.ratePageFailed;
  final opened = await ref.read(ratingOpenerProvider)();
  if (!context.mounted) return;
  if (opened) {
    unawaited(ref.read(ratingProvider.notifier).rated());
  } else {
    messenger?.showSnackBar(AppSnackBar(failed));
  }
}
