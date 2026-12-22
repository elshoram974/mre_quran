import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_notice.dart';
import '../../permissions/domain/app_permission.dart';
import '../../permissions/presentation/permission_how_button.dart';
import '../application/notification_access_provider.dart';

/// Red and boxed while the phone keeps the app's notifications off, for a page
/// with something switched on that would not arrive: its button allows them,
/// and opens the system settings once the phone no longer asks. Nothing while
/// they are allowed.
class NotificationsOffNotice extends ConsumerStatefulWidget {
  /// Creates the notice.
  const NotificationsOffNotice({super.key});

  @override
  ConsumerState<NotificationsOffNotice> createState() =>
      _NotificationsOffNoticeState();
}

class _NotificationsOffNoticeState
    extends ConsumerState<NotificationsOffNotice> {
  /// The phone said no to asking: the button opens the settings from then on.
  bool _refused = false;

  Future<void> _allow() async {
    if (_refused) return ref.read(appSettingsOpenerProvider)();
    final granted = await ref
        .read(notificationsAllowedProvider.notifier)
        .request();
    if (mounted && !granted) setState(() => _refused = true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final allowed = ref.watch(notificationsAllowedProvider).value ?? true;
    if (allowed) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: AppTokens.spaceMedium),
      child: AppNotice(
        l10n.notificationsOffNote,
        important: true,
        action: Wrap(
          spacing: AppTokens.spaceSmall,
          runSpacing: AppTokens.spaceSmall,
          children: [
            FilledButton(
              onPressed: _allow,
              child: Text(
                _refused
                    ? l10n.notificationsOpenSettings
                    : l10n.notificationsAllow,
              ),
            ),
            const PermissionHowButton(AppPermission.notifications),
          ],
        ),
      ),
    );
  }
}
