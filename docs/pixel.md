# Games of pixels (packages `pixel` and `flat`)

`pixel` paints a small picture and shows it with large pixels that stay sharp. `flat` is the physics of two dimensions: weight, joints, casts and a
character that runs and jumps. Each works without the other. They are optional, and no other package names them.

Six examples: `examples/toys` (a box of toys, all joints), `examples/cave` (a platform game with light), `examples/pinball` (a fast ball, flippers),
`examples/sneak` (seen from above: guards that see, hunt and go back), `examples/underbough` (a land to dig and build in, with nearly all of both packages),
`examples/glow` (a cellar with soft light).
Start one with `sh tools/run.sh cave`. A small whole game to begin with is the recipe [platformer](../recipes/platformer/platformer.blood).

## A new game

`sh tools/new.sh ../my-game`, then add `pixel`, `flat` and `geo` to its `package.blood`, as `examples/cave/package.blood` does. The shortest game with both:

```blood
struct Drop { screen: pixel.Screen, space: flat.Space = flat.Space {}, ball: flat.Body = flat.Body.NONE }

impl bloodbit.Game for Drop {
    fn start(mut app: bloodbit.App) -> Drop {
        let me = Drop { screen: pixel.screen(mut app, 320, 180) }
        me.space.add(.Box { size: geo.vec2(320.0, 20.0) }, geo.vec2(160.0, 170.0))
        me.ball = me.space.add(.Ball { radius: 6.0 }, geo.vec2(160.0, 20.0), heavy: 1.0, bounce: 0.7)
        me
    }
    fn turn(mut me: Drop, mut app: bloodbit.App) {
        me.space.step(app.seconds)
        me.screen.clear(pixel.INK[1])
        me.screen.rect(geo.vec2(0.0, 160.0), geo.vec2(320.0, 20.0), pixel.INK[9])
        me.screen.disc(me.space.at(me.ball), 6.0, pixel.INK[5])
        me.screen.show(mut app)
    }
}
```

A place is a `geo.Vec2` in pixels, `y` goes down, and angles go with the clock.

## Painting

```blood
let screen = pixel.screen(mut app, 320, 180)                              // in `start`; the picture has this size on each window
screen.fit(app, 180, 180)                                                 // or in each turn, before all else: the shape of the window, see "Phones"
screen.clear(pixel.INK[0])                                                // begins a picture; colours are 0xRRGGBB, INK has 16 that fit together
screen.rect(at, size, colour, 0.5); screen.disc(at, 5.0, colour)          // also ring, line, dot; the last number is how much covers
screen.shape(corners, colour); screen.rim(corners, colour)                // any shape, for example `space.outline(body)`
screen.fade(top, bottom)                                                  // a sky, mixed as a pattern. Call `clear` before it: only `clear` moves the picture to `look`

let hero = pixel.art(text)                                                // lines of letters: 0-9 and a-f are INK, others are clear, `|` parts frames
screen.art(hero, at, frame: 1, flip: true)                                // the middle is at `at`; also turn, size, alpha, paint (all in one colour)
screen.tiles(map, tiles, "#=")                                            // `#` in the map is frame 0, `=` is frame 1; `screen.grid` for numbers
for at in pixel.places(map, "o", 16.0) { ... }                            // where a letter stands
screen.say("score 20", at, size: 2, middle: true, shade: .Some(0))        // `pixel.wide(words)` is the width

screen.follow(hero_at, app.seconds, low, high)                            // moves `screen.look` softly, inside of the world
screen.shake(3.0)                                                         // ends by itself
screen.light(at, 60.0); screen.dark(0x303050)                             // lights first, then the dark takes all else
for one in walls { screen.wall(space.outline(one)) }                       // before the lights: any shape that stops them; `screen.soak` is how deep its skin is lit
screen.lamp(at, 4.0, 0xffd9a0, 40.0); screen.glow(corners, 0xff6a2a, 20.0)   // soft light: a round lamp and a shape that shine 40 and 20 pixels far, see below
screen.radiance(0x101018, 0x80a0ff, 0.8)                                  // in place of `dark`: what is left without light, the sky, how much light walls give back
screen.over()                                                             // from here places count from the corner of the picture: points, words
screen.whole = false                                                      // always fills the window; else a small rim stays where that makes all pixels equal and sharp
screen.show(mut app)                                                      // the last call of a turn; `pixel.sheet(320, 180)` is a picture without a window

