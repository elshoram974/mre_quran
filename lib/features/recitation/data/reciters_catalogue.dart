import 'package:meta/meta.dart';
import 'package:mre_quran/features/recitation/domain/reciter.dart';

/// The reciters offered for recitation, grouped by qiraa.
///
/// All folders were verified to answer 200 for `001001.mp3` and `114006.mp3`
/// on 2026-12-09; the two teaching recitations for every ayah of Al-Fatiha and
/// Juz Amma on 2026-12-16. Each [Reciter.mirrors] entry was checked on 2026-12-10 to
/// carry the same files, byte for byte, for ayahs across the Mushaf (D-135).
/// Al-Muaiqly, Al-Budair, Al-Minshawi's teaching recitation,
/// the reciters added on 2026-12-17 and the Warsh reciters have none.
///
/// The reciters added on 2026-12-17 (Al-Ajmi, Fares Abbad, Al-Qatami, Al-Matroud,
/// Ali Jaber, Jibreel, Bukhatir and Basfar) were each checked to have all 6236
/// files, and a first ayah that opens at its first word (their basmala is the
/// recording of Al-Fatiha's first ayah, as for most of the others).
///
/// The Hafs voices added on 2026-12-28 (D-285) are mp3quran.net's, one file
/// for each surah, with no file for each ayah and no second address.
/// `docs/RECITERS.md` says where each comes from.
abstract final class RecitersCatalogue {
  /// Every reciter, Hafs first, then Warsh, then the readings whose
  /// recordings are one for each surah.
  static List<Reciter> get all => debugReciters ?? _all;

  /// Takes the list's place in a test.
  @visibleForTesting
  static List<Reciter>? debugReciters;

