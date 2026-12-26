# bloodbit, for agents

A small 3D game engine in Blood. `examples/cube/cube.blood` is a whole program, `docs/roadmap.md` says what comes next.

**The rule of the design: agents make games with this engine, and agents work on it. No editor, no tool windows. An agent must see the
result of a change fast, as text and as a picture.** Menus for the players of a game stay possible, but they are not a focus.

## Commands

- **`tools/bit GAME [STEP...]`** is the one to use while you work, for an example (`tools/bit coins look`) and for your own game
  (`bloodbit/tools/bit game look`). It builds what changed, takes the new code into a hidden game that stays open, plays the same input up to the
  same turn, does the steps and answers with short text and small pictures: `tools/bit coins hold Right 1 look ball see`. A changed line is a
  picture after about 3 seconds, and a step without new code takes 0.1 to 0.3 s. The first call in a checkout compiles the engine (10 to 25 s), the first
  call for another game takes about half of that. `tools/bit` alone lists the steps: time, keys, mouse and gamepad, pictures (parts, sides, moments, several values on
  one sheet, differences), the scene as text (what is seen, what hides it, why not), values, conditions.
- **To read code: `tools/bit code NAME`**, not a whole file: `tools/bit code Scene.place` prints one function or type of the engine or of your game, the lines that use it, and
  the heads of what it calls. `code FILE` is the outline of a file with line numbers, `code FILE:LINE` the part around a line that the compiler named. A name that several
  things have gives their places, and a wrong name the near ones. No answer of `tools/bit` is longer than 4,000 characters: `tools/bit more 2` is its next page.
- A file with steps and `expect PATH = 3` is a test of a game: `tools/bit coins examples/coins/test.txt`. Rules alone are faster to test in Blood, without a
  graphics card: `bloodbit.trial<Coins>()` in `examples/coins/coins_tests.blood`, run by `blood test coins`.
