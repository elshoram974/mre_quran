import 'package:mre_quran/features/recitation/domain/reciter.dart';

/// The reciters offered for recitation, grouped by qiraa.
///
/// All folders were verified to answer 200 for `001001.mp3` and `114006.mp3`
/// on 2026-12-09; the two teaching recitations for every ayah of Al-Fatiha and
/// Juz Amma on 2026-12-16. Each [Reciter.mirrors] entry was checked on 2026-12-10 to
/// carry the same files, byte for byte, for ayahs across the Mushaf (D-135).
/// Al-Muaiqly, Al-Budair, Mustafa Ismail, Al-Minshawi's teaching recitation
/// and the Warsh reciters have none.
abstract final class RecitersCatalogue {
  /// Every reciter, Hafs first, then Warsh.
  static const List<Reciter> all = [
    Reciter(
      id: 'alafasy',
      qiraaId: 'hafs',
      names: {'ar': 'مشاري راشد العفاسي', 'en': 'Mishary Alafasy'},
      folder: 'Alafasy_128kbps',
      kbps: 128,
      basmalaFile: 'bismillah.mp3',
      mirrors: [IslamicNetworkMirror('ar.alafasy'), QuranicAudioMirror()],
    ),
    Reciter(
      id: 'husary',
      qiraaId: 'hafs',
      names: {
        'ar': 'محمود خليل الحصري (مرتل)',
        'en': 'Mahmoud Khalil Al-Husary',
      },
      folder: 'Husary_128kbps',
      kbps: 128,
      basmalaFile: 'bismillah.mp3',
      mirrors: [IslamicNetworkMirror('ar.husary'), QuranicAudioMirror()],
    ),
    Reciter(
      id: 'husary-mujawwad',
      qiraaId: 'hafs',
      names: {'ar': 'محمود خليل الحصري (مجوّد)', 'en': 'Al-Husary (Mujawwad)'},
      folder: 'Husary_128kbps_Mujawwad',
      kbps: 128,
      basmalaFile: '001001.mp3',
      mirrors: [QuranicAudioMirror()],
    ),
    Reciter(
      id: 'husary-muallim',
      qiraaId: 'hafs',
      names: {
        'ar': 'محمود خليل الحصري (المعلّم)',
        'en': 'Al-Husary (Teaching)',
      },
      folder: 'Husary_Muallim_128kbps',
      kbps: 128,
      basmalaFile: '001001.mp3',
      mirrors: [QuranicAudioMirror()],
    ),
    Reciter(
      id: 'minshawi',
      qiraaId: 'hafs',
      names: {
        'ar': 'محمد صديق المنشاوي (مرتل)',
        'en': 'Mohamed Siddiq Al-Minshawi',
      },
      folder: 'Minshawy_Murattal_128kbps',
      kbps: 128,
      basmalaFile: '001001.mp3',
      mirrors: [IslamicNetworkMirror('ar.minshawi'), QuranicAudioMirror()],
    ),
    Reciter(
      id: 'minshawi-mujawwad',
      qiraaId: 'hafs',
      names: {
        'ar': 'محمد صديق المنشاوي (مجوّد)',
        'en': 'Al-Minshawi (Mujawwad)',
      },
      folder: 'Minshawy_Mujawwad_192kbps',
      kbps: 192,
      basmalaFile: '001001.mp3',
      mirrors: [QuranicAudioMirror()],
    ),
    Reciter(
      id: 'minshawi-teacher',
      qiraaId: 'hafs',
      names: {
        'ar': 'المنشاوي (المعلّم مع ترديد الأطفال)',
        'en': 'Al-Minshawi (with children)',
      },
      folder: 'Minshawy_Teacher_128kbps',
      kbps: 128,
      basmalaFile: '001001.mp3',
    ),
    Reciter(
      id: 'abdulbasit',
      qiraaId: 'hafs',
      names: {
        'ar': 'عبد الباسط عبد الصمد (مرتل)',
        'en': 'Abdul Basit Abdus-Samad',
      },
      folder: 'Abdul_Basit_Murattal_192kbps',
      kbps: 192,
      basmalaFile: '001001.mp3',
      mirrors: [QuranicAudioMirror()],
    ),
    Reciter(
      id: 'abdulbasit-mujawwad',
      qiraaId: 'hafs',
      names: {
        'ar': 'عبد الباسط عبد الصمد (مجوّد)',
        'en': 'Abdul Basit (Mujawwad)',
      },
      folder: 'Abdul_Basit_Mujawwad_128kbps',
      kbps: 128,
      basmalaFile: '001001.mp3',
      mirrors: [QuranicAudioMirror()],
    ),
    Reciter(
      id: 'hudhaify',
      qiraaId: 'hafs',
      names: {'ar': 'علي الحذيفي', 'en': 'Ali Al-Hudhaify'},
      folder: 'Hudhaify_128kbps',
      kbps: 128,
      basmalaFile: 'bismillah.mp3',
      mirrors: [IslamicNetworkMirror('ar.hudhaify'), QuranicAudioMirror()],
    ),
    Reciter(
      id: 'sudais',
      qiraaId: 'hafs',
      names: {'ar': 'عبد الرحمن السديس', 'en': 'Abdur-Rahman As-Sudais'},
      folder: 'Abdurrahmaan_As-Sudais_192kbps',
      kbps: 192,
      basmalaFile: '001001.mp3',
      mirrors: [
        IslamicNetworkMirror('ar.abdurrahmaansudais'),
        QuranicAudioMirror(),
      ],
    ),
    Reciter(
      id: 'shuraym',
      qiraaId: 'hafs',
      names: {'ar': 'سعود الشريم', 'en': 'Saud Ash-Shuraym'},
      folder: 'Saood_ash-Shuraym_128kbps',
      kbps: 128,
      basmalaFile: 'bismillah.mp3',
      mirrors: [QuranicAudioMirror()],
    ),
    Reciter(
      id: 'muaiqly',
      qiraaId: 'hafs',
      names: {'ar': 'ماهر المعيقلي', 'en': 'Maher Al-Muaiqly'},
      folder: 'MaherAlMuaiqly128kbps',
      kbps: 128,
      basmalaFile: '001001.mp3',
    ),
    Reciter(
      id: 'shatri',
      qiraaId: 'hafs',
      names: {'ar': 'أبو بكر الشاطري', 'en': 'Abu Bakr Ash-Shaatree'},
      folder: 'Abu_Bakr_Ash-Shaatree_128kbps',
      kbps: 128,
      basmalaFile: 'bismillah.mp3',
      mirrors: [IslamicNetworkMirror('ar.shaatree'), QuranicAudioMirror()],
    ),
    Reciter(
      id: 'rifai',
      qiraaId: 'hafs',
      names: {'ar': 'هاني الرفاعي', 'en': 'Hani Ar-Rifai'},
      folder: 'Hani_Rifai_192kbps',
      kbps: 192,
      basmalaFile: 'bismillah.mp3',
      mirrors: [IslamicNetworkMirror('ar.hanirifai'), QuranicAudioMirror()],
    ),
    Reciter(
      id: 'ghamdi',
      qiraaId: 'hafs',
      names: {'ar': 'سعد الغامدي', 'en': 'Saad Al-Ghamdi'},
      folder: 'Ghamadi_40kbps',
      kbps: 40,
      basmalaFile: 'bismillah.mp3',
      mirrors: [QuranicAudioMirror()],
    ),
    Reciter(
      id: 'ayyoub',
      qiraaId: 'hafs',
      names: {'ar': 'محمد أيوب', 'en': 'Muhammad Ayyoub'},
      folder: 'Muhammad_Ayyoub_128kbps',
      kbps: 128,
      basmalaFile: 'bismillah.mp3',
      mirrors: [QuranicAudioMirror()],
    ),
    Reciter(
      id: 'budair',
      qiraaId: 'hafs',
      names: {'ar': 'صلاح البدير', 'en': 'Salah Al-Budair'},
      folder: 'Salah_Al_Budair_128kbps',
      kbps: 128,
      basmalaFile: '001001.mp3',
    ),
    Reciter(
      id: 'tablawi',
      qiraaId: 'hafs',
      names: {'ar': 'محمد الطبلاوي', 'en': 'Mohammad Al-Tablawi'},
      folder: 'Mohammad_al_Tablaway_128kbps',
      kbps: 128,
      basmalaFile: '001001.mp3',
      mirrors: [QuranicAudioMirror()],
    ),
    Reciter(
      id: 'mustafa-ismail',
      qiraaId: 'hafs',
      names: {'ar': 'مصطفى إسماعيل', 'en': 'Mustafa Ismail'},
      folder: 'Mustafa_Ismail_48kbps',
      kbps: 48,
      basmalaFile: '001001.mp3',
    ),
    Reciter(
      id: 'dussary',
      qiraaId: 'hafs',
      names: {'ar': 'ياسر الدوسري', 'en': 'Yasser Ad-Dussary'},
      folder: 'Yasser_Ad-Dussary_128kbps',
      kbps: 128,
      basmalaFile: '001001.mp3',
      mirrors: [QuranicAudioMirror()],
    ),
    Reciter(
      id: 'warsh-dosary',
      qiraaId: 'warsh',
      names: {'ar': 'إبراهيم الدوسري', 'en': 'Ibrahim Al-Dosary'},
      folder: 'warsh/warsh_ibrahim_aldosary_128kbps',
      kbps: 128,
    ),
    Reciter(
      id: 'warsh-jazaery',
      qiraaId: 'warsh',
      names: {'ar': 'ياسين الجزائري', 'en': 'Yassin Al-Jazaery'},
      folder: 'warsh/warsh_yassin_al_jazaery_64kbps',
      kbps: 64,
    ),
    Reciter(
      id: 'warsh-abdulbasit',
      qiraaId: 'warsh',
      names: {'ar': 'عبد الباسط عبد الصمد', 'en': 'Abdul Basit Abdus-Samad'},
      folder: 'warsh/warsh_Abdul_Basit_128kbps',
      kbps: 128,
    ),
  ];

  /// The reciters of [qiraaId], in catalogue order.
  static List<Reciter> of(String qiraaId) =>
      all.where((Reciter r) => r.qiraaId == qiraaId).toList(growable: false);

  /// The reciter with [id], or null when unknown.
  static Reciter? byId(String id) {
    for (final Reciter r in all) {
      if (r.id == id) return r;
    }
    return null;
  }

  /// The first reciter of [qiraaId].
  static Reciter defaultOf(String qiraaId) => of(qiraaId).first;
}
