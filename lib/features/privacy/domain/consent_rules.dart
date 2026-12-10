import '../../../core/remote_config/remote_values.dart';

/// Whether the policy must be agreed to before the app does anything, on a
/// first launch (D-132): for an install from AppGallery, and for an Android
/// phone without Google Play services, which in practice is a Huawei phone or
/// one sold where the same consent-first rules apply, whatever installed the
/// app (a file, another market).
bool consentComesFirst({
  required AppStore store,
  required bool googleServices,
}) => store == AppStore.huawei || (store == AppStore.google && !googleServices);
