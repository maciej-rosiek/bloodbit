# A world that remembers

The optional package `records` holds a world as plain data: people, chests, doors and swords with lasting names. Text files say what each thing is at first. The package keeps only what became different, and
draws nothing. A place that nobody sees leaves the memory and comes back as it was. [`examples/homes`](../examples/homes/homes.blood) has two houses that do this.

```toml
[kind.bread]                     # a kind, for many things
state = "fresh"
later = [{ field = "state", after = 24, to = "stale" }]     # by itself, also while nobody looks

[kind.old_chest]
like = "chest"                   # all that it does not say, it has from the other kind

[place.house]
file = "assets/house.toml"       # is only read when the place wakes up

[thing.well]                     # a thing that is always in the memory
kind = "chest"
in = "yard"
at = [1, 0, 3]
```

A value is a number, a text, `true`, `false` or a list of numbers. In the file of a place the things are in this place by themselves.

```blood
let world = records.World { hour: 8.0, pace: 0.2 }           // 0.2 hours in a second
world.layer(mut app, "assets/world.toml")                    // in `start`; then each pack, in their order
fn parts(...) { call.part(mut me.world, mut app) }           // the hours go on, and tools/bit can ask

let woken = me.world.wake(mut app, "house") ?? return        // nothing until the file is here, so ask again
for name in woken.names { ... me.world.at(name) ... }        // the names of the things; woken.hours is how long it slept
me.world.truth("house_chest", "open")                        // number, word, get
me.world.put("house_chest", "open", .Truth(true), "the player opened it")
me.world.move_to("sword", "player", "the player took it")    // a place is any word: a bag, a hand, a grave
let name = me.world.make("bread", "house", "baked")          // bread#1, a name for ever
me.world.sleep("house")
```

- **Saves of differences**: `me.world.save(mut app, "slot")` and `me.world.load(mut app, "slot")`. A value that goes back to what the files say is not kept, so a save grows with what the player did, and not
  with the size of the world. After a load all places sleep: remove their nodes and wake them again. `app.save_game` also works, and keeps the whole scene beside the changes.
- **Events**: `me.world.listen("smith_quest", "died")` once, `me.world.say("died", "smith", "in the rain")` where it happens, `for event in me.world.hear("smith_quest")` where somebody wants to know. An event waits until
  all who listen heard it, also in a save. For a story: `for event in me.world.hear("story") { me.talk.story.put("smith_dead", .Truth(true)) }`.
- **Layers**: a later file changes single fields of kinds and things of earlier ones, also of things in places that sleep. When a pack is gone, an old save still loads, and `faults` names the pack and the
  things that need it.
- **For an agent**: `tools/bit GAME "records thing house_chest"` tells each value, which file said it, or who changed it and when. `records place house`, `records changes`, `records events`, `records layers`,
  and `check parts` for what does not belong together.
