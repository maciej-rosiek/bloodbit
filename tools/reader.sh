#!/bin/sh
# Gets `bloodbit-read`, the program that reads files of other tools (models, pictures, sounds, fonts, archives), into .tools/reader. `tools/assets.sh` calls it each time; when the program is there and fits, it ends at once.
# The release `reader` has it ready for Linux, Windows and macOS, and tools/reader/ready.txt has the checksums. When there is none for this source and this computer, it is built.
#   sh tools/reader.sh build   always builds. Needs git, a C and C++ compiler, cmake and ninja. JOBS says how many files it compiles at once.
#   sh tools/reader.sh key     tells the name of this source, which the files of the release carry
#   sh tools/reader.sh system  tells the name of this computer in ready.txt
set -e
export LC_ALL=C
here=$(cd "$(dirname "$0")/.." && pwd)
libs="${LIBS:-$here/.tools/reader/libs}"
build="$here/.tools/reader/build"
program="$build/bloodbit-read"
case "$(uname -sm)" in
    "Linux x86_64") system=linux-x86_64 ;;
    Darwin*) system=macos ;;
    MINGW*x86_64 | MSYS*x86_64) system=windows-x86_64.exe program="$program.exe" ;;
    *) system=other ;;
esac
sum() { if command -v sha256sum >/dev/null; then sha256sum; else shasum -a 256; fi; }
key=$(cd "$here" && cat tools/reader.sh tools/reader/CMakeLists.txt tools/reader/*.cpp tools/reader/*.hpp | tr -d '\r' | sum | cut -c1-16)
case "$1" in key) echo "$key"; exit 0 ;; system) echo "$system"; exit 0 ;; esac
if [ "$1" != build ]; then
    [ ! -x "$program" ] || [ "$(cat "$build/key" 2>/dev/null)" != "$key" ] || exit 0
    expected=$(tr -d '\r' < "$here/tools/reader/ready.txt" | sed -n "s/^$key $system //p")
    if [ -n "$expected" ]; then
        mkdir -p "$build"
        if sh "$here/tools/fetch.sh" "https://github.com/anything-that-has-blood/bloodbit/releases/download/reader/bloodbit-read-$key-$system" "$expected" "$build/coming"; then
            chmod +x "$build/coming"
            mv -f "$build/coming" "$program"
            echo "$key" > "$build/key"
            echo "bloodbit-read is in $build"
            exit 0
        fi
        echo "The ready bloodbit-read did not come, so it is built here." >&2
    fi
fi
echo "Builds bloodbit-read (C++): about two minutes." >&2
export PATH="$PATH:$HOME/.blood/cmake/bin:$HOME/.blood/ninja/bin"
mkdir -p "$libs"

# A repository at one commit, and of it only the folders that are named.
take() {
    name="$1" repository="$2" commit="$3"
    shift 3
    [ "$(cat "$libs/$name.commit" 2>/dev/null)" != "$commit" ] || return 0
    [ ! -e "$libs/$name" ] || rm -r "$libs/$name"
    git init -q "$libs/$name"
    git -C "$libs/$name" remote add origin "https://github.com/$repository.git"
    (cd "$libs/$name" && MSYS_NO_PATHCONV=1 git sparse-checkout set --no-cone "$@")
    git -C "$libs/$name" fetch -q --depth 1 --filter=blob:none origin "$commit"
    git -C "$libs/$name" -c advice.detachedHead=false checkout -q FETCH_HEAD
    echo "$commit" > "$libs/$name.commit"
}
take cgltf jkuhlmann/cgltf 360db1a95480fe102ae9c69b27c5d101167ff5ba /cgltf.h /LICENSE
take ufbx ufbx/ufbx 29903ab594e6c569e41ec1bf683aff23a5356116 /ufbx.c /ufbx.h /LICENSE
take meshoptimizer zeux/meshoptimizer 9e1f07b159d3cb777f1c67ed31fc11fd117986f4 /src /LICENSE.md
take draco google/draco 554628821c3448319d7d4ae48db170b8c63e1aaf /src/draco /LICENSE
take stb nothings/stb 21866938dc8288aec83f31bb02e655a0d3847cd7 /stb_image.h /stb_truetype.h /LICENSE
take dr_libs mackron/dr_libs dfbebc36e7a17a0f9511798c1bd77d96f0e74413 /dr_flac.h /dr_mp3.h /dr_wav.h /LICENSE
take bcdec iOrange/bcdec 80859ed3b7afb1c527a2a99d70c61457bea72d0c /bcdec.h /LICENSE
take basisu BinomialLLC/basis_universal 9bebe16726b3a61c8c213eeee3b7cffb462ef34e /transcoder /zstd /LICENSE
take tinyexr syoyo/tinyexr b9502408878645e830583a87380bd2a3851438f6 /include /src /deps/zstd /deps/math /LICENSE
take libwebp webmproject/libwebp 4fa21912338357f89e4fd51cf2368325b59e9bd9 /src /COPYING /PATENTS
take miniz richgel999/miniz 77d0dce8627735138c51770d1799a1ef48f2117d '/*.c' '/*.h' /LICENSE
take ogg xiph/ogg be05b13e98b048f0b5a0f5fa8ce514d56db5f822 /include /src /COPYING
take vorbis xiph/vorbis 0657aee69dec8508a0011f47f3b69d7538e9d262 /include /lib /COPYING

generator="-G Ninja"
case "$(uname)" in MINGW* | MSYS*) generator="" JOBS="${JOBS:-$(nproc)}" ;; esac
cmake $generator -S "$here/tools/reader" -B "$build" -DLIBS="$libs" -DCMAKE_BUILD_TYPE=Release -DALONE="${ALONE:-OFF}" > "$here/.tools/reader/log" || { cat "$here/.tools/reader/log" >&2; exit 1; }
cmake --build "$build" --config Release ${JOBS:+-j "$JOBS"} >> "$here/.tools/reader/log" || { grep -iE "(error|fatal|unresolved)[ :]" "$here/.tools/reader/log" | sort -u | head -20 >&2; tail -20 "$here/.tools/reader/log" >&2; exit 1; }
echo "$key" > "$build/key"
echo "bloodbit-read is in $build"
