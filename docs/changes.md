# Changes

What is new in each version, the newest first. `bloodbit/tools/bit update` in a game brings its engine to the newest version, shows the part of this page between the two versions,
and names each changed name that the code of the game has.

**For the work on the engine**: a new thing that a game can use gets a line under "Next". A public name that goes away or gets another meaning gets a line under "Changed names" there, with the old
name first: ``- `Scene.old_name(...)` is `Scene.new_name(...)` now``. `sh tools/version.sh names` finds names that are gone and stand nowhere here.

Before version 1.0 the second number grows when a changed name can break a game, and the third one when no game must change.

## Next

- The package `wreck` lets any model fall down and burn: walls end at a plane that sinks, towers fall over, fire goes to the neighbours, and rubble stays. See [wreck.md](wreck.md) and [ember](../examples/ember/ember.blood).
- A shader that a game makes after its start works on the desktop, and a page does not have it. `tools/bit GAME` tells it at once and with `check shaders`, `app.scene.shader_later(text)` names it in `start`, and a page without it leaves the thing out and goes on. It stopped before.
- `tools/bit browser mayor click 98 435 wait 3 look as hit` plays a page with the steps of `tools/bit GAME`, also with a gamepad and at the size of a phone.
- Shaders take arrays of numbers: `uniform vec4 places[8];`, given flat with `scene.give(material, "places", numbers)`. `ivec4` and `mat4` work too, and other types say what to do.
- `scene.give_node(node, numbers)` gives four numbers to one node, and its shader reads them in `vertex()` as `INSTANCE_CUSTOM`.
- `Scene.text_of`, `Scene.shader_of`, `Scene.set_shader`, `Scene.texts_of` and `Scene.give_like` read the look of a material and make another one from it.
- `Particles.upright` shows pictures with their top up, for flames. The others begin with a turn by chance, as before.
- `Scene.stretch_to` on a node with particles does not bend their ways any more.
- [mayor](../examples/mayor/mayor.blood) is a city builder with a day and a night, made from free models: a rich city by a river, seen without perspective, with a radio for the day and one for the night. A meteor, an earthquake, a tornado and a fire break it: walls fall floor by floor, towers fall over, and the land gets pits and cracks.
- `Scene.shake` moves a flat camera by a part of what it sees. It turned it before, and far above a city the picture jumped by a hundred metres.
- `Survey { flat: true, step: 1.26, sides: 4 }` looks down as the city games of old: no depth, a step of the wheel at once, and Q and E to the next side.
- `app.debug("Enemies", "12")` adds a line of the game to the panel behind F3.
- A flat camera shows the fine triangles of near things. It took the simplest shapes before when it stood far away, and houses lost their roofs and walls.
- `tools/bit add` writes the errors of simpler shapes in the units of the mesh. For models with scaled nodes the scale counted two times, so they became simple too early or too late. Bring such a model again.
- The shadows of the sun reach the edge of the picture of a flat camera that looks down. They ended at `Light.reach` before, on a line that moved over the ground with the camera.
- A shader that reads `MODEL_MATRIX` in `fragment()` or `light()` gets a message now. It read a random number before.
- `Scene.material_of(node)` and `Scene.numbers_of(material, "colour")` tell what a shape of a model looks like, so that a shader of the game can take its place.
- [Forgotten Temple](../examples/temple/temple.blood) is a whole game now: a mech in scanned ruins, more and more aliens, a small map with arrows to those behind you, gems, levels, new weapons to choose, three cameras, and a launcher that can aim and fire by itself.
- `Fog.beams` shows the light of the sun in the fog, with the shadows of leaves and walls in it.
- `app.option("rain", "Rain")` adds a check box of the game to the settings, keeps what the player chose, `app.chosen("rain")` asks for it, and `app.choose("rain", false)` switches it from the game.
- `app.show_frames(true)` shows the frames a second and the panel with the times in each start of a game, without `BLOODBIT_METER=1`.
- The frames a second of `BLOODBIT_METER=1` are there again in games with model files.
- `app.point_to(enemy, hero)` shows an arrow to a thing that the camera does not see.
- `tools/bit GAME check` names clips that carry the body away from its node, for which `scene.play` needs `travels: true`.
- `Particles.near` makes fire and smoke clear near the camera.
- `Scene.fall(..., blast: place, hard: 6.0)` throws each limb away from an explosion on its own.
- `Scene.fall` works for a skeleton whose bones do not hang on each other, as in many files from Rigify.
- The pictures of a `Particles.picture` with `across` and `down` go over softly into each other.
- `tools/bit GAME store` makes the pictures that the App Store and Google Play ask for, and [shipping.md](shipping.md#privacy-and-age) has the answers about privacy and age.
- Phones stay cooler: at most 60 frames in a second there, fewer pixels when the phone is hot, and 15 frames for a picture that stands still.
- Packed pictures stay small on a phone without BC3: they become ASTC while the game loads.
- `app.tilts()` and `app.input.tilt()` steer with the tilt of a phone, and `app.input.swung` aims with its turns ([marble](../examples/marble/marble.blood)).
- A subtitle on a narrow phone stands above the stick.

## 0.1.0

The first version with a number. It has all that [the roadmap](roadmap.md#have) lists under "Have".

- Setup compiles no C library any more on Linux (x86-64), Windows (x86-64) and macOS (Apple silicon): it gets NRI and SDL ready made, and `tools/bit` too.
- `tools/new.sh` gives a game the newest version, and `tools/bit update` brings an older game to it.
