/// Ayah starts of the surah recordings put right after the timing files
/// shipped, in milliseconds by surah and ayah (D-251).
///
/// Data only. Each was found by aligning the words on both sides with the sound
/// and checked by reading the sound from the new start. Kept apart from the
/// timing files so that it can reach phones in a patch, which assets cannot.
abstract final class TimingFixes {
  /// [reciterId]'s corrected starts, by surah then ayah.
  static Map<int, Map<int, int>> of(String reciterId) =>
      _all[reciterId] ?? const <int, Map<int, int>>{};

  static const Map<String, Map<int, Map<int, int>>> _all =
      <String, Map<int, Map<int, int>>>{
        'abkar': _abkar,
        'douri-husary': _douriHusary,
        'douri-saltani': _douriSaltani,
        'jalil': _jalil,
        'kurdi': _kurdi,
        'mustafa-ismail-surah': _mustafaIsmailSurah,
        'salimi': _salimi,
        'shubah-hudhaify': _shubahHudhaify,
        'warsh-abdulbasit-surah': _warshAbdulbasitSurah,
        'yamani': _yamani,
      };

  static const Map<int, Map<int, int>> _abkar = <int, Map<int, int>>{
    27: <int, int>{44: 831955},
  };

  static const Map<int, Map<int, int>> _douriHusary = <int, Map<int, int>>{
    7: <int, int>{190: 5284035},
  };

  static const Map<int, Map<int, int>> _douriSaltani = <int, Map<int, int>>{
    6: <int, int>{28: 470475},
    10: <int, int>{91: 1925135},
  };

  static const Map<int, Map<int, int>> _jalil = <int, Map<int, int>>{
    26: <int, int>{105: 658275},
  };

  static const Map<int, Map<int, int>> _kurdi = <int, Map<int, int>>{
    2: <int, int>{223: 6012415},
    37: <int, int>{161: 1302085},
  };

  static const Map<int, Map<int, int>> _mustafaIsmailSurah =
      <int, Map<int, int>>{
        79: <int, int>{40: 223955},
      };

  static const Map<int, Map<int, int>> _salimi = <int, Map<int, int>>{
    9: <int, int>{110: 2728185},
    69: <int, int>{43: 318185},
  };

  static const Map<int, Map<int, int>> _shubahHudhaify = <int, Map<int, int>>{
    2: <int, int>{2: 16285},
    3: <int, int>{2: 15065},
    28: <int, int>{2: 16565},
  };

  static const Map<int, Map<int, int>> _warshAbdulbasitSurah =
      <int, Map<int, int>>{
        2: <int, int>{
          8: 132995,
          29: 715585,
          49: 1226345,
          110: 3143795,
          125: 3579755,
          126: 3621575,
          136: 3925555,
          190: 5884705,
          213: 6702925,
          217: 6904845,
          246: 8205885,
        },
        3: <int, int>{25: 672645, 37: 1007195, 171: 5109985},
        4: <int, int>{41: 1674275, 100: 3740025, 107: 3999765},
        5: <int, int>{45: 2032465, 66: 2982875},
        6: <int, int>{
          38: 918875,
          54: 1351735,
          68: 1760285,
          116: 3260335,
          139: 3888965,
        },
        7: <int, int>{58: 1666515, 168: 4458305},
        8: <int, int>{39: 894215, 70: 1714295},
        10: <int, int>{79: 2092615, 85: 2220355, 88: 2273315, 105: 2694015},
        11: <int, int>{39: 947135},
        12: <int, int>{
          9: 197405,
          42: 1146565,
          50: 1330815,
          67: 1702145,
          105: 2557485,
          111: 2697005,
        },
        14: <int, int>{24: 673405},
        16: <int, int>{12: 219965, 30: 589975, 51: 1076615, 59: 1215815},
        17: <int, int>{61: 1427595},
        18: <int, int>{17: 280155, 21: 458015},
        19: <int, int>{
          10: 158525,
          74: 1182575,
          89: 1365855,
          90: 1371605,
          91: 1377655,
        },
        20: <int, int>{
          101: 1453325,
          102: 1464685,
          110: 1570495,
          111: 1589985,
          113: 1627595,
          132: 1932555,
        },
        22: <int, int>{31: 885355, 41: 1181325},
        24: <int, int>{31: 778035},
        25: <int, int>{
          19: 398215,
          21: 451525,
          24: 510255,
          30: 582525,
          58: 1026935,
        },
        26: <int, int>{
          5: 64955,
          21: 252825,
          38: 433165,
          56: 665375,
          68: 803355,
          94: 1054425,
          129: 1386125,
        },
        27: <int, int>{19: 408975, 44: 941925},
        28: <int, int>{2: 21275},
        29: <int, int>{24: 531395, 37: 815505},
        30: <int, int>{55: 1214405, 59: 1287815},
        33: <int, int>{3: 42595},
        34: <int, int>{33: 737745},
        35: <int, int>{25: 569765},
        36: <int, int>{82: 1088335},
        37: <int, int>{20: 162095, 137: 1129905, 166: 1367335},
        38: <int, int>{28: 454825},
        40: <int, int>{8: 169395},
        41: <int, int>{2: 20005, 28: 591365},
        42: <int, int>{5: 97845, 44: 1003365},
        43: <int, int>{72: 1076715, 88: 1264765},
        45: <int, int>{23: 441915, 33: 653395},
        46: <int, int>{34: 894675},
        47: <int, int>{16: 255385},
        48: <int, int>{9: 146295},
        51: <int, int>{19: 115065, 41: 334675, 47: 389955, 54: 469165},
        52: <int, int>{9: 46625},
        53: <int, int>{9: 38075, 18: 84705, 51: 437585, 59: 488885, 61: 499555},
        54: <int, int>{
          3: 20545,
          6: 51655,
          16: 155785,
          30: 277185,
          52: 475355,
          53: 482405,
        },
        55: <int, int>{27: 210425, 53: 460315},
        56: <int, int>{31: 182415, 97: 711115},
        59: <int, int>{17: 542175},
        65: <int, int>{6: 191665},
        67: <int, int>{11: 147305},
        68: <int, int>{13: 96555},
        69: <int, int>{22: 196695},
        71: <int, int>{20: 208275, 23: 233625},
        72: <int, int>{3: 39805},
        73: <int, int>{16: 147245},
        74: <int, int>{19: 92985, 24: 113215},
        79: <int, int>{28: 158835},
        80: <int, int>{32: 178795},
        87: <int, int>{19: 106625},
        88: <int, int>{4: 20435, 9: 51885},
        89: <int, int>{9: 42855, 21: 120395, 22: 127615, 27: 172835},
        90: <int, int>{15: 85145},
        91: <int, int>{13: 64885, 14: 73005},
        98: <int, int>{2: 20685},
        101: <int, int>{4: 25425},
      };

  static const Map<int, Map<int, int>> _yamani = <int, Map<int, int>>{
    5: <int, int>{11: 433605},
  };
}
