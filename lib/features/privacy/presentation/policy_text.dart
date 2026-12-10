import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/links/link_opener.dart';
import '../../../core/theme/app_tokens.dart';
import '../domain/privacy_policy.dart';

/// The policy's text in the app's language, as native widgets in the app's
/// own colours and type: it follows the paper, the language's direction and
/// the text size.
class PolicyText extends ConsumerWidget {
  /// Creates the text of [policy].
  const PolicyText(this.policy, {super.key});

  /// What is read.
  final PrivacyPolicy policy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final heading = _css(theme.colorScheme.primary);
    return HtmlWidget(
      policy.sectionFor(Localizations.localeOf(context).languageCode),
      // Built at once: the page is short, and a loader of its own would
      // flash.
      buildAsync: false,
      textStyle: theme.textTheme.bodyLarge?.copyWith(
        color: theme.colorScheme.onSurface,
        height: AppTokens.policyLineHeight,
      ),
      customStylesBuilder: (element) => switch (element.localName) {
        'h2' => {'color': heading, 'font-size': '1.15em'},
        'a' => {'color': heading},
        _ => null,
      },
      onTapUrl: (url) async {
        final uri = Uri.tryParse(url);
        if (uri != null && uri.hasScheme) {
          await openLinkOrSay(context, ref, uri);
        }
        return true;
      },
    );
  }

  /// [color] as the page's markup writes one.
  static String _css(Color color) =>
      '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
}

/// The way to the policy on the web.
class PolicyInBrowserButton extends ConsumerWidget {
  /// Creates the button.
  const PolicyInBrowserButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final address = ref.watch(privacyPolicyProvider);
    if (address == null) return const SizedBox.shrink();
    return TextButton.icon(
      onPressed: () => openLinkOrSay(context, ref, address),
      icon: const Icon(Icons.open_in_new),
      label: Text(context.l10n.privacyPolicyOpenBrowser),
    );
  }
}
