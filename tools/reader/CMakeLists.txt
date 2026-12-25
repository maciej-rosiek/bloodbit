cmake_minimum_required(VERSION 3.24)
project(bloodbit_read C CXX)
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_C_STANDARD 11)
if(NOT CMAKE_BUILD_TYPE)
    set(CMAKE_BUILD_TYPE Release)
endif()
set(LIBS "${CMAKE_CURRENT_SOURCE_DIR}/libs" CACHE PATH "The folder with the sources of the libraries")
if(MSVC)
    set(CMAKE_RUNTIME_OUTPUT_DIRECTORY_RELEASE "${CMAKE_BINARY_DIR}")
    add_compile_definitions(_CRT_SECURE_NO_WARNINGS NOMINMAX)
    add_compile_options(/bigobj /utf-8)
    add_compile_definitions(__SAFEC_EDITOR=1) # no words of Clang in the headers of tinyexr
endif()

option(CHECKED "With the sanitizers for addresses and bounds" OFF)
if(CHECKED)
    add_compile_options(-fsanitize=address,bounds -fno-sanitize-recover=bounds -g1)
    add_link_options(-fsanitize=address,bounds)
endif()

set(D "${LIBS}/draco/src/draco")
file(GLOB_RECURSE DRACO "${D}/attributes/*.cc" "${D}/compression/*.cc" "${D}/core/*.cc")
list(FILTER DRACO EXCLUDE REGEX "(encod|test|cycle_timer|draco_compression_options)[^/]*$")
list(APPEND DRACO "${D}/mesh/corner_table.cc" "${D}/mesh/mesh.cc" "${D}/mesh/mesh_attribute_corner_table.cc" "${D}/mesh/mesh_misc_functions.cc" "${D}/metadata/geometry_metadata.cc" "${D}/metadata/metadata.cc" "${D}/metadata/metadata_decoder.cc" "${D}/point_cloud/point_cloud.cc")
foreach(FEATURE POINT_CLOUD_COMPRESSION MESH_COMPRESSION NORMAL_ENCODING STANDARD_EDGEBREAKER PREDICTIVE_EDGEBREAKER BACKWARDS_COMPATIBILITY ATTRIBUTE_INDICES_DEDUPLICATION ATTRIBUTE_VALUES_DEDUPLICATION)
    string(APPEND FEATURES "#define DRACO_${FEATURE}_SUPPORTED\n")
endforeach()
file(WRITE "${CMAKE_CURRENT_BINARY_DIR}/made/draco/draco_features.h" "#pragma once\n${FEATURES}")

file(GLOB WEBP "${LIBS}/libwebp/src/dec/*.c" "${LIBS}/libwebp/src/dsp/*.c" "${LIBS}/libwebp/src/utils/*.c")
file(GLOB VORBIS "${LIBS}/vorbis/lib/*.c")
list(FILTER VORBIS EXCLUDE REGEX "(misc|psytune|tone|barkmel|vorbisfile)\\.c$")
file(GLOB EXR "${LIBS}/tinyexr/src/*.c")
list(FILTER EXR EXCLUDE REGEX "(cuda|_vk).*\\.c$")
if(MSVC) # it knows no blocks that have a value
    set(SAFE "${LIBS}/tinyexr/src/safec.h")
    file(READ "${SAFE}" SAFE_TEXT)
    string(REPLACE "#define _Take(lv) ({ __typeof__(lv) __safec_t = (lv); (lv) = 0; __safec_t; })" "static __inline void *taken_from(void **from) { void *it = *from; *from = 0; return it; }\n#define _Take(lv) taken_from((void **)&(lv))" SAFE_TEXT "${SAFE_TEXT}")
    file(WRITE "${SAFE}" "${SAFE_TEXT}")
    set_source_files_properties("${LIBS}/tinyexr/src/exr_thread.c" PROPERTIES COMPILE_DEFINITIONS _Atomic=volatile)
endif()
if(CHECKED)
    set_source_files_properties("${LIBS}/vorbis/lib/psy.c" PROPERTIES COMPILE_OPTIONS -fno-sanitize=bounds) # it reads one number of the next row, and takes 0 times of it
endif()
add_library(libs STATIC ${DRACO} ${WEBP} ${VORBIS} ${EXR}
    "${LIBS}/tinyexr/deps/zstd/tinyexr_zstd.c"
    "${LIBS}/ogg/src/bitwise.c" "${LIBS}/ogg/src/framing.c"
    "${LIBS}/ufbx/ufbx.c" "${LIBS}/miniz/miniz.c" "${LIBS}/miniz/miniz_tdef.c" "${LIBS}/miniz/miniz_tinfl.c" "${LIBS}/miniz/miniz_zip.c"
    "${LIBS}/meshoptimizer/src/vertexcodec.cpp" "${LIBS}/meshoptimizer/src/vertexfilter.cpp" "${LIBS}/meshoptimizer/src/indexcodec.cpp" "${LIBS}/meshoptimizer/src/allocator.cpp"
    "${LIBS}/basisu/transcoder/basisu_transcoder.cpp" "${LIBS}/basisu/zstd/zstddeclib.c")
file(WRITE "${CMAKE_CURRENT_BINARY_DIR}/made/ogg/config_types.h" "#pragma once\n#include <stdint.h>\ntypedef int16_t ogg_int16_t;\ntypedef uint16_t ogg_uint16_t;\ntypedef int32_t ogg_int32_t;\ntypedef uint32_t ogg_uint32_t;\ntypedef int64_t ogg_int64_t;\ntypedef uint64_t ogg_uint64_t;\n")
file(WRITE "${CMAKE_CURRENT_BINARY_DIR}/made/miniz_export.h" "#pragma once\n#define MINIZ_EXPORT\n")
target_include_directories(libs PUBLIC "${CMAKE_CURRENT_BINARY_DIR}/made" "${LIBS}/draco/src" "${LIBS}/cgltf" "${LIBS}/ufbx" "${LIBS}/miniz" "${LIBS}/meshoptimizer/src" "${LIBS}/stb" "${LIBS}/dr_libs" "${LIBS}/bcdec"
    "${LIBS}/basisu/transcoder" "${LIBS}/basisu/zstd" "${LIBS}/libwebp" "${LIBS}/libwebp/src" "${LIBS}/ogg/include" "${LIBS}/vorbis/include" "${LIBS}/tinyexr/include"
    PRIVATE "${LIBS}/vorbis/lib" "${LIBS}/tinyexr/src" "${LIBS}/tinyexr/deps/zstd" "${LIBS}/tinyexr/deps/math")
target_compile_definitions(libs PUBLIC BASISD_SUPPORT_KTX2_ZSTD=1)

add_library(readers STATIC task.cpp raw.cpp gltf.cpp fbx.cpp loose.cpp picture.cpp sound.cpp font.cpp unpack.cpp)
target_link_libraries(readers PUBLIC libs)
if(NOT MSVC)
    target_link_libraries(readers PUBLIC m)
endif()
add_executable(bloodbit-read main.cpp)
target_link_libraries(bloodbit-read PRIVATE readers)
if(UNIX)
    add_executable(bloodbit-break broken.cpp)
    target_link_libraries(bloodbit-break PRIVATE readers)
endif()
