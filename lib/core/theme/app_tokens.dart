import 'package:flutter/widgets.dart';

/// Shared design tokens. Every themed surface, field, and sheet reads these so
/// the whole app keeps one radius, spacing, and size rhythm.
abstract final class AppTokens {
  /// How long changes must pause before a draft is written.
  static const Duration draftPause = Duration(milliseconds: 800);

  /// Font family for Quran text: Amiri Quran (SIL OFL 1.1), bundled in
  /// `assets/fonts/amiri_quran`. See `docs/QURAN_SOURCES.md`.
  static const String quranFontFamily = 'AmiriQuran';

  /// Font family for the Mushaf reader: KFGQPC Uthmanic Script Hafs, bundled
  /// in `assets/fonts/kfgqpc_hafs`. It draws the King Fahd Complex text and
  /// its ayah-number glyphs. See `docs/QURAN_SOURCES.md`.
  static const String mushafFontFamily = 'KfgqpcHafs';

  /// Corner radius of fields, buttons, and list rows.
  static const double radiusField = 16;

  /// Corner radius of cards and glass panels.
  static const double radiusCard = 24;

  /// Corner radius of a small icon badge.
  static const double radiusBadge = 12;

  /// Side of a small icon badge, as used in list rows.
  static const double badgeSmall = 36;

  /// Side of a standard icon badge, as used in tile cards.
  static const double badgeMedium = 44;

  /// Side of a large icon badge, as used in empty states.
  static const double badgeLarge = 72;

  /// Inner padding of cards that hold free content.
  static const double cardPadding = 16;

  /// Height of a placeholder standing for one tile card while a list loads.
  static const double skeletonTile = 76;

  /// Inner padding of hero panels.
  static const double heroPadding = 20;

  /// Text scale from which a row's leading badge moves above its text, so
  /// large text keeps the full width of the row.
  static const double stackTextScale = 1.5;

  /// How long the closing hint stays to be read, between arriving and going.
  static const Duration closeHintLife = Duration(seconds: 4);

  /// How far the closing hint's hand nudges the way to pull.
  static const double closeHintNudge = 6;

  /// The Mushaf closing on its cover, or opening: drawing back to both pages,
  /// the board's swing, and the closed book coming to the middle.
  static const Duration motionBook = Duration(milliseconds: 1300);

  /// The closed Mushaf turning over to its front.
  static const Duration motionBookTurn = Duration(milliseconds: 750);

  /// The share of the room the two facing pages take while the book closes.
  static const double facingPagesRoom = 0.94;

  /// The leather showing round the open pages.
  static const double openBookRim = 6;

  /// How much of the reader's room the closed Mushaf takes, at most.
  static const double closedBookRoom = 0.74;

  /// The closed Mushaf's height for its width.
  static const double closedBookTallness = 1.45;

  /// The closed Mushaf's thickness for its width.
  static const double closedBookDepth = 0.14;

  /// How far the closed Mushaf is turned and tipped, in radians, so its
  /// thickness shows.
  static const double closedBookYaw = 0.36;

  /// How far it is tipped to show its foot.
  static const double closedBookPitch = 0.18;

  /// Duration of state changes on cards (highlight, completion).
  static const Duration motionMedium = Duration(milliseconds: 250);

  /// How quickly a pressed card gives under the finger, and returns.
  static const Duration motionPress = Duration(milliseconds: 120);

  /// How quickly the reader's floating bars, and the page labels that step
  /// aside for them, come and go.
  static const Duration motionReaderBars = Duration(milliseconds: 220);

  /// How long the ayah a tap touched on a printed page flashes.
  static const Duration motionTouchFlash = Duration(milliseconds: 520);

  /// The size a pressed card gives to, as a share of its own.
  static const double pressScale = 0.97;

  /// How long a page's centrepiece takes to arrive when the page opens: long
  /// enough for its soft overshoot to be seen.
  static const Duration motionEntrance = Duration(milliseconds: 450);

  /// The size an arriving centrepiece grows from, as a share of its own.
  static const double entranceScale = 0.7;

  /// How much of itself a page shows while what it needs is still loading:
  /// all in place, and plainly not live yet.
  static const double inertOpacity = 0.5;

  /// How tall the strip of a place's photos is.
  static const double photoStripHeight = 180;

  /// How opaque the strip crediting a map's makers is over the map.
  static const double mapCreditOpacity = 0.85;

  /// Size of the ⓘ that reveals a map's credit.
  static const double mapCreditIcon = 20;

  /// Room kept clear along a map's foot, on both sides, for its maker's logo
  /// (Google's must always show) and the ⓘ of its credit: nothing of the
  /// app's is drawn over it.
  static const double mapLogoRoom = 48;

