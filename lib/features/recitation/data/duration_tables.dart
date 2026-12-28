// Written by tool/build_audio_durations.py; do not edit.

/// The SHA-256 of each bundled table of recording lengths, by reciter
/// id (D-229).
const Map<String, String> durationTableSha256 = <String, String>{
  'abdulbasit':
      '1af69b8c5c83392c7a6863e9ff818b81fdb4540fde8e1f2bb8f1e0831d33bb7e',
  'abdulbasit-mujawwad':
      '1b186152106e4024b121acf9964e2ece6ca357992fd144b5cf38b9e6b6277019',
  'abkar': 'e6bfd4370bf10dafde981faa35037f3aac3f6f3ee3cbf3c18da1274798cf691d',
  'ajmi': 'cb6b7ad5dda835689b337229ad26c756003fb192b6232c32e10b2944c2d5beba',
  'alafasy': '6063207d05e62849a5f784790531696121104f37870478578ba7751dc08a1826',
  'ali-jaber':
      'f8518cca15041529de5991795e9f9a3bb847cfc192587761d9704e23daf080fd',
  'ayyoub': '63e9541676e55acdff2a0282026c69ba545f7429b3ecb9c1f32f7a182af3c014',
  'baleela': 'c8201f825711701388278d5833820b4669db2f94a08bb2666dc66b9054c79159',
  'banna': '41c0eea91c274762a3c4f8b426b4f87f0080c1d7baf18e5793878cc2d1519c95',
  'basfar': '76efdeb05cb0f039eae39c4fffaf9e8c2387020e1a81d49877ace3d6b39c18cd',
  'budair': 'e9bb953178367495f6174a19e813e07b57d2ca69a25f6be9e2751f220f01112e',
  'bukhatir':
      'c4ce972dde296d5381f35cb0f40210f1985577d65e0109538a48265ed470ba6e',
  'douri-husary':
      '938e8f9f578a439245259079cb1e15f9740fd5f87052de214b57ffeb7ff699b4',
  'douri-saltani':
      '25e7e44887feea21679f45599fe97402e544c1d1bafcc37615483cd6cae2e964',
  'dussary': '3b885e20ff3c7c26abf90439cb2df760c6a5983277ce31d2a24811ac0bc1c22d',
  'fares-abbad':
      'd80c96f26dd7bf06ffbde6dafb6d406634f1fcc4d3e63a6e2a5b1e1b1607eee3',
  'ghamdi': '84f49ff0762af2ecdfbedb74bc468849717429514940ed483646b3dd659c5b7b',
  'hudhaify':
      '808f14135d16402e503ff9cbce993d4b53d3dc10c4d87b40d632fd71eec14d18',
  'husary': 'f4df0897b5a7041f417f2c835d21fe6082927f0387c8f9ce8ba3d32b0ae1f351',
  'husary-muallim':
      '1c2cd4af83bd118fd17a6b67aa0655bc0260c046920edb29dafd744dbeb0613c',
  'husary-mujawwad':
      'bb5e1496e3718531bb25dd264942e98a0aa72665480fde7f3bffe7305decad74',
  'jalil': 'fe6054ff8810e2433567d5093f8c066d4136b52daee7a15123f7a144f79d1b17',
  'jibreel': '2750c8d3ceb7ee823eaefeeda301f6abae2b135a3919fe1edcd99968278fd81f',
  'kurdi': '0f0c02bed229114d053bb7d16548a609dea6017ba92a1cebc8e7c1ecb9bab0b0',
  'luhaidan':
      'bc7f2a18ce5765340690b941052f263ab4deb7b68acc95f2a69e8113d55ef242',
  'matroud': '8ad87cda101e2d4310d4efff1aa102e55e1c0a653602d8c12d365c9e94d3fc9f',
  'minshawi':
      '1e7e1e92596f58d2d6616bb4ebe7dbc653e39ec84c70fc31dc6faf53f2893ad2',
  'minshawi-mujawwad':
      '4d7baa70763c6f6f63db109109a360e627266e1d0240ff4ca6ed4778f50ebbde',
  'minshawi-teacher':
      'a0f2a297a11fc4266fe1dbcb1424da1525a9132a498195e745c8e163cb3eb8dd',
  'muaiqly': '3aec6c3e900ba8619be6a117badd1363e1456b1fd4793186a8b965974863bdbd',
  'mustafa-ismail-surah':
      '32b31c60e1812e4800f9f9fe99073eeba8480268e5c0c90c27f669668a51c57f',
  'oosi': 'c0159f860c9b0678479fdfd9f6d7091c9e28c3731dfe41fb1cb442b24fd0e4f4',
  'qalon-hudhaify':
      '2ece54b178ecff32ad50b6ebf02b0366d29e8f4306f701906c153e76e6061f42',
  'qalon-husary':
      '196a4b8ee99832e172c01a415d38f15765dc37a6f8241e6c9c91857b02323058',
  'qatami': '4f9e26fe615439829d508a7afeba614cb654fec1a4c3e2d80d1a13ce133c02a9',
  'rifai': '1021529b9b4f2489f285d69c856c8727f632540ce6aa075a4a7c4ef7ae104fb3',
  'salimi': '1e4b50f14816c38f18c715746466741e9c16edc1a14bc2ba85fd3b83935ea39b',
  'shatri': '3706a539f6d323564b241aa1875fd3809d29d246dfe707996bf3931c165fd61f',
  'shubah-hudhaify':
      '7c999da38185bd5667df6e9ee9b25194a713e648487f462ce59ebe47e129fd7b',
  'shuraym': '73dddb8d93374454f7e45354db6e8e8a0ea297bf4a487b7b4187bc270d7dce93',
  'sudais': '538c12363c86073c49298d1ea97c58af417ef07bbc9853d688f130062f4971b3',
  'tablawi': '022a6ddb18cd498553b743e2c34ad89e4cf8b8170aa14ad030225b9fd7630582',
  'warsh-abdulbasit-surah':
      'fea1e5d4f8f911f7f91845d13059ff34393dd49ff44471af6755aa8ea9c1c117',
  'warsh-dosary':
      '231f2eacf953c121467c07c50c4fd6c13887934af33731451378d4547a70c709',
  'warsh-dosary-surah':
      '81873837aa16eadf7de1417dbc1f29f1a11ec863fbcf5d993a2a1156172208cb',
  'warsh-husary':
      '89a902e337c7943df1c565cc2f615c0b15693bcc9a2367b1ecf8535fa77ddef0',
  'warsh-jazaery':
      '620effa41feec3f11ede5117daa097d277a949cced303ba63f7c95c2026c4d43',
  'yamani': '276f44163ecc8fc104006adcf5ab2126c066f20e48a34b8f04c54966a383cc57',
};
