import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import '../../../core/assets/app_assets.dart';
import '../../../core/widgets/app_sheet_title.dart';
import '../../../core/widgets/app_snack_bar.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/diagnostics/app_logger.dart';
import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../ayah_video/application/ayah_video_providers.dart';
import '../../ayah_video/application/video_editor.dart';
import '../application/svg_page_providers.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/config/store_links.dart';
import '../../../core/sharing/app_share_text.dart';
import '../../../core/sharing/sharer.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_stepper.dart';
import '../../quran_text/domain/ayah_range.dart';
import '../../quran_text/domain/ayah_share_text.dart';
import '../../quran_text/domain/ayah_texts.dart';
import '../../quran_text/presentation/ayah_range_field.dart';
import '../../settings/application/digits_provider.dart';
import '../application/ayah_printer.dart';
import 'ayah_share_card.dart';
import 'ayah_share_format.dart';
import '../../settings/domain/app_settings.dart';
import '../../settings/application/settings_provider.dart';

/// Opens the sharing of [initial]: choose from which ayah to which, across
/// surahs if wanted, see the pictures as they will be sent, then copy, send
/// as text, or send as pictures.
Future<void> showAyahShare(
  BuildContext context,
  AyahTexts text,
  AyahRange initial,
) => AppSheet.showFilling<void>(
  context: context,
  builder: (_, scroll) =>
      AyahShareSheet(text: text, initial: initial, scroll: scroll),
);

/// The body of the sharing sheet.
class AyahShareSheet extends ConsumerStatefulWidget {
  /// Creates the sheet starting on [initial].
  const AyahShareSheet({
    super.key,
    required this.text,
    required this.initial,
    required this.scroll,
  });

  /// The reading's text.
  final AyahTexts text;

  /// The ayahs chosen when the sheet opens.
  final AyahRange initial;

  /// The sheet's scroll controller: the whole body scrolls with it, so the
  /// sheet fits a phone on its side and the largest text.
  final ScrollController scroll;

  /// How sharp the picture is: pixels per logical pixel of the card.
  static const double pixelRatio = 3;

  @override
  ConsumerState<AyahShareSheet> createState() => _AyahShareSheetState();
}

class _AyahShareSheetState extends ConsumerState<AyahShareSheet> {
  late final AyahOrder _order = AyahOrder.of(widget.text);
  late AyahRange _range = _order.moveEnd(
    widget.initial,
    widget.initial.end,
    limit: ayahShareLimit,
  );
  List<GlobalKey> _cards = [];
  bool _busy = false;

