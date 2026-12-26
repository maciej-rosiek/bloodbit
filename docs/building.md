# Levels from parts

The package `build` (add `Dep { name: "build" }`) makes meshes from curves, outlines and other meshes. `scene.add(mesh, ..)` shows one, and `scene.body(node, mut space)` makes it solid.
A whole place built like this is [`examples/lane`](../examples/lane/lane.blood).

## Curves

```blood
let road = build.curve([a, b, c, d], .{ closed: true })
app.scene.add(road.strip([geo.vec2(-1.6, 0.0), geo.vec2(1.6, 0.0)]), colour: 0xb39a78)       // a road: a line from left to right
app.scene.add(road.solid(build.circle(0.2)))                                                  // a pipe: an outline
for spot in road.spread(2.0) { app.scene.another(post, at: spot.beside(2.3)) }                // a post each 2 m, beside the road
let spot = road.at(metres)                                                                    // a cart that moves along
app.scene.move_to(cart, spot.at)
app.scene.set_turn(cart, spot.turn())
```

- All distances are metres along the curve, so a thing keeps its pace. `road.length()`, `road.near(point)` and `road.part(from, to)` give the length, the nearest place and a piece.
- `straight: true` goes from point to point without bends. `level: false` lets the curve go over head, for a roller coaster or a cable: up does not stay up then, but the curve never twists.
- A `Spot` has `at`, `ahead`, `up`, `side()`, `along`, and `beside(right, up)`.
- A curve through ground that is not flat: take `spread(1.0)`, give each place its height, and make a second curve from them, as the road of `lane` does.

## Outlines

- `build.extrude(outline, depth, .{ holes: [..] })`: a flat shape with a depth. `build.oblong(x, y, width, height)` and `build.circle(radius)` are outlines. The direction of the points does not matter.
- `build.turned(line, around)`: a line turned round the y axis, from the bottom to the top. `x` is the distance from the axis.
- `build.fill(outline, holes)`: only the triangles, in two dimensions.
- `Solid` has the holes, a colour, how many metres one picture covers, and `ends: false` for an open pipe.

## Shapes from shapes

```blood
let walls = build.without(stage.box(geo.vec3(6.0, 3.0, 4.6)), stage.box(geo.vec3(5.5, 3.2, 4.1)))   // hollow
walls = build.without(walls, door, build.at(0.0, -1.5, 2.3))                                        // a door where the other shape stands
```

- `without` cuts the second shape out of the first, `with_` makes one shape of both without the faces inside, `shared` keeps what both have. The third value is a `geo.Transform` for the second shape.
- Both shapes must be closed. The result is closed too: no gaps where a cut meets an edge.
- It is for the start of a level and for shapes of up to a few thousand triangles, not for each frame. Bones and custom numbers of the corners are lost.

## Kits: pieces on a grid

```blood
let kit = build.Kit { cell: geo.vec3(1.5, 3.0, 1.5) }
kit.join(["wall", "door"])
let unknown = kit.plan("##D##\n#...#\n#####", [("#", "wall"), ("D", "door")])
for piece in kit.pieces() { app.scene.another(parts.get(piece.name), at: piece.at, turn: piece.turn) }
```

- `join` picks the piece by its neighbours: `wall_alone`, `wall_end`, `wall_line`, `wall_corner`, `wall_tee` or `wall_cross`, each with the turn that fits. A line goes along x, an end holds on to the right,
  a corner to the right and to the back, a tee also to the left. Doors turn along their wall.
- `kit.put(cell, name, turns)`, `clear`, `piece(cell)` and `cell_of(place)` change it while the game runs. A `plan` for another floor has `floor: 1`.
- `plan` gives back the letters that nobody explained.

## One thing in many places

- `scene.another(node, at: ..)` is another one with all that the node carries: shapes, lamps, cameras, particles, a model. Equal shapes stay one draw. Change one field of one copy:
  `scene.paint(scene.find(post, "glass") ?? post, 0xff0000)`. Clips and tweens that run stay with the first.
- Kinds in a [content file](content.md) can be like others and say only what is different:

```toml
[post]
high = 2.6
glass = 0xffd9a0

[red]
like = "post"
glass = 0xff5a3c
```

## Levels from Blender

`tools/bit add level.blend` (or a `.glb` with lights) keeps lamps, suns, spots, cameras and custom properties. They come with the model, in each copy of it:

- a lamp shines at once. `scene.set_light(scene.find(level, "Bulb") ?? level, ..)` changes it, and `scene.show` switches it off;
- `scene.eye = scene.find(level, "View") ?? scene.eye` looks through a camera. A game without a camera takes the first one that a model brings;
- an empty is a place: `scene.world_position(scene.find(level, "Start") ?? level)`. Its custom properties are facts: `scene.fact(node, "team")`, and `scene.with_fact(level, "team")` gives all nodes with one.

Models that you added before this need `tools/bit add` again. Area lights become no lamps, and lamps of `.fbx` files are still left out. `--rig` drops all of them.

## Levels from Tiled and LDtk

```blood
let level = try { build.read_drawn(app.bytes("first.tmj") ?? return)?[0] } catch { build.Broken { what } => ... }
let ground = level.layer("ground") ?? build.Tiles {}
ground.at(x, y)                       // the number of a tile, 0 is empty
ground.name_at(x, y)                  // its class in Tiled, or its name in the IntGrid of LDtk
for enemy in level.kind("Enemy") { app.scene.another(wolf, at: enemy.ground()); enemy.number("speed", 2.0) }
```

- Everything is in cells, x to the right and y down, so one cell is one metre when you use the numbers as they are. `ground()` lays a mark on the floor of a 3D world.
- A `Mark` has `name`, `kind`, `at`, `size`, `turn`, `points` (lines and outlines) and `facts` (its properties).
- Tiled: save as `.tmj` with the tile layer format CSV. Layers in groups, flipped tiles and maps without an end work. Classes in a tile set of its own file (`.tsj`) are not read.
- LDtk: one file with all levels; levels in separate files are refused with a message. A layer keeps one tile for each cell, the last one.
