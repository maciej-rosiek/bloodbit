# Entities and systems (package `ecs`)

For thousands of equal things use entities, not nodes: this page has the whole API, and `examples/swarm` is a game with them.
Such a game is an `impl bloodbit.Crowd<Row.Part>` (`start`, `turn`, `draw`) and an `impl ecs.Rules<Row.Part>` (`each`, `whole`), and `main` calls
`bloodbit.play_crowd<Row.Part, Game>()`. Nodes, lights and the camera stay in `app.scene`.
`bloodbit.Herd<Row.Part, Game>` is the same game as a normal `bloodbit.Game` on one thread, for tools and for the web.

## How to use it

```blood
@derive(ecs.Row) struct Fish { at: geo.Vec3, way: geo.Vec3 = geo.Vec3.ZERO, hunger: Option<f32> = Option.None }

struct Sea { wind: geo.Vec3 }                                          // what all entities share

fn swim(mut at: Vec<geo.Vec3>, way: Vec<geo.Vec3>, wind: geo.Vec3, seconds: f32) {   // a system: writes `at`, reads `way`
    for i in 0..at.len() { at[i] = at[i].add(way[i].add(wind).scale(seconds)) }
}

impl ecs.Rules<Fish.Part> for Sea {
    fn each(mut part: Fish.Part, me: Sea, step: ecs.Step) {            // for many parts at once
        swim(mut part.at, part.way, me.wind, step.seconds)
        for i in 0..part.hunger.len() { if part.hunger[i] > 9.0 { part.asks.remove(part.ids[i]) } }
    }
    fn whole(mut me: Sea, mut world: ecs.World<Fish.Part>, step: ecs.Step) {}   // alone, after all parts
}

let world = ecs.World<Fish.Part> {}
let fish = Fish.add(mut world, Fish { at: geo.vec3(1.0, 0.0, 0.0), hunger: .Some(0.0) })
world.step(mut sea, 1.0 / 60.0)            // on all threads; `step_alone` is for one thread and gives the same
```

- `Fish.get(world, fish)`, `Fish.set(mut world, fish, row)`, `world.remove(fish)`, `world.alive(fish)`, `world.count()`, `world.find(fish)`.
- `world.save()`, `ecs.World.load<Fish.Part>(bytes)`, `world.hash()`.
- A component derives `bind.Pack`. A component of the type `Option<T>` is one that some entities do not have.

## In a game

```blood
impl bloodbit.Crowd<Fish.Part> for Sea {
    fn start(mut world: ecs.World<Fish.Part>, mut app: bloodbit.App) -> Sea { ... app.scene.stamp(bloodbit.cone(0.1, 0.4), colour: 0x4dabf7) ... }
    fn turn(mut me: Sea, mut world: ecs.World<Fish.Part>, mut app: bloodbit.App) {}                    // before each step
    fn draw(part: Fish.Part, me: Sea, mut to: bloodbit.Sheet) { for at in part.at { to.put(me.fish, at: at) } }   // many parts at once
}
// in main: bloodbit.play_crowd<Fish.Part, Sea>()
```

`draw` writes the numbers of each copy straight into the memory that goes to the card. One part makes one draw call for each stamp.
Clear materials are sorted by part, not by entity.

## How it works

- `@derive(ecs.Row)` writes `Fish.Part`: a `Vec` for each component, `ids` and `asks`. One part holds up to 512 entities that have
  the same components (the chunks of Unity DOTS). The `Vec` of a component that they do not have is empty, so **a loop over
  a component is the query**: it does nothing where the component is missing. For two such components, test `is_empty()` of both.
- **What a system reads and writes is its signature.** `mut` writes, all else reads, and the compiler refuses the rest.
- **The schedule cuts by entities, not by systems.** Each thread takes one part and runs all systems of `each` over it, in the order of the
  code. Two threads never hold the same part, so no systems can be in conflict, and nothing must be declared or
  checked while the game runs. A part also stays in the cache for all systems.
- `each` cannot see other parts. What it needs of others stands in `Self`, made by `whole` (a grid, a copy of the places). With `stages` more than 1,
  `each` and `whole` alternate: stage 0 makes the grid, stage 1 uses it.
- Changes to the structure go into `part.asks` and happen after the stage, in the order of the parts. A step without them takes no memory.
- **The result does not depend on the threads**: the parts always have the same size, and the changes always the same order.
  A test compares the bytes of both ways.
- The web has one thread, and there `step` runs one part after the other.

## What was measured

Blood 0.0.23, release build, a desktop processor with 16 threads that also did other work (load 35), RTX 3070. Two systems: three stars pull, then the motes
fly (`examples/swarm`; `blood build swarm.measure.main --release -o dist/measure` prints it again). Milliseconds, the best of 150 steps and in
brackets the mean, which shows the other work.

| Entities | Plain arrays, 1 thread | `step_alone`, 1 thread | `step`, 16 threads | `draw`, 1 thread |
| --- | --- | --- | --- | --- |
| 10,000 | 0.08 (0.24) | 0.10 (0.18) | 0.03 (0.25) | 0.9 |
| 100,000 | 0.87 (1.1) | 0.89 (1.3) | 0.21 (0.61) | 8.8 |
| 1,000,000 | 9.5 (15) | 9.7 (17) | 1.7 (6.8) | 94 |

The whole game with 100,000 motes, 2.4 million triangles and one shadow of the sun, at 1280 x 720: 72 to 194 frames a second under the same load.

- A system that takes its columns as parameters runs as fast as a loop over an array, 0.2 ns for each simple move: Clang uses vector instructions.
  The same loop through the fields of a struct took 1.0 ns. So pass columns, not the part.
- Bounds checks cost nothing measurable in such loops.
- One call for all threads costs about 10 microseconds and takes no memory.

## What Blood allows, and what not

| Question | Answer in 0.0.23 |
| --- | --- |
| Code from a struct at compile time | Yes: a `@deriver` writes structs, functions and impls |
| ... an impl of a generic trait | No. So `Fish.add(mut world, row)` and not `world.add(row)` |
| Another derive on a struct that a derive wrote | Only some (`Show` yes, `bind.Pack` no). So `ecs.Row` writes the saving itself |
| Write to disjoint slices from many threads | Yes, `par_for_chunks_mut`, checked at compile time, without unsafe code |
| Write to different fields of one struct from two tasks | No: a task only reads what it captures |
| Give a stored function or a closure to threads | No. So the systems are called from a trait function (`each`) and not kept in a list |
| Threads from a trait function | No, trait functions have no `needs`. So the main loop makes the step, not the `turn` of the game |

Other engines: [Unity DOTS](https://docs.unity3d.com/Packages/com.unity.entities@1.3/manual/concepts-archetypes.html) has chunks with one
array for each component, and [bevy](https://github.com/bevyengine/bevy/blob/main/crates/bevy_ecs/README.md) reads from the parameters of a system what it uses:
both ideas are here. [Shallot](https://github.com/dylanebert/shallot/tree/main/src/engine/ecs) keeps each field in an array by the number of the entity, and a sorted
list of numbers for each query; its loops jump through that list. No code was taken.
