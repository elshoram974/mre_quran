package net.mrecode.mre_quran

import android.content.Context
import android.content.pm.PackageManager
import android.os.Handler
import android.os.Looper
import android.util.Log
import com.huawei.hmf.tasks.Task
import com.huawei.hms.aaid.HmsInstanceId
import com.huawei.hms.api.ConnectionResult
import com.huawei.hms.api.HuaweiApiAvailability
import com.huawei.hms.common.ApiException
import com.huawei.hms.push.HmsMessaging
import kotlin.concurrent.thread

/**
 * Huawei Push Kit. It works where HMS Core is installed and usable and the
 * build names the app's AppGallery Connect id (`huaweiAppId` in
 * gradle.properties); without the id no Huawei API is called (D-222).
 */
internal object HmsPushTransport : PushTransport {
    private const val APP_ID = "com.huawei.hms.client.appid"
    private const val TOKEN_SCOPE = "HCM"
    private const val TAG = "HmsPush"
    private const val TOKEN_WAIT_MILLIS = 15_000L

    private val main = Handler(Looper.getMainLooper())

    /** Callers whose token comes later, through [tokenArrived]; main thread. */
    private val waiting = mutableListOf<(String?) -> Unit>()

    override fun isAvailable(context: Context): Boolean =
        appId(context) != null &&
            HuaweiApiAvailability.getInstance().isHuaweiMobileServicesAvailable(context) ==
            ConnectionResult.SUCCESS

    /** Registers with Push Kit first: a topic is joined by a token. */
    override fun subscribe(context: Context, topic: String, done: (Boolean) -> Unit) =
        token(context) { token ->
            if (token == null) {
                done(false)
            } else {
                change(done) { HmsMessaging.getInstance(context).subscribe(topic) }
            }
        }

    override fun unsubscribe(context: Context, topic: String, done: (Boolean) -> Unit) {
        if (appId(context) == null) return done(false)
        change(done) { HmsMessaging.getInstance(context).unsubscribe(topic) }
    }

    /** Asked off the main thread, as Push Kit requires; answered on it. */
    override fun token(context: Context, done: (String?) -> Unit) {
        val appId = appId(context) ?: return done(null)
        val application = context.applicationContext
        thread {
            // Anything thrown here would end the app: there is no caller.
            val token = runCatching {
                HmsInstanceId.getInstance(application).getToken(appId, TOKEN_SCOPE).orEmpty()
            }.onFailure(::report).getOrNull()
            main.post {
                when {
                    token == null -> done(null)
                    token.isEmpty() -> await(done)
                    else -> done(token)
                }
            }
        }
    }

    /**
     * Gives the token up, off the main thread; no message can reach a deleted
     * one, so a topic still held by it is as good as left.
     */
    override fun stop(context: Context, done: (Boolean) -> Unit) {
        val appId = appId(context) ?: return done(false)
        val application = context.applicationContext
        thread {
            val deleted = runCatching {
                HmsInstanceId.getInstance(application).deleteToken(appId, TOKEN_SCOPE)
            }.onFailure(::report).isSuccess
            main.post { done(deleted) }
        }
    }

    /** A token Push Kit handed to [HmsMessageService]. */
    fun tokenArrived(token: String) {
        main.post {
            val callers = waiting.toList()
            waiting.clear()
            callers.forEach { it(token) }
        }
    }

    /** EMUI before 10 answers empty and sends the token afterwards. */
    private fun await(done: (String?) -> Unit) {
        waiting.add(done)
        main.postDelayed({ if (waiting.remove(done)) done(null) }, TOKEN_WAIT_MILLIS)
    }

    private fun change(done: (Boolean) -> Unit, request: () -> Task<Void>) {
        // A refused topic name or a missing service is thrown, not returned.
        runCatching {
            request().addOnCompleteListener {
                if (!it.isSuccessful) report(it.exception)
                done(it.isSuccessful)
            }
        }.onFailure {
            report(it)
            done(false)
        }
    }

    /** Huawei's status code tells a wrong certificate from no network; no token. */
    private fun report(error: Throwable?) {
        val code = (error as? ApiException)?.statusCode
        Log.w(TAG, "Push Kit refused: ${code ?: error?.javaClass?.simpleName}")
    }

    /** The id the manifest hands the SDK; null when the build was given none. */
    private fun appId(context: Context): String? = context.packageManager
        .getApplicationInfo(context.packageName, PackageManager.GET_META_DATA)
        .metaData
        ?.getString(APP_ID)
        ?.removePrefix("appid=")
        ?.ifEmpty { null }
}
