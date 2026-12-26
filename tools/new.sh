#!/bin/sh
# Makes a new game from the template: `sh tools/new.sh ../my-game`, or from a recipe: `sh tools/new.sh ../my-game shooter`.
# BLOODBIT_FROM names another place to take bloodbit from.
set -e
to="$1"
kind="$2"
here=$(cd "$(dirname "$0")/.." && pwd)
[ -n "$to" ] && [ ! -e "$to" ] || { echo "Give the name of a new folder." >&2; exit 1; }
[ -z "$kind" ] || [ -f "$here/recipes/$kind/$kind.blood" ] || { echo "No recipe $kind. There are:" $(ls "$here/recipes") >&2; exit 1; }
from="${BLOODBIT_FROM:-https://github.com/anything-that-has-blood/bloodbit.git}"
cp -r "$here/template" "$to"
if [ -n "$kind" ]; then
    rm "$to"/game/*
    for file in "$here/recipes/$kind"/*; do
        name=$(basename "$file")
        case "$name" in
            NOTES.md) sed '/^## The game/q' "$here/template/AGENTS.md" > "$to/AGENTS.md"; { echo; cat "$file"; } >> "$to/AGENTS.md"; continue ;;
            "$kind.blood") name=game.blood ;;
            "${kind}_tests.blood") name=game_tests.blood ;;
        esac
        case "$name" in
            *.blood) sed -e "s#^namespace $kind\$#namespace game#" -e "s#name: \"$kind\"#name: \"game\"#" -e "s#\"$kind\\.main\"#\"game.main\"#" -e "s#recipes/$kind/#assets/#g" "$file" > "$to/game/$name" ;;
            *.txt) [ "$name" = CREDITS.txt ] || [ -f "${file%.txt}" ] && folder=assets || folder=game; mkdir -p "$to/$folder"; cp "$file" "$to/$folder/$name" ;;
            *) mkdir -p "$to/assets"; cp "$file" "$to/assets/$name" ;;
        esac
    done
fi
cd "$to"
git init -q
git submodule add -q "$from" bloodbit
. bloodbit/tools/env.sh
blood pkg lock
git add -A
echo "Next: cd $to && sh bloodbit/tools/setup.sh && sh run.sh. Agents begin in $to/AGENTS.md."
