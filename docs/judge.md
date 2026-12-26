# Is it good? Judgement in numbers

Code that compiles can still feel bad. These steps of `tools/bit` measure what a player feels. A game contains nothing of them.
**The engine measures, and the game judges**: "the jump takes 0.9 s" is a fact. "Too slow" is only said when a test of the game has a limit.

## Feel: controls, jumps, camera

`tools/bit GAME feel` presses each way of `input.way` and each `app.action` from the present moment, plays the turns after it, and goes back.

```
$ tools/bit court feel
way: Right, Up, Left, Down move walker.at; the window answers after 1 turn; 4.01 m in a second, reached after 0.02 s; stands at once without the key
jump: 1.15 m high in 0.72 s; 2.87 m long at full speed; a press before the ground is lost; no edge within 4 s to try a late press; the window answers after 1 turn; no sound
run: with a way 7.01 m in a second in place of 4.01 m; no sound
camera: loses walker.at for 1.05 s, out of the picture or behind something; 100 points of the mouse with its button down turn it by 104.3 degrees
```

- Begin where the player plays: close a start menu first (`press Enter feel`), and stand on flat ground with room on all sides.
- It finds the player by itself: the place in the fields of the game that goes on as long as a way is down. In 2D the numbers have the unit of the game.
- "A press before the ground" is a jump that the player asks for a little too early. "After an edge" is one that comes a little too late.
- In a game without actions and ways it says only that nothing answers to the hands.
- The camera loses the player when the place is outside of the picture, or when something is between. A land (`land.Land`) and figures with bones do not count as something between.

Limits go into a file of steps, as in [the test of court](../examples/court/test.txt):

```
feel
expect feel.jump.time < 0.8
expect feel.way.first < 3
```

| Value | What it is |
| --- | --- |
| `feel.way.first`, `feel.ACTION.first` | turns until the window answers; 13 when it does not in 12 turns |
| `feel.way.speed`, `rise`, `stop`, `slide` | full speed in a second, seconds until it is reached, seconds and way until it stands |
| `feel.ACTION.speed` | the speed with the action, when it changes it |
| `feel.ACTION.sound` | the turn in which its sound began; 0 when there is none |
| `feel.ACTION.height`, `time`, `length`, `short` | of a jump; `short` is its height when the key is down for one turn |
| `feel.ACTION.early`, `late` | seconds before the ground and after an edge in which the key still counts |
| `feel.camera.lost`, `turn`, `mouse` | the longest time without the player, degrees in a second while the player walks, degrees for 100 points of the mouse |

Advice for games of skill, no rule: an answer in 1 to 3 turns, a jump of 0.5 to 0.8 s, `early` and `late` of 0.05 to 0.15 s. `flat.Runner` has the last two ready
(its fields `early` and `late`). A heavy ship or a game in turns is right with quite other numbers.

## Feel: hits

`feel hit PATH` plays from the start to the present moment again, and tells for each change of a value what the player hears and sees of it:

```
$ tools/bit coins hold Right 1.2 wait 1 feel hit found
0.85 s, turn 51: found 0 -> 1: sound 0, no jolt, a flash
```

A jolt is a sudden movement of the camera or of a thing. A flash is a change of the window that is much larger than in the turns before. `feel.hits` counts the changes;
`feel.hits.silent`, `still` and `plain` count those without a sound, a jolt and a flash: `expect feel.hits.silent = 0`.

## Ears: what a player heard

`tools/bit GAME hear` lists what sounds now. `tools/bit GAME hear all` listens to all from the start to the present moment, mixes it again for each sound alone, and compares:

```
$ tools/bit platformer hold Right 2 do jump wait 1 hear all
all: the peak is 0.49 (more than 1 clips), -17 dB in the mean while something sounds
sounds.coin (sound 1): 1 times, up to -6 dB
sounds.hurt (sound 2): 1 times, up to -12 dB
sounds.jump (sound 0): 1 times, up to -12 dB
changed without a sound: round.hero.landed at 2.33 s
picture dist/live/platformer/1.png 732x130, loudness from 0 to 3.05 s, red where it clips, a white line where a sound begins. From the top: all, sounds.coin (sound 1), ...
actions without a sound, pressed now for 0.5 s: again
```

