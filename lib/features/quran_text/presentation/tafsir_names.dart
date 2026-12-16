import '../../../l10n/generated/app_localizations.dart';
import '../domain/tafsir_book.dart';

/// A classical tafsir's short name, as its tab and its download say it.
String tafsirShortName(AppLocalizations l10n, TafsirBook book) =>
    switch (book.id) {
      'tabari' => l10n.tafsirNameTabari,
      'ibn_kathir' => l10n.tafsirNameIbnKathir,
      'baghawi' => l10n.tafsirNameBaghawi,
      'qurtubi' => l10n.tafsirNameQurtubi,
      'jalalayn' => l10n.tafsirNameJalalayn,
      _ => book.title,
    };
