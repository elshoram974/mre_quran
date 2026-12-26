import 'package:mre_quran/features/recitation/data/reciters_catalogue.dart';
import 'package:mre_quran/features/recitation/domain/reciter.dart';

/// Has every reciter who has a file for each ayah play from those alone, so a
/// test is of the player of such files, which still plays for them when their
/// surah recordings cannot be had (D-258). Call it first in `main`.
void usePerAyahReciters() {
  RecitersCatalogue.debugReciters = null;
  RecitersCatalogue.debugReciters = <Reciter>[
    for (final r in RecitersCatalogue.all)
      if (r.isSurahRecording && r.hasAyahClips)
        Reciter(
          id: r.id,
          sheikhId: r.sheikhId,
          qiraaId: r.qiraaId,
          names: r.names,
          folder: r.folder,
          kbps: r.kbps,
          style: r.style,
          basmalaFile: r.basmalaFile,
          basmalaInFirstAyah: r.basmalaInFirstAyah,
          basmalaAddedLater: r.basmalaAddedLater,
          mirrors: r.mirrors,
        )
      else
        r,
  ];
}
