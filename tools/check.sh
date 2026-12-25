#!/bin/sh
# Compiles everything, looks for mistakes and runs the tests.
set -e
cd "$(dirname "$0")/.."
. tools/env.sh
tools/bit api --check
tools/bit sizes
blood check
# Tests run in a folder of their own, without the Vulkan of macOS beside them.
if [ "$(uname)" = Darwin ]; then export DYLD_LIBRARY_PATH="$PWD/packages/gpu/vendor/moltenvk"; fi
blood test
blood lint
