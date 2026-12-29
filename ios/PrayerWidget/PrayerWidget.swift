import ActivityKit
import AlarmKit
import AppIntents
import SwiftUI
import WidgetKit

private let appGroup = "group.net.mrecode.mreQuran"
private let payloadKey = "prayerWidgetPayload"

private var systemIsArabic: Bool {
  if #available(iOS 16.0, *) {
    return Locale.current.language.languageCode?.identifier == "ar"
  }
  return Locale.current.languageCode == "ar"
}

/// The locale the widgets format with: their language, with the digits the
/// app chose for it pinned, so a clock or countdown the system writes never
/// takes another language's digits.
private func widgetLocale(rtl: Bool, arabicDigits: Bool) -> Locale {
  Locale(identifier: "\(rtl ? "ar" : "en")@numbers=\(arabicDigits ? "arab" : "latn")")
}

private func displayDigits(_ value: Int, arabic: Bool) -> String {
  guard arabic else { return String(value) }
  let digits = Array("٠١٢٣٤٥٦٧٨٩")
  return String(String(value).map { $0.wholeNumberValue.map { digits[$0] } ?? $0 })
}

/// The widget's own words in the language it was given, which need not be the
/// phone's: an Arabic widget on an English phone says them in Arabic.
private func words(_ key: String, arabic: Bool) -> String {
  guard let path = Bundle.main.path(forResource: arabic ? "ar" : "en", ofType: "lproj"),
    let bundle = Bundle(path: path) else { return NSLocalizedString(key, comment: "") }
  return bundle.localizedString(forKey: key, value: key, table: nil)
}

private struct Row: Identifiable {
  let id: String; let name: String; let time: String; let at: Date
}
private struct Day { let start: Date; let end: Date; let date: String; let hijri: String; let rows: [Row] }
private struct Payload {
  let labels: [String: String]; let days: [Day]
  /// Whether the time left counts down to the second (a setting in the app).
  var seconds: Bool = false
  var rtl: Bool = true
  var arabicDigits: Bool = true
  static func read() -> Payload? {
    guard let root = UserDefaults(suiteName: appGroup)?.dictionary(forKey: payloadKey),
      let labels = root["labels"] as? [String: String], let rawDays = root["days"] as? [[String: Any]] else { return nil }
    let days = rawDays.compactMap { raw -> Day? in
      guard let start = raw["start"] as? NSNumber, let end = raw["end"] as? NSNumber,
        let date = raw["dateLabel"] as? String, let hijri = raw["hijriLabel"] as? String,
        let rawRows = raw["rows"] as? [[String: Any]] else { return nil }
      let rows = rawRows.compactMap { raw -> Row? in
        guard let id = raw["id"] as? String, let name = raw["name"] as? String,
          let time = raw["time"] as? String, let at = raw["at"] as? NSNumber else { return nil }
        return Row(id: id, name: name, time: time, at: Date(timeIntervalSince1970: at.doubleValue / 1000))
      }
      return Day(start: Date(timeIntervalSince1970: start.doubleValue / 1000), end: Date(timeIntervalSince1970: end.doubleValue / 1000), date: date, hijri: hijri, rows: rows)
    }
    return Payload(labels: labels, days: days, seconds: (root["seconds"] as? Bool) ?? false, rtl: (root["rtl"] as? Bool) ?? true, arabicDigits: (root["useArabicDigits"] as? Bool) ?? true)
  }

