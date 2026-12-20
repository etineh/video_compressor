package com.example.video_compress

import android.content.Context
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.util.Log
import com.otaliastudios.transcoder.Transcoder
import com.otaliastudios.transcoder.TranscoderListener
import com.otaliastudios.transcoder.internal.utils.Logger
import com.otaliastudios.transcoder.resize.AtMostResizer
import com.otaliastudios.transcoder.source.TrimDataSource
import com.otaliastudios.transcoder.source.UriDataSource
import com.otaliastudios.transcoder.strategy.DefaultAudioStrategy
import com.otaliastudios.transcoder.strategy.DefaultVideoStrategy
import com.otaliastudios.transcoder.strategy.RemoveTrackStrategy
import com.otaliastudios.transcoder.strategy.TrackStrategy
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import java.io.File
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.Future

/**
 * VideoCompressPlugin
 *
 * A copy of video_compress 3.1.4, changed for this app: the caller can choose the bitrates and
 * the output bounds, files are read off the main thread, and a failed read no longer crashes.
 */
class VideoCompressPlugin : MethodCallHandler, FlutterPlugin {

    private var context: Context? = null
    private var channel: MethodChannel? = null
    private var worker: ExecutorService? = null
    private var transcodeFuture: Future<Void>? = null
    private val mainThread = Handler(Looper.getMainLooper())

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        val context = context
        val channel = channel
        if (context == null || channel == null) {
            Log.w(TAG, "Calling VideoCompress plugin before initialization")
            result.success(null)
            return
        }

