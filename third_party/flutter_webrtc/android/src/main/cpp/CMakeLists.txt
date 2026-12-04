cmake_minimum_required(VERSION 3.18)
project(daidai_rnnoise C)

# DaiDai独自のパッチ（2026-12-04）: 通話のマイクのノイズ除去（RNNoise v0.1.1、Webと同じ系統）。
# 重みの定数（rnn_data.c）を含め、約0.4MB。
set(RN ${CMAKE_CURRENT_SOURCE_DIR}/rnnoise)

add_library(daidai_rnnoise SHARED
    rnnoise_jni.c
    ${RN}/src/denoise.c
    ${RN}/src/rnn.c
    ${RN}/src/rnn_data.c
    ${RN}/src/rnn_reader.c
    ${RN}/src/pitch.c
    ${RN}/src/kiss_fft.c
    ${RN}/src/celt_lpc.c)

target_include_directories(daidai_rnnoise PRIVATE ${RN}/include ${RN}/src)
target_compile_options(daidai_rnnoise PRIVATE -O3 -w)
target_link_libraries(daidai_rnnoise log m)
