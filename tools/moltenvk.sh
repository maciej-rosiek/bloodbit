#!/bin/sh
# Fetches MoltenVK (Apache 2.0), which gives macOS Vulkan over Metal, into packages/gpu/vendor/moltenvk.
set -e
cd "$(dirname "$0")/.."
VERSION=v1.4.2
to=packages/gpu/vendor/moltenvk
mkdir -p .tools $to
sh tools/fetch.sh https://github.com/KhronosGroup/MoltenVK/releases/download/$VERSION/MoltenVK-macos.tar f95765a6229cb7b915990a2890ce12ebe36a730b021545d3d52ae69ce4c4024e .tools/moltenvk.tar
tar xf .tools/moltenvk.tar -C .tools MoltenVK/LICENSE MoltenVK/MoltenVK/dynamic/dylib/macOS/libMoltenVK.dylib
cp .tools/MoltenVK/LICENSE .tools/MoltenVK/MoltenVK/dynamic/dylib/macOS/libMoltenVK.dylib $to/
echo "MoltenVK $VERSION is in $to"