screen.mouse(app)                                                         // the place of the world below the mouse or the finger
let dust = pixel.Dust {}                                                  // `burst`, `turn` and `paint`: sparks, smoke, crumbs
let hop = app.sounds.make(pixel.blip(300.0, 700.0, 0.12))                 // a short sound: from, to, seconds, wave, volume
screen.take(bytes)                                                        // a whole picture of a renderer of your own
```

## Weight, joints and casts

```blood
let space = flat.Space {}                                                 // metre: 16 pixels; gravity
let wall = space.add(flat.Shape.Box { size }, at)                         // also Ball { radius }, Capsule { radius, height }, flat.poly(corners)
let crate = space.add(flat.Shape.Box { size }, at, heavy: 5.0, grip: 0.6, bounce: 0.1)   // see `flat.Kept` for all: layer, meets, tag, turn, speed, fast ...
let ledge = space.add(shape, at, one_way: true)                           // things come through from below
let door = space.add(shape, at, ghost: true)                              // stops nothing, and tells what is in it
let belt = space.add(shape, at, belt: 30.0)
space.tiles(map, 16.0, "#")                                               // bodies for a map; neighbours become one box, so nothing catches between them

space.step(app.seconds)                                                   // better in even steps, see `bloodbit.Steady`
space.at(crate); space.turn(crate); space.speed(crate); space.outline(crate)
space.push(crate, hard, at); space.blast(at, 60.0, 250.0); space.set_speed(crate, speed, spin)
space.carry(lift, at, 0.0, seconds)                                       // before a step: pushes others and takes them along
for knock in space.knocks { knock.one; knock.other; knock.at; knock.hard }      // the new hits, for sounds and damage
for (ghost, body) in space.entered { ... }                                // what came into a ghost

let hinge = space.hinge(one, other, at, low: -0.9, high: 0.0, speed: 20.0, force: 3e6)   // `flat.Body.NONE` is the world; a force makes it a motor
space.weld(one, other, at); space.rope(one, other, at_one, at_other); space.spring(one, other, at_one, at_other, often: 2.0)
space.slide(one, other, at, axis); space.wheel(wheel, car, at, axis, low: -4.0, high: 4.0)
space.hold(hinge, speed: -9.0, force: 3e6); space.holds(hinge); space.cut(hinge)         // `strong` in a hold breaks it
let hand = space.grab(space.under(mouse), mouse); space.drag(hand, mouse) // the mouse takes hold

