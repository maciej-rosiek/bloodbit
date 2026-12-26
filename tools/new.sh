#!/bin/sh
# Makes a new game from the template: `sh tools/new.sh ../my-game`, or from a recipe: `sh tools/new.sh ../my-game shooter`.
# The engine in it is the newest version. BLOODBIT_VERSION names another one, or a commit. BLOODBIT_FROM names another place to take bloodbit from, and then the newest commit there counts.
set -e
to="$1"
kind="$2"
here=$(cd "$(dirname "$0")/.." && pwd)
[ -n "$to" ] && [ ! -e "$to" ] || { echo "Give the name of a new folder." >&2; exit 1; }
[ -z "$kind" ] || [ -f "$here/recipes/$kind/$kind.blood" ] || { echo "No recipe $kind. There are:" $(ls "$here/recipes") >&2; exit 1; }
from="${BLOODBIT_FROM:-https://github.com/anything-that-has-blood/bloodbit.git}"
mkdir -p "$to"
to=$(cd "$to" && pwd)
git init -q "$to"
git -C "$to" submodule add -q "$from" bloodbit
version="$BLOODBIT_VERSION"
[ -n "$version" ] || [ -n "$BLOODBIT_FROM" ] || version=$(git -C "$to/bloodbit" tag --list 'v[0-9]*' --sort=-version:refname | head -1)
case "$version" in [0-9]*.*.*) version="v$version" ;; esac
[ -z "$version" ] || git -C "$to/bloodbit" checkout -q "$version"
# The template belongs to the engine that the game gets.
here="$to/bloodbit"
[ -z "$kind" ] || [ -f "$here/recipes/$kind/$kind.blood" ] || { echo "bloodbit $version has no recipe $kind." >&2; exit 1; }
cp -r "$here/template/." "$to"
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
# On a clean system this gets Blood and glslang. Windows has tools\bloodbit.ps1 for it.
case "$(uname)" in MINGW* | MSYS*) ;; *) sh bloodbit/tools/setup.sh blood ;; esac
. bloodbit/tools/env.sh
blood pkg lock
git add -A
echo "Next: cd $to && sh bloodbit/tools/setup.sh && sh run.sh. Agents begin in $to/AGENTS.md."
