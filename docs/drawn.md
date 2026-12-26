# Sharp pictures in two dimensions

The package `drawn` is for games with detailed drawings: platform games, cards, puzzles. The card draws thousands of pictures in the resolution of the window.
For large pixels take [`pixel`](pixel.md) instead. The physics of `flat` works with both, in the same measures: x is right, y is down.
The example is [`stroll`](../examples/stroll/stroll.blood).

```blood
struct Walk { board: drawn.Board, hero: drawn.Puppet, arts: drawn.Arts }

fn start(mut app: bloodbit.App) -> Walk {
    let board = drawn.board(mut app, 1080.0, 0x8a86b8)          // 1080 from top to bottom on each window, and the colour behind all
    let arts = board.arts(mut app, "forest")                     // assets/forest.toml and forest.png
    Walk { hero: drawn.puppet(mut app, "hero", arts), board, arts }
}

fn turn(mut me: Walk, mut app: bloodbit.App) {
    me.board.follow(place, app.seconds)
    me.board.on(1, 0.4)                                          // layer 1 goes by at 0.4 of the speed
    me.board.row(me.arts.get(mut app, "hills"), geo.vec2(0.0, 790.0))
    me.board.on(2)
    me.board.art(me.arts.get(mut app, "oak"), geo.vec2(300.0, 700.0), size: 1.2, turn: 0.1)
    me.board.show(mut app)                                       // the last call
}
```

A game puts everything again in each turn, as with `pixel`. What is not on the window costs almost nothing. 10,200 pictures on the window at once took 0.09 ms of the card (RTX 3070) and
1.1 ms of the processor, in one draw.

## Pictures

- `tools/bit add drawings --atlas forest` packs all pictures of the folder `drawings` into `assets/forest.png` and writes `assets/forest.toml`. The names are those of the files.
- `middle` in that file is the point that comes to the place where the game puts the picture. Set it by hand, for a joint or for feet: it stays when you pack again.
- `x.normal.png` beside `x.png` are the directions of its surface. `--bumps` makes them for all others, as if each drawing swells from its edge to its middle.
- A drawing that goes to the left and right end of its file can be laid beside itself without a seam: `board.row(art, at)` fills the width of the window with it.
- `arts.reel(mut app, "run", 12.0)` takes `run-1`, `run-2` and so on; `board.art(reel.at(app.time), at)` shows the one of this moment.
- Labels of `Lay`: `size`, `stretch`, `turn`, `flip`, `colour` (is multiplied), `alpha`, `over` (what has more lies over what has less in one layer; for a game seen from above give the y of the feet).

## Layers and the window

- `board.on(layer, pace, lit)` says where the next pictures go. `pace` 1 is the world, 0.3 are far hills, 0 stands still on the window, whose middle is then `board.home`.
- `board.home` is the place of the board where layers of all paces fit together. Set it once.
- `board.follow(place, seconds, low, end)`, `board.zoom`, `board.shake(12.0)`, `board.mouse(app)`, `board.size()`.

## Shapes

`board.disc`, `box`, `line` and `shape` (any corners) with the labels of `Form`: `colour`, `alpha`, `round`, `line` (only a border), `turn`, `over`. Their edges are smooth at each size.

## Light

`board.dark = .Some(0x8f8aa8)` is the light where no lamp shines. Then `board.lamp(mut app, at, reach: 600.0, colour: 0xffe2b0)` in each turn. A layer with `lit` false shines by itself. Lamps have no shadows here.

## Figures made of limbs

```toml
[limbs.hips]
joint = { at = [0, -222] }

[limbs.arm]
on = "hips"
art = "arm"
joint = { at = [-26, -146], turn = 5, over = 3 }

[clips.walk]
seconds = 1.0

[clips.walk.limbs]
arm = { turn = [[0, 26], [0.5, -24], [1, 26]] }
```

- A limb hangs on one that stands before it in the file. `turn` is in degrees, and `over` says what lies over what.
- A clip has rows of a second and a value: `turn`, `shift` (second, x, y) and `size` (second, width, height). Between two rows it moves softly. `once = true` stays at the end.
- `hero.play("walk", speed: 1.2)`, `hero.turn(app.seconds)`, `board.puppet(hero, at, flip: true)`. A new clip begins softly (`fade`).
- `hero.aim("head", 0.3)` turns a limb more than the clip does, `hero.wear("hat", art)` gives it another picture, `hero.limb("hand", point)` is where it is, from the place of the figure.

This is a form of our own. Files of Spine need a licence of their makers for each developer, and files of DragonBones are not read. Limbs do not bend: each one is a flat picture.
