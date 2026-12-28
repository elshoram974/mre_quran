package net.mrecode.mre_quran

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.PorterDuff
import android.graphics.Rect
import android.graphics.RectF
import android.media.MediaExtractor
import android.media.MediaFormat
import android.media.MediaMetadataRetriever
import android.net.Uri
import android.os.Handler
import android.os.Looper
import androidx.annotation.OptIn
import androidx.media3.common.C
import androidx.media3.common.Effect
import androidx.media3.common.MediaItem
import androidx.media3.common.audio.SonicAudioProcessor
import androidx.media3.common.MimeTypes
import androidx.media3.common.audio.AudioProcessor
import androidx.media3.common.audio.BaseAudioProcessor
import androidx.media3.common.util.UnstableApi
import androidx.media3.effect.BitmapOverlay
import androidx.media3.effect.OverlayEffect
import androidx.media3.effect.SpeedChangeEffect
import androidx.media3.effect.Presentation
import androidx.media3.transformer.Composition
import androidx.media3.transformer.EditedMediaItem
import androidx.media3.transformer.EditedMediaItemSequence
import androidx.media3.transformer.Effects
import androidx.media3.transformer.ExportException
import androidx.media3.transformer.ExportResult
import androidx.media3.transformer.ProgressHolder
import androidx.media3.transformer.Transformer
import com.google.common.collect.ImmutableList
import java.io.File
import java.io.IOException
import java.nio.ByteBuffer
import java.nio.ByteOrder

/** One letter of a line: its place in the line's picture, and when it starts to come down. */
class VideoCell(val rect: Rect, val atMs: Double)

/** One line of the ayah as Flutter drew it, shown until [endMs]. */
class VideoLine(val picture: String, val left: Float, val top: Float, val endMs: Double, val cells: List<VideoCell>) {
    /** When the last letter starts to come down. */
    val lastMs = cells.maxOf { it.atMs }
}

/**
 * A picture or a [colour] laid over the video for a while: under the words, or [above] them. It comes and goes by the
 * same numbers as Dart's `LayerTime.lookAt`.
 */
class VideoLayer(
    val picture: String?, val colour: Int?, val startMs: Double, val endMs: Double, val inMs: Double, val outMs: Double,
    val move: String, val above: Boolean,
)

/** A stretch of a recording. */
class VideoVoicePart(val path: String, val startMs: Long, val endMs: Long)

/** What is behind for a while: a picture, or a film from [startMs] to [endMs], where 0 is its end. */
class VideoScene(
    val path: String, val isImage: Boolean, val startMs: Long, val endMs: Long, val view: VideoView,
    val speed: Float = 1f,
) {
    /** The same scene with [view] of it seen. */
    fun seen(view: VideoView) = VideoScene(path, isImage, startMs, endMs, view, speed)
}

/** The sound of nature under the voices: what it is multiplied by, and how long it takes to come in and to go. */
class VideoSound(val path: String, val gain: Double, val fadeMs: Double)

/** How the letters move. Dart sends it, so its preview and the video cannot differ. */
class VideoMotion(val settleMs: Double, val outMs: Double, val drop: Float, val fadeMs: Double)

