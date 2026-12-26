# Platforms

| | Linux | Windows | macOS | Web |
| --- | --- | --- | --- | --- |
| Draws with | Vulkan | Vulkan | Vulkan over Metal (MoltenVK) | WebGPU |
| Window, keys, gamepads, sound | SDL | SDL | SDL | the page itself |
| Setup | `sh tools/setup.sh` | `tools\bloodbit.ps1 setup` | `sh tools/setup.sh` | the same as on the system where you build it, with `wasm-ld` and Rust |
| New game | `sh tools/new.sh ../my-game` | `tools\bloodbit.ps1 new ..\my-game` | `sh tools/new.sh ../my-game` | the same game |
| Run an example | `sh tools/run.sh cube` | `tools\bloodbit.ps1 run cube` | `sh tools/run.sh cube` | `tools/bit web cube`, then `tools/bit browser dist/cube-web --serve` |
| Finished game | `tools/bit pack cube` | `tools\bloodbit.ps1 bit pack cube` | `tools/bit pack cube` | the folder of `tools/bit web` is the whole site |
| Checked by the CI on | Ubuntu 24.04, x86-64 | Windows Server 2025, x86-64 | macOS 15, Apple silicon | Chrome with SwiftShader: `cube`, built on Linux and on Windows |

`.github/workflows/check.yml` does this on Linux and Windows and `check-macos.yml` on macOS after each push: build, tests, a picture of each example, a comparison
with `docs/pictures`, a real window with the right colours, and a finished game that starts without any tool. On Windows also a page, played in Chrome. `site.yml` builds the
pages that a push changes, plays `cube` in Chrome, and puts them on [the site](https://anything-that-has-blood.github.io/bloodbit).

## Real cards and software

| System | Software drawing (CI) | Real card |
| --- | --- | --- |
| Linux | lavapipe | NVIDIA RTX 3070 |
| Windows | lavapipe, the MinGW build of Mesa | nobody tried Windows itself. The Windows program with Wine 11.0 on Linux, NVIDIA RTX 3070: all 39 examples give the pictures of `docs/pictures`, no window tried |
| macOS | the virtual Metal card of the runner | Apple M4 Pro, macOS 27.2: all 24 examples give the pictures of `docs/pictures` |
| Web | SwiftShader in Chrome | NVIDIA RTX 3070, Chrome on Linux: the same pixels as the native program |

## What each system needs

**Linux.** `git`, `curl` and `clang` 16 or newer. The ready C libraries and `tools/bit` are made on glibc 2.35 (Ubuntu 22.04) and work on newer ones; on an older or another system the setup builds them, and `tools/setup.sh` names the packages for it.
Blood itself needs glibc 2.27. ARM: Blood has a build for it, bloodbit was not tried there.

**Windows.** Git, LLVM and the Visual Studio Build Tools; the top of `tools/bloodbit.ps1` has the line for `winget`. Windows 10 or 11 with a Vulkan 1.2 driver; the drivers of NVIDIA, AMD and Intel bring it. Blood calls its Windows
support [experimental](https://github.com/anomalyco/blood/blob/v0.0.23/docs/targets.md). A finished game brings the C runtime of Microsoft.
A processor without AVX2 needs a build with `BLOOD_CPU=x86-64`. The MSVC builds of lavapipe (25.3.6 to 26.3.3) crash in their own
compiled shaders; `tools/software-vulkan.ps1` takes the MinGW build.

**macOS.** macOS 15 on Apple silicon. First `xcode-select --install`, then `sh tools/setup.sh`. `tools/env.sh` takes the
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
- The page gets all files of the game before the start: four compressed packs (code, engine, shaders, its own data), 2.7 to 3 MB for an
  example. A hash in each name lets browsers keep them for ever, when your server sends such a rule. GitHub Pages, which has our site, lets them keep a file for 10 minutes. What `app.save` keeps goes into the IndexedDB of the browser.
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

The native port is in progress in [#61](https://github.com/anything-that-has-blood/bloodbit/issues/61). Games keep the same entry point, assets, actions and saves. The packer compiles the shaders on the host. SDL calls the game with the files in the app and a separate writable folder. Use `app.action`, `app.touch` and `app.fingers()` as on the web.

### What a phone does for a game

[`pocket`](../examples/pocket/pocket.blood) uses all of it. A system that cannot do one of them does nothing, so the game asks no question about the system.

| Call | Android and iPhone | In a browser | Windows, macOS, Linux |
| --- | --- | --- | --- |
| `app.rumble(0.4, 0.8, 0.08)` | the phone shakes; with a gamepad, the gamepad does | the same, not in Safari | the gamepad |
| `app.open_page("https://...")` | the browser of the system | a new tab | the browser of the system |
| `app.share("I won", true)` | the sheet of the system, with the words and the picture of the window | the sheet of the system, words only | nothing |
| `app.ask_review()` | Google Play or the App Store shows its question a few times a year, when it wants | nothing | nothing |
| `app.remind("mill", "The mill is full", "Fetch the flour", 3600.0)` | a notification at that time, also when the game is closed or the phone started again. No server | nothing | nothing |
| `app.forget_reminder("mill")` | takes it back | nothing | nothing |

- The first reminder asks the player for the right to send them. So give the first one after the player did something that takes time, not at the start. Without the right nothing comes.
- A reminder does not show while the player is in the game. Android may be some minutes late to save the battery.
- A game without a window (`tools/bit`, tests) asks nothing of the system. A test reads the wishes of the turn: `trial.app.wished() == [.Review]`.

**Tried on the emulator:** the phone shakes for 80 ms, the sheet shows the words and the picture, the page opens, the question for the right comes, and the notification comes after a minute with the game in the background. The question for a review reaches the library of Google, but the emulator has no Google Play. **Not tried:** a true phone.

### Tilt

`app.tilts()` asks the phone how it is held, and [`marble`](../examples/marble/marble.blood) rolls with `app.input.tilt()`. It works in the apps for Android and the iPhone and in the browser of a phone, upright and on each side.

- Nothing of it runs before `app.tilts()`, because the sensors cost battery. No right is needed in the apps.
- A browser may ask the player, as Safari and new versions of Chrome do, at the first touch after `app.tilts()`, and only on a page with `https://`. Without the yes the tilt stays 0, so leave the player another way to steer.
- All of it stands on the tape. `tools/bit marble tilt 1 0 for 0.7 look` tilts a phone without one.
- A trembling hand does not keep a picture awake that [stands still](#heat-and-battery).

**Tried on the emulator** with its own sensors, upright and on its side, and on the page with events made by hand. **Not tried:** a true phone, so also the turns (`app.input.swung`) of a true gyro, and Safari.

### Heat and battery

The engine does this by itself in each game with a window:

- **A limit for frames.** A phone starts with 60 a second, other computers with as many as the screen shows. A calm game takes less: `app.menu.ui.screen.most_frames = 30` in `start`; 0 is no limit. On a screen with 90 or 120 pictures a second Android gets the wish for a fitting pace, so that the frames come evenly.
- **Fewer pixels when the phone gets hot.** Once a second the engine asks the system (`app.menu.ui.screen.heat`, 0 to 6). At 1, 2 and 3 the world has 85, 70 and 55 % of its pixels each way, and from 3 on, where the system itself makes the phone slower, at most 30 frames come. Menus keep all pixels. After 20 cooler seconds the engine goes back. It multiplies what the game and the setting "Picture" chose.
- **A picture that stands still costs less.** When for one second nothing moves and the player does nothing, 15 frames a second come: a pause menu, a board game that waits. The next touch or key ends it at once. A game with a shader that reads `TIME` counts as moving until it is paused, and so does one that gives a node a place in each turn, also when the place is the same.

`tools/bit GAME report` and the panel behind `debug` (`BLOODBIT_METER=1`) say what the limit is: the frames a second, the heat, the card or the processor. A browser chooses its pace itself and tells no heat, so the engine does none of this there.

To try heat on the emulator: `adb shell cmd thermalservice override-status 3`, then `reset`. With `BLOODBIT_MEASURE=1` the log has the frames, the heat and the pixels.

**Tried on the emulator** with coins: at heat 2 it draws 70 % of the pixels each way, at 4 55 %, and all of them again 20 seconds after the heat went away; the pause menu runs with 15 frames. **Not tried:** a true phone, so how much cooler it stays is not known.

### Android from Linux x86-64

Run the usual setup first. Install JDK 21 (or 17), zip, unzip, Clang with ARM64 support, and the [command line tools of Android](https://developer.android.com/studio#command-line-tools-only). Set `ANDROID_HOME` to the SDK, and get these packages with its `sdkmanager`. Gradle comes by itself at a fixed version.

```sh
sdkmanager 'platform-tools' 'platforms;android-36' 'build-tools;36.0.0' 'ndk;27.2.12479018'
```

**A phone:** in Settings, About, press the build number seven times. Then Developer options, USB debugging. Connect it and accept the question on the phone. **Without a phone**, an emulator:

```sh
sdkmanager emulator 'system-images;android-35;google_apis;x86_64'
avdmanager create avd -n bloodbit35 -d pixel_6 -k 'system-images;android-35;google_apis;x86_64'
emulator -avd bloodbit35 -gpu lavapipe -no-snapshot -no-window
```

Then one command builds, installs, starts, waits 6 seconds and answers:

```sh
tools/bit coins phone
tools/bit coins phone for 20      # waits longer
PHONE=R5CT... tools/bit coins phone   # one of several; `adb devices` has the names
```

The answer is a picture (`dist/phones/coins.png`), the memory, the heat (0 to 6; from 3 on the system slows the phone down) and the temperature of the battery, the mean and the slowest time of a frame, and what the game wrote. When nothing changed it takes about 10 seconds, after a change of the code about a minute. When the game ended by itself, `dist/phones/coins-system.txt` has the log of the whole phone.

- `tools/bit pack coins android` alone makes `dist/coins-android/coins.apk` with a key for tests. Keep `.tools/android/debug.jks`: with another key the phone refuses the update. [Google Play](shipping.md#google-play) gets a bundle with a key of your own.
- All variables of [a run without a window](engine.md#run-without-a-window) work: `adb shell am start -n org.bloodbit.coins/org.bloodbit.Game --es BLOODBIT_METER 1`. An app for players does not listen to them.
- What a game writes stands in the log of Android under the name `bloodbit`: `adb logcat -s bloodbit`.
- To see a notch on the emulator: `adb shell cmd overlay enable com.android.internal.display.cutout.emulation.tall`. Its keyboard comes only after `adb shell settings put secure show_ime_with_hard_keyboard 1`.
- The back button of the phone is Escape for the game, so it opens the pause menu.
- A phone without Vulkan 1.2 gets the words "This phone cannot run the game", and Google Play does not offer the game there. Tried on an emulator without Vulkan.
- The image `google_apis` translates ARM64. Its times say nothing about a phone, because the processor paints. SwiftShader gave a black picture here, Lavapipe a right one.

**Tried on the emulator** with Android 15: cube and coins draw, a swipe collects a coin, the pause menu opens and keeps away from the notch, also after the phone turns, the keyboard writes into the field of `paint`, the count stays after Home and back, and a setting stays after a full stop. **Nobody has tried it on a true phone yet**, so its speed, heat and sound are not known.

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

What the app may do comes from the profile; `ENTITLEMENTS=file` says something else. `SIGN=-` alone tries the build without an account; no phone takes that app. The CI does this for `coins`. **Not tried:** a certificate of Apple, a profile of Apple, and a true iPhone, so also its speed, memory and heat.