  /// What the widget gallery shows before the app has sent any times: a
  /// sample day with Asr coming, in the system language.
  static func sample(_ now: Date) -> Payload {
    let ar = systemIsArabic
    let names: [(String, String, String, Double)] = ar
      ? [("fajr", "الفجر", "٤:٥٤ ص", -6.0), ("sunrise", "الشروق", "٦:٢٠ ص", -4.5), ("dhuhr", "الظهر", "١١:٤٢ ص", -1.0), ("asr", "العصر", "٢:٣٧ م", 1.4), ("maghrib", "المغرب", "٤:٥٧ م", 3.7), ("isha", "العشاء", "٦:١٨ م", 5.1)]
      : [("fajr", "Fajr", "4:54 AM", -6.0), ("sunrise", "Sunrise", "6:20 AM", -4.5), ("dhuhr", "Dhuhr", "11:42 AM", -1.0), ("asr", "Asr", "2:37 PM", 1.4), ("maghrib", "Maghrib", "4:57 PM", 3.7), ("isha", "Isha", "6:18 PM", 5.1)]
    let rows = names.map { Row(id: $0.0, name: $0.1, time: $0.2, at: now.addingTimeInterval($0.3 * 3600)) }
    let date = DateFormatter(); date.locale = widgetLocale(rtl: ar, arabicDigits: ar); date.setLocalizedDateFormatFromTemplate("EEE d MMM")
    let hijri = DateFormatter(); hijri.locale = date.locale; hijri.calendar = Calendar(identifier: .islamicUmmAlQura); hijri.setLocalizedDateFormatFromTemplate("d MMM y")
    let day = Day(start: now.addingTimeInterval(-12 * 3600), end: now.addingTimeInterval(12 * 3600), date: date.string(from: now), hijri: hijri.string(from: now), rows: rows)
    return Payload(labels: ar ? ["next": "الصلاة القادمة", "remaining": "بعد %1$s", "hours": "%1$s س %2$s د", "minutes": "%1$s د", "empty": ""] : ["next": "Next prayer", "remaining": "%1$s left", "hours": "%1$s h %2$s min", "minutes": "%1$s min", "empty": ""], days: [day], rtl: ar, arabicDigits: ar)
  }
  func day(_ now: Date) -> Day? { days.first { $0.start <= now && now < $0.end } }
  func next(_ now: Date) -> Row? { days.flatMap(\.rows).first { $0.id != "sunrise" && $0.at > now } }
  func remaining(_ at: Date, _ now: Date) -> String {
    let minutes = max(1, Int(at.timeIntervalSince(now) / 60)); let h = minutes / 60
    let duration = h > 0 ? replace(labels["hours"] ?? "%1$s h %2$s min", ["%1$s":displayDigits(h, arabic: arabicDigits), "%2$s":displayDigits(minutes % 60, arabic: arabicDigits)]) : replace(labels["minutes"] ?? "%1$s min", ["%1$s":displayDigits(minutes, arabic: arabicDigits)])
    return replace(labels["remaining"] ?? "%1$s left", ["%1$s":duration])
  }
  private func replace(_ text: String, _ values: [String:String]) -> String { values.reduce(text) { $0.replacingOccurrences(of: $1.key, with: $1.value) } }
}
private struct Entry: TimelineEntry {
  let date: Date
  let payload: Payload?
  var isPreview = false
  var awaitingReload = false
}
private struct AdhkarPayload {
  let label: String; let title: String; let done: Int; let total: Int; let fraction: Double; let payload: String; let rtl: Bool; let progressLabel: String?; let arabicDigits: Bool
  static func read() -> AdhkarPayload? {
    guard let raw = UserDefaults(suiteName: appGroup)?.dictionary(forKey: "adhkarWidgetPayload"),
      let label = raw["label"] as? String, let title = raw["title"] as? String,
      let done = raw["done"] as? NSNumber, let total = raw["total"] as? NSNumber,
      let payload = raw["payload"] as? String else { return nil }
    let share = (raw["fraction"] as? NSNumber)?.doubleValue ?? (total.intValue > 0 ? Double(done.intValue) / Double(total.intValue) : 0)
    return AdhkarPayload(label: label, title: title, done: done.intValue, total: total.intValue, fraction: min(max(share, 0), 1), payload: payload, rtl: (raw["rtl"] as? Bool) ?? true, progressLabel: raw["progressLabel"] as? String, arabicDigits: (raw["useArabicDigits"] as? Bool) ?? true)
  }
}
private extension AdhkarPayload {
  /// What the widget gallery shows before the app has sent a suggestion.
  static func sample() -> AdhkarPayload {
    let ar = systemIsArabic
    return AdhkarPayload(label: ar ? "ذكر مقترح" : "Suggested dhikr", title: ar ? "أذكار الصباح" : "Morning adhkar", done: 3, total: 12, fraction: 0.25, payload: "adhkar", rtl: ar, progressLabel: ar ? "٣ من ١٢" : "3 of 12", arabicDigits: ar)
  }
}
private struct Provider: TimelineProvider {
  func placeholder(in context: Context) -> Entry { Entry(date: .now, payload: nil, isPreview: true) }
  func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) { completion(Entry(date: .now, payload: .read(), isPreview: context.isPreview)) }
  func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
    let now = Date()
    let payload = Payload.read()
    let current = Entry(date: now, payload: payload)
    // If WidgetKit defers our reload, a pre-rendered entry still advances
    // the prayer and date. Its first tap requests a fresh timeline. Two days
    // of them are enough: a reload is asked for at the next prayer, and every
    // entry drawn ahead costs the widget time.
    let boundaries = Array(Set((payload?.days ?? []).flatMap { day in
      day.rows.filter { $0.id != "sunrise" }.map(\.at) + [day.end]
    }).filter { $0 > now }.sorted().prefix(12))
    let entries = [current] + boundaries.map { Entry(date: $0, payload: payload, awaitingReload: true) }
    completion(Timeline(entries: entries, policy: .after(boundaries.first ?? now.addingTimeInterval(3600))))
  }
}

@available(iOS 17.0, *)
struct RefreshPrayerWidgetIntent: AppIntent {
  static var title: LocalizedStringResource = "Refresh prayer times"
  func perform() async throws -> some IntentResult {
    for kind in ["NextPrayerWidget", "PrayerScheduleWidget", "PrayerCardWidget"] {
      WidgetCenter.shared.reloadTimelines(ofKind: kind)
    }
    return .result()
  }
}

private struct PrayerWidgetTap: ViewModifier {
  let entry: Entry
  @ViewBuilder func body(content: Content) -> some View {
    if #available(iOS 17.0, *), entry.awaitingReload, entry.payload?.day(entry.date) != nil {
      Button(intent: RefreshPrayerWidgetIntent()) {
        content.contentShape(Rectangle())
      }.buttonStyle(.plain).accessibilityHint(Text("Refresh prayer times"))
    } else {
      content.widgetURL(URL(string: "mrequran://mre-quran/prayer-times"))
    }
  }
}

