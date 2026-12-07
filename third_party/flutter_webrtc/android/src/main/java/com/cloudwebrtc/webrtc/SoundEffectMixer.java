package com.cloudwebrtc.webrtc;

import android.media.AudioAttributes;
import android.media.AudioFormat;
import android.media.AudioTrack;
import android.media.MediaCodec;
import android.media.MediaExtractor;
import android.media.MediaFormat;
import android.os.Handler;
import android.os.Looper;
import android.util.Log;

import com.cloudwebrtc.webrtc.audio.AudioProcessingAdapter;
import com.cloudwebrtc.webrtc.audio.AudioProcessingController;

import java.io.File;
import java.io.FileOutputStream;
import java.io.IOException;
import java.nio.ByteBuffer;
import java.nio.ByteOrder;
import java.nio.FloatBuffer;
import java.util.Arrays;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.CopyOnWriteArrayList;

/**
 * DaiDai独自のパッチ（2026-12-07、通話のサウンドボードのAndroid版）。短い効果音を、WebRTCの
 * 音声処理（エコーの除去・ノイズ抑制・音量の自動調整）が終わった後の送信音声へ足す。
 * Web版が、処理の済んだマイクの音に混ぜるのと同じ位置。自分の端末では{@link AudioTrack}で鳴らす。
 *
 * <p>差し込み口（{@code capturePostProcessing}）が渡すのは、約10msぶんのfloatのPCMで、値の幅は
 * 16bitと同じ（±32768）。
 */
public final class SoundEffectMixer implements AudioProcessingAdapter.ExternalAudioFrameProcessing {
  private static final String TAG = "SoundEffectMixer";
  private static final int RATE = 48000;

  /** 読み込む長さの上限（3分）。メモリを使い切らないようにする。 */
  private static final int MAX_SAMPLES = RATE * 180;

  private static final int CACHE_SIZE = 16;

  private static final SoundEffectMixer INSTANCE = new SoundEffectMixer();

  private static final class Voice {
    final short[] pcm;
    final float gain;
    double position;

    Voice(short[] pcm, float gain) {
      this.pcm = pcm;
      this.gain = gain;
    }
  }

  private final List<Voice> voices = new CopyOnWriteArrayList<>();
  private final List<AudioTrack> localTracks = new CopyOnWriteArrayList<>();
  private final Map<String, short[]> cache =
      new LinkedHashMap<String, short[]>(CACHE_SIZE, 0.75f, true) {
        @Override
        protected boolean removeEldestEntry(Map.Entry<String, short[]> eldest) {
          return size() > CACHE_SIZE;
        }
      };

  private volatile float volume = 0.5f;
  private volatile boolean micMuted = false;
  private AudioProcessingAdapter installedOn;
  private boolean formatLogged = false;

  private SoundEffectMixer() {}

  /** 差し込み口へつなぐ。通話の部品が作り直されていれば、新しい方へつなぎ直す。 */
  private synchronized boolean install() {
    FlutterWebRTCPlugin plugin = FlutterWebRTCPlugin.sharedSingleton;
    if (plugin == null) return false;
    AudioProcessingController controller = plugin.getAudioProcessingController();
    if (controller == null) return false;
    AudioProcessingAdapter adapter = controller.capturePostProcessing;
    if (installedOn != adapter) {
      adapter.addProcessor(this);
      installedOn = adapter;
      formatLogged = false;
    }
    return true;
  }

  /**
   * 効果音を読み込んで鳴らす。読み込みに時間が掛かるので、メインスレッド以外で呼ぶ。
   *
   * @return 鳴る長さ（ミリ秒）。鳴らせなければ-1。
   */
  public static long play(String key, byte[] bytes, float gain, File cacheDir) {
    if (!INSTANCE.install()) return -1;
    short[] pcm = INSTANCE.load(key, bytes, cacheDir);
    if (pcm == null || pcm.length == 0) return -1;
    float g = clamp01(gain);
    INSTANCE.voices.add(new Voice(pcm, g));
    INSTANCE.playLocally(pcm, g * INSTANCE.volume);
    return pcm.length * 1000L / RATE;
  }

  public static void setVolume(float value) {
    INSTANCE.volume = clamp01(value);
  }

