# Platforms

| | Linux | Windows | macOS | Web |
| --- | --- | --- | --- | --- |
| Draws with | Vulkan | Vulkan | Vulkan over Metal (MoltenVK) | WebGPU |
| Window, keys, gamepads, sound | SDL | SDL | SDL | the page itself |
| Setup | `sh tools/setup.sh` | `tools\bloodbit.ps1 setup` | `sh tools/setup.sh` | the same as on the system where you build it, with `wasm-ld` and Rust |
| Run an example | `sh tools/run.sh cube` | `tools\bloodbit.ps1 run cube` | `sh tools/run.sh cube` | `tools/bit web cube`, then `tools/bit browser dist/cube-web --serve` |
| Finished game | `tools/bit pack cube` | `tools\bloodbit.ps1 bit pack cube` | `tools/bit pack cube` | the folder of `tools/bit web` is the whole site |
| Checked by the CI on | Ubuntu 24.04, x86-64 | Windows Server 2025, x86-64 | macOS 15, Apple silicon | Chrome with SwiftShader: `cube`, built on Linux and on Windows |

`.github/workflows/check.yml` does this on Linux, Windows and macOS after each push: build, tests, a picture of each example, a comparison
with `docs/pictures`, a real window with the right colours, and a finished game that starts without any tool. On Windows also a page, played in Chrome. `site.yml` builds the
pages that a push changes, plays `cube` in Chrome, and puts them on [the site](https://bloodbit.maciej-rosiek.workers.dev).

## Real cards and software

| System | Software drawing (CI) | Real card |
| --- | --- | --- |
| Linux | lavapipe | NVIDIA RTX 3070 |
| Windows | lavapipe, the MinGW build of Mesa | nobody tried Windows itself. The Windows program with Wine 11.0 on Linux, NVIDIA RTX 3070: all 39 examples give the pictures of `docs/pictures`, no window tried |
| macOS | the virtual Metal card of the runner | Apple M4 Pro, macOS 27.2: all 24 examples give the pictures of `docs/pictures` |
| Web | SwiftShader in Chrome | NVIDIA RTX 3070, Chrome on Linux: the same pixels as the native program |

## What each system needs

**Linux.** glibc 2.27 or newer. `tools/setup.sh` names the packages. ARM: Blood has a build for it, bloodbit was not tried there.

**Windows.** Windows 10 or 11 with a Vulkan 1.2 driver; the drivers of NVIDIA, AMD and Intel bring it. Blood calls its Windows
support [experimental](https://github.com/anomalyco/blood/blob/v0.0.23/docs/targets.md). A finished game brings the C runtime of Microsoft.
A processor without AVX2 needs a build with `BLOOD_CPU=x86-64`. The MSVC builds of lavapipe (25.3.6 to 26.3.3) crash in their own
compiled shaders; `tools/software-vulkan.ps1` takes the MinGW build.

**macOS.** macOS 15 on Apple silicon. First `xcode-select --install` and `brew install cmake ninja`, then `sh tools/setup.sh`. `tools/env.sh` takes the
SDK of the chosen Xcode; for another one set `SDKROOT`. Blood can compile for Intel, but does not test it, and neither do we. A finished game is an `.app`
with MoltenVK inside. Without a certificate it is signed for the own computer only, so macOS asks other players before the first start: [signed programs](shipping.md). Khronos
[does not develop MoltenVK any more](https://github.com/KhronosGroup/MoltenVK) and recommends KosmicKrisp for Apple silicon. It is a
Vulkan driver too, so a change later touches only the setup.

**Web.** A browser with WebGPU, and an address with `https://` or `localhost`. A page that cannot run says why. One finger is the left mouse
button and two fingers are the wheel; `app.touch` adds a stick and buttons. A hidden Chrome with touch tried it, and Chrome on a phone with Android showed `glow`.

- The same Blood code runs as WebAssembly. `packages/web/page/gpu.js` gives the `gpu` package WebGPU in place of Vulkan, and
  `window.js` gives the page in place of SDL. The game itself does not change.
- `wasm-ld` comes with LLVM on Windows, with `apt install lld` on Ubuntu and with `brew install lld` on macOS. On Windows the command is `tools\bloodbit.ps1 bit web cube`.
- `tools/bit web` turns the compiled Vulkan shaders into WGSL with [naga](https://github.com/gfx-rs/wgpu/tree/trunk/naga).
- One thread, so sound is mixed between frames. A frame that takes longer than 90 ms can tear the sound.
- The page gets all files of the game before the start: four compressed packs (code, engine, shaders, its own data), 1.5 to 2 MB for an
  example. A hash in each name lets browsers keep them for ever; `tools/bit site` writes this rule for Cloudflare. What `app.save` keeps goes into the IndexedDB of the browser.
- A game cannot read its own picture back; `tools/bit browser` takes pictures from outside.
- Sound starts after the first click, touch or key. This is a rule of the browsers.

## What Blood supports

From the [targets of Blood 0.0.23](https://github.com/anomalyco/blood/blob/v0.0.23/docs/targets.md):

| Target | State in Blood |
| --- | --- |
| `linux-x64`, `macos-arm64` | tested in its CI |
| `windows-x64` | experimental, tested in its CI |
| `wasm32-unknown-unknown` | tested in its CI, one thread |
| `linux-arm64` | has a release |
| `macos-x64`, Windows on ARM | only compiled from another system |

## Phones

The native port is in progress in [#61](https://github.com/maciej-rosiek/bloodbit/issues/61). Games keep the same entry point, assets, actions and saves. The packer compiles the shaders on the host. SDL calls the game with the files in the app and a separate writable folder. Use `app.action`, `app.touch` and `app.fingers()` as on the web.

### Android from Linux x86-64

Run the usual setup first. Set `ANDROID_HOME` to the SDK. Install JDK 21, zip, Clang with ARM64 support and these packages with the SDK manager.

```sh
sdkmanager 'platform-tools' 'platforms;android-35' 'build-tools;35.0.0' 'ndk;27.2.12479018' emulator 'system-images;android-35;google_apis;x86_64'
avdmanager create avd -n bloodbit35 -d pixel_6 -k 'system-images;android-35;google_apis;x86_64'
emulator -avd bloodbit35 -gpu lavapipe -no-snapshot -no-window
```

In another shell, after Android starts, run the following. Substitute `cube` for `coins` throughout for the smaller example.

```sh
tools/bit pack coins android
adb install -r dist/coins-android/coins.apk
adb shell am start -W -n org.bloodbit.coins/org.bloodbit.Game
adb exec-out screencap -p >dist/coins-phone.png
```

This makes a debug-signed ARM64 APK. Keep the key in `.tools/android/debug.jks` to update an installed game. The Google APIs image above translates ARM64. The game needs Vulkan 1.2 and the extensions required by NRI. On the Android 15 emulator with Lavapipe, cube and coins drew pictures, a swipe collected a coin, the pause button opened the menu returning from Home kept the score, and the subtitle setting survived a force-stop. SwiftShader gave a black picture on the same host. No physical phone has been checked.

### iOS from an Apple silicon Mac

It needs Xcode with an iOS Simulator runtime, CMake and Ninja. When Xcode is new, `sudo xcodebuild -runFirstLaunch` once; without it `xcodebuild` finds no simulator.

```sh
tools/bit coins phone          # builds, installs, starts, waits 6 seconds, answers
tools/bit coins phone for 20   # waits longer
```

The answer is a picture (`dist/phones/coins.png`), the mean and the slowest time of a frame, and what the game wrote. It takes the iPhone simulator that is open, or opens the first one. When nothing changed it takes about 5 seconds, after a change of the code about 15, and the first time in a checkout about a minute, because it builds SDL and NRI. The simulator draws with the card of the Mac, so its times say nothing about a phone.

`tools/bit coins phone ios` does the same on a connected iPhone, with its name in `PHONE` and signed as below. Xcode has no command for a picture of a phone, so that answer has the times and the words only. **Nobody has tried it on an iPhone yet.** By hand: `tools/bit pack coins ios-sim`, then `xcrun simctl install booted dist/coins-ios-sim/build/coins.app` and `xcrun simctl launch booted org.bloodbit.coins`.

The `phones` workflow does this with cube and coins. The card of the simulator is an old one: it cannot change the size of a vertex while it draws and takes no draws from a buffer, so both are switched off there. MoltenVK also stops there when it uses the argument buffers of Metal, so `mobile.c` switches them off. It has no sampler that compares depths, so `pack ios-sim` gives the shaders `COMPARED_BY_HAND`, and they compare the depths of a shadow themselves. `sh tools/mobile/touch/run.sh DEVICE FOLDER` plays coins there with fingers: the stick, the pause menu, sleep and wake, a turned phone, and a setting that stays after a new start. It reads the words on each picture, and the log says whether the loudspeaker takes sound after the start and after the sleep. SDL gives the events of sleep only to a watcher (`SDL_AddEventWatch`), never to the queue. When `xcodebuild` finds no simulator and says "iOS 26.0 is not installed", although `xcrun simctl list runtimes` has it, Xcode wants another build of it: `xcrun simctl runtime match set iphoneos26.0 BUILD` takes the one that is there.

#### A true iPhone

`tools/bit pack coins ios` makes the app and `dist/coins-ios/coins.ipa`. You need Xcode 26 or newer and an account of Apple:

1. In Xcode, Settings, Accounts: add the account, then Manage Certificates, "Apple Development". `security find-identity -v -p codesigning` shows its name.
2. On the iPhone: Settings, Privacy & Security, Developer Mode. Connect it, and take its name from `xcrun devicectl list devices`.
3. On [the page of Apple](https://developer.apple.com/account/resources): register the iPhone and the ID `org.bloodbit.coins`, make a profile of the kind "iOS App Development", and download it.
4. `PROFILE=~/coins.mobileprovision SIGN="Apple Development: ..." PHONE="my iPhone" tools/bit coins phone ios`

What the app may do comes from the profile; `ENTITLEMENTS=file` says something else. `SIGN=-` alone tries the build without an account; no phone takes that app. The CI does this for `coins`. **Not tried:** a certificate of Apple, a profile of Apple, and a true iPhone, so also its speed, memory and heat. Safe areas are open ([#93](https://github.com/maciej-rosiek/bloodbit/issues/93)).
