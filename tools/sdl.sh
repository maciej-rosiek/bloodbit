#!/bin/sh
# Fetches SDL (zlib licence) at a fixed version and builds its window, input and sound parts into packages/window/vendor/sdl.
# Needs git, a C compiler, cmake, ninja and the headers of Wayland and ALSA; X11=ON adds windows for X11 and needs its headers; pkg-config finds PipeWire and PulseAudio.
set -e
VERSION=release-3.4.20
here=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
git clone -q --depth 1 -b $VERSION https://github.com/libsdl-org/SDL.git "$work/src"
cmake -G Ninja -S "$work/src" -B "$work/build" -DCMAKE_BUILD_TYPE=Release -DCMAKE_PREFIX_PATH="${PREFIX:-/usr}" -DSDL_X11="${X11:-OFF}" -DSDL_SHARED=OFF -DSDL_STATIC=ON -DSDL_TESTS=OFF -DSDL_EXAMPLES=OFF \
    -DSDL_GPU=OFF -DSDL_RENDER=OFF -DSDL_CAMERA=OFF -DSDL_JOYSTICK=OFF -DSDL_HAPTIC=OFF -DSDL_SENSOR=OFF -DSDL_DIALOG=OFF -DSDL_OPENGL=OFF -DSDL_OPENGLES=OFF
cmake --build "$work/build"
mkdir -p "$here/packages/window/vendor/sdl/include/SDL3" "$here/packages/window/vendor/sdl/lib"
cp "$work"/src/include/SDL3/*.h "$here/packages/window/vendor/sdl/include/SDL3/"
cp "$work/src/LICENSE.txt" "$here/packages/window/vendor/sdl/"
cp "$work"/build/libSDL3.a "$here/packages/window/vendor/sdl/lib/"
echo "SDL $VERSION is in $here/packages/window/vendor/sdl (its sources stay in $work)"