- **It clips**: the sum of all sounds is more than a loudspeaker can play, and it crackles. The line names the sounds of that moment.
- **Covered by**: in most of its loud moments a sound is more than 10 dB below another one of the same height, so nobody hears it.
- **Loud only 0.12 s after it was asked for**: the file begins with silence. Cut it. When the game itself asks too late, `feel hit PATH` tells the turns between the change and its sound.
- **Never heard**: too far from the ears, volume 0, or an empty file.
- **Changed without a sound**: values that change less than once in a second, such as a score or a life, with nothing that began within 0.2 s. Not each of them needs a sound.
- **Actions without a sound** are pressed at the present moment. A jump in the air makes none, so stand where it counts.

| Value | What it is |
| --- | --- |
| `hear.peak`, `hear.clipped` | the highest number (1 is full), and the turns above it |
| `hear.loudness` | decibels in the mean while something sounds |
| `hear.sounds`, `hear.covered`, `hear.late` | different sounds, times that one was covered, sounds that begin late |
| `hear.unsaid`, `hear.quiet` | changes without a sound, actions without a sound |

[The test of coins](../examples/coins/test.txt) has `expect hear.peak < 1` and `expect hear.unsaid = 0`.

## Places: what floats, sticks or cannot be reached

`tools/bit GAME places` looks at all shapes that stand still, with their true triangles:

```
$ tools/bit adventure places
floats: 2 embers[].node floats 0.7 m above mesh5, such as at -15 3 -13.6
overlaps: mesh85 is wholly inside mesh114, so nobody sees it, at -1.7 4 23.9
overlaps: 2 trunk[] sticks in mesh102 with 40 % of it, such as at -11.6 1 3.4
looked at 134 shapes that stand still
```

- **Floats**: it touches nothing (nearer than 3 cm) that stands on the ground, also not over other things. The ground is what is as wide as half of the scene, or a land.
- **Overlaps**: two equal shapes in one place, a thing wholly inside another one, or a thing with a name of which more than a third is in another one. The parts of one group do not count, nor does
  a pair that comes again and again in the same way.
- **Sizes**: a thing with a name such as `door`, `chair` or `tree` that is less than half or more than twice as large as such things are. A game in which all of them are small has another measure, and nothing is said.
- What moves, hangs on a camera, or gets its form from a shader is left out, and so are figures with bones.
- A thing that shall float gets a line in `check.txt` beside the game: `floats embers`. The other parts are `overlaps`, `sizes` and `unreached`.

`tools/bit GAME places plan` is the level as letters, seen from above, with a list of what each letter is and how high. `places plan 2` cuts the level at a height of 2 m, to look under a roof.

`tools/bit GAME places reach walker coins door` finds the ways on foot from the place `walker.at` to each `coins[...]` and to `door`, and names those that nobody can reach. Steps go up to 0.5 m; jumps, doors that open
and things that move do not count.

In a test: `expect places.floats = 0`, `places.overlaps`, `places.sizes`, and `places.unreached` after `places reach`. [The test of lane](../examples/lane/test.txt) has the first two.

**Say it in words, and nothing floats.** These calls count the numbers from the true shapes, once in `start`:

```blood
app.scene.put_on(lamp, table)                                               // its lowest point on the top of the table; `x: 0.4, z: 0.1` are metres from the middle
app.scene.put_beside(chair, table, at(1.0, 0.0, 0.0), gap: 0.1, faces: true) // on the right side, 10 cm away, on the same height; its front (-z) looks at the table
app.scene.put_down(crate)                                                   // down, or up to a metre up, onto whatever is there
for place in bloodbit.spots(mut app.chance, middle, 20.0, 12.0, 5, 2.0) {   // five places in 20 x 12 m, at least 2 m apart
    app.scene.put_down(app.scene.another(tree, at: place))
}
```

The scene does not know the heights of a `land.Land`: there take `hills.field.on(place)`.
