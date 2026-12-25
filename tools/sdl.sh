#!/bin/sh
# Fetches SDL (zlib licence) at a fixed version and builds its window, input, gamepad and sound parts into packages/window/vendor/sdl.
# Needs git, a C compiler, cmake, ninja and on Linux the headers of Wayland and ALSA; Windows for X11 come with it when the headers of X11 are there (X11=ON or OFF decides by hand); pkg-config finds PipeWire and PulseAudio.
set -e
VERSION=release-3.4.20
here=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
if [ -z "$X11" ]; then if pkg-config --exists x11 xext xcursor xi xfixes xrandr xscrnsaver xtst 2>/dev/null; then X11=ON; else X11=OFF; fi; fi
git clone -q --depth 1 -b $VERSION https://github.com/libsdl-org/SDL.git "$work/src"
cmake -G Ninja -S "$work/src" -B "$work/build" -DCMAKE_BUILD_TYPE=Release -DCMAKE_OSX_DEPLOYMENT_TARGET=15.0 -DCMAKE_PREFIX_PATH="${PREFIX:-/usr}" -DSDL_X11="$X11" -DSDL_SHARED=OFF -DSDL_STATIC=ON -DSDL_TESTS=OFF -DSDL_EXAMPLES=OFF \
    -DSDL_GPU=OFF -DSDL_RENDER=OFF -DSDL_CAMERA=OFF -DSDL_HIDAPI_LIBUSB=OFF -DSDL_HAPTIC=OFF -DSDL_SENSOR=OFF -DSDL_DIALOG=OFF -DSDL_OPENGL=OFF -DSDL_OPENGLES=OFF -DSDL_VULKAN=OFF
cmake --build "$work/build"
mkdir -p "$here/packages/window/vendor/sdl/include/SDL3" "$here/packages/window/vendor/sdl/lib"
cp "$work"/src/include/SDL3/*.h "$here/packages/window/vendor/sdl/include/SDL3/"
cp "$work/src/LICENSE.txt" "$here/packages/window/vendor/sdl/"
cp "$work"/build/libSDL3.a "$here/packages/window/vendor/sdl/lib/"
echo "SDL $VERSION is in $here/packages/window/vendor/sdl (its sources stay in $work)"
