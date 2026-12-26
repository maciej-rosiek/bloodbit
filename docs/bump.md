# Bodies, weight, casts and walkers (package `bump`)

`app.pick()` and `scene.cast(ray)` find nodes. For things that stop each other use a `bump.Space`: this page has the whole API, and
`examples/court` is a game with it. `scene.body(node, mut space)` makes a body from the triangles of a node, `space.ray` and `space.sweep` ask what
is on the way, and `bump.Walker` is a character that climbs steps and slides along walls (`Walk.step` for first person).
For paths and crowds that find their way use `ways`: [ways.md](ways.md).
With `heavy: 20.0` a body falls, rests and pushes: call `space.step(app.seconds)` in each turn. `examples/tower` has joints and a motor.
In two dimensions the same is a `flat.Space`: [pixel.md](pixel.md).

## How to use it

```blood
let space = bump.Space {}
let ball = space.add(bump.Shape.Ball { radius: 0.5 }, at)                                   // also Box { size }, Capsule { radius, height }
let crate = space.add(bump.Shape.Box { size }, at, turn: turn, layer: 2, tag: 7)            // layers are bits, the tag is a number of your own
let hill = space.add(space.land(heights, 129, 1.0), at)                                     // a map of heights with 129 in a row, 1 m apart; see land.md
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

Bodies with weight:

```blood
let crate = space.add(bump.Shape.Box { size }, at, heavy: 20.0, grip: 0.6, bounce: 0.1)     // kilograms; also speed, spin, meets (layers that stop it)
let table_shape = space.group([bump.Piece { shape: top, at: up }, bump.Piece { shape: leg }])     // many shapes in one body; the mass comes from all
space.step(app.seconds)                                                                     // moves all that has weight
if !space.asleep(crate) { app.scene.move_to(node, space.at(crate)); app.scene.set_turn(node, space.turn(crate)) }

space.push(crate, hard, at)                                                                 // kilograms times metres a second
space.speed(crate); space.spin(crate); space.set_speed(crate, speed, spin); space.gravity
space.carry(lift, at, turn, seconds)                                                        // before a step: a body without weight goes there, pushes and takes along
for knock in space.knocks { knock.one; knock.other; knock.at; knock.hard; knock.speed }     // the new hits of the last step, for sounds and damage

let door = space.hinge(panel, wall, at, axis, low: 0.0, high: 1.5, speed: 2.0, force: 50.0) // also pin, weld, rope; `Body.NONE` is the world
let neck = space.pin(head, chest, at, high: 0.6)                                             // bends to each side, but not farther than so many radians
space.hold(door, strong: 4000.0)                                                            // other ends, another motor, and the newtons that break it
space.holds(door); space.cut(door)
space.forget(table_shape)                                                                   // the memory of a group or of triangles comes back
let before = space.clone()                                                                  // the whole state; the same steps give the same result
```

A walker that pushes a crate and can stand on it: the crate is in the layers of the walker, and `shove` comes before `walk`.

```blood
let crate = me.space.add(bump.Shape.Box { size }, at, heavy: 60.0)
me.walker.shove(mut me.space, wish, app.seconds)                                            // a fifth value is the force in newtons, else 400
me.walker.walk(me.space, wish, app.seconds)
me.space.step(app.seconds)
```

`examples/tower` uses weight, joints and a motor.

First person in one line: `me.walk.step(mut app, me.space, mut me.walker)` moves a walker with the keys and puts the camera in its eyes.
`Node.tagged(space.tag(hit.body))` is the node of a body that `scene.body` made. `examples/court` uses all of it.

## How it works

- Each shape is a point, a line, a triangle or a box with a round skin, so one function (GJK) gives the distance of any two. Where they
  overlap, the sides and edges give the shortest way out (separating axes).
- A move goes forward by the distance that is certainly free, until it touches (conservative advancement). It ends less than a millimetre
  before the body, so the next question starts outside.
- All bodies are in one tree of boxes. A body that moves less than 10 cm keeps its place there. Triangles have a tree of their own, made at
  once; a map of heights needs none. A space is always up to date, there is nothing to call before a question.
- Questions only read the space, so many threads can ask at the same time.
- A walker slides along walls, climbs steps up to `step`, stays on the ground when it goes down, and slides off slopes above `steepest`.
- Weight: four small steps in each step, with soft contacts that keep the pushes of the step before (the "soft step" way that Erin Catto wrote
  about). Bodies that rest for half a second fall asleep together and cost nothing until something touches them. A fast body stops at the first
  body without weight on its way.
- Only `+ - * /` and square roots, in a fixed order, so each system must give the same numbers. Two runs and a copy do in the tests; nobody has
  compared two systems yet.
- `Scene.cast` and `App.pick` use the same tree for meshes of 64 triangles or more. They need no bodies.

## Measured

One thread, release, on a busy computer (load 40 on 16 threads): `blood build court.measure.main --release -o dist/measure`,
and `court.rubble.main` for the bodies with weight (mean of the first three seconds).

| What | Time for one |
| --- | --- |
| A tree of 100,352 triangles | 69 ms |
| A line of 10 to 30 m over these triangles | 2.7 µs |
| A capsule that moves 1 to 3 m over them | 0.5 µs |
| A step of a walker on them | 10 µs |
| A body that moves up to 10 cm, 10,000 in the space | 0.8 µs |
| All that touch among 10,000 balls (5,400 pairs) | 16 ms; boxes 29 ms |
| `step` of 216 boxes and balls that fall on a heap (420 contacts) | 1.5 to 2.1 ms |
| The same with 1,000 (1,650 contacts) and 2,744 (4,729) | 6.4 to 9.5 ms and 20 to 38 ms |

Two things made the tree four times faster: `if a < b { a } else { b }` in place of `std.f32.min`, which also has rules for numbers that
are none, and no loop over a list of three tuples in the innermost function.

## Limits

- Triangles do not meet triangles. For a moving thing take balls, boxes and capsules.
- A body of triangles has no weight. Use a group of boxes for a rough thing that falls.
- A step runs on one thread.
- Two bodies on one joint do not press on each other.
- A walker pushes only with `shove`. For things that come to it, such as balls that bounce off, give it a body and `carry` that along, as `examples/court` does.
