#!/bin/sh
# Brings each file of tools/reader/samples into an empty game and compares what the command tells with tools/reader/samples.txt. `tools/samples.sh keep` writes that file again.
set -e
here=$(cd "$(dirname "$0")/.." && pwd)
work="$here/.cache/samples"
mkdir -p "$work/files"
cp "$here"/tools/reader/samples/* "$work/files"
cd "$work"
add() { case "$(uname)" in MINGW* | MSYS*) pwsh -NoProfile -File "$here/tools/bloodbit.ps1" bit add "$@" ;; *) sh "$here/tools/assets.sh" add "$@" ;; esac; }
add files/picture.png --no-look >&2
for file in files/*; do
    case "$file" in *.bin | *.mtl) continue ;; esac
    echo "== $file"
    add "$file" --no-look 2>&1 || echo "failed"
done | tr -d '\r' > told.txt
if [ "$1" = keep ]; then cp told.txt "$here/tools/reader/samples.txt"; else diff "$here/tools/reader/samples.txt" told.txt && echo "all samples came in as expected"; fi
