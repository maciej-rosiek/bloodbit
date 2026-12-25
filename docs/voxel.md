# Voxels and destruction (package `voxel`)

The package is optional: a game that does not name `voxel` in its `package.blood` has none of its code.

## A world that breaks

```blood
fn start(mut app: bloodbit.App) -> Yard {
    let land = voxel.Grid.new(voxel.spot(288, 96, 288))                                  // counted in voxels, y is up
    let brick = land.paint(voxel.Paint { colour: geo.hex(0xb5563c) })               // a number from 1 to 255; 0 is air
    let _ = land.fill(voxel.spot(20, 0, 20), voxel.spot(80, 40, 23), brick)              // a box, both corners included
    Yard { world: voxel.World.new(mut app.scene, move land, 0.1) }                       // a voxel is 0.1 m
}

fn turn(mut game: Yard, mut app: bloodbit.App) {
    if app.input.clicked(.Left) { if game.world.cast(app.scene, app.ray()) is .Some(met) {
        let _ = game.world.hit(mut app.scene, met.struck.at, 0.6, 5.0)                      // a hole of 0.6 m, and a push for what comes loose
    } }
    game.world.fall(mut app.scene, app.seconds)
    game.world.plan(app.scene, app.scene.position(app.scene.eye))
}

// The meshes come from all threads, in the same frame as the change.
fn shapes(game: Yard) -> u64 { game.world.shapes() }
fn shape(game: Yard, number: u64) -> stage.Mesh { game.world.shape(number) }
fn shaped(mut game: Yard, mut app: bloodbit.App, move meshes: Vec<stage.Mesh>) { game.world.shaped(mut app.scene, move meshes) }
```

`examples/breach` is the whole game. `world.show(mut app.scene, eye)` does the work of `plan` and the three functions on one thread.

- `world.wear(material)` gives all voxels a look of your own, for example from `scene.shader(..)`: the colour of a voxel is in `CUSTOM0.rgb`, and `UV` and `UV2` have roughness, metalness, glow and shade.
  Call it before the first mesh. `examples/tarn` draws tiles with it.
- What touches the floor of the ground grid (`y` = 0) stands. After a hit, what has no way to the floor falls as a part of its own.
- `world.parts` are the loose parts. `hit_part` breaks one, `drop` adds one from a grid, `remove` takes one away.
- `world.space` has the bodies of the parts and of the ground. Put your own crates into it: `fall` moves them too. For a player call
  `world.tread(app.scene, walker.at, 2.0)`, then `walk.step(mut app, world.space, mut walker)`: it climbs, falls into holes and stops at walls.
- `heavy` (kilograms of a cubic metre), `space.gravity`, `brittle` (the speed in m/s from which a part cracks), `dust` (parts with fewer voxels vanish), `most_parts` and `most_meshes` are yours to set.
- `voxel.Model` is a grid in the scene without falling parts: `Model.new`, `model.show(mut app.scene, eye, most)`, `model.cast`.
- `Grid`: `get`, `set`, `fill`, `fill_ball`, `cut`, `cut_ball`, `put` (one grid into another), `cast`, `break_off`, `split`, `save`, `Grid.load`, `hash`.
  A grid is plain data. The same calls give the same hash on all systems.

## A land that is made while the player walks

`examples/tarn` is a game of blocks, a metre each. Its grid has 4096 x 96 x 4096 voxels and is empty at the start: a chunk of air costs almost nothing. `raise` in
`land.blood` fills 32 x 32 columns when they come near, and `cut` empties those that are far. What the player changed is kept beside it and comes back.
`world.hit(mut app.scene, middle, 0.45, 0.0)` takes out exactly one block of a metre, and what hung on it falls.

## Files of MagicaVoxel and meshes

```blood
if app.bytes("town.vox") is .Some(bytes) {                                      // in `start`: there at once
    try { land.put(voxel.Vox.read("town.vox", bytes)?.whole()?.grid, voxel.spot(10, 8, 10)) } catch { trouble => app.scene.trouble("$trouble") }
}
let .Some(ring) = voxel.Grid.of_mesh(bloodbit.torus(0.75, 0.22), 0.1, voxel.Paint { colour: geo.hex(0xd8d2c4) }) else { return }
land.put(ring.grid, voxel.spot(188, 25, 176).add(ring.corner))
```

- `Vox.read(file, bytes)` gives `models` (each a `Grid`) and `stands` (name, model, place and turn in the scene). `vox.piece(i)` is one part, turned as in the
  scene; `vox.whole()` is the scene in one grid. The up of the file (`z`) is `y` here, and its front looks to `+z`.
- It knows models, scenes with groups, turns and hidden parts, colours, and the materials metal, emission and glass (glass has its colour, but is not clear).
  Of an animation it takes the first picture.
- A broken file fails with `voxel.Broken`: `town.vox: a voxel lies outside its model`. The tests read 10,000 broken files.
- `Grid.of_mesh(mesh, metres, paint, hollow)` fills a closed mesh, or makes only its shell. The colours of the corners go over the paint; pictures do not count.

## How it works

- A grid has chunks of 32 x 32 x 32 voxels, one byte each. A chunk with only one paint has no bytes.
- `weave.blood` joins equal faces to large rectangles, with a soft shade in the corners. Chunks with many triangles have two coarser levels.
  Only changed chunks get a new mesh, the nearest ones first.
- `loose.blood` finds what came loose. It looks at upright runs of voxels, the lowest first, so it can stop early when a piece still stands.
- Weight comes from the bodies of [`bump`](bump.md). A part is a group of at most ten boxes with coarser cells for a rough shape (`boxes.blood`), and the ground gets
  exact boxes for each chunk, but only near something that moves. A hit faster than `brittle` cracks a part in two.

## Limits

- A part holds as long as one voxel joins it to the floor: there is no strain in the voxels. Rough parts can lie a voxel or two in each other.
- Clear voxels (glass) are not possible: each voxel hides what is behind it.
- A side of a grid has at most 4096 voxels, a grid at most 255 paints.
- In a browser there is one thread, so a `World` makes at most 16 meshes in a frame there. The rest follows in the next frames.

## What it costs

Measured on a Ryzen 7 5700X (16 threads) and an RTX 3070 while other programs kept all threads busy: `blood build valley.measure.main --release -o dist/measure`.

The first number comes from a quieter run, the second from one with three programs on each thread.

| Work | Mean | Best |
| --- | --- | --- |
| Mesh of a chunk, with its coarse levels | 0.4 to 0.9 ms | 0.06 ms |
| A hit of 12 voxels across in a land of 512 x 128 x 512, with the search for loose parts | 0.1 to 0.3 ms | 0.04 ms |
| Its new meshes (at most 9 chunks), on one thread | 1.7 to 3.4 ms | 0.4 ms |
| A step of 200 loose parts that all roll on hills (up to 1,200 contacts), on one thread | 4.6 to 12 ms | 0.4 ms |
| A line across the whole land | 0.006 to 0.03 ms | |
| Save of the land, 17 million voxels in 17 MB | 31 to 62 ms | 30 ms |
| Load of the land | 20 to 48 ms | 18 ms |

The first step of so many parts can take 50 ms, because the ground below them gets its bodies. Parts that lie still cost nothing.

`examples/valley` draws its 512 x 128 x 512 voxels with 103 to 206 frames a second at 1280 x 720, with 1.1 million triangles in 890 draws. The card needs
0.7 ms for that. `examples/breach` has 215 to 269 frames a second. During 700 shots in 23 seconds it kept at least 68, and its memory stayed at 487 MB.
