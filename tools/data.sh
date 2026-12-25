#!/bin/sh
# Copies what a finished game reads into a folder: `sh tools/data.sh NAME FOLDER`. For pack.sh and web.sh.
set -e
bloodbit=$(cd "$(dirname "$0")/.." && pwd)
name="$1"
to="$2"
mkdir -p "$to/engine/render" "$to/engine/engine"
cp -r "$bloodbit/packages/render/shaders" "$to/engine/render/"
cp -r "$bloodbit/packages/engine/theme" "$to/engine/engine/"
cp "$bloodbit/LICENSE" "$to/LICENSE-bloodbit.txt"
cp "$bloodbit/THIRD_PARTY.md" "$to/"
[ ! -d assets ] || cp -r assets "$to/"
if [ -d "examples/$name" ]; then
    mkdir -p "$to/examples/$name"
    find "examples/$name" -type f ! -name '*.blood' -exec cp {} "$to/examples/$name/" \;
fi
