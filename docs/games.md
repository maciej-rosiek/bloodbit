# Make a game

For a game that uses bloodbit. For work on bloodbit itself see [engine.md](engine.md). In the folder of a game, write `bloodbit/tools/bit` where this page says `tools/bit`; the game is named `game` there.

## Start

`sh tools/new.sh ../my-game` in a checkout of bloodbit makes a game of its own: a Git repository with the engine as the submodule `bloodbit`. A game does not go into `examples`: those show the engine.
`sh tools/new.sh ../my-game shooter` begins with a [recipe](#recipes) in place of an empty floor. After a fresh clone: `git submodule update --init && sh bloodbit/tools/setup.sh`. The other commands are in the `README.md` of the game.

The game keeps the version of the engine that it has. `bloodbit/tools/bit update` brings it to the newest one: it shows [what is new](changes.md), names each changed call that the code of the game has with its line, and compiles the game.
It changes nothing when `bloodbit` has changes of its own, and it says how to go back. `update 0.2.0` takes that version.

## Recipes

Small whole games to begin with or to take parts from. Each has a start, a way to win and to lose, a new round, sounds from numbers, promises, tests and a page of notes. `tools/bit shooter look` shows one in a checkout of bloodbit.

| Recipe | What it is | Take from it |
| --- | --- | --- |
| [platformer](../recipes/platformer/platformer.blood) | jump and run in 2D | a level as text, hearts, spikes, a safe place to come back to |
| [shooter](../recipes/shooter/shooter.blood) | first person, a yard with cover | aim mark, gun in the hand, waves, enemies that follow and shoot, red rim after a wound |
| [defence](../recipes/defence/defence.blood) | towers beside a path | money and prices, waves and towers in text files, bars over enemies, a route of places |
| [puzzle](../recipes/puzzle/puzzle.blood) | lamps to switch | start screen, choice of levels, undo, best results that stay, pause |
| [adventure](../recipes/adventure/adventure.blood) | an animated figure in third person | hills, stairs, jumps, steps that sound, things to carry, a clock |

## The way of a game

1. **Say what it is** in `AGENTS.md` of the game: what the player does, how one wins and loses, 2D or 3D, for which systems. The next agent begins there.
2. **Ask before you build**: `tools/bit how WORDS`, for each part of the game, in your own words (`how enemy follows the player`, `how inventory`). It finds the ready part, its page and an example that has it.
   No word at all lists every task ([tasks.md](tasks.md)). Then `tools/bit api NAME` for the exact form of a call, and `tools/bit code NAME` for one function or type of the engine, an example or your game.
3. **Smallest whole game first**: move, one danger, win, lose, start again. Look at it. Then more.
4. **Play it yourself after each step** with [the loop](#the-loop): the keys that a player presses, then `look` and `see`. Code that compiles proves nothing about a game.
5. **Write the rules down**: `fn promises` for what must always hold, with `told.goal` for how one wins, and tests with `bloodbit.trial`.
6. **Done** means that all of this is true:
   - `blood test` passes, and `tools/bit game bots 1000` finds no fault. They stop after 60 s of your time, so a large game plays fewer: that is good too, and `fast bots 1000` plays more. A session plays 60 s: `bots 200 for 300` for a longer game. When chance cannot win it, a file of steps or a test wins it.
   - `tools/bit game check` has no fault, in the menu and in the middle of the game.
   - Somebody who never saw it knows from the window alone what to do, and how to start again.
   - You looked at a picture of the start, the middle, the end, and `resize 780 1688 phone`.
   - A game for the web is played on its page too, with the same steps: [the page](#play-the-page-too).

## When the engine lacks something

A feature is missing, broken or only half there. First `tools/bit how` with other words, and the smallest case that shows it. Only this game needs it: write it in the game. Other games would need it too, or it is a fault:

1. **Suggest a pull request to [bloodbit](https://github.com/anything-that-has-blood/bloodbit) to the user**, as soon as you know it and again in your last answer: what is missing or broken, the smallest case, what you would change, and how the game goes on until then.
   Do not hide it behind a way round it, and do not open the pull request before the user says yes.
2. **Go on with the game** meanwhile. A way round it gets a line under "Decisions" in the `AGENTS.md` of the game, so that somebody takes it out later.
3. **After a yes**: work in the submodule on a branch (`git -C bloodbit switch -c NAME origin/main`) by [engine.md](engine.md), until `sh tools/check.sh` there is good. Then `gh pr create`; without the right to push, `gh repo fork --remote` first.
   In a game this takes the place of `tools/push.sh`.
4. **After the merge**: `git -C bloodbit fetch && git -C bloodbit checkout origin/main`, test the game, take out the way round, and commit `bloodbit`. A commit of the game must never name an engine commit that is only on your computer: nobody else could get it.

When the user wants no pull request, suggest an [issue](https://github.com/anything-that-has-blood/bloodbit/issues) with the smallest case.

## The loop

- **`tools/bit GAME [STEP...]`** is the one to use while you work, for an example (`tools/bit coins look`) and for your own game
  (`bloodbit/tools/bit game look`). It builds what changed, takes the new code into a hidden game that stays open, plays the same input up to the
  same turn, does the steps and answers with short text and small pictures: `tools/bit coins hold Right 1 look ball see`. A changed line is a
  picture after about 3 seconds, and a step without new code takes 0.1 to 0.3 s. The first call in a checkout compiles the engine (10 to 25 s), the first
  call for another game takes about half of that. `tools/bit` alone lists the steps: time, keys, mouse and gamepad, pictures (parts, sides, moments, several values on
  one sheet, differences), the scene as text (what is seen, what hides it, why not), values, conditions.
  After larger changes `. bloodbit/tools/env.sh; blood check game` names the mistakes sooner, without a picture.
  The game stays open and stands still between two calls: begin with `again` when the steps need the start. In a game of your own only its own name works here: look at an example in a checkout of bloodbit, or read it with `code`.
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
  `tools/bit coins hold Right 1 check menus`. Each fault has the steps that show it. `resize 390 844` gives the window another size, and `resize 780 1688 phone` a phone with a notch and buttons for the thumbs.
  A fault that is wanted gets a line in `check.txt` beside the game: the part and a name, such as `flicker water`. The test of the check is a game full of
  faults: `tools/bit faulty checks/faulty/test.txt`.
- **After you built a level: `tools/bit GAME places`** names what floats, what sticks in something else and what has a strange size; `places plan` is the level as letters, `places reach walker coins` what nobody can reach ([judge.md](judge.md#places-what-floats-sticks-or-cannot-be-reached)).
- **When a value is wrong: `tools/bit GAME when lives < 0`** goes to the first turn where it is, and `who lives` names the line that wrote it. `fork hold Right 1 or do jump` tries several ways from one moment, and `tapes` tells what your change does to all saved tapes ([judge.md](judge.md#time-back-to-the-cause-several-ways-old-tapes)).
- **Before you say that it feels good: `tools/bit GAME feel`** measures the controls, the jump and the camera, and `feel hit health` tells which hits have no sound and no movement ([judge.md](judge.md)).
- When something is slow: `tools/bit GAME report` tells what each part of a frame costs, which names have the triangles and pixels, which nodes changed, and why some
  frames were slow. `without` switches parts off and measures that, `profile` names the functions. Before a change `report as old`, after it
  `report against old`: that tells only differences larger than chance. For true numbers `tools/bit GAME fast report`. Read the lines with
  "careful": the shared computer is often busy. `expect report.draws < 20` is a limit in a test, see `examples/coins/limits.txt`.
- The same input gives the same state, because `tools/bit` plays with even turns of 1/60 s and a fixed seed. So the whole state is a tape of the input:
  `save NAME` and `load NAME`. `same` checks the rule for your game. After a crash, `load crash` plays into it again. A run with
  `BLOODBIT_TAPE=my.tape dist/coins` writes down what a player does, and `tools/bit coins load ./my.tape` plays it.

### Play the page too

A page can break where the desktop does not: it has only the shaders that are known after `start`. Loading it proves little, so play it with the same steps:

    tools/bit web game && tools/bit browser game click 640 400 wait 3 look as hit

The picture is `dist/browser/hit.png`, and an error of the page makes the command fail. Its steps are those of `tools/bit GAME` for time, keys, mouse, gamepad and size; `tools/bit browser --help` lists them. When `tools/bit GAME` says that a shader is late, name it in `start` with `app.scene.shader_later(text)`.

## What large games taught

From `mayor`, a city with 60 free models that took many rounds:

- **Agree on the look first.** Ask for two or three pictures that the game shall look like, and put your own picture beside them after each step. Words such as "realistic" cost a round each.
- **Look at each free model at the distance of the game** before you build on it. Many look good in a preview and lack a back wall, hold a whole street or have dark pictures. One light and one tone for all of them matter more than the detail of each.
- **Test the largest case early**: the whole city, the farthest view, all disasters at once. Shadows, shapes for far things and shaders that come late fail only there.
- **Play what the player does last.** The first click on a new weapon, a disaster or the end is where shaders and files are missing.
- **Show the frames a second from the first day** (`app.show_frames()`, F3). A person who plays sees at once what a change costs.
- **Take a fault to the engine**, with the smallest case ([above](#when-the-engine-lacks-something)). A trick in the game hides it from the next game.

## By kind of game

| The game has | Read |
| --- | --- |
| Models, pictures, fonts and sounds from outside | [assets.md](assets.md#in-a-game) |
| Walls, steps, hits, weight in 3D | [bump.md](bump.md) |
| Large pixels in 2D | [pixel.md](pixel.md) |
| Sharp drawings in 2D | [drawn.md](drawn.md) |
| Thousands of equal things with rules | [ecs.md](ecs.md) |
| Many lights, many nodes, large meshes | [drawing.md](drawing.md#in-a-game) |
| Menus, levels, scores, saves, sounds and all else | `tools/bit how WORDS` |

## Facts

- Labels: the last value of most calls is a struct, and you name only the fields that you change: `app.scene.sphere(0.5, at: .{ y: 1.0 }, colour: 0xe8590c)`. Which ones there are says `tools/bit api NAME`.
- At turn 0 some things are not there yet: menus have no place, a game of pixels is black, a figure has no pose. `wait 0.1` before the first `look` or `click`.

- One unit is one metre, `y` is up, and a camera or a light looks along its own `-z`. Angles are in radians, but the angle of
  a `Lens` is in degrees.
- Triangles go clockwise when you look at their front.
- A node that nobody changes costs the processor nothing: do not call `move_to`, `show` or `paint` in each turn for a thing that stands still (`examples/dominoes`).
- `start` and `turn` cannot read files, because traits in Blood are pure. `app.texture(path)` tells the engine to read a
  picture before the next frame, and `app.sound(path)` a sound (Ogg Vorbis or WAV). Paths count from the folder where the game starts.
- Files of your own go into the folder `assets` beside `game`: `pack` and `web` take all of it into the finished game, and `app.content("levels")` finds `assets/levels.toml`.
- `app.bytes(path)` gives the bytes of a file of your own, `.None` until the engine has read it. In `start` they are there at once: the engine runs `start` a second time.
- Weapons, levels, prices: a text file and `app.content("weapons")`, no reader of your own. [`docs/content.md`](content.md) has it on one page, `examples/golf` uses it.
- Trait functions cannot have `needs`. What a game wants from the machine it asks of `app`, and the loop does it. `std.Unsafe` cannot be in a bundle, so each `main` names it beside `bloodbit.Machine`.
- The game needs the package `bloodbit` in its `package.blood`, `geo` and `stage` when its own functions name a `geo.Vec3` or a `stage.Mesh`, and one `Dep` for each optional package.
- `blood guide` explains the language on one page, after `. bloodbit/tools/env.sh`. What it leaves out: `std.num.min` for whole numbers and `std.f32.min` for others, `std.f32.pow`, `std.text.join(list, ", ")`,
  `list.remove(i) ?? return` because it gives an `Option`, `let _ = app.play(sound)` when a call that gives a value is the last thing in an `if` or a function, a type for a list of plain numbers (`let all: Vec<f32> = [1.0, 2.0]`), and a closure that uses a name from outside cannot be kept in a variable: make it a function.

## A finished game

- `tools/bit pack NAME` (Windows: `tools\bloodbit.ps1 bit pack NAME`) makes a finished game in `dist` that starts on a computer without tools, with its shaders compiled.
- `tools/bit NAME phone` plays it on an Android phone or its emulator, on a Mac in the iPhone simulator, and answers with a picture, the times of its frames and its log: [phones](platforms.md#phones).
- `tools/bit web NAME` makes its web page. In a game of your own, call the tools from its folder: `bloodbit/tools/bit web game`, `bloodbit\tools\bloodbit.ps1 run game`.
- `BLOODBIT_HOME` names the folder of bloodbit when a game does not find it.
- Shops, achievements, reports of players: [shipping.md](shipping.md).