/// The largest text a widget has room for. Larger Text is followed up to here;
/// past it a widget keeps this size, so that nothing is cut off.
private func typeLimit(_ family: WidgetFamily) -> DynamicTypeSize { family == .systemLarge ? .xxLarge : .xLarge }

private extension View {
  /// One line, which gives up some of its size before it gives up letters.
  func oneLine(_ scale: CGFloat = 0.7) -> some View { lineLimit(1).minimumScaleFactor(scale) }
}

/// The first of [choices], fullest first, that is short enough for the widget;
/// the last when none is, and on iOS 15, which cannot measure them.
private struct Fitting<Choice, Content: View>: View {
  let choices: [Choice]
  @ViewBuilder let content: (Choice) -> Content
  var body: some View {
    if #available(iOS 16.0, *) {
      ViewThatFits(in: .vertical) {
        ForEach(choices.indices, id: \.self) { content(choices[$0]) }
      }
    } else if let last = choices.last {
      content(last)
    }
  }
}

private extension Entry {
  /// What to draw: the app's times or, in the widget gallery when there are
  /// none to show, a sample day.
  var shown: Payload? {
    if let payload, payload.next(date) != nil, payload.day(date) != nil { return payload }
    return isPreview ? Payload.sample(date) : payload
  }
}

/// What a prayer widget says before it has a place to work times out for.
private struct Empty: View {
  var body: some View {
    Text(Payload.read()?.labels["empty"] ?? words("Open Mushafi to set your location", arabic: Payload.read()?.rtl ?? systemIsArabic))
      .font(.caption).lineLimit(5).minimumScaleFactor(0.7)
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
  }
}

/// The coming prayer: stacked in the small size, side by side in the medium.
private struct NextView: View {
  @Environment(\.widgetFamily) private var family
  let entry: Entry
  var body: some View {
    let data = entry.shown
    Group {
      if let data, let next = data.next(entry.date) {
        let label = Text(data.labels["next"] ?? "").foregroundStyle(widgetGold)
        let left = TimeLeft(data: data, at: next.at, now: entry.date).foregroundStyle(widgetGold)
        if family == .systemSmall {
          VStack(alignment: .leading, spacing: 2) {
            label.font(.caption).oneLine()
            Text(next.name).font(.title2.weight(.bold)).oneLine(0.6)
            Spacer(minLength: 2)
            Text(next.time).font(.title3.weight(.semibold)).monospacedDigit().oneLine()
            left.font(.caption)
          }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        } else {
          HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
              label.font(.subheadline).oneLine()
              Text(next.name).font(.title.weight(.bold)).oneLine(0.6)
            }.frame(maxWidth: .infinity, alignment: .leading)
            VStack(alignment: .trailing, spacing: 4) {
              Text(next.time).font(.title2.weight(.semibold)).monospacedDigit().oneLine()
              left.font(.subheadline).multilineTextAlignment(.trailing)
            }.frame(maxWidth: .infinity, alignment: .trailing)
          }.frame(maxWidth: .infinity, maxHeight: .infinity)
        }
      } else { Empty() }
    }
    .dynamicTypeSize(...typeLimit(family))
    .environment(\.layoutDirection, (data?.rtl ?? (systemIsArabic)) ? .rightToLeft : .leftToRight)
    .modifier(PrayerWidgetTap(entry: entry))
  }
}
/// The time left until [at]: to the second when the person chose it in the
/// app, or as a relative duration; WidgetKit updates both while visible.
private struct TimeLeft: View {
  let data: Payload; let at: Date; let now: Date
  var body: some View {
    let parts = (data.labels["remaining"] ?? "%1$s left").components(separatedBy: "%1$s")
    let time = data.seconds ? Text(at, style: .timer).monospacedDigit() : Text(at, style: .relative)
    // One Text, so a narrow widget scales the sentence instead of cutting its parts.
    (Text(parts.first ?? "") + time + Text(parts.count > 1 ? parts[1] : ""))
      .oneLine()
      .environment(\.locale, widgetLocale(rtl: data.rtl, arabicDigits: data.arabicDigits))
  }
}
// The widgets' own colours, the same as Android's (`values/widget_colors.xml`,
// `values/widget_card_colors.xml`) and the previews in the app
// (`WidgetPalette`): green, and the app icon's navy for the prayer card.
private func rgb(_ value: Int, _ opacity: Double = 1) -> Color {
  Color(red: Double(value >> 16 & 0xFF) / 255, green: Double(value >> 8 & 0xFF) / 255,
        blue: Double(value & 0xFF) / 255, opacity: opacity)
}
private let greenStart = rgb(0x17372F)
private let greenEnd = rgb(0x2C5A4B)
private let cardNavy = rgb(0x161B26)
private let cardNavyEnd = rgb(0x232B3D)
private let cardGold = rgb(0xE3C27A)
private let cardCream = rgb(0xF4EBD8)
private let widgetMuted = rgb(0xC9C1AE)
private let widgetGold = rgb(0xE9C46A)
/// WidgetKit owns the removable background, including Home Screen clear and tinted modes.
private struct WidgetSurface: ViewModifier {
  var card: Bool = false
  private let style = UserDefaults(suiteName: appGroup)?.string(forKey: "widgetAppearance") ?? "automatic"

