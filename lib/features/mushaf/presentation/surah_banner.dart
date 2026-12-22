import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../settings/domain/app_settings.dart';
import 'mushaf_ornaments.dart';

/// The frame of a surah's opening (see [SurahFramePainter]), with the
/// surah's name in its plaque.
///
/// It fills the box it is given. The printed pages draw the surah's name in
/// their own calligraphy; there the frame goes under it with [showTitle]
/// off, so only the frame is drawn and the page's name sits in the
/// plaque.
class SurahBanner extends StatelessWidget {
  /// Creates the banner of [surah].
  const SurahBanner({
    super.key,
    required this.surah,
    this.style = SurahFrameStyle.cartouche,
    this.showTitle = true,
    this.nameWidth = 0,
    this.paper,
    this.band,
    this.stroke,
    this.ink,
    this.fontFamily,
  });

  /// The surah.
  final Surah surah;

  /// Which frame to draw.
  final SurahFrameStyle style;

  /// Whether the name is written in the frame's plaque.
  final bool showTitle;

  /// Width of a name the page itself prints, which the plaque must hold,
  /// in logical pixels; 0 when the banner writes the name.
  final double nameWidth;

  /// Colours of the cartouche, the panel, the lines and the writing; from
  /// the theme when not given.
  final Color? paper;
  final Color? band;
  final Color? stroke;
  final Color? ink;

  /// The font the name is written in: the reading's own script, so a
  /// picture of its ayahs is all in one hand. The app's Quran font when
  /// null.
  final String? fontFamily;

  /// The name's size before it is fitted to the plaque.
  static const double _nameSize = 22;

  /// How far the name is lifted, as a share of its size, so its ink, not
  /// its line, sits in the middle of the plaque. The Quran fonts reserve
  /// room above the letters for stacked marks, which a surah's name does
  /// not use, so the letters sit below their line's middle: Amiri Quran
  /// more than the King Fahd Complex scripts. Measured on the drawn ink of
  /// the names (`surah_banner_test.dart`).
  static double _lift(String family) =>
      family == AppTokens.quranFontFamily ? 0.36 : 0.18;

  @override
  Widget build(BuildContext context) {
    final family = fontFamily ?? AppTokens.quranFontFamily;
    // The name follows the app's language. The Quran fonts and their lift are
    // the Arabic name's; Latin letters take the app's own font.
    final l10n = context.l10n;
    final arabic = l10n.localeName == 'ar';
    final scheme = Theme.of(context).colorScheme;
    final writing = ink ?? scheme.onSurface;
    final lines = stroke ?? scheme.primary.withValues(alpha: 0.8);
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final name = SurahFrameGeometry.name(size, style);
        return CustomPaint(
          painter: SurahFramePainter(
            style: style,
            nameWidth: nameWidth,
            paper: paper ?? scheme.surface,
            band: band ?? lines.withValues(alpha: 0.1),
            stroke: lines,
          ),
          child: !showTitle
              ? const SizedBox.expand()
              : Center(
                  child: SizedBox(
                    // The plaque's ends are left clear.
                    width: name.width,
                    height: name.height,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      // Moved after layout, so the fit is unchanged.
                      child: Transform.translate(
                        offset: Offset(
                          0,
                          arabic ? -_lift(family) * _nameSize : 0,
                        ),
                        child: Text(
                          l10n.surahTitle(surah.nameIn(l10n.localeName)),
                          textScaler: TextScaler.noScaling,
                          // Line height leaves room for the Quran font's
                          // deep descenders.
                          style: TextStyle(
                            fontFamily: arabic ? family : null,
                            fontSize: _nameSize,
                            height: 1.6,
                            color: writing,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
        );
      },
    );
  }
}
