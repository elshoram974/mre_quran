import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:material_ui/material_ui.dart';

import '../../../core/input/app_scroll_behavior.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_system_bars.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../settings/domain/app_settings.dart';
import '../application/privacy_providers.dart';
import 'policy_agreement_view.dart';

/// All that runs before the policy is agreed to: one screen, with no router,
/// no Remote Config and none of the app's services, so that nothing is
/// collected and nothing but the policy is asked of the network (D-132).
class ConsentApp extends StatefulWidget {
  /// Creates the app.
  const ConsentApp({
    super.key,
    required this.settings,
    required this.onLocaleChanged,
    required this.onAgreed,
    this.overrides = const [],
  });

  /// The look and language to start in.
  final AppSettings settings;

  /// Keeps the language the person turned to.
  final Future<void> Function(AppSettings next, AppSettings previous)
  onLocaleChanged;

  /// Called once, with the version agreed to.
  final ValueChanged<int> onAgreed;

  /// Stand-ins for tests.
  final List<Override> overrides;

  @override
  State<ConsentApp> createState() => _ConsentAppState();
}

class _ConsentAppState extends State<ConsentApp> {
  late AppSettings _settings = widget.settings;
  bool _agreed = false;

  void _otherLanguage() {
    final previous = _settings;
    setState(
      () => _settings = previous.copyWith(
        localeCode: previous.localeCode == 'ar' ? 'en' : 'ar',
      ),
    );
    unawaited(widget.onLocaleChanged(_settings, previous));
  }

  void _agree(int version) {
    if (_agreed) return;
    _agreed = true;
    widget.onAgreed(version);
  }

  @override
  Widget build(BuildContext context) => ProviderScope(
    overrides: widget.overrides,
    child: MaterialApp(
      // The recent apps list follows the phone's language, not the app's.
      onGenerateTitle: (context) =>
          systemAppTitle(WidgetsBinding.instance.platformDispatcher.locale),
      debugShowCheckedModeBanner: false,
      scrollBehavior: const AppScrollBehavior(),
      locale: _settings.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: appLocalizationsDelegates,
      theme: AppTheme.of(_settings.theme.dayPaper, _settings.accent),
      darkTheme: AppTheme.of(_settings.theme.nightPaper, _settings.accent),
      themeMode: _settings.materialThemeMode,
      home: Consumer(
        builder: (context, ref, _) {
          final policy = ref.watch(privacyPolicyTextProvider).value;
          return AppSystemBars(
            child: PolicyAgreementView(
              title: context.l10n.consentTitle,
              intro: context.l10n.consentIntro,
              policy: policy,
              onAgree: () => _agree(policy!.version),
              onOtherLanguage: _otherLanguage,
            ),
          );
        },
      ),
    ),
  );
}
