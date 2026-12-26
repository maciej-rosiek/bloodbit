#!/bin/sh
# Compiles everything, looks for mistakes and runs the tests.
set -e
cd "$(dirname "$0")/.."
. tools/env.sh
sh tools/version.sh > /dev/null
tools/bit api --check
tools/bit sizes
blood check
# Tests run in a folder of their own, without the Vulkan of macOS beside them.
if [ "$(uname)" = Darwin ]; then export DYLD_LIBRARY_PATH="$PWD/packages/gpu/vendor/moltenvk"; fi
# Optimised, as finished games are: the whole games in the tests run five times faster, and wrong sums and places still end a test.
blood test --release
blood lint
