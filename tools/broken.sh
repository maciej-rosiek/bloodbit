#!/bin/sh
# Damages files in thousands of ways and reads them with the readers of `bloodbit-read`: `tools/broken.sh [COUNT] [FILE...]`. Without files it takes tools/reader/samples.
# A crash or a hang is a fault, and the file that causes it stays in .cache/broken. CHECKED=1 builds the readers with sanitizers: slower, and finds more.
set -e
cd "$(dirname "$0")/.."
export PATH="$PATH:$HOME/.blood/cmake/bin:$HOME/.blood/ninja/bin"
build=.tools/reader/build
if [ -n "$CHECKED" ]; then
    build=.tools/reader/checked
    [ -d .tools/reader/libs ] || sh tools/reader.sh build >&2
    cmake -G Ninja -S tools/reader -B "$build" -DLIBS="$PWD/.tools/reader/libs" -DCHECKED=ON -DCMAKE_BUILD_TYPE=Release > /dev/null
    cmake --build "$build" ${JOBS:+-j "$JOBS"} > .tools/reader/checked.log || { tail -40 .tools/reader/checked.log >&2; exit 1; }
    export ASAN_OPTIONS=allocator_may_return_null=1:max_allocation_size_mb=2000:detect_leaks=0
else
    sh tools/reader.sh build >&2
fi
case "$1" in "" | *[!0-9]*) count=10000 ;; *) count="$1"; shift ;; esac
[ $# -gt 0 ] || set -- tools/reader/samples/*
for file in "$@"; do case "$file" in *.bin | *.mtl) ;; *) printf '%s\0' "$file" ;; esac; done |
    xargs -0 -P "${JOBS:-8}" -I{} sh -c 'folder=.cache/broken/$(basename "$3"); mkdir -p "$folder"; exec "$1" "$2" "$folder" "$3" 2>&1' sh "$build/bloodbit-break" "$count" {}