  static const List<Reciter> _all = [
    Reciter(
      id: 'alafasy',
      sheikhId: 'alafasy',
      qiraaId: 'hafs',
      names: {'ar': 'مشاري راشد العفاسي', 'en': 'Mishary Alafasy'},
      folder: 'Alafasy_128kbps',
      kbps: 128,
      basmalaFile: 'bismillah.mp3',
      mirrors: [IslamicNetworkMirror('ar.alafasy'), QuranicAudioMirror()],
      recording: SurahRecording(
        folder: 'mishary-alafasy/r1',
        opensWithBasmala: true,
        timingsSha256:
            'cd382331dd02eafed1a20d52f1a0c1d4ac3df4e144b7efa12e099abdc2a14d84',
      ),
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
      recording: SurahRecording(
        folder: 'mahmoud-husary/r1',
        opensWithBasmala: true,
        timingsSha256:
            '14533fa52e10b8f3a6413d967dec973f8396f0cc3d9719365208803195d84d1a',
      ),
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
      recording: SurahRecording(
        folder: 'mahmoud-husary/r2',
        kbps: 96,
        opensWithBasmala: true,
        timingsSha256:
            '64df7b9462fc4bc6e16e41513b3a8ef1ff9ae1939c900ee66d25a88b3f291c86',
      ),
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
      recording: SurahRecording(
        folder: 'mahmoud-husary/r6',
        opensWithBasmala: true,
        timingsSha256:
            '2630fbef972a85d39bae69e8cb6536d537f17bc64ac437ea7095c3729db2ebe7',
      ),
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
      recording: SurahRecording(
        folder: 'muhammad-minshawi/r1',
        opensWithBasmala: true,
        timingsSha256:
            '67bbadac0a18f1f4ecea2b0c00664701a11068ab64d08d22fa7bb964ba526ec5',
      ),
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
      recording: SurahRecording(
        folder: 'muhammad-minshawi/r2',
        opensWithBasmala: true,
        timingsSha256:
            '2b852d98df2d0d416d94c090a1b516ab3052c7065e3e28bc0ea28ee11634d10a',
        hosted: {
          42: HostedSurah(
            kbps: 128,
            sha256:
                'ac3e22adeb96ab449a5ec31c34d2496b'
                '57baf8ca09f1601d04ce2664e88f746a',
          ),
        },
      ),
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
      recording: SurahRecording(
        folder: 'muhammad-minshawi/r3',
        opensWithBasmala: true,
        timingsSha256:
            '25424acaf2371211afe4732b48397fc5825f9592f3de9aece1f02d39804afa59',
        hosted: {
          3: HostedSurah(
            kbps: 64,
            sha256:
                'baddbddc69ef6f9925a25121442d6037'
                '8a4b7d4691cee6add23dd5291015aadf',
          ),
        },
      ),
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
      recording: SurahRecording(
        folder: 'abdulbasit-abdulsamad/r3',
        kbps: 32,
        opensWithBasmala: true,
        timingsSha256:
            'd256f7f5108b1ddc5a34278f35bcbe2898c31e7b66a11409e092361df0b507db',
      ),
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
      recording: SurahRecording(
        folder: 'abdulbasit-abdulsamad/r1',
        opensWithBasmala: true,
        timingsSha256:
            '110953a23fe5d0ee7e95402a4452c1c55d22fe837e9c353a96b76cd76ceabd10',
      ),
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
      recording: SurahRecording(
        folder: 'ali-hudhaifi/r1',
        kbps: 64,
        opensWithBasmala: true,
        timingsSha256:
            '8e0fcde024c72729ae3a0b7a4a58cc5e61c0efe65732490075e20800a249281a',
      ),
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
      recording: SurahRecording(
        folder: 'abdulrahman-sudais/r1',
        kbps: 128,
        opensWithBasmala: true,
        timingsSha256:
            '20b2153e3124d84630b0048bc2ba8b250c024e21bc0d4d089c697850c7c37dc9',
      ),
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
      recording: SurahRecording(
        folder: 'saud-shuraim/r1',
        opensWithBasmala: true,
        timingsSha256:
            '7707003e54dffa3645f659d2d32234b130d75504b7f7606b296dafd6db1270b8',
      ),
    ),
    Reciter(
      id: 'muaiqly',
      sheikhId: 'muaiqly',
      qiraaId: 'hafs',
      names: {'ar': 'ماهر المعيقلي', 'en': 'Maher Al-Muaiqly'},
      folder: 'MaherAlMuaiqly128kbps',
      kbps: 128,
      basmalaFile: '001001.mp3',
      recording: SurahRecording(
        folder: 'maher-muaiqly/r1',
        kbps: 64,
        opensWithBasmala: true,
        timingsSha256:
            '463469a5d2e1a1e62caa892d86d632a7c665842166f24b7d73f9ae7b281fc4bd',
        hosted: {
          76: HostedSurah(
            kbps: 128,
            sha256:
                'bb2ee59e27c8fcb3b199aeeed839ff86'
                'f948135d8676be9f2a9e9fef7df83d2f',
          ),
        },
      ),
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
      recording: SurahRecording(
        folder: 'abubakr-shatri/r1',
        opensWithBasmala: true,
        timingsSha256:
            '84a6a74d2de12e645de0ae87cf377b674fc8d55c3f5a0c531f01d09065d214b4',
      ),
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
      recording: SurahRecording(
        folder: 'hani-rifai/r1',
        kbps: 128,
        opensWithBasmala: true,
        timingsSha256:
            '6c128deb24e2da1e4072d687748c96058af155755ee59b851dc1c12c2afe9b71',
      ),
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
      recording: SurahRecording(
        folder: 'saad-ghamdi/r1',
        kbps: 96,
        opensWithBasmala: true,
        timingsSha256:
            '914bd956c7964272eb33e90049cbbfba159592b9d7ec377f99c62cb16dbe4293',
      ),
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
      recording: SurahRecording(
        folder: 'muhammad-ayyub/r1',
        kbps: 96,
        opensWithBasmala: true,
        timingsSha256:
            'df39fdbb755a3599fda4d9b82787f8b45a9eb0946c8332b51970e5f5fa091270',
      ),
    ),
    Reciter(
      id: 'budair',
      sheikhId: 'budair',
      qiraaId: 'hafs',
      names: {'ar': 'صلاح البدير', 'en': 'Salah Al-Budair'},
      folder: 'Salah_Al_Budair_128kbps',
      kbps: 128,
      basmalaFile: '001001.mp3',
      recording: SurahRecording(
        folder: 'salah-budair/r1',
        kbps: 320,
        opensWithBasmala: true,
        timingsSha256:
            '90711ebdc96e8f941b4a0ed7921b872fe3ed8da7f0a22380fd6ddc8d1ba71c1d',
      ),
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
      recording: SurahRecording(
        folder: 'muhammad-tablawi/r1',
        opensWithBasmala: true,
        timingsSha256:
            '5298bf857beb958e70941c1aa5e24bf409c2677ca8ce794f287ae3d8bf34f0d3',
      ),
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
      recording: SurahRecording(
        folder: 'yasser-dosari/r1',
        opensWithBasmala: true,
        timingsSha256:
            'f43231eb4a85d8fca1a6d93afebbb5207031975b42a4366b7dd96d4e6fefdc62',
        hosted: {
          4: HostedSurah(
            kbps: 64,
            sha256:
                '71324d46e969ac2d7f0ecb10a8cc8481'
                '7a649b1db0f99b9e072a2dd96a69390b',
          ),
        },
      ),
    ),
    Reciter(
      id: 'ajmi',
      sheikhId: 'ajmi',
      qiraaId: 'hafs',
      names: {'ar': 'أحمد العجمي', 'en': 'Ahmed Al-Ajmi'},
      folder: 'ahmed_ibn_ali_al_ajamy_128kbps',
      kbps: 128,
      basmalaFile: '001001.mp3',
      recording: SurahRecording(
        folder: 'ahmad-ajmi/r1',
        kbps: 160,
        opensWithBasmala: true,
        timingsSha256:
            '45ca90cfcba5f65289dfba96d4dd0f41e98e8536cae9323e829d407501f1f592',
      ),
    ),
    Reciter(
      id: 'fares-abbad',
      sheikhId: 'fares-abbad',
      qiraaId: 'hafs',
      names: {'ar': 'فارس عباد', 'en': 'Fares Abbad'},
      folder: 'Fares_Abbad_64kbps',
      kbps: 64,
      basmalaFile: '001001.mp3',
      recording: SurahRecording(
        folder: 'fares-abbad/r1',
        kbps: 160,
        opensWithBasmala: true,
        timingsSha256:
            'edb2f2b77eab36b685a571120fb871de2eeba78654cf9915ca315315c05fab27',
      ),
    ),
    Reciter(
      id: 'qatami',
      sheikhId: 'qatami',
      qiraaId: 'hafs',
      names: {'ar': 'ناصر القطامي', 'en': 'Nasser Al-Qatami'},
      folder: 'Nasser_Alqatami_128kbps',
      kbps: 128,
      basmalaFile: '001001.mp3',
      recording: SurahRecording(
        folder: 'nasser-qatami/r1',
        kbps: 96,
        opensWithBasmala: true,
        timingsSha256:
            '554d8a15d4ad8b7592319b9038d4cae6ebc5921266937efa263f974b1e5e9e77',
      ),
    ),
    Reciter(
      id: 'matroud',
      sheikhId: 'matroud',
      qiraaId: 'hafs',
      names: {'ar': 'عبد الله المطرود', 'en': 'Abdullah Matroud'},
      folder: 'Abdullah_Matroud_128kbps',
      kbps: 128,
      basmalaFile: '001001.mp3',
      recording: SurahRecording(
        folder: 'abdullah-matrood/r1',
        kbps: 96,
        opensWithBasmala: true,
        timingsSha256:
            'ed2311fbcf9e6d371eaec77069d8d3391b76b3922643dc6d0685faedc7ecf373',
      ),
    ),
    Reciter(
      id: 'ali-jaber',
      sheikhId: 'ali-jaber',
      qiraaId: 'hafs',
      names: {'ar': 'علي جابر', 'en': 'Ali Jaber'},
      folder: 'Ali_Jaber_64kbps',
      kbps: 64,
      basmalaFile: '001001.mp3',
      recording: SurahRecording(
        folder: 'ali-jaber/r1',
        kbps: 192,
        opensWithBasmala: true,
        timingsSha256:
            'b45be2036bf152ed81b6dc6af19a66b8c0b891200272433bd795ac2a1d105a9a',
      ),
    ),
    Reciter(
      id: 'jibreel',
      sheikhId: 'jibreel',
      qiraaId: 'hafs',
      names: {'ar': 'محمد جبريل', 'en': 'Muhammad Jibreel'},
      folder: 'Muhammad_Jibreel_128kbps',
      kbps: 128,
      basmalaFile: '001001.mp3',
      recording: SurahRecording(
        folder: 'muhammad-jibreel/r1',
        opensWithBasmala: true,
        timingsSha256:
            '3a07593521c5b97ec363433318ce837f4ca6893a3cb5a0c63de4608970eb79a6',
      ),
    ),
    Reciter(
      id: 'bukhatir',
      sheikhId: 'bukhatir',
      qiraaId: 'hafs',
      names: {'ar': 'صلاح بوخاطر', 'en': 'Salah Bukhatir'},
      folder: 'Salaah_AbdulRahman_Bukhatir_128kbps',
      kbps: 128,
      basmalaFile: '001001.mp3',
      recording: SurahRecording(
        folder: 'salah-bukhatir/r1',
        opensWithBasmala: true,
        timingsSha256:
            'c1b26aea28b6ae82fa1c55dfa5468b9262c7d4369512d314a941eddc205edc29',
      ),
    ),
    Reciter(
      id: 'basfar',
      sheikhId: 'basfar',
      qiraaId: 'hafs',
      names: {'ar': 'عبد الله بصفر', 'en': 'Abdullah Basfar'},
      folder: 'Abdullah_Basfar_192kbps',
      kbps: 192,
      basmalaFile: '001001.mp3',
      recording: SurahRecording(
        folder: 'abdullah-basfar/r1',
        kbps: 128,
        opensWithBasmala: true,
        timingsSha256:
            '2ed14811b839a6b7a7d69da72cecc630c855233734f44f608f60dbc3a85bd89c',
      ),
    ),
    Reciter(
      id: 'salimi',
      sheikhId: 'salimi',
      qiraaId: 'hafs',
      names: {'ar': 'منصور السالمي', 'en': 'Mansour Al-Salimi'},
      folder: 'mansour-salimi/r1',
      kbps: 256,
      recording: SurahRecording(
        timingsSha256:
            'c0fd8c6f21da5fea2fe70143c1f68afecc1cc9c5e869b5392e3a293b2065e6cd',
        opensWithBasmala: true,
      ),
    ),
    Reciter(
      id: 'jalil',
      sheikhId: 'jalil',
      qiraaId: 'hafs',
      names: {'ar': 'خالد الجليل', 'en': 'Khalid Al-Jalil'},
      folder: 'khalid-jalil/r1',
      kbps: 192,
      recording: SurahRecording(
        timingsSha256:
            'b94ddbe42bd0adea68a21541ad1608a42b2e6262cbb972a700a759c4b50f1fe7',
        opensWithBasmala: true,
        surahKbps: {
          1: 128,
          10: 128,
          14: 128,
          15: 128,
          16: 128,
          27: 128,
          29: 128,
          57: 128,
        },
      ),
    ),
    Reciter(
      id: 'baleela',
      sheikhId: 'baleela',
      qiraaId: 'hafs',
      names: {'ar': 'بندر بليلة', 'en': 'Bandar Baleela'},
      folder: 'bandar-baleela/r1',
      kbps: 128,
      recording: SurahRecording(
        timingsSha256:
            '583877cb7db60736e5fcd9d42066059a20448cc00d99ccd015b0435b2bbd0d5a',
        opensWithBasmala: true,
        surahKbps: {
          1: 256,
          2: 256,
          21: 256,
          22: 256,
          33: 256,
          34: 256,
          35: 256,
          67: 256,
          68: 256,
          69: 256,
          70: 256,
          71: 256,
          72: 256,
          73: 256,
          74: 256,
          75: 256,
          76: 256,
          77: 256,
        },
      ),
    ),
    Reciter(
      id: 'abkar',
      sheikhId: 'abkar',
      qiraaId: 'hafs',
      names: {'ar': 'إدريس أبكر', 'en': 'Idris Abkar'},
      folder: 'idrees-abkar/r1',
      kbps: 128,
      recording: SurahRecording(
        timingsSha256:
            '8ab58aa69bb0597b20faad1b5761d2247d08d026196cca819f3afbac43b59790',
        opensWithBasmala: true,
        surahKbps: {
          9: 96,
          27: 192,
          32: 192,
          33: 192,
          58: 192,
          59: 192,
          61: 192,
          62: 192,
          64: 192,
          66: 192,
        },
      ),
    ),
    Reciter(
      id: 'kurdi',
      sheikhId: 'kurdi',
      qiraaId: 'hafs',
      names: {'ar': 'رعد محمد الكردي', 'en': 'Raad Al-Kurdi'},
      folder: 'raad-kurdi/r1',
      kbps: 128,
      recording: SurahRecording(
        timingsSha256:
            '60e5be4ab52be3ceaa665a7f67db0417596555441bc7bbf61ecb74ae37adbce9',
        opensWithBasmala: true,
        surahKbps: {
          3: 192,
          20: 192,
          23: 320,
          31: 192,
          32: 192,
          36: 192,
          41: 96,
          47: 192,
          48: 192,
          51: 192,
          52: 192,
          65: 192,
          66: 192,
          67: 192,
          68: 192,
          69: 192,
          70: 192,
        },
      ),
    ),
    Reciter(
      id: 'luhaidan',
      sheikhId: 'luhaidan',
      qiraaId: 'hafs',
      names: {'ar': 'محمد اللحيدان', 'en': 'Muhammad Al-Luhaidan'},
      folder: 'muhammad-luhaidan/r1',
      kbps: 128,
      recording: SurahRecording(
        timingsSha256:
            'da642097d6f7787252d1bf2f84b0a3e156af8c1403a8f219bfd1a891e7ad83ce',
        opensWithBasmala: true,
      ),
    ),
    Reciter(
      id: 'yamani',
      sheikhId: 'yamani',
      qiraaId: 'hafs',
      names: {'ar': 'وديع اليمني', 'en': 'Wadee Al-Yamani'},
      folder: 'wadee-yamani/r1',
      kbps: 128,
      recording: SurahRecording(
        timingsSha256:
            '6c836c22de06bf8e43b9b9f874e41f0250e3525e7268f0e7b829cb2898346604',
        opensWithBasmala: true,
      ),
    ),
    Reciter(
      id: 'oosi',
      sheikhId: 'oosi',
      qiraaId: 'hafs',
      names: {'ar': 'عبد الرحمن العوسي', 'en': 'Abdur-Rahman Al-Oosi'},
      folder: 'abdulrahman-oosi/r1',
      kbps: 128,
      recording: SurahRecording(
        timingsSha256:
            'e36f5655cc8cd2dc7cc89d264664bf8e96d607c8e9426da83b5a7de8667fb110',
        opensWithBasmala: true,
        surahKbps: {86: 256},
      ),
    ),
    Reciter(
      id: 'banna',
      sheikhId: 'banna',
      qiraaId: 'hafs',
      names: {'ar': 'محمود علي البنا', 'en': 'Mahmoud Ali Al-Banna'},
      folder: 'mahmoud-banna/r1',
      kbps: 128,
      recording: SurahRecording(
        timingsSha256:
            '65f3b29509b5a436871fc73d49fbb22738d1a75593c79e75c7e3752a21df3958',
      ),
    ),
    Reciter(
      id: 'mustafa-ismail-surah',
      sheikhId: 'mustafa-ismail-surah',
      qiraaId: 'hafs',
      names: {'ar': 'مصطفى إسماعيل', 'en': 'Mustafa Ismail'},
      folder: 'mustafa-ismail/r1',
      kbps: 128,
      recording: SurahRecording(
        timingsSha256:
            '2b4b8fa594e7ab69084c47728449ef5d61f52f0fede8bcd639e5fa7f8c741b8d',
        opensWithBasmala: true,
      ),
    ),
    Reciter(
      id: 'warsh-dosary',
      sheikhId: 'warsh-dosary',
      qiraaId: 'warsh',
      names: {'ar': 'إبراهيم الدوسري', 'en': 'Ibrahim Al-Dosary'},
      folder: 'warsh/warsh_ibrahim_aldosary_128kbps',
      kbps: 128,
      basmalaFile: '001001.mp3',
      basmalaAddedLater: true,
    ),
    Reciter(
      id: 'warsh-jazaery',
      sheikhId: 'warsh-jazaery',
      qiraaId: 'warsh',
      names: {'ar': 'ياسين الجزائري', 'en': 'Yassin Al-Jazaery'},
      folder: 'warsh/warsh_yassin_al_jazaery_64kbps',
      kbps: 64,
      basmalaInFirstAyah: true,
      recording: SurahRecording(
        folder: 'yassen-jazairi/r1',
        kbps: 96,
        opensWithBasmala: true,
        timingsSha256:
            '2ac675ec3d78b3d393f410580e59a910647f2a0f7d5b80c9c5c8576336d42cf8',
      ),
    ),
    // The recordings of the other readings are one for each surah, from
    // mp3quran.net, with the start of each ayah in the reading's own count
    // (D-180, `docs/RECITERS.md`). They have no basmala recording: a surah
    // opens with its first ayah, as the Warsh recitations do.
    Reciter(
      id: 'shubah-hudhaify',
      sheikhId: 'shubah-hudhaify',
      qiraaId: 'shubah',
      names: {'ar': 'علي بن عبدالرحمن الحذيفي', 'en': 'Ali Al-Hudhaify'},
      folder: 'ali-hudhaifi/r3',
      kbps: 96,
      recording: SurahRecording(
        mirrored: true,
        timingsSha256:
            'ab468a78ab8b783b8888f24aecb06227df94b3f4cdf5c7dc88388125dda1207f',
      ),
    ),
    Reciter(
      id: 'qalon-hudhaify',
      sheikhId: 'qalon-hudhaify',
      qiraaId: 'qalon',
      names: {'ar': 'علي بن عبدالرحمن الحذيفي', 'en': 'Ali Al-Hudhaify'},
      folder: 'ali-hudhaifi/r2',
      kbps: 128,
      recording: SurahRecording(
        mirrored: true,
        timingsSha256:
            '4d5eaa92cbe40e9ba4bb3439e9c0c18748d80ca24ea9846a6c7efb1610991179',
      ),
    ),
    Reciter(
      id: 'qalon-husary',
      sheikhId: 'qalon-husary',
      qiraaId: 'qalon',
      names: {'ar': 'محمود خليل الحصري', 'en': 'Mahmoud Khalil Al-Husary'},
      folder: 'mahmoud-husary/r5',
      kbps: 128,
      recording: SurahRecording(
        mirrored: true,
        timingsSha256:
            '32fad337ff9097bb5e6e657637df9d2b3375d2f1d977e13534035be6901aa296',
        hosted: {
          39: HostedSurah(
            kbps: 224,
            sha256:
                '92f4e52535ee7023d7a533d4eb31fec5'
                '188abb93c3e79933e24aaa1c4e4d417c',
          ),
        },
      ),
    ),
    Reciter(
      id: 'douri-saltani',
      sheikhId: 'douri-saltani',
      qiraaId: 'douri',
      names: {'ar': 'مفتاح السلطني', 'en': 'Muftah As-Sultany'},
      folder: 'muftah-saltani/r1',
      kbps: 128,
      recording: SurahRecording(
        mirrored: true,
        timingsSha256:
            'd8b47f991d42e3f67a6ea28c74c6ecf3ecb44a1656e361329f790a8b22d85699',
      ),
    ),
    Reciter(
      id: 'douri-husary',
      sheikhId: 'douri-husary',
      qiraaId: 'douri',
      names: {'ar': 'محمود خليل الحصري', 'en': 'Mahmoud Khalil Al-Husary'},
      folder: 'mahmoud-husary/r4',
      kbps: 128,
      recording: SurahRecording(
        mirrored: true,
        timingsSha256:
            'f6231bde62aaa8eb979ba8b87baf6c80ab834739d4af3b448276131ccf8e4e9a',
      ),
    ),
    Reciter(
      id: 'warsh-husary',
      sheikhId: 'warsh-husary',
      qiraaId: 'warsh',
      names: {'ar': 'محمود خليل الحصري', 'en': 'Mahmoud Khalil Al-Husary'},
      folder: 'mahmoud-husary/r3',
      kbps: 64,
      recording: SurahRecording(
        mirrored: true,
        timingsSha256:
            '028976adb2666aec76a966a5aef29ac1f145a86cf1d16c069ea8566bec96bf9e',
      ),
    ),
    Reciter(
      id: 'warsh-abdulbasit-surah',
      sheikhId: 'warsh-abdulbasit-surah',
      qiraaId: 'warsh',
      names: {'ar': 'عبدالباسط عبدالصمد', 'en': 'Abdulbasit Abdulsamad'},
      folder: 'abdulbasit-abdulsamad/r2',
      kbps: 32,
      recording: SurahRecording(
        mirrored: true,
        timingsSha256:
            'f3b89d7223245b14917a51aacffb02e08eddeae2bcd02d7b7805436c13174180',
      ),
    ),
    Reciter(
      id: 'warsh-dosary-surah',
      sheikhId: 'warsh-dosary-surah',
      qiraaId: 'warsh',
      names: {
        'ar': 'إبراهيم الدوسري (تسجيل السورة)',
        'en': 'Ibrahim Al-Dosary (full-surah recording)',
      },
      folder: 'ibrahim-dosari/r1',
      kbps: 40,
      recording: SurahRecording(
        mirrored: true,
        timingsSha256:
            '708ae7341e19e88a61540ae8916e2c7c49f8db9d1038e08b0338237401cbb97a',
      ),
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
      id: 'salimi',
      qiraaId: 'hafs',
      names: {'ar': 'منصور السالمي', 'en': 'Mansour Al-Salimi'},
    ),
    Sheikh(
      id: 'jalil',
      qiraaId: 'hafs',
      names: {'ar': 'خالد الجليل', 'en': 'Khalid Al-Jalil'},
    ),
    Sheikh(
      id: 'baleela',
      qiraaId: 'hafs',
      names: {'ar': 'بندر بليلة', 'en': 'Bandar Baleela'},
    ),
    Sheikh(
      id: 'abkar',
      qiraaId: 'hafs',
      names: {'ar': 'إدريس أبكر', 'en': 'Idris Abkar'},
    ),
    Sheikh(
      id: 'kurdi',
      qiraaId: 'hafs',
      names: {'ar': 'رعد محمد الكردي', 'en': 'Raad Al-Kurdi'},
    ),
    Sheikh(
      id: 'luhaidan',
      qiraaId: 'hafs',
      names: {'ar': 'محمد اللحيدان', 'en': 'Muhammad Al-Luhaidan'},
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
      id: 'yamani',
      qiraaId: 'hafs',
      names: {'ar': 'وديع اليمني', 'en': 'Wadee Al-Yamani'},
    ),
    Sheikh(
      id: 'oosi',
      qiraaId: 'hafs',
      names: {'ar': 'عبد الرحمن العوسي', 'en': 'Abdur-Rahman Al-Oosi'},
    ),
    Sheikh(
      id: 'banna',
      qiraaId: 'hafs',
      names: {'ar': 'محمود علي البنا', 'en': 'Mahmoud Ali Al-Banna'},
    ),
    Sheikh(
      id: 'mustafa-ismail-surah',
      qiraaId: 'hafs',
      names: {'ar': 'مصطفى إسماعيل', 'en': 'Mustafa Ismail'},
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
      id: 'warsh-husary',
      qiraaId: 'warsh',
      names: {'ar': 'محمود خليل الحصري', 'en': 'Mahmoud Khalil Al-Husary'},
    ),
    Sheikh(
      id: 'warsh-abdulbasit-surah',
      qiraaId: 'warsh',
      names: {'ar': 'عبدالباسط عبدالصمد', 'en': 'Abdulbasit Abdulsamad'},
    ),
    Sheikh(
      id: 'warsh-dosary-surah',
      qiraaId: 'warsh',
      names: {
        'ar': 'إبراهيم الدوسري (تسجيل السورة)',
        'en': 'Ibrahim Al-Dosary (full-surah recording)',
      },
    ),
    Sheikh(
      id: 'shubah-hudhaify',
      qiraaId: 'shubah',
      names: {'ar': 'علي بن عبدالرحمن الحذيفي', 'en': 'Ali Al-Hudhaify'},
    ),
    Sheikh(
      id: 'qalon-hudhaify',
      qiraaId: 'qalon',
      names: {'ar': 'علي بن عبدالرحمن الحذيفي', 'en': 'Ali Al-Hudhaify'},
    ),
    Sheikh(
      id: 'qalon-husary',
      qiraaId: 'qalon',
      names: {'ar': 'محمود خليل الحصري', 'en': 'Mahmoud Khalil Al-Husary'},
    ),
    Sheikh(
      id: 'douri-saltani',
      qiraaId: 'douri',
      names: {'ar': 'مفتاح السلطني', 'en': 'Muftah As-Sultany'},
    ),
    Sheikh(
      id: 'douri-husary',
      qiraaId: 'douri',
      names: {'ar': 'محمود خليل الحصري', 'en': 'Mahmoud Khalil Al-Husary'},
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
