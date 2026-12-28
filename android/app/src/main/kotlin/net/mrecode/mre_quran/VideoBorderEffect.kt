package net.mrecode.mre_quran

import android.content.Context
import android.opengl.GLES20
import androidx.annotation.OptIn
import androidx.media3.common.VideoFrameProcessingException
import androidx.media3.common.util.GlProgram
import androidx.media3.common.util.GlUtil
import androidx.media3.common.util.Size
import androidx.media3.common.util.UnstableApi
import androidx.media3.effect.BaseGlShaderProgram
import androidx.media3.effect.GlEffect
import androidx.media3.effect.GlShaderProgram

/**
 * What is around the picture or film behind the ayahs, as Dart shows it (`VideoFramed`): with [whole], all of it over
 * itself out of focus; else as much as fills a smaller frame, over itself out of focus or over [colour].
 */
class VideoBorder(
    val whole: Boolean, val colour: Int?, val inner: Float, val corner: Float, val blur: Float, val dim: Float,
)

/**
 * Which part of a picture or film is seen (`VideoView`): [zoom] times as large, leaning from the left or the top (-1)
 * to the right or the bottom (1) of what does not fit.
 */
class VideoView(val zoom: Float, val x: Float, val y: Float) {
    val isSet: Boolean get() = zoom == 1f && x == 0f && y == 0f
}

