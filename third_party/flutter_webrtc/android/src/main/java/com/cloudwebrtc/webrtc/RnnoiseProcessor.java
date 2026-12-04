package com.cloudwebrtc.webrtc;

import android.media.AudioFormat;
import android.util.Log;

import java.nio.ByteBuffer;
import java.nio.ByteOrder;

/**
 * DaiDai独自のパッチ（2026-12-04）: 通話のマイクのノイズ除去（RNNoise）。マイクの録音バッファ
 * （{@link ScreenAudioMixerCallback}）に、BGMや画面共有の音を足す前に、適用する。
 *
 * RNNoiseは48kHz・モノラル・480サンプルの枠で動く。録音のバッファは約10msごとに来るので、
 * 枠に満たない端数は覚えて、次の呼び出しへ持ち越す（出力は、最大で1枠分だけ遅れる）。
 * 録音のレートが48kHzの整数分の1（16kHzなど）なら、線形補間で48kHzへ上げて処理し、戻す。
 */
public final class RnnoiseProcessor {
  private static final String TAG = "RnnoiseProcessor";
  private static final int FRAME = 480;

  public static final RnnoiseProcessor INSTANCE = new RnnoiseProcessor();

  private static boolean libraryLoaded = false;
  private static boolean libraryFailed = false;

  private volatile boolean enabled = false;
  private long handle = 0;

  // 48kHzの入力の待ち行列と、処理済みの待ち行列（先頭に1枠分の無音を入れて、常に満ちるようにする）。
  private final float[] inQueue = new float[FRAME * 8];
  private int inCount = 0;
  private final float[] outQueue = new float[FRAME * 8];
  private int outCount = 0;
  private final float[] frameIn = new float[FRAME];
  private final float[] frameOut = new float[FRAME];
  private float lastSample = 0f;
  private int framesDone = 0;

  private RnnoiseProcessor() {}

  /** ノイズ除去を入れる・切る。 */
  public static boolean setEnabled(boolean on) {
    return INSTANCE.setEnabledInternal(on);
  }

  public static boolean isEnabled() {
    return INSTANCE.enabled;
  }

  private synchronized boolean setEnabledInternal(boolean on) {
    if (on) {
      if (!ensureLibrary()) return false;
      if (handle == 0) handle = nativeCreate();
      resetQueues();
      enabled = handle != 0;
    } else {
      enabled = false;
      if (handle != 0) {
        nativeDestroy(handle);
        handle = 0;
      }
    }
    return enabled == on;
  }

  private static boolean ensureLibrary() {
    if (libraryLoaded) return true;
    if (libraryFailed) return false;
    try {
      System.loadLibrary("daidai_rnnoise");
      libraryLoaded = true;
    } catch (Throwable e) {
      libraryFailed = true;
      Log.w(TAG, "load failed: " + e);
    }
    return libraryLoaded;
  }

  private void resetQueues() {
    inCount = 0;
    outCount = FRAME; // 先頭の1枠分は無音
    java.util.Arrays.fill(outQueue, 0f);
    lastSample = 0f;
    framesDone = 0;
  }

  /** 録音バッファのマイクの音を、その場で、ノイズ除去した音へ置き換える。 */
  synchronized void process(
      ByteBuffer buffer, int audioFormat, int channelCount, int sampleRate, int bytesRead) {
    if (!enabled || handle == 0) return;
    if (audioFormat != AudioFormat.ENCODING_PCM_16BIT || sampleRate <= 0) return;
    if (48000 % sampleRate != 0) return;
    int up = 48000 / sampleRate;
    int channels = Math.max(1, channelCount);
    int frames = bytesRead / 2 / channels;
    if (frames <= 0 || frames * up > inQueue.length - inCount) {
      // 溜まり過ぎた時は、捨てて作り直す（音が途切れるより、遅れが残るほうが悪い）。
      resetQueues();
      if (frames * up > inQueue.length) return;
    }
    ByteOrder order = buffer.order();
    buffer.order(ByteOrder.LITTLE_ENDIAN);
    try {
      // 1. 取り込み（複数チャンネルは平均してモノラルへ。補間して48kHzへ）。
      for (int f = 0; f < frames; f++) {
        float sum = 0;
        for (int c = 0; c < channels; c++) sum += buffer.getShort((f * channels + c) * 2);
        float cur = sum / channels;
        for (int k = 1; k <= up; k++) {
          inQueue[inCount++] = lastSample + (cur - lastSample) * k / up;
        }
        lastSample = cur;
      }
      // 2. 枠ごとに処理。
      while (inCount >= FRAME && outCount + FRAME <= outQueue.length) {
        System.arraycopy(inQueue, 0, frameIn, 0, FRAME);
        System.arraycopy(inQueue, FRAME, inQueue, 0, inCount - FRAME);
        inCount -= FRAME;
        nativeProcess(handle, frameIn, frameOut);
        System.arraycopy(frameOut, 0, outQueue, outCount, FRAME);
        outCount += FRAME;
        framesDone++;
      }
      // 3. 書き戻し（出力の待ち行列から、必要な数だけ。48kHzから、間引いて戻す）。
      int need = frames * up;
      if (outCount < need) return; // 足りない時は、元の音のまま
      for (int f = 0; f < frames; f++) {
        float acc = 0;
        for (int k = 0; k < up; k++) acc += outQueue[f * up + k];
        int s = Math.round(acc / up);
        if (s > Short.MAX_VALUE) s = Short.MAX_VALUE;
        if (s < Short.MIN_VALUE) s = Short.MIN_VALUE;
        for (int c = 0; c < channels; c++) buffer.putShort((f * channels + c) * 2, (short) s);
      }
      System.arraycopy(outQueue, need, outQueue, 0, outCount - need);
      outCount -= need;
      if (framesDone == 1 || framesDone % 500 == 0) {
        Log.i(TAG, "rate=" + sampleRate + " ch=" + channels + " frames=" + framesDone);
      }
    } finally {
      buffer.order(order);
    }
  }

  private static native long nativeCreate();

  private static native void nativeDestroy(long handle);

  private static native float nativeProcess(long handle, float[] in, float[] out);
}