/** All an ayah video is made of. [still] is drawn over the background for the whole video: the shade and the names. */
class AyahVideo(
    val width: Int, val height: Int, val totalMs: Long, val scenes: List<VideoScene>,
    val still: String, val lines: List<VideoLine>, val voices: List<VideoVoicePart>, val sounds: List<VideoSound>,
    val motion: VideoMotion, val border: VideoBorder?, val filter: DoubleArray?, val filmSound: VideoSound?, val output: String,
    val layers: List<VideoLayer>,
) {
    /** The same video over [scenes]. */
    fun of(scenes: List<VideoScene>) = AyahVideo(
        width, height, totalMs, scenes, still, lines, voices, sounds, motion, border, filter, filmSound, output, layers,
    )

    companion object {
        /** Reads what Dart sends (`VideoExporter.export`). */
        fun from(map: Map<*, *>): AyahVideo {
            fun number(from: Map<*, *>, key: String) = from[key] as Number
            fun list(from: Map<*, *>, key: String) = (from[key] as List<*>).map { it as Map<*, *> }
            return AyahVideo(
                width = number(map, "width").toInt(),
                height = number(map, "height").toInt(),
                totalMs = number(map, "totalMs").toLong(),
                scenes = list(map, "scenes").map {
                    VideoScene(
                        it["path"] as String, it["isImage"] as Boolean, number(it, "startMs").toLong(),
                        number(it, "endMs").toLong(),
                        VideoView(number(it, "zoom").toFloat(), number(it, "x").toFloat(), number(it, "y").toFloat()),
                        number(it, "speed").toFloat(),
                    )
                },
                still = map["still"] as String,
                lines = list(map, "lines").map { line ->
                    // Five numbers a letter: its left, top, right and bottom in the picture, and its time.
                    val cells = line["cells"] as DoubleArray
                    VideoLine(
                        picture = line["picture"] as String,
                        left = number(line, "left").toFloat(),
                        top = number(line, "top").toFloat(),
                        endMs = number(line, "endMs").toDouble(),
                        cells = List(cells.size / 5) {
                            val at = it * 5
                            VideoCell(
                                Rect(cells[at].toInt(), cells[at + 1].toInt(), cells[at + 2].toInt(), cells[at + 3].toInt()),
                                cells[at + 4],
                            )
                        },
                    )
                },
                voices = list(map, "voices").map {
                    VideoVoicePart(it["path"] as String, number(it, "startMs").toLong(), number(it, "endMs").toLong())
                },
                sounds = list(map, "sounds").map {
                    VideoSound(it["path"] as String, number(it, "gain").toDouble(), number(map, "soundFadeMs").toDouble())
                },
                motion = VideoMotion(
                    settleMs = number(map, "settleMs").toDouble(),
                    outMs = number(map, "outMs").toDouble(),
                    drop = number(map, "drop").toFloat(),
                    fadeMs = number(map, "fadeMs").toDouble(),
                ),
                border = (map["border"] as String).takeIf { it != "none" }?.let {
                    VideoBorder(
                        whole = it == "whole",
                        colour = (map["borderColour"] as Number?)?.toInt(),
                        inner = number(map, "inner").toFloat(),
                        corner = number(map, "corner").toFloat(),
                        blur = number(map, "blur").toFloat(),
                        dim = number(map, "dim").toFloat(),
                    )
                },
                filter = map["filter"] as DoubleArray?,
                filmSound = number(map, "filmGain").toDouble().takeIf { it > 0 }
                    ?.let { VideoSound("", it, number(map, "soundFadeMs").toDouble()) },
                output = map["output"] as String,
                layers = list(map, "layers").map {
                    VideoLayer(
                        it["picture"] as String?, (it["colour"] as Number?)?.toInt(), number(it, "startMs").toDouble(),
                        number(it, "endMs").toDouble(), number(it, "inMs").toDouble(), number(it, "outMs").toDouble(),
                        it["move"] as String, it["above"] as Boolean,
                    )
                },
            )
        }
    }
}

/** Draws what lies over the background at each frame. */
@OptIn(UnstableApi::class)
private class AyahOverlay(private val video: AyahVideo) : BitmapOverlay() {
    // The effect uploads a picture only when it is another object than the last.
    private val frames = Array(2) { Bitmap.createBitmap(video.width, video.height, Bitmap.Config.ARGB_8888) }
    private val still = BitmapFactory.decodeFile(video.still)
    private val pictures = HashMap<VideoLine, Bitmap>()
    private val paint = Paint(Paint.FILTER_BITMAP_FLAG)
    private val to = RectF()
    private var turn = 0
    private var drawn: String? = null
    private val laid = HashMap<String, Bitmap>()

