#!/bin/sh
# Paints the pictures of the README again, without a window: `sh tools/pictures.sh [names]`. Build the examples first.
set -e
cd "$(dirname "$0")/.."
. tools/env.sh
[ $# -gt 0 ] || set -- cube shapes materials lights tree walk pick tweens coins
mkdir -p docs/pictures
for name; do
    BLOODBIT_HANDS="examples/$name/hands.txt" BLOODBIT_PICTURE="docs/pictures/$name.png" "dist/$name"
done
