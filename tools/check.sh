#!/bin/sh
# Compiles everything, looks for mistakes and runs the tests.
set -e
cd "$(dirname "$0")/.."
. tools/env.sh
blood check
blood test
blood lint
python3 tools/api.py --check
