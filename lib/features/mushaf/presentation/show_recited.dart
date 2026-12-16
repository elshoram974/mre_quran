import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../application/reader_immersive_provider.dart';
import '../application/recitation_follow.dart';

/// Opens the Mushaf on the ayah being recited and follows the reciter there:
/// its pages turn by themselves and the ayah is highlighted. The reader's bars
/// are put away, so the whole page is there to read along: the player floats
/// over its last lines, and a tap on the page brings it back.
///
/// Everything it needs is read before it first waits, so a sheet may close
/// itself as soon as this is called.
Future<void> showRecitedInMushaf(BuildContext context, WidgetRef ref) async {
  final router = GoRouter.of(context);
  ref.read(readerImmersiveProvider.notifier).hide();
  await ref.read(readerDetachedProvider.notifier).catchUp();
  router.go(AppRoute.reader.path);
}
