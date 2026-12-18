package com.aienglishpractice.stealthvox;

import java.nio.ByteBuffer;
import java.nio.ByteOrder;

final class PracticeReplayLevel {
    private static final double MAX_GAIN = 2.82; // +9 dB maximum.
    private static final double TARGET = 0.14; // speech RMS, about -17 dBFS.
    private static final int PEAK_LIMIT = 23170; // -3 dBFS headroom.
    private PracticeReplayLevel() {}

    static byte[] boostToWav(byte[] pcm, int sampleRate, int channels) {
        if (sampleRate < 8000 || sampleRate > 48000 || channels < 1 || channels > 2 ||
                pcm.length < sampleRate * channels / 5 || pcm.length % (2 * channels) != 0) return null;
        ByteBuffer source = ByteBuffer.wrap(pcm).order(ByteOrder.LITTLE_ENDIAN);
        int peak = 0, speechCount = 0;
        double sum = 0;
        int windowSamples = Math.max(1, sampleRate * channels / 50);
        while (source.remaining() >= 2) {
            double energy = 0;
            int n = 0;
            while (n < windowSamples && source.remaining() >= 2) {
                int s = source.getShort();
                peak = Math.max(peak, Math.abs(s));
                energy += (double) s * s;
                n++;
            }
            // Ignore silent/very quiet windows in the average.
            if (energy / n >= 150.0 * 150.0) {
                sum += energy;
                speechCount += n;
            }
        }
        if (speechCount < sampleRate * channels / 10 || peak == 0) return null;
        double rms = Math.sqrt(sum / speechCount) / 32768.0;
        double gain = Math.min(MAX_GAIN, Math.min(TARGET / rms, (double) PEAK_LIMIT / peak));
        if (gain < 1.12) return null;
        ByteBuffer output = ByteBuffer.allocate(44 + pcm.length).order(ByteOrder.LITTLE_ENDIAN);
        four(output, "RIFF"); output.putInt(36 + pcm.length); four(output, "WAVE");
        four(output, "fmt "); output.putInt(16); output.putShort((short) 1);
        output.putShort((short) channels); output.putInt(sampleRate);
        output.putInt(sampleRate * channels * 2); output.putShort((short) (channels * 2));
        output.putShort((short) 16); four(output, "data"); output.putInt(pcm.length);
        source.rewind();
        while (source.hasRemaining()) output.putShort((short) Math.round(source.getShort() * gain));
        return output.array();
    }

    private static void four(ByteBuffer bytes, String tag) {
        for (int i = 0; i < 4; i++) bytes.put((byte) tag.charAt(i));
    }
}
