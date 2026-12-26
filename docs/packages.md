# Optional packages

A package is a folder with Blood code that some games need and others do not: large lands, stories, the look of a comic. A game that does not name a package has none of its code, and the core never names
an optional package. Everything is built from source, so that a person and an agent can read and change it. Nothing loads while the game runs.

    tools/bit package list                                    # what is here, where it comes from, its licence
    tools/bit package new fireflies                           # packages/fireflies from the template: a part, a filter, a test
    tools/bit package add https://example.org/some.git v1.2.0 # the package of somebody else, at a tag or a commit

`add` takes no branch, because a branch moves. It keeps the address, the commit and the licence in `ORIGIN.txt`, and refuses a package without a licence, with C code or with finished programs. A finished game gets the licence of each such package as `LICENSE-NAME.txt`. The code of others runs with all rights of your
game: read it before you build it.

## In a game

```blood
struct Comic { ink: ink.Ink = ink.Ink {}, hero: bloodbit.Node }

impl bloodbit.Game for Comic {
    fn parts(mut me: Comic, mut app: bloodbit.App, mut call: bloodbit.Call) { call.part(mut me.ink, mut app) }
}
```

This and a `Dep` in `package.blood` is all. The engine calls each package at the right time, in the order of the lines. The part is a field of the game: the game can read and change it, `tools/bit GAME game`
shows it, and a saved game keeps it.

## What a package can add

A package gives a struct with the trait `bloodbit.Part`. Only `about` must be there.

| What | How |
| --- | --- |
| Its name, the engine and the systems that it fits | `about`: `About { name: "ink", fits: "0.1", systems: ["linux", "web"] }`. When it does not fit, `app.faults` says so in clear words |
| Work in a turn | `start`, `before` and `after` the turn of the game, and `step` in even steps of `About.each` seconds. A pause stops all of them |
| What it keeps | the fields of the struct, with `@derive(papers.Kept)`. When their meaning changes, `About.form` gets another number, and `renew` gets the old one after an old game was loaded |
| Rules that must hold | `promises`, as in a game: `tools/bit` and `blood test` stop when one breaks |
| Words for an agent | `answer`: `tools/bit alps "land height 12 40"`, `tools/bit tale "talk quests"`. `About.asks` lists the words |
| Checks | `faults`, for `tools/bit GAME check parts` |
| A command without a game | a file `command.blood` with a `main`: `tools/bit story tale`. The word of a game becomes its folder |
| Kinds of entries for content files | a struct with `@derive(bloodbit.Content)`, see [content.md](content.md) |
| A change of the whole picture | a filter: `app.scene.filters.push(.{ shader: LOOK, values: [1.5] })` in `start` |
| Its public names | `tools/bit api` and `tools/bit code` read them from the source, as those of the engine, also for the packages in the folder of your own game |

## Filters

A filter is a function in GLSL that gives the colour of each pixel. It works on the desktop and in a browser, and in a finished game its shader is ready before the start.

```glsl
vec3 paint(vec2 at) { return mix(picture(at), vec3(0.1), value(0) * step(50.0, metres(at))); }
```

- `at` runs from 0 to 1 over the picture. `size` is the picture in pixels, `seconds` the time.
- `picture(at)` is what was painted so far, `metres(at)` how far the thing there is, `facing(at)` the way that its surface looks, as the camera sees it. With ray tracing there are no metres and no `facing`.
- `value(0)` to `value(15)` are the numbers in `Filter.values`. The game can change them in each turn.
- `light: true` puts it before the tone, where the picture is light and can be brighter than white. There are at most four before the tone and four after it.
- Push it in `start`, also when it begins with `on: false`: then its shader is ready. A filter that is off costs nothing.
- A shader with a mistake changes nothing in the picture; `tools/bit` tells the line.

`packages/ink` is a small one to copy, [comic](../examples/comic/comic.blood) uses it. `packages/tube` is the picture of an old television, in [arcade](../examples/arcade/arcade.blood). `packages/wreck` lets houses fall down and burn, see [wreck.md](wreck.md). A filter of a game alone, without a package, is in `tarn`: waves under water. `packages/land` and `packages/talk` are parts too.

## Known packages

Those in this repository are in the list of `tools/bit package list`. From others there are none yet: open an issue with the address, a tag and one line about it.
