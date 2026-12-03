import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';
import '../diagnostics/app_logger.dart';
import '../theme/app_platform.dart';
import 'link_opener.dart';

/// Opens [latitude], [longitude], named [label], in the phone's maps: Apple
/// Maps on iOS; on Android the map app the person chooses (Google Maps,
/// Petal Maps on a Huawei phone, …); Google's map on the web when no app
/// opens it.
Future<void> openPlaceInMaps(
  BuildContext context,
  WidgetRef ref, {
  required double latitude,
  required double longitude,
  required String label,
}) async {
  final app = context.isCupertino
      ? AppConfig.appleMaps(latitude, longitude, label)
      : AppConfig.geo(latitude, longitude, label);
  var opened = false;
  try {
    opened = await ref.read(linkOpenerProvider).open(app);
  } on Object catch (error) {
    AppLogger.debug('Map app not opened: ${error.runtimeType}');
  }
  if (opened || !context.mounted) return;
  await openLinkOrSay(context, ref, AppConfig.mapAt(latitude, longitude));
}
