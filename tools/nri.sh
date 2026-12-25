#!/bin/sh
# Fetches NRI (NVIDIA Render Interface, MIT) at a fixed version and builds it for Vulkan into packages/gpu/vendor/nri.
# Needs git, a C++ compiler, cmake, ninja and the headers of X11 and Wayland; HEADERS names more include folders.
set -e
VERSION=v192
here=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
git clone -q --depth 1 -b $VERSION https://github.com/NVIDIA-RTX/NRI.git "$work/src"
flags=""
for folder in $HEADERS; do flags="$flags -I$folder"; done
cmake -G Ninja -S "$work/src" -B "$work/build" -DCMAKE_BUILD_TYPE=Release -DNRI_STATIC_LIBRARY=ON -DNRI_ENABLE_NVTX_SUPPORT=OFF \
    -DNRI_ENABLE_NONE_SUPPORT=OFF -DCMAKE_PREFIX_PATH="$HEADERS" -DCMAKE_CXX_FLAGS="$flags"
cmake --build "$work/build"
mkdir -p "$here/packages/gpu/vendor/nri/include/Extensions" "$here/packages/gpu/vendor/nri/lib"
cp "$work"/src/Include/*.h "$here/packages/gpu/vendor/nri/include/"
cp "$work"/src/Include/Extensions/*.h "$here/packages/gpu/vendor/nri/include/Extensions/"
cp "$work/src/LICENSE.txt" "$here/packages/gpu/vendor/nri/"
cp "$work"/src/_Bin/*.a "$work"/build/*.a "$here/packages/gpu/vendor/nri/lib/"
echo "NRI $VERSION is in $here/packages/gpu/vendor/nri (its sources stay in $work)"
