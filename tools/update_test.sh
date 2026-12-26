#!/bin/sh
# Tries `tools/bit update`: an engine with two versions in a folder of its own, a game with the older one, and a changed name that this game has.
# The CI does it with each release.
set -e
root=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export GIT_CONFIG_COUNT=3 GIT_CONFIG_KEY_0=protocol.file.allow GIT_CONFIG_VALUE_0=always GIT_CONFIG_KEY_1=user.name GIT_CONFIG_VALUE_1=test GIT_CONFIG_KEY_2=user.email GIT_CONFIG_VALUE_2=test@example.com
fail() { echo "update_test: $1" >&2; [ ! -f "$work/said" ] || cat "$work/said" >&2; exit 1; }
git clone -q "$root" "$work/engine"
cd "$work/engine"
for tag in $(git tag --list 'v[0-9]*'); do git tag -d "$tag" > /dev/null; done
git tag v0.1.0
BLOODBIT_FROM="$work/engine" sh "$root/tools/new.sh" "$work/game" > /dev/null
(cd "$work/game" && git commit -qm "a game")
sed 's/^pub const VERSION: str = ".*"$/pub const VERSION: str = "9.0.0"/' packages/bloodbit/parts.blood > "$work/parts" && cp "$work/parts" packages/bloodbit/parts.blood
printf '# Changes\n\n## 9.0.0\n\n- A new thing.\n\n### Changed names\n\n- `Scene.sphere(...)` is `Scene.round(...)` now\n- `Scene.nobody_has_this(...)` is gone\n\n## 0.1.0\n\n- An old thing.\n' > docs/changes.md
git commit -qam "the next version"
git tag v9.0.0
cd "$work/game"
for one in gpu window; do [ ! -d "$root/packages/$one/vendor" ] || cp -r "$root/packages/$one/vendor" "bloodbit/packages/$one/"; done
echo "// mine" >> bloodbit/packages/bloodbit/parts.blood
! sh bloodbit/tools/update.sh > "$work/said" 2>&1 || fail "an engine with changes of its own was changed"
[ "$(git -C bloodbit describe --tags)" = v0.1.0 ] || fail "the engine moved although it had changes"
git -C bloodbit checkout -q .
sh bloodbit/tools/update.sh > "$work/said" 2>&1 || fail "the update failed"
[ "$(git -C bloodbit describe --tags)" = v9.0.0 ] || fail "the engine is not at the newest version"
grep -q "A new thing" "$work/said" || fail "the new things are not shown"
! grep -q "An old thing" "$work/said" || fail "old things are shown"
grep -q "game/game.blood:.*sphere" "$work/said" || fail "the changed name in the game is not found"
grep -q "1 of 2 changed names concern this game" "$work/said" || fail "a changed name is counted that the game does not have"
sh bloodbit/tools/update.sh | grep -q "is at 9.0.0 already" || fail "a second update does something"
echo "ok: an older game goes to the next version"
