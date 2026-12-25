#!/bin/sh
# Makes a finished game that starts on a computer without tools: `sh tools/pack.sh coins`, or in a game of your own `sh bloodbit/tools/pack.sh game`.
# The folder dist/NAME-linux (or dist/NAME-macos/NAME.app) gets the program, all shaders compiled, and the files of the game: the folder `assets`, and of an example the files beside its code.
set -e
. "$(dirname "$0")/env.sh"
name="$1"
[ -n "$name" ] || { echo "Give the name of the package with the game." >&2; exit 1; }
if [ "$(uname)" = Darwin ]; then
    to="dist/$name-macos/$name.app/Contents"; data="$to/Resources"; program="$to/MacOS"
else
    to="dist/$name-linux"; data="$to"; program="$to"
fi
[ ! -e "$to" ] || rm -r "$to"
mkdir -p "$program" "$data/engine/render" "$data/engine/engine"
blood build "$name.main" --release -o "$program/$name"
cp -r "$bloodbit/packages/render/shaders" "$data/engine/render/"
cp -r "$bloodbit/packages/engine/theme" "$data/engine/engine/"
cp "$bloodbit/LICENSE" "$data/LICENSE-bloodbit.txt"
cp "$bloodbit/THIRD_PARTY.md" "$data/"
[ ! -d assets ] || cp -r assets "$data/"
if [ -d "examples/$name" ]; then
    mkdir -p "$data/examples/$name"
    find "examples/$name" -type f ! -name '*.blood' -exec cp {} "$data/examples/$name/" \;
fi
if [ "$(uname)" = Darwin ]; then
    cp "$bloodbit/packages/gpu/vendor/moltenvk/libMoltenVK.dylib" "$program/"
    cp "$bloodbit/packages/gpu/vendor/moltenvk/LICENSE" "$data/LICENSE-moltenvk.txt"
    cat > "$to/Info.plist" <<END
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleName</key><string>$name</string>
<key>CFBundleExecutable</key><string>$name</string>
<key>CFBundleIdentifier</key><string>bloodbit.$name</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>LSMinimumSystemVersion</key><string>15.0</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
END
fi
BLOODBIT_SHADERS="$data/shaders" "$program/$name"
echo "The game is in $to"
