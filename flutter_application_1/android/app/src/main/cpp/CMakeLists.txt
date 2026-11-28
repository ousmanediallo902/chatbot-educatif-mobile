cmake_minimum_required(VERSION 3.22.1)
project(llama_bridge)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_FLAGS "${CMAKE_CXX_FLAGS} -O2")

set(BUILD_SHARED_LIBS         OFF CACHE BOOL "" FORCE)
set(LLAMA_BUILD_TESTS         OFF CACHE BOOL "" FORCE)
set(LLAMA_BUILD_EXAMPLES      OFF CACHE BOOL "" FORCE)
set(LLAMA_BUILD_SERVER        OFF CACHE BOOL "" FORCE)
set(LLAMA_CURL                OFF CACHE BOOL "" FORCE)
set(GGML_CUDA                 OFF CACHE BOOL "" FORCE)
set(GGML_METAL                OFF CACHE BOOL "" FORCE)
set(GGML_VULKAN               OFF CACHE BOOL "" FORCE)
set(GGML_OPENCL               OFF CACHE BOOL "" FORCE)
set(GGML_BLAS                 OFF CACHE BOOL "" FORCE)
set(GGML_HIP                  OFF CACHE BOOL "" FORCE)
set(GGML_SYCL                 OFF CACHE BOOL "" FORCE)
set(GGML_OPENMP               OFF CACHE BOOL "" FORCE)
set(GGML_LLAMAFILE            OFF CACHE BOOL "" FORCE)

if(ANDROID_ABI STREQUAL "arm64-v8a")
    set(GGML_CPU_AARCH64      ON  CACHE BOOL "" FORCE)
endif()

add_subdirectory(llama.cpp)

add_library(llama_bridge SHARED
        llama_bridge_simple.cpp
)

find_library(log-lib log)

target_include_directories(llama_bridge PRIVATE
        llama.cpp/include
        llama.cpp/ggml/include
)

target_link_libraries(llama_bridge
        llama
        ${log-lib}
)
