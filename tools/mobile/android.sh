#!/bin/sh
set -eu
sdk=${ANDROID_HOME:?Set ANDROID_HOME to the Android SDK}
ndk=${ANDROID_NDK_HOME:-$sdk/ndk/27.2.12479018}
bin=$ndk/toolchains/llvm/prebuilt/linux-x86_64/bin
build=$sdk/build-tools/35.0.0
jar=$sdk/platforms/android-35/android.jar
root=$bloodbit/.tools/android
mkdir -p "$root"
cd "$root"
cross() {
    source_dir=$1; build_dir=$2; shift 2
    cmake -G Ninja -S "$source_dir" -B "$build_dir" -DCMAKE_TOOLCHAIN_FILE="$ndk/build/cmake/android.toolchain.cmake" -DANDROID_ABI=arm64-v8a -DANDROID_PLATFORM=android-28 -DANDROID_SUPPORT_FLEXIBLE_PAGE_SIZES=ON -DCMAKE_BUILD_TYPE=Release "$@"
    cmake --build "$build_dir"
}
if [ ! -f sdl-build/libSDL3.so ]; then
    [ -d SDL ] || git clone -q --depth 1 -b release-3.4.20 https://github.com/libsdl-org/SDL SDL
    cross SDL sdl-build -DSDL_SHARED=ON -DSDL_STATIC=OFF -DSDL_TESTS=OFF -DSDL_EXAMPLES=OFF -DSDL_TEST_LIBRARY=OFF
fi
if [ ! -f NRI/_Bin/libNRI.a ]; then
    [ -d NRI ] || git clone -q --depth 1 -b v192 https://github.com/NVIDIA-RTX/NRI NRI
    cross NRI nri-build -DNRI_STATIC_LIBRARY=ON -DNRI_ENABLE_NVTX_SUPPORT=OFF -DNRI_ENABLE_NONE_SUPPORT=OFF -DNRI_ENABLE_WGPU_SUPPORT=OFF -DNRI_ENABLE_METAL_SUPPORT=OFF
fi
cd "$out"
abi=lib/arm64-v8a
mkdir -p "$abi" classes
cp "$root/sdl-build/libSDL3.so" "$abi/"
"$bin/aarch64-linux-android28-clang" -shared -fPIC -O2 -Wl,--no-undefined -Wl,-z,max-page-size=16384 -o "$abi/libmain.so" obj/*.o "$bloodbit/packages/gpu/nri.c" "$bloodbit/packages/window/sdl.c" "$bloodbit/packages/window/shop.c" "$bloodbit/packages/window/mobile.c" -I"$root/SDL/include" -I"$root/NRI/Include" "$abi/libSDL3.so" "$root/NRI/_Bin/libNRI.a" "$root"/nri-build/libNRI*.a -lc++_static -lc++abi -landroid -llog -lm -ldl
"$bin/llvm-strip" --strip-unneeded "$abi"/*.so
javac --release 17 -classpath "$jar" -d classes "$root"/SDL/android-project/app/src/main/java/org/libsdl/app/*.java "$bloodbit/tools/mobile/Game.java"
"$build/d8" --min-api 28 --lib "$jar" --output . $(find classes -name '*.class')
sed "s/GAME/$name/g" "$bloodbit/tools/mobile/AndroidManifest.xml" >AndroidManifest.xml
"$build/aapt" package -f -M AndroidManifest.xml -I "$jar" -A assets -F unsigned.apk
zip -q unsigned.apk classes.dex "$abi"/*.so
"$build/zipalign" -f 4 unsigned.apk aligned.apk
key="$root/debug.jks"
[ -f "$key" ] || keytool -genkeypair -keystore "$key" -storepass android -keypass android -alias androiddebugkey -keyalg RSA -validity 10000 -dname CN=AndroidDebug
"$build/apksigner" sign --ks "$key" --ks-pass pass:android --out "$name.apk" aligned.apk
"$build/apksigner" verify "$name.apk"
echo "$out/$name.apk"
