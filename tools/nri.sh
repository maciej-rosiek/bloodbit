#!/bin/sh
# Fetches NRI (NVIDIA Render Interface, MIT) at a fixed version and builds it for Vulkan into packages/gpu/vendor/nri, on Linux and macOS.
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
