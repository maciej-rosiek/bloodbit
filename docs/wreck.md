# Things that fall down and burn

The optional package `wreck` lets houses, towers, trees and other things break and burn. It works with models that know nothing of it: their own shader ends at a plane that sinks, and rubble, dust and smoke hide the rest.
The rules stay in the game: what a blow costs, who puts a fire out, what a house is worth. [`examples/ember`](../examples/ember/ember.blood) is an old quarter that burns, [`examples/mayor`](../examples/mayor/mayor.blood) a whole city with meteors and earthquakes.

![Houses of an old quarter burn round a chimney of bricks](pictures/ember.png)

```blood
struct Town { wreck: wreck.Wreck, .. }

let ruin = wreck.Wreck.of(1.0)                                     // in `start`: houses as large as in life
ruin.reach = 4.0                                                   // fire goes over gaps of 4 metres
ruin.prepare(mut app.scene, house)                                 // each kind of thing that can break, once
ruin.fuel(app.scene, house)                                        // fire can go to this one

fn parts(mut me: Town, mut app: bloodbit.App, mut call: bloodbit.Call) { call.part(mut me.wreck, mut app) }

me.wreck.burn(mut app.scene, house)                                // flames, soot, smoke and light, then it falls
me.wreck.fall(mut app.scene, tower, .Thrown(geo.vec2(1.0, 0.0)))   // its upper part goes over to the right
me.wreck.quench(house)                                             // the water came in time
```

## How a thing falls

| `Fall` | What the player sees |
| --- | --- |
| `.Sinks` | the walls go down into their own dust, floor by floor |
| `.Thrown(way)` | a thing that is higher than wide breaks, and its upper part falls over; a low one sinks |
| `.Burns` | as `.Sinks`, with black walls and embers. A fire ends so after `lasts` seconds |
| `.Swallowed` | the earth takes it with all that is left. It also takes a ruin away |

After a fall the node stays: it is the ruin now, with heaps of rubble round it. `scene.remove(node)` takes both away, for a new house in the same place. `fell` and `lit` name what came to the ground and what caught fire in this turn, for sounds and points.
`burns`, `falls` and `ruined` ask about one node. `mend` takes the soot from a house that still stands.

## What to set

- **`Wreck.of(size)`** first: the size of a large piece in metres. 1 is a house as large as in life, 10 a town that is seen from the sky. Clouds, pieces, lamps and the time of a fall go with it.
- **`reach`**, `chance` and `lasts`: how far fire goes, how probable it is in a second, and how long a thing burns. `reach: 0` keeps a fire where it is and `lasts: 0` lets it burn on, for a game with rules of its own.
- **`flame`, `smoke`, `dust` and `bits`** are `Particles`. They are round and soft at first. Free pictures of real flames and smoke change the look most: give them before the end of `start`, as `ember` does. A picture of a flame stands upright, with `upright: true`.
- **`rubble`** takes models of your own for the heaps, and `light` makes the fires less bright by day.
- `cloud(.Dust)` gives the node of a cloud for one more puff somewhere, and `smoulder(at, 4.0, seconds: 20.0)` leaves smoke over a place.

## What it needs

- `prepare` in `start`: it makes the broken look of each material, and a page has only [the shaders of `start`](api.md#appscene).
- A shader of your own works too when it has the function `fragment`. `wreck.breakable(text)` is the same shader with the cut, for a material that the game makes itself.
- Things with bones do not break. `scene.fall` lets a figure drop.
- Shapes for the physics are those of the game: change or remove the body of a house in the turn when `fell` names it.
- `tools/bit GAME "wreck fires"` and `"wreck ruins"` count them.
