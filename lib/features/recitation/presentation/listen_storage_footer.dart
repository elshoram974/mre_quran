import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../application/recitation_storage_providers.dart';

/// The line at the foot of the Listen page about what is kept on the phone;
/// the way to the storage page is in the app bar. The first time the page
/// shows, the cap on that storage begins to be kept.
class ListenStorageFooter extends ConsumerStatefulWidget {
  /// Creates the footer.
  const ListenStorageFooter({super.key});

  @override
  ConsumerState<ListenStorageFooter> createState() =>
      _ListenStorageFooterState();
}

class _ListenStorageFooterState extends ConsumerState<ListenStorageFooter> {
  @override
  void initState() {
    super.initState();
    // Not at launch: when the person first comes to Listen, and the app is
    // idle after the frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(recitationStorageKeeperProvider).start();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Text(
      l10n.listenStorage,
      textAlign: TextAlign.center,
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}