    override fun getBitmap(presentationTimeUs: Long): Bitmap {
        val now = presentationTimeUs / 1000.0
        val motion = video.motion
        // Nothing moved since the last frame: the same one again, neither drawn nor uploaded.
        val resting = resting(now)
        if (resting != null && resting == drawn) return frames[turn]
        drawn = resting
        turn = 1 - turn
        val frame = frames[turn]
        val canvas = Canvas(frame)
        canvas.drawColor(0, PorterDuff.Mode.CLEAR)
        val used = HashSet<String>()
        lay(canvas, now, above = false, used)
        paint.alpha = 255
        canvas.drawBitmap(still, 0f, 0f, paint)
        for (line in video.lines) {
            if (now >= line.endMs) {
                pictures.remove(line)?.recycle()
                continue
            }
            if (now < line.cells.first().atMs) continue
            val picture = pictures.getOrPut(line) { BitmapFactory.decodeFile(line.picture) }
            val fade = ((line.endMs - now) / motion.outMs).coerceAtMost(1.0)
            // All in place: drawn as one, with what reaches past the letters.
            if (now >= line.lastMs + motion.settleMs) {
                paint.alpha = (255 * fade).toInt()
                canvas.drawBitmap(picture, line.left, line.top, paint)
                continue
            }
            for (cell in line.cells) {
                val k = ((now - cell.atMs) / motion.settleMs).coerceIn(0.0, 1.0)
                if (k <= 0) continue
                val eased = 1 - (1 - k) * (1 - k) * (1 - k)
                paint.alpha = (255 * eased * fade).toInt()
                to.set(cell.rect)
                to.offset(line.left, line.top - motion.drop * (1 - eased).toFloat())
                canvas.drawBitmap(picture, cell.rect, to, paint)
            }
        }
        lay(canvas, now, above = true, used)
        // Only what is on the screen is held in memory.
        laid.keys.filter { it !in used }.forEach { laid.remove(it)?.recycle() }
        val edge = minOf(now, video.totalMs - now).coerceAtLeast(0.0)
        if (edge < motion.fadeMs) canvas.drawColor(((255 * (1 - edge / motion.fadeMs)).toInt()) shl 24)
        return frame
    }

    /** What the frame at [now] holds when nothing in it is moving; null while something is. */
    private fun resting(now: Double): String? {
        val motion = video.motion
        if (minOf(now, video.totalMs - now) < motion.fadeMs) return null
        val held = StringBuilder()
        for ((i, line) in video.lines.withIndex()) {
            if (now >= line.endMs || now < line.cells.first().atMs) continue
            if (now < line.lastMs + motion.settleMs || line.endMs - now < motion.outMs) return null
            held.append(i).append(' ')
        }
        for ((i, layer) in video.layers.withIndex()) {
            if (now < layer.startMs || now >= layer.endMs) continue
            if (now - layer.startMs < layer.inMs || layer.endMs - now < layer.outMs) return null
            held.append('l').append(i).append(' ')
        }
        return held.toString()
    }

    private fun lay(canvas: Canvas, now: Double, above: Boolean, used: MutableSet<String>) {
        for (layer in video.layers) {
            if (layer.above != above || now < layer.startMs || now >= layer.endMs) continue
            val came = if (layer.inMs <= 0) 1.0 else minOf(1.0, (now - layer.startMs) / layer.inMs)
            val left = if (layer.outMs <= 0) 0.0 else maxOf(0.0, 1 - (layer.endMs - now) / layer.outMs)
            val gone = left * left * (3 - 2 * left)
            val alpha = if (layer.move == "slide") came else came * (1 - gone)
            val solid = layer.colour
            if (solid != null) {
                canvas.drawColor((solid and 0xFFFFFF) or ((255 * alpha).toInt() shl 24))
                continue
            }
            val path = layer.picture ?: continue
            used += path
            val picture = laid.getOrPut(path) { BitmapFactory.decodeFile(path) ?: return }
            paint.alpha = (255 * alpha).toInt()
            to.set(0f, 0f, video.width.toFloat(), video.height.toFloat())
            when (layer.move) {
                "slide" -> to.offset((-gone * video.width).toFloat(), 0f)
                "zoom" -> {
                    val grown = (.125 * gone).toFloat()
                    to.inset(-grown * video.width, -grown * video.height)
                }
            }
            canvas.drawBitmap(picture, null, to, paint)
        }
    }

