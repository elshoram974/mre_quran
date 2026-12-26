import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_surface_style.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_icon_badge.dart';
import '../../../core/widgets/app_notice.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_sheet_title.dart';
import '../../../core/widgets/app_tag.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../adhan/application/adhan_providers.dart';
import '../../settings/application/digits_provider.dart';
import '../application/permission_providers.dart';
import '../domain/app_permission.dart';
import '../domain/permission_guide.dart';

/// Shows how to give [permission], step by step, on this phone first and on
/// any other below, with a button that opens the setting.
Future<void> showPermissionGuide(
  BuildContext context, {
  required AppPermission permission,
}) => AppSheet.show<void>(
  context: context,
  expandable: true,
  initialSize: 0.8,
  builder: (_) => PermissionGuideBody(permission: permission),
);

/// The words of [topic]'s steps in [section], one step a line. The app is
/// named [app], as the phone's settings list it.
String guideSteps(
  AppLocalizations l10n,
  GuideTopic topic,
  GuideSection section,
  String app,
) => switch ((topic, section)) {
  (GuideTopic.notifications, GuideSection.xiaomi) =>
    l10n.guideNotificationsXiaomi(app),
  (GuideTopic.notifications, GuideSection.iphone) =>
    l10n.guideNotificationsIphone(app),
  (GuideTopic.notifications, _) => l10n.guideNotificationsAndroid(app),
  (GuideTopic.exactAlarms, GuideSection.samsung) => l10n.guideExactSamsung(app),
  (GuideTopic.exactAlarms, _) => l10n.guideExactAndroid(app),
  (GuideTopic.fullScreen, GuideSection.xiaomi) => l10n.guideFullScreenXiaomi(
    app,
  ),
  (GuideTopic.fullScreen, GuideSection.iphone) => l10n.guideFullScreenIphone(
    app,
  ),
  (GuideTopic.fullScreen, _) => l10n.guideFullScreenAndroid(app),
  (GuideTopic.background, GuideSection.samsung) => l10n.guideBackgroundSamsung(
    app,
  ),
  (GuideTopic.background, GuideSection.xiaomi) => l10n.guideBackgroundXiaomi(
    app,
  ),
  (GuideTopic.background, GuideSection.huawei) => l10n.guideBackgroundHuawei(
    app,
  ),
  (GuideTopic.background, GuideSection.honor) => l10n.guideBackgroundHonor(app),
  (GuideTopic.background, GuideSection.oppo) => l10n.guideBackgroundOppo(app),
  (GuideTopic.background, GuideSection.oneplus) => l10n.guideBackgroundOneplus(
    app,
  ),
  (GuideTopic.background, GuideSection.vivo) => l10n.guideBackgroundVivo(app),
  (GuideTopic.background, GuideSection.pixel) => l10n.guideBackgroundPixel(app),
  (GuideTopic.background, GuideSection.iphone) => l10n.guideBackgroundIphone(
    app,
  ),
  (GuideTopic.background, GuideSection.android) => l10n.guideBackgroundAndroid(
    app,
  ),
  (GuideTopic.location, GuideSection.iphone) => l10n.guideLocationIphone(app),
  (GuideTopic.location, _) => l10n.guideLocationAndroid(app),
  (GuideTopic.volume, GuideSection.iphone) => l10n.guideVolumeIphone,
  (GuideTopic.volume, _) => l10n.guideVolumeAndroid,
};

/// The phones [section] fits, by name. Makers' names are not translated.
String guideSectionName(AppLocalizations l10n, GuideSection section) =>
    switch (section) {
      GuideSection.samsung => 'Samsung',
      GuideSection.xiaomi => 'Xiaomi / Redmi / POCO',
      GuideSection.huawei => 'Huawei',
      GuideSection.honor => 'Honor',
      GuideSection.oppo => 'Oppo / Realme',
      GuideSection.oneplus => 'OnePlus',
      GuideSection.vivo => 'vivo',
      GuideSection.pixel => 'Google Pixel',
      GuideSection.android => l10n.guideAndroidGeneral,
      GuideSection.iphone => 'iPhone',
    };

/// What [topic] is called.
String guideTopicName(AppLocalizations l10n, GuideTopic topic) =>
    switch (topic) {
      GuideTopic.notifications => l10n.guideTopicNotifications,
      GuideTopic.exactAlarms => l10n.guideTopicExact,
      GuideTopic.fullScreen => l10n.guideTopicFullScreen,
      GuideTopic.background => l10n.guideTopicBackground,
      GuideTopic.location => l10n.guideTopicLocation,
      GuideTopic.volume => l10n.guideTopicVolume,
    };

/// The body of the guide sheet.
class PermissionGuideBody extends ConsumerStatefulWidget {
  /// Creates the guide of [permission].
  const PermissionGuideBody({super.key, required this.permission});

  /// What is being given.
  final AppPermission permission;

  @override
  ConsumerState<PermissionGuideBody> createState() =>
      _PermissionGuideBodyState();
}

