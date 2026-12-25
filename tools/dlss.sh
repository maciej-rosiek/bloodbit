#!/bin/sh
# Adds DLSS to the engine on this computer (`growth = .Learned`): Linux with x86_64 and an RTX card. Needs what `tools/nri.sh` needs.
# The library is closed and has the licence of NVIDIA. `tools/dlss.sh accept` says that you accept it; `tools/dlss.sh remove` takes it away again.
set -e
VERSION=310.9.16
here=$(cd "$(dirname "$0")/.." && pwd)
sdk="$here/.tools/dlss/sdk"
runtime="lib/Linux_x86_64/rel/libnvidia-ngx-dlss.so.$VERSION"
if [ "$1" = remove ]; then
    rm -rf "$here/.tools/dlss" "$here/packages/gpu/vendor/nri" "$here"/dist/libnvidia-ngx-dlss.so.* "$here"/dist/live/libnvidia-ngx-dlss.so.*
    exec sh "$here/tools/nri.sh"
fi
[ "$(uname -sm)" = "Linux x86_64" ] || { echo "tools/dlss.sh works only on Linux with x86_64."; exit 1; }
if [ "$1" != accept ]; then
    cat <<END
DLSS is a closed library of NVIDIA: https://github.com/NVIDIA/DLSS/blob/main/LICENSE.txt
Read the licence. Some of its rules for a game that you give to others:
- The library goes only with the game, never by itself, and never into a public repository.
- The mark of NVIDIA stands on the splash screen, in the "about" box and in the credits.
- Tell NVIDIA before a commercial release: https://developer.nvidia.com/sw-notification
- A game needs its own application number of NVIDIA.
When you accept the licence: sh tools/dlss.sh accept
END
    exit 1
fi
if [ ! -f "$sdk/$runtime" ]; then
    rm -rf "$sdk"
    git clone -q --depth 1 --filter=blob:none --sparse -b "v$VERSION" https://github.com/NVIDIA/DLSS.git "$sdk"
    git -C "$sdk" sparse-checkout set --no-cone /include/ /LICENSE.txt /lib/Linux_x86_64/libnvsdk_ngx.a "/$runtime"
fi
DLSS="$sdk" sh "$here/tools/nri.sh"
cp "$sdk/$runtime" "$here/packages/gpu/vendor/nri/lib/"
cp "$sdk/LICENSE.txt" "$here/packages/gpu/vendor/nri/LICENSE-DLSS.txt"
echo "DLSS $VERSION is there. tools/build.sh puts its library beside the program."
