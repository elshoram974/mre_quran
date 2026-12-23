import 'dart:convert';

import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html;
import 'package:meta/meta.dart';

/// The privacy policy as the app reads it from its page: the page's
/// `policy-version` and, for each of the app's languages, the part written
/// in it (`<section lang="…">`, with the "last updated" line marked the same).
@immutable
class PrivacyPolicy {
  /// Creates a policy.
  const PrivacyPolicy({
    required this.version,
    required this.sections,
    required this.source,
  });

  /// The languages every readable page holds.
  static const List<String> languages = ['ar', 'en'];

  /// The page's version.
  final int version;

  /// The markup to show, by language.
  final Map<String, String> sections;

  /// The whole page, as kept on the device.
  final String source;

  /// The markup in [language], Arabic for one the page does not have.
  String sectionFor(String language) => sections[language] ?? sections['ar']!;

  /// The markup in [language] cut at its headings: what comes before the first
  /// one, and each heading with what is under it.
  ({String intro, List<({String title, String body})> parts}) partsFor(
    String language,
  ) {
    var intro = StringBuffer();
    final parts = <({String title, StringBuffer body})>[];
    for (final node in html.parseFragment(sectionFor(language)).nodes) {
      if (node is dom.Element && node.localName == 'h2') {
        parts.add((title: node.text.trim(), body: StringBuffer()));
      } else {
        (parts.isEmpty ? intro : parts.last.body).write(switch (node) {
          dom.Element() => node.outerHtml,
          // Escaped, as it was written.
          _ => const HtmlEscape(
            HtmlEscapeMode.element,
          ).convert(node.text ?? ''),
        });
      }
    }
    return (
      intro: intro.toString().trim(),
      parts: [
        for (final part in parts)
          (title: part.title, body: part.body.toString().trim()),
      ],
    );
  }

  /// The policy in [page]; null for a page without a version or without every
  /// language, so a wrong page (an error page, a captive portal's) is never
  /// taken for the policy.
  static PrivacyPolicy? parse(String page) {
    final document = html.parse(page);
    final version = int.tryParse(
      document
              .querySelector('meta[name="policy-version"]')
              ?.attributes['content'] ??
          '',
    );
    if (version == null || version < 1) return null;
    final sections = <String, String>{};
    for (final language in languages) {
      final section = document.querySelector('section[lang="$language"]');
      if (section == null || section.text.trim().isEmpty) return null;
      final updated = document.querySelector('header span[lang="$language"]');
      sections[language] =
          '${updated == null ? '' : '<p><small>${updated.innerHtml}</small></p>'}'
          '${section.innerHtml}';
    }
    return PrivacyPolicy(version: version, sections: sections, source: page);
  }
}