class _PermissionGuideBodyState extends ConsumerState<PermissionGuideBody> {
  /// The sections opened or closed by hand; the phone's own starts open.
  final Map<GuideSection, bool> _open = {};

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final topic = GuideTopic.of(widget.permission);
    final maker = ref.watch(phoneMakerProvider).value;
    final digits = ref.watch(digitsFormatterProvider);
    // The phone's settings list the app in the phone's language.
    final app = systemAppTitle(
      WidgetsBinding.instance.platformDispatcher.locale,
    );
    final sections = maker == null
        ? const <GuideSection>[]
        : GuideSection.of(topic, maker);
    final openers = _openers(l10n);
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        AppTokens.gutterCompact,
        AppTokens.spaceTiny,
        AppTokens.gutterCompact,
        MediaQuery.paddingOf(context).bottom + AppTokens.sheetEndPadding,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSheetTitle(
            l10n.guideTitle,
            subtitle: guideTopicName(l10n, topic),
            icon: Icons.help_outline_rounded,
          ),
          const SizedBox(height: AppTokens.spaceMedium),
          AppNotice(l10n.guideVersionNote),
          for (final (index, section) in sections.indexed) ...[
            const SizedBox(height: AppTokens.spaceSmall),
            _Section(
              key: ValueKey(section),
              name: guideSectionName(l10n, section),
              tag: index == 0 ? l10n.guideThisPhone : null,
              steps: guideSteps(l10n, topic, section, app).split('\n'),
              digits: digits,
              // Only this phone's settings can be opened from here.
              actions: index == 0 ? openers : const [],
              open: _open[section] ?? index == 0,
              onToggle: (open) => setState(() => _open[section] = open),
            ),
          ],
          // Until the phone says who made it, the buttons stand alone.
          if (sections.isEmpty)
            for (final opener in openers) ...[
              const SizedBox(height: AppTokens.spaceSmall),
              opener,
            ],
        ],
      ),
    );
  }

  /// A button for each settings page the steps go through, named by it.
  List<Widget> _openers(AppLocalizations l10n) {
    final permission = widget.permission;
    final checker = ref.read(permissionCheckerProvider);
    Widget button(String label, Future<void> Function() open, IconData icon) =>
        FilledButton.icon(
          onPressed: () => unawaited(open()),
          icon: Icon(icon),
          label: Text(label, textAlign: TextAlign.center),
        );
    // The maker's own page, apart from the battery's, where it has one.
    final autostart =
        permission == AppPermission.battery &&
        (ref.watch(adhanAutostartProvider).value ?? false);
    return [
      if (autostart)
        button(
          l10n.guideOpenAutostart,
          ref.read(adhanPlatformProvider).openAutostartSettings,
          Icons.settings_outlined,
        ),
      button(
        switch (permission) {
          AppPermission.notifications => l10n.guideOpenNotifications,
          AppPermission.exactAlarms => l10n.guideOpenExact,
          AppPermission.fullScreen => l10n.guideOpenFullScreen,
          AppPermission.battery => l10n.guideOpenBattery,
          AppPermission.alarmVolume => l10n.permSoundSettings,
          AppPermission.location => l10n.permOpenSettings,
        },
        () => checker.openSettings(permission),
        permission == AppPermission.battery
            ? Icons.battery_alert_outlined
            : Icons.settings_outlined,
      ),
    ];
  }
}

class _Section extends StatelessWidget {
  const _Section({
    super.key,
    required this.name,
    required this.tag,
    required this.steps,
    required this.digits,
    required this.actions,
    required this.open,
    required this.onToggle,
  });

  final String name;
  final String? tag;
  final List<String> steps;
  final String Function(int) digits;

  /// The buttons that open the settings, above the steps.
  final List<Widget> actions;
  final bool open;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaceStyle.of(context);
    final radius = BorderRadius.circular(AppTokens.radiusCard);
    final body = !open
        ? const SizedBox(width: double.infinity)
        : Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppTokens.spaceMedium,
              0,
              AppTokens.spaceMedium,
              AppTokens.spaceMedium,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppTokens.spaceSmall,
              children: [
                ...actions,
                for (final (index, step) in steps.indexed)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppTokens.spaceSnug,
                    children: [
                      AppIconBadge.text(digits(index + 1)),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsetsDirectional.only(
                            top: AppTokens.spaceTiny,
                          ),
                          child: Text(step, style: theme.textTheme.bodyMedium),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          );
    return Material(
      color: surfaces.raised,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(
          color: tag == null ? surfaces.hairline : theme.colorScheme.primary,
        ),
      ),
      // The header's ripple keeps to the card's corners, and runs square into
      // the steps under it when the card is open.
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: open,
            child: InkWell(
              onTap: () => onToggle(!open),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppTokens.minTarget,
                ),
                child: Padding(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: AppTokens.spaceMedium,
                    vertical: AppTokens.spaceSmall,
                  ),
                  child: Row(
                    spacing: AppTokens.spaceSmall,
                    children: [
                      Expanded(
                        child: Wrap(
                          spacing: AppTokens.spaceSmall,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(name, style: theme.textTheme.titleSmall),
                            if (tag case final tag?)
                              AppTag(tag, tone: AppTagTone.primary),
                          ],
                        ),
                      ),
                      Icon(
                        open
                            ? Icons.expand_less_rounded
                            : Icons.expand_more_rounded,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (MediaQuery.disableAnimationsOf(context))
            body
          else
            AnimatedSize(
              duration: AppTokens.motionMedium,
              alignment: AlignmentDirectional.topStart,
              child: body,
            ),
        ],
      ),
    );
  }
}
