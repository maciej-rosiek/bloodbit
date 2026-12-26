#!/bin/sh
# Brings assets into a game: `tools/bit add fox.glb` calls it, or in a game of your own `bloodbit/tools/bit add fox.glb`. `help` tells all words.
# The first run builds the command, and the first file that needs `bloodbit-read` gets it.
set -e
here="$PWD"
cd "$(dirname "$0")/.."
. tools/env.sh
cd "$here"
mkdir -p "$bloodbit/dist"
bring="$bloodbit/dist/bring"
reader="$bloodbit/.tools/reader/build/bloodbit-read"
look="$bloodbit/dist/look"
for word in "$@"; do
    case "$word" in help | --help | -h) sed -n '/^const HELP: str = "/,/^"$/{s/^const HELP: str = "//;/^"$/d;p}' "$bloodbit/packages/bring/order.blood"; exit 0 ;; esac
done
[ -x "$bring" ] || echo "The first run builds this command: about a minute." >&2
if ls "$bloodbit"/packages/gpu/vendor/*/ >/dev/null 2>&1 && { [ ! -x "$look" ] || [ -n "$(find "$bloodbit/packages" \( -name '*.blood' -o -name '*.glsl' \) -newer "$look" | head -1)" ]; }; then (cd "$bloodbit" && blood build look.main --release -o dist/look >&2) || true; fi
[ "$(uname)" != Darwin ] || cp "$bloodbit/packages/gpu/vendor/moltenvk/libMoltenVK.dylib" "$bloodbit/dist/" 2>/dev/null || true
if [ ! -x "$bring" ] || [ -n "$(find "$bloodbit/packages/bring" "$bloodbit/packages/assets" "$bloodbit/packages/stage" "$bloodbit/packages/sound" -name '*.blood' -newer "$bring" | head -1)" ]; then
    (cd "$bloodbit" && blood build bring.main --release -o dist/bring >&2)
fi
BLOODBIT_HOME="$bloodbit" BLOODBIT_LOOK="$look" BLOODBIT_READER="$reader" BLOODBIT_GETTER="$bloodbit/tools/reader.sh" exec "$bring" "$@"
