cmake_minimum_required(VERSION 3.16)
project(stream_mux LANGUAGES CXX)

add_library(stream_mux SHARED stream_mux.cpp)
target_compile_features(stream_mux PRIVATE cxx_std_17)
target_link_libraries(stream_mux PRIVATE ace_napi.z native_media_avsource
    native_media_avdemuxer native_media_avmuxer native_media_core native_media_codecbase)
