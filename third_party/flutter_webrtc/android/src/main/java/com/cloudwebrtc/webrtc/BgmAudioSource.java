package com.cloudwebrtc.webrtc;

import android.media.AudioFormat;
import android.media.MediaCodec;
import android.media.MediaExtractor;
import android.media.MediaFormat;
import android.util.Log;

import java.nio.ByteBuffer;
import java.nio.ByteOrder;

/**
 * DaiDai独自のパッチ（2026-12-03、通話のBGMのAndroid版の先行検証）。端末内の曲を
 * {@link MediaExtractor}と{@link MediaCodec}で48kHzのモノラルPCMへデコードし、
 * マイクの録音バッファ（{@link ScreenAudioMixerCallback}）へ送信前に加算する。
 * 画面共有の音声の仕組み（{@link ScreenAudioMixer}）と同じ経路で、別の音声トラックは増やさない。
 *
 * 再生の位置・音量・一時停止は、このクラスが持つ。録音の呼び出しは約10msごとに来るため、
 * デコードは別のスレッドで進め、リングバッファが満ちたら待つ（曲は捨てない）。
 */
public final class BgmAudioSource {
  private static final String TAG = "BgmAudioSource";

  public static final BgmAudioSource INSTANCE = new BgmAudioSource();

  private static final int OUT_RATE = 48000;

  /** デコード済みの48kHz・モノラルのPCM（約2秒）。 */
  private final short[] ring = new short[OUT_RATE * 2];
  private int ringRead = 0;
  private int ringWrite = 0;
  private int ringCount = 0;

  private Thread decoder;
  private volatile boolean stopRequested = false;
  private volatile boolean decodeFinished = true;
  private volatile boolean paused = false;
  private volatile float gain = 0.5f;
  private volatile long mixedFrames = 0;
  private volatile long underruns = 0;

  private double phase = 0;
  private int lastPlay = 0;

  private BgmAudioSource() {}

  /** 曲を最初から流す。前の曲は止める。 */
  public static boolean start(String path) {
    return INSTANCE.startInternal(path);
  }

  public static void stop() {
    INSTANCE.stopInternal();
  }

  public static void setPaused(boolean paused) {
    INSTANCE.paused = paused;
  }

  public static void setGain(float gain) {
    INSTANCE.gain = Math.max(0f, Math.min(1f, gain));
  }

  /** 曲を流している最中か（一時停止中も含む）。 */
  public static boolean isActive() {
    return INSTANCE.isActiveInternal();
  }

  private synchronized boolean isActiveInternal() {
    return decoder != null && (!decodeFinished || ringCount > 0);
  }

  private synchronized boolean startInternal(String path) {
    stopInternal();
    stopRequested = false;
    decodeFinished = false;
    paused = false;
    mixedFrames = 0;
    underruns = 0;
    phase = 0;
    lastPlay = 0;
    synchronized (ring) {
      ringRead = ringWrite = ringCount = 0;
    }
    final Thread t = new Thread(() -> decodeLoop(path), "BgmAudioSourceDecoder");
    decoder = t;
    t.start();
    return true;
  }

  private synchronized void stopInternal() {
    stopRequested = true;
    Thread t = decoder;
    decoder = null;
    if (t != null) {
      t.interrupt();
      try {
        t.join(500);
      } catch (InterruptedException ignored) {
      }
    }
    decodeFinished = true;
    synchronized (ring) {
      ringRead = ringWrite = ringCount = 0;
    }
  }

