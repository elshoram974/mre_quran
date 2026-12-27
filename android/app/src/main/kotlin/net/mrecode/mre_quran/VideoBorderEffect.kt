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

/** Brings each frame to [width] by [height] with [border] around it. */
@OptIn(UnstableApi::class)
class VideoBorderEffect(private val width: Int, private val height: Int, private val border: VideoBorder) : GlEffect {
    override fun toGlShaderProgram(context: Context, useHdr: Boolean): GlShaderProgram = Program(useHdr)

    private inner class Program(useHdr: Boolean) : BaseGlShaderProgram(useHdr, /* texturePoolCapacity= */ 1) {
        private val program = GlProgram(VERTEX, FRAGMENT).apply {
            setBufferAttribute(
                "aPosition", GlUtil.getNormalizedCoordinateBounds(), GlUtil.HOMOGENEOUS_COORDINATE_VECTOR_SIZE,
            )
        }

        override fun configure(inputWidth: Int, inputHeight: Int): Size {
            val short = minOf(width, height)
            val colour = border.colour
            fun part(shift: Int) = ((colour ?: 0) shr shift and 0xFF) / 255f
            program.setFloatsUniform("uCanvas", floatArrayOf(width.toFloat(), height.toFloat()))
            program.setFloatsUniform("uSource", floatArrayOf(inputWidth.toFloat(), inputHeight.toFloat()))
            program.setFloatsUniform("uColour", floatArrayOf(part(16), part(8), part(0)))
            program.setFloatUniform("uGlass", if (colour == null) 1f else 0f)
            program.setFloatUniform("uWhole", if (border.whole) 1f else 0f)
            program.setFloatUniform("uInner", border.inner)
            program.setFloatUniform("uCorner", border.corner * short)
            program.setFloatUniform("uBlur", border.blur * short)
            program.setFloatUniform("uDim", border.dim)
            return Size(width, height)
        }

        override fun drawFrame(inputTexId: Int, presentationTimeUs: Long) = try {
            program.use()
            program.setSamplerTexIdUniform("uTexture", inputTexId, /* texUnitIndex= */ 0)
            program.bindAttributesAndUniforms()
            GLES20.glDrawArrays(GLES20.GL_TRIANGLE_STRIP, 0, 4)
            GlUtil.checkGlError()
        } catch (error: GlUtil.GlException) {
            throw VideoFrameProcessingException(error, presentationTimeUs)
        }

        override fun release() {
            super.release()
            try {
                program.delete()
            } catch (error: GlUtil.GlException) {
                throw VideoFrameProcessingException(error)
            }
        }
    }

    private companion object {
        const val VERTEX = """
attribute vec4 aPosition;
varying vec2 vAt;
void main() {
  gl_Position = aPosition;
  vAt = aPosition.xy * 0.5 + 0.5;
}
"""

        /** `fitted` turns pixels of the video, from its middle, into a place in the frame `scale` times as large. */
        const val FRAGMENT = """
precision highp float;
uniform sampler2D uTexture;
uniform vec2 uCanvas;
uniform vec2 uSource;
uniform vec3 uColour;
uniform float uGlass;
uniform float uWhole;
uniform float uInner;
uniform float uCorner;
uniform float uBlur;
uniform float uDim;
varying vec2 vAt;

vec3 fitted(vec2 at, float scale) {
  return texture2D(uTexture, clamp(at / (uSource * scale) + 0.5, 0.0, 1.0)).rgb;
}

void main() {
  vec2 at = (vAt - 0.5) * uCanvas;
  vec2 ratio = uCanvas / uSource;
  float cover = max(ratio.x, ratio.y);
  float scale = mix(cover * uInner, min(ratio.x, ratio.y), uWhole);
  float corner = uCorner * (1.0 - uWhole);
  vec2 room = mix(uCanvas * uInner, uSource * scale, uWhole) * 0.5;
  vec2 past = abs(at) - room + corner;
  float edge = length(max(past, 0.0)) + min(max(past.x, past.y), 0.0) - corner;
  float inside = clamp(0.5 - edge, 0.0, 1.0);
  vec3 around = uColour;
  if (uGlass > 0.5 && inside < 1.0) {
    vec3 sum = vec3(0.0);
    float weights = 0.0;
    for (int i = 0; i < 64; i++) {
      float k = (float(i) + 0.5) / 64.0;
      float turn = float(i) * 2.39996323;
      float weight = exp(-2.0 * k);
      sum += fitted(at + vec2(cos(turn), sin(turn)) * sqrt(k) * uBlur, cover) * weight;
      weights += weight;
    }
    around = sum / weights * (1.0 - uDim);
  }
  vec3 seen = inside > 0.0 ? fitted(at, scale) : around;
  gl_FragColor = vec4(mix(around, seen, inside), 1.0);
}
"""
    }
}
