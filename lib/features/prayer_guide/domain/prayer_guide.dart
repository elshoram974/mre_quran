import 'package:meta/meta.dart';

/// The prayer guide: sections of topics, and a table comparing the prayers.
///
/// The explanations were written for the app from the sources each topic
/// cites; the hadith words and references come from pinned editions (see
/// `docs/PRAYER_GUIDE_SOURCES.md`). Quran evidence holds only references: the
/// app draws the words from the verified Quran text.
@immutable
class PrayerGuide {
  /// Creates the guide.
  PrayerGuide({required this.sections, required this.comparison})
    : _topics = {
        for (final section in sections)
          for (final topic in section.topics) topic.id: (section, topic),
      };

  /// Sections in reading order.
  final List<GuideSection> sections;

  /// The five prayers and Jumu'ah side by side.
  final PrayerComparison comparison;

  final Map<String, (GuideSection, GuideTopic)> _topics;

  /// Every topic, in reading order.
  Iterable<GuideTopic> get topics =>
      sections.expand((section) => section.topics);

  /// The topic with [id], or null.
  GuideTopic? topicById(String id) => _topics[id]?.$2;

  /// The section that holds the topic with [id], or null.
  GuideSection? sectionOf(String id) => _topics[id]?.$1;
}

/// The icon of a section.
enum GuideIcon {
  /// The five prayers.
  mosque,

  /// How to pray.
  steps,

  /// Sunnah prayers.
  sunnah,

  /// Witr and the night prayer.
  night,

  /// The two Eids and the funeral prayer.
  eid,

  /// Travel and illness.
  special,
}

/// A group of topics.
@immutable
class GuideSection {
  /// Creates a section.
  const GuideSection({
    required this.id,
    required this.icon,
    required this.title,
    required this.summary,
    required this.topics,
  });

  /// Stable id.
  final String id;

  /// Its icon.
  final GuideIcon icon;

  /// Arabic title.
  final String title;

  /// One line on what it covers.
  final String summary;

  /// Its topics, in reading order.
  final List<GuideTopic> topics;
}

/// One page of the guide.
@immutable
class GuideTopic {
  /// Creates a topic.
  const GuideTopic({
    required this.id,
    required this.title,
    required this.summary,
    required this.blocks,
    required this.evidence,
    this.adhkar = const [],
  });

  /// Stable id, used in links.
  final String id;

  /// Arabic title.
  final String title;

  /// One line under the title.
  final String summary;

  /// The text, in reading order.
  final List<GuideBlock> blocks;

  /// What the text rests on. Never empty.
  final List<GuideEvidence> evidence;

  /// Ids of adhkar collections that belong with it (the istikhara dua, the
  /// qunut, the dua for the deceased).
  final List<String> adhkar;

  /// All of its words, for search.
  String get plainText =>
      [title, summary, for (final block in blocks) block.plainText].join('\n');
}

/// A piece of a topic's text.
@immutable
sealed class GuideBlock {
  const GuideBlock();

  /// Its words, for search.
  String get plainText;
}

/// A paragraph.
final class GuideParagraph extends GuideBlock {
  /// Creates a paragraph.
  const GuideParagraph(this.text);

  /// The words.
  final String text;

  @override
  String get plainText => text;
}

/// A heading inside a topic.
final class GuideHeading extends GuideBlock {
  /// Creates a heading.
  const GuideHeading(this.text);

  /// The words.
  final String text;

  @override
  String get plainText => text;
}

/// Where the schools of law differ, or another remark set apart.
final class GuideNote extends GuideBlock {
  /// Creates a note.
  const GuideNote(this.text);

  /// The words.
  final String text;

  @override
  String get plainText => text;
}

/// Numbered steps.
final class GuideSteps extends GuideBlock {
  /// Creates the steps.
  const GuideSteps(this.items);

  /// The steps, in order.
  final List<String> items;

  @override
  String get plainText => items.join('\n');
}

/// A list without numbers.
final class GuideBullets extends GuideBlock {
  /// Creates the list.
  const GuideBullets(this.items);

  /// The items.
  final List<String> items;

  @override
  String get plainText => items.join('\n');
}

/// Labelled facts: the time, the number of rak'at.
final class GuideFacts extends GuideBlock {
  /// Creates the facts.
  const GuideFacts(this.items);