  /// The least height of a map that shows its hint at the top: a shorter one
  /// would bring the words down onto the pin.
  static const double mapHintRoom = 240;

  /// The least width of a map whose buttons may stand in two columns.
  static const double mapTwoColumnsWidth = 280;

  /// A map's main button, the way to where the person is.
  static const double mapMainTarget = 56;

  /// Lift of a map's main button off the map.
  static const double mapButtonElevation = 3;

  /// The least height a panel under a map leaves it, so the map keeps its
  /// main button.
  static const double mapMinHeight = 136;

  /// The width of a panel standing beside a map, in a wide window.
  static const double mapPanelWidth = 320;

  /// The widest a card under a map is: on a tablet it stands in the middle.
  static const double mapCardMaxWidth = 560;

  /// The height of the small map that shows where a saved place is.
  static const double mapPreviewHeight = 176;

  /// The strip at a small map's foot that its maker's logo and credit take,
  /// which a button standing there is kept above.
  static const double mapCreditClear = 28;

  /// How far the pin over a map lifts while the map moves under it.
  static const double mapPinLift = 8;

  /// A line drawn on a map.
  static const double mapLineWidth = 3;

  /// The room of the beam that shows which way the phone points on a map.
  static const double mapHeadingSize = 112;

  /// Material's top bar when a search field stands in it.
  static const double searchBarHeight = 64;

  /// The glass bar when a search field stands in it.
  static const double glassSearchBarHeight = 56;

  /// How far text in what stands around a page's content, a top bar or a
  /// map's hint, grows with the system's size: more would push the content
  /// away, and the platforms' own bars grow no further.
  static const double chromeTextScaleMax = 1.3;

  /// The widest a search field and its suggestions are.
  static const double searchMaxWidth = 640;

  /// The most height of the places suggested under a search field.
  static const double suggestionsMaxHeight = 360;

  /// Lift of the suggestions off the map under them.
  static const double suggestionsElevation = 4;

  /// The pause in typing after which places are asked for.
  static const Duration searchDebounce = Duration(milliseconds: 400);

  /// How long a wait lasts before a bar says the page is loading. A shorter
  /// one shows no loader at all.
  static const Duration loaderDelay = Duration(milliseconds: 150);

  /// Thickness of the loading line on the bottom edge of a Material bar.
  static const double barProgressHeight = 3;

  /// How strong the unfilled track of a progress line is on a hero card, as
  /// a share of the card's ink.
  static const double heroTrackOpacity = 0.2;

  /// Least side of a button in car mode, for a glance and a thumb in a moving
  /// car.
  static const double carButton = 88;

  /// The play and pause button of car mode.
  static const double carPlay = 120;

  /// The glyph of the big buttons of car mode.
  static const double carIcon = 64;

  /// Corner radius of bottom sheets.
  static const double radiusSheet = 28;

  /// Corner radius of the floating iOS sheet.
  static const double radiusSheetFloating = 38;

  /// Gap between a floating iOS sheet and the screen edges.
  static const double sheetInset = 8;

  /// Room under the last control of a short sheet.
  static const double sheetEndPadding = 20;

  /// Minimum touch target height.
  static const double minTarget = 48;

  /// Room kept under a list for a bar of two button rows floating over it.
  static const double selectionBarRoom = 128;

  /// The play and pause button of the recitation bar.
  static const double playButton = 56;

  /// How far a page is scrolled down before the mini player folds.
  static const double playerFoldDrag = 64;

  /// How far it is scrolled back up before the mini player is full again.
  static const double playerUnfoldDrag = 40;

  /// Least height of the mini player.
  static const double miniPlayerHeight = 64;

  /// The turning arrow of the player's seconds buttons, and the number in it.
  static const double skipIcon = 34;

  /// Above this text scale the Tools tab's tiles stand two across, not
  /// three.
  static const double largeTextScale = 1.3;

  /// The room for the number inside [skipIcon]'s ring, clear of its arrow head,
  /// and how far below the glyph's middle it stands, each a share of the glyph.
  static const double skipRingWidth = .4;
  static const double skipRingHeight = .31;
  static const double skipRingDrop = .1;

  /// The narrowest mini player that has room for «next» beside its words.
  static const double miniPlayerNextMinWidth = 300;

  /// The narrowest a card may be to put both ends of a range side by side.
  static const double rangeEndsWidth = 300;

  /// The tile of one of the person's own pictures or films in a video.
  static const double videoClipWidth = 72;

  /// How tall that tile is, with its length under it.
  static const double videoClipHeight = 140;

