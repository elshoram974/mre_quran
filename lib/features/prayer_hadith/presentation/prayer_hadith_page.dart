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
    final isAyah = id == PrayerHadith.fridayAyahId;
    final AsyncValue<Object?> book = isAyah
        ? ref.watch(fridayAyahProvider)
        : ref.watch(prayerHadithBookProvider);
    final hadith = switch (book.value) {
      final PrayerHadith ayah => ayah,
      final PrayerHadithBook list => list.byId(id),
      _ => null,
    };
    return AppPageScaffold(
      title: hadith?.ayah == null
          ? l10n.prayerHadithPageTitle
          : l10n.prayerAyahPageTitle,
      loading: book.isLoading && !book.hasValue,
      body: book.isLoading && !book.hasValue
          ? const SizedBox.shrink()
          : book.hasError
          ? EmptyState(
              icon: Icons.error_outline,
              title: l10n.arbaeenLoadError,
              message: '',
              actionLabel: l10n.retry,
              onAction: () => ref.invalidate(
                isAyah ? fridayAyahProvider : prayerHadithBookProvider,
              ),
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
              PrayerHadithText.words(hadith),
              style: theme.textTheme.titleLarge?.copyWith(
                fontFamily: hadith.ayah == null
                    ? null
                    : AppTokens.quranFontFamily,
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
              onPressed: () => unawaited(
                _copy(context, '${PrayerHadithText.words(hadith)}\n$credit'),
              ),
              icon: const Icon(Icons.copy_outlined),
              label: Text(
                hadith.ayah == null
                    ? l10n.prayerHadithCopy
                    : l10n.prayerAyahCopy,
              ),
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
