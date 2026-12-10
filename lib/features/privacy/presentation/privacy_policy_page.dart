import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_page_scaffold.dart';
import '../application/privacy_providers.dart';
import 'policy_text.dart';

/// The privacy policy, inside the app.
class PrivacyPolicyPage extends ConsumerWidget {
  /// Creates the page.
  const PrivacyPolicyPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final policy = ref.watch(privacyPolicyTextProvider).value;
    return AppPageScaffold(
      title: context.l10n.privacyPolicy,
      loading: policy == null,
      body: ListView(
        padding: pagePadding(context),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppTokens.readingMaxWidth,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (policy != null) PolicyText(policy),
                  const SizedBox(height: AppTokens.spaceMedium),
                  const PolicyInBrowserButton(),
                  if (!ref.watch(featuresProvider).has(AppFeature.licences))
                    TextButton(
                      onPressed: () => context.push(AppRoute.licences.path),
                      child: Text(context.l10n.licencesTitle),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
