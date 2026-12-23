import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/links/link_opener.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_fold_header.dart';
import '../domain/privacy_policy.dart';

/// The policy's text in the app's language, as native widgets in the app's
/// own colours and type: it follows the paper, the language's direction and
/// the text size. Each of its headings folds what is under it, the first (the
/// short version) open.
class PolicyText extends StatefulWidget {
  /// Creates the text of [policy].
  const PolicyText(this.policy, {super.key});

  /// What is read.
  final PrivacyPolicy policy;

  @override
  State<PolicyText> createState() => _PolicyTextState();
}

class _PolicyTextState extends State<PolicyText> {
  final Set<int> _open = {0};

  @override
  Widget build(BuildContext context) {
    final (:intro, :parts) = widget.policy.partsFor(
      Localizations.localeOf(context).languageCode,
    );
    final still = MediaQuery.disableAnimationsOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (intro.isNotEmpty) _Markup(intro),
        for (final (index, part) in parts.indexed) ...[
          const SizedBox(height: AppTokens.spaceSmall),
          AppFoldHeader(
            title: part.title,
            open: _open.contains(index),
            onToggle: () => setState(() {
              if (!_open.remove(index)) _open.add(index);
            }),
          ),
          AnimatedSize(
            duration: still ? Duration.zero : AppTokens.motionMedium,
            curve: Curves.easeOutCubic,
            alignment: AlignmentDirectional.topStart,
            child: _open.contains(index)
                ? Padding(
                    padding: const EdgeInsetsDirectional.only(
                      top: AppTokens.spaceSmall,
                    ),
                    child: AppCard(
                      padding: const EdgeInsetsDirectional.all(
                        AppTokens.cardPadding,
                      ),
                      child: _Markup(part.body),
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ],
    );
  }
}

/// A stretch of the policy's markup, as widgets.
class _Markup extends ConsumerWidget {
  const _Markup(this.markup);

  final String markup;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final link = _css(theme.colorScheme.primary);
    return HtmlWidget(
      markup,
      // Built at once: each part is short, and a loader of its own would
      // flash.
      buildAsync: false,
      textStyle: theme.textTheme.bodyLarge?.copyWith(
        color: theme.colorScheme.onSurface,
        height: AppTokens.policyLineHeight,
      ),
      customStylesBuilder: (element) => switch (element.localName) {
        'h3' => {'color': link, 'font-size': '1em', 'margin': '1em 0 0.25em'},
        'a' => {'color': link},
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