  /// The tracks of the video's timeline: its ruler, its clips, a text or the
  /// ayahs, the end of a block that is taken, and the mark between clips.
  static const double timelineRuler = 26;
  static const double timelineTick = 7;
  static const double timelineClips = 56;
  static const double timelineText = 30;
  static const double timelineHandle = 22;

  /// The room before the video's start and after its end on the timeline.
  static const double timelineLead = 24;
  static const double timelineJoint = 26;

  /// The line height of ayahs written with all their marks.
  static const double quranLineHeight = 1.9;

  /// The room the sleep timer's time takes in the mini player.
  static const double miniPlayerTimerWidth = 72;

  /// Widest the players grow on a large window: past it their controls drift
  /// apart.
  static const double playerBarMaxWidth = 640;

  /// Narrowest the player lays itself out on one row.
  static const double playerOneRowMinWidth = 520;

  /// Width of the page pill while the player is docked beside it.
  static const double readerDockedPillWidth = 200;

  /// Blur of the glass of the floating navigation, which text may run under.
  static const double chromeGlassBlur = 18;

  /// How much of the paper the navigation's glass holds, so that what is
  /// behind never competes with its icons and names.
  static const double chromeGlassTint = 0.78;

  /// The same where it lies over the Quran's text: all but opaque.
  static const double chromeGlassTintOverText = 0.96;

  /// A floating snack bar's room at its sides.
  static const double snackBarGutter = 15;

  /// How long a snack bar stays that has more to take in, two lines or a
  /// button: long enough to read it and reach it.
  static const Duration snackBarLong = Duration(seconds: 6);

  /// The mini player's words follow the text size up to here: at the largest
  /// sizes it would take a third of the page. The full player follows it all.
  static const double miniPlayerMaxScale = 1.3;

  /// Widest the full player's content grows on a wide window.
  static const double fullPlayerMaxWidth = 560;

  /// Opacity of the main text of the sleep screen: dim, for a dark room.
  static const double sleepDimOpacity = 0.55;

  /// Opacity of the secondary text of the sleep screen.
  static const double sleepFaintOpacity = 0.38;

  /// Opacity of the fill of the sleep screen's buttons.
  static const double sleepButtonOpacity = 0.2;

  /// The play and pause button of the sleep screen.
  static const double sleepPlayButton = 96;

  /// How long the sleep screen's controls stay after a tap.
  static const Duration sleepControlsFor = Duration(seconds: 5);

  /// Size of the previous and next icons of the full player.
  static const double playerStepIcon = 32;

  /// The big play and pause button of the full player.
  static const double fullPlayButton = 72;

  /// Inner padding of a filled field.
  static const EdgeInsetsDirectional fieldPadding =
      EdgeInsetsDirectional.symmetric(horizontal: 18, vertical: 14);

  /// Height of the big tap-to-count button on an adhkar card.
  static const double counterButtonHeight = 56;

  /// Largest the tasbih's counting ring grows.
  static const double tasbihRingMax = 320;

  /// Smallest the tasbih's counting ring shrinks to before its page scrolls.
  static const double tasbihRingMin = 180;

  /// Width of the tasbih's side panel on a wide window, beside the ring.
  static const double tasbihPanelWidth = 360;

  /// About the height of the lap and the day under the tasbih's ring, before
  /// the text size scales it: two lines.
  static const double tasbihLabelsHeight = 72;

  /// Height of the tallest bar of the tasbih's last seven days.
  static const double tasbihBarMax = 72;

  /// Page gutter on compact widths.
  static const double gutterCompact = 16;

  /// Page gutter on medium and expanded widths.
  static const double gutterWide = 24;

  /// Widest a page's content column grows on a wide window.
  static const double contentMaxWidth = 960;

  /// Widest a column of explanatory prose grows, so a line stays short
  /// The line height of the privacy policy's text, as open as its web page.
  static const double policyLineHeight = 1.6;

  /// enough for the eye to find the next one.
  static const double readingMaxWidth = 680;

  /// The lead paragraph of an explanatory page (its summary), as a share of
  /// the body text's size.
  static const double readingLeadScale = 1.15;

  /// The accent edge of a quotation and the marker of a heading in
  /// explanatory text.
  static const double readingEdge = 3;

  /// The accent dot of a bulleted line in explanatory text.
  static const double readingBullet = 6;

  /// Room above and below a page's scrolling content, beyond the system and
  /// bar insets.
  static const double pageEdge = 16;

  /// Small gaps between related controls.
  static const double spaceSmall = 8;

  /// Standard gap between adjacent sections.
  static const double spaceMedium = 12;

