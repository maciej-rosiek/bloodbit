# Rules as data

The optional package `rules`: numbers of figures, abilities, effects that last, bags, loot and recipes, all in one text file. It is plain data without a window, so tests and bots play it fast.
The example is [`duel`](../examples/duel/duel.blood) with its [`laws.toml`](../examples/duel/laws.toml).

```toml
[stats]
health = { first = 30, high = 30 }
speed = { first = 5, high = 11 }

[abilities.strike]
reach = 2.6
cooldown = 0.45
does = [{ stat = "health", add = -5, by = "strength", against = "armour" }]
gives = ["poison"]

[effects.poison]
seconds = 6
each = [{ stat = "health", add = -1 }]

[items.boots]
slot = "feet"
changes = [{ stat = "speed", percent = 20 }]

[figures.hero]
abilities = ["strike"]
bag = [{ item = "boots" }]
```

```blood
let laws = rules.read(mut app, "laws")                              // assets/laws.toml; tells names that nothing has
let hero = laws.figure("hero", 1)                                   // 1 is its side: friends share it
let events = laws.use_on(mut hero, mut wolf, "strike", distance)    // empty when it is refused
if laws.refuses(hero, wolf, "strike", distance) is .Some(why) { }   // "strike needs 0.3 seconds more"
let _ = laws.step(mut hero, app.seconds)                            // in each turn, for each figure
```

## Words of the file

- **stats**: `first`, `low` (0) and `high`. A figure can begin with others.
- **A change** has a `stat`, `add` and `percent`. `by` adds a number of the one who does it, `against` takes a number of the one who gets it away, but never turns the change round.
- **abilities**: `aim` (`"Foe"`, `"Friend"`, `"Own"`, `"Any"`), `reach`, `cooldown`, `costs`, `needs` (`stat` with `least` and `most`, `effect`, `without`, `of_target`), `does` (at once and for ever), `gives` (effects
  for the other), `leaves` (effects for oneself).
- **effects**: `seconds` (0: until something ends it), `changes` (while it lasts), `each` with `every` (again and again, and it stays), `again` when it comes twice: `"Longer"`, `"More"` up to `most`, or `"Nothing"`;
  `ends` takes other effects away.
- **items**: `stack`, `slot` with `changes` for what is worn, `does` for the ability that uses it up.
- **loot**: `rolls` times one of `finds` by `weight`, and all of `always`. An entry without `item` is a blank.
- **recipes**: `from`, `item`, `count`. **figures**: `stats`, `abilities`, `places` of the bag, `bag`, `worn`, `loot`.

## Questions

- `hero.value("speed")` counts all that is added first and then the sum of the percents. `hero.plain("speed")` is the number without what lasts for a time.
- `hero.why("speed")` tells it: `speed 6 = 5 + 20 % from boots`. `tools/bit GAME "value hero"` shows it for all numbers of a figure that is a field of the game.
- `hero.has("poison")`, `hero.lasts("poison")`, `hero.effects()`, `hero.waits_for("strike")`, `hero.count("herb")`, `laws.lacks(hero, "potion")`.
- `laws.give`, `hero.lose`, `laws.wear`, `laws.take_off`, `laws.make(mut hero, "potion")`, `laws.roll("wolf", mut app.chance)`, `laws.put(mut hero, "burning")`.
- A `Figure` is `papers.Kept`, so `app.save` keeps it with its effects and its bag.

## Rules that break the game

- `laws.extreme(hero, "speed")` puts on the best of each slot and all effects at once, and says how far the number goes and by which way. Ask it in a test.
- Say limits in `Game.promises`; `tools/bit GAME bots` then plays hundreds of fights and shows the first that breaks one.
- `if app.renew("laws", mut me.laws) { ... }` takes a saved file while the game is open. Figures keep their old first numbers until the game makes them again.
