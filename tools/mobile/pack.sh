# Makes the app of a game for a phone. `tools/bit pack NAME android|ios|ios-sim` calls it.
set -e
. "$(dirname "$0")/../env.sh"
name=$1
target=$2
case "$name" in ''|*[!a-zA-Z0-9_]*) echo "Use a package name with letters, digits and underscores" >&2; exit 1;; esac
if [ "$target" = ios ]; then
    : "${SIGN:?Set SIGN to the signing identity, or to - to try the build without one}"
    [ "$SIGN" = - ] || [ -f "${PROFILE:?Set PROFILE to the provisioning profile}" ] || { echo "There is no profile $PROFILE" >&2; exit 1; }
fi
out="$PWD/dist/$name-$target"
rm -rf "$out"
mkdir -p "$out/obj" "$out/assets/game"
sh "$bloodbit/tools/bit" data "$name" "$out/assets/game"
if [ "$target" = ios-sim ]; then
    shader="$out/assets/game/engine/render/shaders/surface_end.glsl"
    { echo "#define COMPARED_BY_HAND 1"; cat "$shader"; } >"$out/shader"
    mv "$out/shader" "$shader"
fi
blood build "$name.main" --release -o "$out/compiler"
if [ "$(uname)" = Darwin ]; then export DYLD_LIBRARY_PATH="$bloodbit/packages/gpu/vendor/moltenvk"; fi
BLOODBIT_RESOURCES="$out/assets/game" BLOODBIT_SHADERS="$out/assets/game/shaders" "$out/compiler"
said() { sed -n "s/^$1 //p" "$out/assets/game/shaders/window"; }
id=$(said id)
id=${id:-org.bloodbit.$name}
title=$(said title)
version=$(said version)
version=${version:-1.0}
icon=$(said icon)
for one in "assets/icon.png" "examples/$name/icon.png"; do if [ -z "$icon" ] && [ -f "$one" ]; then icon=$one; fi; done
games=
for one in "$PWD/assets/games-ids.xml" "$PWD/examples/$name/games-ids.xml"; do [ -n "$games" ] || [ ! -f "$one" ] || games=$one; done
# Both stores refuse a number that they have seen, so it is the minute of the build.
build=${BUILD:-$(($(date +%s) / 60))}
echo "$id" | grep -qE '^[a-zA-Z][a-zA-Z0-9_-]*(\.[a-zA-Z][a-zA-Z0-9_-]*)+$' || { echo "The id of the game in bloodbit.Window is \`$id\`. It is like com.example.coins" >&2; exit 1; }
case "$target $id" in
    android*-*) echo "Google takes no - in an id: $id" >&2; exit 1 ;;
    ios\ org.bloodbit.*) ;;
    ios\ *_*) echo "Apple takes no _ in an id: $id" >&2; exit 1 ;;
esac
if [ -n "$icon" ]; then
    [ -f "$icon" ] || { echo "There is no icon $icon, which bloodbit.Window names" >&2; exit 1; }
    icon=$PWD/$icon
fi
if [ "$target" = android ] && [ -n "${SIGN:-}" ] && [ "$SIGN" != - ]; then
    [ -f "$SIGN" ] || { echo "There is no key store $SIGN" >&2; exit 1; }
    : "${SIGN_PASSWORD:?Set SIGN_PASSWORD to the password of the key store}"
    store=$(cd "$(dirname "$SIGN")" && pwd)/$(basename "$SIGN")
fi
signed=debug
[ -z "${SIGN:-}" ] || [ "$SIGN" = - ] || signed=upload
printf 'id %s\ntitle %s\nversion %s\nbuild %s\nicon %s\nsigned %s\n' "$id" "$title" "$version" "$build" "$icon" "$signed" >"$out/app.txt"
blood build "$name.main" --target "$target-arm64" --emit ir -o "$out/ir"
cd "$out/obj"
sed 's/@main(/@bloodbit_game(/g' ../ir/*-entry.ll >entry.ll
rm ../ir/*-entry.ll
if [ "$target" != android ]; then . "$bloodbit/tools/mobile/ios.sh"; exit; fi
# Blood 0.0.23 uses the x64 futex number for timed waits on Android ARM64.
for shard in ../ir/*-shard_std_*.ll; do
    sed -i 's/@syscall(i64 %[^,]*, \(i64 %[^,]*, i32 128,\)/@syscall(i64 98, \1/' "$shard"
done
printf '%s\n' ../ir/*.ll entry.ll | xargs -P 6 -n 1 "${BLOOD_CC:-clang}" -target aarch64-linux-android28 -O1 -fPIC -c
. "$bloodbit/tools/mobile/android.sh"
