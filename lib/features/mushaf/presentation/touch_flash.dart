import 'package:material_ui/material_ui.dart';

/// How strong the flash of a touched ayah is at [t], from 0 to 1 of
/// `AppTokens.motionTouchFlash`: up quickly in the first quarter, then a
/// slow fade. The printed and the typeset pages flash alike.
double touchFlashStrength(double t) => t < 0.25
    ? Curves.easeOut.transform(t / 0.25)
    : 1 - Curves.easeIn.transform((t - 0.25) / 0.75);
