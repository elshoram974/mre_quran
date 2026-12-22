package net.mrecode.mre_quran

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.res.Resources
import android.os.Build
import android.os.SystemClock
import android.util.TypedValue
import android.view.View
import android.widget.RemoteViews
import kotlin.math.roundToInt
import org.json.JSONObject

/** Draws the three prayer widgets from the data the app last sent. */
internal object PrayerWidgetRenderer {
    const val REFRESH_ACTION = "net.mrecode.mre_quran.PRAYER_WIDGET_REFRESH"

    private const val PREFERENCES = "prayer_widget"
    private const val PAYLOAD = "payload"
    private const val PRAYER_TIMES = "prayer:times"
    private const val REQUEST_CODE = 401
    private const val MINUTE = 60_000L

    /** The extra height, in dp, the timetable needs now that its rows and body have more room. */
    private const val EXTRA = 24

    /** The height, in dp, the coming prayer's countdown line takes. */
    private const val COUNTDOWN = 20

    /**
     * The height, in dp, the header's room takes beyond its two lines: the gap
     * between them, the hairline under them and its gap, and the body's extra
     * room above and below.
     */
    private const val HEADER = 18

    /** The height, in dp, of a row of the card's cells, as the layout has it. */
    private const val CARD_ROW = 34f

    /**
     * The share of a taller card's spare height its rows take; the rest stays
     * between the coming prayer and the day, where the star shows.
     */
    private const val CARD_ROW_SHARE = 0.9f

    /** Room, in dp, the card's top keeps before its rows take any. */
    private const val CARD_HEADROOM = 12f

    /**
     * The height, in dp, of the card above its rows at its base size: its
     * room above and below, the coming prayer, the day's line and the rule.
     * The compact card has no day's line.
     */
    private const val CARD_TOP = 92f
    private const val CARD_TOP_COMPACT = 78f

    /** The room, in dp, between a row's edge and its text. */
    private const val ROW_SIDE = 10

    private val rowIds = intArrayOf(
        R.id.schedule_row_0, R.id.schedule_row_1, R.id.schedule_row_2,
        R.id.schedule_row_3, R.id.schedule_row_4, R.id.schedule_row_5,
    )
    private val nameIds = intArrayOf(
        R.id.schedule_name_0, R.id.schedule_name_1, R.id.schedule_name_2,
        R.id.schedule_name_3, R.id.schedule_name_4, R.id.schedule_name_5,
    )
    private val timeIds = intArrayOf(
        R.id.schedule_time_0, R.id.schedule_time_1, R.id.schedule_time_2,
        R.id.schedule_time_3, R.id.schedule_time_4, R.id.schedule_time_5,
    )

    private val remainingIds = intArrayOf(
        R.id.schedule_remaining_0, R.id.schedule_remaining_1, R.id.schedule_remaining_2,
        R.id.schedule_remaining_3, R.id.schedule_remaining_4, R.id.schedule_remaining_5,
    )
    private val secondsIds = intArrayOf(
        R.id.schedule_seconds_0, R.id.schedule_seconds_1, R.id.schedule_seconds_2,
        R.id.schedule_seconds_3, R.id.schedule_seconds_4, R.id.schedule_seconds_5,
    )

    private val cellIds = intArrayOf(
        R.id.card_cell_0, R.id.card_cell_1, R.id.card_cell_2, R.id.card_cell_3, R.id.card_cell_4, R.id.card_cell_5,
    )
    private val cellNameIds = intArrayOf(
        R.id.card_cell_name_0, R.id.card_cell_name_1, R.id.card_cell_name_2,
        R.id.card_cell_name_3, R.id.card_cell_name_4, R.id.card_cell_name_5,
    )
    private val cellTimeIds = intArrayOf(
        R.id.card_cell_time_0, R.id.card_cell_time_1, R.id.card_cell_time_2,
        R.id.card_cell_time_3, R.id.card_cell_time_4, R.id.card_cell_time_5,
    )