  /// Left automatic, each widget keeps its own colours: navy for the prayer
  /// card, green for the others. Both are dark, in light mode too.
  private var backdrop: some View {
    let navy = style == "navy" || (style != "green" && card)
    return LinearGradient(colors: navy ? [cardNavy, cardNavyEnd] : [greenStart, greenEnd],
      startPoint: .topLeading, endPoint: .bottomTrailing)
  }

  @ViewBuilder func body(content: Content) -> some View {
    let ink = content.foregroundStyle(cardCream, widgetMuted).tint(widgetGold)
      .environment(\.colorScheme, .dark)
    if #available(iOS 17.0, *) {
      ink.padding(.horizontal, 12).padding(.vertical, 10).containerBackground(for: .widget) { backdrop }
    } else {
      ink.padding(8).background(backdrop)
    }
  }
}

/// The prayer card: the coming prayer large, its time and the time left, and
/// the day's five prayers along the bottom with the coming one framed in
/// gold; the app icon's navy and gold.
private struct CardView: View {
  let entry: Entry
  var body: some View {
    let data = entry.shown
    Group {
      if let data, let next = data.next(entry.date), let day = data.day(entry.date) {
        // With large text the date goes first, then the times take one row.
        Fitting(choices: [(date: true, perRow: 3), (date: false, perRow: 3), (date: false, perRow: 6)]) {
          card(data, day: day, next: next, showDate: $0.date, perRow: $0.perRow)
        }
      } else {
        Empty().foregroundStyle(cardCream)
      }
    }
    .dynamicTypeSize(...typeLimit(.systemMedium))
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .environment(\.layoutDirection, (data?.rtl ?? (systemIsArabic)) ? .rightToLeft : .leftToRight)
    .modifier(PrayerWidgetTap(entry: entry))
  }

  private func card(_ data: Payload, day: Day, next: Row, showDate: Bool, perRow: Int) -> some View {
    VStack(alignment: .leading, spacing: 2) {
      HStack(alignment: .center, spacing: 8) {
        VStack(alignment: .leading, spacing: 0) {
          Text(data.labels["next"] ?? "").font(.caption.weight(.bold)).foregroundStyle(cardGold).oneLine()
          Text(next.name).font(.title2.weight(.bold)).foregroundStyle(cardCream).oneLine(0.6)
        }
        Spacer(minLength: 0)
        VStack(alignment: .trailing, spacing: 1) {
          Text(next.time).font(.headline.weight(.bold)).foregroundStyle(cardCream).monospacedDigit().oneLine()
          TimeLeft(data: data, at: next.at, now: entry.date).font(.caption).foregroundStyle(cardGold)
            .multilineTextAlignment(.trailing)
        }
      }
      if showDate {
        HStack(spacing: 8) {
          Text(day.date).oneLine(0.8)
          Spacer(minLength: 0)
          Text(day.hijri).oneLine(0.8)
        }.font(.caption2).foregroundStyle(cardCream.opacity(0.6))
      }
      Spacer(minLength: 0)
      Rectangle().fill(cardGold.opacity(0.25)).frame(height: 1)
      times(day, next: next, perRow: perRow)
    }
  }

  private func times(_ day: Day, next: Row, perRow: Int) -> some View {
    let tomorrow = !day.rows.contains { $0.id != "sunrise" && $0.at > entry.date }
    return VStack(spacing: 2) {
      ForEach(Array(stride(from: 0, to: day.rows.count, by: perRow)), id: \.self) { start in
        HStack(spacing: perRow > 3 ? 1 : 4) {
          ForEach(day.rows[start..<min(start + perRow, day.rows.count)]) { row in
            let coming = row.id != "sunrise" && row.id == next.id && (tomorrow || row.at == next.at)
            VStack(spacing: 0) {
              Text(row.name).font(.caption2).foregroundStyle(cardCream.opacity(0.65)).oneLine()
              Text(coming ? next.time : row.time).font(.caption2.weight(.bold)).foregroundStyle(cardCream)
                .monospacedDigit().oneLine(0.6)
            }
            .padding(.horizontal, 2).padding(.vertical, 1).frame(maxWidth: .infinity)
            .background(RoundedRectangle(cornerRadius: 10).fill(coming ? cardGold.opacity(0.18) : .clear))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(coming ? cardGold : .clear, lineWidth: 1))
          }
        }
      }
    }
  }
}
/// Today's times as a list: one column, or two side by side in the medium size.
private struct ScheduleView: View {
  private enum DateLine { case full, short, hidden }
  private struct Board { let date: DateLine; let columns: [[Row]] }

