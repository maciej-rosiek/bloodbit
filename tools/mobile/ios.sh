set -eu
sdk=iphoneos
slice=ios-arm64
triple=arm64-apple-ios17.4
if [ "$target" = ios-sim ]; then
    sdk=iphonesimulator
    slice=ios-arm64_x86_64-simulator
    triple=$triple-simulator
fi
if [ "$target" = ios ] && [ "$(xcrun --sdk iphoneos --show-sdk-version | cut -d. -f1)" -lt 26 ]; then
    echo "Apple takes only apps made with Xcode 26 or newer. xcode-select chooses one." >&2
    exit 1
fi
echo "$version" | grep -qE '^[0-9]+(\.[0-9]+){0,2}$' || { echo "Apple takes a version like 1.2.3, and bloodbit.Window has \`$version\`" >&2; exit 1; }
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
cmake -G Ninja -S "$bloodbit/tools/mobile" -B "$build" -DCMAKE_SYSTEM_NAME=iOS -DCMAKE_OSX_ARCHITECTURES=arm64 -DCMAKE_OSX_SYSROOT="$SDKROOT" -DCMAKE_OSX_DEPLOYMENT_TARGET=17.4 -DCMAKE_BUILD_TYPE=Release -DROOT="$root" -DOUT="$out" -DGAME="$name" -DID="$id" -DTITLE="$title" -DVERSION="$version" -DBUILD="$build"
cmake --build "$build" --target "$name"
app="$out/build/$name.app"
mkdir -p "$out/build"
cp -R "$build/$name.app" "$app"
mkdir -p "$app/Frameworks"
cp -R "$root/MoltenVK/MoltenVK/dynamic/MoltenVK.xcframework/$slice/MoltenVK.framework" "$app/Frameworks/"
cp -R "$out/assets/game" "$app/"
cp MoltenVK/LICENSE "$app/game/LICENSE-moltenvk.txt"
cp "$bloodbit/tools/mobile/PrivacyInfo.xcprivacy" "$app/"
# A report after a crash has the tape of the player, so both kinds of data stand in the paper for Apple.
if [ -n "$(said reports)" ]; then
    at=0
    for kind in CrashData GameplayContent; do
        collected() { /usr/libexec/PlistBuddy -c "Add :NSPrivacyCollectedDataTypes:$at$1" "$app/PrivacyInfo.xcprivacy"; }
        collected " dict"
        collected ":NSPrivacyCollectedDataType string NSPrivacyCollectedDataType$kind"
        collected ":NSPrivacyCollectedDataTypeLinked bool false"
        collected ":NSPrivacyCollectedDataTypeTracking bool false"
        collected ":NSPrivacyCollectedDataTypePurposes array"
        collected ":NSPrivacyCollectedDataTypePurposes: string NSPrivacyCollectedDataTypePurposeAppFunctionality"
        at=$((at + 1))
    done
fi
# Without a launch screen iOS shows the game small, between black bars. The store wants to know the devices, and on an iPad all four directions.
info() { /usr/libexec/PlistBuddy -c "Add :$1" "$app/Info.plist"; }
info "CFBundleDisplayName string $title"
info "UILaunchScreen dict"
info "UIApplicationSupportsIndirectInputEvents bool true"
info "LSRequiresIPhoneOS bool true"
info "MinimumOSVersion string 17.4"
info "UIDeviceFamily array"; info "UIDeviceFamily: integer 1"; info "UIDeviceFamily: integer 2"
info "UIRequiredDeviceCapabilities array"; info "UIRequiredDeviceCapabilities: string arm64"; info "UIRequiredDeviceCapabilities: string metal"
info "UISupportedInterfaceOrientations array"
for way in Portrait PortraitUpsideDown LandscapeLeft LandscapeRight; do info "UISupportedInterfaceOrientations: string UIInterfaceOrientation$way"; done
if [ -n "$icon" ]; then
    "$bloodbit/tools/bit" icon "$icon" ios "$out/Assets.xcassets"
    xcrun actool "$out/Assets.xcassets" --compile "$app" --platform "$sdk" --minimum-deployment-target 17.4 --target-device iphone --target-device ipad --app-icon AppIcon --output-partial-info-plist "$out/icon.plist" >"$out/icon.txt" || { cat "$out/icon.txt" >&2; exit 1; }
    /usr/libexec/PlistBuddy -c "Merge $out/icon.plist" "$app/Info.plist"