  /// Room before a sheet's actions.
  static const double spaceLarge = 20;

  /// Gap between titled groups of a page, such as those of the settings.
  static const double spaceSection = 28;

  /// Room around the message of an empty list.
  static const double emptyStatePadding = 32;

  /// Room given to an empty or error state shown inside a scrolling list.
  static const double emptyStateHeight = 280;

  /// Between a title and the line under it.
  static const double spaceHairline = 2;

  /// Between small tags, across and down, and under a heading over its text.
  static const double tagGap = 6;

  /// Between a badge and the label beside it.
  static const double spaceSnug = 10;

  /// Least height of a row of the index and of search results.
  static const double indexRowMinHeight = 72;

  /// Room under a surah's name written in [quranFontFamily]: the tails of its
  /// letters hang up to 5 logical pixels below the line. Grows with the text.
  static const double quranNameRoom = 8;

  /// Least width of the number at the start of an index row.
  static const double indexNumberWidth = 36;

  /// Where the line between two index rows starts: past the number.
  static const double indexDividerIndent = 60;

  /// Inner padding of a row of the index: a little less at the end, where
  /// its button carries its own room.
  static const EdgeInsetsDirectional indexRowPadding =
      EdgeInsetsDirectional.fromSTEB(12, 10, 8, 10);

  /// Room around the heading over a group of index rows.
  static const EdgeInsetsDirectional indexHeaderPadding =
      EdgeInsetsDirectional.only(start: 4, top: 14, bottom: 4);

  /// An icon inside a text button.
  static const double iconInButton = 20;

  /// Size and line height of the words of a dhikr, before the person's own
  /// text size is applied.
  static const double adhkarFontSize = 24;
  static const double adhkarLineHeight = 2;

  /// A surah's name heading its ayahs in a dhikr that recites several surahs,
  /// as a share of the words' size.
  static const double surahTitleScale = 0.8;

  /// Size and line height of the evidence under a dhikr, before the
  /// person's own text size is applied. The line height is also that of a
  /// tafsir and of the occasions of revelation.
  static const double evidenceFontSize = 19;
  static const double evidenceLineHeight = 1.9;

  /// Size of the ayah above its tafsir or its occasion of revelation, before
  /// the person's own text size is applied.
  static const double sheetAyahFontSize = 22;

  /// Size of the ayah a child learns, before the person's own text size is
  /// applied: large enough to read along from beside them.
  static const double teachingAyahFontSize = 34;

  /// What steps back in explanatory text (a chain of narrators, where a
  /// hadith is found), as a share of the prose's size.
  static const double readingAsideScale = 0.85;

  /// Line height of explanatory Arabic prose (the prayer guide), so the marks
  /// above and below the letters do not touch the next line.
  static const double proseLineHeight = 1.7;

  /// Narrowest width, in logical pixels at the person's text size (the width
  /// divided by the text scale), at which the prayer guide's comparison is a
  /// table; narrower, each prayer gets a card of its own.
  static const double comparisonTableMinWidth = 340;

  /// Height of the floating glass app bar, excluding the status bar.
  static const double appBarHeight = 44;

  /// Space reserved below scrollable content for the floating glass bar.
  static const double barClearance = 96;

  /// Height of the floating tab bar on Android.
  static const double floatingBarHeight = 68;

  /// Height of a tab's chip in the bar, or in a rail with names beside the
  /// icons: the bar less its inner padding.
  static const double navChipHeight = floatingBarHeight - 2 * spaceSmall;

  /// Room at each side of a tab's content, and above and below a rail
  /// chip's.
  static const double navItemPadding = 14;

  /// How tall a rail tab is when its name goes under its icon.
  static const double navRailItemExtent = 64;

  /// Gap between an icon and the name under it.
  static const double labelGap = 2;

  /// Size of a standard icon.
  static const double iconMedium = 24;

  /// Largest text scale of the tab bar's and the rail's labels: they are
  /// measured for it, and a larger name would not fit them.
  static const double navMaxTextScale = 1.3;

  /// Space between the floating tab bar and the bottom of the screen.
  static const double floatingBarGap = 12;

  /// Height of the row of words above a Mushaf page (surah, hizb, juz) and
  /// of the one below it (page number): the words fit it at any text size
  /// they follow ([readerLabelMaxScale]), so the page keeps the rest of the
  /// screen (owner's request, 2026-12-03).
  static const double readerLabelBand = 24;

  /// Room between a row of words and the page, which with the type sets
  /// them apart: no rule.
  static const double readerLabelGap = spaceTiny;

