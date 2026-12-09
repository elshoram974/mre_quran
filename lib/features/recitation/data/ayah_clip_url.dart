import '../../../core/config/app_config.dart';
import '../domain/ayah_clip.dart';
import '../domain/recitation_item.dart';
import '../domain/reciter.dart';

/// Where [clip] of [reciter] is on the server.
Uri ayahClipUri(Reciter reciter, AyahClip clip) =>
    Uri.parse('${AppConfig.recitationBase}${reciter.folder}/${clip.fileName}');

/// Where the basmala of [reciter] is on the server. Throws [StateError] when
/// the reciter has none.
Uri basmalaClipUri(Reciter reciter) {
  final file = reciter.basmalaFile;
  if (file == null) throw StateError('${reciter.id} has no basmala file');
  return Uri.parse('${AppConfig.recitationBase}${reciter.folder}/$file');
}

/// Where [item] is on the server: its ayah, or with [basmala] the basmala
/// that opens it.
Uri recitationItemUri(RecitationItem item, {bool basmala = false}) => basmala
    ? basmalaClipUri(item.reciter)
    : ayahClipUri(item.reciter, item.clip);
