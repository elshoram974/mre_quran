package net.mrecode.mre_quran

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.text.format.DateFormat
import android.util.TypedValue
import android.view.Gravity
import android.view.KeyEvent
import android.view.View
import android.view.WindowManager
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView
import org.json.JSONObject
import java.lang.ref.WeakReference
import java.util.Date

/**
 * The screen a ringing prayer alarm fills, over the lock screen and with the
 * screen turned on: the time now, what the alarm is for, and Stop and
 * Snooze. It goes when the alarm stops, however it stops.
 */
class PrayerAlarmActivity : Activity() {
    /** What the volume buttons do here: "snooze", "stop" or "none". */
    private var volumeKeys = "snooze"
    private var alarm = JSONObject()
    private var config = JSONObject()
    private val main = Handler(Looper.getMainLooper())

    /** A screen left unanswered goes with its ring; the alarm comes back by itself. */
    private val ringOut = Runnable { finish() }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        shown = WeakReference(this)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        } else {
            @Suppress("DEPRECATION")
            window.addFlags(
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON,
            )
        }
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        show(intent)
    }

    /** Another alarm took over while this screen was up: it says that one. */
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        show(intent)
    }

    private fun show(intent: Intent) {
        alarm = JSONObject(intent.getStringExtra(PrayerAlarmService.EXTRA_ALARM) ?: "{}")
        config = JSONObject(intent.getStringExtra(PrayerAlarmService.EXTRA_CONFIG) ?: "{}")
        volumeKeys = config.optString("volumeKeys", "snooze")
        setContentView(layout(alarm, config))
        main.removeCallbacks(ringOut)
        main.postDelayed(ringOut, PrayerAlarmService.ringMillis(config))
    }

    /**
     * With this screen in front the volume buttons come here, not to the
     * ringing service: they snooze or stop the alarm as the person chose.
     */
    override fun onKeyDown(keyCode: Int, event: KeyEvent?): Boolean {
        val volume = keyCode == KeyEvent.KEYCODE_VOLUME_UP || keyCode == KeyEvent.KEYCODE_VOLUME_DOWN ||
            keyCode == KeyEvent.KEYCODE_VOLUME_MUTE
        if (!volume) return super.onKeyDown(keyCode, event)
        when (volumeKeys) {
            "snooze" -> command(PrayerAlarmService.ACTION_SNOOZE)
            "stop" -> command(PrayerAlarmService.ACTION_STOP)
            else -> return super.onKeyDown(keyCode, event)
        }
        return true
    }

    override fun onDestroy() {
        main.removeCallbacks(ringOut)
        if (shown?.get() === this) shown = null
        super.onDestroy()
    }

    private fun layout(alarm: JSONObject, config: JSONObject): View {
        val padding = dp(32)
        return LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setPadding(padding, padding, padding, padding)
            setBackgroundColor(BACKGROUND)
            layoutDirection = if (config.optBoolean("rtl", true)) View.LAYOUT_DIRECTION_RTL else View.LAYOUT_DIRECTION_LTR
            addView(text(DateFormat.getTimeFormat(this@PrayerAlarmActivity).format(Date()), 56f))
            addView(text(alarm.optString("title"), 26f))
            addView(text(alarm.optString("body"), 18f, alpha = 0.8f))
            addView(button(config.optString("stopLabel", "Stop"), primary = true) { command(PrayerAlarmService.ACTION_STOP) })
            addView(button(config.optString("snoozeLabel", "Snooze"), primary = false) { command(PrayerAlarmService.ACTION_SNOOZE) })
        }
    }

    private fun text(value: String, size: Float, alpha: Float = 1f) = TextView(this).apply {
        text = value
        setTextColor(Color.WHITE)
        this.alpha = alpha
        setTextSize(TypedValue.COMPLEX_UNIT_SP, size)
        gravity = Gravity.CENTER
        setPadding(0, dp(8), 0, dp(8))
    }

    private fun button(label: String, primary: Boolean, onClick: () -> Unit) = Button(this).apply {
        text = label
        setTextSize(TypedValue.COMPLEX_UNIT_SP, 20f)
        minHeight = dp(64)
        setTextColor(if (primary) BACKGROUND else Color.WHITE)
        setBackgroundColor(if (primary) Color.WHITE else ACCENT)
        layoutParams = LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT).apply {
            topMargin = dp(16)
        }
        setOnClickListener { onClick() }
    }

    private fun command(action: String) {
        startService(PrayerAlarmService.command(this, action, alarm, config))
        finish()
    }

    private fun dp(value: Int) = (value * resources.displayMetrics.density).toInt()

    companion object {
        /** The app's deep green, behind the alarm's screen. */
        private val BACKGROUND = Color.rgb(0x0E, 0x3B, 0x2E)
        private val ACCENT = Color.rgb(0x1F, 0x5E, 0x4B)

        @Volatile
        private var shown: WeakReference<PrayerAlarmActivity>? = null

        /** The intent that shows [alarm]'s screen. */
        fun intent(context: Context, alarm: JSONObject, config: JSONObject): Intent =
            Intent(context, PrayerAlarmActivity::class.java)
                .setData(Uri.parse("prayeralarm://screen/${Uri.encode(AlarmChain.keyOf(alarm))}"))
                .putExtra(PrayerAlarmService.EXTRA_ALARM, alarm.toString())
                .putExtra(PrayerAlarmService.EXTRA_CONFIG, config.toString())
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_NO_USER_ACTION)

        /**
         * Takes the screen away: the alarm has stopped. With [key], only when
         * it is that alarm's screen.
         */
        fun close(key: String? = null) {
            shown?.get()?.let { activity ->
                activity.runOnUiThread {
                    if (key == null || AlarmChain.keyOf(activity.alarm) == key) activity.finish()
                }
            }
        }

        /** Has a screen already up say [alarm], which took over from the one it named. */
        fun takeOver(alarm: JSONObject, config: JSONObject) {
            shown?.get()?.let { activity ->
                activity.runOnUiThread { activity.onNewIntent(intent(activity, alarm, config)) }
            }
        }
    }
}