    override fun release() {
        super.release()
        laid.values.forEach(Bitmap::recycle)
        laid.clear()
        pictures.values.forEach(Bitmap::recycle)
        pictures.clear()
    }
}

/** Brings [sound] down to its place under the voices, in at the start of the video and out at its end. */
@OptIn(UnstableApi::class)
private class SoundLevel(private val sound: VideoSound, private val fromMs: Long, private val totalMs: Long) :
    BaseAudioProcessor() {
    private var frames = 0L

    override fun onConfigure(inputAudioFormat: AudioProcessor.AudioFormat): AudioProcessor.AudioFormat {
        if (inputAudioFormat.encoding != C.ENCODING_PCM_16BIT) {
            throw AudioProcessor.UnhandledAudioFormatException(inputAudioFormat)
        }
        return inputAudioFormat
    }

    override fun queueInput(inputBuffer: ByteBuffer) {
        val output = replaceOutputBuffer(inputBuffer.remaining())
        val channels = inputAudioFormat.channelCount
        while (inputBuffer.remaining() >= channels * 2) {
            val now = fromMs + frames * 1000.0 / inputAudioFormat.sampleRate
            val edge = (minOf(now, totalMs - now) / sound.fadeMs).coerceIn(0.0, 1.0)
            repeat(channels) { output.putShort((inputBuffer.short * sound.gain * edge).toInt().toShort()) }
            frames++
        }
        inputBuffer.position(inputBuffer.limit())
        output.flip()
    }

    override fun onFlush() {
        frames = 0
    }
}

/** A film or a recording from [startMs] to [endMs]. */
fun clip(startMs: Long, endMs: Long): MediaItem.ClippingConfiguration =
    MediaItem.ClippingConfiguration.Builder().setStartPositionMs(startMs).setEndPositionMs(endMs).build()

/** Makes an ayah video into a file, one at a time. Call it on the main thread. */
@OptIn(UnstableApi::class)
class AyahVideoExporter(private val context: Context) {
    private var running: Transformer? = null
    private val main = Handler(Looper.getMainLooper())

    /** The films made faster or slower for the video being made; deleted with it. */
    private val retimed = mutableListOf<File>()

    /**
     * Makes [video]; [done] gets null, or what went wrong. A film shown faster or slower is first made into a film of
     * its own at that speed: the Transformer times each item of a sequence by how long its file is, so a speed changed
     * inside the sequence would move every item after it.
     */
    fun export(video: AyahVideo, progress: (Int) -> Unit, done: (ExportException?) -> Unit) {
        cancel()
        val sped = video.scenes.filter { !it.isImage && it.speed != 1f }.distinctBy { cut(it) }
        val steps = sped.size + 1
        val made = mutableMapOf<List<Any>, VideoScene>()
        fun next(step: Int) {
            val percent = { p: Int -> progress((step * 100 + p) / steps) }
            val scene = sped.getOrNull(step)
            if (scene == null) {
                val scenes = video.scenes.map { made[cut(it)]?.let { own -> own.seen(it.view) } ?: it }
                compose(video.of(scenes), percent) { error ->
                    forget()
                    done(error)
                }
                return
            }
            retime(scene, step, percent) { own, error ->
                if (own == null) {
                    forget()
                    done(error)
                } else {
                    made[cut(scene)] = own
                    next(step + 1)
                }
            }
        }
        next(0)
    }

    private fun cut(scene: VideoScene): List<Any> = listOf(scene.path, scene.startMs, scene.endMs, scene.speed)

