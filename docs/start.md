# Get started

You need `git`, `curl` and `clang` (on Ubuntu: `apt install git curl clang`). The setup gets the rest ready made: Blood, the shader compiler, and the two C libraries NRI and SDL. On Windows see [the page of the platforms](platforms.md).

```sh
git clone https://github.com/anything-that-has-blood/bloodbit.git && cd bloodbit
sh tools/setup.sh      # once, about a minute
sh tools/run.sh cube   # builds an example and opens it
```

**On a Mac** you need macOS 15 or newer on Apple silicon. Do this first, then the three lines above:

```sh
xcode-select --install     # clang and git of Apple. For web pages also: brew install lld rust node
```

There the setup also gets MoltenVK, which gives a Mac Vulkan. More in [the page of the platforms](platforms.md).

Your own game, with bloodbit as a Git submodule. A third word such as `shooter` begins with [a small whole game](games.md#recipes):

```sh
sh tools/new.sh ../my-game
cd ../my-game && sh bloodbit/tools/setup.sh && sh run.sh
```

On Windows: `tools\bloodbit.ps1 new ..\my-game`, then in its folder `bloodbit\tools\bloodbit.ps1 setup` and `bloodbit\tools\bloodbit.ps1 run game`.

The game takes the newest [version](changes.md). Later `bloodbit/tools/bit update` brings it to the next one.

| System | State |
| --- | --- |
| Linux (Wayland, X11) | works, tested before each push |
| Web (WebGPU) | works, checked by the CI: [all examples](https://anything-that-has-blood.github.io/bloodbit/examples/) |
| macOS | works [on an Apple M4 Pro](platforms.md) |
| Windows | tested in the CI, but not yet tried [on a real graphics card](platforms.md) |
