package com.aienglishpractice.stealthvox

import android.media.AudioFormat
import android.media.MediaCodec
import android.media.MediaDataSource
import android.media.MediaExtractor
import android.media.MediaFormat
import android.os.SystemClock
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream

// Only the reference goes through this decoder. No files, audio focus or playback.
internal fun registerPracticeDecoder(messenger: BinaryMessenger) {
    MethodChannel(messenger, "stealthvox/practice_pcm",
        io.flutter.plugin.common.StandardMethodCodec.INSTANCE,
        messenger.makeBackgroundTaskQueue()).setMethodCallHandler { call, result ->
        val bytes = call.arguments as? ByteArray
        if (call.method != "reference" || bytes == null || bytes.size > 8_000_000) {
            result.notImplemented()
        } else {
            try { result.success(decodeReference(bytes)) }
            catch (_: Exception) { result.success(null) }
        }
    }
}

private fun decodeReference(bytes: ByteArray): Map<String, Any> {
    val source = object : MediaDataSource() {
        override fun getSize() = bytes.size.toLong()
        override fun close() {}
        override fun readAt(position: Long, buffer: ByteArray, offset: Int, size: Int): Int {
            if (position < 0 || position >= bytes.size) return -1
            val n = minOf(size, bytes.size - position.toInt())
            bytes.copyInto(buffer, offset, position.toInt(), position.toInt() + n)
            return n
        }
    }
    val extractor = MediaExtractor()
    try {
        extractor.setDataSource(source)
        val track = (0 until extractor.trackCount).first {
            extractor.getTrackFormat(it).getString(MediaFormat.KEY_MIME) == "audio/mpeg"
        }
        extractor.selectTrack(track)
        val format = extractor.getTrackFormat(track)
        val decoder = MediaCodec.createDecoderByType("audio/mpeg")
        try {
            decoder.configure(format, null, null, 0)
            decoder.start()
            val info = MediaCodec.BufferInfo()
            val samples = ByteArrayOutputStream()
            val deadline = SystemClock.elapsedRealtime() + 4000
            var eos = false
            val end = MediaCodec.BUFFER_FLAG_END_OF_STREAM
            while (SystemClock.elapsedRealtime() < deadline && samples.size() < 12_000_000) {
                if (!eos) {
                    val index = decoder.dequeueInputBuffer(5000)
                    if (index >= 0) {
                        val input = requireNotNull(decoder.getInputBuffer(index))
                        input.clear()
                        val count = extractor.readSampleData(input, 0)
                        eos = count < 0
                        decoder.queueInputBuffer(index, 0, maxOf(0,count),
                            if (eos) 0L else extractor.sampleTime, if (eos) end else 0)
                        if (!eos) extractor.advance()
                    }
                }
                val index = decoder.dequeueOutputBuffer(info, 5000)
                if (index < 0) continue
                if (info.size > 0) {
                    val output = requireNotNull(decoder.getOutputBuffer(index))
                    val chunk = ByteArray(info.size)
                    output.position(info.offset)
                    output.get(chunk)
                    samples.write(chunk)
                }
                decoder.releaseOutputBuffer(index, false)
                if ((info.flags and end) != 0) {
                    val fmt = decoder.outputFormat
                    if (fmt.containsKey(MediaFormat.KEY_PCM_ENCODING)) {
                        require(fmt.getInteger(MediaFormat.KEY_PCM_ENCODING) == AudioFormat.ENCODING_PCM_16BIT)
                    }
                    return mapOf("pcm" to samples.toByteArray(),
                        "rate" to fmt.getInteger(MediaFormat.KEY_SAMPLE_RATE),
                        "channels" to fmt.getInteger(MediaFormat.KEY_CHANNEL_COUNT))
                }
            }
            error("Reference too long")
        } finally { decoder.release() }
    } finally { extractor.release() }
}