    private fun forget() {
        retimed.forEach { it.delete() }
        retimed.clear()
    }

    /** [scene]'s stretch of its film at its speed, as a film of its own, its sound with it. */
    private fun retime(
        scene: VideoScene, step: Int, progress: (Int) -> Unit, done: (VideoScene?, ExportException?) -> Unit,
    ) {
        val end = if (scene.endMs > 0) scene.endMs else FilmReader.length(scene.path)?.toLong() ?: 0
        val shown = ((end - scene.startMs) / scene.speed).toLong()
        val output = File(context.cacheDir, "ayah_video_speed_$step.mp4")
        output.delete()
        retimed += output
        val sound = hasSound(scene.path)
        val audio = if (sound) {
            listOf<AudioProcessor>(SonicAudioProcessor().apply { setSpeed(scene.speed) })
        } else {
            emptyList()
        }
        val item = EditedMediaItem.Builder(
            MediaItem.Builder().setUri(Uri.fromFile(File(scene.path)))
                .setClippingConfiguration(clip(scene.startMs, end)).build(),
        ).setRemoveAudio(!sound).setEffects(Effects(audio, listOf<Effect>(SpeedChangeEffect(scene.speed)))).build()
        val composition = Composition.Builder(listOf(EditedMediaItemSequence(listOf(item))))
            .setHdrMode(Composition.HDR_MODE_TONE_MAP_HDR_TO_SDR_USING_OPEN_GL).build()
        start(composition, output.path, progress) { error ->
            val own = VideoScene(output.path, false, 0, shown, scene.view)
            done(own.takeIf { error == null && shown > 0 }, error)
        }
    }

    /** Runs a Transformer over [composition] into [output], one at a time. */
    private fun start(
        composition: Composition, output: String, progress: (Int) -> Unit, done: (ExportException?) -> Unit,
    ) {
        val transformer = Transformer.Builder(context).setVideoMimeType(MimeTypes.VIDEO_H264)
            .setAudioMimeType(MimeTypes.AUDIO_AAC).addListener(object : Transformer.Listener {
                override fun onCompleted(composition: Composition, result: ExportResult) = finish(null)
                override fun onError(composition: Composition, result: ExportResult, error: ExportException) =
                    finish(error)

                private fun finish(error: ExportException?) {
                    running = null
                    done(error)
                }
            }).build()
        running = transformer
        transformer.start(composition, output)
        val holder = ProgressHolder()
        main.post(object : Runnable {
            override fun run() {
                if (running !== transformer) return
                if (transformer.getProgress(holder) == Transformer.PROGRESS_STATE_AVAILABLE) progress(holder.progress)
                main.postDelayed(this, 250)
            }
        })
    }