  /// How many pictures the person asked for; null leaves it to the app.
  int? _split;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Read before the first picture is taken, so the card carries the icon.
    unawaited(precacheImage(const AssetImage(AppAssets.appIcon), context));
  }

  String _text() => ayahShareText(
    context,
    widget.text,
    _range,
    ref.read(digitsFormatterProvider),
  );

  /// What goes out when the ayahs are shared: the text, and under it the
  /// app's name and where to get it, from each store that has it. Copying
  /// takes the ayahs alone.
  String _shared() =>
      appShareMessage(context.l10n, ref.read(storeLinksProvider), _text());

  Future<void> _copy() async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.maybeOf(context);
    await Clipboard.setData(ClipboardData(text: _text()));
    messenger?.showSnackBar(AppSnackBar(l10n.ayahsCopied));
  }

  Future<void> _run(
    Future<void> Function() share, {
    bool printing = false,
  }) async {
    if (_busy) return;
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.maybeOf(context);
    setState(() => _busy = true);
    try {
      await share();
    } on Object catch (error) {
      AppLogger.debug('Ayah share failed: ${error.runtimeType}');
      messenger?.showSnackBar(
        AppSnackBar(printing ? l10n.printFailed : l10n.shareFailed),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _shareText() =>
      _run(() => ref.read(sharerProvider).shareText(_shared()));

  Future<List<SharedImage>> _captureImages() async {
    final start = _range.start;
    final end = _range.end;
    final base = 'quran-${start.surah}-${start.ayah}-${end.surah}-${end.ayah}';
    final images = <SharedImage>[];
    for (final (index, key) in _cards.indexed) {
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(
        pixelRatio: AyahShareSheet.pixelRatio,
      );
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      images.add((
        png: data!.buffer.asUint8List(),
        name: _cards.length == 1 ? '$base.png' : '$base-${index + 1}.png',
      ));
    }
    return images;
  }

  Future<void> _shareImages() => _run(() async {
    final images = await _captureImages();
    await ref.read(sharerProvider).shareImages(images, text: _shared());
  });

  /// Opens the video of the same ayahs, over the page the sheet was on.
  void _openVideo() {
    final router = GoRouter.of(context);
    final range = _order.moveEnd(_range, _range.end, limit: videoAyahLimit);
    Navigator.of(context).pop();
    unawaited(
      router.push(
        ayahVideoLocation(
          editionId: ref.read(printedEditionProvider).id,
          range: range,
        ),
      ),
    );
  }

  Future<void> _printImages() => _run(() async {
    final images = await _captureImages();
    await ref.read(ayahPrinterProvider).printCards([
      for (final image in images) image.png,
    ]);
  }, printing: true);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = ref.watch(digitsFormatterProvider);
    final video =
        ref.watch(featuresProvider).has(AppFeature.ayahVideo) &&
        (ref.watch(videoSupportedProvider).value ?? false);
    final frame =
        ref.watch(settingsProvider).value?.surahFrame ??
        SurahFrameStyle.cartouche;
    final pictures = AyahShareText.pictures(
      widget.text,
      _order.refs(_range),
      count: _split,
    );
    if (_cards.length != pictures.length) {
      _cards = [for (final _ in pictures) GlobalKey()];
    }
    const gutter = EdgeInsetsDirectional.symmetric(
      horizontal: AppTokens.gutterCompact,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          // Not a lazy list: every picture is laid out and painted, so each
          // can be sent, the ones scrolled out of sight too.
          child: SingleChildScrollView(
            controller: widget.scroll,
            padding: gutter,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppSheetTitle(
                  l10n.shareAyahsTitle,
                  icon: Icons.ios_share_outlined,
                ),
                const SizedBox(height: AppTokens.spaceSmall),
                AyahRangeField(
                  text: widget.text,
                  range: _range,
                  limit: ayahShareLimit,
                  onChanged: (range) => setState(() => _range = range),
                ),
                const SizedBox(height: AppTokens.spaceSmall),
                // One ayah is one picture.
                if (!_range.isSingle)
                  _PictureCount(
                    count: pictures.length,
                    most: math.min(
                      _order.length(_range),
                      AyahShareText.maxPictures,
                    ),
                    automatic: _split == null,
                    digits: digits,
                    onChanged: (count) => setState(() => _split = count),
                  ),
                const SizedBox(height: AppTokens.spaceSmall),
                // The pictures as they will be sent, scaled to the sheet.
                for (final (index, refs) in pictures.indexed)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                      bottom: AppTokens.spaceSmall,
                    ),
                    child: FittedBox(
                      fit: BoxFit.fitWidth,
                      child: RepaintBoundary(
                        key: _cards[index],
                        child: AyahShareCard(
                          text: widget.text,
                          refs: refs,
                          digits: digits,
                          frame: frame,
                          part: index + 1,
                          parts: pictures.length,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        // The actions stay in reach under whatever scrolls.
        AppSheetDragArea(
          child: Padding(
            padding: EdgeInsetsDirectional.fromSTEB(
              AppTokens.gutterCompact,
              AppTokens.spaceSmall,
              AppTokens.gutterCompact,
              MediaQuery.paddingOf(context).bottom + 12,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _busy ? null : _shareImages,
                        icon: const Icon(Icons.image_outlined),
                        label: Text(l10n.shareAsImage),
                      ),
                    ),
                    if (video) ...[
                      const SizedBox(width: AppTokens.spaceSmall),
                      Expanded(
                        child: FilledButton.icon(
                          key: const ValueKey('shareVideo'),
                          onPressed: _busy ? null : _openVideo,
                          icon: const Icon(Icons.movie_outlined),
                          label: Text(l10n.videoAction),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: AppTokens.spaceSmall),
                Row(
                  spacing: AppTokens.spaceSmall,
                  children: [
                    for (final (icon, label, hint, onPressed) in [
                      (Icons.copy_outlined, l10n.copyText, null, _copy),
                      (
                        Icons.notes_rounded,
                        l10n.shareTextShort,
                        l10n.shareAsText,
                        _busy ? null : _shareText,
                      ),
                      (
                        Icons.print_outlined,
                        l10n.printShort,
                        l10n.printAyahs,
                        _busy ? null : _printImages,
                      ),
                    ])
                      Expanded(
                        child: Tooltip(
                          message: hint ?? label,
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsetsDirectional.symmetric(
                                horizontal: AppTokens.spaceSmall,
                              ),
                            ),
                            onPressed: onPressed,
                            icon: Icon(icon),
                            label: Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// How many pictures the ayahs are sent as: stepped down and up to split them
/// as wanted, or left automatic, when the app fills each picture as far as
/// it stays readable.
class _PictureCount extends StatelessWidget {
  const _PictureCount({
    required this.count,
    required this.most,
    required this.automatic,
    required this.digits,
    required this.onChanged,
  });

  /// The pictures there are now.
  final int count;

  /// The most they can be cut into.
  final int most;

  /// Whether the app chose [count].
  final bool automatic;

  final String Function(int) digits;

  /// The person's choice: a number, or null to leave it automatic.
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      spacing: AppTokens.spaceSmall,
      children: [
        Expanded(
          child: AppStepper(
            label: '${l10n.sharePicturesField}: ${digits(count)}',
            decreaseLabel: l10n.sharePicturesFewer,
            increaseLabel: l10n.sharePicturesMore,
            onDecrease: count > 1 ? () => onChanged(count - 1) : null,
            onIncrease: count < most ? () => onChanged(count + 1) : null,
          ),
        ),
        FilterChip(
          label: Text(l10n.sharePicturesAuto),
          selected: automatic,
          onSelected: (_) => onChanged(null),
        ),
      ],
    );
  }
}