if space.ray(from_, way) is .Some(hit) { hit.body; hit.at; hit.normal }   // `way` is also the length
space.sweep(shape, at, way, but: crate, layers: 1 | 4); space.touches(shape, at, { touch => ... }); space.inside(door)
```

## Who sees whom

```blood
let eye = flat.Eye { at, way: geo.Vec2.RIGHT, wide: 1.1, reach: 88.0 }    // `wide` is the whole angle; without it the eye looks all round
if space.sees(eye, space.at(hero), layers: 1) { ... }                     // `layers` are those that hide: give people and glass another one
screen.shape(space.sight(eye, layers: 1), 0xfff0a0, 0.3)                  // the exact shape of what it sees
```

The bodies that the eye and the place are in hide nothing, and a platform with `one_way` hides nobody. For fog, light the hero with a far `screen.light` between walls and call
`screen.dark`; paint other people only when `space.sees` finds them, as `examples/sneak` does.

## Ways round walls

```blood
let floor = flat.floor(MAP, 16.0, "#", 5.0)                              // the lines, the size of a square, the walls, and the radius of the body
let route = flat.Route { path: floor.path(at, goal) }                     // the shortest way, with room for the body at each corner; empty when there is none
space.set_speed(guard, route.way(space.at(guard)).scale(58.0), 0.0)       // in each turn; the way is zero at the end
let flow = floor.flow([goal]); floor.along(flow, at); floor.far(flow, at) // many with one goal: one flow for all
floor.set(5, 3, 0)                                                        // a door shuts: 0 is a wall, 1 good, more is slower
floor.near(at); floor.clear(at, goal); floor.cost(5, 3)                   // the nearest free place, whether one can go straight, what a square costs
```

The radius is at most half of a square, so a body fits through each gap of one square. `flat.floor_of(costs, across, size, radius)` takes numbers in place of letters. After `set` make flows new; a known path
stays as it was, so ask for a new one. The guards of `examples/sneak` hunt this way. It is the package `ways` ([ways.md](ways.md)) for a map seen from above.

## Soft light

`light` and `dark` make the look of an old screen: circles of light with hard shadows. `lamp`, `glow` and `radiance` make light that goes from each place to each other one, as in a true room:
a large lamp has soft shadows, the sky comes in through a hole, and a red wall makes the floor beside it red. `examples/glow` shows both; L changes from one to the other. `examples/underbough` has a sun, a moon and lamps in a land that changes.

```blood
for one in walls { screen.shape(space.outline(one), colour); screen.wall(space.outline(one)) }   // a wall gives light back in the colour that is painted there
for torch in torches { screen.lamp(torch, 3.0, 0xffb870, 30.0) }          // the size, the colour, and how far it is as bright as white; at twice the way half as bright
screen.glow(lava, 0xff6a2a, 20.0)                                         // any shape shines: lava, a window, a sign
screen.lamp(hero, 2.0, 0xffd8a0, 30.0, hides: false)                      // throws no shadow in the light of others: a spark, or the lamp of a hero
screen.haze(smoke, 0.7)                                                   // smoke or dim glass: ten pixels of it let 0.7 of the light pass
screen.sun(geo.vec2(0.3, 1.0), 0xfff0d0)                                  // the way of its light; then its strength, and its angle: 0.1 at first, a small one has sharp shadows
screen.radiance(0x101018, 0x80a0ff)                                       // the last one: it puts the light on all that is painted so far
```

- The number of lamps and walls hardly counts, only the size of the picture. `screen.cell = 4` takes less than half of the time, for a large picture, and `1` has the sharpest shadows and takes three times as long. It is 2 at first. A large picture on the web needs 4. In a land of squares take a part of a square, so that the light ends where the rock does: `examples/underbough` has 4 for squares of 12.
- A lamp hides what is behind it, so it throws a shadow in the light of others, but not with `hides: false`. `radiance` counts each `screen.light` too, with its hard shadows.
- An open place is as bright as the sky and the sun together. Both come from outside of the picture: a roof that is above it needs its `wall` too, at most 16 cells or `screen.around` pixels away. The sky comes from above, and from the sides where nothing is above the edge of the picture. In a cave without a hole give it 0, or make it darker with the depth.
- Light that goes from wall to wall takes one more step in each turn, so a room gets bright within some turns after a lamp goes on. The first picture is whole at once.

## A land that changes, with slopes

`flat.Land` is a map of numbers that keeps its bodies right while squares change. 0 is empty, 1 is the first of the tiles.

```blood
const TILES: [flat.Tile; 4] = [
    flat.Tile {}                                                          // full; tiles that are equal become one body, so nothing catches between them
    flat.Tile { form: flat.Form.Slope { left: 0.0, right: 1.0 } }         // how high it is at each side; 0.0 to 0.5 and 0.5 to 1.0 beside each other are one gentle slope
    flat.Tile { form: flat.Form.Ledge }                                   // others come through from below
    flat.Tile { kept: flat.Kept { belt: 40.0, grip: 1.0 } }               // all that `space.add` knows
]
let land = flat.land(320, 112, 12.0, TILES)                               // empty; also flat.written(lines, "#/-", 12.0, TILES) and flat.land_of(numbers, 320, 12.0, TILES)
land.set(x, y, 0)                                                         // a hole; `land.number(x, y)`, `land.square(at)`, `land.middle(x, y)`
land.settle(mut space)                                                    // before `space.step`: only parts of 16 x 16 squares that changed get new bodies
screen.grid(land.numbers(), land.across, tiles)                           // number 1 is frame 0
for one in land.bodies(low, high) { screen.wall(space.outline(one)) }     // those near the picture, for light
```

`examples/underbough` stands on one. Its hills are soft because a step of moss gets the number of a slope, and a pit that somebody digs stays square.
The word `yard` in its menu opens a small land with all things in it, a full bag, and T for a fast day.

## Water

```blood
let water = flat.water(320, 112, 12.0)                                    // squares like those of the map; flat.water_of(numbers, 320, 12.0) from a saved map, 8 is full
water.pour(x, y, 1.0)                                                     // fills a square, 0.0 empties it
water.wake(x, y)                                                          // a wall came or went here
water.flow(1.0 / 30.0, { x, y => map.number(x, y) != 0 })                 // 30 times a second; the closure says where the walls are
water.carry(mut space, seconds)                                           // before `space.step`: lifts and turns all bodies in it, and takes them along
water.share(x, y); water.depth(at); water.under(at); water.current(at)    // to paint it, and to ask
water.numbers()                                                           // to save it
```

- It falls, comes to one level, and rises again in a shaft that is joined to it. None is made and none is lost, only a film thinner than a twentieth of a square lies still: do not paint that.
- `floats` of a body says how strongly it is lifted: 1.5 at first, less than 1 sinks, 0 ignores the water.
- Parts at rest cost nothing: a map of 320 x 112 takes 0.2 ms for a turn when half of it moves, and 0.002 ms when it lies still.

`examples/underbough` has all of it: break the wall of the basin in the `yard`.

## Pictures from files

```blood
let hero = pixel.file(mut app, "assets/hero.png", 4)                      // in `start`: four frames side by side; one more number for rows of them
let hills = pixel.file(mut app, "assets/hills.png").squares([0x9fd06c, 0x67708c])   // a painted map, a pixel for each square: the numbers for `flat.land_of`
let stone = pixel.ruled(12, 12, 4, { frame, x, y => .Some(0x808080) })    // a sprite from a rule; `.None` is clear
```

PNG, JPEG, WebP and SVG. A file that is missing or broken gives an empty sprite, and `tools/bit` says so. `app.pixels(path)` has the plain bytes. The hedgehog of `examples/underbough` comes from a file.

## A hero for a platform game

```blood
let hero = flat.Runner { at: feet, size: geo.vec2(9.0, 13.0) }            // gravity, fall, hurry, drift, step, steepest, late, early, jumps (2: a second one in the air)
if app.input.did("jump") { hero.jump(40.0) }                              // units high; also a little before it lands or after an edge
if !app.input.does("jump") { hero.let_go() }                              // a short press is a low jump
hero.run(space, wish, seconds)                                            // `wish` in pixels a second
hero.lean(mut space, 40.0, seconds)                                       // presses on bridges and pushes crates, before `space.step`
hero.stands(); hero.landed; hero.wall; hero.ground; hero.drop(); hero.throw(speed)
```

In each turn before `run`, when the game has them:

```blood
hero.climb(map_has_a_ladder_at(hero.middle()), app.input.way().y)         // takes hold with up or down, lets go at the end, on the ground and with a jump
hero.swim(water, if app.input.does("jump") { 1.0 } else { 0.0 })          // 1 up, -1 down; `jump` leaps out near the surface
hero.climbs; hero.swims                                                   // also Runner { stroke: 90.0, ladder: 60.0 }, how fast it does so
```

It climbs small steps, runs up slopes with an even speed, goes along with lifts and belts, and jumps through platforms with `one_way`.

## Phones

A picture of 320 x 180 is only a strip on a phone that stands. `screen.fit(app, 180, 180)` in each turn gives the picture the shape of the window: at least so many
pixels are in view, and a wide or a tall window shows more. It is 320 x 180 on a window of 1280 x 720, and about 180 x 330 on a phone that stands, with pixels twice as large as before.

- Words after `over` take their place from `screen.width` and `screen.height`.
- `follow` begins in the left upper corner when the world is smaller than the picture. Paint what is below it: the thumbs lie there.
- A room that must be whole asks for its own size, `fit(app, 320, 180)`, and has more sky and ground (`examples/toys`), or builds another room (`examples/glow`).
- Look at it with `tools/bit cave again resize 448 818 look`, and with `resize 844 330` for a phone that lies.

## A game with a renderer or a synthesizer of its own

[`retro`](retro.md) has two: a world in 256 colours, and drawn figures with a dark line. For another one `screen.take` shows a finished picture, and
`screen.resize` changes its size with the window (`app.size()`). For music and motors that are made while the
game plays: `app.sounds.live(numbers)` in each turn, with as many numbers as `app.sounds.wanted(app.seconds)` says, 44100 for each second.

## How it works

- A pixel belongs to a shape when its middle is in it. So a painted disc is as large as its body, and shapes side by side have no gap.
- Bodies are corners with a round skin. The contacts of two bodies come from the sides that press on each other, and a sweep goes to the exact place.
- Weight: four small steps in each step, with soft contacts that keep the pushes of the step before (the "soft step" way that Erin Catto wrote
  about). Bodies that rest for half a second fall asleep together and cost almost nothing.
- Bodies without weight always stop a fast body. Between two bodies with weight `fast: true` does it.
- A light first finds how far each of its rays comes, and then a pixel only looks at its own ray. So many walls cost little.
- Soft light is made of radiance cascades, in the form that Freeman, Sannikov and Margel wrote about in 2025 ([arXiv 2505.02041](https://arxiv.org/abs/2505.02041)). Long rays are
  put together from short ones, and the light comes back from far to near: far away many ways and few places, near few ways and many places. No ray looks for a wall.
- The processor paints, and the card gets one small picture for each frame. The scene of `bloodbit` stays there: models and pixels can be in one game.
- The same input gives the same state, so `tools/bit`, tapes and `bloodbit.trial` work as in other games.

## Measured

One thread, release, on an Apple M4 Pro: `blood build toys.measure.main --release -o dist/measure`.

| What | Time |
| --- | --- |
| `step` of 200 boxes and balls that fall on a heap | 0.1 ms |
| The same with 1,000 and 3,000 | 0.6 ms and 1.8 ms |
| 1,000 bodies that lie | 0.05 ms |
| `sees` and `sight` between 100 boxes | 0.0002 ms and 0.18 ms |
| 1,000 sprites of 8 x 8 pixels | 0.07 ms |
| 10 lights and the dark, in a picture of 320 x 180 | 0.26 ms |
| The same between 100 walls | 0.37 ms |

Soft light, one thread, release, on an AMD Ryzen 7 5700X: `blood build glow.measure.main --release -o dist/measure-light`. The web is the same program as WebAssembly.

| Ten lamps and 100 boxes | Linux | Web |
| --- | --- | --- |
| A picture of 320 x 180 | 4.6 ms | 9.3 ms |
| The same with `cell` 4 | 2.0 ms | 4.0 ms |
| The same with `cell` 1 | 14 ms | |
| 480 x 270 | 9.2 ms | 18.8 ms |
| 480 x 270 with `cell` 4 | 3.7 ms | 7.5 ms |

## Limits

- A `poly` is convex and has up to eight corners. Weld some for other forms.
- Only a `wall` stops light: sprites and maps do not by themselves. A light has 1024 rays, so the shadows of very far ones (more than 300 pixels) get steps.
- Soft light knows the picture and 16 cells round it (32 pixels). A lamp farther out gives no light. `screen.around = 100.0` counts so many pixels round it, for the time of a picture that is larger by that. Haze has no colour of its own. A wall gives back light in one mean colour, and all walls are dull: no mirrors.
- One thread does the steps and the light. `step` runs inside `turn`, and a `turn` cannot share its work among threads. A game with several thousand moving bodies can give its whole space to another thread with `app.beside`.
- `bump` and `flat` do not know each other: a body is in one of them.