  /// Label and value pairs.
  final List<({String label, String value})> items;

  @override
  String get plainText =>
      [for (final item in items) '${item.label}: ${item.value}'].join('\n');
}

/// The ground a topic rests on.
@immutable
sealed class GuideEvidence {
  const GuideEvidence({required this.about});

  /// What it shows, in a line.
  final String about;
}

/// Ayahs of one surah, by reference only.
final class QuranEvidence extends GuideEvidence {
  /// Creates the evidence of ayahs [from] to [to] of [surah].
  const QuranEvidence({
    required this.surah,
    required this.from,
    required this.to,
    required super.about,
  });

  /// Surah number, 1 to 114.
  final int surah;

  /// First ayah.
  final int from;

  /// Last ayah.
  final int to;
}

/// The collections a hadith is cited from.
enum HadithBook {
  /// Sahih al-Bukhari.
  bukhari,

  /// Sahih Muslim.
  muslim,

  /// Sunan Abi Dawud.
  abudawud,

  /// Jami' al-Tirmidhi.
  tirmidhi,

  /// Sunan al-Nasa'i.
  nasai,

  /// Sunan Ibn Majah.
  ibnmajah,
}

/// A hadith number in one collection.
@immutable
class HadithRef {
  /// Creates the reference.
  const HadithRef(this.book, this.number);

  /// The collection.
  final HadithBook book;

  /// Its number there.
  final int number;

  @override
  bool operator ==(Object other) =>
      other is HadithRef && other.book == book && other.number == number;

  @override
  int get hashCode => Object.hash(book, number);
}

/// A hadith, with the line naming where it is and, often, its words.
final class HadithEvidence extends GuideEvidence {
  /// Creates the evidence.
  const HadithEvidence({
    required this.source,
    required this.refs,
    required super.about,
    this.text,
  });

  /// "أخرجه البخاري (1180)، ومسلم (729)." with Al-Albani's grading where the
  /// collection is not Bukhari or Muslim.
  final String source;

  /// The numbers [source] names. Never empty.
  final List<HadithRef> refs;

  /// The words quoted from the first reference, with their tashkeel.
  final String? text;
}

/// A prayer in the comparison.
enum GuidePrayer {
  /// Fajr.
  fajr,

  /// Dhuhr.
  dhuhr,

  /// Asr.
  asr,

  /// Maghrib.
  maghrib,

  /// Isha.
  isha,

  /// Jumu'ah.
  jumuah,
}

/// How a prayer is recited.
enum PrayerRecitation {
  /// Aloud in every rak'ah.
  aloud,

  /// Silently.
  silent,

  /// Aloud in the first two rak'at, silently after.
  aloudFirstTwo,
}

/// How firmly a Sunnah prayer is established.
enum SunnahKind {
  /// A confirmed one (rawatib).
  confirmed,

  /// Encouraged, but not confirmed.
  optional,
}

/// Sunnah rak'at before or after a prayer.
@immutable
class SunnahCount {
  /// Creates the count. [counts] holds more than one number where the reports
  /// differ, the first the fuller one: 4 or 2 before Dhuhr.
  const SunnahCount({required this.counts, required this.kind});

  /// Rak'at.
  final List<int> counts;

  /// How firm.
  final SunnahKind kind;
}

/// One prayer's row of the comparison.
@immutable
class ComparisonRow {
  /// Creates the row.
  const ComparisonRow({
    required this.prayer,
    required this.topicId,
    required this.rakat,
    required this.recitation,
    required this.before,
    required this.after,
  });

  /// The prayer.
  final GuidePrayer prayer;

  /// The topic about it.
  final String topicId;

  /// Its obligatory rak'at.
  final int rakat;

  /// How it is recited.
  final PrayerRecitation recitation;

  /// Sunnah before it; empty when there is none.
  final List<SunnahCount> before;

  /// Sunnah after it; empty when there is none.
  final List<SunnahCount> after;
}

/// The prayers side by side, and the notes under the table.
@immutable
class PrayerComparison {
  /// Creates the comparison.
  const PrayerComparison({required this.rows, required this.notes});

  /// One row per prayer.
  final List<ComparisonRow> rows;

  /// Arabic notes under the table.
  final List<String> notes;
}
