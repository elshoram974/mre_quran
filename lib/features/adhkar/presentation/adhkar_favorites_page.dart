import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_page_scaffold.dart';
import '../../../core/widgets/empty_state.dart';
import '../../settings/presentation/reading_text_pinch.dart';
import '../application/adhkar_providers.dart';
import '../application/dhikr_counter.dart';
import '../application/favorites_provider.dart';
import '../domain/adhkar_progress.dart';
import 'dhikr_card.dart';

/// The adhkar and duas the person starred, the newest first, each under the
/// name of the list it is from, which opens that list.
class AdhkarFavoritesPage extends ConsumerWidget {
  /// Creates the page.
  const AdhkarFavoritesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final language = Localizations.localeOf(context).languageCode;
    final starred = ref.watch(favoriteDhikrsProvider).reversed.toList();
    final loading =
        ref.watch(adhkarCatalogProvider).isLoading ||
        ref.watch(adhkarFavoritesProvider).isLoading;
    return AppPageScaffold(
      title: l10n.adhkarFavoriteEntries,
      loading: loading,
      body: Builder(
        builder: (context) {
          if (starred.isEmpty) {
            if (loading) return const SizedBox.shrink();
            return EmptyState(
              icon: Icons.star_border_rounded,
              title: l10n.adhkarFavoriteNone,
              message: l10n.adhkarFavoriteNoneHint,
            );
          }
          return ContentContainer(
            child: ReadingTextPinch(
              child: ListView.separated(
                padding: pagePadding(context),
                itemCount: starred.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppTokens.spaceMedium),
                itemBuilder: (context, index) {
                  final (:collection, :dhikr) = starred[index];
                  void change(
                    void Function(AdhkarProgressNotifier progress) by,
                  ) => by(ref.read(adhkarProgressProvider.notifier));
                  return Column(
                    key: ValueKey(AdhkarProgress.key(collection, dhikr)),
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton(
                          onPressed: () => context.push(
                            AppRoute.adhkarSessionPath(collection.id),
                          ),
                          child: Text(collection.title(language)),
                        ),
                      ),
                      DhikrCard(
                        collection: collection,
                        dhikr: dhikr,
                        number: index + 1,
                        onCount: () => countDhikr(ref, collection, dhikr),
                        onUndo: () =>
                            change((p) => p.decrement(collection, dhikr)),
                        onReset: () =>
                            change((p) => p.resetDhikr(collection, dhikr)),
                      ),
                    ],
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
