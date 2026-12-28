import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/widgets/app_page_scaffold.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/keep_screen_awake.dart';
import '../application/adhkar_providers.dart';
import '../application/dhikr_counter.dart';
import '../domain/adhkar_collection.dart';
import 'adhkar_complete_card.dart';
import '../../settings/presentation/reading_text_pinch.dart';
import 'adhkar_finish_button.dart';
import 'adhkar_progress_strip.dart';
import 'dhikr_card.dart';
import 'favorite_button.dart';

/// Reads one collection and counts each dhikr as the person says it.
class AdhkarSessionPage extends ConsumerWidget {
  /// Creates the page for the collection with [collectionId].
  const AdhkarSessionPage({super.key, required this.collectionId});

  /// Id of the collection to show.
  final String collectionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final language = Localizations.localeOf(context).languageCode;
    final catalog = ref.watch(adhkarCatalogProvider);
    final collection = catalog.value?.byId(collectionId);
    // Counting is hands-busy; the screen must not sleep mid-list.
    return KeepScreenAwake(
      child: AppPageScaffold(
        title: collection?.title(language) ?? l10n.toolsAdhkar,
        // The bundled list comes in a moment: until then the page shows no
        // placeholder, and the bar says it is loading.
        loading: catalog.isLoading && !catalog.hasValue,
        body: Builder(
          builder: (context) {
            if (catalog.hasError || (catalog.hasValue && collection == null)) {
              return EmptyState(
                icon: Icons.error_outline,
                title: l10n.adhkarLoadError,
                message: '',
                actionLabel: l10n.retry,
                onAction: () => ref.invalidate(adhkarCatalogProvider),
              );
            }
            if (collection == null) return const SizedBox.shrink();
            return ContentContainer(child: _Session(collection: collection));
          },
        ),
      ),
    );
  }
}

class _Session extends ConsumerStatefulWidget {
  const _Session({required this.collection});

  final AdhkarCollection collection;

  @override
  ConsumerState<_Session> createState() => _SessionState();
}

class _SessionState extends ConsumerState<_Session> {
  late final List<GlobalKey> _keys = [
    for (final _ in widget.collection.entries) GlobalKey(),
  ];
  final GlobalKey _completeKey = GlobalKey();

  Future<void> _count(int index) async {
    final outcome = await countDhikr(
      ref,
      widget.collection,
      widget.collection.entries[index],
    );
    if (outcome == CountOutcome.finishedDhikr ||
        outcome == CountOutcome.finishedList) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _advance(index));
    }
  }

  /// Brings the next unfinished dhikr into view, or the closing message when
  /// everything is done.
  void _advance(int from) {
    if (!mounted) return;
    final collection = widget.collection;
    final progress = ref.read(collectionProgressProvider(collection));
    GlobalKey? target;
    if (progress.complete) {
      target = _completeKey;
    } else {
      final after = ref.read(afterPrayerProvider);
      // A dhikr said only after another prayer is passed by.
      final counts = [
        for (final entry in collection.entries)
          entry.isExcludedAfter(after) ||
              ref.read(dhikrCountProvider((collection, entry))) >= entry.repeat,
      ];
      for (var i = from + 1; i < counts.length; i++) {
        if (!counts[i]) {
          target = _keys[i];
          break;
        }
      }
    }
    final context = target?.currentContext;
    if (context == null) return;
    final still = MediaQuery.disableAnimationsOf(this.context);
    Scrollable.ensureVisible(
      context,
      alignment: 0.05,
      duration: still ? Duration.zero : const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final collection = widget.collection;
    final padding = pagePadding(context);
    final progress = ref.watch(collectionProgressProvider(collection));
    final next = progress.complete
        ? ref.watch(nextCollectionProvider(collection))
        : null;
    return Column(
      children: [
        Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            padding.start,
            padding.top,
            padding.end,
            8,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AdhkarProgressStrip(
                done: progress.doneEntries,
                total: progress.totalEntries,
                fraction: progress.fraction,
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  FavoriteButton(collectionId: collection.id),
                  if (!progress.complete)
                    Flexible(child: AdhkarFinishButton(collection: collection)),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: ReadingTextPinch(
            child: ListView(
              padding: EdgeInsetsDirectional.fromSTEB(
                padding.start,
                4,
                padding.end,
                padding.bottom,
              ),
              children: [
                for (var i = 0; i < collection.entries.length; i++)
                  Padding(
                    key: _keys[i],
                    padding: const EdgeInsets.only(bottom: 12),
                    child: DhikrCard(
                      collection: collection,
                      dhikr: collection.entries[i],
                      number: i + 1,
                      onCount: () => _count(i),
                      onUndo: () => ref
                          .read(adhkarProgressProvider.notifier)
                          .decrement(collection, collection.entries[i]),
                      onReset: () => ref
                          .read(adhkarProgressProvider.notifier)
                          .resetDhikr(collection, collection.entries[i]),
                    ),
                  ),
                if (progress.complete)
                  AdhkarCompleteCard(
                    key: _completeKey,
                    title: collection.title(
                      Localizations.localeOf(context).languageCode,
                    ),
                    onRestart: () => ref
                        .read(adhkarProgressProvider.notifier)
                        .reset(collection),
                    nextTitle: next?.title(
                      Localizations.localeOf(context).languageCode,
                    ),
                    onNext: next == null
                        ? null
                        : () => context.pushReplacement(
                            AppRoute.adhkarSessionPath(next.id),
                          ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
