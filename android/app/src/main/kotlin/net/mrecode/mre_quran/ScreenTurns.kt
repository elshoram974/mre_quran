package net.mrecode.mre_quran

import android.app.Activity
import android.hardware.display.DisplayManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.view.Display
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel

/**
 * How the app's screen is turned on the device, for the Qibla compass
 * (lib/features/prayer/data/compass_platform.dart): quarter turns clockwise
 * from the device's top edge to the top of the screen as drawn, 0 to 3. The
 * current turn is sent when Dart listens, then each change, a half turn too
 * (which leaves the size as it was, so Flutter says nothing of it).
 *
 * The compass counts from the device's top edge, as the sensors' axes do (x
 * to the right edge, y to the top edge of the device held the way it is made
 * to be held), and the dial is drawn up the screen. On a tablet or an
 * unfolded phone the screen turns with the device whatever the app asks.
 *
 * Why the turn is `Display.getRotation()` itself: the documentation says the
 * value is "the rotation of the drawn graphics on the screen, which is the
 * opposite direction of the physical rotation of the device. For example, if
 * the device is rotated 90 degrees counter-clockwise, to compensate rendering
 * will be rotated by 90 degrees clockwise and thus the returned value here
 * will be Surface.ROTATION_90." Turned a quarter counter-clockwise, the
 * device's top edge is on the left as it is looked at and its right edge
 * (the sensors' +x) is at the top of the screen, a quarter turn clockwise of
 * the top edge: one quarter turn. The usual arguments of
 * `SensorManager.remapCoordinateSystem` for ROTATION_90, (AXIS_Y,
 * AXIS_MINUS_X), say the same: the device's x axis lies along the screen's
 * y (up), and its y axis along the screen's -x (left). ROTATION_180 is two
 * quarter turns and ROTATION_270 three; the constants are 0 to 3 in that
 * order. iOS counts the same turns the same way (landscape right, the
 * device's top on the left, is one).
 */
internal class ScreenTurns(
    private val activity: Activity,
    messenger: BinaryMessenger,
) : EventChannel.StreamHandler, DisplayManager.DisplayListener {
    private val displays = activity.getSystemService(DisplayManager::class.java)
    private var sink: EventChannel.EventSink? = null
    private var sent = -1

    init {
        EventChannel(messenger, NAME).setStreamHandler(this)
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        sink = events
        sent = -1
        displays.registerDisplayListener(this, Handler(Looper.getMainLooper()))
        send()
    }

    override fun onCancel(arguments: Any?) {
        displays.unregisterDisplayListener(this)
        sink = null
    }

    override fun onDisplayAdded(displayId: Int) = Unit

    override fun onDisplayRemoved(displayId: Int) = Unit

    override fun onDisplayChanged(displayId: Int) {
        // An activity gone while Dart still listened lets go of the display.
        if (activity.isDestroyed) onCancel(null) else send()
    }

    private fun send() {
        val turns = display()?.rotation ?: return
        if (turns == sent) return
        sent = turns
        sink?.success(turns)
    }

    /** The display the activity is on. */
    private fun display(): Display? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            activity.display
        } else {
            @Suppress("DEPRECATION")
            activity.windowManager.defaultDisplay
        }

    private companion object {
        const val NAME = "net.mrecode.mre_quran/screen_turns"
    }
}
