#!/bin/sh
# Fetches NRI (NVIDIA Render Interface, MIT) at a fixed version and builds it for Vulkan into packages/gpu/vendor/nri, on Linux and macOS.
# Needs git, a C++ compiler, cmake 3.30, ninja and on Linux the headers of X11 and Wayland; HEADERS names more include folders.
set -e
VERSION=v192
here=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
git clone -q --depth 1 -b $VERSION https://github.com/NVIDIA-RTX/NRI.git "$work/src"
if [ "$(uname)" = Darwin ]; then
    # The Vulkan of macOS is MoltenVK, a file beside the program.
    sed 's|"libvulkan.1.dylib"|"@executable_path/libMoltenVK.dylib"|' "$work/src/Source/Shared/SharedExternal.h" > "$work/loader.h"
    mv "$work/loader.h" "$work/src/Source/Shared/SharedExternal.h"
    sed 's|find_package(Vulkan REQUIRED)||' "$work/src/CMakeLists.txt" > "$work/lists.txt"
    mv "$work/lists.txt" "$work/src/CMakeLists.txt"
fi
flags=""
for folder in $HEADERS; do flags="$flags -I$folder"; done
cmake -G Ninja -S "$work/src" -B "$work/build" -DCMAKE_BUILD_TYPE=Release -DNRI_STATIC_LIBRARY=ON -DNRI_ENABLE_NVTX_SUPPORT=OFF \
    -DNRI_ENABLE_NONE_SUPPORT=OFF -DNRI_ENABLE_WGPU_SUPPORT=OFF -DNRI_ENABLE_METAL_SUPPORT=OFF -DCMAKE_OSX_DEPLOYMENT_TARGET=15.0 -DCMAKE_PREFIX_PATH="$HEADERS" -DCMAKE_CXX_FLAGS="$flags"
cmake --build "$work/build"
mkdir -p "$here/packages/gpu/vendor/nri/include/Extensions" "$here/packages/gpu/vendor/nri/lib"
cp "$work"/src/Include/*.h "$here/packages/gpu/vendor/nri/include/"
cp "$work"/src/Include/Extensions/*.h "$here/packages/gpu/vendor/nri/include/Extensions/"
cp "$work/src/LICENSE.txt" "$here/packages/gpu/vendor/nri/"
cp "$work"/src/_Bin/*.a "$work"/build/*.a "$here/packages/gpu/vendor/nri/lib/"
echo "NRI $VERSION is in $here/packages/gpu/vendor/nri (its sources stay in $work)"
