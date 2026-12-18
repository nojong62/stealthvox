package com.aienglishpractice.stealthvox;

import android.media.AudioFormat;
import android.media.MediaCodec;
import android.media.MediaExtractor;
import android.media.MediaFormat;
import android.os.SystemClock;
import java.io.ByteArrayOutputStream;
import java.io.File;
import java.nio.ByteBuffer;

final class PracticeReplayDecoder {
    private static final int MAX_PCM_BYTES = 4 * 1024 * 1024;
    private PracticeReplayDecoder() {}

    static byte[] boostedCopy(File cache, String path) throws Exception {
        File input = new File(path).getCanonicalFile();
        if (!cache.getCanonicalFile().equals(input.getParentFile()) ||
                !input.getName().matches("turn_[0-9]+_[0-9]+\\.m4a") ||
                !input.isFile() || input.length() > MAX_PCM_BYTES) return null;
        MediaExtractor extractor = new MediaExtractor();
        MediaCodec codec = null;
        try {
            extractor.setDataSource(input.getPath());
            int selected = -1;
            MediaFormat format = null;
            for (int i = 0; i < extractor.getTrackCount(); i++) {
                MediaFormat candidate = extractor.getTrackFormat(i);
                String mime = candidate.getString(MediaFormat.KEY_MIME);
                if ("audio/mp4a-latm".equals(mime)) {
                    selected = i;
                    format = candidate;
                    break;
                }
            }
            if (format == null) return null;
            int rate = format.getInteger(MediaFormat.KEY_SAMPLE_RATE);
            int channels = format.getInteger(MediaFormat.KEY_CHANNEL_COUNT);
            extractor.selectTrack(selected);
            codec = MediaCodec.createDecoderByType("audio/mp4a-latm");
            codec.configure(format, null, null, 0);
            codec.start();
            MediaCodec.BufferInfo info = new MediaCodec.BufferInfo();
            ByteArrayOutputStream pcm = new ByteArrayOutputStream();
            boolean inputEnded = false;
            long deadline = SystemClock.elapsedRealtime() + 1350;
            while (SystemClock.elapsedRealtime() < deadline) {
                if (!inputEnded) {
                    int slot = codec.dequeueInputBuffer(3000);
                    if (slot >= 0) {
                        ByteBuffer buffer = codec.getInputBuffer(slot);
                        if (buffer == null) return null;
                        buffer.clear();
                        int count = extractor.readSampleData(buffer, 0);
                        if (count < 0) {
                            codec.queueInputBuffer(slot, 0, 0, 0, MediaCodec.BUFFER_FLAG_END_OF_STREAM);
                            inputEnded = true;
                        } else {
                            codec.queueInputBuffer(slot, 0, count, extractor.getSampleTime(), 0);
                            extractor.advance();
                        }
                    }
                }
                int slot = codec.dequeueOutputBuffer(info, 3000);
                if (slot == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                    MediaFormat out = codec.getOutputFormat();
                    if (out.containsKey(MediaFormat.KEY_PCM_ENCODING) &&
                            out.getInteger(MediaFormat.KEY_PCM_ENCODING) != AudioFormat.ENCODING_PCM_16BIT) return null;
                    rate = out.getInteger(MediaFormat.KEY_SAMPLE_RATE);
                    channels = out.getInteger(MediaFormat.KEY_CHANNEL_COUNT);
                } else if (slot >= 0) {
                    try {
                        if (pcm.size() + info.size > MAX_PCM_BYTES) return null;
                        if (info.size > 0) {
                            ByteBuffer data = codec.getOutputBuffer(slot);
                            if (data == null) return null;
                            data.position(info.offset);
                            data.limit(info.offset + info.size);
                            byte[] block = new byte[info.size];
                            data.get(block);
                            pcm.write(block, 0, block.length);
                        }
                    } finally {
                        codec.releaseOutputBuffer(slot, false);
                    }
                    if ((info.flags & MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0) {
                        return PracticeReplayLevel.boostToWav(pcm.toByteArray(), rate, channels);
                    }
                }
            }
            return null; // Do not play a clipped copy after reaching the deadline.
        } finally {
            if (codec != null) codec.release();
            extractor.release();
        }
    }
}
