#!/bin/sh
# `bloodbit/tools/bit update` in a game: brings its engine to the newest version, or to the one that is named: `update 0.2.0`.
# It says which changed names the game uses, gets the libraries, and compiles the game. It changes nothing when the engine has changes of its own.
set -e
main() {
    engine=$(cd "$(dirname "$0")/.." && pwd)
    game=$(git -C "$engine" rev-parse --show-superproject-working-tree)
    [ -n "$game" ] || { echo "This is bloodbit itself. \`update\` works in a game that has it as the submodule \`bloodbit\`; here \`git pull\` does it." >&2; exit 1; }
    [ -z "$(git -C "$engine" status --porcelain)" ] || { echo "Nothing changed: the engine in $engine has changes of its own. Commit them for a pull request, or take them away:" >&2; git -C "$engine" status --short >&2; exit 1; }
    git -C "$engine" fetch -q --tags origin
    old=$(git -C "$engine" rev-parse HEAD)
    [ -n "$(git -C "$engine" branch -r --contains "$old"; git -C "$engine" tag --contains "$old")" ] || { echo "Nothing changed: the engine in $engine stands at a commit that is not in its origin." >&2; exit 1; }
    if [ -n "$1" ]; then tag="v${1#v}"; else tag=$(git -C "$engine" tag --list 'v[0-9]*' --sort=-version:refname | head -1); fi
    [ -n "$tag" ] || { echo "There is no version of bloodbit yet." >&2; exit 1; }
    new=$(git -C "$engine" rev-parse -q --verify "$tag^{commit}") || { echo "There is no version ${tag#v}. There are:" $(git -C "$engine" tag --list 'v[0-9]*' --sort=version:refname) >&2; exit 1; }
    was=$(version_at "$old")
    [ "$old" != "$new" ] || { echo "The engine is at ${tag#v} already."; exit 0; }
    # A version stands one commit beside main, so the commit before it tells which one is newer.
    before=$(git -C "$engine" rev-parse "$new^")
    if [ -z "$1" ] && [ "$old" != "$before" ] && git -C "$engine" merge-base --is-ancestor "$before" "$old"; then echo "The engine is newer than ${tag#v}, the newest version. \`update ${tag#v}\` goes back to it."; exit 0; fi
    echo "bloodbit ${was:-of an old commit} -> ${tag#v}"
    tell_changes "$was" "${tag#v}"
    git -C "$engine" checkout -q "$tag"
    cd "$game"
    version=$(sed -n 's/.*toolchain: "\(.*\)".*/\1/p' bloodbit/workspace.blood)
    sed "s/toolchain: \".*\"/toolchain: \"$version\"/" workspace.blood > .workspace.new && cat .workspace.new > workspace.blood && rm .workspace.new
    case "$(uname)" in
        MINGW* | MSYS*) powershell.exe -NoProfile -ExecutionPolicy Bypass -File bloodbit/tools/bloodbit.ps1 setup ;;
        *) sh bloodbit/tools/setup.sh ;;
    esac
    . bloodbit/tools/env.sh
    blood pkg lock
    back="git -C bloodbit checkout -q $old && git checkout workspace.blood package.lock && sh bloodbit/tools/setup.sh"
    if blood check --all-errors; then echo "The game compiles with bloodbit ${tag#v}. Play its tests, then commit it: git commit -am 'bloodbit ${tag#v}'"; else
        echo "The game does not fit bloodbit ${tag#v} yet: repair the errors above, bloodbit/docs/changes.md has the new names. Back to the old engine: $back" >&2
        exit 1
    fi
}

version_at() { git -C "$engine" show "$1:packages/bloodbit/parts.blood" 2>/dev/null | sed -n 's/^pub const VERSION: str = "\(.*\)"$/\1/p'; }

# The versions behind the old one, up to the new one: their new things, and the changed names that the code of the game has.
tell_changes() {
    changes=$(git -C "$engine" show "v$2:docs/changes.md" 2>/dev/null | awk -v old="$1" -v new="$2" '
        function number(text, parts) { split(text, parts, "."); return parts[1] * 1000000 + parts[2] * 1000 + parts[3] }
        /^## / { on = ($2 ~ /^[0-9]/) && number($2) > number(old) && number($2) <= number(new) }
        on { print }')
    [ -n "$changes" ] || return 0
    echo "$changes" | awk '/^### / { names = /names/ } !names'
    touched=0
    all=0
    while IFS= read -r line; do
        all=$((all + 1))
        name=$(echo "$line" | sed 's/^- `\([^`]*\)`.*/\1/; s/(.*//; s/.*\.//')
        places=$(cd "$game" && git grep --untracked -nwF -e "$name" -- '*.blood' | cut -c1-160)
        [ -n "$places" ] || continue
        [ "$touched" != 0 ] || echo "These changed names are in the code of this game:"
        touched=$((touched + 1))
        echo "$line"
        echo "$places" | sed 's/^/    /'
    done <<END
$(echo "$changes" | awk '/^##/ { names = /names/ } names && /^- `/')
END
    echo "$touched of $all changed names concern this game."
}

main "$@"
exit
