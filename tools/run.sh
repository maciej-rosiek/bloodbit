#!/bin/sh
# Builds an example and opens it, with the frames a second in a corner: `sh tools/run.sh cube`. `BLOODBIT_METER=0` leaves them out.
set -e
cd "$(dirname "$0")/.."
. tools/env.sh
sh tools/build.sh "$1"
BLOODBIT_METER="${BLOODBIT_METER:-1}" exec "dist/$1"
