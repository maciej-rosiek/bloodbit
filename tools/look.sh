#!/bin/sh
# Builds examples and compares their pictures with those of docs/pictures: `sh tools/look.sh [names]`, without names all of them.
set -e
cd "$(dirname "$0")/.."
. tools/env.sh
[ $# -gt 0 ] || set -- $(ls examples)
for name; do blood build "examples/$name" --release -o "dist/$name"; done
[ "$(uname)" != Darwin ] || cp packages/gpu/vendor/moltenvk/libMoltenVK.dylib dist/
PICTURES=dist/pictures sh tools/pictures.sh "$@"
tools/bit compare dist/pictures "$@"
