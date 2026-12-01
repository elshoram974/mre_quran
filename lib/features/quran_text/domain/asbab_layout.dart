/// What a paragraph of Al-Wahidi's text is, so a passage can be laid out in
/// layers: what was narrated stands out, the chain that carries it steps
/// back.
enum AsbabLayer {
  /// The author's own words, such as the ayah a passage is about («قوله
  /// تعالى: ﴿…﴾. [٢٦].»), or a narration told in one paragraph with its
  /// narrator.
  prose,

  /// A chain of narrators («أخبرنا … حدثنا … قال:»), leading to the
  /// narration in the next paragraph.
  chain,

  /// What a paragraph ending in a colon leads to: the narrated words.
  narration,

  /// Where else a narration is found («رواه مسلم عن …»).
  citation,
}

/// A paragraph of a passage and its layer.
typedef AsbabParagraph = ({String text, AsbabLayer layer});

/// Splits [text], one passage of the book, into its paragraphs (the source
/// separates them with a blank line) and tells what each is. Nothing is
/// changed: joined with a blank line, the paragraphs are [text].
List<AsbabParagraph> asbabParagraphs(String text) {
  final paragraphs = <AsbabParagraph>[];
  var leadsOn = false;
  for (final paragraph in text.split('\n\n')) {
    final bare = paragraph.trim().replaceAll(_marks, '');
    final layer = switch (bare) {
      _ when _chain.hasMatch(bare) && bare.endsWith(':') => AsbabLayer.chain,
      _
          when _citation.hasMatch(bare) &&
              !bare.contains('﴿') &&
              bare.length <= _citationMostLength =>
        AsbabLayer.citation,
      _ when leadsOn => AsbabLayer.narration,
      _ => AsbabLayer.prose,
    };
    paragraphs.add((text: paragraph, layer: layer));
    leadsOn = bare.endsWith(':');
  }
  return paragraphs;
}

/// Harakat and shadda, left out when telling what a paragraph opens with.
final RegExp _marks = RegExp('[ً-ْٰ]');

/// How a chain of narrators opens.
final RegExp _chain = RegExp('^و?(أخبرنا|أخبرني|أنبأنا|حدثنا|حدثني)');

/// How a citation of another collection opens.
final RegExp _citation = RegExp('^و?رواه');

/// A citation is a line; a longer paragraph opening so tells more.
const int _citationMostLength = 200;
