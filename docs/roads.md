# Roads, rails and pipes

The optional package `roads` gives a game a net of ways as free curves: roads with lanes, rails, pipes and cables. It says what a new way costs or why it cannot be, leads thousands of cars, and keeps trains apart.
It knows nothing of the picture, so it can stand in a world of [`orders`](orders.md). [`examples/flyover`](../examples/flyover/flyover.blood) has 200 cars, two trains and tools to build.

![A bridge over a crossing with lights, in a valley with woods and houses](pictures/flyover.png)

```blood
net: roads.Net                                                       // roads.Net.of(app.content("ways")) reads the kinds of ways
traffic: roads.Traffic = roads.Traffic {}
trains: roads.Trains = roads.Trains {}

let laid = me.net.lay(kind, points, { x, z => hills(x, z) })         // `y` of a point is its height over the ground
if laid.why != "" { return laid.why }                                // too steep: 13 percent, at most 10
me.traffic.step(me.net, 0.1)                                         // in each step of the world
me.trains.step(me.net, 0.1)

me.sight.show(mut app.scene, me.net, { x, z => hills(x, z) })        // the picture: `sight: roads.Sight` in the game; only what changed is made again
me.sight.lamps(mut app.scene, mut sheet, me.net, time)               // the traffic lights, in each turn
```

## The kinds

```toml
[kind.avenue]
lanes = 4                # of both directions; with one_way = true all go along the way
lane = 3.2               # metres
speed = 20.0             # metres in a second
bend = 30.0              # the radius of the smallest bend
climb = 0.1              # 10 metres on 100
price = 18.0             # for each metre; `bridge` and `tunnel` too

[kind.rails]
net = "rail"             # only ways of the same net join: road, rail, or a name of your own
lanes = 1

[kind.pipe]
net = "water"
under = true             # lies in the ground, below all others, and has no picture
holds = 10.0             # what flows through at most
```

## New ways

- `lay` draws a smooth line through the points. It cuts hills and fills valleys as far as the climb asks for it. Its ends join what is near, and go on without a bend from the end of another way.
- At the same height a way of the same net gets a junction. `roads.CLEAR` (4.6 m) higher or deeper, the new one goes over or under it. Between them it says which height it needs. Road and rail never cross at one height.
- `Laid` has the price, the length, the metres on bridges and in tunnels, the new ways, and `back`. `net.put(laid.back)` takes the way back and gives what does it again: this is the undo of an order.
- `try_lay` asks without a change. For a picture of what would come, do `lay` on a `clone` and show `way_mesh` of the new ways, as the example does.
- `remove`, `shut` and `set_lights` give a `Change` too. `near(place)` finds a way, `goal(place)` a place on one.
- `net.ground(x, z, hills(x, z))` is the height of the land beside the ways, for `land.form`. Below bridges and over tunnels the land stays as it is.
- `plans` has the clicks for it: `plan.start(.Line)` ([build tools](plans.md)).

When somebody is on the ways, ask before the change and tell after it. So who is on a way that is split drives on:

```blood
let (cars, trains) = (me.traffic.places(me.net), me.trains.places(me.net))
let back = me.net.put(change)
me.traffic.move_on(me.net, cars)
me.trains.move_on(me.net, trains)
```

## Cars

`traffic.send(net, from, to)` puts a car on the road, if there is room, and gives its number. `take_arrived()` has those that came to their goal. `place(net, car)` says where one is and where it looks.

- They take the fastest way, with the time that each road takes now. A closed road or a new one changes the way of all.
- They keep their distance, change to a free lane, take the lane for their turn, and enter a junction only when they can leave it. The way with the higher speed goes first. `set_lights` gives a junction lights, and `net.green(edge, time)` says which.
- Full roads that wait for each other in a ring go on together, so no jam lasts for ever. `send` refuses more cars than a road can take.

## Trains

`trains.add(net, at, [north, south], 60.0)` puts a train on the rails with its stops. Each piece of rail and each switch has one train at most.
A train leaves only when the line is free as far as a place where others can pass it, so two never meet on a single line. When its way is blocked for long, it looks for another one, or goes back. `take_stopped()` says who came to which stop.

## Pipes and cables

`net.flow([(well, 30.0)], [(house, 4.0), (mill, 9.0)])` says how much comes to each place when all pipes help, how much flows through each way, and which ones are full. `net.node_at(place, "water")` finds the ends.

## For agents

With `fn tell(me: Valley, words: [str]) -> Option<str> { roads.tell(me.net, me.traffic, me.trains, words) }` in the world:

```sh
tools/bit flyover "orders tell jams"             # car 17 on way 4 at -53 12 waits 61 s at node 3 (10 0) for way 12: it is full
tools/bit flyover "orders tell near 0 0"         # way 5, avenue, 40 m from node 6 (-40 5) to node 7 (0 0), 12 cars, 3 of them wait
tools/bit flyover "orders tell route -200 30 137 90" "orders tell train 1"
tools/bit flyover "orders run 6000 every 2000"   # cars, trips and the longest wait, without a picture
```

## Limits

- No roundabouts, slip roads, bus lanes or crossings of road and rail at one height. Two roads that meet at less than about 30 degrees are refused.
- Cars drive on the right.
- A net lies in the x-z plane with heights. A way cannot stand upright or cross itself.
- With 1,664 ways, one step of 5,000 cars takes about 10 ms on one thread of a Ryzen 7 5700X, and one of 2,000 cars about 5 ms. A game with 10 steps in a second needs a tenth of a thread for 5,000 cars at normal speed.
- The land beside a road is as fine as its cells. At the mouth of a tunnel, cells of 2 metres look rough.
- Numbers of ways are never used again. A net with very many changes grows slowly.
