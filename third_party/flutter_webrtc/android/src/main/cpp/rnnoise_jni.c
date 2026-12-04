#include <jni.h>
#include <stdlib.h>
#include "rnnoise.h"

/* DaiDai独自のパッチ: RnnoiseProcessor（Java）から使う窓口。1枠は480サンプル（48kHz・10ms）。
 * 入出力は、16bit整数と同じ大きさのfloat（正規化しない）。 */

JNIEXPORT jlong JNICALL
Java_com_cloudwebrtc_webrtc_RnnoiseProcessor_nativeCreate(JNIEnv *env, jclass clazz) {
  return (jlong)(intptr_t)rnnoise_create(NULL);
}

JNIEXPORT void JNICALL
Java_com_cloudwebrtc_webrtc_RnnoiseProcessor_nativeDestroy(JNIEnv *env, jclass clazz, jlong handle) {
  if (handle != 0) rnnoise_destroy((DenoiseState *)(intptr_t)handle);
}

JNIEXPORT jfloat JNICALL
Java_com_cloudwebrtc_webrtc_RnnoiseProcessor_nativeProcess(
    JNIEnv *env, jclass clazz, jlong handle, jfloatArray in, jfloatArray out) {
  jfloat *src = (*env)->GetFloatArrayElements(env, in, NULL);
  jfloat *dst = (*env)->GetFloatArrayElements(env, out, NULL);
  float vad = rnnoise_process_frame((DenoiseState *)(intptr_t)handle, dst, src);
  (*env)->ReleaseFloatArrayElements(env, in, src, JNI_ABORT);
  (*env)->ReleaseFloatArrayElements(env, out, dst, 0);
  return vad;
}