  @Environment(\.widgetFamily) private var family
  let entry: Entry
  var body: some View {
    let data = entry.shown
    Group {
      if let data, let day = data.day(entry.date) {
        let options = UserDefaults(suiteName: appGroup)?.dictionary(forKey: "prayerScheduleOptions") ?? [:]
        let next = data.next(entry.date)
        let afterLastPrayer = !day.rows.contains { $0.id != "sunrise" && $0.at > entry.date }
        Fitting(choices: boards(data, day: day, options: options)) { board in
          let upcomingOnly = board.columns.first?.first.map { row in !day.rows.contains { $0.at == row.at } } ?? false
          VStack(alignment: .leading, spacing: family == .systemLarge ? 6 : 2) {
            if board.date != .hidden {
              header(day, line: board.date)
              Rectangle().fill(widgetGold.opacity(0.25)).frame(height: 1).padding(.horizontal, 4)
            }
            HStack(alignment: .top, spacing: 10) {
              ForEach(board.columns.indices, id: \.self) { index in
                column(board.columns[index], data: data, next: next,
                       afterLastPrayer: afterLastPrayer && !upcomingOnly, options: options)
              }
            }
          }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
      } else { Empty() }
    }
    .dynamicTypeSize(...typeLimit(family))
    .environment(\.layoutDirection, (data?.rtl ?? (systemIsArabic)) ? .rightToLeft : .leftToRight)
    .modifier(PrayerWidgetTap(entry: entry))
  }

  /// What may be shown, fullest first: the whole day while it fits, then the
  /// next three prayers, then less of the date.
  private func boards(_ data: Payload, day: Day, options: [String: Any]) -> [Board] {
    let showDate = options["showDate"] as? Bool ?? true
    let showSunrise = options["showSunrise"] as? Bool ?? true
    let today = day.rows.filter { $0.id != "sunrise" || showSunrise }
    let upcoming = Array(data.days.flatMap(\.rows)
      .filter { $0.id != "sunrise" && $0.at > entry.date }
      .sorted { $0.at < $1.at }.prefix(3))
    let half = (today.count + 1) / 2
    let whole = family == .systemMedium ? [Array(today.prefix(half)), Array(today.dropFirst(half))] : [today]
    var dates: [DateLine] = showDate ? [.full] : [.hidden]
    if showDate, family == .systemSmall { dates.append(.short) }
    var boards: [Board] = []
    if options["upcomingOnly"] as? Bool != true { boards += dates.map { Board(date: $0, columns: whole) } }
    boards += dates.map { Board(date: $0, columns: [upcoming]) }
    boards.append(Board(date: .hidden, columns: [upcoming]))
    boards.append(Board(date: .hidden, columns: [Array(upcoming.prefix(2))]))
    return boards
  }

  @ViewBuilder private func header(_ day: Day, line: DateLine) -> some View {
    let date = Text(day.date).bold()
    let hijri = Text(day.hijri).foregroundStyle(widgetGold)
    let stacked = VStack(alignment: .leading, spacing: 0) { date.oneLine(); hijri.oneLine(0.6) }
    Group {
      if line == .short {
        date.oneLine()
      } else if #available(iOS 16.0, *) {
        ViewThatFits(in: .horizontal) {
          HStack(spacing: 4) { date; hijri }.lineLimit(1)
          stacked
        }
      } else { stacked }
    }.font(family == .systemLarge ? .footnote : .caption2).padding(.horizontal, 4)
  }

