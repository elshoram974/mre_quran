import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_page_scaffold.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../../core/widgets/app_surface_card.dart';
import '../../../core/widgets/empty_state.dart';
import '../../settings/application/digits_provider.dart';
import '../application/prayer_hadith_providers.dart';
import '../application/prayer_hadith_text.dart';
import '../domain/prayer_hadith.dart';

/// The hadith a prayer reminder showed, read large: its words, who narrated
/// them and where they are collected, with a button to copy them. It is where
/// a tap on the notice leads.
class PrayerHadithPage extends ConsumerWidget {
  /// Creates the page for the hadith [id].
  const PrayerHadithPage({super.key, required this.id});

  /// The hadith's id in the list.
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final book = ref.watch(prayerHadithBookProvider);
    final hadith = book.value?.byId(id);
    return AppPageScaffold(
      title: l10n.prayerHadithPageTitle,
      loading: book.isLoading && !book.hasValue,
      body: book.isLoading && !book.hasValue
          ? const SizedBox.shrink()
          : book.hasError
          ? EmptyState(
              icon: Icons.error_outline,
              title: l10n.arbaeenLoadError,
              message: '',
              actionLabel: l10n.retry,
              onAction: () => ref.invalidate(prayerHadithBookProvider),
            )
          : hadith == null
          ? EmptyState(
              icon: Icons.menu_book_outlined,
              title: l10n.prayerHadithMissing,
              message: '',
            )
          : _HadithView(hadith: hadith),
    );
  }
}

class _HadithView extends ConsumerWidget {
  const _HadithView({required this.hadith});

  final PrayerHadith hadith;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final number = ref.watch(digitsFormatterProvider);
    final credit = PrayerHadithText.credit(l10n, hadith, number);
    return ContentContainer(
      maxWidth: AppTokens.readingMaxWidth,
      child: ListView(
        padding: pagePadding(context),
        children: [
          AppSurfaceCard(
            padding: const EdgeInsetsDirectional.all(AppTokens.cardPadding),
            child: Text(
              hadith.text,
              style: theme.textTheme.titleLarge?.copyWith(
                fontSize: AppTokens.adhkarFontSize,
                height: AppTokens.adhkarLineHeight,
              ),
            ),
          ),
          const SizedBox(height: AppTokens.spaceMedium),
          Text(
            credit,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: AppTokens.evidenceLineHeight,
            ),
          ),
          const SizedBox(height: AppTokens.spaceLarge),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: FilledButton.tonalIcon(
              key: const ValueKey('prayer-hadith-copy'),
              onPressed: () =>
                  unawaited(_copy(context, '${hadith.text}\n$credit')),
              icon: const Icon(Icons.copy_outlined),
              label: Text(l10n.prayerHadithCopy),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _copy(BuildContext context, String text) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final message = context.l10n.arbaeenCopied;
    await Clipboard.setData(ClipboardData(text: text));
    messenger?.showSnackBar(AppSnackBar(message));
  }
}