    private fun compose(video: AyahVideo, progress: (Int) -> Unit, done: (ExportException?) -> Unit) {
        // The Transformer lays nothing but a size over the whole composition, so the words are laid on every scene, by one
        // overlay: its times run on from scene to scene.
        val words = OverlayEffect(ImmutableList.of(AyahOverlay(video)))
        fun effects(view: VideoView): Effects {
            val border = video.border
                ?: VideoBorder(whole = false, colour = 0, inner = 1f, corner = 0f, blur = 0f, dim = 0f)
                    .takeUnless { view.isSet && video.filter == null }
            val fit: Effect = border?.let { VideoBorderEffect(video.width, video.height, it, view, video.filter) }
                ?: Presentation.createForWidthAndHeight(
                    video.width, video.height, Presentation.LAYOUT_SCALE_TO_FIT_WITH_CROP,
                )
            return Effects(emptyList(), listOf(fit, words))
        }
        val turns = rounds(video.scenes, video.totalMs)
        val own = video.filmSound?.let { filmSounds(turns, it, video.totalMs) }
        val scenes = turns.map { (scene, startMs, length) ->
            val shown = MediaItem.Builder().setUri(Uri.fromFile(File(scene.path)))
            if (scene.isImage) {
                shown.setImageDurationMs(length).setMimeType(pictureType(scene.path))
            } else {
                shown.setClippingConfiguration(clip(startMs, startMs + length))
            }
            EditedMediaItem.Builder(shown.build()).setRemoveAudio(true).setEffects(effects(scene.view))
                // A picture has no length of its own: the Transformer refuses one without it here too.
                .apply { if (scene.isImage) setDurationUs(length * 1000).setFrameRate(FRAME_RATE) }.build()
        }
        val voices = video.voices.map {
            EditedMediaItem.Builder(
                MediaItem.Builder().setUri(Uri.fromFile(File(it.path)))
                    .setClippingConfiguration(clip(it.startMs, it.endMs)).build(),
            ).build()
        }
        val sequences = listOf(EditedMediaItemSequence(voices)) +
            video.sounds.mapNotNull { rounds(it, video.totalMs) }.map { EditedMediaItemSequence(it) } +
            listOfNotNull(own?.let { EditedMediaItemSequence(it) }) +
            EditedMediaItemSequence(scenes)
        val composition = Composition.Builder(sequences)
            .setHdrMode(Composition.HDR_MODE_TONE_MAP_HDR_TO_SDR_USING_OPEN_GL).build()
        start(composition, video.output, progress) { error ->
            silenceFile.delete()
            done(error)
        }
    }

    /** Writes what [voices] say, one after another, as sound alone; [done] gets null, or what went wrong. */
    fun exportAudio(voices: List<VideoVoicePart>, output: String, done: (ExportException?) -> Unit) {
        cancel()
        val items = voices.map {
            EditedMediaItem.Builder(
                MediaItem.Builder().setUri(Uri.fromFile(File(it.path)))
                    .setClippingConfiguration(clip(it.startMs, it.endMs)).build(),
            ).setRemoveVideo(true).build()
        }
        val transformer = Transformer.Builder(context).setAudioMimeType(MimeTypes.AUDIO_AAC)
            .addListener(object : Transformer.Listener {
                override fun onCompleted(composition: Composition, result: ExportResult) = finish(null)
                override fun onError(composition: Composition, result: ExportResult, error: ExportException) =
                    finish(error)

                private fun finish(error: ExportException?) {
                    running = null
                    done(error)
                }
            }).build()
        running = transformer
        transformer.start(Composition.Builder(listOf(EditedMediaItemSequence(items))).build(), output)
    }

    /** What kind of picture the file holds, whatever its name says; without it the Transformer takes it for a film. */
    private fun pictureType(path: String): String? {
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(path, bounds)
        return bounds.outMimeType
    }

    /**
     * [scenes] in their order, again and again until [totalMs]: each with where it starts and how long it stays. The
     * Transformer's own looping never ends with a picture in it: the picture waits for the voices to be read to their
     * end, and they wait for the picture.
     */
    private fun rounds(scenes: List<VideoScene>, totalMs: Long): List<Triple<VideoScene, Long, Long>> {
        val whole = scenes.mapNotNull { scene ->
            val end = if (scene.endMs > 0) scene.endMs else FilmReader.length(scene.path)?.toLong() ?: 0
            (end - scene.startMs).takeIf { it >= SHORTEST_MS }?.let { Triple(scene, scene.startMs, it) }
        }
        val shown = mutableListOf<Triple<VideoScene, Long, Long>>()
        var left = totalMs
        while (whole.isNotEmpty() && left >= SHORTEST_MS) {
            val (scene, start, length) = whole[shown.size % whole.size]
            shown += Triple(scene, start, minOf(length, left))
            left -= length
        }
        return shown
    }

