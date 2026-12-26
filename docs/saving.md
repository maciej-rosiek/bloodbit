# Saving

Three ways, from small to large.

| What | How |
| --- | --- |
| One value, such as the best score or the options | `app.save("best", 12)` and `app.saved<i64>("best")` |
| The whole game: the scene, the camera, the bodies and your struct | `app.save_game("quick", me)` and `app.load_game("quick", mut me)` |
| What the player pressed, to play it again | `tools/bit GAME save NAME`, `BLOODBIT_TAPE` |

## The whole game

```blood
@derive(papers.Kept) struct Tower { space: bump.Space, parts: Vec<Part> = [], hits: u64 = 0 }
@derive(Copy, papers.Kept) struct Part { node: bloodbit.Node, body: bump.Body }

fn turn(mut me: Tower, mut app: bloodbit.App) {
    if app.input.did("save") { app.save_game("quick", me) }
    if app.input.did("load") { app.load_game("quick", mut me) }
}
```

After `load_game` all nodes, materials, geometries and bodies have the names that they had, so what your struct holds is right again. Bodies go on bit for bit as they would without the break.
`examples/tower` does it in the middle of a fall: press S, wait, press L.

- `load_game` works in `turn`, not in `start`, and when `app.loading().left` is 0. Without a saved game of this name it takes the file `assets/NAME.scene` of your game, some frames later: ask again.
- `app.saved_games()` gives the names for a menu. `app.game_text(me)` and `app.read_game(text, mut me)` do the same with a text, without a file.
- A field of your struct can be a number, a text, `bool`, `geo.Vec2`, `Vec3`, `Quat` and `Colour`, `Option`, `Vec`, a map with texts as names, a pair, a node, material, geometry, texture or model, `bump.Space`, `Body` and `Link`, `ecs.World`,
  `Steady`, `Orbit`, `Walk`, `geo.Chance`, and each struct and enum with `@derive(papers.Kept)`. `@papers.Kept(how: "not")` before a field leaves it out; it needs a first value. With `how: "stays"` it is left out too, but after a load it has what it had in the open game: for tables that `start` read from files.
- A run without a window keeps saved games only until its end, unless `BLOODBIT_SAVES=file` names a file. That is for the program itself: `tools/bit` always begins without saves, so that a tape gives the same each time. To test what stays after the end, build with `tools/bit build GAME` and start `dist/GAME` twice with `BLOODBIT_SAVES`.

## The file

It is text in the form of TOML, for a person and for an agent. A saved game lies in the folder of the other saves as `NAME.scene`. The engine reads the files when the game starts.

```toml
[game.space.body.3]
shape = { Box = { size = [3, 0.5, 0.9] } }
at = [0, 4, 0]
heavy = 8

[scene.node.6]
at = [0, 4, 0]
measure = [3, 0.5, 0.9]
what = { Mesh = { geometry = 0, material = 2 } }

[scene.material.2]
standard = { colour = 0xd9a066, roughness = 0.7 }
```

A field that is not there has its first value. A body that you move wakes up, and so do its neighbours. A mistake changes nothing in the game: `app.faults` has it with its line, and an unknown name with the one that you may mean.

An older file still loads as long as the fields have their names: new fields get their first values. When the engine must change more than that, the number `form` in the file changes too, and an old file gives a clear message.

## What is not in it

- Models and pictures from files: the file has their names, and `start` must ask for the same ones. A picture that the game makes is in the file up to 1024 x 1024 pixels, a mesh up to 4 million numbers.
- Sounds that play, menus, tweens of menus, and what `Scene.rise` does at that moment.
