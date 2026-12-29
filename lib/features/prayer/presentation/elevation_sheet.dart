import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_fields/mre_fields.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_notice.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_sheet_title.dart';
import '../../settings/application/digits_provider.dart';
import '../application/prayer_provider.dart';
import '../domain/prayer_alerts.dart';
import '../domain/prayer_tuning.dart';

/// Asks where the height the times are worked out at comes from: none, the
/// phone's reading, or a number the person types.
Future<void> showElevationSheet(BuildContext context) => AppSheet.show<void>(
  context: context,
  builder: (_) => const _ElevationSheet(),
);

class _ElevationSheet extends ConsumerStatefulWidget {
  const _ElevationSheet();

  @override
  ConsumerState<_ElevationSheet> createState() => _ElevationSheetState();
}

class _ElevationSheetState extends ConsumerState<_ElevationSheet> {
  late final TextEditingController _controller;

  /// Whether the person is typing a height: chosen before, or just tapped.
  late bool _typing;

  /// The metres in the field, or null when it is empty or not a height.
  static int? _draftOf(String text) => PrayerTuning.parseElevation(
    formatDisplayDigits(text.trim(), arabic: false),
  );

  @override
  void initState() {
    super.initState();
    final data = ref.read(prayerProvider).value;
    final saved = data?.settings.elevation ?? data?.place?.altitude?.round();
    _typing = data?.settings.elevation != null;
    _controller = TextEditingController(
      text: saved == null ? '' : ref.read(digitsFormatterProvider)(saved),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _choose({int? metres, bool device = false}) {
    ref.read(prayerProvider.notifier).setElevation(metres, device: device);
    Navigator.of(context).pop();
  }

  void _save() {
    final metres = _draftOf(_controller.text);
    if (metres != null) _choose(metres: metres);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final digits = ref.watch(digitsFormatterProvider);
    final displayDigits = ref.watch(displayDigitsFormatterProvider);
    final data = ref.watch(prayerProvider).value;
    final reading = data?.place?.altitude?.round();
    final selected = _typing
        ? ElevationSource.manual
        : data?.settings.elevationSource ?? ElevationSource.off;
    Widget choice(
      ElevationSource source, {
      required IconData icon,
      required String title,
      required String? subtitle,
      required VoidCallback onTap,
    }) => ListTile(
      key: ValueKey(source),
      minVerticalPadding: AppTokens.spaceMedium,
      selected: selected == source,
      leading: Icon(
        icon,
        color: selected == source
            ? theme.colorScheme.primary
            : theme.colorScheme.onSurfaceVariant,
      ),
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle),
      trailing: selected == source ? const Icon(Icons.check_rounded) : null,
      onTap: onTap,
    );
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppTokens.spaceSmall,
        0,
        AppTokens.spaceSmall,
        24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppTokens.spaceSmall,
              0,
              AppTokens.spaceSmall,
              AppTokens.spaceSmall,
            ),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: AppSheetTitle(
                l10n.prayerTuningElevationTitle,
                icon: Icons.landscape_outlined,
              ),
            ),
          ),
          choice(
            ElevationSource.off,
            icon: Icons.water_drop_outlined,
            title: l10n.prayerTuningElevationChoiceOff,
            subtitle: l10n.prayerTuningElevationChoiceOffHint,
            onTap: _choose,
          ),
          choice(
            ElevationSource.device,
            icon: Icons.my_location,
            title: l10n.prayerTuningElevationChoiceAuto,
            subtitle: reading == null
                ? l10n.prayerTuningElevationNone
                : l10n.prayerTuningElevationDevice(
                    l10n.metersCount(digits(reading)),
                  ),
            onTap: () => _choose(device: true),
          ),
          choice(
            ElevationSource.manual,
            icon: Icons.edit_outlined,
            title: l10n.prayerTuningElevationChoiceManual,
            subtitle: null,
            onTap: () => setState(() => _typing = true),
          ),
          if (_typing)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppTokens.spaceSmall,
                AppTokens.spaceSmall,
                AppTokens.spaceSmall,
                0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  MRETextField(
                    controller: _controller,
                    autofocus: true,
                    labelText: l10n.prayerTuningElevationField,
                    suffix: Text(l10n.metersCount('').trim()),
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp('[0-9٠-٩۰-۹]')),
                    ],
                    onFieldSubmitted: (_) => _save(),
                  ),
                  // Only this part follows the typing.
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _controller,
                    builder: (context, value, _) {
                      final draft = _draftOf(value.text);
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (draft == null && value.text.trim().isNotEmpty)
                            Padding(
                              padding: const EdgeInsetsDirectional.only(top: 8),
                              child: AppNotice(
                                l10n.prayerTuningElevationInvalid(
                                  displayDigits('0'),
                                  displayDigits('${PrayerTuning.maxElevation}'),
                                ),
                                error: true,
                              ),
                            ),
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: draft == null ? null : _save,
                            child: Text(l10n.prayerTuningElevationSave),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
