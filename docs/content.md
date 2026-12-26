# Content files

Weapons, levels and prices as text, read into the structs of the game. The struct is the only definition: there is no reader and no schema to write.
A whole game with it is [`examples/golf`](../examples/golf/golf.blood), its holes are in [`holes.toml`](../examples/golf/holes.toml).

```blood
@derive(bloodbit.Content) enum Kind { Blade, Bow }

@derive(bloodbit.Content) struct Weapon {
    kind: Kind
    @bloodbit.Content(low: "0", high: "2.5") reach: f32
    colour: u32 = 0xc0c0c0
    @bloodbit.Content(of: "sounds") hit: str
}

struct Fight { weapons: bloodbit.Book<Weapon> }
```

```toml
# assets/weapons.toml
[sword]
kind = "Blade"
reach = 1.4
hit = "steel"

[longbow]
kind = "Bow"
reach = 2
hit = "arrow"
```

- `app.content("weapons")` in `start` reads `assets/weapons.toml`. A name with a point is a path: `app.content("examples/golf/holes.toml")`. `pack` and `web` take the folder `assets` into the finished game, and not the files beside the code.
- `let level: Level = app.content("first")` reads the whole file into one struct. A `bloodbit.Book<Weapon>` takes a file with many entries:
  `weapons.names`, `weapons.all` in the order of the file, and `weapons.get("sword")`, which is `.None` for a name that is not there.
- A field without a first value must be in the file. A field with one can be left out. An `Option` is `.None` when it is left out, if its first value says so.
- Fields can be numbers, `bool`, `str`, `geo.Vec2` (`[1, 2.5]`), `geo.Vec3`, `Option`, `Vec`, and structs and enums that derive `bloodbit.Content` too. An enum has only names, no values.
- `like = "sword"` in an entry takes all that it does not say from the entry `[sword]` of the same file, also inside of tables. A struct cannot have a field `like` of its own.
- `low` and `high` are the limits of a number; one alone is enough. `of` says that the text is the name of an entry in another file, or in the same one.
  The game must read that file too.

## Mistakes

All come at once, with file, line and the likely repair. The wrong value is 0 or empty, and the game goes on:

```
error: examples/golf/holes.toml:7: `meadow.start` must be two numbers such as [1, 2.5], not the text "left"
error: examples/golf/holes.toml:9: `meadow.par` is 12, but it must be from 1 to 9
error: examples/golf/holes.toml:21: there is no `cupp`: did you mean `cup`?
error: examples/golf/holes.toml:16: `mill`: `cup` is missing
error: examples/golf/holes.toml:14: there is no "mil" in examples/golf/holes.toml: did you mean "mill"?
```

Each answer of `tools/bit GAME` shows them and ends with an error until the file is right. A test needs no window and no card:

```blood
let trial = bloodbit.trial<Golf>()
assert trial.app.faults == []
```

`start` also runs with the empty values, so it must not crash with them. Ask for `names.len() > 0` before you take the first entry.

## New values in an open game

`if app.renew("weapons", mut me.weapons) { ... }` in `turn` is true in the turn after somebody saved the file. Then build again what hangs on the values. A file with a mistake is
told and changes nothing. In a browser the files are part of the page, so nothing changes there.

## The form

The files are [TOML](https://toml.io): `[sword]`, `[sword.sound]`, `[[wave]]` for one more of a list, `{ at = [0, 1] }` on one line, texts in `"` or `'` or three of them, comments with `#`.
Dates, `inf` and `nan` are not there, because no field can take them. Numbers can be `0xff8800`, which is a good form for a colour.
