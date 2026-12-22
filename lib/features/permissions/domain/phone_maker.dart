/// Whose settings a phone has, to show that maker's steps first. It is only
/// information: what the app does never depends on it.
enum PhoneMaker {
  /// Samsung (One UI).
  samsung,

  /// Xiaomi, Redmi and POCO (MIUI, HyperOS).
  xiaomi,

  /// Huawei (EMUI, HarmonyOS).
  huawei,

  /// Honor (MagicOS).
  honor,

  /// Oppo and Realme (ColorOS, realme UI).
  oppo,

  /// OnePlus (OxygenOS).
  oneplus,

  /// vivo and iQOO (Funtouch OS, OriginOS).
  vivo,

  /// Google's Pixel phones.
  pixel,

  /// Any other Android phone.
  otherAndroid,

  /// An iPhone or iPad.
  apple;

  /// The maker of an Android phone that says it is [brand] of [manufacturer]
  /// (`Build.BRAND`, `Build.MANUFACTURER`). The brand is looked at first, as
  /// Honor, Redmi and POCO phones may name their owner as the manufacturer.
  static PhoneMaker ofAndroid({
    required String manufacturer,
    required String brand,
  }) {
    for (final name in [brand, manufacturer]) {
      final maker = switch (name.trim().toLowerCase()) {
        'samsung' => samsung,
        'xiaomi' || 'redmi' || 'poco' => xiaomi,
        'honor' => honor,
        'huawei' => huawei,
        'oppo' || 'realme' => oppo,
        'oneplus' => oneplus,
        'vivo' || 'iqoo' => vivo,
        'google' => pixel,
        _ => null,
      };
      if (maker != null) return maker;
    }
    return otherAndroid;
  }
}