/** Brings each frame to [width] by [height] with [border] around it, [view] of it seen, its colours changed by [filter]. */
@OptIn(UnstableApi::class)
class VideoBorderEffect(
    private val width: Int, private val height: Int, private val border: VideoBorder, private val view: VideoView,
    private val filter: DoubleArray?,
) : GlEffect {
    override fun toGlShaderProgram(context: Context, useHdr: Boolean): GlShaderProgram = Program(useHdr)

    private inner class Program(useHdr: Boolean) : BaseGlShaderProgram(useHdr, /* texturePoolCapacity= */ 1) {
        private val program = program(FRAGMENT)

        // What is out of focus is drawn small and stretched: at its full size it takes a slow phone minutes.
        private val far = if (border.colour == null) program(FAR) else null
        private val farWidth = maxOf(width / SMALLER, 1)
        private val farHeight = maxOf(height / SMALLER, 1)
        private var farTexture = 0
        private var farBuffer = 0

        private fun program(fragment: String) = GlProgram(VERTEX, fragment).apply {
            setBufferAttribute(
                "aPosition", GlUtil.getNormalizedCoordinateBounds(), GlUtil.HOMOGENEOUS_COORDINATE_VECTOR_SIZE,
            )
        }

        override fun configure(inputWidth: Int, inputHeight: Int): Size {
            val short = minOf(width, height)
            val colour = border.colour ?: 0
            fun part(shift: Int) = (colour shr shift and 0xFF) / 255f
            for (each in listOfNotNull(program, far)) {
                each.setFloatsUniform("uCanvas", floatArrayOf(width.toFloat(), height.toFloat()))
                each.setFloatsUniform("uSource", floatArrayOf(inputWidth.toFloat(), inputHeight.toFloat()))
                // Three rows of red, green, blue and what is added (`VideoFilter.matrix`).
                val rows = filter ?: doubleArrayOf(1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0)
                fun row(at: Int) = FloatArray(3) { rows[at * 4 + it].toFloat() }
                each.setFloatsUniform("uRed", row(0))
                each.setFloatsUniform("uGreen", row(1))
                each.setFloatsUniform("uBlue", row(2))
                each.setFloatsUniform("uShift", FloatArray(3) { rows[it * 4 + 3].toFloat() })
            }
            program.setFloatsUniform("uColour", floatArrayOf(part(16), part(8), part(0)))
            program.setFloatUniform("uGlass", if (far == null) 0f else 1f)
            program.setFloatUniform("uWhole", if (border.whole) 1f else 0f)
            program.setFloatUniform("uInner", border.inner)
            program.setFloatUniform("uCorner", border.corner * short)
            program.setFloatUniform("uZoom", view.zoom)
            // The shader counts up from the bottom.
            program.setFloatsUniform("uPan", floatArrayOf(view.x, -view.y))
            far?.setFloatUniform("uBlur", border.blur * short)
            far?.setFloatUniform("uDim", border.dim)
            return Size(width, height)
        }

        override fun drawFrame(inputTexId: Int, presentationTimeUs: Long) = try {
            if (far != null) {
                val target = IntArray(1)
                GLES20.glGetIntegerv(GLES20.GL_FRAMEBUFFER_BINDING, target, 0)
                if (farBuffer == 0) {
                    farTexture = GlUtil.createTexture(farWidth, farHeight, /* useHighPrecisionColorComponents= */ false)
                    farBuffer = GlUtil.createFboForTexture(farTexture)
                }
                GlUtil.focusFramebufferUsingCurrentContext(farBuffer, farWidth, farHeight)
                draw(far, inputTexId)
                GlUtil.focusFramebufferUsingCurrentContext(target[0], width, height)
            }
            draw(program, inputTexId)
        } catch (error: GlUtil.GlException) {
            throw VideoFrameProcessingException(error, presentationTimeUs)
        }

        private fun draw(with: GlProgram, inputTexId: Int) {
            with.use()
            with.setSamplerTexIdUniform("uTexture", inputTexId, /* texUnitIndex= */ 0)
            if (with === program) {
                // Never read over a colour, but a sampler has to have a picture.
                with.setSamplerTexIdUniform("uFar", if (far == null) inputTexId else farTexture, /* texUnitIndex= */ 1)
            }
            with.bindAttributesAndUniforms()
            GLES20.glDrawArrays(GLES20.GL_TRIANGLE_STRIP, 0, 4)
            GlUtil.checkGlError()
        }

        override fun release() {
            super.release()
            try {
                program.delete()
                far?.delete()
                if (farBuffer != 0) {
                    GlUtil.deleteFbo(farBuffer)
                    GlUtil.deleteTexture(farTexture)
                }
            } catch (error: GlUtil.GlException) {
                throw VideoFrameProcessingException(error)
            }
        }
    }

    private companion object {
        /** How many times smaller than the video what is out of focus is drawn. */
        const val SMALLER = 8

        const val VERTEX = """
attribute vec4 aPosition;
varying vec2 vAt;
void main() {
  gl_Position = aPosition;
  vAt = aPosition.xy * 0.5 + 0.5;
}
"""

        /** `fitted` turns pixels of the video, from its middle, into a place in the frame `scale` times as large. */
        const val FITTED = """
precision highp float;
uniform sampler2D uTexture;
uniform vec2 uCanvas;
uniform vec2 uSource;
uniform vec3 uRed;
uniform vec3 uGreen;
uniform vec3 uBlue;
uniform vec3 uShift;
varying vec2 vAt;

vec3 fitted(vec2 at, float scale) {
  vec3 c = texture2D(uTexture, clamp(at / (uSource * scale) + 0.5, 0.0, 1.0)).rgb;
  return clamp(vec3(dot(uRed, c), dot(uGreen, c), dot(uBlue, c)) + uShift, 0.0, 1.0);
}
"""

        /** The frame as large as fills the video, out of focus and darker. */
        const val FAR = FITTED + """
uniform float uBlur;
uniform float uDim;

void main() {
  vec2 at = (vAt - 0.5) * uCanvas;
  vec2 ratio = uCanvas / uSource;
  vec3 sum = vec3(0.0);
  float weights = 0.0;
  for (int i = 0; i < 64; i++) {
    float k = (float(i) + 0.5) / 64.0;
    float turn = float(i) * 2.39996323;
    float weight = exp(-2.0 * k);
    sum += fitted(at + vec2(cos(turn), sin(turn)) * sqrt(k) * uBlur, max(ratio.x, ratio.y)) * weight;
    weights += weight;
  }
  gl_FragColor = vec4(sum / weights * (1.0 - uDim), 1.0);
}
"""

        /** What is inside the border, over what is around it. */
        const val FRAGMENT = FITTED + """
uniform sampler2D uFar;
uniform vec3 uColour;
uniform float uGlass;
uniform float uWhole;
uniform float uInner;
uniform float uCorner;
uniform float uZoom;
uniform vec2 uPan;

void main() {
  vec2 at = (vAt - 0.5) * uCanvas;
  vec2 ratio = uCanvas / uSource;
  float scale = mix(max(ratio.x, ratio.y) * uInner, min(ratio.x, ratio.y), uWhole) * uZoom;
  float corner = uCorner * (1.0 - uWhole);
  vec2 room = uCanvas * mix(uInner, 1.0, uWhole);
  vec2 shown = uSource * scale;
  // Where the middle of the picture is, from the middle of the video.
  vec2 middle = uPan * (room - shown) * 0.5;
  // The whole picture ends where it does; a frame stands where it is, whatever is seen in it.
  vec2 past = abs(at - middle * uWhole) - mix(room, shown, uWhole) * 0.5 + corner;
  float edge = length(max(past, 0.0)) + min(max(past.x, past.y), 0.0) - corner;
  float inside = clamp(0.5 - edge, 0.0, 1.0);
  vec3 around = mix(uColour, texture2D(uFar, vAt).rgb, uGlass);
  gl_FragColor = vec4(mix(around, fitted(at - middle, scale), inside), 1.0);
}
"""
    }
}
