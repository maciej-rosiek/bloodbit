# People with a day, needs and a memory

The optional package `folk` gives the people of a village or a city a life. A text file says what they do and when. Those near the player walk; the others only change their place by the clock.
[`examples/thorp`](../examples/thorp/thorp.blood) has ten people and [their file](../examples/thorp/village.toml), a tavern, two guards and a golden cup that is easy to steal.

![Evening in the tavern: each person has a sign that says what they do](pictures/thorp.png)

```blood
folk: folk.Folk                                                              // a field of the game; `call.part(mut me.folk, mut app)` in `parts`

let people = folk.Folk.read(mut app, "village")                              // in `start`: assets/village.toml
people.map = .Some(ways.Map.of(space, area))                                 // the floors to walk on; without a map they go straight

me.folk.renew(mut app, "village")                                            // in `turn`: takes the file again when it changed
me.folk.live(app.seconds, me.hero.at, { a, b => clear(space, a, b) })        // the last one says whether nothing stands between two places
for one in me.figures { app.scene.move_to(one.node, me.folk.at(one.who)); app.scene.stride(one.node, me.folk.speed(one.who)) }
```

The game shows the people. `folk` knows where they are (`at`, `speed`, `is_near`), what they do (`does`, `words`, `middle` for the table or the fire that they look at) and why (`why`).

## The file

```toml
flags = ["rain"]                      # words that the game switches: me.folk.flag("rain", true), or for one person with who:

[need.thirst]
rises = 9                             # in an hour, up to 100
differs = 0.3                         # a little faster or slower for each person

[deed.work]
words = "works"
at = "work"                           # a place of the person or of the village
[deed.drink]
at = "well"
when = "thirst > 80"                  # begins by itself
until = "thirst < 5"
over = 30                             # and goes before the day, which counts 10
eases = [{ need = "thirst", by = 300 }]

[day.worker]
hours = ["6 work", "18 tavern", "21.5 sleep"]
but = [{ when = "rain", of = "work", to = "home" }]

[place.well]
at = [0, 0, 0]
wide = 2.2                            # people stand round it

[person.Anna]
group = "village"
day = "worker"
places = [{ name = "bed", at = [-18, 0, -11] }, { name = "work", at = [-1.5, 0, -13] }]
```

| A deed has | |
| --- | --- |
| `at`, `goes`, `round` | a place; or `guards`, `suspect`, `away` from an enemy, the `noise`; or places one after the other, for a patrol |
| `when`, `until`, `over`, `lasts` | when it begins and ends by itself, what it goes before, and for how many minutes at least |
| `asleep`, `talks` | sees and hears nothing; tells the others at the same place what happened |
| `eases`, `pace` | what needs lose in an hour, and metres in a second |

- A condition is a need or the `hour` with `<` or `>`, a flag, or a word of the engine: `knows_crime` (and no guard was told yet), `knows.theft`, `sees_suspect`, `sees_enemy`, `heard`. Put `not ` before it, and ` and ` between two.
- `folk.add("village", "worker", [("bed", at), ("work", there)])` makes one more person. For a city, call it some thousand times, without names.
- A person without a deed `asleep` never sleeps, and a need that no deed asks for costs nothing.

## Near and far

People who are less than `near` metres (45) from the player walk along the floors and go round each other. Far people cost nothing until their next change. Put `near` farther away than the player can see.

`folk.skip(72.0)` lets three days go by at once: all needs, ways, talks and news of these days happen in their order. One step of three days and many small ones give the same village. `set_pace(0.02)` says how many hours a second has.

50,000 people with a day, thirst and hunger need about 0.1 s for a whole day, and 0.4 s when a piece of news goes round among them (Ryzen 7 5700X, one thread). Near them the game holds 60 frames a second.

## What people know

```toml
[group.watch]
guards = true
likes = [{ group = "bandits", much = -80 }]      # less than -50 is an enemy; `player` is a group too

[crime.theft]
words = "stole"
price = 40
hate = 60                                        # who knows of it likes the one so much less
seen = 12                                        # metres
forgets = 400                                    # hours
```

```blood
people.own("cup", "Hugo")                                                    // to a person, a group or `player`
let fine = me.folk.take("cup", folk.PLAYER, me.hero.at, "theft", sees)       // a crime when it belongs to somebody else
for (who, event) in me.folk.take_events() { ... }                            // Saw(news), Told(news, by), Caught(who)
me.folk.owes(folk.PLAYER)                                                    // what the guards know of; `pay` ends it
```

Only who is near, awake and has a free line to the place sees a crime (`happens` for one without a thing). They tell it where they talk, or run to a guard with `goes = "guards"`. A guard runs only after somebody whose crime they know. `noise(at, reach)` lets people look what was there. `likes`, `change_likes`, `who_knows` and `news` are for shops, talks and quests.

## For agents

```sh
tools/bit thorp "folk reason Hugo"            # Hugo: looks for a guard since 8:03, on the way, because they know of a crime. Else the day says serve until 0:30
tools/bit thorp "folk person Anna"           # needs, what is known and from whom, and the hour of the next change
tools/bit thorp "folk skip 72" "folk news"   # what happened, and who knows it
tools/bit thorp "folk flag rain on" "folk all"
```

- `folk.faults()` tells names that are not there, with the nearest right one, people without a bed, and places that somebody can never walk to. `tools/bit GAME check` asks for it.
- The whole village is `papers.Kept`: a saved game keeps needs, ways, news and opinions. When the file has changed since, the names count, not the order.
