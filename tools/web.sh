#!/bin/sh
# Makes a game for web browsers: `sh tools/web.sh cube`, or in a game of your own `sh bloodbit/tools/web.sh game`. The folder dist/NAME-web is a whole static site.
# Beside the tools of setup.sh it needs wasm-ld (Ubuntu: apt install lld, macOS: brew install lld) and Rust: the first run builds naga, which turns the shaders into those of browsers.
set -e
. "$(dirname "$0")/env.sh"
name="$1"
[ -n "$name" ] || { echo "Give the name of the package with the game." >&2; exit 1; }
NAGA=31.0.1
naga="$bloodbit/.tools/naga/bin/naga"
[ -x "$naga" ] || cargo install naga-cli --version $NAGA --locked --root "$bloodbit/.tools/naga"
if [ -z "$BLOOD_WASM_LD" ]; then
    for linker in "$HOME/.blood/lld/bin/wasm-ld" "$(command -v wasm-ld || true)" /opt/homebrew/opt/lld/bin/wasm-ld /usr/lib/llvm-*/bin/wasm-ld; do
        if [ -x "$linker" ]; then export BLOOD_WASM_LD="$linker"; break; fi
    done
fi
game=$(find "examples/$name" "$name" -name '*.blood' 2>/dev/null | xargs grep -ho 'impl bloodbit\.Game for [A-Za-z0-9_]*' | head -1 | sed 's/.* //')
[ -n "$game" ] || { echo "No 'impl bloodbit.Game for' in $name." >&2; exit 1; }
to="dist/$name-web"
[ ! -e "$to" ] || rm -r "$to"
mkdir -p "$to" "$bloodbit/packages/entry"
cat > "$bloodbit/packages/entry/package.blood" <<END
Package {
    name: "entry"
    deps: [Dep { name: "web", allow_ffi: true }, Dep { name: "bloodbit", allow_ffi: true }, Dep { name: "$name", allow_ffi: true }]
    ffi: Ffi { symbols: ["start", "step"] }
}
END
cat > "$bloodbit/packages/entry/entry.blood" <<END
namespace entry

@export("start") pub fn start() -> u64 {
    provide { std.Unsafe, bloodbit.Machine, web.Page, web.Files, web.Watch, web.Console, web.Address, web.Alone } { web.start<$name.$game>() }
}

@export("step") pub fn step(at: u64) -> u32 {
    provide { std.Unsafe, bloodbit.Machine, web.Page, web.Files, web.Watch, web.Console, web.Address, web.Alone } { web.step<$name.$game>(at) }
}
END
trap 'rm -r "$bloodbit/packages/entry"' EXIT
blood build entry --target wasm32-unknown-unknown --emit cdylib --release -o "$to/game.wasm"
blood build "$name.main" --dev -o "dist/$name"
[ "$(uname)" != Darwin ] || cp "$bloodbit/packages/gpu/vendor/moltenvk/libMoltenVK.dylib" dist/
compiled=".cache/web-shaders"
BLOODBIT_SHADERS="$compiled/$name" "dist/$name"
mkdir -p "$to/shaders"
for shader in "$compiled/$name"/*.spv; do
    "$naga" --keep-coordinate-space "$shader" "$to/shaders/$(basename "$shader" .spv).wgsl" >/dev/null
done
sh "$bloodbit/tools/data.sh" "$name" "$to"
cp "$bloodbit"/packages/web/page/* "$to/"
(cd "$to" && find shaders engine examples assets -type f 2>/dev/null | sort | sed 's/.*/  "&"/' | sed '$!s/$/,/' | { echo '['; cat; echo ']'; } > files.json)
echo "The game is in $to. Try it: node $bloodbit/tools/browser.mjs $to --serve"