  /** 送信する声だけを無音にする（効果音は送る）。つなげなければfalse。 */
  public static boolean setMicMuted(boolean muted) {
    if (muted && !INSTANCE.install()) return false;
    INSTANCE.micMuted = muted;
    return true;
  }

  /** 鳴っている音を全て止める。声の無音化は変えない。 */
  public static void stopAll() {
    INSTANCE.voices.clear();
    for (AudioTrack track : INSTANCE.localTracks) INSTANCE.release(track);
  }

  private static float clamp01(float value) {
    return Math.max(0f, Math.min(1f, value));
  }

  @Override
  public void initialize(int sampleRateHz, int numChannels) {
    Log.i(TAG, "initialize rate=" + sampleRateHz + " channels=" + numChannels);
  }

  @Override
  public void reset(int newRate) {
    Log.i(TAG, "reset rate=" + newRate);
  }

  @Override
  public void process(int numBands, int numFrames, ByteBuffer buffer) {
    FloatBuffer samples = buffer.duplicate().order(ByteOrder.nativeOrder()).asFloatBuffer();
    int frames = Math.min(numFrames, samples.limit());
    if (frames <= 0) return;
    if (!formatLogged) {
      formatLogged = true;
      float peak = 0;
      for (int i = 0; i < frames; i++) peak = Math.max(peak, Math.abs(samples.get(i)));
      Log.i(
          TAG,
          "format bands=" + numBands + " frames=" + numFrames + " capacity=" + buffer.capacity()
              + " micPeak=" + peak);
    }
    if (micMuted) {
      for (int i = 0; i < samples.limit(); i++) samples.put(i, 0f);
    }
    if (voices.isEmpty()) return;
    // 1回で約10msなので、周波数はフレーム数の100倍。
    double step = (double) RATE / (frames * 100);
    float master = volume;
    for (Voice voice : voices) {
      float gain = voice.gain * master;
      for (int i = 0; i < frames; i++) {
        int index = (int) voice.position;
        if (index >= voice.pcm.length) break;
        float mixed = samples.get(i) + voice.pcm[index] * gain;
        samples.put(i, Math.max(-32768f, Math.min(32767f, mixed)));
        voice.position += step;
      }
      if (voice.position >= voice.pcm.length) voices.remove(voice);
    }
  }

  private void playLocally(short[] pcm, float level) {
    try {
      AudioTrack track =
          new AudioTrack.Builder()
              .setAudioAttributes(
                  new AudioAttributes.Builder()
                      .setUsage(AudioAttributes.USAGE_VOICE_COMMUNICATION)
                      .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                      .build())
              .setAudioFormat(
                  new AudioFormat.Builder()
                      .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                      .setSampleRate(RATE)
                      .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                      .build())
              .setTransferMode(AudioTrack.MODE_STATIC)
              .setBufferSizeInBytes(pcm.length * 2)
              .build();
      track.write(pcm, 0, pcm.length);
      track.setVolume(level);
      localTracks.add(track);
      track.play();
      new Handler(Looper.getMainLooper())
          .postDelayed(() -> release(track), pcm.length * 1000L / RATE + 300);
    } catch (RuntimeException e) {
      Log.w(TAG, "local playback failed: " + e);
    }
  }

  private void release(AudioTrack track) {
    if (!localTracks.remove(track)) return;
    try {
      track.stop();
    } catch (RuntimeException ignored) {
    }
    track.release();
  }

  private short[] load(String key, byte[] bytes, File cacheDir) {
    synchronized (cache) {
      short[] hit = cache.get(key);
      if (hit != null) return hit;
    }
    File file = null;
    try {
      file = File.createTempFile("soundeffect", null, cacheDir);
      try (FileOutputStream out = new FileOutputStream(file)) {
        out.write(bytes);
      }
      short[] pcm = decode(file.getAbsolutePath());
      synchronized (cache) {
        cache.put(key, pcm);
      }
      return pcm;
    } catch (IOException | RuntimeException e) {
      Log.w(TAG, "decode failed: " + e);
      return null;
    } finally {
      if (file != null && !file.delete()) file.deleteOnExit();
    }
  }

