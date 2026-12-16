import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:material_ui/material_ui.dart';

import 'app_tokens.dart';

/// The liquid glass of the floating navigation: frosted and tinted with the
/// paper, so the text that passes behind it never competes with its icons and
/// names. [overText] is for where it lies over the Quran, which it all but
/// covers.
LiquidGlassSettings navigationGlass(
  ColorScheme scheme, {
  bool overText = false,
}) => LiquidGlassSettings(
  blur: AppTokens.chromeGlassBlur,
  glassColor: scheme.surfaceContainerLowest.withValues(
    alpha: overText
        ? AppTokens.chromeGlassTintOverText
        : AppTokens.chromeGlassTint,
  ),
  // The tint is laid as it is: the default keeps the brightness of what is
  // behind, which lets dark text show through.
  bodyMode: GlassBodyMode.clear,
);

/// The glass of an Apple bottom sheet. It lies over whatever was on screen,
/// often the Quran's text, and holds long reading of its own, so it takes the
/// tint of the navigation over text: what is behind never shows through the
/// words.
LiquidGlassSettings sheetGlass(ColorScheme scheme) => LiquidGlassSettings(
  blur: AppTokens.chromeGlassBlur,
  glassColor: scheme.surface.withValues(
    alpha: AppTokens.chromeGlassTintOverText,
  ),
  bodyMode: GlassBodyMode.clear,
);

/// Whether an Apple platform's navigation is glass: not with high contrast
/// asked for, where it is the solid raised surface.
bool useNavigationGlass(BuildContext context) =>
    !MediaQuery.highContrastOf(context);
