# Large lands (package `land`)

The package is optional: a game that does not name `land` in its `package.blood` has none of its code. `examples/alps` uses all of it.

```blood
fn start(mut app: bloodbit.App) -> Alps {
    let field = land.Field.new(1025, 1025, 2.5, { x, z => height(x, z) })                 // counts, metres between two heights, places in metres from the middle
    let hills = land.Land.new(mut app.scene, move field, [                                // up to four paints
        land.Paint { material: .Some(app.material("grass")), metres: 3.0 }                // the pictures of `assets/grass.material`
        land.Paint { picture, normal, metres: 9.0, roughness: 0.85 }, land.Paint { colour: 0xcfc4ac }
    ])
    hills.cover(mut app.scene, { spot => if spot.slope > 0.8 { [0.0, 1.0, 0.0, 0.0] } else { [1.0, 0.0, 0.0, 0.0] } })   // how much of each paint
    let _ = hills.body(mut space)                                                         // walkers, lines and bodies with weight meet the ground
    ...
}

fn turn(mut me: Alps, mut app: bloodbit.App) { ...; me.hills.show(mut app.scene) }        // in each turn, after the camera moved

hills.field.height(x, z); hills.field.normal(x, z); hills.field.spot(x, z); hills.field.on(at)     // for trees, houses, tracks
hills.form(mut app.scene, mut me.space, at, 8.0, { spot => spot.height - 1.0 })           // digs or fills, also for the body
hills.cover_near(mut app.scene, at, 8.0, { _ => [0.0, 0.0, 1.0, 0.0] })                   // a path, a burnt circle
```

- `land.Field.read(bytes, 1025, 2.5, 0.0, 600.0)` takes a map from another program: whole numbers of 16 bits, the lower byte first (`.r16`), 0 is the first height and 65535 the second.
- `form` can go 50 metres below and above the first heights; the last value of `Land.new` changes that. It sends the whole maps to the card again, so do not call it many times in one turn.
- The map can have up to 8192 heights on a side on most cards. Each height costs 12 bytes on the card and about 20 in memory.
- For a body without a picture: `space.land(heights, across, cell)` in [`bump`](bump.md) is the shape alone, and `space.form` changes a part of it.

## How it works

- One flat square of 32 x 32 is drawn many times (a "CDLOD" of Filip Strugar): small near the eye, and twice as wide with each step away. The card reads the heights from a picture and lifts the corners.
  Before a square becomes the next larger one, each second corner moves to its neighbour, so there are no gaps and no jumps.
- The light comes from the slopes of the whole map, not from the triangles, so a far mountain looks the same with fewer triangles.
- Paints lie on the ground from above, and on steep sides from the side, so nothing is drawn out. Bright grains of a paint come through first where two meet. Far away a picture gets larger, so that its repeats do not show.
- The body makes only the triangles that somebody asks for, so it needs no tree. Near the eye they are the ones in the picture.
- Measured with `alps` (1025 x 1025 heights, 2,700 trees, 1280x720, RTX 3070): the picture takes the card 0.8 ms, of which 0.25 ms are the shadows of the sun.

## What it cannot do

- No caves and no overhangs: one height for each place. Put a mesh there, or use [`voxel`](voxel.md).
- All of the map is in memory. A world without an end is on the [roadmap](roadmap.md).
- Of a material only the colours and the normals count, with one roughness for each paint.
- It makes no rivers, no wear by rain, and no grass; it has the heights for them.
