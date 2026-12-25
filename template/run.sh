#!/bin/sh
# Builds the game and starts it. `sh run.sh --release` makes it fast.
set -e
cd "$(dirname "$0")"
. bloodbit/tools/env.sh
mkdir -p dist
blood build game.main "${1:---dev}" -o dist/game
exec dist/game