        when (call.method) {
            "getByteThumbnail" -> {
                val path = call.argument<String>("path")!!
                val quality = call.argument<Int>("quality")!!
                val position = call.argument<Int>("position")!!.toLong()
                inBackground(result) {
                    ThumbnailUtility().getByteThumbnail(path, quality, position)
                }
            }

            "getFileThumbnail" -> {
                val path = call.argument<String>("path")!!
                val quality = call.argument<Int>("quality")!!
                val position = call.argument<Int>("position")!!.toLong()
                inBackground(result) {
                    ThumbnailUtility().getFileThumbnail(context, path, quality, position)
                }
            }

            "getMediaInfo" -> {
                val path = call.argument<String>("path")!!
                inBackground(result) { Utility().getMediaInfoJson(context, path).toString() }
            }

            "deleteAllCache" -> inBackground(result) {
                Utility().folder(context).deleteRecursively()
            }

            "setLogLevel" -> {
                Logger.setLogLevel(call.argument<Int>("logLevel")!!)
                result.success(true)
            }

            "cancelCompression" -> {
                transcodeFuture?.cancel(true)
                result.success(false)
            }

            "compressVideo" -> compressVideo(call, context, channel, result)

            else -> result.notImplemented()
        }
    }

    private fun compressVideo(
        call: MethodCall,
        context: Context,
        channel: MethodChannel,
        result: MethodChannel.Result
    ) {
        val path = call.argument<String>("path")!!
        val deleteOrigin = call.argument<Boolean>("deleteOrigin")!!
        val startTime = call.argument<Int>("startTime")
        val duration = call.argument<Int>("duration")

        val stamp = SimpleDateFormat("yyyy-MM-dd HH-mm-ss", Locale.US).format(Date())
        val output = File(Utility().folder(context), "VID_$stamp${path.hashCode()}.mp4")

        // fromFile, not parse: a name with # ? or % in it would be misread.
        val whole = UriDataSource(context, Uri.fromFile(File(path)))
        val source = if (startTime == null && duration == null) {
            whole
        } else {
            TrimDataSource(whole, (startTime ?: 0) * 1_000_000L, (duration ?: 0) * 1_000_000L)
        }

        transcodeFuture = Transcoder.into(output.absolutePath)
            .addDataSource(source)
            .setAudioTrackStrategy(audioStrategy(call))
            .setVideoTrackStrategy(videoStrategy(call))
            .setListener(object : TranscoderListener {
                override fun onTranscodeProgress(progress: Double) {
                    channel.invokeMethod("updateProgress", progress * 100.0)
                }

                override fun onTranscodeCompleted(successCode: Int) {
                    channel.invokeMethod("updateProgress", 100.0)
                    // Nothing was written when the clip needed no work: answer with the source.
                    val untouched = successCode == Transcoder.SUCCESS_NOT_NEEDED
                    if (untouched) output.delete()
                    val produced = if (untouched) path else output.absolutePath
                    inBackground(result) {
                        val json = Utility().getMediaInfoJson(context, produced)
                        if (deleteOrigin && !untouched) File(path).delete()
                        json.put("isCancel", false).toString()
                    }
                }

                override fun onTranscodeCanceled() {
                    output.delete()
                    result.success(null)
                }

                override fun onTranscodeFailed(exception: Throwable) {
                    Log.w(TAG, "Compression failed", exception)
                    output.delete()
                    result.success(null)
                }
            }).transcode()
    }

    private fun videoStrategy(call: MethodCall): TrackStrategy {
        val frameRate = call.argument<Int>("frameRate") ?: 30
        return when (call.argument<Int>("quality")!!) {
            0 -> DefaultVideoStrategy.atMost(720).build()
            1 -> DefaultVideoStrategy.atMost(360).build()
            2 -> DefaultVideoStrategy.atMost(640).build()
            3 -> DefaultVideoStrategy.Builder()
                .keyFrameInterval(3f)
                .bitRate(1280 * 720 * 4L)
                .frameRate(frameRate) // will be capped to the input frameRate
                .build()

            4 -> {
                // The one this app uses: bounds (shorter, longer side) and bitrate are the caller's.
                val builder = DefaultVideoStrategy.Builder().addResizer(
                    AtMostResizer(
                        call.argument<Int>("resizeMinor") ?: 480,
                        call.argument<Int>("resizeMajor") ?: 640
                    )
                )
                val bitRate = call.argument<Int>("bitRate") ?: 0
                if (bitRate > 0) builder.bitRate(bitRate.toLong()).frameRate(frameRate)
                builder.build()
            }

            5 -> DefaultVideoStrategy.atMost(540, 960).build()
            6 -> DefaultVideoStrategy.atMost(720, 1280).build()
            7 -> DefaultVideoStrategy.atMost(1080, 1920).build()
            else -> DefaultVideoStrategy.atMost(340).build()
        }
    }

    private fun audioStrategy(call: MethodCall): TrackStrategy {
        if (call.argument<Boolean>("includeAudio") == false) return RemoveTrackStrategy()
        val builder = DefaultAudioStrategy.builder()
            .channels(DefaultAudioStrategy.CHANNELS_AS_INPUT)
            .sampleRate(DefaultAudioStrategy.SAMPLE_RATE_AS_INPUT)
        // Left to itself the library guesses far more than the sound needs.
        val bitRate = call.argument<Int>("audioBitRate") ?: 0
        if (bitRate > 0) builder.bitRate(bitRate.toLong())
        return builder.build()
    }

    /** Runs [work] away from the main thread, then answers. Null when it fails. */
    private fun inBackground(result: MethodChannel.Result, work: () -> Any?) {
        val worker = worker
        if (worker == null) {
            result.success(null)
            return
        }
        worker.execute {
            val answer = try {
                work()
            } catch (e: Throwable) {
                Log.w(TAG, "Couldn't read that video", e)
                null
            }
            mainThread.post { result.success(answer) }
        }
    }

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        worker = Executors.newSingleThreadExecutor()
        channel = MethodChannel(binding.binaryMessenger, "video_compress").also {
            it.setMethodCallHandler(this)
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        // The app was closed: finishing the job would only use battery for nobody.
        transcodeFuture?.cancel(true)
        transcodeFuture = null
        worker?.shutdown()
        worker = null
        channel?.setMethodCallHandler(null)
        channel = null
        context = null
    }

    private companion object {
        const val TAG = "VideoCompressPlugin"
    }
}