  private func column(_ rows: [Row], data: Payload, next: Row?, afterLastPrayer: Bool,
                      options: [String: Any]) -> some View {
    let largeText = options["largeText"] as? Bool ?? false
    let showCountdown = options["showCountdown"] as? Bool ?? true
    let font: Font = family == .systemLarge ? (largeText ? .title3 : .body)
      : family == .systemMedium ? (largeText ? .callout : .footnote)
      : (largeText ? .subheadline : .caption)
    return VStack(spacing: family == .systemLarge ? 4 : 1) {
      ForEach(rows) { row in
        let coming = row.id == next?.id && (row.at == next?.at || afterLastPrayer)
        VStack(spacing: 0) {
          if coming, showCountdown, let next {
            TimeLeft(data: data, at: next.at, now: entry.date)
              .font(.caption2).foregroundStyle(widgetGold).multilineTextAlignment(.center)
          }
          HStack(spacing: 4) {
            Text(row.name).oneLine()
            Spacer(minLength: 0)
            Text(coming ? (next?.time ?? row.time) : row.time).monospacedDigit().bold().oneLine()
          }.font(font)
          // Sunrise is no prayer: it is said more quietly.
          .foregroundStyle(row.id == "sunrise" ? widgetMuted : cardCream)
        }
        // A row keeps its own height: the framed one needs more than its share.
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, 4)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(RoundedRectangle(cornerRadius: 10).fill(coming ? widgetGold.opacity(0.2) : .clear))
        .accessibilityElement(children: .combine)
      }
    }
  }
}
private struct AdhkarEntry: TimelineEntry { let date: Date; let payload: AdhkarPayload? }
private struct AdhkarProvider: TimelineProvider {
  func placeholder(in context: Context) -> AdhkarEntry { AdhkarEntry(date: .now, payload: .sample()) }
  func getSnapshot(in context: Context, completion: @escaping (AdhkarEntry) -> Void) { completion(AdhkarEntry(date: .now, payload: .read() ?? (context.isPreview ? .sample() : nil))) }
  func getTimeline(in context: Context, completion: @escaping (Timeline<AdhkarEntry>) -> Void) { completion(Timeline(entries: [AdhkarEntry(date: .now, payload: .read())], policy: .atEnd)) }
}
private struct SuggestedDhikrView: View {
  @Environment(\.widgetFamily) private var family
  let entry: AdhkarEntry
  var body: some View {
    Group { if let data = entry.payload {
      // A long name with large text drops the count first, then the label.
      Fitting(choices: [(label: true, count: true), (label: true, count: false), (label: false, count: false)]) { show in
        VStack(alignment: .leading, spacing: 6) {
          if show.label { Text(data.label).font(.caption.weight(.bold)).foregroundStyle(widgetGold).oneLine() }
          Text(data.title).font(.headline).lineLimit(family == .systemSmall ? 3 : 2).minimumScaleFactor(0.7)
          ProgressView(value: data.fraction)
          if show.count { Text(data.progressLabel ?? "\(data.done) / \(data.total)").font(.caption2).foregroundStyle(.secondary).oneLine() }
        }.frame(maxWidth:.infinity,maxHeight:.infinity,alignment:.leading)
      }
    } else {
      Text(words("Open Mushafi to load your adhkar.", arabic: Payload.read()?.rtl ?? systemIsArabic)).font(.caption).lineLimit(5).minimumScaleFactor(0.7)
        .frame(maxWidth:.infinity,maxHeight:.infinity,alignment:.leading)
    } }
      .dynamicTypeSize(...typeLimit(family))
      .environment(\.layoutDirection, (entry.payload?.rtl ?? (systemIsArabic)) ? .rightToLeft : .leftToRight)
      .widgetURL(URL(string: entry.payload.flatMap { $0.payload.hasPrefix("adhkar:") ? "mrequran://mre-quran/adhkar/\($0.payload.dropFirst("adhkar:".count))" : nil } ?? "mrequran://mre-quran/tools/adhkar"))
  }
}
private let tasbihKey = "tasbihWidgetCount"
@available(iOS 17.0, *)
struct TasbihCountIntent: AppIntent {
  static var title: LocalizedStringResource = "Count"
  @MainActor func perform() async throws -> some IntentResult {
    let defaults = UserDefaults(suiteName: appGroup)
    defaults?.set((defaults?.integer(forKey: tasbihKey) ?? 0) + 1, forKey: tasbihKey)
    return .result()
  }
}
@available(iOS 17.0, *)
struct TasbihResetIntent: AppIntent {
  static var title: LocalizedStringResource = "Reset"
  @MainActor func perform() async throws -> some IntentResult {
    UserDefaults(suiteName: appGroup)?.set(0, forKey: tasbihKey)
    return .result()
  }
}
private struct TasbihEntry: TimelineEntry { let date: Date; let count: Int; var haptics = true }
private struct TasbihProvider: TimelineProvider {
  private func entry() -> TasbihEntry {
    let defaults = UserDefaults(suiteName: appGroup)
    return TasbihEntry(date: .now, count: defaults?.integer(forKey: tasbihKey) ?? 0,
                       haptics: defaults?.object(forKey: "tasbihHaptics") as? Bool ?? true)
  }
  func placeholder(in context: Context) -> TasbihEntry { TasbihEntry(date: .now, count: 0) }
  func getSnapshot(in context: Context, completion: @escaping (TasbihEntry) -> Void) { completion(entry()) }
  func getTimeline(in context: Context, completion: @escaping (Timeline<TasbihEntry>) -> Void) { completion(Timeline(entries: [entry()], policy: .never)) }
}
private struct TasbihView: View {
  let entry: TasbihEntry
  var body: some View {
    let rtl = AdhkarPayload.read()?.rtl ?? Payload.read()?.rtl ?? systemIsArabic
    let arabicDigits = AdhkarPayload.read()?.arabicDigits ?? Payload.read()?.arabicDigits ?? systemIsArabic
    return content
      .dynamicTypeSize(...typeLimit(.systemSmall))
      .environment(\.layoutDirection, rtl ? .rightToLeft : .leftToRight)
      .environment(\.locale, widgetLocale(rtl: rtl, arabicDigits: arabicDigits))
  }
  private var content: AnyView {
    if #available(iOS 17.0, *) {
      return AnyView(InteractiveTasbihView(entry: entry))
    }
    return AnyView(LegacyTasbihView(entry: entry))
  }
}
@available(iOS 17.0, *)
private struct InteractiveTasbihView: View {
  let entry: TasbihEntry
  var body: some View {
    let count = displayDigits(entry.count, arabic: AdhkarPayload.read()?.arabicDigits ?? systemIsArabic)
    let ar = AdhkarPayload.read()?.rtl ?? Payload.read()?.rtl ?? systemIsArabic
    VStack(spacing: 6) {
      Text(words("Tasbih", arabic: ar)).font(.caption.weight(.bold)).foregroundStyle(widgetGold).oneLine()
      Button(intent: TasbihCountIntent()) {
        Text(verbatim: count).widgetAccentable().font(.system(size: 44, weight: .bold))
          .monospacedDigit().oneLine(0.4)
          .frame(maxWidth: .infinity, maxHeight: .infinity).contentShape(Rectangle())
      }.buttonStyle(.plain)
        .accessibilityLabel(Text(words("Count", arabic: ar))).accessibilityValue(Text(verbatim: count))
        .sensoryFeedback(.impact(weight: .medium), trigger: entry.count) { old, new in
          new > old && entry.haptics
        }
      Button(intent: TasbihResetIntent()) { Text(words("Reset", arabic: ar)).font(.caption).oneLine() }.buttonStyle(.bordered).tint(cardCream).disabled(entry.count == 0)
    }.frame(maxWidth: .infinity, maxHeight: .infinity)
  }
}
private struct LegacyTasbihView: View {
  let entry: TasbihEntry
  var body: some View {
    let count = displayDigits(entry.count, arabic: AdhkarPayload.read()?.arabicDigits ?? systemIsArabic)
    let ar = AdhkarPayload.read()?.rtl ?? Payload.read()?.rtl ?? systemIsArabic
    VStack(spacing: 6) {
      Text(words("Tasbih", arabic: ar)).font(.caption.weight(.bold)).foregroundStyle(widgetGold).oneLine()
      Text(verbatim: count).font(.system(size: 44, weight: .bold)).oneLine(0.4)
      Text(words("Update iOS to use the tasbih", arabic: ar)).font(.caption2).foregroundStyle(.secondary)
        .multilineTextAlignment(.center).lineLimit(3).minimumScaleFactor(0.7)
    }.frame(maxWidth: .infinity, maxHeight: .infinity)
  }
}
private extension WidgetConfiguration {
  /// The widgets pad themselves (`WidgetSurface`): the system's wider margins
  /// left too little room for the times.
  func ownMargins() -> some WidgetConfiguration {
    if #available(iOS 17.0, *) { return contentMarginsDisabled() }
    return self
  }
}
struct TasbihWidget: Widget { let kind="TasbihWidget"; var body: some WidgetConfiguration { StaticConfiguration(kind:kind,provider:TasbihProvider()){TasbihView(entry:$0).modifier(WidgetSurface())}.configurationDisplayName("Tasbih").description("Count your tasbih from the home screen").supportedFamilies([.systemSmall,.systemMedium]).ownMargins() } }
struct PrayerCardWidget: Widget { let kind="PrayerCardWidget"; var body: some WidgetConfiguration { StaticConfiguration(kind:kind,provider:Provider()){CardView(entry:$0).modifier(WidgetSurface(card: true))}.configurationDisplayName("Prayer card").description("The next prayer, countdown, prayers, sunrise and date").supportedFamilies([.systemMedium]).ownMargins() } }
struct PrayerWidget: Widget { let kind="NextPrayerWidget"; var body: some WidgetConfiguration { StaticConfiguration(kind:kind,provider:Provider()){NextView(entry:$0).modifier(WidgetSurface())}.configurationDisplayName("Prayer times").description("The next prayer and countdown").supportedFamilies([.systemSmall,.systemMedium]).ownMargins() } }
struct PrayerScheduleWidget: Widget { let kind="PrayerScheduleWidget"; var body: some WidgetConfiguration { StaticConfiguration(kind:kind,provider:Provider()){ScheduleView(entry:$0).modifier(WidgetSurface())}.configurationDisplayName("Today’s prayer times").description("Today’s prayers, sunrise and date").supportedFamilies([.systemSmall,.systemMedium,.systemLarge]).ownMargins() } }
struct SuggestedDhikrWidget: Widget { let kind="SuggestedDhikrWidget"; var body: some WidgetConfiguration { StaticConfiguration(kind:kind,provider:AdhkarProvider()){SuggestedDhikrView(entry:$0).modifier(WidgetSurface())}.configurationDisplayName("Suggested dhikr").description("A suggested dhikr and your saved progress").supportedFamilies([.systemSmall,.systemMedium]).ownMargins() } }
/// What iOS keeps with each prayer alarm: nothing. The app declares the same
/// empty type (`PrayerAlarmClock` in AppDelegate.swift); the two must match.
@available(iOS 26.0, *)
struct PrayerAlarmMetadata: AlarmMetadata {}

