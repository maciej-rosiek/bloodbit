#!/bin/sh
# Once, before the first run: checks the tools and builds the two C libraries, NRI (graphics) and SDL (window, input, loudspeaker).
# On Arch: pacman -S clang glslang cmake ninja wayland wayland-protocols libxkbcommon alsa-lib libpulse pipewire
set -e
cd "$(dirname "$0")/.."
. tools/env.sh
for tool in git cmake ninja c++ pkg-config; do command -v $tool >/dev/null || missing="$missing $tool"; done
if [ -n "$missing" ]; then echo "Install first:$missing" >&2; exit 1; fi
[ -f packages/gpu/vendor/nri/lib/libNRI.a ] || sh tools/nri.sh
[ -f packages/window/vendor/sdl/lib/libSDL3.a ] || sh tools/sdl.sh
echo "Ready. Try: sh tools/run.sh cube"
