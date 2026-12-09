import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/theme/app_palette.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/features/recitation/presentation/player_controls.dart';

/// WCAG contrast ratio between [a] and [b].
double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  for (final platform in <TargetPlatform>[
    TargetPlatform.android,
    TargetPlatform.iOS,
  ]) {
    for (final paper in AppPaper.values) {
      for (final accent in AppAccent.values) {
        test('${platform.name}, ${paper.name} + ${accent.name}: the players '
            'are readable on every surface they sit on', () {
          debugDefaultTargetPlatformOverride = platform;
          addTearDown(() => debugDefaultTargetPlatformOverride = null);
          final scheme = AppTheme.of(paper, accent).colorScheme;
          final style = playerPlayStyle(scheme, 56);
          final play = <String, (Color, Color)>{
            for (final (name, states) in <(String, Set<WidgetState>)>[
              ('enabled', <WidgetState>{}),
              ('disabled (loading)', {WidgetState.disabled}),
              ('pressed', {WidgetState.pressed}),
              ('focused', {WidgetState.focused}),
            ])
              name: (
                style.foregroundColor!.resolve(states)!,
                style.backgroundColor!.resolve(states)!,
              ),
          };
          // The floating bar and mini player, the sheet, the page.
          final surfaces = <String, Color>{
            'floating bar': scheme.surfaceContainerLowest,
            'sheet': scheme.surfaceContainerLow,
            'page': scheme.surface,
          };
          for (final MapEntry(key: state, value: (icon, button))
              in play.entries) {
            expect(
              _contrast(icon, button),
              greaterThanOrEqualTo(3),
              reason: 'play icon on its button, $state',
            );
            for (final MapEntry(key: place, value: surface)
                in surfaces.entries) {
              expect(
                _contrast(button, surface),
                greaterThanOrEqualTo(3),
                reason: 'play button on the $place, $state',
              );
            }
          }
          for (final MapEntry(key: place, value: surface) in surfaces.entries) {
            final text = <String, Color>{
              'title (onSurface)': scheme.onSurface,
              'reciter, times, prev, next, stop (onSurfaceVariant)':
                  scheme.onSurfaceVariant,
              'repeat and speed (primary)': scheme.primary,
              'error message': scheme.error,
            };
            for (final MapEntry(key: what, value: color) in text.entries) {
              expect(
                _contrast(color, surface),
                greaterThanOrEqualTo(4.5),
                reason: '$what on the $place',
              );
            }
            // The seek bar's active track and thumb.
            expect(
              _contrast(scheme.primary, surface),
              greaterThanOrEqualTo(3),
              reason: 'seek bar on the $place',
            );
          }
          // The seek bar on the Listen page's hero card: its track, thumb and
          // overlay are drawn in onPrimaryContainer, its label in
          // primaryContainer on that ink.
          expect(
            _contrast(scheme.onPrimaryContainer, scheme.primaryContainer),
            greaterThanOrEqualTo(4.5),
            reason: 'hero seek bar track, thumb and times',
          );
          expect(
            _contrast(scheme.primaryContainer, scheme.onPrimaryContainer),
            greaterThanOrEqualTo(4.5),
            reason: 'hero seek bar drag label',
          );
          expect(
            _contrast(scheme.onSecondaryContainer, scheme.secondaryContainer),
            greaterThanOrEqualTo(4.5),
            reason: 'the queue row that plays now',
          );
          expect(
            _contrast(scheme.onSurface, scheme.surfaceContainerHigh),
            greaterThanOrEqualTo(4.5),
            reason: 'the reciter chip',
          );
          expect(
            _contrast(scheme.onSurfaceVariant, scheme.surfaceContainerHigh),
            greaterThanOrEqualTo(4.5),
            reason: 'the reciter chip arrow',
          );
        });
      }
    }
  }
}
