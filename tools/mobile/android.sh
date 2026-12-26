#!/bin/sh
set -eu
sdk=${ANDROID_HOME:?Set ANDROID_HOME to the Android SDK}
ndk=${ANDROID_NDK_HOME:-$sdk/ndk/27.2.12479018}
bin=$ndk/toolchains/llvm/prebuilt/linux-x86_64/bin
gradle=9.9.4
root=$(cd "$bloodbit" && pwd)/.tools/android
mkdir -p "$root"
cd "$root"
if [ ! -x "gradle-$gradle/bin/gradle" ]; then
    sh "$bloodbit/tools/fetch.sh" "https://services.gradle.org/distributions/gradle-$gradle-bin.zip" b2e9488498a2495d12f499d55c9a16fc48b1961ef051d384e13276e333de9f9b gradle.zip
    unzip -q gradle.zip
    rm gradle.zip
fi
cross() {
    source_dir=$1; build_dir=$2; shift 2
    cmake -G Ninja -S "$source_dir" -B "$build_dir" -DCMAKE_TOOLCHAIN_FILE="$ndk/build/cmake/android.toolchain.cmake" -DANDROID_ABI=arm64-v8a -DANDROID_PLATFORM=android-28 -DANDROID_SUPPORT_FLEXIBLE_PAGE_SIZES=ON -DCMAKE_BUILD_TYPE=Release "$@"
    cmake --build "$build_dir"
}
[ -d SDL ] || git clone -q --depth 1 -b release-3.4.20 https://github.com/libsdl-org/SDL SDL
pause=SDL/src/video/android/SDL_androidevents.c
if [ ! -f sdl-build/libSDL3.so ] || grep -q 'if (Android_Paused) {' "$pause"; then
    rm -rf sdl-build
    # SDL 3.4.20 stops the game in the moment when the player leaves, and not one turn later as its comment says. In that turn the game saves.
    sed -i 's/if (Android_Paused) {/if (paused) {/' "$pause"
    cross SDL sdl-build -DSDL_SHARED=ON -DSDL_STATIC=OFF -DSDL_TESTS=OFF -DSDL_EXAMPLES=OFF -DSDL_TEST_LIBRARY=OFF
fi
if [ ! -f NRI/_Bin/libNRI.a ]; then
    [ -d NRI ] || git clone -q --depth 1 -b v192 https://github.com/NVIDIA-RTX/NRI NRI
    cross NRI nri-build -DNRI_STATIC_LIBRARY=ON -DNRI_ENABLE_NVTX_SUPPORT=OFF -DNRI_ENABLE_NONE_SUPPORT=OFF -DNRI_ENABLE_WGPU_SUPPORT=OFF -DNRI_ENABLE_METAL_SUPPORT=OFF
fi
cd "$out"
abi=lib/arm64-v8a
mkdir -p "$abi"
cp "$root/sdl-build/libSDL3.so" "$abi/"
"$bin/aarch64-linux-android28-clang" -shared -fPIC -O2 -Wl,--no-undefined -Wl,-z,max-page-size=16384 -o "$abi/libmain.so" obj/*.o "$bloodbit/packages/gpu/nri.c" "$bloodbit/packages/window/sdl.c" "$bloodbit/packages/window/mobile.c" "$bloodbit/packages/window/android.c" -I"$root/SDL/include" -I"$root/NRI/Include" "$abi/libSDL3.so" "$root/NRI/_Bin/libNRI.a" "$root"/nri-build/libNRI*.a -lc++_static -lc++abi -landroid -llog -lm -ldl
mkdir -p res/values
xml() { printf '%s' "$1" | sed "s/&/\&amp;/g; s/</\&lt;/g; s/[\"'\\\\@?]/\\\\&/g"; }
words="<string name=\"app_name\">$(xml "$title")</string>"
parts=
if [ -n "$games" ]; then
    cp "$games" res/values/games.xml
    parts=-Pgames
else words="$words<string name=\"app_id\">0</string>"; fi
[ -z "$(find assets/game -name offers.toml)" ] || parts="$parts -Pbilling"
[ -z "$(said reports)" ] || parts="$parts -Preports"
echo "<resources>$words</resources>" >res/values/words.xml
picture=@android:drawable/sym_def_app_icon
if [ -n "$icon" ]; then
    "$bloodbit/tools/bit" icon "$icon" android "$out/res"
    picture=@mipmap/icon
fi
key=$root/debug.jks
[ -f "$key" ] || keytool -genkeypair -keystore "$key" -storepass android -keypass android -alias androiddebugkey -keyalg RSA -validity 10000 -dname CN=AndroidDebug
# With SIGN the bundle for Google Play, otherwise an app that `adb` installs.
if [ -n "${SIGN:-}" ]; then task=bundleRelease made=bundle/release/game-release.aab file=$name.aab; else task=assembleDebug made=apk/debug/game-debug.apk file=$name.apk; fi
"$root/gradle-$gradle/bin/gradle" -q -p "$bloodbit/tools/mobile/android" --project-cache-dir "$root/cache/$name" "$task" -Pout="$out" -Psdl="$root/SDL" -Pndk="$ndk" -Pid="$id" -Pversion="$version" -Pbuild="$build" -Picon="$picture" -PdebugStore="$key" ${store:+-Pstore="$store"} $parts
cp "gradle/outputs/$made" "$file"
echo "$out/$file"
