#!/bin/sh
# Builds an example and opens it: `sh tools/run.sh cube`.
set -e
cd "$(dirname "$0")/.."
. tools/env.sh
sh tools/build.sh "$1"
exec "dist/$1"
