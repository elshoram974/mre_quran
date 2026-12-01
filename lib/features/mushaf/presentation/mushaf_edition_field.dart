import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_directional_icon.dart';
import '../../../core/widgets/app_select_field.dart';
import '../../settings/application/settings_provider.dart';
import '../../settings/domain/app_settings.dart';
import 'saved_pages_summary.dart';
import '../application/svg_page_providers.dart';

/// Chooses the reading the reader shows, printed or typeset, and says what a
/// reading other than the app's own text cannot do.
///
/// Each reading in the list shows how much of it is on the phone, as a ring
/// and in words; under the field, the chosen one's pages and the room they
/// take lead to the page where readings are downloaded and deleted.
class MushafEditionField extends ConsumerWidget {
  /// Creates the field.
  const MushafEditionField({super.key, this.savedPages = true});

  /// Whether each reading shows how much of its printed Mushaf is on the
  /// phone. Off for the typeset text, which is always in the app.
  final bool savedPages;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final settings = ref.watch(settingsProvider).value ?? const AppSettings();
    // The one shown: the one chosen, unless it is hidden from afar.
    final edition = ref.watch(printedEditionProvider);
    final editions = ref.watch(availableEditionsProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSelectField<MushafEdition>(
          label: l10n.mushafEdition,
          value: edition,
          options: [
            for (final option in editions)
              AppSelectOption(
                value: option,
                label: option.name(l10n.localeName),
                icon: Icons.menu_book_outlined,
                leading: savedPages ? SavedPagesRing(edition: option) : null,
                detail: savedPages
                    ? SavedPagesLine(edition: option, withSize: true)
                    : null,
              ),
          ],
          onChanged: (value) => ref
              .read(settingsProvider.notifier)
              .save(settings.copyWith(mushafEdition: value)),
        ),
        // The chosen reading on the phone, and where to download or free it.
        if (savedPages)
          ListTile(
            contentPadding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppTokens.spaceTiny,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTokens.radiusField),
            ),
            leading: SavedPagesRing(
              edition: edition,
              size: AppTokens.iconMedium,
            ),
            minLeadingWidth: AppTokens.iconMedium,
            title: SavedPagesLine(
              edition: edition,
              withSize: true,
              style: theme.textTheme.bodyMedium,
            ),
            subtitle: Text(
              l10n.savedPagesManage,
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
            trailing: const AppForwardChevron(),
            onTap: () => context.push(AppRoute.settingsOffline.path),
          ),
        if (!edition.matchesAppText)
          Padding(
            padding: const EdgeInsetsDirectional.only(
              top: AppTokens.spaceSmall,
            ),
            child: Text(
              l10n.editionLimitedNote,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }
}
