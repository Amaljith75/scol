package com.scolapp.scol

import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioTrack
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.LinkedBlockingQueue
import java.util.concurrent.TimeUnit

// Copied into the generated Android project by tools/patch_android.py.
// The tutor's voice is played here, straight to the speaker, the way the Scol by Google app does it.
class MainActivity : FlutterActivity() {
    private val speaker = ScolSpeaker()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "scol/speaker").setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "open" -> {
                        speaker.open(call.argument<Int>("rate") ?: 24000)
                        result.success(null)
                    }
                    "write" -> {
                        speaker.write(call.argument<ByteArray>("pcm") ?: ByteArray(0))
                        result.success(null)
                    }
                    "finish" -> speaker.finish { result.success(null) }
                    "stop" -> {
                        speaker.stop()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("speaker", e.toString(), null)
            }
        }
    }

    override fun onDestroy() {
        speaker.stop()
        super.onDestroy()
    }
}

/**
 * One sound at a time on an AudioTrack. Sound is written from a background thread in large blocks, and whenever
 * there is nothing to play the track is given silence, so it never runs dry (a dry track crackles on some phones).
 * At the end the track is paused and emptied while silence is still playing, then closed: no click, no buzz.
 */
class ScolSpeaker {
    private val main = Handler(Looper.getMainLooper())
    private val end = ByteArray(0) // marks "no more sound"
    private var track: AudioTrack? = null
    private var queue = LinkedBlockingQueue<ByteArray>()
    private var writer: Thread? = null
    private var rate = 24000

    @Volatile private var running = false
    @Volatile private var written = 0L // frames written, silence included
    @Volatile private var soundEnd = 0L // frame at which the last real sound ends
    @Volatile private var endSeen = false

    @Synchronized
    fun open(sampleRate: Int) {
        close()
        rate = sampleRate
        val min = AudioTrack.getMinBufferSize(rate, AudioFormat.CHANNEL_OUT_MONO, AudioFormat.ENCODING_PCM_16BIT)
            .coerceAtLeast(4800)
        val t = AudioTrack.Builder()
            .setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_MEDIA)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                    .build()
            )
            .setAudioFormat(
                AudioFormat.Builder()
                    .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                    .setSampleRate(rate)
                    .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                    .build()
            )
            .setBufferSizeInBytes(min * 2)
            .setTransferMode(AudioTrack.MODE_STREAM)
            .build()
        val q = LinkedBlockingQueue<ByteArray>()
        val silence = ByteArray(rate / 50 * 2) // 20 ms
        queue = q
        written = 0
        soundEnd = 0
        endSeen = false
        running = true
        track = t
        t.play()
        val w = Thread {
            try {
                while (running) {
                    val next = q.poll(15, TimeUnit.MILLISECONDS)
                    if (next === end) {
                        endSeen = true
                        continue
                    }
                    val pcm = next ?: silence
                    var off = 0
                    while (off < pcm.size && running) {
                        val n = t.write(pcm, off, minOf(4096, pcm.size - off))
                        if (n <= 0) break
                        off += n
                        written += (n / 2).toLong()
                    }
                    if (next != null) soundEnd = written
                }
            } catch (_: InterruptedException) {
            } catch (_: Exception) {
            }
        }
        w.priority = Thread.MAX_PRIORITY
        w.start()
        writer = w
    }

    fun write(pcm: ByteArray) {
        if (running && pcm.isNotEmpty()) queue.put(pcm)
    }

    /** Calls [done] once everything written so far has been heard, then closes the track. */
    fun finish(done: () -> Unit) {
        val t = track
        if (t == null || !running) {
            done()
            return
        }
        queue.put(end)
        Thread {
            try {
                val deadline = System.currentTimeMillis() + 120_000
                while (!endSeen && running && System.currentTimeMillis() < deadline) Thread.sleep(10)
                val target = soundEnd + rate / 12 // the last word, plus a breath of silence
                while (running && System.currentTimeMillis() < deadline) {
                    val head = try {
                        t.playbackHeadPosition.toLong() and 0xffffffffL
                    } catch (_: Exception) {
                        break
                    }
                    if (head >= target) break
                    Thread.sleep(10)
                }
            } catch (_: InterruptedException) {
            }
            synchronized(this) { if (track === t) close() }
            main.post(done)
        }.start()
    }

    @Synchronized
    fun stop() = close()

    private fun close() {
        val t = track ?: return
        track = null
        running = false
        queue.clear()
        try {
            t.pause()
            t.flush()
        } catch (_: Exception) {
        }
        try {
            writer?.join(300)
        } catch (_: InterruptedException) {
        }
        writer = null
        try {
            t.stop()
        } catch (_: Exception) {
        }
        try {
            t.release()
        } catch (_: Exception) {
        }
    }
}