- What must always hold is said once in `fn promises` of the game ("the ball stays between the walls"). `tools/bit` stops in the turn that breaks it and names the values
  ([docs/api.md](docs/api.md#tests-of-the-rules)). A finished game contains nothing of it.
- `tools/bit GAME bots 1000` plays a thousand sessions by chance on all threads, and tells crashes, turns that never end, broken promises and, when `promises` names a goal, whether and how
  fast the game was won. Each finding is a tape for `load`. Run it after a change of the rules.
- **Before you say that a game is done: `tools/bit GAME check`.** It finds what one picture does not show, in less than a minute: pixels that flicker, things that
  jump or vanish when the camera moves, actions that nothing on the window explains, words that a language does not have, words and things that some people cannot see, menus that are cut or covered in the windows of a computer, a wide screen and a phone, late frames, and a game that
  does not close or start again. It looks at the present moment and 1.5 s later, so bring the game first to the place in question:
  `tools/bit coins hold Right 1 check menus`. Each fault has the steps that show it. `resize 390 844` gives the window another size.
  A fault that is wanted gets a line in `check.txt` beside the game: the part and a name, such as `flicker water`. The test of the check is a game full of
  faults: `tools/bit faulty checks/faulty/test.txt`.
- When something is slow: `tools/bit GAME report` tells what each part of a frame costs, which names have the triangles and pixels, which nodes changed, and why some
  frames were slow. `without` switches parts off and measures that, `profile` names the functions. Before a change `report as old`, after it
  `report against old`: that tells only differences larger than chance. For true numbers `tools/bit GAME fast report`. Read the lines with
  "careful": the shared computer is often busy. `expect report.draws < 20` is a limit in a test, see `examples/coins/limits.txt`.
- The same input gives the same state, because `tools/bit` plays with even turns of 1/60 s and a fixed seed. So the whole state is a tape of the input:
  `save NAME` and `load NAME`. `same` checks the rule for your game. After a crash, `load crash` plays into it again. A run with
  `BLOODBIT_TAPE=my.tape dist/coins` writes down what a player does, and `tools/bit coins load ./my.tape` plays it.
- `sh tools/setup.sh`: once, builds the two C libraries into `packages/*/vendor` (not in Git).
- `sh tools/check.sh`: compiles all, runs the tests and the linter. About 25 seconds, and a minute after many changes. The tests are optimised (`blood test --release`): for one package `blood test --release coins`.
- `tools/bit sizes`: no example may be longer than the same one in three.js (`compare/three`, [`docs/sizes.md`](docs/sizes.md)). `tools/check.sh` runs it.
- `sh tools/push.sh`: the only way to `main`: takes the work of others, checks, compares some pictures, and pushes when all is good.
  **When your work is done and tested, commit it and push it with this command by yourself, directly to `main`. The owner wants no question, no confirmation, no branch and no pull request.**
- `sh tools/look.sh [NAMES]`: builds examples and compares their pictures. Run it for all after a change of the renderer.
- `sh tools/valid.sh [NAMES]`: plays built examples with the validation layer of Vulkan. Run it after a change of `gpu` or `render`; a message is a fault.
- The site is automatic: each push to `main` builds the pages that it changes and puts them online some minutes later (`.github/workflows/site.yml`). A red run sends an
  e-mail to the owner, so try a page here first when you change `web`, `gpu` or a shader: `tools/bit web cube`, then `tools/bit browser dist/cube-web --picture dist/cube.png`.
- The CI tests each push on Linux, Windows and macOS (`check.yml`), beside the site and later than it. `tools/push.sh` is the first test: do not wait for the CI, but repair what it finds.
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
- `tools/bit browser dist/NAME-web --picture dist/x.png`: plays it in a hidden Chrome; an error of the page makes the command fail. `--software`
  draws without a card and only the last frames, `--drag 300,0` pulls the mouse, `--portrait` is a phone held upright, `--serve` only opens the server. `BLOODBIT_BROWSER` names another browser.
- `tools/bit site NAMES`: puts pages that `tools/bit web` built into the whole site in `dist/site`. `site.yml` does this.
- `tools/bit state NAMES`: plays built games for 10,000 turns, also their pages when `dist/NAME-web` is there, and says where the state differs. The CI compares all systems with it.
- `tools/bit compare FOLDER [NAMES]`: compares pictures with `docs/pictures`.
- **`tools/bit api WORD`**: what a game can call, from the code, with fields and words. [`docs/api.md`](docs/api.md) is the same as a short page by topic: read it first.
- `. tools/env.sh` puts `blood` on the PATH; then `blood map --sig 'bloodbit.*'` lists an API and `blood guide` explains the language.

## Make a game

- `sh tools/new.sh ../my-game` copies `template` and adds bloodbit as a Git submodule. The game needs the package `bloodbit` in its
  `package.blood`, and `geo` and `stage` when its own functions name a `geo.Vec3` or a `stage.Mesh`.
- `tools/bit pack NAME` (Windows: `tools\bloodbit.ps1 bit pack NAME`) makes a finished game in `dist` that starts on a computer without tools, with its shaders compiled.
- In a game of your own, call the tools from its folder: `bloodbit/tools/bit web game`, `bloodbit\tools\bloodbit.ps1 run game`.
- `BLOODBIT_HOME` names the folder of bloodbit when a game does not find it.
- One unit is one metre, `y` is up, and a camera or a light looks along its own `-z`. Angles are in radians, but the angle of
  a `Lens` is in degrees.
- Triangles go clockwise when you look at their front.
- Nodes with the same shape and the same look are drawn together, also when their colours, places and sizes differ. `scene.box(...)` in a loop is enough.
  The card then draws only the copies that are in the picture, so 50,000 trees are fine (`examples/forest`, `docs/drawing.md`).
  A node that nobody changes costs the processor nothing: do not call `move_to`, `show` or `paint` in each turn for a thing that stands still (`examples/dominoes`).
- Memory: what `scene.box`, `scene.add` and the like made goes with its node. What you made with `scene.geometry`, `scene.material` or `scene.texture` stays until
  `scene.free_geometry`, `scene.free_material` or `scene.free_texture`. An old name of a freed thing does nothing. `scene.reshape` changes a shape in place.
- One frame has up to 64 lights beside the sun, and 24 shadow pictures for them: a point light needs 6, a spot needs 1. The
  sun has its own. A light that comes too late has no shadow.
- `start` and `turn` cannot read files, because traits in Blood are pure. `app.texture(path)` tells the engine to read a
  picture before the next frame, and `app.sound(path)` a sound (Ogg Vorbis or WAV). Paths count from the folder where the game starts.
- `app.bytes(path)` gives the bytes of a file of your own, `.None` until the engine has read it. In `start` they are there at once: the engine runs `start` a second time.
- Weapons, levels, prices: a text file and `app.content("weapons")`, no reader of your own. [`docs/content.md`](docs/content.md) has it on one page, `examples/golf` uses it.
- Many large meshes of your own in one frame: `shapes` says how many, `shape(number)` makes one on any thread, and `shaped` gets them all, still before the picture.

## Models and other assets

- `tools/bit search wooden barrel` finds assets online: a list with ids, licences and triangles, and one picture of the previews. `--kind material`, `--licence cc0`.
- `tools/bit add polyhaven:Barrel_01` (your own game: `bloodbit/tools/bit add ...`) downloads, repairs and writes `assets/barrel-01.model`. It also takes
  an https address, the page of an asset, `font:Pacifico`, and files that you have. For Kenney, itch.io and others a person downloads the file first.
  It answers with the size in metres, the clips, the names of the limbs, the licence, what it changed, and a picture in `.cache/look`.
  Look at it: a wrong front needs `--front`, a wrong size `--height`. `tools/bit add --help` shows all words, [`docs/assets.md`](docs/assets.md) all formats.
- `tools/bit add dance.fbx --onto hero` gives the clips of one figure to another one, whatever its skeleton is.
- `tools/bit add statue.obj --rig human` (or `animal`) makes a skeleton for a mesh that has none, and paints four poses.
- `let fox = app.model("fox")` shows it. In `start` the model is whole. For that the engine runs `start` a second time when a game asks for models.
- `app.scene.play(fox, "Run")` plays a clip and fades the old one out. `app.scene.play(fox, "Hit", once: true, then: "Run")` plays it one time,
  `part: "chest"` moves only that limb and what it carries, and `app.scene.blend(fox, "Walk", "Run", 0.4)` keeps two clips in step.
- `app.scene.stride(hero, speed, ground: true)` picks the clip for the speed of a character by itself, `plant` puts its feet on the ground, `gaze` turns its head and `reach` its hand: `examples/trek`.
- `app.scene.find(fox, "Head")` gives a limb as a node: hide it, or attach a sword to it. A turn that `turn` gives to a limb counts over the clip.
- `app.font("pacifico")` gives all words on the window the letters of `assets/pacifico.ttf`. A sky (`.hdr`) goes into `bloodbit.Sky { picture: app.texture("sky") }`.
- `app.material("bricks", 20.0)` is a material with all its pictures, 20 times over the mesh. `app.texture("sign")` is a picture that `add` made.
- Beside each asset lies a text file with author, licence and address. `add` writes them all into `assets/CREDITS.txt`, which goes into the finished game.
- glTF, GLB and VRM are read in Blood (`packages/bring/gltf.blood`, `scene.blood`), OBJ (`wavefront.blood`), STL and PLY (`printed.blood`), PNG, JPEG, WebP, BMP, TGA and HDR pictures too (`picture.blood`, `radiance.blood`), TTF and OTF fonts (`font.blood`), WAV, FLAC (`packages/sound/flac.blood`) and MP3 (`mp3.blood`) become Ogg Vorbis in Blood too (`writer.blood`), Ogg Vorbis is only copied, and all other files of other tools, also glTF packed with Draco, meshopt or KTX2, are read by `bloodbit-read` (C++, `tools/reader`), a program of its own that comes with the first such file. A game has no reader but that of its own form.
  After a change in `tools/reader` run `sh tools/broken.sh`: 10,000 broken files for each format, about four minutes.

## Four systems

A change must work on Linux and the web: test both here. The CI tests Windows and macOS after the push.

- A new C function needs a twin in `packages/web/page`, or the page says which one is missing. A changed struct in `packages/gpu/nri.blood`
  changes the same struct in `gpu.js`.
- Name a `Slot` for each texture of a shader (`Plain`, `Array`, `Compared`, `Exact` ...): Vulkan does not care, WebGPU does.
- WebGPU has 1 or 4 samples for a pixel, no bias for mip levels, and no way to wait for the card.
- In a browser there are no threads, no processes and no files to write. `std.os.target() is .Wasm` tells it.

## Ready for phones and consoles

Phone apps ([#61](https://github.com/maciej-rosiek/bloodbit/issues/61)) are in progress. See [the emulator commands](docs/platforms.md#phones). Consoles ([#60](https://github.com/maciej-rosiek/bloodbit/issues/60)) come later. For each change of the engine:

- **Border**: C and calls to one system stay in `window`, `gpu`, `sampler` and `web`. A port replaces these and leaves all packages above as they are. Files, time and threads go through the capabilities of Blood (`needs`).
- **Shaders**: each one is known when `tools/bit pack` runs, so that a finished game starts without a compiler.
- **Files**: a game reads through `app`, by a path from its own folder, and keeps things with `app.save`.
- **Input**: a gamepad alone can play all of it, menus too, and so can fingers. `app.action` gives both.
- **Sleep**: the system can stop the game, take its window away and wake it at any time. Keep what must stay with `app.save` when it happens, not at the end.
- **Limits**: a feature that needs much memory, many threads or a new card has a smaller form, chosen by asking the card or the system.
- **Pictures**: a new packed form has a way back to plain pixels, because most phones cannot read BC3.
- **Stores**: achievements, users and friends get one API for all stores ([#48](https://github.com/maciej-rosiek/bloodbit/issues/48)).

When a feature cannot keep one of these, write it into the issue of the port.

## Thousands of things

For thousands of equal things use entities, not nodes: `docs/ecs.md` has the whole API on one page, and `examples/swarm` is a game with them.
Such a game is an `impl bloodbit.Crowd<Row.Part>` (`start`, `turn`, `draw`) and an `impl ecs.Rules<Row.Part>` (`each`, `whole`), and `main` calls
`bloodbit.play_crowd<Row.Part, Game>()`. Nodes, lights and the camera stay in `app.scene`.
`bloodbit.Herd<Row.Part, Game>` is the same game as a normal `bloodbit.Game` on one thread, for tools and for the web.

## Walls, steps and hits

`app.pick()` and `scene.cast(ray)` find nodes. For things that stop each other use a `bump.Space`: `docs/bump.md` has the whole API on one page, and
`examples/court` is a game with it. `scene.body(node, mut space)` makes a body from the triangles of a node, `space.ray` and `space.sweep` ask what
is on the way, and `bump.Walker` is a character that climbs steps and slides along walls (`Walk.step` for first person).
For paths and crowds that find their way use `ways`: `docs/ways.md`.
With `heavy: 20.0` a body falls, rests and pushes: call `space.step(app.seconds)` in each turn. `examples/tower` has joints and a motor.
In two dimensions the same is a `flat.Space`, see below.

## Games of pixels, in two dimensions

[`docs/pixel.md`](docs/pixel.md) has all on one page: `pixel` paints a small picture with sprites, maps, words and light, `flat` is the physics and a character
that runs and jumps. `examples/cave` is a platform game, `examples/sneak` has guards that see (`space.sees`), `examples/pinball` and `examples/toys` show the physics, `examples/glow` has soft light (`screen.radiance`), and `examples/underbough` tries nearly all of it in one land to dig and build in. A sprite is text in the code, so there are no files.
Large pixels: `pixel`. All other games in two dimensions, with drawings that are sharp on each window: `drawn`, see [`docs/drawn.md`](docs/drawn.md) and `examples/stroll`.
[`docs/retro.md`](docs/retro.md) is for the look of old computers: a road or a town in 256 colours (`examples/drive`), figures drawn with a dark line (`examples/chick`), tunes and motors.

## Run without a window

Each program can run hidden, for tests and for pictures. Run `. tools/env.sh` first: it puts `glslang` on the PATH.

| Variable | What it does |
| --- | --- |
| `BLOODBIT_PICTURE=out.png` | draws without a window, with turns of 1/60 s, and keeps frame 60 |
| `BLOODBIT_FRAMES=100` | stops after so many frames |
| `BLOODBIT_PORTRAIT=1` | begins with the size of a phone held upright: 390 x 844 |
| `BLOODBIT_SPARING=1` | draws only the last frames and those that a hand wants: much faster without a graphics card |
| `BLOODBIT_HANDS=file` | plays the mouse, the keys and the gamepad of a file, see [`packages/host/script.blood`](packages/host/script.blood) |
| `BLOODBIT_TAPE=file` | writes down the seed, the time and the input of each turn, also in a window, see `load` of `tools/bit` |
| `BLOODBIT_SAVES=file` | keeps what `app.save` writes in this file; without a window nothing is kept otherwise |
| `BLOODBIT_MESSAGES=1` | standard input and output are `app.messages` and `app.post`, see [`docs/messages.md`](docs/messages.md) |
| `BLOODBIT_STATE=1000` | writes the number of the state each 1,000 turns, with even turns and with keys pressed by chance (use it with `BLOODBIT_FRAMES=10000`) |
| `BLOODBIT_WINDOW=1` | opens a window all the same |
| `BLOODBIT_SOUND=out.wav` | writes what the player hears, and in `out.wav.txt` a line for each sound that begins |
| `BLOODBIT_MEASURE=1` | writes the frames a second, the draws and the triangles, and at the end the mean time of the card for each part of a frame (use it with `BLOODBIT_FRAMES=1500`) |
| `BLOODBIT_METER=1` | shows the frames a second in a corner of a window, and `debug` there (or F3) opens the times of the last 5 seconds, the draws and the triangles. All examples have it, by `tools/run.sh` and on their web pages; `0` leaves it out, also behind the address of a page: `?BLOODBIT_METER=0` |
| `BLOODBIT_CHECKED=1` | lets the graphics library look for mistakes |

## Packages

`bloodbit` is the one that games use. Below it: `geo` (vectors, turns, rays, colours), `ecs` (entities and rules, needs nothing else), `bump` (bodies, casts, walkers), `ways` (paths and crowds), `stage` (what is drawn, as plain data;
meshes and shapes), `render` (the renderer), `gpu` (Vulkan through NRI), `window` (SDL), `sound` (mixer, Ogg Vorbis, WAV),
`web` (the page of a browser in place of the system), `assets` (models, clips and pictures in the form of the engine), `engine` (menus, text and pictures in the shape of Godot; `App.menu` is its short API), `host` (the main loop) and `hot` (new code in a running game).
`voxel` is optional, and no other package names it: worlds of voxels that break, see [`docs/voxel.md`](docs/voxel.md). `examples/tarn` is a whole game of blocks with it.
`peers` is optional too: two or more computers in one game, which send only what the players press, see [`docs/peers.md`](docs/peers.md) and `examples/puck`.
`land` is optional too: large lands from a map of heights, see [`docs/land.md`](docs/land.md).
`pixel` and `flat` are optional too: pictures of pixels and physics in two dimensions, see [`docs/pixel.md`](docs/pixel.md). `retro` too, see [`docs/retro.md`](docs/retro.md).
For assets: `bring` is `tools/bit add`, and `look` paints its pictures. For agents: `bit` is the command `tools/bit`, and `agent` is its part in the game. Both work in `dist/live/GAME`: a copy of the sources, the
library, the input so far (`tape`), the last pictures and the `log`.

## Rules

- **Blood first.** New code is Blood: the engine, games, tests, and the tools of this repository (as commands in `packages/bit`). Look for a Blood package before you write
  your own or take a C library. If a part ever needs a server, it uses [Bloodline](https://github.com/gothammm/bloodline). No new Python, Node or C++.
  - Another language is only for what Blood cannot do yet: shaders, the page of a browser, calls to C libraries, scripts that run before Blood is there, and a script
    inside another program (Blender). Keep it as small as possible, and say in the commit why it is not Blood.
  - When you change an old tool in another language, move it to Blood if the step is small. First run both on the same input, also on broken input, and compare the answers.
    The old one goes in the same commit, with all places that call it. What is left stands in `docs/roadmap.md` under "More of it in Blood".
- A game names only what differs: good first values everywhere, and code that repeats in the examples moves into the engine. Short is not cryptic: full words, and one way to do each thing.
- A feature is done when agents can find it: a line in `docs/api.md`, or a page of its own in `docs` that this file links. `tools/check.sh` fails for a public name
  that nothing explains, and for a call in the documents that is not in the code.
- It also has an example, a test and a picture that somebody looked at. In the same commit `docs/roadmap.md` changes: the thing leaves the open lists and gets a row under "Have", its issue is closed or says what is left, and `README.md` gets its picture when a new example shows it.
- **`examples/tarn` shows all that the engine can do.** When a feature is done (light, ray tracing, water, sound, physics, menus, anything that a game of blocks can use), add it to `tarn` in the same work,
  or put it into the list "Next for tarn" in `docs/roadmap.md` with the reason why not yet. It must fit the game and not only stand in it. When a system cannot do it, `tarn` falls back by itself and still
  plays on the web. Afterwards look at a picture by day, by night and in a cave, and compare `tools/bit tarn report` with the one before.
- `README.md` stays short: pictures and links for people, no program and no code longer than two lines. Each new example gets its picture there, in the group where a player looks for it, with a link to its page. The site takes its groups from there. The program itself has a line `/// Shows: Technique. How it works in one or two sentences.` above its `namespace`: its page and its card show it. Instructions go into this file.
- Most games name only `bloodbit`. Put helpers there when a game needs a value from below (`bloodbit.vec3`). Blood has no names for types of other packages, so a game that writes `geo.Vec3` in a function needs `geo` as well.
- `Scene` is plain data and knows no graphics card, so tests need no mocks. `sync.blood` alone hands it to the stage.
- The renderer knows only `stage`. It never sees `bloodbit` or `engine`.
- Almost no comments; `///` says what a thing is for. Short words. "Colour", not "color".
- bloodbit is under the MIT licence. Versions are exact. New work of others goes into `THIRD_PARTY.md` with its licence before it goes into the code.
- The numbers of the uniform block `Frame` are in two places: `packages/render/shaders/frame.glsl` and `Renderer.write_eye` with `push_lights`. Change both.

## The renderer

- `packages/render/plan.blood` says what a frame does: each part names the pictures that it reads and paints. A part that nobody reads is left out.
- A new effect over the whole picture is one line in `Wish.plan`, one file in `shaders` (and its name in `FILES`), and its switch in `Wish`. The shader binds
  what the line reads, in that order. Its numbers go into `screen.glsl` and `Renderer.write_screen`. The rest (pictures, times, the web, finished games) follows.
- `app.scene.view = .Motion` (or `.Depth`, `.Normal`, `.Light`) shows what the renderer knows of each pixel.

## Traps

- Depth is reversed: near is 1 and far is 0. `gl_Position.y` turns round at the end of the vertex shader.
- All colours are those of the screen, also in `stage.Lamp`, `Standard` and `stage.Corner`. Only `Mesh.numbers` and the shaders have them as light.
- The corners of a mesh have three forms (`packages/stage/form.blood`). `Mesh.push`, the readers beside it, and `records` in `packages/render/renderer.blood` must agree.
- `std.Unsafe` cannot be in a bundle, so each `main` names it beside `bloodbit.Machine`.
- Only a trait function or a plain function can run on other threads: no closure from a parameter and no stored function. Pass columns to systems, not the part: Clang makes vector code only then.
- Trait functions cannot have `needs`. What a game wants from the machine goes into a list in `App`, and the loop does it.
- `fma` of `std.simd` is a call for each lane in a browser. Write `mul` and `add`. And `f(if a { me.one } else { me.other })` copies the whole `Vec`: write two calls.
- `std.f32.min` and `max` are slow in the innermost loops, because they have rules for NaN. There write `if a < b { a } else { b }`.
