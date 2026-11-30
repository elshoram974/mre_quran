import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/app_page_scaffold.dart';
import '../../../core/widgets/empty_state.dart';

/// The prayer guide of the Tools tab: how each prayer is prayed.
class PrayerGuidePage extends StatelessWidget {
  /// Creates the page.
  const PrayerGuidePage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppPageScaffold(
      title: l10n.toolsPrayer,
      body: EmptyState(
        icon: Icons.mosque_outlined,
        title: l10n.prayerGuideSoon,
        message: '',
      ),
    );
  }
}
