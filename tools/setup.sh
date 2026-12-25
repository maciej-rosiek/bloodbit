#!/bin/sh
# Once, before the first run, on Linux and macOS: gets Blood and glslang when they are missing, and builds the two C libraries, NRI (graphics) and SDL (window, input, loudspeaker).
# `sh tools/setup.sh blood` gets only Blood and glslang, which is enough for `tools/bit site` and the like.
# On Arch: pacman -S clang cmake ninja pkgconf wayland wayland-protocols libxkbcommon alsa-lib libpulse pipewire
# On Ubuntu: apt install clang cmake ninja-build pkg-config libwayland-dev wayland-protocols libxkbcommon-dev libegl-dev libasound2-dev libpulse-dev libpipewire-0.3-dev
# On macOS: xcode-select --install, then brew install cmake ninja
set -e
cd "$(dirname "$0")/.."
BLOOD=0.0.23
GLSLANG=16.7.0
export PATH="$HOME/.blood/bin:$PATH:$HOME/.blood/cmake/bin:$HOME/.blood/ninja/bin"
missing=""
tools="curl git cmake ninja c++"
if [ "$1" = blood ]; then tools="curl git"; elif [ "$(uname)" != Darwin ]; then tools="$tools pkg-config"; fi
for tool in $tools; do command -v $tool >/dev/null || missing="$missing $tool"; done
if [ -n "$missing" ]; then echo "Install first:$missing" >&2; exit 1; fi
mkdir -p .tools
if ! command -v blood >/dev/null; then
    sh tools/fetch.sh "https://raw.githubusercontent.com/anomalyco/blood/v$BLOOD/tools/install/install.sh" efcfc001edd1fe2ca77705a0efbed7b780ce7efc7516ed6d64ec13699e1c6fc3 .tools/install-blood.sh
    sh .tools/install-blood.sh --version $BLOOD
fi
if [ ! -x .tools/glslang/bin/glslang ] && ! command -v glslang >/dev/null; then
    case "$(uname -sm)" in
        Darwin*) build=macos-universal sum=acda3719606175cb4617ef6b510ddf5048d46b9106c7c4482c377b176cb43972 ;;
        "Linux x86_64") build=linux-x86_64 sum=d0b5b4e5c49555481787cbe609dc1852e5b3c2c077d2ff2c1c1286f2d8697b9c ;;
        *) echo "Install first: glslang" >&2; exit 1 ;;
    esac
    sh tools/fetch.sh "https://github.com/KhronosGroup/glslang/releases/download/$GLSLANG/glslang-$GLSLANG-$build-release.tar.gz" $sum .tools/glslang.tar.gz
    mkdir -p .tools/glslang
    tar xzf .tools/glslang.tar.gz -C .tools/glslang bin
fi
. tools/env.sh
blood pkg fetch
[ "$1" != blood ] || exit 0
[ -f packages/gpu/vendor/nri/lib/libNRI.a ] || sh tools/nri.sh
[ -f packages/window/vendor/sdl/lib/libSDL3.a ] || sh tools/sdl.sh
[ "$(uname)" != Darwin ] || [ -f packages/gpu/vendor/moltenvk/libMoltenVK.dylib ] || sh tools/moltenvk.sh
echo "Ready. Try: sh tools/run.sh cube"
