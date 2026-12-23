cmake_minimum_required(VERSION 3.18)
project(tecla_dsp LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

option(TECLA_BUILD_TESTS "Build standalone YIN DSP tests" OFF)

add_library(tecla_dsp SHARED
  src/yin_detector.cpp
)

target_include_directories(tecla_dsp
  PUBLIC
    ${CMAKE_CURRENT_SOURCE_DIR}/include
)

if (UNIX AND NOT APPLE)
  target_link_libraries(tecla_dsp PRIVATE m)
endif()

if (TECLA_BUILD_TESTS)
  add_executable(test_yin tests/test_yin.cpp)
  target_link_libraries(test_yin PRIVATE tecla_dsp)
endif()