  /** 音のファイル全体を、48kHz・モノラル・16bitへ読み込む。 */
  private static short[] decode(String path) throws IOException {
    MediaExtractor extractor = new MediaExtractor();
    MediaCodec codec = null;
    try {
      extractor.setDataSource(path);
      MediaFormat format = null;
      for (int i = 0; i < extractor.getTrackCount(); i++) {
        MediaFormat f = extractor.getTrackFormat(i);
        String mime = f.getString(MediaFormat.KEY_MIME);
        if (mime != null && mime.startsWith("audio/")) {
          extractor.selectTrack(i);
          format = f;
          break;
        }
      }
      if (format == null) throw new IOException("no audio track");
      codec = MediaCodec.createDecoderByType(format.getString(MediaFormat.KEY_MIME));
      codec.configure(format, null, null, 0);
      codec.start();

      int rate = format.getInteger(MediaFormat.KEY_SAMPLE_RATE);
      int channels = format.getInteger(MediaFormat.KEY_CHANNEL_COUNT);
      boolean isFloat = false;
      short[] mono = new short[RATE];
      int count = 0;

      MediaCodec.BufferInfo info = new MediaCodec.BufferInfo();
      boolean inputDone = false;
      long deadline = System.currentTimeMillis() + 10_000;
      while (count < MAX_SAMPLES) {
        if (System.currentTimeMillis() > deadline) throw new IOException("decode timeout");
        if (!inputDone) {
          int in = codec.dequeueInputBuffer(10_000);
          if (in >= 0) {
            int size = extractor.readSampleData(codec.getInputBuffer(in), 0);
            if (size < 0) {
              codec.queueInputBuffer(in, 0, 0, 0, MediaCodec.BUFFER_FLAG_END_OF_STREAM);
              inputDone = true;
            } else {
              codec.queueInputBuffer(in, 0, size, extractor.getSampleTime(), 0);
              extractor.advance();
            }
          }
        }
        int out = codec.dequeueOutputBuffer(info, 10_000);
        if (out == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
          MediaFormat changed = codec.getOutputFormat();
          rate = changed.getInteger(MediaFormat.KEY_SAMPLE_RATE);
          channels = changed.getInteger(MediaFormat.KEY_CHANNEL_COUNT);
          isFloat =
              changed.containsKey(MediaFormat.KEY_PCM_ENCODING)
                  && changed.getInteger(MediaFormat.KEY_PCM_ENCODING)
                      == AudioFormat.ENCODING_PCM_FLOAT;
          continue;
        }
        if (out < 0) continue;
        ByteBuffer data = codec.getOutputBuffer(out);
        data.position(info.offset);
        data.limit(info.offset + info.size);
        data.order(ByteOrder.nativeOrder());
        int ch = Math.max(1, channels);
        int frames = data.remaining() / (isFloat ? 4 : 2) / ch;
        for (int f = 0; f < frames && count < MAX_SAMPLES; f++) {
          float sum = 0;
          for (int c = 0; c < ch; c++) {
            sum += isFloat ? data.getFloat() * 32767f : data.getShort();
          }
          if (count == mono.length) mono = Arrays.copyOf(mono, mono.length * 2);
          mono[count++] = (short) Math.max(-32768f, Math.min(32767f, sum / ch));
        }
        codec.releaseOutputBuffer(out, false);
        if ((info.flags & MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0) break;
      }
      return resample(mono, count, rate);
    } finally {
      if (codec != null) codec.release();
      extractor.release();
    }
  }

  /** 線形補間で48kHzへそろえる。 */
  private static short[] resample(short[] source, int count, int rate) {
    if (rate == RATE || rate <= 0 || count == 0) return Arrays.copyOf(source, count);
    int length = (int) Math.min(MAX_SAMPLES, (long) count * RATE / rate);
    short[] result = new short[length];
    double step = (double) rate / RATE;
    for (int i = 0; i < length; i++) {
      double position = i * step;
      int a = (int) position;
      int b = Math.min(a + 1, count - 1);
      double fraction = position - a;
      result[i] = (short) Math.round(source[a] + (source[b] - source[a]) * fraction);
    }
    return result;
  }
}
