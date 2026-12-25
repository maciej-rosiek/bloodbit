#!/bin/sh
# Makes games for web browsers: `sh tools/web.sh cube coins`, or in a game of your own `sh bloodbit/tools/web.sh game`. Each folder dist/NAME-web is a whole static site.
# Beside the tools of setup.sh it needs wasm-ld (Ubuntu: apt install lld, macOS: brew install lld) and Rust: the first run builds naga, which turns the shaders into those of browsers.
set -e
. "$(dirname "$0")/env.sh"
[ $# -gt 0 ] || { echo "Give the name of the package with the game." >&2; exit 1; }
NAGA=31.0.1
naga="$bloodbit/.tools/naga/bin/naga"
[ -x "$naga" ] || cargo install naga-cli --version $NAGA --locked --root "$bloodbit/.tools/naga"
if [ -z "$BLOOD_WASM_LD" ]; then
    for linker in "$HOME/.blood/lld/bin/wasm-ld" "$(command -v wasm-ld || true)" /opt/homebrew/opt/lld/bin/wasm-ld $(ls /usr/lib/llvm-*/bin/wasm-ld 2>/dev/null | sort -rV); do
        if [ -x "$linker" ]; then export BLOOD_WASM_LD="$linker"; break; fi
    done
fi

write_entry() {
    lines=$(find "examples/$1" "$1" -name '*.blood' 2>/dev/null | xargs grep -hoE 'impl bloodbit\.(Game|Crowd<[A-Za-z0-9_.]*>) for [A-Za-z0-9_]*' | head -1)
    game=$(echo "$lines" | sed -nE "s/.*Game for (.*)/$1.\\1/p; s/.*Crowd<(.*)> for (.*)/bloodbit.Herd<$1.\\1, $1.\\2>/p")
    [ -n "$game" ] || { echo "No 'impl bloodbit.Game for' in $1." >&2; exit 1; }
    mkdir -p "$bloodbit/packages/entry_$1"
    cat > "$bloodbit/packages/entry_$1/package.blood" <<END
Package {
    name: "entry_$1"
    deps: [Dep { name: "web", allow_ffi: true }, Dep { name: "bloodbit", allow_ffi: true }, Dep { name: "$1", allow_ffi: true }]
    ffi: Ffi { symbols: ["start", "step"] }
}
END
    cat > "$bloodbit/packages/entry_$1/entry.blood" <<END
namespace entry_$1

@export("start") pub fn start() -> u64 {
    provide { std.Unsafe, bloodbit.Machine, web.Page, web.Files, web.Watch, web.Console, web.Address, web.Alone } { web.start<$game>() }
}

@export("step") pub fn step(at: u64) -> u32 {
    provide { std.Unsafe, bloodbit.Machine, web.Page, web.Files, web.Watch, web.Console, web.Address, web.Alone } { web.step<$game>(at) }
}
END
}

build_site() {
    to="dist/$1-web"
    [ ! -e "$to" ] || rm -r "$to"
    mkdir -p "$to/shaders"
    blood build "entry_$1" --target wasm32-unknown-unknown --emit cdylib --release -o "$to/game.wasm"
    blood build "$1.main" --dev -o "dist/$1"
    [ "$(uname)" != Darwin ] || cp "$bloodbit/packages/gpu/vendor/moltenvk/libMoltenVK.dylib" dist/
    BLOODBIT_SHADERS=".cache/web-shaders/$1" "dist/$1"
    for shader in ".cache/web-shaders/$1"/*.spv; do
        "$naga" --keep-coordinate-space "$shader" "$to/shaders/$(basename "$shader" .spv).wgsl" >/dev/null
    done
    sh "$bloodbit/tools/data.sh" "$1" "$to"
    cp "$bloodbit"/packages/web/page/* "$to/"
    (
        cd "$to"
        comma=""
        printf '{'
        for file in game.wasm $(find shaders engine examples assets -type f 2>/dev/null | sort); do
            printf '%s"%s": %d' "$comma" "$file" "$(wc -c < "$file")"
            comma=", "
        done
        printf '}\n'
    ) > "$to/files.json"
    echo "The game is in $to. Try it: node $bloodbit/tools/browser.mjs $to --serve"
}

ls "$bloodbit"/packages/entry_* >/dev/null 2>&1 && { echo "Another tools/web.sh runs, or one was stopped. Then delete the folders packages/entry_*." >&2; exit 1; }
trap 'rm -r "$bloodbit"/packages/entry_*' EXIT
for name; do write_entry "$name"; done
for name; do build_site "$name"; done
