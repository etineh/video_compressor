package com.example.video_compress

import android.content.Context
import android.graphics.Bitmap
import android.media.MediaMetadataRetriever
import android.net.Uri
import android.os.Build
import org.json.JSONObject
import java.io.File
import kotlin.math.max
import kotlin.math.roundToInt

class Utility {

    /** Where the plugin writes: the app's own storage, which no other app can read. */
    fun folder(context: Context): File =
        File(context.filesDir, "video_compress").apply { mkdirs() }

    /** Size, length and shape of the video at [path]. Throws when it can't be read. */
    fun getMediaInfoJson(context: Context, path: String): JSONObject {
        val file = File(path)
        val retriever = MediaMetadataRetriever()
        try {
            retriever.setDataSource(context, Uri.fromFile(file))

            fun text(key: Int) = retriever.extractMetadata(key)
            fun number(key: Int) = text(key)?.toLongOrNull() ?: 0L

            val rotation = number(MediaMetadataRetriever.METADATA_KEY_VIDEO_ROTATION).toInt()
            val width = number(MediaMetadataRetriever.METADATA_KEY_VIDEO_WIDTH)
            val height = number(MediaMetadataRetriever.METADATA_KEY_VIDEO_HEIGHT)
            // Phones store portrait clips sideways plus a rotation: report them upright.
            val sideways = rotation == 90 || rotation == 270

            return JSONObject().apply {
                put("path", path)
                put("title", text(MediaMetadataRetriever.METADATA_KEY_TITLE) ?: "")
                put("author", text(MediaMetadataRetriever.METADATA_KEY_AUTHOR) ?: "")
                put("width", if (sideways) height else width)
                put("height", if (sideways) width else height)
                put("duration", number(MediaMetadataRetriever.METADATA_KEY_DURATION))
                put("filesize", file.length())
                put("orientation", rotation)
            }
        } finally {
            release(retriever)
        }
    }

    /** A frame of the video at [path], at most 512 px wide or tall. Null when there is none. */
    fun getBitmap(path: String, position: Long): Bitmap? {
        val option = MediaMetadataRetriever.OPTION_CLOSEST_SYNC
        val retriever = MediaMetadataRetriever()
        try {
            retriever.setDataSource(path)
            // Scaled by the system, so a 4K frame never lands in the app's memory.
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
                return retriever.getScaledFrameAtTime(position, option, MAX_SIDE, MAX_SIDE)
            }
            val frame = retriever.getFrameAtTime(position, option) ?: return null
            val longest = max(frame.width, frame.height)
            if (longest <= MAX_SIDE) return frame
            val scale = MAX_SIDE.toFloat() / longest
            return Bitmap.createScaledBitmap(
                frame,
                max(1, (scale * frame.width).roundToInt()),
                max(1, (scale * frame.height).roundToInt()),
                true
            )
        } finally {
            release(retriever)
        }
    }

    private fun release(retriever: MediaMetadataRetriever) {
        try {
            retriever.release()
        } catch (_: Exception) {
            // Nothing to do: the answer is already in hand.
        }
    }

    private companion object {
        const val MAX_SIDE = 512
    }
}
