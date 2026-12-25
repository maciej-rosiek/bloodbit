# Games of pixels (packages `pixel` and `flat`)

`pixel` paints a small picture and shows it with large pixels that stay sharp. `flat` is the physics of two dimensions: weight, joints, casts and a
character that runs and jumps. Each works without the other. They are optional, and no other package names them.

Four examples: `examples/toys` (a box of toys, all joints), `examples/cave` (a platform game with light), `examples/pinball` (a fast ball, flippers),
`examples/sneak` (seen from above: guards that see, hunt and go back).
Start one with `sh tools/run.sh cave`.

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
let screen = pixel.screen(mut app, 320, 180)                              // in `start`; `resize` for a game that fills the window
screen.clear(pixel.INK[0])                                                // begins a picture; colours are 0xRRGGBB, INK has 16 that fit together
screen.rect(at, size, colour, 0.5); screen.disc(at, 5.0, colour)          // also ring, line, dot; the last number is how much covers
screen.shape(corners, colour); screen.rim(corners, colour)                // any shape, for example `space.outline(body)`
screen.fade(top, bottom)                                                  // a sky, mixed as a pattern

let hero = pixel.art(text)                                                // lines of letters: 0-9 and a-f are INK, others are clear, `|` parts frames
screen.art(hero, at, frame: 1, flip: true)                                // the middle is at `at`; also turn, size, alpha, paint (all in one colour)
screen.tiles(map, tiles, "#=")                                            // `#` in the map is frame 0, `=` is frame 1
for at in pixel.places(map, "o", 16.0) { ... }                            // where a letter stands
screen.say("score 20", at, size: 2, middle: true, shade: .Some(0))        // `pixel.wide(words)` is the width

screen.follow(hero_at, app.seconds, low, high)                            // moves `screen.look` softly, inside of the world
screen.shake(3.0)                                                         // ends by itself
screen.light(at, 60.0); screen.dark(0x303050)                             // lights first, then the dark takes all else
for one in walls { screen.wall(space.outline(one)) }                       // before the lights: any shape that stops them; `screen.soak` is how deep its skin is lit
screen.over()                                                             // from here places count from the corner of the picture: points, words
screen.whole = false                                                      // fills the window; else each pixel is the same whole number of pixels of the window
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

## A hero for a platform game

```blood
let hero = flat.Runner { at: feet, size: geo.vec2(9.0, 13.0) }            // gravity, fall, hurry, drift, step, steepest, late, early
if app.input.did("jump") { hero.jump(40.0) }                              // units high; also a little before it lands or after an edge
if !app.input.does("jump") { hero.let_go() }                              // a short press is a low jump
hero.run(space, wish, seconds)                                            // `wish` in pixels a second
hero.lean(mut space, 40.0, seconds)                                       // presses on bridges and pushes crates, before `space.step`
hero.stands(); hero.landed; hero.wall; hero.ground; hero.drop(); hero.throw(speed)
```

It climbs small steps, runs up slopes with an even speed, goes along with lifts and belts, and jumps through platforms with `one_way`.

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
- The processor paints, and the card gets one small picture for each frame. The scene of `bloodbit` stays there: models and pixels can be in one game.
- The same input gives the same state, so `tools/bit`, tapes and `bloodbit.trial` work as in other games.

## Measured

One thread, release, on an Apple M4 Pro: `blood build toys.measure.main --release -o dist/measure`.

| What | Time |
| --- | --- |
| `step` of 200 boxes and balls that fall on a heap | 0.2 ms |
| The same with 1,000 and 3,000 | 0.8 ms and 2.6 ms |
| 1,000 bodies that lie | 0.05 ms |
| `sees` and `sight` between 100 boxes | 0.0002 ms and 0.18 ms |
| 1,000 sprites of 8 x 8 pixels | 0.07 ms |
| 10 lights and the dark, in a picture of 320 x 180 | 0.26 ms |
| The same between 100 walls | 0.37 ms |

## Limits

- A `poly` is convex and has up to eight corners. Weld some for other forms.
- Only a `wall` stops light: sprites and maps do not by themselves. A light has 1024 rays, so the shadows of very far ones (more than 300 pixels) get steps.
- One thread does the steps.
- `bump` and `flat` do not know each other: a body is in one of them.