  private void decodeLoop(String path) {
    MediaExtractor extractor = new MediaExtractor();
    MediaCodec codec = null;
    try {
      extractor.setDataSource(path);
      int trackIndex = -1;
      MediaFormat format = null;
      for (int i = 0; i < extractor.getTrackCount(); i++) {
        MediaFormat f = extractor.getTrackFormat(i);
        String mime = f.getString(MediaFormat.KEY_MIME);
        if (mime != null && mime.startsWith("audio/")) {
          trackIndex = i;
          format = f;
          break;
        }
      }
      if (trackIndex < 0) {
        Log.w(TAG, "no audio track: " + path);
        return;
      }
      extractor.selectTrack(trackIndex);
      String mime = format.getString(MediaFormat.KEY_MIME);
      codec = MediaCodec.createDecoderByType(mime);
      codec.configure(format, null, null, 0);
      codec.start();
      Log.i(TAG, "decoding " + mime + " " + format);

      int srcRate = format.getInteger(MediaFormat.KEY_SAMPLE_RATE);
      int srcChannels = format.getInteger(MediaFormat.KEY_CHANNEL_COUNT);
      boolean srcFloat = false;

      MediaCodec.BufferInfo info = new MediaCodec.BufferInfo();
      boolean inputDone = false;
      boolean outputDone = false;
      // 再サンプルの状態: 次に出す位置（今のチャンクの先頭からの小数の添字）と、前のチャンクの最後の1サンプル。
      double pos = 0;
      float prev = 0;
      double step = (double) srcRate / OUT_RATE;
      float[] mono = new float[0];

      while (!outputDone && !stopRequested) {
        if (!inputDone) {
          int inIndex = codec.dequeueInputBuffer(10_000);
          if (inIndex >= 0) {
            ByteBuffer in = codec.getInputBuffer(inIndex);
            int size = extractor.readSampleData(in, 0);
            if (size < 0) {
              codec.queueInputBuffer(inIndex, 0, 0, 0, MediaCodec.BUFFER_FLAG_END_OF_STREAM);
              inputDone = true;
            } else {
              codec.queueInputBuffer(inIndex, 0, size, extractor.getSampleTime(), 0);
              extractor.advance();
            }
          }
        }
        int outIndex = codec.dequeueOutputBuffer(info, 10_000);
        if (outIndex == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
          MediaFormat of = codec.getOutputFormat();
          srcRate = of.getInteger(MediaFormat.KEY_SAMPLE_RATE);
          srcChannels = of.getInteger(MediaFormat.KEY_CHANNEL_COUNT);
          srcFloat =
              of.containsKey(MediaFormat.KEY_PCM_ENCODING)
                  && of.getInteger(MediaFormat.KEY_PCM_ENCODING) == AudioFormat.ENCODING_PCM_FLOAT;
          step = (double) srcRate / OUT_RATE;
          Log.i(TAG, "output format " + of);
        } else if (outIndex >= 0) {
          if (info.size > 0) {
            ByteBuffer out = codec.getOutputBuffer(outIndex);
            out.position(info.offset);
            out.limit(info.offset + info.size);
            out.order(ByteOrder.nativeOrder());
            int ch = Math.max(1, srcChannels);
            int frames;
            if (srcFloat) {
              java.nio.FloatBuffer fb = out.asFloatBuffer();
              frames = fb.remaining() / ch;
              if (mono.length < frames) mono = new float[frames];
              for (int f = 0; f < frames; f++) {
                float sum = 0;
                for (int c = 0; c < ch; c++) sum += fb.get();
                mono[f] = sum / ch * 32768f;
              }
            } else {
              java.nio.ShortBuffer sb = out.asShortBuffer();
              frames = sb.remaining() / ch;
              if (mono.length < frames) mono = new float[frames];
              for (int f = 0; f < frames; f++) {
                float sum = 0;
                for (int c = 0; c < ch; c++) sum += sb.get();
                mono[f] = sum / ch;
              }
            }
            // 線形補間で48kHzへ。
            while (pos < frames - 1) {
              int i0 = (int) Math.floor(pos);
              float frac = (float) (pos - i0);
              float a = i0 < 0 ? prev : mono[i0];
              float b = mono[i0 + 1];
              if (!put((short) Math.round(a + (b - a) * frac))) return;
              pos += step;
            }
            pos -= frames;
            if (frames > 0) prev = mono[frames - 1];
          }
          codec.releaseOutputBuffer(outIndex, false);
          if ((info.flags & MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0) outputDone = true;
        }
      }
      Log.i(TAG, "decode finished (stop=" + stopRequested + ")");
    } catch (Throwable e) {
      Log.w(TAG, "decode failed: " + e);
    } finally {
      try {
        if (codec != null) {
          codec.stop();
          codec.release();
        }
      } catch (Throwable ignored) {
      }
      try {
        extractor.release();
      } catch (Throwable ignored) {
      }
      decodeFinished = true;
    }
  }

  /** リングへ1サンプル足す。満ちている間は待つ。止められたらfalse。 */
  private boolean put(short s) {
    while (!stopRequested) {
      synchronized (ring) {
        if (ringCount < ring.length) {
          ring[ringWrite] = s;
          ringWrite = (ringWrite + 1) % ring.length;
          ringCount++;
          return true;
        }
      }
      try {
        Thread.sleep(5);
      } catch (InterruptedException e) {
        return false;
      }
    }
    return false;
  }

  /** マイクの録音バッファへ曲を混ぜる（{@link ScreenAudioMixerCallback}から呼ぶ）。 */
  void mixInto(ByteBuffer buffer, int audioFormat, int channelCount, int sampleRate, int bytesRead) {
    if (decoder == null || paused) return;
    if (audioFormat != AudioFormat.ENCODING_PCM_16BIT || sampleRate <= 0) return;
    int channels = Math.max(1, channelCount);
    int frames = bytesRead / 2 / channels;
    double step = (double) OUT_RATE / sampleRate;
    float g = gain;
    ByteOrder order = buffer.order();
    buffer.order(ByteOrder.LITTLE_ENDIAN);
    try {
      synchronized (ring) {
        for (int f = 0; f < frames; f++) {
          int pull = (int) (phase + step) - (int) phase;
          phase += step;
          if (phase > 1e9) phase = 0;
          for (int i = 0; i < pull; i++) {
            if (ringCount > 0) {
              lastPlay = ring[ringRead];
              ringRead = (ringRead + 1) % ring.length;
              ringCount--;
            } else {
              lastPlay = 0;
              if (!decodeFinished) underruns++;
            }
          }
          int play = Math.round(lastPlay * g);
          for (int c = 0; c < channels; c++) {
            int idx = (f * channels + c) * 2;
            int mixed = buffer.getShort(idx) + play;
            if (mixed > Short.MAX_VALUE) mixed = Short.MAX_VALUE;
            if (mixed < Short.MIN_VALUE) mixed = Short.MIN_VALUE;
            buffer.putShort(idx, (short) mixed);
          }
        }
      }
      long before = mixedFrames;
      mixedFrames += frames;
      // 検証用: 約5秒ごとに、録音側の条件と取りこぼしを出す。
      if (before / (sampleRate * 5L) != mixedFrames / (sampleRate * 5L)) {
        Log.i(
            TAG,
            "mix rate="
                + sampleRate
                + " ch="
                + channels
                + " frames="
                + mixedFrames
                + " underruns="
                + underruns);
      }
    } finally {
      buffer.order(order);
    }
  }
}
