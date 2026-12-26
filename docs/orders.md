# Orders, and a simulation beside the picture

The optional package `orders` gives a game one way in: orders as plain data. The player, a bot, a test and `tools/bit` all give the same ones. A game can ask first what an order costs, what goes away with it
and why it is not possible. Orders can be undone. The world goes on in even steps on another thread, up to 64 times as fast, while the picture is drawn.
[`examples/hamlet`](../examples/hamlet/hamlet.blood) has houses for money and 50,000 people.

```blood
impl orders.World<Order, View> for Land {
    fn step(mut me: Land, number: u64) { ... }                  // one even step; it sees nothing but the world
    fn ask(me: Land, order: Order) -> orders.Offer { ... }      // the price, what goes away, or why not: Offer.no("a house stands here")
    fn obey(mut me: Land, order: Order) -> Order { ... }        // does it, and gives the order that takes it back
    fn show(me: Land) -> View { ... }                           // what the picture needs of this step
    fn values(me: Land) -> Vec<(str, f64)> { ... }              // numbers for a table
    fn order(words: [str]) -> Option<Order> { ... }             // `build 3 4`, for tools/bit
}

land: orders.Simulation.new<Land, Order, View>(Land.new(50000), 0.1)     // 0.1 seconds for a step
fn job(box: u64) { let _ = orders.job<Land, Order, View>(box) }           // in the game: what the other thread does
fn parts(...) { call.part(mut me.land, mut app) }
```

## Orders

Tools to draw what the player wants to build, and marks and maps on the ground: [plans.md](plans.md).

- `me.land.ask([build(3, 4)])` in each turn while the mouse is there, and `me.land.offer()` has the answer a frame or two later. A question changes nothing.
- `give(order)` does one, `give_row([...])` does all of a row or none. `give_row([...], true)` does those that fit; `Offer.fits` says which. `undo()` and `redo()` go through the last 200. `news()` says what came of each one, with its number.
- An undo is an order too, so it is asked first. When it is not possible, `news()` says why, and it can be tried again. `Offer.never` says that it will not come back; then the next undo goes to the order before it.
- `obey` must give an order that takes back everything, because a row that stops in the middle is taken back with it.
- An order counts from the step that the clock had when it was given. So it does not matter how far the other thread is.

## Speed

- `speed` is 0 to 64. In a pause (0) orders still work.
- `see { old, new, part => ... }` gives two whole steps and how far the picture is between them. The picture is a few steps behind the world.
- When the computer is too slow, the world goes slower than `speed`, `slow` is true, and the frame does not wait.
- The same orders at the same steps give the same world, at each speed. Use whole numbers or the same order of sums, and no clock and no chance from outside in `step`.
- Work on a long list can be spread: `let (from, to) = orders.part_of(number, 20, count)`.
- A browser has no second thread here. The steps happen between two pictures, for at most 5 ms.
- A saved game keeps the world, the orders that wait and what can be undone. The world and the orders need `@derive(papers.Kept)`.

## For agents

```sh
tools/bit hamlet "orders ask build 3 4"          # can be done, price 100, removes a tree
tools/bit hamlet "orders give build 3 4" "orders undo" "orders redo" "orders numbers"
tools/bit knoll "orders tell noise most"          # what `World.tell` answers
tools/bit hamlet "orders run 6000 every 1000"    # no picture, as fast as it can, a line of numbers every 1000 steps
```

## Other work beside the picture

`app.beside(move value)` gives any value with `impl bloodbit.Job` to the other thread, and `app.back(away)` gives it back with the milliseconds. In a test, for `tools/bit` and in a browser the work happens after the turn.

## Limits

- One thread does all jobs of a game, one after the other.
- A computer that is too slow leaves steps out of the clock. A tape of such a game does not give the same steps again.
- `ask` for a row does the row and takes it back, so it costs as much as the row.
- `show` copies what the picture needs after each group of steps.
