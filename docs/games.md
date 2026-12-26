# Make a game

For a game that uses bloodbit. For work on bloodbit itself see [engine.md](engine.md). In the folder of a game, write `bloodbit/tools/bit` where this page says `tools/bit`; the game is named `game` there.

## Start

`sh tools/new.sh ../my-game` in a checkout of bloodbit makes a game of its own: a Git repository with the engine as the submodule `bloodbit`. A game does not go into `examples`: those show the engine.
After a fresh clone: `git submodule update --init && sh bloodbit/tools/setup.sh`. The other commands are in the `README.md` of the game.

## The way of a game

1. **Say what it is** in `AGENTS.md` of the game: what the player does, how one wins and loses, 2D or 3D, for which systems. The next agent begins there.
2. **Ask before you build**: `tools/bit how WORDS`, for each part of the game, in your own words (`how enemy follows the player`, `how inventory`). It finds the ready part, its page and an example that has it.
   No word at all lists every task ([tasks.md](tasks.md)). Then `tools/bit api NAME` for the exact form of a call, and `tools/bit code NAME` for one function or type of the engine, an example or your game.
3. **Smallest whole game first**: move, one danger, win, lose, start again. Look at it. Then more.
4. **Play it yourself after each step** with [the loop](#the-loop): the keys that a player presses, then `look` and `see`. Code that compiles proves nothing about a game.
5. **Write the rules down**: `fn promises` for what must always hold, with `told.goal` for how one wins, and tests with `bloodbit.trial`.
6. **Done** means that all of this is true:
   - `blood test` passes, and `tools/bit game bots 1000` finds no fault and at least one session that wins, when chance can win it.
   - `tools/bit game check` has no fault, in the menu and in the middle of the game.
   - Somebody who never saw it knows from the window alone what to do, and how to start again.
   - You looked at a picture of the start, the middle, the end, and `resize 390 844`.

## When the engine lacks something

A feature is missing, broken or only half there. First `tools/bit how` with other words, and the smallest case that shows it. Only this game needs it: write it in the game. Other games would need it too, or it is a fault:

1. **Suggest a pull request to [bloodbit](https://github.com/maciej-rosiek/bloodbit) to the user**, as soon as you know it and again in your last answer: what is missing or broken, the smallest case, what you would change, and how the game goes on until then.
   Do not hide it behind a way round it, and do not open the pull request before the user says yes.
2. **Go on with the game** meanwhile. A way round it gets a line under "Decisions" in the `AGENTS.md` of the game, so that somebody takes it out later.
3. **After a yes**: work in the submodule on a branch (`git -C bloodbit switch -c NAME origin/main`) by [engine.md](engine.md), until `sh tools/check.sh` there is good. Then `gh pr create`; without the right to push, `gh repo fork --remote` first.
   In a game this takes the place of `tools/push.sh`.
4. **After the merge**: `git -C bloodbit fetch && git -C bloodbit checkout origin/main`, test the game, take out the way round, and commit `bloodbit`. A commit of the game must never name an engine commit that is only on your computer: nobody else could get it.

When the user wants no pull request, suggest an [issue](https://github.com/maciej-rosiek/bloodbit/issues) with the smallest case.

## The loop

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
  ([docs/api.md](api.md#tests-of-the-rules)). A finished game contains nothing of it.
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

## Facts

- One unit is one metre, `y` is up, and a camera or a light looks along its own `-z`. Angles are in radians, but the angle of
  a `Lens` is in degrees.
- Triangles go clockwise when you look at their front.
- Nodes with the same shape and the same look are drawn together, also when their colours, places and sizes differ. `scene.box(...)` in a loop is enough.
  The card then draws only the copies that are in the picture, so 50,000 trees are fine (`examples/forest`, `docs/drawing.md`).
- A node that nobody changes costs the processor nothing: do not call `move_to`, `show` or `paint` in each turn for a thing that stands still (`examples/dominoes`).
- Memory: what `scene.box`, `scene.add` and the like made goes with its node. What you made with `scene.geometry`, `scene.material` or `scene.texture` stays until
  `scene.free_geometry`, `scene.free_material` or `scene.free_texture`. An old name of a freed thing does nothing. `scene.reshape` changes a shape in place.
- One frame has up to 64 lights beside the sun, and 24 shadow pictures for them: a point light needs 6, a spot needs 1. The
  sun has its own. A light that comes too late has no shadow.
- `start` and `turn` cannot read files, because traits in Blood are pure. `app.texture(path)` tells the engine to read a
  picture before the next frame, and `app.sound(path)` a sound (Ogg Vorbis or WAV). Paths count from the folder where the game starts.
- Files of your own go into the folder `assets` beside `game`: `pack` and `web` take all of it into the finished game, and `app.content("levels")` finds `assets/levels.toml`.
- `app.bytes(path)` gives the bytes of a file of your own, `.None` until the engine has read it. In `start` they are there at once: the engine runs `start` a second time.
- Weapons, levels, prices: a text file and `app.content("weapons")`, no reader of your own. [`docs/content.md`](content.md) has it on one page, `examples/golf` uses it.
- Many large meshes of your own in one frame: `shapes` says how many, `shape(number)` makes one on any thread, and `shaped` gets them all, still before the picture.
- Trait functions cannot have `needs`. What a game wants from the machine it asks of `app`, and the loop does it. `std.Unsafe` cannot be in a bundle, so each `main` names it beside `bloodbit.Machine`.
- The game needs the package `bloodbit` in its `package.blood`, `geo` and `stage` when its own functions name a `geo.Vec3` or a `stage.Mesh`, and one `Dep` for each optional package.
- `blood guide` explains the language on one page, after `. bloodbit/tools/env.sh`.

## Models and other assets

- `tools/bit search wooden barrel` finds assets online: a list with ids, licences and triangles, and one picture of the previews. `--kind material`, `--licence cc0`.
- `tools/bit add polyhaven:Barrel_01` (your own game: `bloodbit/tools/bit add ...`) downloads, repairs and writes `assets/barrel-01.model`. It also takes
  an https address, the page of an asset, `font:Pacifico`, and files that you have. For Kenney, itch.io and others a person downloads the file first.
  It answers with the size in metres, the clips, the names of the limbs, the licence, what it changed, and a picture in `.cache/look`.
  Look at it: a wrong front needs `--front`, a wrong size `--height`. `tools/bit add --help` shows all words, [`docs/assets.md`](assets.md) all formats.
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

[`docs/pixel.md`](pixel.md) has all on one page: `pixel` paints a small picture with sprites, maps, words and light, `flat` is the physics and a character
that runs and jumps. `examples/cave` is a platform game, `examples/sneak` has guards that see (`space.sees`), `examples/pinball` and `examples/toys` show the physics, `examples/glow` has soft light (`screen.radiance`), and `examples/underbough` tries nearly all of it in one land to dig and build in. A sprite is text in the code, so there are no files.
Large pixels: `pixel`. All other games in two dimensions, with drawings that are sharp on each window: `drawn`, see [`docs/drawn.md`](drawn.md) and `examples/stroll`.
[`docs/retro.md`](retro.md) is for the look of old computers: a road or a town in 256 colours (`examples/drive`), figures drawn with a dark line (`examples/chick`), tunes and motors.

## A finished game

- `tools/bit pack NAME` (Windows: `tools\bloodbit.ps1 bit pack NAME`) makes a finished game in `dist` that starts on a computer without tools, with its shaders compiled.
- `tools/bit NAME phone` (Mac) plays it in the iPhone simulator, and answers with a picture, the times of its frames and its log: [phones](platforms.md#phones).
- `tools/bit web NAME` makes its web page. In a game of your own, call the tools from its folder: `bloodbit/tools/bit web game`, `bloodbit\tools\bloodbit.ps1 run game`.
- `BLOODBIT_HOME` names the folder of bloodbit when a game does not find it.
- Shops, achievements, reports of players: [shipping.md](shipping.md).
