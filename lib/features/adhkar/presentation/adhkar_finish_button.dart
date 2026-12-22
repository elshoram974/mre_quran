import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/haptics/haptics.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/sounds/count_sounds.dart';
import '../application/adhkar_providers.dart';
import '../domain/adhkar_collection.dart';

/// A quiet button that marks every dhikr of [collection] as read at once, for
/// the person who said the list elsewhere. It is a text button beside the
/// list's title, not the main action, so a tap on a counter never lands on it.
/// It asks nothing: counts only go up, and "start over" undoes it.
class AdhkarFinishButton extends ConsumerWidget {
  /// Creates the button for [collection]; [onFinished] runs once the whole
  /// list is saved as read.
  const AdhkarFinishButton({
    super.key,
    required this.collection,
    this.onFinished,
  });

  /// The list to finish.
  final AdhkarCollection collection;

  /// Called after the list is marked as read.
  final VoidCallback? onFinished;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return TextButton.icon(
      onPressed: () async {
        unawaited(Haptics.celebrate());
        unawaited(CountSounds.done());
        await ref.read(adhkarProgressProvider.notifier).finish(collection);
        onFinished?.call();
      },
      icon: const Icon(Icons.done_all_rounded),
      label: Text(l10n.adhkarFinish),
    );
  }
}
