# Goods, stores and deliveries

The optional package `goods` gives a game places that make, keep and use goods, and says who shall carry what to where. A good or a free place that is promised to one carrier is promised to nobody else.
It knows nothing of the picture or of how a carrier moves: people on [`ways`](ways.md), cars on [`roads`](roads.md) or ships all ask in the same way. [`examples/loaf`](../examples/loaf/loaf.blood) has fields, a mill, a bakery, a market, a barn and five porters.

![Fields, a mill, a bakery and a market with a chart of the bread and a table of all places](pictures/loaf.png)

```blood
stock: goods.Goods                                                 // goods.Goods.of(goods.read(mut app, "goods.toml"))

let mill = me.stock.put("mill", at)                                // the number of the place
me.stock.step(0.1)                                                 // in each step of the world
if me.stock.take(me.number, me.at, 6) is .Some(load) { … }         // a free carrier asks: at most 6 of what is needed most and near
me.stock.pick(load.number)                                         // at `load.from_`: false when there is nothing left to fetch
me.stock.bring(load.number)                                        // at `load.to`: false when the place is gone, then `to` is another one
me.stock.why(mill)                                                 // no grain: field 0 has none
```

## The file

```toml
[item.grain]
load = 5
[item.flour]

[recipe.flour]
from = [{ item = "grain", count = 2 }]
item = "flour"
count = 1
seconds = 3

[place.mill]
makes = ["flour"]
holds = { grain = 20, flour = 12 }
[place.barn]
holds = { grain = 30, flour = 8 }
```

- `load` is how many of an item one carrier takes at once. A recipe without `from` makes something from nothing, such as a field; one without `item` only uses things, such as a market.
- A place needs what its recipes use, gives away what they make, and keeps what only stands in `holds`. `first` is higher for places that get their goods before others.
- Wrong names, and recipes for which a place has no room, are said at the start, with the name of the place.

## Carriers

- Ask `load(number)` in each step: `stage` says whether the goods are still to fetch (`Taken`) or on the way (`Carried`), and `from_` and `to` where to go. `to` changes when the place is taken away. It is `goods.NONE` while nobody has room; the carrier keeps the goods until somebody has.
- `leave(number)` gives the work back, for a carrier who dies or goes home. Goods that were already carried are lost, and `sums` counts them as lost.
- `area` keeps places apart that no way joins, such as two islands.

## Asking

- `why(site)` follows the reason to its beginning: `no bread: bakery 2 has none: no flour: nothing here makes it`.
- `fault()` is empty while all goods that were made are in a place, on their way, used or lost. Put it into `promises`: `told.holds("no good is lost", me.stock.fault() == "", [])`.
- `sums` has what was made, used and lost of each item. `limit(site, item, most)` and `close(site)` are for the player.
- With `fn tell(me: World, words: [str]) -> Option<str> { me.stock.tell(words) }` in the world, an agent asks `stands`, `place 3`, `item bread` and `loads`.
- `goods.Goods` is saved with the world and goes on in the same way.

## Limits

- 3,000 places with 2,000 carriers take 0.15 ms for each step (Ryzen 7 5700X, release build).
- `take` chooses by distance in a straight line. When a wall or a river is between, use `area`, or ask again after `leave`.
- One carrier has one load of one item. A train or a ship with many goods asks once for each.
