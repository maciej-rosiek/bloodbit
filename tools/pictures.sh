#!/bin/sh
# Paints the pictures of the README again, without a window: `sh tools/pictures.sh [names]`. Build the examples first. PICTURES names another folder for them.
set -e
cd "$(dirname "$0")/.."
. tools/env.sh
[ $# -gt 0 ] || set -- $(ls examples)
to="${PICTURES:-docs/pictures}"
mkdir -p "$to"
for name; do
    BLOODBIT_HANDS="examples/$name/hands.txt" BLOODBIT_PICTURE="$to/$name.png" "dist/$name"
done