    /** Keeps the app's data (or clears it when null) and redraws. */
    fun save(context: Context, values: Map<String, Any?>?) {
        val editor = context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE).edit()
        if (values == null) editor.clear() else editor.putString(PAYLOAD, JSONObject(values).toString())
        editor.apply()
        updateAll(context)
    }

    /** Redraws every widget and sets the next refresh ([scheduleRefresh]). */
    fun updateAll(context: Context) {
        val manager = AppWidgetManager.getInstance(context)
        val next = manager.getAppWidgetIds(ComponentName(context, PrayerWidgetProvider::class.java))
        val schedule = manager.getAppWidgetIds(ComponentName(context, PrayerScheduleWidgetProvider::class.java))
        val cards = manager.getAppWidgetIds(ComponentName(context, PrayerCardWidgetProvider::class.java))
        if (next.isEmpty() && schedule.isEmpty() && cards.isEmpty()) {
            cancelRefresh(context)
            return
        }
        val model = WidgetModel.parse(
            context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE).getString(PAYLOAD, null),
        )
        val now = System.currentTimeMillis()
        for (id in next) {
            val (width, height) = WidgetScale.size(context, manager, id)
            val views = nextPrayerViews(context, model, now)
            HomeWidgets.applyBackground(context, views, R.id.prayer_widget_root)
            // A single launcher row belongs to the prayer and countdown.
            if (height in 1..85) {
                views.setViewVisibility(R.id.prayer_widget_date, View.GONE)
            }
            if (model?.nextAfter(now) != null) {
                val roomForLabel = width >= 140 && (height <= 0 || height > 85)
                views.setViewVisibility(R.id.prayer_widget_label, if (roomForLabel) View.VISIBLE else View.GONE)
            }
            // Base: two cells by one.
            val scale = WidgetScale.of(width, height, 140f, 60f)
            WidgetScale.text(views, R.id.prayer_widget_label, 11f, scale)
            WidgetScale.text(views, R.id.prayer_widget_name, 17f, scale)
            WidgetScale.text(views, R.id.prayer_widget_date, 9f, scale)
            WidgetScale.text(views, R.id.prayer_widget_time, 16f, scale)
            WidgetScale.text(views, R.id.prayer_widget_remaining, 11f, scale)
            WidgetScale.text(views, R.id.prayer_widget_seconds, 11f, scale)
            // The room around the text grows with the widget, as the text does.
            WidgetScale.padding(context, views, R.id.prayer_widget_body, 16f, 6f, scale)
            manager.updateAppWidget(id, views)
        }
        val scheduleOptions = HomeWidgets.prayerScheduleOptions(context)
        for (id in schedule) {
            val (width, height) = WidgetScale.size(context, manager, id)
            val views = scheduleWidgetViews(context, model, now, width, height, scheduleOptions)
            manager.updateAppWidget(id, views)
        }
        for (id in cards) {
            val (width, height) = WidgetScale.size(context, manager, id)
            manager.updateAppWidget(id, cardWidgetViews(context, model, now, width, height))
        }
        scheduleRefresh(context, model, now)
    }

    /** Renders the prayer card for the space the launcher gives it. */
    internal fun cardWidgetViews(context: Context, model: WidgetModel?, now: Long, width: Int, height: Int): RemoteViews {
        // Two launcher rows: the coming prayer and the next three.
        val compact = height in 1..149
        val views = cardViews(context, model, now, compact)
        HomeWidgets.applyBackground(context, views, R.id.card_root)
        if (width in 1..199 && model?.nextAfter(now) != null) {
            views.setViewVisibility(R.id.card_label, View.GONE)
        }
        // Base: three cells by two (compact: 110dp tall; else 150dp).
        val base = if (compact) 110f else 150f
        val scale = WidgetScale.of(width, height, 210f, base)
        // The room around the content grows with the widget, as the text does.
        WidgetScale.padding(context, views, R.id.card_body, 14f, 8f, scale)
        WidgetScale.text(views, R.id.card_label, 11f, scale)
        WidgetScale.text(views, R.id.card_name, 26f, scale)
        WidgetScale.text(views, R.id.card_time, 16f, scale)
        WidgetScale.text(views, R.id.card_remaining, 11f, scale)
        WidgetScale.text(views, R.id.card_seconds, 11f, scale)
        WidgetScale.text(views, R.id.card_date, 9f, scale)
        WidgetScale.text(views, R.id.card_hijri, 9f, scale)
        for (index in cellIds.indices) {
            WidgetScale.text(views, cellNameIds[index], 10f, scale)
            WidgetScale.text(views, cellTimeIds[index], 10f, scale)
        }
        // With no prayer to show, the hint takes the card; its rows are empty.
        if (model?.nextAfter(now) != null && model.dayAt(now) != null) {
            cardRows(views, height, scale, compact)
        }
        return views
    }

    /**
     * A card taller than its content (a launcher's tall cells) gives most of
     * the room left to its rows of times, which grow and stay centred, so no
     * empty band opens under the coming prayer. Only Android 12 and later
     * let a widget's view change height.
     */
    private fun cardRows(views: RemoteViews, heightDp: Int, scale: Float, compact: Boolean) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S || heightDp <= 0) return
        val rows = if (compact) 1 else 2
        // The top (the coming prayer, the day and the rule, with the card's
        // own room) grows with the text; the rows are as the layout has them.
        val needed = (if (compact) CARD_TOP_COMPACT else CARD_TOP) * scale + rows * CARD_ROW
        // Only height beyond that, with room to breathe, goes to the rows: a
        // card near its base size keeps its rows as they were.
        val spare = (heightDp - needed - CARD_HEADROOM).coerceAtLeast(0f)
        val row = CARD_ROW + spare * CARD_ROW_SHARE / rows
        for (id in listOf(R.id.card_row_1, R.id.card_row_2)) {
            views.setViewLayoutHeight(id, row, TypedValue.COMPLEX_UNIT_DIP)
        }
    }

    /** Opens the app on its prayer times. */
    fun appIntent(context: Context): Intent = Intent(context, MainActivity::class.java).apply {
        flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        putExtra(AdhanService.EXTRA_PAYLOAD, PRAYER_TIMES)
    }

    private fun nextPrayerViews(context: Context, model: WidgetModel?, now: Long): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.prayer_widget)
        val next = model?.nextAfter(now)
        if (model == null || next == null) {
            views.setViewVisibility(R.id.prayer_widget_label, View.VISIBLE)
            views.setTextViewText(R.id.prayer_widget_label, model?.labels?.title ?: context.getString(R.string.prayer_widget_name))
            views.setTextViewText(R.id.prayer_widget_name, model?.labels?.empty ?: context.getString(R.string.prayer_widget_empty))
            views.setViewVisibility(R.id.prayer_widget_times, View.GONE)
            views.setViewVisibility(R.id.prayer_widget_time, View.GONE)
            views.setViewVisibility(R.id.prayer_widget_remaining, View.GONE)
            views.setViewVisibility(R.id.prayer_widget_seconds, View.GONE)
            views.setViewVisibility(R.id.prayer_widget_date, View.GONE)
        } else {
            views.setViewVisibility(R.id.prayer_widget_times, View.VISIBLE)
            views.setTextViewText(R.id.prayer_widget_label, model.labels.next)
            views.setTextViewText(R.id.prayer_widget_name, next.name)
            views.setTextViewText(R.id.prayer_widget_time, next.time)
            val day = model.dayAt(now)
            views.setViewVisibility(R.id.prayer_widget_date, if (day == null) View.GONE else View.VISIBLE)
            if (day != null) views.setTextViewText(R.id.prayer_widget_date, "${day.dateLabel} · ${day.hijriLabel}")
            views.setViewVisibility(R.id.prayer_widget_time, View.VISIBLE)
            countdown(views, R.id.prayer_widget_remaining, R.id.prayer_widget_seconds, model, next, now)
        }
        direction(views, R.id.prayer_widget_root, model)
        views.setOnClickPendingIntent(R.id.prayer_widget_root, tapIntent(context, model, now, R.id.prayer_widget_root, true))
        return views
    }

    private fun cardViews(context: Context, model: WidgetModel?, now: Long, compact: Boolean): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.prayer_card_widget)
        val next = model?.nextAfter(now)
        val day = model?.dayAt(now)
        if (model == null || next == null || day == null) {
            views.setTextViewText(R.id.card_label, model?.labels?.title ?: context.getString(R.string.prayer_widget_name))
            views.setTextViewText(R.id.card_name, model?.labels?.empty ?: context.getString(R.string.prayer_widget_empty))
            listOf(R.id.card_time, R.id.card_remaining, R.id.card_seconds, R.id.card_date, R.id.card_hijri)
                .forEach { views.setViewVisibility(it, View.GONE) }
            cellIds.forEach { views.setViewVisibility(it, View.GONE) }
        } else {
            views.setTextViewText(R.id.card_label, model.labels.next)
            views.setTextViewText(R.id.card_name, next.name)
            views.setTextViewText(R.id.card_time, next.time)
            views.setTextViewText(R.id.card_date, day.dateLabel)
            views.setTextViewText(R.id.card_hijri, day.hijriLabel)
            views.setViewVisibility(R.id.card_time, View.VISIBLE)
            views.setViewVisibility(R.id.card_date, View.VISIBLE)
            views.setViewVisibility(R.id.card_hijri, View.VISIBLE)
            countdown(views, R.id.card_remaining, R.id.card_seconds, model, next, now)
            // After the day's last prayer the coming one is tomorrow's Fajr,
            // shown in Fajr's place with tomorrow's time.
            val tomorrow = day.rows.none { it.isPrayer && it.at > now }
            // Compact: one row of cells, the coming prayer and the two after it
            // (round to tomorrow's), and no date lines. Otherwise the whole day.
            val first = if (tomorrow) 0 else day.rows.indexOfFirst { it.isPrayer && it.id == next.id }.coerceAtLeast(0)
            val shown = if (compact) List(3) { day.rows[(first + it) % day.rows.size] } else day.rows
            views.setViewVisibility(R.id.card_row_2, if (compact) View.GONE else View.VISIBLE)
            if (compact) {
                views.setViewVisibility(R.id.card_date, View.GONE)
                views.setViewVisibility(R.id.card_hijri, View.GONE)
            }
            cellIds.forEachIndexed { index, cellId ->
                val row = shown.getOrNull(index)
                views.setViewVisibility(cellId, if (row == null) View.GONE else View.VISIBLE)
                if (row == null) return@forEachIndexed
                val coming = if (compact) index == 0 else row.isPrayer && row.id == next.id && (tomorrow || row.at == next.at)
                views.setTextViewText(cellNameIds[index], row.name)
                views.setTextViewText(cellTimeIds[index], if (coming) next.time else row.time)
                views.setInt(cellId, "setBackgroundResource", if (coming) R.drawable.widget_card_cell_next else 0)
            }
        }
        direction(views, R.id.card_root, model)
        views.setOnClickPendingIntent(R.id.card_root, tapIntent(context, model, now, R.id.card_root, true))
        return views
    }

    /**
     * The time left until [next]: in hours and minutes, redrawn each minute;
     * or, when the person chose it, to the second by a chronometer that
     * counts down on its own while the widget is on screen, without waking
     * the app.
     */
    private fun countdown(
        views: RemoteViews,
        minutesId: Int,
        secondsId: Int,
        model: WidgetModel,
        next: WidgetRow,
        now: Long,
    ) {
        // The chronometer writes its digits in the launcher's own locale, so
        // it is used only when those match the app's choice; otherwise the
        // countdown is text the app writes, in minutes.
        val seconds = model.seconds && Build.VERSION.SDK_INT >= Build.VERSION_CODES.N &&
            systemWritesArabicDigits() == model.arabicDigits
        views.setViewVisibility(minutesId, if (seconds) View.GONE else View.VISIBLE)
        views.setViewVisibility(secondsId, if (seconds) View.VISIBLE else View.GONE)
        if (seconds) {
            views.setChronometer(
                secondsId,
                SystemClock.elapsedRealtime() + (next.at - now),
                model.labels.remaining,
                true,
            )
            views.setChronometerCountDown(secondsId, true)
        } else {
            views.setTextViewText(minutesId, remaining(model, next.at - now))
        }
    }

    /** Renders a schedule for the actual space and shared display preferences. */
    internal fun scheduleWidgetViews(
        context: Context,
        model: WidgetModel?,
        now: Long,
        width: Int,
        height: Int,
        options: Map<String, Boolean>,
    ): RemoteViews {
        val largerText = options["largeText"] == true
        val showCountdown = options["showCountdown"] != false
        val fontScale = context.resources.configuration.fontScale.coerceAtLeast(1f)
        val availableHeight = height / fontScale
        // The countdown's line, with its font's padding and the gap under it.
        val minimumDayHeight = (if (largerText) 120 else 96) + (if (showCountdown) COUNTDOWN else 0) + EXTRA
        val upcoming = options["upcomingOnly"] == true || (height > 0 && availableHeight < minimumDayHeight)
        // The rows and the body have more room around them than they had; the
        // timetable needs EXTRA dp more height at every step.
        val showDate = options["showDate"] != false &&
            availableHeight >= maxOf(150 + EXTRA + HEADER, minimumDayHeight + 38 + HEADER)
        val upcomingCount = if (availableHeight in 1f..69f && (showCountdown || largerText)) 2 else 3
        // Leave room for both calendar lines and the next prayer's extra line
        // before enlarging the whole timetable on a wide launcher grid.
        val baseHeight = when {
            largerText && showDate -> 185f + EXTRA + HEADER
            showDate -> 165f + EXTRA + HEADER
            else -> 150f + EXTRA
        } + if (showCountdown) COUNTDOWN - 14 else 0
        val scale = WidgetScale.of(width, height, 140f, baseHeight)
        val views = scheduleViews(context, model, now, upcoming, upcomingCount, showDate, options, scale)
        HomeWidgets.applyBackground(context, views, R.id.schedule_root)
        // The room around the rows grows with the widget, as the text does.
        WidgetScale.padding(context, views, R.id.schedule_body, 12f, if (showDate) 12f else 4f, scale)
        WidgetScale.text(views, R.id.schedule_date, 11f, scale)
        WidgetScale.text(views, R.id.schedule_hijri, 10f, scale)
        val rowSize = when {
            largerText -> 14f
            !upcoming && (availableHeight <= 120 + EXTRA || (showDate && availableHeight <= 160 + EXTRA)) -> 11f
            else -> 12f
        }
        for (index in rowIds.indices) {
            WidgetScale.text(views, nameIds[index], rowSize, scale)
            WidgetScale.text(views, timeIds[index], rowSize, scale)
            WidgetScale.text(views, remainingIds[index], if (largerText) 13f else 11f, scale)
            WidgetScale.text(views, secondsIds[index], if (largerText) 13f else 11f, scale)
        }
        return views
    }

    private fun scheduleViews(
        context: Context,
        model: WidgetModel?,
        now: Long,
        upcoming: Boolean,
        upcomingCount: Int,
        showDate: Boolean,
        options: Map<String, Boolean>,
        scale: Float,
    ): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.prayer_schedule_widget)
        val day = model?.dayAt(now)
        if (model == null || day == null) {
            views.setTextViewText(R.id.schedule_date, model?.labels?.title ?: context.getString(R.string.prayer_widget_name))
            views.setTextViewText(R.id.schedule_hijri, model?.labels?.empty ?: context.getString(R.string.prayer_widget_empty))
            views.setViewVisibility(R.id.schedule_header, View.VISIBLE)
            // Nothing under the message to set it apart from.
            views.setViewVisibility(R.id.schedule_divider, View.GONE)
            rowIds.forEach { views.setViewVisibility(it, View.GONE) }
        } else {
            val next = model.nextAfter(now)
            views.setViewVisibility(R.id.schedule_header, if (showDate) View.VISIBLE else View.GONE)
            views.setViewVisibility(R.id.schedule_divider, View.VISIBLE)
            if (showDate) {
                views.setTextViewText(R.id.schedule_date, day.dateLabel)
                views.setTextViewText(R.id.schedule_hijri, day.hijriLabel)
            }
            val tomorrow = next != null && day.rows.none { it.isPrayer && it.at > now }
            val rows = if (upcoming) {
                model.days.flatMap { it.rows }.filter { it.isPrayer && it.at > now }.sortedBy { it.at }.take(upcomingCount)
            } else {
                day.rows.filter { it.isPrayer || options["showSunrise"] != false }
            }
            rowIds.forEachIndexed { index, rowId ->
                val row = rows.getOrNull(index)
                views.setViewVisibility(rowId, if (row == null) View.GONE else View.VISIBLE)
                if (row == null) return@forEachIndexed
                val coming = next != null && row.isPrayer && row.id == next.id &&
                    (row.at == next.at || (!upcoming && tomorrow))
                views.setTextViewText(nameIds[index], row.name)
                views.setTextViewText(timeIds[index], if (coming) next!!.time else row.time)
                val textColor = context.getColor(if (row.isPrayer) R.color.widget_text else R.color.widget_text_muted)
                views.setTextColor(nameIds[index], textColor)
                views.setTextColor(timeIds[index], textColor)
                if (coming && options["showCountdown"] != false) {
                    countdown(views, remainingIds[index], secondsIds[index], model, next!!, now)
                } else {
                    views.setViewVisibility(remainingIds[index], View.GONE)
                    views.setViewVisibility(secondsIds[index], View.GONE)
                }
                views.setInt(rowId, "setBackgroundResource", if (coming) R.drawable.widget_row_next else 0)
                // Every row keeps its text off its edges, and the highlight, which
                // draws a band, a little more: all of it grows with the widget, as
                // the text does.
                val density = context.resources.displayMetrics.density
                val side = (ROW_SIDE * scale * density).roundToInt()
                val vertical = ((if (coming) 3 else 1) * scale * density).roundToInt()
                views.setViewPadding(rowId, side, vertical, side, vertical)
            }
        }
        direction(views, R.id.schedule_root, model)
        views.setOnClickPendingIntent(R.id.schedule_root, tapIntent(context, model, now, R.id.schedule_root, options["showCountdown"] != false))
        return views
    }

    /** The widget follows the app's language, not the phone's. */
    private fun direction(views: RemoteViews, rootId: Int, model: WidgetModel?) {
        if (model == null) return
        views.setInt(rootId, "setLayoutDirection", if (model.rtl) View.LAYOUT_DIRECTION_RTL else View.LAYOUT_DIRECTION_LTR)
    }

    private fun remaining(model: WidgetModel, millis: Long): String =
        String.format(model.labels.remaining, span(model, millis))

    /** A length of time in hours and minutes, in the app's words and digits. */
    private fun span(model: WidgetModel, millis: Long): String {
        val minutes = (millis / MINUTE).coerceAtLeast(1)
        val hours = minutes / 60
        val digits = { value: Long -> digits(value.toString(), model.arabicDigits) }
        return if (hours > 0) {
            String.format(model.labels.hours, digits(hours), digits(minutes % 60))
        } else {
            String.format(model.labels.minutes, digits(minutes))
        }
    }

    /** Whether the phone's own language writes numbers with Arabic-Indic digits. */
    private fun systemWritesArabicDigits(): Boolean =
        String.format(Resources.getSystem().configuration.locales[0], "%d", 1) == "١"

    private fun digits(value: String, arabic: Boolean): String =
        if (!arabic) value else value.map { if (it in '0'..'9') '٠' + (it - '0') else it }.joinToString("")

    /**
     * Sets when the widgets are drawn next. A countdown in minutes is text
     * the app writes, so it is drawn again at the next minute. One in seconds
     * is a chronometer the launcher counts by itself: the widgets then change
     * only when the next prayer comes or the day turns, and the process is
     * not woken every minute for nothing. The alarm does not wake a sleeping
     * phone; one that came while the screen was off comes when it is on.
     */
    private fun scheduleRefresh(context: Context, model: WidgetModel?, now: Long) {
        val minute = now - now % MINUTE + MINUTE
        val at = when {
            // Nothing to count down: the app's next data redraws them.
            model == null || model.days.isEmpty() -> null
            !model.seconds || Build.VERSION.SDK_INT < Build.VERSION_CODES.N -> minute
            else -> listOfNotNull(model.nextAfter(now)?.at, model.dayAt(now)?.end).minOrNull()
        }
        if (at == null) {
            cancelRefresh(context)
            return
        }
        val alarm = context.getSystemService(AlarmManager::class.java)
        // Not exact: a few seconds late is fine for a countdown in minutes.
        alarm.setAndAllowWhileIdle(AlarmManager.RTC, at, refreshIntent(context))
    }

    fun cancelRefresh(context: Context) {
        context.getSystemService(AlarmManager::class.java).cancel(refreshIntent(context))
    }

    /** Associate the tap with the snapshot the launcher actually received. */
    private fun tapIntent(context: Context, model: WidgetModel?, now: Long, root: Int, countdown: Boolean): PendingIntent {
        val next = model?.nextAfter(now)
        val day = model?.dayAt(now)
        if (day == null || next == null) {
            return PendingIntent.getActivity(context, root, appIntent(context),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE, launchWithEmblem())
        }
        val minuteEnd = if (countdown && !model.seconds) now - now % MINUTE + MINUTE else Long.MAX_VALUE
        val intent = Intent(context, WidgetTapActivity::class.java)
            .putExtra(WidgetTapActivity.DRAWN_AT, now)
            .putExtra(WidgetTapActivity.EXPIRES_AT, minOf(next.at, day.end, minuteEnd))
        return PendingIntent.getActivity(context, root, intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
    }

    private fun refreshIntent(context: Context): PendingIntent = PendingIntent.getBroadcast(
        context,
        REQUEST_CODE,
        Intent(context, PrayerWidgetProvider::class.java).setAction(REFRESH_ACTION),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )
}
