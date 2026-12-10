import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/l10n/l10n.dart';
import '../application/privacy_providers.dart';
import '../domain/privacy_policy.dart';
import 'policy_agreement_view.dart';

/// Lays the updated policy over the whole app until it is agreed to
/// ([pendingPolicyProvider]). The app keeps its place underneath.
class PolicyUpdateGate extends ConsumerWidget {
  /// Creates the gate over [child].
  const PolicyUpdateGate({super.key, required this.child});

  /// The app.
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final policy = ref.watch(pendingPolicyProvider);
    final blocked = policy != null;
    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeFocus(
          excluding: blocked,
          child: ExcludeSemantics(excluding: blocked, child: child),
        ),
        if (policy != null) _Updated(policy),
      ],
    );
  }
}

class _Updated extends ConsumerStatefulWidget {
  const _Updated(this.policy);

  final PrivacyPolicy policy;

  @override
  ConsumerState<_Updated> createState() => _UpdatedState();
}

class _UpdatedState extends ConsumerState<_Updated> {
  late final ChildBackButtonDispatcher _back;

  /// Back leaves the app rather than turning the pages under this screen.
  Future<bool> _leave() {
    SystemNavigator.pop();
    return SynchronousFuture(true);
  }

  @override
  void initState() {
    super.initState();
    _back =
        ref
            .read(routerProvider)
            .backButtonDispatcher
            .createChildBackButtonDispatcher()
          ..addCallback(_leave)
          ..takePriority();
  }

  @override
  void dispose() {
    _back.removeCallback(_leave);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PolicyAgreementView(
    title: context.l10n.policyUpdatedTitle,
    intro: context.l10n.policyUpdatedIntro,
    policy: widget.policy,
    onAgree: () => ref.read(pendingPolicyProvider.notifier).accept(),
  );
}