    /** [sound] again and again until [totalMs]; null when the phone cannot read it: the video is made without it. */
    private fun rounds(sound: VideoSound, totalMs: Long): List<EditedMediaItem>? {
        val retriever = MediaMetadataRetriever()
        val length = try {
            retriever.setDataSource(sound.path)
            retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)?.toLongOrNull() ?: 0
        } catch (_: RuntimeException) {
            0
        } finally {
            retriever.release()
        }
        if (length <= 0) return null
        return (0 until totalMs step length).map { from ->
            val cut = clip(0, minOf(length, totalMs - from))
            val item = MediaItem.Builder().setUri(Uri.fromFile(File(sound.path))).setClippingConfiguration(cut).build()
            EditedMediaItem.Builder(item)
                .setEffects(Effects(listOf(SoundLevel(sound, from, totalMs)), emptyList())).build()
        }
    }

    /**
     * The films' own sound, in the places the films are shown, with silence in the places of pictures and of films that
     * have none; null when no film has a sound. Films of more than two channels are left silent.
     */
    private fun filmSounds(
        turns: List<Triple<VideoScene, Long, Long>>, level: VideoSound, totalMs: Long,
    ): List<EditedMediaItem>? {
        val heard = turns.map { it.first }.distinct().filter { !it.isImage && hasSound(it.path) }.map { it.path }.toSet()
        if (heard.isEmpty()) return null
        // As long as the longest turn that needs it; none when every turn has a sound.
        val quiet = turns.filter { it.first.path !in heard }.maxOfOrNull { it.third }
        val silence = quiet?.let { silence(it) }
        var from = 0L
        return turns.map { (scene, startMs, length) ->
            val film = scene.path in heard
            val item = MediaItem.Builder().setUri(Uri.fromFile(if (film) File(scene.path) else silence!!))
                .setClippingConfiguration(if (film) clip(startMs, startMs + length) else clip(0, length)).build()
            val sound = VideoSound(scene.path, level.gain, level.fadeMs)
            EditedMediaItem.Builder(item).setRemoveVideo(true)
                .setEffects(Effects(listOf(SoundLevel(sound, from, totalMs)), emptyList())).build()
                .also { from += length }
        }
    }

    /** Whether the film has a sound of one or two channels: more than that cannot be mixed with the voices. */
    private fun hasSound(path: String): Boolean {
        val extractor = MediaExtractor()
        return try {
            extractor.setDataSource(path)
            val sound = (0 until extractor.trackCount).map { extractor.getTrackFormat(it) }
                .firstOrNull { it.getString(MediaFormat.KEY_MIME)?.startsWith("audio/") == true }
            sound != null && sound.getInteger(MediaFormat.KEY_CHANNEL_COUNT) <= 2
        } catch (_: IOException) {
            false
        } catch (_: RuntimeException) {
            false
        } finally {
            extractor.release()
        }
    }

    private val silenceFile get() = File(context.cacheDir, "ayah_video_silence.wav")

    /** A recording of nothing, [ms] long, in the phone's cache. */
    private fun silence(ms: Long): File {
        val rate = 44100
        var left = (ms * rate / 1000).toInt() * 4
        val header = ByteBuffer.allocate(44).order(ByteOrder.LITTLE_ENDIAN)
            .put("RIFF".toByteArray()).putInt(36 + left).put("WAVE".toByteArray())
            .put("fmt ".toByteArray()).putInt(16).putShort(1).putShort(2).putInt(rate).putInt(rate * 4)
            .putShort(4).putShort(16).put("data".toByteArray()).putInt(left)
        val nothing = ByteArray(1 shl 16)
        return silenceFile.also { file ->
            file.outputStream().use {
                it.write(header.array())
                while (left > 0) {
                    val part = minOf(left, nothing.size)
                    it.write(nothing, 0, part)
                    left -= part
                }
            }
        }
    }

    /** Stops the video being made, if any. */
    fun cancel() {
        forget()
        running?.cancel()
        running = null
        silenceFile.delete()
    }

    private companion object {
        const val FRAME_RATE = 30

        /** Nothing shorter is shown: it may not hold a frame. */
        const val SHORTEST_MS = 100L
    }
}