/// A prayer alarm put off by Snooze, on the lock screen and in the Dynamic
/// Island: its words and the time left until it rings again. iOS draws the
/// ringing alarm itself; this is the countdown AlarmKit asks the app for.
@available(iOS 26.0, *)
struct PrayerAlarmActivity: Widget {
  var body: some WidgetConfiguration {
    ActivityConfiguration(for: AlarmAttributes<PrayerAlarmMetadata>.self) { context in
      HStack(spacing: 12) {
        Image(systemName: "alarm.fill").font(.title2).foregroundStyle(context.attributes.tintColor)
        VStack(alignment: .leading, spacing: 2) {
          Text(context.attributes.presentation.alert.title).font(.headline).lineLimit(2).minimumScaleFactor(0.7)
          PrayerAlarmTimeLeft(mode: context.state.mode).font(.title3.monospacedDigit()).lineLimit(1)
        }
        Spacer(minLength: 0)
      }
      .padding()
      .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    } dynamicIsland: { context in
      DynamicIsland {
        DynamicIslandExpandedRegion(.leading) {
          Image(systemName: "alarm.fill").foregroundStyle(context.attributes.tintColor)
        }
        DynamicIslandExpandedRegion(.center) {
          Text(context.attributes.presentation.alert.title).lineLimit(1)
        }
        DynamicIslandExpandedRegion(.trailing) {
          PrayerAlarmTimeLeft(mode: context.state.mode).monospacedDigit()
        }
      } compactLeading: {
        Image(systemName: "alarm.fill").foregroundStyle(context.attributes.tintColor)
      } compactTrailing: {
        PrayerAlarmTimeLeft(mode: context.state.mode).monospacedDigit().lineLimit(1).minimumScaleFactor(0.6).frame(maxWidth: 52)
      } minimal: {
        Image(systemName: "alarm.fill").foregroundStyle(context.attributes.tintColor)
      }
    }
  }
}

