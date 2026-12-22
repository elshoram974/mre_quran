import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_platform.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_brand.dart';
import '../domain/privacy_policy.dart';
import 'policy_text.dart';

/// A whole screen that asks for agreement to the policy it shows.
///
/// Where an app may close itself (not on iOS), it can be declined too: the
/// screen says that the app cannot be used without agreement, and closes it.
/// It needs no navigator, so it can lie over the app as well as stand alone.
class PolicyAgreementView extends StatefulWidget {
  /// Creates the screen.
  const PolicyAgreementView({
    super.key,
    required this.title,
    required this.intro,
    required this.policy,
    required this.onAgree,
    this.onOtherLanguage,
  });

  /// The screen's heading.
  final String title;

  /// What is asked, under it.
  final String intro;

  /// The text agreed to; null while it is being read, and nothing can be
  /// agreed to then.
  final PrivacyPolicy? policy;

  /// Agrees to [policy].
  final VoidCallback onAgree;

  /// Shows the screen in the app's other language, where offered.
  final VoidCallback? onOtherLanguage;

  @override
  State<PolicyAgreementView> createState() => _PolicyAgreementViewState();
}

class _PolicyAgreementViewState extends State<PolicyAgreementView> {
  bool _declined = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final policy = widget.policy;
    final header = <Widget>[
      const Center(child: AppIcon(size: AppTokens.appIconHero)),
      const SizedBox(height: AppTokens.spaceSmall),
      const Center(child: AppBrand(withIcon: false)),
      const SizedBox(height: AppTokens.spaceMedium),
      Semantics(
        header: true,
        child: Text(
          _declined ? l10n.consentDeclinedTitle : widget.title,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall,
        ),
      ),
      const SizedBox(height: AppTokens.spaceSmall),
      Text(
        _declined ? l10n.consentDeclinedBody : widget.intro,
        textAlign: TextAlign.center,
        style: theme.textTheme.bodyLarge?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
      ),
    ];
    final actions = _declined
        ? [
            FilledButton(
              onPressed: () {
                // Reopened, the screen asks again from the start.
                setState(() => _declined = false);
                SystemNavigator.pop();
              },
              child: Text(l10n.consentCloseApp),
            ),
            TextButton(
              onPressed: () => setState(() => _declined = false),
              child: Text(l10n.consentReadAgain),
            ),
          ]
        : [
            FilledButton(
              onPressed: policy == null ? null : widget.onAgree,
              child: Text(l10n.consentAgree),
            ),
            if (!context.isCupertino)
              TextButton(
                onPressed: () => setState(() => _declined = true),
                child: Text(l10n.consentDecline),
              ),
          ];
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppTokens.readingMaxWidth,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    key: ValueKey(_declined),
                    padding: const EdgeInsetsDirectional.all(
                      AppTokens.spaceLarge,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ...header,
                        if (!_declined) ...[
                          if (widget.onOtherLanguage case final other?)
                            TextButton(
                              onPressed: other,
                              child: Text(l10n.consentOtherLanguage),
                            ),
                          const SizedBox(height: AppTokens.spaceMedium),
                          if (policy != null) PolicyText(policy),
                          const PolicyInBrowserButton(),
                        ],
                      ],
                    ),
                  ),
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: AppTokens.spaceLarge,
                    vertical: AppTokens.spaceSmall,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: actions,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
