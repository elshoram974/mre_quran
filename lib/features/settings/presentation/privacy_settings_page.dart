import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';

import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/push/push_providers.dart';
import '../../../core/widgets/app_group_card.dart';
import '../../../core/widgets/app_page_scaffold.dart';
import '../../../core/widgets/app_switch_tile.dart';
import '../../../core/widgets/app_tile_card.dart';
import '../../reminders/presentation/notifications_off_notice.dart';
import '../application/settings_provider.dart';
import 'settings_body.dart';

/// What the app sends, the policy that says so, and the licences of what it
/// holds.
class PrivacySettingsPage extends ConsumerWidget {
  /// Creates the page.
  const PrivacySettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final notifier = ref.read(settingsProvider.notifier);
    final push = ref.watch(pushAvailableProvider).value ?? false;
    return AppPageScaffold(
      title: l10n.privacy,
      loading: settingsLoading(ref),
      body: ContentContainer(
        child: SettingsBody(
          builder: (context, settings) => ListView(
            padding: pagePadding(context),
            children: [
              // A switch on with the phone's notifications off says so.
              if (push && settings.announcementsEnabled)
                const NotificationsOffNotice(),
              AppGroupCard(
                children: [
                  AppSwitchTile(
                    value: settings.crashReportsEnabled,
                    onChanged: (value) => notifier.save(
                      settings.copyWith(crashReportsEnabled: value),
                    ),
                    icon: Icons.shield_outlined,
                    title: l10n.crashReports,
                    subtitle: l10n.crashReportsDescription,
                  ),
                  if (push)
                    AppSwitchTile(
                      value: settings.announcementsEnabled,
                      onChanged: (value) => notifier.save(
                        settings.copyWith(announcementsEnabled: value),
                      ),
                      icon: Icons.campaign_outlined,
                      title: l10n.pushAnnouncements,
                      subtitle: l10n.pushAnnouncementsDescription,
                    ),
                ],
              ),
              const SizedBox(height: AppTokens.spaceMedium),
              AppTileCard(
                icon: Icons.policy_outlined,
                title: l10n.privacyPolicy,
                subtitle: l10n.privacyPolicyDescription,
                onTap: () => context.push(AppRoute.privacyPolicy.path),
              ),
              // The licences sit with the policy: both say on what terms the
              // app holds what it holds.
              // Turned off from afar, the page stays reachable from the foot
              // of the policy: the licences ask that their credit be kept.
              if (ref.watch(featuresProvider).has(AppFeature.licences)) ...[
                const SizedBox(height: AppTokens.spaceMedium),
                AppTileCard(
                  icon: Icons.verified_outlined,
                  title: l10n.licencesTitle,
                  subtitle: l10n.licencesTileHint,
                  onTap: () => context.push(AppRoute.licences.path),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
