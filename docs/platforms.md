# Platforms

| | Linux | Windows | macOS | Web |
| --- | --- | --- | --- | --- |
| Draws with | Vulkan | Vulkan | Vulkan over Metal (MoltenVK) | WebGPU |
| Window, keys, gamepads, sound | SDL | SDL | SDL | the page itself |
| Setup | `sh tools/setup.sh` | `tools\bloodbit.ps1 setup` | `sh tools/setup.sh` | the same as on the system where you build it, with `wasm-ld` and Rust |
| Run an example | `sh tools/run.sh cube` | `tools\bloodbit.ps1 run cube` | `sh tools/run.sh cube` | `tools/bit web cube`, then `tools/bit browser dist/cube-web --serve` |
| Finished game | `sh tools/pack.sh cube` | `tools\bloodbit.ps1 pack cube` | `sh tools/pack.sh cube` | the folder of `tools/bit web` is the whole site |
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
