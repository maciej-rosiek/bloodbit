# Get started

You need `git`, `cmake`, `ninja`, a C++ compiler and `curl`; [`tools/setup.sh`](../tools/setup.sh) names the packages of your system. It gets Blood itself.

```sh
git clone https://github.com/anything-that-has-blood/bloodbit.git && cd bloodbit
sh tools/setup.sh      # once
sh tools/run.sh cube   # builds an example and opens it
```

**On a Mac** you need macOS 15 or newer on Apple silicon, and [Homebrew](https://brew.sh). Do this first, then the three lines above:

```sh
xcode-select --install     # the C++ compiler and git of Apple
brew install cmake ninja   # for web pages also: brew install lld rust node
```

The setup gets the rest: Blood, the shader compiler, and MoltenVK, which gives a Mac Vulkan. More in [the page of the platforms](platforms.md).

Your own game, with bloodbit as a Git submodule. A third word such as `shooter` begins with [a small whole game](games.md#recipes):

```sh
sh tools/new.sh ../my-game
cd ../my-game && sh bloodbit/tools/setup.sh && sh run.sh
```

| System | State |
| --- | --- |
| Linux (Wayland, X11) | works, tested before each push |
| Web (WebGPU) | works, checked by the CI: [all examples](https://anything-that-has-blood.github.io/bloodbit/examples/) |
| macOS | works [on an Apple M4 Pro](platforms.md) |
| Windows | tested in the CI, but not yet tried [on a real graphics card](platforms.md) |
