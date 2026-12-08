cmake_minimum_required(VERSION 3.16)
project(hushu VERSION 8.0.0 LANGUAGES C CXX)

# Hushu v8 production core. Clean-room C++17. No GPL code.
# Built and tested on Linux (portable FFT backend). The Accelerate/vDSP
# backend compiles only on Apple platforms and is NOT built or tested here.

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
if(NOT CMAKE_BUILD_TYPE)
  set(CMAKE_BUILD_TYPE Release)
endif()
set(CMAKE_CXX_FLAGS_RELEASE "-O3")

option(HUSHU_BUILD_TESTS "Build unit tests" ON)
option(HUSHU_BUILD_TOOLS "Build tools (hushu_export)" ON)

# FFT/vector backend. Default: Accelerate/vDSP on Apple, portable elsewhere.
option(HUSHU_USE_ACCELERATE "Use Accelerate/vDSP for FFT and vector math" ${APPLE})

add_library(hushu SHARED
  src/dsp/fft.cpp
  src/dsp/filters.cpp
  src/dsp/stft.cpp
  src/dsp/wav.cpp
  src/dsp/spectral.cpp
  src/core/chain.cpp
  src/core/registry.cpp
  src/core/api.cpp
  src/stages/hit_detect.cpp
  src/stages/transient_restore_hd.cpp
  src/stages/v7_stage.cpp
)
target_include_directories(hushu PUBLIC include PRIVATE src)
if(HUSHU_USE_ACCELERATE)
  target_compile_definitions(hushu PRIVATE HUSHU_USE_VDSP=1)
  target_link_libraries(hushu PRIVATE "-framework Accelerate")
endif()
set_target_properties(hushu PROPERTIES OUTPUT_NAME hushu)

if(HUSHU_BUILD_TOOLS)
  add_executable(hushu_export tools/hushu_export.cpp)
  target_include_directories(hushu_export PRIVATE src include)
  target_link_libraries(hushu_export PRIVATE hushu)
endif()

if(HUSHU_BUILD_TESTS)
  enable_testing()
  foreach(t test_fft test_filters test_wav test_chain test_detector test_noalloc test_ref_alignment test_tr_pre_limit test_nonfinite test_block_carry test_schedule_invariance)
    add_executable(${t} tests/cpp/${t}.cpp)
    target_include_directories(${t} PRIVATE src include)
    target_link_libraries(${t} PRIVATE hushu)
    add_test(NAME ${t} COMMAND ${t})
  endforeach()

  # gorav wrapper test (1ns-57): one binary, two ctest cases.
  add_executable(test_gorav_wrapper tests/cpp/test_gorav_wrapper.cpp)
  target_include_directories(test_gorav_wrapper PRIVATE src include)
  target_link_libraries(test_gorav_wrapper PRIVATE hushu)
  add_test(NAME test_gorav_wrapper_create COMMAND test_gorav_wrapper create)
  add_test(NAME test_gorav_wrapper_process COMMAND test_gorav_wrapper process)
endif()

# Behaviour probes (1ns-55/1ns-56): print findings, always exit 0, not in ctest.
option(HUSHU_BUILD_PROBES "Build behaviour probes" OFF)
if(HUSHU_BUILD_PROBES)
  add_executable(probe_tr_alignment tests/cpp/probe_tr_alignment.cpp)
  target_include_directories(probe_tr_alignment PRIVATE src include)
  target_link_libraries(probe_tr_alignment PRIVATE hushu)
endif()
