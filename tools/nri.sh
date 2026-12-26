#!/bin/sh
# Fetches NRI (NVIDIA Render Interface, MIT) at a fixed version and builds it for Vulkan into packages/gpu/vendor/nri, on Linux and macOS.
# DLSS names the folder with the SDK of NVIDIA, see `tools/dlss.sh`.
# Needs git, a C++ compiler, cmake 3.30, ninja and on Linux the headers of X11 and Wayland; HEADERS names more include folders.
set -e
VERSION=v192
here=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
git clone -q --depth 1 -b $VERSION https://github.com/NVIDIA-RTX/NRI.git "$work/src"
change() { sed "$2" "$work/src/$1" > "$work/changed" && mv "$work/changed" "$work/src/$1"; }
# Blue first, as screens have it: the window of Mesa on Windows shows red and blue exchanged when red is first.
change Source/VK/SwapChainVK.hpp 's|priority = 3;|priority = 5;|'
if [ "$(uname)" = Darwin ]; then
    # The Vulkan of macOS is MoltenVK, a file beside the program, without the loader and the SDK of Vulkan.
    change Source/Shared/SharedExternal.h 's|"libvulkan.1.dylib"|"@executable_path/libMoltenVK.dylib"|'
    change CMakeLists.txt 's|find_package(Vulkan REQUIRED)||'
    change Source/Creation/Creation.cpp 's|std::array<const char\*, 2> instanceExtensions = {\(.*\), VK_KHR_PORTABILITY_ENUMERATION_EXTENSION_NAME}|std::array<const char*, 1> instanceExtensions = {\1}|; /flags = VK_INSTANCE_CREATE_ENUMERATE_PORTABILITY_BIT_KHR/d'
    change Source/VK/DeviceVK.hpp '/push_back(VK_KHR_PORTABILITY_ENUMERATION_EXTENSION_NAME)/d; /VK_INSTANCE_CREATE_ENUMERATE_PORTABILITY_BIT_KHR/d'
fi
extra=""
if [ -n "$DLSS" ]; then
    change CMakeLists.txt '/copy_if_different ${DLSS_RR_DLL}/d'
    # The library itself tells whether it works with the card. We do not switch on ray tracing for the question.
    change Source/Shared/UpscalerInterface.hpp 's/ && deviceDesc.tiers.rayTracing)/)/'
    extra="-DNRI_ENABLE_NGX_SDK=ON -DFETCHCONTENT_SOURCE_DIR_NGX=$DLSS"
fi
flags=""
for folder in $HEADERS; do flags="$flags -I$folder"; done
cmake -G Ninja -S "$work/src" -B "$work/build" -DCMAKE_BUILD_TYPE=Release -DNRI_STATIC_LIBRARY=ON $extra -DNRI_ENABLE_NVTX_SUPPORT=OFF \
    -DNRI_ENABLE_NONE_SUPPORT=OFF -DNRI_ENABLE_WGPU_SUPPORT=OFF -DNRI_ENABLE_METAL_SUPPORT=OFF -DCMAKE_OSX_DEPLOYMENT_TARGET=15.0 -DCMAKE_PREFIX_PATH="$HEADERS" -DCMAKE_CXX_FLAGS="$flags"
cmake --build "$work/build"
if [ "$(uname)" = Linux ] && ! grep -q "vkCreateWaylandSurfaceKHR\|vkCreateXlibSurfaceKHR" "$work"/build/*.a "$work"/src/_Bin/*.a; then
    echo "The headers of X11 and Wayland are missing, so no game could open a window. Install them, or name their include folders in HEADERS." >&2
    exit 1
fi
mkdir -p "$here/packages/gpu/vendor/nri/include/Extensions" "$here/packages/gpu/vendor/nri/lib"
cp "$work"/src/Include/*.h "$here/packages/gpu/vendor/nri/include/"
cp "$work"/src/Include/Extensions/*.h "$here/packages/gpu/vendor/nri/include/Extensions/"
cp "$work/src/LICENSE.txt" "$here/packages/gpu/vendor/nri/"
cp "$work"/src/_Bin/*.a "$work"/build/*.a "$here/packages/gpu/vendor/nri/lib/"
if [ -n "$DLSS" ]; then (cd "$work" && mkdir ngx && cd ngx && ar x "$DLSS/lib/Linux_x86_64/libnvsdk_ngx.a" && ar q "$here/packages/gpu/vendor/nri/lib/libNRI_Shared.a" *.o); fi
echo "NRI $VERSION is in $here/packages/gpu/vendor/nri (its sources stay in $work)"
