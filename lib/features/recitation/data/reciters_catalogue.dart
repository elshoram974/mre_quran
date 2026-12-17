import 'package:mre_quran/features/recitation/domain/reciter.dart';

/// The reciters offered for recitation, grouped by qiraa.
///
/// All folders were verified to answer 200 for `001001.mp3` and `114006.mp3`
/// on 2026-12-09; the two teaching recitations for every ayah of Al-Fatiha and
/// Juz Amma on 2026-12-16. Each [Reciter.mirrors] entry was checked on 2026-12-10 to
/// carry the same files, byte for byte, for ayahs across the Mushaf (D-135).
/// Al-Muaiqly, Al-Budair, Mustafa Ismail, Al-Minshawi's teaching recitation,
/// the reciters added on 2026-12-17 and the Warsh reciters have none.
///
/// The reciters added on 2026-12-17 (Al-Ajmi, Fares Abbad, Al-Qatami, Al-Matroud,
/// Ali Jaber, Jibreel, Bukhatir and Basfar) were each checked to have all 6236
/// files, and a first ayah that opens at its first word (their basmala is the
/// recording of Al-Fatiha's first ayah, as for most of the others).
/// `docs/RECITERS.md` says where each comes from.
abstract final class RecitersCatalogue {
  /// Every reciter, Hafs first, then Warsh.
  static const List<Reciter> all = [
    Reciter(
      id: 'alafasy',
      sheikhId: 'alafasy',
      qiraaId: 'hafs',
      names: {'ar': 'مشاري راشد العفاسي', 'en': 'Mishary Alafasy'},
      folder: 'Alafasy_128kbps',
      kbps: 128,
      basmalaFile: 'bismillah.mp3',
      mirrors: [IslamicNetworkMirror('ar.alafasy'), QuranicAudioMirror()],
    ),
    Reciter(
      id: 'husary',
      sheikhId: 'husary',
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
      sheikhId: 'husary',
      style: ReciterStyle.mujawwad,
      qiraaId: 'hafs',
      names: {'ar': 'محمود خليل الحصري (مجوّد)', 'en': 'Al-Husary (Mujawwad)'},
      folder: 'Husary_128kbps_Mujawwad',
      kbps: 128,
      basmalaFile: '001001.mp3',
      mirrors: [QuranicAudioMirror()],
    ),
    Reciter(
      id: 'husary-muallim',
      sheikhId: 'husary',
      style: ReciterStyle.muallim,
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
      sheikhId: 'minshawi',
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
      sheikhId: 'minshawi',
      style: ReciterStyle.mujawwad,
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
      sheikhId: 'minshawi',
      style: ReciterStyle.muallimChildren,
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
      sheikhId: 'abdulbasit',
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
      sheikhId: 'abdulbasit',
      style: ReciterStyle.mujawwad,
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
      sheikhId: 'hudhaify',
      qiraaId: 'hafs',
      names: {'ar': 'علي الحذيفي', 'en': 'Ali Al-Hudhaify'},
      folder: 'Hudhaify_128kbps',
      kbps: 128,
      basmalaFile: 'bismillah.mp3',
      mirrors: [IslamicNetworkMirror('ar.hudhaify'), QuranicAudioMirror()],
    ),
    Reciter(
      id: 'sudais',
      sheikhId: 'sudais',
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
      sheikhId: 'shuraym',
      qiraaId: 'hafs',
      names: {'ar': 'سعود الشريم', 'en': 'Saud Ash-Shuraym'},
      folder: 'Saood_ash-Shuraym_128kbps',
      kbps: 128,
      basmalaFile: 'bismillah.mp3',
      mirrors: [QuranicAudioMirror()],
    ),
    Reciter(
      id: 'muaiqly',
      sheikhId: 'muaiqly',
      qiraaId: 'hafs',
      names: {'ar': 'ماهر المعيقلي', 'en': 'Maher Al-Muaiqly'},
      folder: 'MaherAlMuaiqly128kbps',
      kbps: 128,
      basmalaFile: '001001.mp3',
    ),
    Reciter(
      id: 'shatri',
      sheikhId: 'shatri',
      qiraaId: 'hafs',
      names: {'ar': 'أبو بكر الشاطري', 'en': 'Abu Bakr Ash-Shaatree'},
      folder: 'Abu_Bakr_Ash-Shaatree_128kbps',
      kbps: 128,
      basmalaFile: 'bismillah.mp3',
      mirrors: [IslamicNetworkMirror('ar.shaatree'), QuranicAudioMirror()],
    ),
    Reciter(
      id: 'rifai',
      sheikhId: 'rifai',
      qiraaId: 'hafs',
      names: {'ar': 'هاني الرفاعي', 'en': 'Hani Ar-Rifai'},
      folder: 'Hani_Rifai_192kbps',
      kbps: 192,
      basmalaFile: 'bismillah.mp3',
      mirrors: [IslamicNetworkMirror('ar.hanirifai'), QuranicAudioMirror()],
    ),
    Reciter(
      id: 'ghamdi',
      sheikhId: 'ghamdi',
      qiraaId: 'hafs',
      names: {'ar': 'سعد الغامدي', 'en': 'Saad Al-Ghamdi'},
      folder: 'Ghamadi_40kbps',
      kbps: 40,
      basmalaFile: 'bismillah.mp3',
      mirrors: [QuranicAudioMirror()],
    ),
    Reciter(
      id: 'ayyoub',
      sheikhId: 'ayyoub',
      qiraaId: 'hafs',
      names: {'ar': 'محمد أيوب', 'en': 'Muhammad Ayyoub'},
      folder: 'Muhammad_Ayyoub_128kbps',
      kbps: 128,
      basmalaFile: 'bismillah.mp3',
      mirrors: [QuranicAudioMirror()],
    ),
    Reciter(
      id: 'budair',
      sheikhId: 'budair',
      qiraaId: 'hafs',
      names: {'ar': 'صلاح البدير', 'en': 'Salah Al-Budair'},
      folder: 'Salah_Al_Budair_128kbps',
      kbps: 128,
      basmalaFile: '001001.mp3',
    ),
    Reciter(
      id: 'tablawi',
      sheikhId: 'tablawi',
      qiraaId: 'hafs',
      names: {'ar': 'محمد الطبلاوي', 'en': 'Mohammad Al-Tablawi'},
      folder: 'Mohammad_al_Tablaway_128kbps',
      kbps: 128,
      basmalaFile: '001001.mp3',
      mirrors: [QuranicAudioMirror()],
    ),
    Reciter(
      id: 'mustafa-ismail',
      sheikhId: 'mustafa-ismail',
      qiraaId: 'hafs',
      names: {'ar': 'مصطفى إسماعيل', 'en': 'Mustafa Ismail'},
      folder: 'Mustafa_Ismail_48kbps',
      kbps: 48,
      basmalaFile: '001001.mp3',
    ),
    Reciter(
      id: 'dussary',
      sheikhId: 'dussary',
      qiraaId: 'hafs',
      names: {'ar': 'ياسر الدوسري', 'en': 'Yasser Ad-Dussary'},
      folder: 'Yasser_Ad-Dussary_128kbps',
      kbps: 128,
      basmalaFile: '001001.mp3',
      mirrors: [QuranicAudioMirror()],
    ),
    Reciter(
      id: 'ajmi',
      sheikhId: 'ajmi',
      qiraaId: 'hafs',
      names: {'ar': 'أحمد العجمي', 'en': 'Ahmed Al-Ajmi'},
      folder: 'ahmed_ibn_ali_al_ajamy_128kbps',
      kbps: 128,
      basmalaFile: '001001.mp3',
    ),
    Reciter(
      id: 'fares-abbad',
      sheikhId: 'fares-abbad',
      qiraaId: 'hafs',
      names: {'ar': 'فارس عباد', 'en': 'Fares Abbad'},
      folder: 'Fares_Abbad_64kbps',
      kbps: 64,
      basmalaFile: '001001.mp3',
    ),
    Reciter(
      id: 'qatami',
      sheikhId: 'qatami',
      qiraaId: 'hafs',
      names: {'ar': 'ناصر القطامي', 'en': 'Nasser Al-Qatami'},
      folder: 'Nasser_Alqatami_128kbps',
      kbps: 128,
      basmalaFile: '001001.mp3',
    ),
    Reciter(
      id: 'matroud',
      sheikhId: 'matroud',
      qiraaId: 'hafs',
      names: {'ar': 'عبد الله المطرود', 'en': 'Abdullah Matroud'},
      folder: 'Abdullah_Matroud_128kbps',
      kbps: 128,
      basmalaFile: '001001.mp3',
    ),
    Reciter(
      id: 'ali-jaber',
      sheikhId: 'ali-jaber',
      qiraaId: 'hafs',
      names: {'ar': 'علي جابر', 'en': 'Ali Jaber'},
      folder: 'Ali_Jaber_64kbps',
      kbps: 64,
      basmalaFile: '001001.mp3',
    ),
    Reciter(
      id: 'jibreel',
      sheikhId: 'jibreel',
      qiraaId: 'hafs',
      names: {'ar': 'محمد جبريل', 'en': 'Muhammad Jibreel'},
      folder: 'Muhammad_Jibreel_128kbps',
      kbps: 128,
      basmalaFile: '001001.mp3',
    ),
    Reciter(
      id: 'bukhatir',
      sheikhId: 'bukhatir',
      qiraaId: 'hafs',
      names: {'ar': 'صلاح بوخاطر', 'en': 'Salah Bukhatir'},
      folder: 'Salaah_AbdulRahman_Bukhatir_128kbps',
      kbps: 128,
      basmalaFile: '001001.mp3',
    ),
    Reciter(
      id: 'basfar',
      sheikhId: 'basfar',
      qiraaId: 'hafs',
      names: {'ar': 'عبد الله بصفر', 'en': 'Abdullah Basfar'},
      folder: 'Abdullah_Basfar_192kbps',
      kbps: 192,
      basmalaFile: '001001.mp3',
    ),
    Reciter(
      id: 'warsh-dosary',
      sheikhId: 'warsh-dosary',
      qiraaId: 'warsh',
      names: {'ar': 'إبراهيم الدوسري', 'en': 'Ibrahim Al-Dosary'},
      folder: 'warsh/warsh_ibrahim_aldosary_128kbps',
      kbps: 128,
    ),
    Reciter(
      id: 'warsh-jazaery',
      sheikhId: 'warsh-jazaery',
      qiraaId: 'warsh',
      names: {'ar': 'ياسين الجزائري', 'en': 'Yassin Al-Jazaery'},
      folder: 'warsh/warsh_yassin_al_jazaery_64kbps',
      kbps: 64,
    ),
    Reciter(
      id: 'warsh-abdulbasit',
      sheikhId: 'warsh-abdulbasit',
      qiraaId: 'warsh',
      names: {'ar': 'عبد الباسط عبد الصمد', 'en': 'Abdul Basit Abdus-Samad'},
      folder: 'warsh/warsh_Abdul_Basit_128kbps',
      kbps: 128,
    ),
  ];

