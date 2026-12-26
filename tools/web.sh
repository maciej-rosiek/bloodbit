#!/bin/sh
# Makes games for web browsers: `sh tools/web.sh cube coins`, or in a game of your own `sh bloodbit/tools/web.sh game`. Each folder dist/NAME-web is a whole static site.
# A folder `web` in the package goes there as well: icons and the like, and `head.html` with the title and what else belongs into the head of the page.
# Beside the tools of setup.sh it needs wasm-ld (Ubuntu: apt install lld, macOS: brew install lld) and Rust: the first run builds naga, which turns the shaders into those of browsers.
set -e
. "$(dirname "$0")/env.sh"
[ $# -gt 0 ] || { echo "Give the name of the package with the game." >&2; exit 1; }
sh "$bloodbit/tools/naga.sh"
export PATH="$bloodbit/.tools/naga/bin:$PATH"
if [ -z "$BLOOD_WASM_LD" ]; then
    for linker in "$HOME/.blood/lld/bin/wasm-ld" "$(command -v wasm-ld || true)" /opt/homebrew/opt/lld/bin/wasm-ld $(ls /usr/lib/llvm-*/bin/wasm-ld 2>/dev/null | sort -rV); do
        if [ -x "$linker" ]; then export BLOOD_WASM_LD="$linker"; break; fi
    done
fi

# The folder of a package: `game` may also lie deeper, as `racer/game` with the name `racer`.
folder_of() { grep -l "name: \"$1\"" "examples/$1/package.blood" "$1/package.blood" ./*/package.blood ./*/*/package.blood 2>/dev/null | head -1 | xargs dirname; }

write_entry() {
    lines=$(find "$(folder_of "$1")" -name '*.blood' 2>/dev/null | xargs grep -hoE 'impl bloodbit\.(Game|Crowd<[A-Za-z0-9_.]*>) for [A-Za-z0-9_]*' | head -1)
    game=$(echo "$lines" | sed -nE "s/.*Game for (.*)/$1.\\1/p; s/.*Crowd<(.*)> for (.*)/bloodbit.Herd<$1.\\1, $1.\\2>/p")
    [ -n "$game" ] || { echo "No 'impl bloodbit.Game for' in $1." >&2; exit 1; }
    deps="$deps, Dep { name: \"$1\", allow_ffi: true }"
    calls="$calls            \"$1\" => bloodbit.web_shaders<$game>(words[1])
"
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

# One program that knows the shaders of all these games, so that the engine compiles once for it.
write_shaders() {
    mkdir -p "$bloodbit/packages/entry_shaders"
    cat > "$bloodbit/packages/entry_shaders/package.blood" <<END
Package {
    name: "entry_shaders"
    deps: [Dep { name: "bloodbit", allow_ffi: true }$deps]
    ffi: Ffi { symbols: [] }
}
END
    cat > "$bloodbit/packages/entry_shaders/entry.blood" <<END
namespace entry_shaders

pub fn main() -> u8 needs { std.sys.Host } {
    let words = std.os.args()
    provide { std.tasks.PoolTasks } {
        match words[0] {
$calls            _ => 2
        }
    }
}
END
}

build_site() {
    to="dist/$1-web"
    [ ! -e "$to" ] || rm -r "$to"
    mkdir -p "$to"
    blood build "entry_$1" --target wasm32-unknown-unknown --emit cdylib --release -o "$to/game.wasm"
    sh "$bloodbit/tools/data.sh" "$1" "$to"
    cp "$bloodbit"/packages/web/page/* "$to/"
    own="$(folder_of "$1")/web"
    [ ! -d "$own" ] || cp "$own"/* "$to/"
    meter=
    [ ! -d "examples/$1" ] || meter=BLOODBIT_METER=1
    dist/web-shaders "$1" "$to/shaders"
    sh "$bloodbit/tools/bit" page "$to" $meter
    echo "The game is in $to. Try it: $bloodbit/tools/bit browser $to --serve"
}

ls "$bloodbit"/packages/entry_* >/dev/null 2>&1 && { echo "Another tools/web.sh runs, or one was stopped. Then delete the folders packages/entry_*." >&2; exit 1; }
# Before the entries are there: a workspace with the entry of another folder's game cannot build it.
sh "$bloodbit/tools/bit" > /dev/null
trap 'rm -r "$bloodbit"/packages/entry_*' EXIT
for name; do write_entry "$name"; done
write_shaders
blood build entry_shaders.main -o dist/web-shaders
for name; do build_site "$name"; done
