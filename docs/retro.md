# Pictures and sounds of old computers (package `retro`)

Three things for small games without files. `Screen` is a world in 256 colours, as in a racing game of 1990. `Canvas` draws figures from ovals and
sticks, with a dark line round each. `Band` and its friends make tunes and motors, one number at a time. Each works without the others. The package is
optional, and no other package names it.

Two examples: `examples/drive` (a road, `Screen`) and `examples/chick` (a chick that eats seeds, `Canvas`). Three finished games are made with it:
[Mini Games](https://github.com/gothammm/mini-games).

Both paint into a [`pixel.Screen`](pixel.md), which shows them. Make that one in `start`: `picture: pixel.screen(mut app, 320, 240)`.

## A world in 256 colours

```blood
let screen = retro.Screen {}
screen.fit(size.x, size.y, 2)                                             // the shape of the window, `app.size()`, with 2 pixels to a unit (1 to 3)

screen.band(0, 96, retro.shade(SKY, 3))                                   // flat things count in units: 240 from top to bottom, 0 to 319 is the middle
screen.rect(8, 8, 60, 20, colour)                                         // also frame, line, disc, ring, put, veil (half see-through)
screen.label(8 - screen.side, 8, "COINS 3", light, dark, 2)               // also text, title (in the middle), engrave (tiny)

let eye = retro.Camera { at, heading, focal, horizon, right: screen.width, bottom: screen.height }   // counts in pixels
screen.forget_depth(eye)                                                  // then the world
screen.face(eye, corners, colour, false)                                  // paint on the ground, from far to near; `true` is a solid face
let car = retro.Mesh {}; car.box(at, size, RED); car.beam(back, front, RED)
screen.model(eye, car, at, heading)                                       // light picks the shade
screen.sprite(eye, PALM, at, 6.5, ink)                                    // letters that stand on the ground, 6.5 metres high; `ink` gives 255 for a gap
screen.speck(eye, at, 0.2, colour)                                        // sparks, rain

screen.show(mut picture, palette)                                         // `palette` has red, green and blue for each of the 256 numbers
screen.under(across, down)                                                // the unit below a place of the picture, from 0 to 1
```

Colours come in ramps of four shades: `retro.shade(ramp, 0)` is the dark one and `retro.shade(ramp, 3)` the light one. Another palette is another time of day.
In a model `x` is forward, `y` is up and `z` is right.

## Drawn figures

```blood
let canvas = retro.Canvas {}
if canvas.fill(app) { paint_meadow(mut canvas) }                          // true when the window has another size: paint the scenery and keep it in `canvas.scenery`
canvas.begin()                                                            // each picture begins with the scenery

canvas.shadow(x, y, 26.0, 7.0)
let body = retro.spot(x, y, size)                                         // moved and sized; also `turn`, and `wide: -1.0` looks the other way
canvas.oval(body, 0.0, -22.0, 25.0, 21.0, 0xffd84c)                       // light comes from the left and above; a last `true` leaves it out
canvas.stick(body, x0, y0, x1, y1, thick, thin, colour)                   // also curve, box, hexagon and prism (a thick hexagon, for boards)
let head = body.inner(8.0, -48.0, 0.3)                                    // a place on the body that turns by itself
canvas.stamp(INK)                                                         // all since the last stamp becomes one figure with a line round it
canvas.stamp_plain()                                                      // the same without a line

canvas.write(x, y, 0.4, "THROW A SEED", 10.0, 0xffffff)                   // letters are shapes too; `retro.written_width` is their width
canvas.show(mut picture)
canvas.under(across, down)                                                // the unit below a place of the picture, from 0 to 1
```

A square of 300 by 300 units is always in view. A wide or a tall window shows more round it: from `canvas.left` to `canvas.right()`, from `canvas.top` to `canvas.bottom()`.

## Notes and motors

```blood
band.play(retro.PLUCK, retro.pitch(72), retro.pitch(72), 0.5, 0.3, 0.1)   // from, to, seconds, loud, wait; also ROUND, BUZZ and HISS (noise)
let sound = Vec.filled(app.sounds.wanted(app.seconds), 0.0f32)
for i in 0..sound.len() { sound[i] = retro.soften(band.next(1.0 / 44100.0)) }
app.sounds.live(sound)                                                    // in each turn
```

Below it: `retro.Wave` (`step`, then `saw`, `square` or `sine`) for a motor, `retro.Noise`, `retro.Beeper` for one beep at a time, `retro.Follower` for a number that
follows another, `retro.Metronome` (`tick`) and `retro.Voice` (`strike`, `next`) for a tune, `retro.fade`.

## Small helpers

`retro.dice(seed)` rolls the same numbers for the same seed, `retro.scatter(number)` is always the same for a number, `retro.ease(now, goal, speed, seconds)` goes softly
to a goal, and `retro.Finger` knows when the mouse or a finger came down or went up.

## Limits

- The camera of `Screen` turns only left and right. Faces have four corners and no picture.
- The processor paints it all: `Screen` has up to 1680 x 720 pixels, `Canvas` up to 320,000.
