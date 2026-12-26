#!/bin/sh
# Makes a new game from the template: `sh tools/new.sh ../my-game`. BLOODBIT_FROM names another place to take bloodbit from.
set -e
to="$1"
[ -n "$to" ] && [ ! -e "$to" ] || { echo "Give the name of a new folder." >&2; exit 1; }
here=$(cd "$(dirname "$0")/.." && pwd)
from="${BLOODBIT_FROM:-https://github.com/maciej-rosiek/bloodbit.git}"
cp -r "$here/template" "$to"
cd "$to"
git init -q
git submodule add -q "$from" bloodbit
. bloodbit/tools/env.sh
blood pkg lock
git add -A
echo "Next: cd $to && sh bloodbit/tools/setup.sh && sh run.sh. Agents begin in $to/AGENTS.md."
