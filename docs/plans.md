# Build tools, and maps of values on the ground

Two optional packages. `plans` lets the player draw what to build, and shows it before the click. `spread` keeps a number for each square of the land, such as noise or dirt, and paints it on the ground.
They fit to [`orders`](orders.md), which knows the price and the reason. [`examples/knoll`](../examples/knoll/knoll.blood) has houses along a road, a wood in a free outline, and a loud sawmill.

## A plan

```blood
plan: plans.Plan = plans.Plan {}, marks: plans.Marks = plans.Marks {}                 // fields of the game; `call.part(mut me.marks, mut app)` in `parts`

me.plan.open(mut app)                                                                 // in `start`: the buttons for yes, turn and drop
me.plan.start(.Row)                                                                   // the player chose a tool
me.plan.wide = 12.0
me.plan.snaps = [.Line { line: road, beside: 12.0, near: 22.0 }]

if me.plan.turn(mut app, ground) is .Some(spots) { me.village.give_row(orders_of(spots), true) }    // in `turn`: the player builds now
me.village.ask(orders_of(me.plan.spots))                                              // what it would cost; the answer comes a frame or two later
for i in 0..me.plan.spots.len() { ... if offer.fits.get(i) ?? true { plans.FITS } else { plans.NOT } }
me.plan.mark(mut me.marks)                                                            // the outline that the player draws
me.plan.say(mut app, "9, price 900")                                                  // words at the pointer
```

| `Way` | How the player draws it |
| --- | --- |
| `One` | a click; a drag turns the thing to the pointer |
| `Row` | a drag from the first to the last. When both ends hang on the same line, the row follows it |
| `Area` | a drag over a rectangle, filled with rows |
| `Outline` | clicks from corner to corner, or a free line round the place. A click on the first or the last corner ends it |
| `Curve` | clicks that a soft line goes through. One more click on the last place ends it |
| `Line` | the same as `Curve`, but it gives the clicks themselves: for a road, a wall or a pipe ([roads](roads.md)) |
| `Copy` | a drag over things in `plan.there`, then a click for each copy, which can be turned |

- `Snap`: `Squares` pulls to a grid, `Line` to a road (`beside` it, and the thing looks at it) or an edge (`beside: 0.0`), `Neighbour` to the sides of what stands there. The first in the list that reaches the pointer counts.
- `ground` gives the height at a place: `fn ground(x: f32, z: f32) -> f32`. The pointer meets it without a body and without a mesh.
- Mouse: press, drag, let go. Gamepad: the right stick moves the pointer from the middle of the window, and the lower button is the mouse button. Fingers: a finger draws, the plan then waits (`plan.asks()`), and the button "Build" says yes.
- A test or a bot gives a `plans.Hand` to `plan.feel(hand, ground)`. `trial.drag([(480.0, 160.0), (760.0, 420.0)])` drags the mouse in a test.
- With `true` as its last value `give_row` does the orders of a row that fit and leaves the others out. `Offer.fits` says which ones, and `Offer.gone` has the numbers of the things that go away, so that the game can paint them.

## Marks on the ground

`marks.line`, `path`, `ring`, `oblong`, `area` (any outline, filled) and `arrow` count for one turn, like `scene.sketch`. They follow the hills, and a `Pen` has its `width` in points of the window, near and far.
`dashed` and `fill` do what they say. `plans.FITS` (blue) and `plans.NOT` (orange) can be told apart by all eyes. Steep sides such as walls get no mark; `marks.tall` says how far above and below its places a mark finds something.

## Maps of values

```blood
let noise = spread.Grid.new(120, 120, 4.0)                                  // squares of 4 metres round the middle of the world
noise.put(mill.number, .{ x, z, strength: 100.0, reach: 90.0 })             // the same name again moves it; only the squares that it touches are calculated
noise.take(mill.number); noise.at(x, z); noise.most(); noise.would(x, z, source)

let water = spread.Grid.new(120, 120, 4.0, .Strongest)                      // of two wells the nearer one counts
let smoke = spread.Grid.flowing(120, 120, 4.0, 0.7, 0.012)                  // spreads to the neighbours and fades, with `smoke.step()` in each step of the world
soil.fill({ x, z => ... }); smoke.add(x, z, 50.0)

let sight = spread.Sight.new(mut app, noise, .{ words: "Noise", unit: "dB", to: 100.0 }, ground)     // in `start`
sight.show(mut app, view.noise, me.plan.at)                                 // in each turn: the colours, the legend, and the value at the pointer
sight.hide(mut app)
```

- The numbers are whole thousandths. The same sources give the same map in each order, so an undo brings back the same map to the last digit. A `Grid` can stand in a world of `orders` and in a saved game.
- A map that flows works only on tiles of 16 x 16 squares in which something still changes. With the same sources it always comes to rest, and then costs nothing.
- The colours are `spread.BRIGHTER` from the start, `BLUE_TO_YELLOW`, or `TWO_WAYS` for a middle that is neither good nor bad. In the first two each colour is also lighter than the one before. Lines of equal value lie on top.
- Only the ground gets the colours: houses and trees keep theirs. The heights are read in `Sight.new`.
- For agents: `fn tell` of the world gives its words on to the map (`"noise" => me.noise.tell(rest)`), then

```sh
tools/bit knoll "orders tell noise place 52 0" "orders tell noise most" "orders tell smoke rows 20"
```

## Limits

- Free outlines must not cross themselves.
- The pointer meets the ground, not bridges or upper floors.
- When the land changes its shape, the colours keep the old heights until a new `Sight`.
- `Copy` takes places, turns and kinds. What a kind is, the game knows.
- A map knows no walls and no wind. For the reach along roads, fill a `Grid` with the metres of a flow of [`ways`](ways.md).
- Rays (`scene.ray_tracing`) show neither marks nor maps, as with decals.
