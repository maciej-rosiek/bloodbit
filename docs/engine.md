# Work on the engine

For a new feature, a repair or a faster part of bloodbit itself. An example is work on the engine too. For a game see [games.md](games.md).

## The way of a feature

1. **Look first.** `tools/bit how WORDS` (is it there under another name?), [roadmap.md](roadmap.md) (is it planned, and in which order?), `gh issue list --search WORDS` (does an issue say what "done" means?).
   Then `tools/bit code NAME` for the code that comes nearest. Follow its way.
2. **Choose the place.** Useful for nearly every game: `bloodbit`. For one kind of game: an [optional package](packages.md). For one game: into that game, not here.
3. **Write the call first**, as a game would say it, in an example. Then make it work. [The loop](games.md#the-loop) of `tools/bit` shows an example as it shows a game.
4. **Test it** without mocks: `bloodbit.trial` for rules, a file of steps for `tools/bit`, a picture that you looked at. Try the web too ([four systems](#four-systems)).
5. **Make it known**: [the rules](#rules) say which documents change in the same commit.
6. **`sh tools/push.sh`** brings it to `main`. The work is done when it says `pushed`.

**When you come from a game** (the engine is the submodule `bloodbit` there): the user must want it, and the work goes into a pull request in place of step 6. [The steps](games.md#when-the-engine-lacks-something).

## Commands

- `sh tools/setup.sh`: once, gets the two C libraries into `packages/*/vendor` (not in Git). `READY=OFF sh tools/setup.sh` builds them. After a change of `tools/nri.sh`, `tools/sdl.sh` or `tools/parts.ps1` the CI builds new ready ones
  (`ready.yml`); then `sh tools/ready.sh lines > tools/ready.txt` and commit it.
- `sh tools/release.sh 0.2.0`: makes a version. First `VERSION` in `packages/bloodbit/parts.blood` gets the number, and "Next" in [changes.md](changes.md) becomes its heading; push that. The script waits for the CI, writes the checksums and pushes
  the tag; `release.yml` makes a new game on three clean systems and then the release. `sh tools/update_test.sh` tries `tools/bit update`.
- `sh tools/check.sh`: compiles all, runs the tests and the linter. About 25 seconds, and a minute after many changes. The tests are optimised (`blood test --release`): for one package `blood test --release coins`.
- `tools/bit sizes`: no example may be longer than the same one in three.js (`compare/three`, [`docs/sizes.md`](sizes.md)). `tools/check.sh` runs it.
- `sh tools/push.sh`: the only way to `main`: takes the work of others, checks, compares some pictures, and pushes when all is good.
  **When your work is done and tested, commit it and push it with this command by yourself, directly to `main`. The owner wants no question, no confirmation, no branch and no pull request.**
- `sh tools/look.sh [NAMES]`: builds examples and compares their pictures. Run it for all after a change of the renderer.
- `sh tools/valid.sh [NAMES]`: plays built examples with the validation layer of Vulkan. Run it after a change of `gpu` or `render`; a message is a fault.
- The site is automatic: each push to `main` builds the pages that it changes and puts them online some minutes later (`.github/workflows/site.yml`). A red run sends an
  e-mail to the owner, so try a page here first when you change `web`, `gpu` or a shader: `tools/bit web cube`, then `tools/bit browser dist/cube-web --picture dist/cube.png`.
- The CI tests each push on Linux, Windows and macOS (`check.yml`, and `check-macos.yml` alone because a free Mac can be missing), beside the site and later than it. `tools/push.sh` is the first test: do not wait for the CI, but repair what it finds.
- `sh tools/build.sh NAME`, `sh tools/run.sh NAME`: one example.
- `. tools/env.sh; BLOODBIT_PICTURE=dist/x.png dist/NAME`: a picture without a window. Look at it.
- `tools/bit together`, then `sh tools/build.sh entry_all`: one program with all examples, in the time of one. `PROGRAM=dist/entry_all sh tools/pictures.sh` paints
  with it, `tools/bit together remove` takes its package away. The CI does this.
- `sh tools/pictures.sh [NAMES]`: paints `docs/pictures` again from the built examples.
- `sh tools/hidden.sh dist/NAME`: a real window that nobody sees (needs `weston`). Use it with `BLOODBIT_WINDOW=1 BLOODBIT_FRAMES=100`.
- `sh tools/hidden.sh sh tools/shake.sh NAME`: changes the size and the state of a real window some hundred times. Run it after a change of `window`, `host` or `gpu`.
- On Windows: `tools\bloodbit.ps1 setup|check|build NAME|run NAME|pack NAME`. `docs/platforms.md` says what each system needs and how it was tried.
- `tools/bit web NAMES`: the web page of a game in `dist/NAME-web`, on each system. Needs `wasm-ld` and Rust. One at a time in a checkout.
  A folder `web` beside the code of the game goes there too: icons, a manifest, and `head.html` with the title and what else belongs into the head.
- `tools/bit browser dist/NAME-web --picture dist/x.png`: plays it in a hidden Chrome; an error of the page makes the command fail. Steps after the folder play it: `click 640 400 wait 3 look as hit`. `--software`
  draws without a card and only the last frames, `--drag 300,0` pulls the mouse, `--portrait` is a phone held upright, `--serve` only opens the server. `BLOODBIT_BROWSER` names another browser.
- `tools/bit site NAMES`: puts pages that `tools/bit web` built into the whole site in `dist/site`. `site.yml` does this. The game goes to `NAME/game/`, and `NAME/` is the player round it. It also writes the first page, the page of all examples, the players and the
  documents: they come from `docs/examples.md`, from the examples and from `docs`, so nobody writes them by hand. The templates, the style and the script are in `packages/bit/site`. A new page in `docs`
  gets its place in the menu in `packages/bit/shelf.blood`; `tools/check.sh` fails without it.
- `tools/bit state NAMES`: plays built games for 10,000 turns, also their pages when `dist/NAME-web` is there, and says where the state differs. The CI compares all systems with it.
- `tools/bit compare FOLDER [NAMES]`: compares pictures with `docs/pictures`.
- [The loop](games.md#the-loop): `tools/bit` to see, test and measure an example.

## Rules

- **Blood first.** New code is Blood: the engine, games, tests, and the tools of this repository (as commands in `packages/bit`). Look for a Blood package before you write
  your own or take a C library. If a part ever needs a server, it uses [Bloodline](https://github.com/anything-that-has-blood/bloodline). No new Python, Node or C++.
  - Another language is only for what Blood cannot do yet: shaders, the page of a browser, calls to C libraries, scripts that run before Blood is there, and a script
    inside another program (Blender). Keep it as small as possible, and say in the commit why it is not Blood.
  - When you change an old tool in another language, move it to Blood if the step is small. First run both on the same input, also on broken input, and compare the answers.
    The old one goes in the same commit, with all places that call it. What is left stands in `docs/roadmap.md` under "More of it in Blood".
- A game names only what differs: good first values everywhere, and code that repeats in the examples moves into the engine. Short is not cryptic: full words, and one way to do each thing.
- A feature is done when agents can find it: a line in [api.md](api.md) or a page of its own in `docs`, and in both cases a line in
  [tasks.md](tasks.md) in the words of somebody who wants to make a game ("inventory", "checkpoint"), because `tools/bit how` answers from there. `tools/check.sh` fails for a public name
  that nothing explains, for a call in the documents that is not in the code, for a link to a missing file, and for an example or a page that [tasks.md](tasks.md) does not name.
- **[changes.md](changes.md)**: a new thing for games gets a line under "Next", and a public name that goes away gets one with the old and the new name. `sh tools/version.sh names` finds those that you forgot.
- `recipes` has small whole games that `tools/new.sh NAME KIND` copies. A change of the API that makes a game shorter changes them too. They stay small: one of each kind, and a technique alone goes into `examples`.
- It also has an example, a test and a picture that somebody looked at. In the same commit `docs/roadmap.md` changes: the thing leaves the open lists and gets a row under "Have", its issue is closed or says what is left, and a new example gets its line in [examples.md](examples.md).
- **`examples/tarn` shows all that the engine can do.** When a feature is done (light, ray tracing, water, sound, physics, menus, anything that a game of blocks can use), add it to `tarn` in the same work,
  or put it into the list "Next for tarn" in `docs/roadmap.md` with the reason why not yet. It must fit the game and not only stand in it. When a system cannot do it, `tarn` falls back by itself and still
  plays on the web. Afterwards look at a picture by day, by night and in a cave, and compare `tools/bit tarn report` with the one before.
- `README.md` is for people and stays short: what bloodbit is, a few pictures and links. It has the smallest program and the same order as the README of [bloodline](https://github.com/anything-that-has-blood/bloodline), but no list of examples and no instructions. Its table "What it has" names the most important features in the words that people search for, and the first page of the site shows the same table: a large new feature gets its words there. The first table of [measures.md](measures.md) is on the first page of the site too: measure again after a change that makes a number wrong, on a quiet computer. Each new example gets its line in [examples.md](examples.md), in the group where a player looks for it, with a link to its page. The site takes its groups from there. The program itself has a line `/// Shows: Technique. How it works in one or two sentences.` above its `namespace`: its page and its card show it. Instructions go into this file, into [games.md](games.md) or into the page of the feature.
- Most games name only `bloodbit`. Put helpers there when a game needs a value from below (`bloodbit.vec3`). Blood has no names for types of other packages, so a game that writes `geo.Vec3` in a function needs `geo` as well.
- `Scene` is plain data and knows no graphics card, so tests need no mocks. `sync.blood` alone hands it to the stage.
- The renderer knows only `stage`. It never sees `bloodbit` or `engine`.
- Almost no comments; `///` says what a thing is for. Short words. "Colour", not "color".
- bloodbit is under the MIT licence. Versions are exact. New work of others goes into `THIRD_PARTY.md` with its licence before it goes into the code.
- The numbers of the uniform block `Frame` are in two places: `packages/render/shaders/frame.glsl` and `Renderer.write_eye` with `push_lights`. Change both.

## Four systems

A change must work on Linux and the web: test both here. The CI tests Windows and macOS after the push.

- A new C function needs a twin in `packages/web/page`, or the page says which one is missing. A changed struct in `packages/gpu/nri.blood`
  changes the same struct in `gpu.js`.
- Name a `Slot` for each texture of a shader (`Plain`, `Array`, `Compared`, `Exact` ...): Vulkan does not care, WebGPU does.
- WebGPU has 1 or 4 samples for a pixel, no bias for mip levels, and no way to wait for the card.
- In a browser there are no threads, no processes and no files to write. `std.os.target() is .Wasm` tells it.

## Ready for phones and consoles

Phone apps ([#61](https://github.com/anything-that-has-blood/bloodbit/issues/61)) are in progress. See [the emulator commands](platforms.md#phones). Consoles ([#60](https://github.com/anything-that-has-blood/bloodbit/issues/60)) come later. For each change of the engine:

- **Border**: C and calls to one system stay in `window`, `gpu`, `sampler` and `web`. A port replaces these and leaves all packages above as they are. Files, time and threads go through the capabilities of Blood (`needs`).
- **Shaders**: each one is known when `tools/bit pack` runs, so that a finished game starts without a compiler.
- **Files**: a game reads through `app`, by a path from its own folder, and keeps things with `app.save`.
- **Input**: a gamepad alone can play all of it, menus too, and so can fingers. `app.action` gives both.
- **Sleep**: the system can stop the game, take its window away and wake it at any time. Keep what must stay with `app.save` when it happens, not at the end.
- **Limits**: a feature that needs much memory, many threads or a new card has a smaller form, chosen by asking the card or the system.
- **Pictures**: a new packed form has a way back to plain pixels, because most phones cannot read BC3. The renderer asks the card with `Device.reads` and packs the blocks again, see [assets.md](assets.md#pictures-on-a-phone).
- **Stores**: achievements, users and friends get one API for all stores ([#48](https://github.com/anything-that-has-blood/bloodbit/issues/48)).

When a feature cannot keep one of these, write it into the issue of the port.

## Packages

`bloodbit` is the one that games use. Below it: `geo` (vectors, turns, rays, colours), `ecs` (entities and rules, needs nothing else), `bump` (bodies, casts, walkers), `ways` (paths and crowds), `stage` (what is drawn, as plain data;
meshes and shapes), `render` (the renderer), `gpu` (Vulkan through NRI), `window` (SDL), `sound` (mixer, Ogg Vorbis, WAV),
`web` (the page of a browser in place of the system), `assets` (models, clips and pictures in the form of the engine), `engine` (menus, text and pictures in the shape of Godot; `App.menu` is its short API), `host` (the main loop) and `hot` (new code in a running game).
`voxel` is optional, and no other package names it: worlds of voxels that break, see [`docs/voxel.md`](voxel.md). `examples/tarn` is a whole game of blocks with it.
`peers` is optional too: two or more computers in one game, which send only what the players press, see [`docs/peers.md`](peers.md) and `examples/puck`.
`land` is optional too: large lands from a map of heights, see [`docs/land.md`](land.md).
`pixel` and `flat` are optional too: pictures of pixels and physics in two dimensions, see [`docs/pixel.md`](pixel.md). `retro` too, see [`docs/retro.md`](retro.md).
For assets: `bring` is `tools/bit add`, and `look` paints its pictures. For agents: `bit` is the command `tools/bit`, and `agent` is its part in the game. Both work in `dist/live/GAME`: a copy of the sources, the
library, the input so far (`tape`), the last pictures and the `log`.

## Readers of files

- glTF, GLB and VRM are read in Blood (`packages/bring/gltf.blood`, `scene.blood`), OBJ (`wavefront.blood`), STL and PLY (`printed.blood`), PNG, JPEG, WebP, BMP, TGA and HDR pictures too (`picture.blood`, `radiance.blood`), TTF and OTF fonts (`font.blood`), WAV, FLAC (`packages/sound/flac.blood`) and MP3 (`mp3.blood`) become Ogg Vorbis in Blood too (`writer.blood`), Ogg Vorbis is only copied, and all other files of other tools, also glTF packed with Draco, meshopt or KTX2, are read by `bloodbit-read` (C++, `tools/reader`), a program of its own that comes with the first such file. A game has no reader but that of its own form.
  After a change in `tools/reader` run `sh tools/broken.sh`: 10,000 broken files for each format, about four minutes.

## The renderer

- `packages/render/plan.blood` says what a frame does: each part names the pictures that it reads and paints. A part that nobody reads is left out.
- A new effect over the whole picture is one line in `Wish.plan`, one file in `shaders` (and its name in `FILES`), and its switch in `Wish`. The shader binds
  what the line reads, in that order. Its numbers go into `screen.glsl` and `Renderer.write_screen`. The rest (pictures, times, the web, finished games) follows.
- `app.scene.view = .Motion` (or `.Depth`, `.Normal`, `.Light`) shows what the renderer knows of each pixel.

## Run without a window

Each program can run hidden, for tests and for pictures. Run `. tools/env.sh` first: it puts `glslang` on the PATH.

| Variable | What it does |
| --- | --- |
| `BLOODBIT_PICTURE=out.png` | draws without a window, with turns of 1/60 s, and keeps frame 60 |
| `BLOODBIT_FRAMES=100` | stops after so many frames |
| `BLOODBIT_PORTRAIT=1` | begins with the size of a phone held upright: 390 x 844 |
| `BLOODBIT_SPARING=1` | draws only the last frames and those that a hand wants: much faster without a graphics card |
| `BLOODBIT_HANDS=file` | plays the mouse, the keys and the gamepad of a file, see [`packages/host/script.blood`](../packages/host/script.blood) |
| `BLOODBIT_TAPE=file` | writes down the seed, the time and the input of each turn, also in a window, see `load` of `tools/bit` |
| `BLOODBIT_SAVES=file` | keeps what `app.save` writes in this file; without a window nothing is kept otherwise |
| `BLOODBIT_MESSAGES=1` | standard input and output are `app.messages` and `app.post`, see [`docs/messages.md`](messages.md) |
| `BLOODBIT_STATE=1000` | writes the number of the state each 1,000 turns, with even turns and with keys pressed by chance (use it with `BLOODBIT_FRAMES=10000`) |
| `BLOODBIT_WINDOW=1` | opens a window all the same |
| `BLOODBIT_SOUND=out.wav` | writes what the player hears, and in `out.wav.txt` a line for each sound that begins |
| `BLOODBIT_MEASURE=1` | writes the frames a second, the draws, the triangles and the memory of the card, and at the end the mean time of the card for each part of a frame (use it with `BLOODBIT_FRAMES=1500`) |
| `BLOODBIT_METER=1` | shows the frames a second in a corner of a window, and `debug` there (or F3) opens the times of the last 5 seconds, the draws and the triangles. All examples have it, by `tools/run.sh` and on their web pages; `0` leaves it out, also behind the address of a page: `?BLOODBIT_METER=0` |
| `BLOODBIT_CHECKED=1` | lets the graphics library look for mistakes |

## Traps

- Depth is reversed: near is 1 and far is 0. `gl_Position.y` turns round at the end of the vertex shader.
- All colours are those of the screen, also in `stage.Lamp`, `Standard` and `stage.Corner`. Only `Mesh.numbers` and the shaders have them as light.
- The corners of a mesh have three forms (`packages/stage/form.blood`). `Mesh.push`, the readers beside it, and `records` in `packages/render/renderer.blood` must agree.
- `std.Unsafe` cannot be in a bundle, so each `main` names it beside `bloodbit.Machine`.
- Only a trait function or a plain function can run on other threads: no closure from a parameter and no stored function. Pass columns to systems, not the part: Clang makes vector code only then.
- Trait functions cannot have `needs`. What a game wants from the machine goes into a list in `App`, and the loop does it.
- `fma` of `std.simd` is a call for each lane in a browser. Write `mul` and `add`. And `f(if a { me.one } else { me.other })` copies the whole `Vec`: write two calls.
- `std.f32.min` and `max` are slow in the innermost loops, because they have rules for NaN. There write `if a < b { a } else { b }`.
