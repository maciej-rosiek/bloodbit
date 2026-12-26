#!/bin/sh
# Gets ready made what the setup would compile: the C libraries NRI and SDL (`parts`), and the command `tools/bit` (`bit`).
# The release `ready` has them for the systems below, and tools/ready.txt has the checksums. Without a file for this source and this system it ends with 1, and the setup compiles. READY=OFF does the same.
#   sh tools/ready.sh parts | bit      gets it, when it is not there yet
#   sh tools/ready.sh key parts | bit  tells the name of the source, which the files of the release carry
#   sh tools/ready.sh mark             the libraries here are built from this source
#   sh tools/ready.sh pack             makes the files for the release in dist/ready, from what is built here
#   sh tools/ready.sh lines            what belongs into tools/ready.txt, from the files of the release (needs gh)
set -e
export LC_ALL=C
cd "$(dirname "$0")/.."
marker=packages/gpu/vendor/key
bit=.tools/bit
nri=packages/gpu/vendor/nri/lib/libNRI.a
sdl=packages/window/vendor/sdl/lib/libSDL3.a
case "$(uname -sm)" in
    "Linux x86_64") system=linux-x86_64 ;;
    "Darwin arm64") system=macos-arm64 ;;
    MINGW*x86_64 | MSYS*x86_64) system=windows-x86_64 bit=.tools/bit.exe nri=packages/gpu/vendor/nri/lib/NRI.lib sdl=packages/window/vendor/sdl/lib/SDL3-static.lib ;;
    *) system=other ;;
esac
sum() { if command -v sha256sum >/dev/null; then sha256sum "$@"; else shasum -a 256 "$@"; fi; }
key() {
    case "$1" in
        parts) set -- tools/nri.sh tools/sdl.sh tools/parts.ps1 ;;
        bit) set -- workspace.blood packages/bit/*.blood packages/papers/*.blood $(find packages/bit/site -type f | sort) ;;
        *) echo "Say parts or bit." >&2; exit 1 ;;
    esac
    cat "$@" | tr -d '\r' | sum | cut -c1-16
}
name() { case "$1" in parts) echo "parts-$(key parts)-$2.tar.gz" ;; bit) echo "bit-$(key bit)-$2" ;; esac; }
get() {
    [ "$READY" != OFF ] || exit 1
    file=$(name "$1" "$system")
    expected=$(tr -d '\r' < tools/ready.txt | sed -n "s/^$file //p")
    [ -n "$expected" ] || exit 1
    mkdir -p .tools
    sh tools/fetch.sh "https://github.com/anything-that-has-blood/bloodbit/releases/download/ready/$file" "$expected" ".tools/coming-$1" || exit 1
}
case "$1" in
    key) key "$2" ;;
    mark) mkdir -p packages/gpu/vendor; key parts > $marker ;;
    parts)
        if [ -f $nri ] && [ -f $sdl ]; then
            # Libraries without a mark are somebody's own, such as those with DLSS.
            [ -f $marker ] && [ "$(cat $marker)" != "$(key parts)" ] || exit 0
        fi
        get parts
        rm -rf packages/gpu/vendor/nri packages/window/vendor/sdl
        tar xzf .tools/coming-parts
        rm .tools/coming-parts
        key parts > $marker
        echo "The ready NRI and SDL are in packages/gpu/vendor and packages/window/vendor."
        ;;
    bit)
        get bit
        chmod +x .tools/coming-bit
        # A system that is too old for it builds its own.
        BLOODBIT_MORE=.tools/more.txt .tools/coming-bit > /dev/null 2>&1 || { rm .tools/coming-bit; exit 1; }
        mv -f .tools/coming-bit $bit
        touch $bit
        echo "The ready tools/bit is there." >&2
        ;;
    pack)
        mkdir -p dist/ready
        tar czf "dist/ready/$(name parts $system)" packages/gpu/vendor/nri packages/window/vendor/sdl
        cp $bit "dist/ready/$(name bit $system)"
        ls -l dist/ready
        ;;
    lines)
        there=$(mktemp -d)
        for what in parts bit; do
            for one in linux-x86_64 macos-arm64 windows-x86_64; do
                file=$(name $what $one)
                gh release download ready --repo anything-that-has-blood/bloodbit --pattern "$file" --dir "$there" || { echo "The release has no $file yet." >&2; exit 1; }
                echo "$file $(sum "$there/$file" | cut -d' ' -f1)"
            done
        done
        rm -r "$there"
        ;;
    *) sed -n '2,/^set/p' "$0" | sed '$d; s/^# //; s/^#//' >&2; exit 1 ;;
esac
