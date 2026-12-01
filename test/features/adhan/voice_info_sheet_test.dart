import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/features/adhan/presentation/voice_info_sheet.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

import '../../helpers/adhan_fixtures.dart';

Future<void> _open(
  WidgetTester tester, {
  Locale locale = const Locale('ar'),
  ThemeData? theme,
  double width = 390,
  double textScale = 1,
}) async {
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: theme ?? AppTheme.light,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: appLocalizationsDelegates,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => VoiceInfoSheet.show(context, kMadinahVoice),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

/// The style of the run that reads [words] in the selectable line [line].
TextStyle? _runStyle(WidgetTester tester, String line, String words) {
  final text = tester.widget<SelectableText>(
    find.byWidgetPredicate(
      (widget) =>
          widget is SelectableText &&
          (widget.textSpan?.toPlainText().contains(line) ?? false),
    ),
  );
  TextStyle? found;
  text.textSpan!.visitChildren((span) {
    if (span is TextSpan && span.text == words) found = span.style;
    return found == null;
  });
  return found;
}

void main() {
  testWidgets('each line opens with what it is, in the accent colour', (
    tester,
  ) async {
    await _open(tester);
    final scheme = AppTheme.light.colorScheme;
    expect(_runStyle(tester, 'ejaz215', 'النسبة: ')!.color, scheme.primary);
    expect(_runStyle(tester, 'CC BY 3.0', 'الترخيص: ')!.color, scheme.primary);
    expect(tester.takeException(), isNull);
  });

  for (final (name, locale, theme, width, scale) in [
    ('English, dark, medium', const Locale('en'), AppTheme.dark, 700.0, 1.0),
    (
      'Arabic, text at 2, compact',
      const Locale('ar'),
      AppTheme.light,
      390.0,
      2.0,
    ),
    (
      'English, text at 2, expanded',
      const Locale('en'),
      AppTheme.light,
      1000.0,
      2.0,
    ),
  ]) {
    testWidgets('lays out without error: $name', (tester) async {
      await _open(
        tester,
        locale: locale,
        theme: theme,
        width: width,
        textScale: scale,
      );
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is SelectableText &&
              (widget.textSpan?.toPlainText().contains('ejaz215') ?? false),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