/// The time left until a snoozed alarm rings again, counted by iOS itself.
@available(iOS 26.0, *)
private struct PrayerAlarmTimeLeft: View {
  let mode: AlarmPresentationState.Mode
  var body: some View {
    switch mode {
    case .countdown(let countdown):
      Text(timerInterval: Date.now...countdown.fireDate, countsDown: true)
    case .paused(let paused):
      Text(Duration.seconds(paused.totalCountdownDuration - paused.previouslyElapsedDuration), format: .time(pattern: .minuteSecond))
    case .alert(let alert):
      Text(String(format: "%02d:%02d", alert.time.hour, alert.time.minute))
    @unknown default:
      EmptyView()
    }
  }
}

/// What iOS keeps with each prayer count down. The app, which asks for it,
/// declares the same type (`AppDelegate.swift`): the two must match.
@available(iOS 16.1, *)
struct PrayerCountdownAttributes: ActivityAttributes {
  struct ContentState: Codable, Hashable {}

  let key: String
  let start: Date
  let turn: Date
  let end: Date
  let title: String
  let line: String
  let afterTitle: String
  let afterLine: String
  let rtl: Bool
  let arabicDigits: Bool
}

/// The time left to the adhan or the iqama, on the lock screen and in the
/// Dynamic Island. It goes stale when the first count ends, which is when it
/// turns to what comes after.
@available(iOS 26.0, *)
struct PrayerCountdownActivity: Widget {
  var body: some WidgetConfiguration {
    ActivityConfiguration(for: PrayerCountdownAttributes.self) { context in
      let item = context.attributes
      // By the clock too: one asked for after the turn may not be stale yet.
      let turned = context.isStale || Date.now >= item.turn
      HStack(spacing: 12) {
        Image(systemName: "timer").font(.title2).foregroundStyle(cardGold)
        VStack(alignment: .leading, spacing: 2) {
          CountdownTitle(item: item, stale: turned).font(.headline)
          CountdownLine(item: item, stale: turned)
            .font(.caption).foregroundStyle(cardCream.opacity(0.75))
        }
        Spacer(minLength: 0)
        CountdownTime(item: item, stale: turned)
          .font(.title.weight(.semibold)).foregroundStyle(cardGold).frame(maxWidth: 110)
      }
      .padding()
      .foregroundStyle(cardCream)
      .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
      .environment(\.layoutDirection, item.rtl ? .rightToLeft : .leftToRight)
      .activityBackgroundTint(cardNavy)
      .activitySystemActionForegroundColor(cardCream)
    } dynamicIsland: { context in
      let item = context.attributes
      let turned = context.isStale || Date.now >= item.turn
      let direction: LayoutDirection = item.rtl ? .rightToLeft : .leftToRight
      return DynamicIsland {
        DynamicIslandExpandedRegion(.leading) {
          Image(systemName: "timer").foregroundStyle(cardGold)
        }
        DynamicIslandExpandedRegion(.center) {
          CountdownTitle(item: item, stale: turned)
            .environment(\.layoutDirection, direction)
        }
        DynamicIslandExpandedRegion(.trailing) {
          CountdownTime(item: item, stale: turned)
            .foregroundStyle(cardGold).frame(maxWidth: 72)
        }
        DynamicIslandExpandedRegion(.bottom) {
          CountdownLine(item: item, stale: turned)
            .font(.caption).environment(\.layoutDirection, direction)
        }
      } compactLeading: {
        Image(systemName: "timer").foregroundStyle(cardGold)
      } compactTrailing: {
        CountdownTime(item: item, stale: turned)
          .foregroundStyle(cardGold).frame(maxWidth: 52)
      } minimal: {
        Image(systemName: "timer").foregroundStyle(cardGold)
      }
    }
  }
}

@available(iOS 26.0, *)
private struct CountdownTitle: View {
  let item: PrayerCountdownAttributes
  let stale: Bool
  var body: some View {
    Text(verbatim: stale ? item.afterTitle : item.title).lineLimit(1).minimumScaleFactor(0.7)
  }
}

@available(iOS 26.0, *)
private struct CountdownLine: View {
  let item: PrayerCountdownAttributes
  let stale: Bool
  var body: some View {
    Text(verbatim: stale ? item.afterLine : item.line).lineLimit(1).minimumScaleFactor(0.7)
  }
}

/// The time left, counted by iOS itself; nothing once there is none to count.
@available(iOS 26.0, *)
private struct CountdownTime: View {
  let item: PrayerCountdownAttributes
  let stale: Bool
  var body: some View {
    if !stale || item.end > item.turn {
      Text(timerInterval: stale ? item.turn...item.end : item.start...item.turn, countsDown: true)
        .monospacedDigit()
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .multilineTextAlignment(.center)
        .environment(\.locale, widgetLocale(rtl: item.rtl, arabicDigits: item.arabicDigits))
    }
  }
}

@main struct PrayerWidgetBundle: WidgetBundle {
  var body: some Widget {
    PrayerWidget(); PrayerCardWidget(); PrayerScheduleWidget(); SuggestedDhikrWidget(); TasbihWidget()
    if #available(iOS 26.0, *) {
      PrayerAlarmActivity()
      PrayerCountdownActivity()
    }
  }
}
