#!/bin/sh
# Builds naga, which turns the shaders into those of browsers, once into .tools/naga. Needs Rust. tools/web.sh calls it.
set -e
NAGA=31.0.1
to="$(cd "$(dirname "$0")/.." && pwd)/.tools/naga"
[ -x "$to/bin/naga" ] || cargo install naga-cli --version $NAGA --locked --root "$to"