  /// The largest text scale the words around a Mushaf page follow: at it,
  /// [readerTitleSize] in its line still fits [readerLabelBand].
  static const double readerLabelMaxScale = 1.2;

  /// Room above a Mushaf page for its header.
  static const double readerHeaderExtent = readerLabelBand + readerLabelGap;

  /// Room below a Mushaf page for its footer.
  static const double readerFooterExtent = readerLabelBand + readerLabelGap;

  /// Size of the words a Mushaf page carries around its text (the hizb, the
  /// juz), in the app's font, before the person's text size, which they
  /// follow up to 1.3 times.
  static const double readerLabelSize = 13;

  /// Size of the surah's name and the page number around a Mushaf page: a
  /// step above the hizb and the juz, so they are what the eye finds first.
  static const double readerTitleSize = 15;

  /// How strongly the hizb, the juz and the arrows around a Mushaf page are
  /// inked, against the surah's name and the page number in the accent.
  static const double readerSecondaryOpacity = 0.72;

  /// Line height of those words, with the leading shared evenly, so they
  /// sit in the middle of their row.
  static const double readerLabelLineHeight = 1.3;

  /// Size of the arrows beside a Mushaf page's number.
  static const double readerLabelIcon = 22;

  /// The least a single printed page a little taller than its room is made,
  /// as a share of its width, so it fits without scrolling. A page that
  /// would have to be made smaller than this scrolls instead. Standing the
  /// pages in the middle of a large window may cost them as much (D-152).
  static const double readerFitLeast = 0.9;

  /// From how much more than the other side an inset down one edge of a large
  /// window is a column the system keeps, not a notch or a cutout (D-231).
  static const double systemColumnMinWidth = 64;

  /// The narrowest margin beside a printed page in which the start of a
  /// quarter of a hizb is marked, beside its line.
  static const double readerMarginMarkLeast = 16;

  /// The largest that mark is drawn.
  static const double readerMarginMarkSize = 20;

  /// Gap between the reader's floating controls, or the bar of the ayahs
  /// being chosen, and what lies under them: the screen's edge or the tab
  /// bar.
  static const double readerControlsLift = 10;

  /// Widest the reader's place pill (the surah, under the page) grows.
  static const double readerPlacePillMaxWidth = 132;

  /// Side margin of the Mushaf text.
  static const double readerGutter = 12;

  /// Side margin of a printed Mushaf page. The artwork carries its own
  /// margin, so the page runs almost edge to edge, as a printed copy does.
  static const double readerGutterPrinted = 2;

  /// The most a printed page's lines are spread to fill a tall screen, as a
  /// multiple of the printed page's height. Past this the lines drift too
  /// far apart to read as a page.
  static const double readerMaxLineSpread = 1.4;

  /// Height of a surah-name frame drawn as a sample in its chooser.
  static const double frameSampleHeight = 30;

  /// Narrowest a frame sample in the chooser may be; as many fit in a row
  /// as the room allows, between two and four.
  static const double frameSampleMinWidth = 132;

  /// A drawing inside a line of small text.
  static const double iconTiny = 14;

  /// A small icon beside a label, and the gap between them.
  static const double iconSmall = 16;
  static const double spaceTiny = 4;

  /// Outline of a chosen option.
  static const double selectedOutline = 2;

  /// Room for a day's date beside its times in the prayer calendar, at text
  /// scale 1: where a row is wide enough for it and the six times, a day takes
  /// one line.
  static const double calendarDayWidth = 200;

  /// The inner star of a medallion, and its glyph, as shares of its side.
  static const double starInnerShare = 0.76;
  static const double starIconShare = 0.38;

  /// How strong the edge of a medallion's outer star is.
  static const double starEdgeOpacity = 0.45;

  /// A star marking a point in a dialog's list.
  static const double starBullet = 10;

  /// The accent wash at the top of a sheet or a dialog: its height and
  /// strength, and the size and strength of the faint star in the corner.
  static const double crownHeight = 112;
  static const double crownWash = 0.07;
  static const double crownStar = 168;
  static const double crownStarOpacity = 0.12;

  /// Widest a dialog grows: Material's, and the iOS glass panel.
  static const double dialogMaxWidth = 420;
  static const double dialogMaxWidthCupertino = 360;

  /// Room between a dialog and the screen's edges.
  static const double dialogInset = 24;

  /// The corner radius of the app's icon, as a share of its side.
  static const double appIconRounding = 0.22;

  /// Side of the app's icon where it heads a screen (a gate, the licences).
  static const double appIconHero = 72;

  /// The longest the native launch screen stays while the first screen
  /// loads.
  static const Duration launchMost = Duration(seconds: 4);
}