fi
if [ "$target" = ios-sim ]; then
    codesign --force --sign - "$app/Frameworks/MoltenVK.framework"
    codesign --force --sign - "$app"
    echo "$app"
    exit
fi
# With which tools the app was made: Xcode writes this, and the store refuses an app without it.
of_sdk() { xcodebuild -version -sdk iphoneos "$1"; }
info "CFBundleSupportedPlatforms array"; info "CFBundleSupportedPlatforms: string iPhoneOS"
info "DTPlatformName string iphoneos"
info "DTPlatformVersion string $(of_sdk PlatformVersion)"
info "DTPlatformBuild string $(of_sdk ProductBuildVersion)"
info "DTSDKName string iphoneos$(of_sdk SDKVersion)"
info "DTSDKBuild string $(of_sdk ProductBuildVersion)"
info "DTXcode string $(xcodebuild -version | awk '/^Xcode/ { split($2, part, "."); printf "%02d%d%d", part[1], part[2], part[3] }')"
info "DTXcodeBuild string $(xcodebuild -version | awk '/^Build/ { print $3 }')"
info "DTCompiler string com.apple.compilers.llvm.clang.1_0"
info "BuildMachineOSBuild string $(sw_vers -buildVersion)"
rights=${ENTITLEMENTS:-}
cloud=com.apple.developer.ubiquity-kvstore-identifier
if [ "$SIGN" != - ] || [ -n "${PROFILE:-}" ]; then
    cp "$PROFILE" "$app/embedded.mobileprovision"
    security cms -D -i "$PROFILE" >"$out/profile.plist"
    if [ -z "$rights" ]; then
        # The profile says what the app may do. One for many apps ends with a star, where the name of this app belongs.
        rights=$out/rights.plist
        plutil -extract Entitlements xml1 -o "$rights" "$out/profile.plist"
        whole=$(/usr/libexec/PlistBuddy -c "Print :application-identifier" "$rights")
        case "$whole" in *'*') /usr/libexec/PlistBuddy -c "Set :application-identifier ${whole%%.*}.$id" "$rights" ;; esac
        store=$(/usr/libexec/PlistBuddy -c "Print :$cloud" "$rights" 2>/dev/null) || store=
        case "$store" in *'*') /usr/libexec/PlistBuddy -c "Set :$cloud ${store%%.*}.$id" "$rights" ;; esac
    fi
fi
# What the app may use of Game Center and iCloud, for packages/window/apple.m.
info "BloodbitShop array"
[ -z "$rights" ] || ! /usr/libexec/PlistBuddy -c "Print :com.apple.developer.game-center" "$rights" >/dev/null 2>&1 || info "BloodbitShop: string games"
[ -z "$rights" ] || ! /usr/libexec/PlistBuddy -c "Print :$cloud" "$rights" >/dev/null 2>&1 || info "BloodbitShop: string cloud"
codesign --force --sign "$SIGN" "$app/Frameworks/MoltenVK.framework"
codesign --force --sign "$SIGN" ${rights:+--entitlements "$rights"} "$app"
codesign --verify --strict "$app"
mkdir -p "$out/ipa/Payload"
cp -R "$app" "$out/ipa/Payload/"
(cd "$out/ipa" && zip -qry "$out/$name.ipa" Payload)
rm -r "$out/ipa"
echo "$out/$name.ipa"
