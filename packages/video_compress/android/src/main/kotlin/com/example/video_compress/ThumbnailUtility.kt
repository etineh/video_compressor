package com.example.video_compress

import android.content.Context
import android.graphics.Bitmap
import java.io.ByteArrayOutputStream
import java.io.File

class ThumbnailUtility {
    private val utility = Utility()

    /** A JPEG of one frame, or null when the video has no readable picture. */
    fun getByteThumbnail(path: String, quality: Int, position: Long): ByteArray? {
        val bitmap = utility.getBitmap(path, position) ?: return null
        val stream = ByteArrayOutputStream()
        bitmap.compress(Bitmap.CompressFormat.JPEG, quality, stream)
        bitmap.recycle()
        return stream.toByteArray()
    }

    /** The same picture written to the plugin's folder. Returns its path, or null. */
    fun getFileThumbnail(context: Context, path: String, quality: Int, position: Long): String? {
        val bytes = getByteThumbnail(path, quality, position) ?: return null
        val file = File(utility.folder(context), File(path).nameWithoutExtension + ".jpg")
        file.writeBytes(bytes)
        return file.absolutePath
    }
}
