# Bodies, casts and walkers (package `bump`)

## How to use it

```blood
let space = bump.Space {}
let ball = space.add(bump.Shape.Ball { radius: 0.5 }, at)                                   // also Box { size }, Capsule { radius, height }
let crate = space.add(bump.Shape.Box { size }, at, turn: turn, layer: 2, tag: 7)            // layers are bits, the tag is a number of your own
let rock = app.scene.body(node, mut space)                                                  // the triangles of a node and of all below it
space.move_to(ball, at); space.put(rock, at, turn); space.remove(crate)

if space.ray(from_, way) is .Some(hit) { hit.body; hit.at; hit.normal; hit.distance }       // `way` is also the length
if space.sweep(shape, at, way, but: ball, layers: 1 | 4) is .Some(hit) { ... }              // how far a shape can go
space.touches(shape, at, { touch => ... }, spare: 0.05)                                     // what it touches here, and how deep
space.meetings(1, 2, { body, touch => ... })                                                // all pairs of layer 1 with layer 2, each once
let place = space.free(shape, at)                                                           // the nearest place without a touch

let walker = bump.Walker { at: feet, layers: 1 }                                            // radius, height, step, steepest, gravity
walker.walk(space, wish, app.seconds)                                                       // `wish` in metres a second
walker.jump(1.2); walker.stands(); walker.ground; walker.middle()
```

First person in one line: `me.walk.step(mut app, me.space, mut me.walker)` moves a walker with the keys and puts the camera in its eyes.
`Node.tagged(space.tag(hit.body))` is the node of a body that `scene.body` made. `examples/court` uses all of it.

## How it works

- Each shape is a point, a line, a triangle or a box with a round skin, so one function (GJK) gives the distance of any two. Where they
  overlap, the sides and edges give the shortest way out (separating axes).
- A move goes forward by the distance that is certainly free, until it touches (conservative advancement). It ends less than a millimetre
  before the body, so the next question starts outside.
- All bodies are in one tree of boxes. A body that moves less than 10 cm keeps its place there. Triangles have a tree of their own, made at
  once. A space is always up to date, there is nothing to call before a question.
- Questions only read the space, so many threads can ask at the same time.
- A walker slides along walls, climbs steps up to `step`, stays on the ground when it goes down, and slides off slopes above `steepest`.
- `Scene.cast` and `App.pick` use the same tree for meshes of 64 triangles or more. They need no bodies.

## Measured

One thread, release, on a busy computer (load 40 on 16 threads): `blood build court.measure.main --release -o dist/measure`.

| What | Time for one |
| --- | --- |
| A tree of 100,352 triangles | 69 ms |
| A line of 10 to 30 m over these triangles | 2.7 µs |
| A capsule that moves 1 to 3 m over them | 0.5 µs |
| A step of a walker on them | 10 µs |
| A body that moves up to 10 cm, 10,000 in the space | 0.8 µs |
| All that touch among 10,000 balls (5,400 pairs) | 16 ms; boxes 29 ms |

Two things made the tree four times faster: `if a < b { a } else { b }` in place of `std.f32.min`, which also has rules for numbers that
are none, and no loop over a list of three tuples in the innermost function.

## Limits

- Triangles do not meet triangles. For a moving thing take balls, boxes and capsules.
- Bodies have no weight: a game moves them. `examples/court` lets balls jump with a few lines.
- A body that moves does not carry a walker; `walker.ground` tells which one it is.
