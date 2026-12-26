set -eu
sdk=iphoneos
slice=ios-arm64
triple=arm64-apple-ios17.4
if [ "$target" = ios-sim ]; then
    sdk=iphonesimulator
    slice=ios-arm64_x86_64-simulator
    triple=$triple-simulator
fi
SDKROOT=$(xcrun --sdk "$sdk" --show-sdk-path)
export SDKROOT
printf '%s\n' ../ir/*.ll entry.ll | xargs -P 4 -n 1 xcrun --sdk "$sdk" clang -target "$triple" -O1 -Wno-override-module -c
root=$bloodbit/.tools/$target
mkdir -p "$root"
cd "$root"
if [ ! -d MoltenVK ]; then
    sh "$bloodbit/tools/fetch.sh" https://github.com/KhronosGroup/MoltenVK/releases/download/v1.4.2/MoltenVK-all.tar 562a15a29bc358446a56a4091c5f7e08f604184187c1d34f712148b61ef17276 all.tar
    tar xf all.tar MoltenVK/LICENSE "MoltenVK/MoltenVK/dynamic/MoltenVK.xcframework/$slice/MoltenVK.framework"
fi
[ -d SDL ] || git clone -q --depth 1 -b release-3.4.20 https://github.com/libsdl-org/SDL SDL
if [ ! -d NRI ]; then
    git clone -q --depth 1 -b v192 https://github.com/NVIDIA-RTX/NRI NRI
    # Use MoltenVK on iOS, including the simulator, with the same loader settings as macOS.
    sed -i '' '/cmake_dependent_option(NRI_ENABLE_VK_SUPPORT/s/"NOT IOS" OFF)/"TRUE" ON)/;s/find_package(Vulkan REQUIRED)//' NRI/CMakeLists.txt
    sed -i '' 's|libvulkan.1.dylib|@executable_path/Frameworks/MoltenVK.framework/MoltenVK|' NRI/Source/Shared/SharedExternal.h
    sed -i '' 's|std::array<const char\*, 2> instanceExtensions = {\(.*\), VK_KHR_PORTABILITY_ENUMERATION_EXTENSION_NAME}|std::array<const char*, 1> instanceExtensions = {\1}|; /flags = VK_INSTANCE_CREATE_ENUMERATE_PORTABILITY_BIT_KHR/d' NRI/Source/Creation/Creation.cpp
    sed -i '' '/push_back(VK_KHR_PORTABILITY_ENUMERATION_EXTENSION_NAME)/d; /VK_INSTANCE_CREATE_ENUMERATE_PORTABILITY_BIT_KHR/d' NRI/Source/VK/DeviceVK.hpp
    # The card of the simulator cannot change the size of a corner while it draws. NRI then takes the one of the pipeline.
    [ "$target" = ios ] || sed -i '' 's/features.extendedDynamicState = ExtendedDynamicStateFeatures.extendedDynamicState;/features.extendedDynamicState = false;/' NRI/Source/VK/DeviceVK.hpp
fi
# All games share the build of SDL and NRI. Another SDK gets a build of its own.
build=$root/build-$(xcrun --sdk "$sdk" --show-sdk-version)
rm -rf "$build/$name.app"
cmake -G Ninja -S "$bloodbit/tools/mobile" -B "$build" -DCMAKE_SYSTEM_NAME=iOS -DCMAKE_OSX_ARCHITECTURES=arm64 -DCMAKE_OSX_SYSROOT="$SDKROOT" -DCMAKE_OSX_DEPLOYMENT_TARGET=17.4 -DCMAKE_BUILD_TYPE=Release -DROOT="$root" -DOUT="$out" -DGAME="$name"
cmake --build "$build" --target "$name"
app="$out/build/$name.app"
mkdir -p "$out/build"
cp -R "$build/$name.app" "$app"
mkdir -p "$app/Frameworks"
cp -R "$root/MoltenVK/MoltenVK/dynamic/MoltenVK.xcframework/$slice/MoltenVK.framework" "$app/Frameworks/"
cp -R "$out/assets/game" "$app/"
cp MoltenVK/LICENSE "$app/game/LICENSE-moltenvk.txt"
# Without a launch screen iOS shows the game small, between black bars.
/usr/libexec/PlistBuddy -c "Add :UILaunchScreen dict" -c "Add :UIApplicationSupportsIndirectInputEvents bool true" "$app/Info.plist"
if [ "$target" = ios ]; then
    cp "${PROFILE:?Set PROFILE to the provisioning profile}" "$app/embedded.mobileprovision"
    codesign --force --sign "${SIGN:?Set SIGN to the signing identity}" "$app/Frameworks/MoltenVK.framework"
    codesign --force --sign "$SIGN" --entitlements "${ENTITLEMENTS:?Set ENTITLEMENTS to the app entitlements}" "$app"
else
    codesign --force --sign - "$app/Frameworks/MoltenVK.framework"
    codesign --force --sign - "$app"
fi
echo "$app"
