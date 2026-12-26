#!/bin/sh
# Makes a finished game that starts on a computer without tools: `sh tools/pack.sh coins`, or in a game of your own `sh bloodbit/tools/pack.sh game`.
# STEAMWORKS=FOLDER, the unpacked SDK of Steam, puts the library of Steam beside the program. On macOS the app is signed for this computer only, or with SIGN="Developer ID Application: ..."
# for all; NOTARY=PROFILE (of `xcrun notarytool store-credentials`) then asks Apple for its stamp. See docs/shipping.md.
# The folder dist/NAME-linux (or dist/NAME-macos/NAME.app) gets the program, all shaders compiled, and the files of the game: the folder `assets`, and of an example the files beside its code.
set -e
. "$(dirname "$0")/env.sh"
name="$1"
case "$2" in android|ios|ios-sim) . "$bloodbit/tools/mobile/pack.sh"; exit;; esac
[ -n "$name" ] || { echo "Give the name of the package with the game." >&2; exit 1; }
if [ "$(uname)" = Darwin ]; then
    to="dist/$name-macos/$name.app/Contents"; data="$to/Resources"; program="$to/MacOS"
else
    to="dist/$name-linux"; data="$to"; program="$to"
fi
[ ! -e "$to" ] || rm -r "$to"
mkdir -p "$program" "$data"
blood build "$name.main" --release -o "$program/$name"
sh "$bloodbit/tools/bit" data "$name" "$data"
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
for library in "$bloodbit"/packages/gpu/vendor/nri/lib/libnvidia-ngx-dlss.so.*; do
    [ ! -f "$library" ] || { cp "$library" "$program/"; cp "$bloodbit/packages/gpu/vendor/nri/LICENSE-DLSS.txt" "$data/"; }
done
if [ -n "$STEAMWORKS" ]; then
    if [ "$(uname)" = Darwin ]; then cp "$STEAMWORKS/redistributable_bin/osx/libsteam_api.dylib" "$program/"; else cp "$STEAMWORKS/redistributable_bin/linux64/libsteam_api.so" "$program/"; fi
fi
BLOODBIT_SHADERS="$data/shaders" "$program/$name"
if [ "$(uname)" = Darwin ]; then
    version="$(cat "$data/shaders/version")"
    [ -z "$version" ] || /usr/libexec/PlistBuddy -c "Add :CFBundleShortVersionString string $version" -c "Add :CFBundleVersion string $version" "$to/Info.plist"
    app="${to%/Contents}"
    if [ -n "$SIGN" ]; then set -- --options runtime --timestamp --sign "$SIGN"; else set -- --sign -; fi
    for library in "$program"/*.dylib; do codesign --force "$@" "$library"; done
    codesign --force "$@" "$app"
    codesign --verify --strict "$app"
    if [ -n "$NOTARY" ]; then
        ditto -c -k --keepParent "$app" "$app.zip"
        xcrun notarytool submit "$app.zip" --keychain-profile "$NOTARY" --wait
        xcrun stapler staple "$app"
        rm "$app.zip"
    fi
fi
echo "The game is in $to"
