# Changes

What is new in each version, the newest first. `bloodbit/tools/bit update` in a game brings its engine to the newest version, shows the part of this page between the two versions,
and names each changed name that the code of the game has.

**For the work on the engine**: a new thing that a game can use gets a line under "Next". A public name that goes away or gets another meaning gets a line under "Changed names" there, with the old
name first: ``- `Scene.old_name(...)` is `Scene.new_name(...)` now``. `sh tools/version.sh names` finds names that are gone and stand nowhere here.

Before version 1.0 the second number grows when a changed name can break a game, and the third one when no game must change.

## Next

- [mayor](../examples/mayor/mayor.blood) is a city builder with a day and a night, made from free models.
- `Scene.material_of(node)` and `Scene.numbers_of(material, "colour")` tell what a shape of a model looks like, so that a shader of the game can take its place.
- [Forgotten Temple](../examples/temple/temple.blood) shows a walking robot, automatic aim and returning guardians in scanned scenery.
- `tools/bit GAME store` makes the pictures that the App Store and Google Play ask for, and [shipping.md](shipping.md#privacy-and-age) has the answers about privacy and age.
- Phones stay cooler: at most 60 frames in a second there, fewer pixels when the phone is hot, and 15 frames for a picture that stands still.
- Packed pictures stay small on a phone without BC3: they become ASTC while the game loads.
- `app.tilts()` and `app.input.tilt()` steer with the tilt of a phone, and `app.input.swung` aims with its turns ([marble](../examples/marble/marble.blood)).
- A subtitle on a narrow phone stands above the stick.

## 0.1.0

The first version with a number. It has all that [the roadmap](roadmap.md#have) lists under "Have".

- Setup compiles no C library any more on Linux (x86-64), Windows (x86-64) and macOS (Apple silicon): it gets NRI and SDL ready made, and `tools/bit` too.
- `tools/new.sh` gives a game the newest version, and `tools/bit update` brings an older game to it.
