import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/app_inert.dart';
import '../application/settings_provider.dart';
import '../domain/app_settings.dart';

/// Gives [builder] the settings, and a retry when they cannot be read.
///
/// The page is drawn at once (`docs/UI_RULES.md`, section 5, rule 9): while
/// the settings are read it is built from the defaults, inert, and it comes
/// alive where it stands when they arrive; the page's bar says it is
/// loading ([settingsLoading]). The settings are read before the first
/// frame, so in the app this is a fallback only.
class SettingsBody extends ConsumerWidget {
  /// Creates the body.
  const SettingsBody({super.key, required this.builder});

  /// Builds the page from the settings.
  final Widget Function(BuildContext context, AppSettings settings) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(settingsProvider);
    if (state.hasError) {
      return _SettingsError(onRetry: () => ref.invalidate(settingsProvider));
    }
    final settings = state.value;
    return AppInert(
      inert: settings == null,
      child: builder(context, settings ?? const AppSettings()),
    );
  }
}

/// Whether the settings are still being read, for the bar of a page built on
/// a [SettingsBody] (`AppPageScaffold.loading`).
bool settingsLoading(WidgetRef ref) => ref.watch(
  settingsProvider.select((state) => !state.hasValue && !state.hasError),
);

class _SettingsError extends StatelessWidget {
  const _SettingsError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(context.l10n.settingsLoadError, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          FilledButton(onPressed: onRetry, child: Text(context.l10n.retry)),
        ],
      ),
    ),
  );
}
