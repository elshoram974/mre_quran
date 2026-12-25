import '../domain/ayah_clip.dart';
import '../domain/reciter.dart';

/// The ayahs whose file on EveryAyah cannot be played (D-230): empty, holding
/// another ayah's words, or missing its own. Each is served from the app's own
/// media host instead, cut from the same reader's recording of the surah, or
/// copied from the file of the host that does hold its words.
abstract final class RepairedClips {
  /// Whether [clip] of [reciter] is served by the app itself.
  static bool has(Reciter reciter, AyahClip clip) =>
      sha256.containsKey('${reciter.id}/${clip.fileName.substring(0, 6)}');

  /// The SHA-256 of each replacement, by reciter id and `SSSAAA`.
  static const Map<String, String> sha256 = <String, String>{
    'ajmi/029029':
        'f56afbb2d8d86a6dd27e37dc2cf267219d5e8744191c8b4bcead0f5ffcf6a784',
    'ajmi/033050':
        '2fe0cdfec841f8314ec8337fed21c365e35d067da830ab55a54b2aabbcf69960',
    'ajmi/034029':
        '55b4c62e9981bbd3b67dc88e0dc00763b4e06f7aa01fc30951ef63e18a780e34',
    'ajmi/037020':
        '5d97d01229691ff9c5a4d60e0be8b881029caa53bebe4beef2270663454e285a',
    'ajmi/074040':
        'abeb115f75ede6c11df7ecf568ff5ee63dee28cd39a4dda4808fbcd8944a00b0',
    'fares-abbad/007007':
        '7653b1704fdfbd2c7fda5118ae52aa706fd1faa60661f391818461f2ca247173',
    'minshawi-teacher/002286':
        'e5d9de547e62072d00f6394d33e0bef0348d479bc47f92ff33560fc34e28465e',
    'minshawi-teacher/039006':
        'ebef51487973b354702a902f381e059ffd5a8cfa66add3cc73862c2db94394b7',
    'minshawi-teacher/043026':
        '5d898f74ebf45b82fe62edb6729fbb5186d19ae91ce4eb73da48f8c5b78462b9',
    'minshawi-teacher/043027':
        'f4df57a3811c82e6e007d0e2b21f14c4a6f026b5dae9501dc158ce44915ddcf3',
    'minshawi-teacher/056079':
        'f4bb7c4bc689e07e6b82bca93b43e427fd66baed84841974f7b2562cc0d4a6ca',
    'minshawi-teacher/056080':
        'd4c21cd4005aa4c7995eb04e27f15eec06876665afc4fb086d832ee985e68696',
    'minshawi-teacher/056081':
        'b3d6da5eb60b05aa43089d145426141feaa89db7177d63a6201be8c44d2e5d9e',
    'minshawi-teacher/056082':
        '6b8231a3b58e96dfa7bdd417e15d77d85f5bff5f30ce72b03bffd8baae01987f',
    'minshawi-teacher/056083':
        '3ba3e96116e947d1a27afcff9d2dd5f4427d368c24b207a6a2dbbff3b52d4fa5',
    'minshawi-teacher/056084':
        'e940eb776eb2991953bfad8feb093e4b35a6e7b1b05260502646ea6c9c7de59c',
    'minshawi-teacher/056085':
        '2282a41e99c524d9208773263f82cb4fda702b585b242cbce4c5c7af606c1494',
    'minshawi-teacher/056086':
        'f72fa3fbf310482b599eb5f32eafd5f3d17d380a5383dc5c3359c506346b1e67',
    'minshawi-teacher/089029':
        'cc86c8416befde659326e6a981280ba20dcc3bb3b3a543b09be7e69a09e7233c',
    'minshawi-teacher/089030':
        '1e93e3ea339c6bbf66c65ab86542351d024cb191e048bfa28440081fb7df8a39',
    'warsh-jazaery/004012':
        '0f0c07bf2feabd1efe008f0f13079265e6465f2af329573c4720b91049c8207f',
    'warsh-jazaery/004013':
        '5f42ac520e3ca6ba1e2ce80d5c840817f671f4f050cbdbb00cf221f6862f7dc3',
    'warsh-jazaery/004014':
        'c236af63887419d2d9dc95ee5d23a5c620a489710fa383684cf8fae1a89e6a51',
    'warsh-jazaery/009008':
        'fa616e6b600f83ed0d7ba7d6e6c3c878e50db3100dd1212ec587a6ce7994a0c6',
    'warsh-jazaery/012094':
        '93c2cdaab04f39a20eafdf5243148390c86bc94478ffafcbdea4c0600e879fea',
    'warsh-jazaery/012101':
        '45bc0afd1245b6604606bda18bd5222125fb08f57da423d10c3735c45f4a2ab4',
    'warsh-jazaery/012102':
        'bb3a615f485f1a55316466f69aa302aeb2267b17d3df6f06c3e0a7fa03f6370d',
    'warsh-jazaery/012103':
        '9eb3b290b4e2aebfda807c4fdcfc6fbbcd6d47eca327eb013374650b715623a0',
    'warsh-jazaery/012104':
        '4dc6ee9be03f83bc9de0fcdf09f24d0cc522cc70b69bf333b1d47d7f12189922',
    'warsh-jazaery/012105':
        'f3331463d2cfa234987a5b733f187bc235c72d8e7606028267f170ae8bef19ee',
    'warsh-jazaery/012106':
        'b30487094bc38627dca9e6a0578288b0a9e7be121a59b39930d3c8e3c4989c89',
    'warsh-jazaery/012107':
        '5286fc4daa5615008ec25b8da0bd62c767e9f9e4e04d5c24c2e92606d9c6ea87',
    'warsh-jazaery/012108':
        '08e83f413c1e7d6f326ec4a484a3c3e4cd5115ee17bf9875276fdfbaae4224b0',
    'warsh-jazaery/012109':
        '12dccb1dba790765334503e9aec702332200b72857a741f7562056230a1cdafd',
    'warsh-jazaery/012110':
        '528520b9139711a4aa98ac343d07e14e50de65c19ac0ca2a8457230f19c82959',
    'warsh-jazaery/012111':
        '0692071562d13b98f3c37fa7e1f7326c6d84851cac98a4b25238daad2c31f1ae',
    'warsh-jazaery/017025':
        '1742a73a3d34bbe7536fc89fc88a6eae7efff623f27f1a661ac8ea52169e3d9e',
    'warsh-jazaery/019030':
        '6b27cfe21634ee03669e3f7ad1dd8023bd5fa706978d91010869ba77619bab89',
    'warsh-jazaery/019031':
        '02e08ac54491b4f1f0400d525c213cdc75e64abf3328fb91184c23714cb055ea',
    'warsh-jazaery/019091':
        'bd56ff11e27948177c0e47d123ab46b40b380a91014776d4fae87f84f3e1365c',
    'warsh-jazaery/021038':
        'ff47d097d8ac9463b2d63f060fa04bc4341118acbd6920de2857fbeedcc7c6f1',
    'warsh-jazaery/021057':
        '2f6ed649d4ba930cdc839f20c7f7c88d3072a4c8beffb4ba56f7e0788ded653c',
    'warsh-jazaery/026052':
        '081e369c507d1563ae6a978bdaa8bb9f8758216ad5accd18013643ac8ef7bf5a',
    'warsh-jazaery/026106':
        '62f90d7f19c8f39b26262b254cba6807b550d099f66ab33bed3aafbdff7d286f',
    'warsh-jazaery/026126':
        '7ac8ed95998e53b3f4cd0a1649428a34b42c46bb4f1136b031f2910571c65d68',
    'warsh-jazaery/027036':
        'e984fcec3285462228b9a411c72fd5d0780440d5648add745c7f9b457a8fcc15',
    'warsh-jazaery/027037':
        'cb94808c642af4edf97a25e00de7bc74309053cb53ad9b88fd5cd704bd20664a',
    'warsh-jazaery/027038':
        '43662f2857b98e503a12d290fa7ce78d94a8e33b94fc9370f3f340e73084d1d3',
    'warsh-jazaery/028085':
        'cb82b1d006d6be9adcd3c8832794b1eefc7b6540f055ca7737df4ffef7938b7c',
    'warsh-jazaery/055062':
        'ed62d2e4ee9a0066ed351983d89b45c4ce9e24bc8a75453308b2c9bd4c32ac8a',
    'warsh-jazaery/055063':
        '4cfe2a40c726f3bd61151c7e385eaf32a8447f5cf37ad27ef0d58ec4ea674f4b',
    'warsh-jazaery/055075':
        'c326cca9299c3c804720f3edafb55b8bd5ed1b2dbb0c5674a3c9e299b07361dc',
    'warsh-jazaery/056068':
        'd40809a93afa93ac962f31ed580847eed35e745c685d3fb3eca7682023dd86b9',
  };
}