  /// Every sheikh, in the order the picker lists them: the most listened to
  /// in the Arab world first (`docs/RECITERS.md` says on what that rests).
  /// Hafs first, then Warsh.
  static const List<Sheikh> sheikhs = [
    Sheikh(
      id: 'muaiqly',
      qiraaId: 'hafs',
      names: {'ar': 'ماهر المعيقلي', 'en': 'Maher Al-Muaiqly'},
    ),
    Sheikh(
      id: 'alafasy',
      qiraaId: 'hafs',
      names: {'ar': 'مشاري راشد العفاسي', 'en': 'Mishary Alafasy'},
    ),
    Sheikh(
      id: 'ghamdi',
      qiraaId: 'hafs',
      names: {'ar': 'سعد الغامدي', 'en': 'Saad Al-Ghamdi'},
    ),
    Sheikh(
      id: 'sudais',
      qiraaId: 'hafs',
      names: {'ar': 'عبد الرحمن السديس', 'en': 'Abdur-Rahman As-Sudais'},
    ),
    Sheikh(
      id: 'dussary',
      qiraaId: 'hafs',
      names: {'ar': 'ياسر الدوسري', 'en': 'Yasser Ad-Dussary'},
    ),
    Sheikh(
      id: 'abdulbasit',
      qiraaId: 'hafs',
      names: {'ar': 'عبد الباسط عبد الصمد', 'en': 'Abdul Basit Abdus-Samad'},
    ),
    Sheikh(
      id: 'minshawi',
      qiraaId: 'hafs',
      names: {'ar': 'محمد صديق المنشاوي', 'en': 'Mohamed Siddiq Al-Minshawi'},
    ),
    Sheikh(
      id: 'shuraym',
      qiraaId: 'hafs',
      names: {'ar': 'سعود الشريم', 'en': 'Saud Ash-Shuraym'},
    ),
    Sheikh(
      id: 'ajmi',
      qiraaId: 'hafs',
      names: {'ar': 'أحمد العجمي', 'en': 'Ahmed Al-Ajmi'},
    ),
    Sheikh(
      id: 'fares-abbad',
      qiraaId: 'hafs',
      names: {'ar': 'فارس عباد', 'en': 'Fares Abbad'},
    ),
    Sheikh(
      id: 'husary',
      qiraaId: 'hafs',
      names: {'ar': 'محمود خليل الحصري', 'en': 'Mahmoud Khalil Al-Husary'},
    ),
    Sheikh(
      id: 'qatami',
      qiraaId: 'hafs',
      names: {'ar': 'ناصر القطامي', 'en': 'Nasser Al-Qatami'},
    ),
    Sheikh(
      id: 'matroud',
      qiraaId: 'hafs',
      names: {'ar': 'عبد الله المطرود', 'en': 'Abdullah Matroud'},
    ),
    Sheikh(
      id: 'hudhaify',
      qiraaId: 'hafs',
      names: {'ar': 'علي الحذيفي', 'en': 'Ali Al-Hudhaify'},
    ),
    Sheikh(
      id: 'shatri',
      qiraaId: 'hafs',
      names: {'ar': 'أبو بكر الشاطري', 'en': 'Abu Bakr Ash-Shaatree'},
    ),
    Sheikh(
      id: 'rifai',
      qiraaId: 'hafs',
      names: {'ar': 'هاني الرفاعي', 'en': 'Hani Ar-Rifai'},
    ),
    Sheikh(
      id: 'ayyoub',
      qiraaId: 'hafs',
      names: {'ar': 'محمد أيوب', 'en': 'Muhammad Ayyoub'},
    ),
    Sheikh(
      id: 'budair',
      qiraaId: 'hafs',
      names: {'ar': 'صلاح البدير', 'en': 'Salah Al-Budair'},
    ),
    Sheikh(
      id: 'tablawi',
      qiraaId: 'hafs',
      names: {'ar': 'محمد الطبلاوي', 'en': 'Mohammad Al-Tablawi'},
    ),
    Sheikh(
      id: 'mustafa-ismail',
      qiraaId: 'hafs',
      names: {'ar': 'مصطفى إسماعيل', 'en': 'Mustafa Ismail'},
    ),
    Sheikh(
      id: 'ali-jaber',
      qiraaId: 'hafs',
      names: {'ar': 'علي جابر', 'en': 'Ali Jaber'},
    ),
    Sheikh(
      id: 'jibreel',
      qiraaId: 'hafs',
      names: {'ar': 'محمد جبريل', 'en': 'Muhammad Jibreel'},
    ),
    Sheikh(
      id: 'bukhatir',
      qiraaId: 'hafs',
      names: {'ar': 'صلاح بوخاطر', 'en': 'Salah Bukhatir'},
    ),
    Sheikh(
      id: 'basfar',
      qiraaId: 'hafs',
      names: {'ar': 'عبد الله بصفر', 'en': 'Abdullah Basfar'},
    ),
    Sheikh(
      id: 'warsh-dosary',
      qiraaId: 'warsh',
      names: {'ar': 'إبراهيم الدوسري', 'en': 'Ibrahim Al-Dosary'},
    ),
    Sheikh(
      id: 'warsh-jazaery',
      qiraaId: 'warsh',
      names: {'ar': 'ياسين الجزائري', 'en': 'Yassin Al-Jazaery'},
    ),
    Sheikh(
      id: 'warsh-abdulbasit',
      qiraaId: 'warsh',
      names: {'ar': 'عبد الباسط عبد الصمد', 'en': 'Abdul Basit Abdus-Samad'},
    ),
  ];

  /// The sheikhs of [qiraaId], in listing order.
  static List<Sheikh> sheikhsOf(String qiraaId) =>
      sheikhs.where((Sheikh s) => s.qiraaId == qiraaId).toList(growable: false);

  /// The recordings of [sheikhId], the plain murattal first, then the rest
  /// in the order of [ReciterStyle].
  static List<Reciter> recitationsOf(String sheikhId) =>
      all.where((Reciter r) => r.sheikhId == sheikhId).toList()
        ..sort((a, b) => a.style.index.compareTo(b.style.index));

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
