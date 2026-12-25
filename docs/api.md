# What a game can call

One line for each group. **`tools/bit api WORD`** shows the exact form, the fields and their first values from the code, for example
`tools/bit api tween` or `tools/bit api Light`. `tools/bit api` alone lists all names. Other packages have their own page:
[entities](ecs.md), [bodies and walkers](bump.md), [paths and crowds](ways.md), [voxels](voxel.md), [models and files](assets.md).

A game is `impl bloodbit.Game`: `window` gives the title and the size, `start` builds the scene, `turn` comes before each frame. All else hangs on `app`.

## app

- `app.seconds` (since the last frame), `app.time` (since the start), `app.quit()`.
- Window: `app.size()` in points, `app.aspect()`, `app.full_screen(true)`, `app.resize(1280, 720)`. `app.catch_mouse(true)` hides the mouse and gives only its
  movement, `app.mouse_caught()` says whether it is so.
- Mouse and scene: `app.pick()` is the node below the mouse with place and normal (`Hit`), `app.ray()` the ray.
- Files (asked for in `start`, read before the next frame): `app.model("fox")`, `app.material("bricks", 4.0)`, `app.texture("sign.png")`, `app.sound("hit.ogg")`. `app.bytes(path)` gives any file when it is there.
  `app.font("pacifico")` gives all words on the window the letters of a TTF file. A name without an ending is a file in `assets` that [`tools/bit add`](assets.md) made.

- Even steps for rules and weight: keep a `Steady {}` in the game, then `for _ in 0..me.beat.steps(app.seconds) { me.space.step(me.beat.each) }`. `me.beat.between()` says how
  far the picture is between two steps.
- What stays for the next start: `app.save("best", 12)`, and `app.saved<i64>("best")` also in `start` (`.None` at first). A struct needs `@derive(bind.Pack)`, which is part
  of Blood. `app.unsave("best")` throws it away. It lies in one file of the system, in a browser in the storage of the page.
  A run without a window saves nothing, unless `BLOODBIT_SAVES=file` names a file.

## Values

- `vec2`, `vec3`, `ZERO`, `ONE`, `UP`, `DOWN`, `LEFT`, `RIGHT`, `AHEAD` (-z). Vectors have `add`, `sub`, `scale`, `dot`, `cross`, `length`, `normalized`, `lerp`.
- Colours: `hex(0xff8800)`, `rgb`, `rgba`, `hsv`, `WHITE`, `BLACK`.
- Turns: `euler(x, y, z)`, `turned(axis, angle)`. Numbers: `PI`, `TAU`, `sin`, `cos`, `mix`, `clamp`, `radians`, `degrees`.
- Shapes: `box`, `sphere`, `cylinder`, `cone`, `torus`, `capsule`, `plane`, `quad`, and `mesh()` for triangles of your own.

## app.scene

- Make: `scene.add(mesh, Standard { .. })` for one thing. For many equal things one `Geometry` (`scene.geometry(mesh)`), one `Material`
  (`scene.material(Standard { .. })`) and `scene.mesh(geometry, material)` for each node. `scene.group()` is an empty node. `scene.remove(node)` takes it with all below it.
- Many copies: the card draws only those in the picture and in each shadow, by itself; `app.menu.ui.screen.sieve = false` turns it off to compare. An own shader that moves corners far needs care: [drawing.md](drawing.md).
- Place: `scene.move_to`, `scene.move_by`, `scene.turn_to`, `scene.turn_by(node, axis, angle)`, `scene.size_to`, `scene.look_at`. Ask: `scene.position`, `scene.turn`,
  `scene.size` (in the parent), `scene.world_position`, `scene.world_turn`, `scene.world` (in the scene).
- Tree: `scene.attach(node, parent)`, `scene.parent`, `scene.children`, `scene.holds`, `scene.alive`, `scene.name(node, "door")`.
- Look: `scene.show(node, false)`, `scene.shown`, `scene.tint`, `scene.cast_shadow(node, false)`, `scene.set_material`, `scene.set_geometry`, `scene.reshape` (new triangles for a
  geometry), `scene.change` (new values for a material).
- Shaders: `scene.shader(text)` is a material from a shader in the language of Godot. `scene.give(material, "speed", [2.0])` and
  `scene.give_texture(material, "picture", texture)` set its values. `scene.texture(Pixels { .. })` is a `Texture` from numbers.
- Light: `scene.light(Light { .. })`, its kind (`Shine`) is `.Directional`, `.Point` or `.Spot`; `scene.set_light` changes it.
- Camera: `scene.camera(Lens { angle: 60.0 })`, `scene.set_lens`. `scene.eye` is the camera that counts. `scene.seen(place, aspect)` is where a place is in the picture.
- Surroundings for metal, glass and soft light: `scene.surroundings = .Some(Surroundings { at: .. })` sees the scene from one place, and its `picture` can be a panorama (`app.texture("sky.hdr")`).
- Whole picture: `scene.sky`, `scene.fog`, `scene.bloom`, `scene.occlusion`, `scene.exposure`, `scene.tone`, `scene.view` (depth, normals, motion, light).
- Movement: `scene.tween(node, .Move(place), Motion { seconds: 0.5, ease: .Back })`. A `Change` is `.Move`, `.Turn`, `.Size` or `.Tint`. `Ease` is `.Linear`, `.In`, `.Out`,
  `.InOut`, `.Back`, `.Bounce` or `.Elastic`, `Repeat` is `.Once`, `.Again` or `.BackAndForth`. `scene.stop(node)` ends it, `scene.tweening(node)` asks.
- Models: `scene.play(fox, "Run", Act { once: true, then: "Idle", part: "chest", speed: 1.5, fade: 0.2 })`, `scene.blend(fox, "Walk", "Run", 0.4)`, `scene.rest`,
  `scene.playing`, `scene.clips` (names and seconds), `scene.find(fox, "Head")` is a limb as a node, `scene.name_of`, `scene.room` (the box round it). For a model that code makes:
  `scene.keep_model` and `scene.model`.
- Particles: `scene.particles(Particles { .. })`, `scene.burst(node, 200)`, `scene.set_particles`, `scene.flying`. Pictures in the scene: `scene.sprite`, `scene.sprites`.
- Marks: `scene.decal(Decal { .. })` throws a picture on solid things, `scene.words(Words { .. })` is text in the scene (`scene.set_words`), `scene.lines(lines)` keeps
  `Lines`. `scene.sketch` holds lines for one turn only: `app.scene.sketch.arrow(from, to)`, `ball`, `box`, `axes`, `path`. Use it to see what your code thinks.
- Rays: `scene.cast(ray)` finds the first node.
- Mistakes: `scene.trouble("no road to the town")` writes it once on the error output, also when each frame says it.

## app.input

The first gamepad is the seat 0; `seat: 1` and so on are for more players, up to 4.

- `input.way()` is where the player wants to go: W, A, S, D, the arrows, the left stick and the cross in one. x is right, y is forward (-z of the scene).
- `input.bind("jump", Means { keys: [.Space], pad: [.South] })` in `start`, then `input.did("jump")` (began now) and `input.does("jump")` (goes on).
- Keys (`Key`): `input.held(.W)`, `input.pressed(.Space)`, `input.released(.Space)`, `input.axis(.A, .D)` is -1, 0 or 1.
- Mouse (`Button`): `input.mouse`, `input.moved`, `input.wheel`, `input.button(.Left)`, `input.clicked(.Left)`, `input.let_go(.Left)`.
- Gamepad (`PadButton` by its place, `Side`): `input.stick(.Right)`, `input.trigger(.Left)`, `input.pad_pressed(.Start)`, `input.pad_held`, `input.pad_released`,
  `input.pad_here()`. `app.rumble(0.5, 0.2, 0.1)` shakes it.
- Phones: `app.touch([(.South, "Jump")])` in `start` puts a stick and these buttons on the page. They act as the gamepad of the seat 0, and other fingers stay the mouse.
- The cross and the lower button work the menus while a control has the focus. A key or a button that a menu took does not reach the game.
- Cameras that know all of this: `Orbit` (round a place) and `Walk` (first person): `me.look.update(mut app)` in `turn`.

## Menus

- One line: `app.label("Score", 16.0, 12.0)`, `app.button("Again", 16.0, 40.0)`, `app.say(label, "3")`, `app.clicked(button)`.
- More: `app.menu` (`Menu`). `menu.panel(.TopRight)` at a `Corner`, in it `menu.row`, `menu.column`, `menu.grid`, then `menu.label`, `menu.button`, `menu.check`,
  `menu.slider`, `menu.bar`, `menu.field`, `menu.picture`. Ask with `menu.clicked`, `menu.changed`, `menu.value`, `menu.on`, `menu.words`, `menu.sent`.

## Sound

- `let hit = app.sound("hit.ogg")` in `start`, `app.play(hit)` later. `Playback` has volume, pitch, a place or a node, repeats.
- `app.play` gives a `Voice`: `app.sounds.stop(voice)`, `app.sounds.pause(voice, true)`, `app.sounds.playing(voice)`, `app.sounds.change(voice, how)`.
- `app.sounds.group(0.5)` is a `Group` for music or steps, with `app.sounds.set_volume` and `app.sounds.set_effects`. `app.sounds.make(numbers)` makes a sound from code.

## Tests of the rules

`bloodbit.trial<Coins>()` starts a game without a window and a graphics card, for `blood test`: ten minutes of a small game take about half a second. A `Trial` has
the fields `game` and `app`. `trial.wait(1.0)` plays on, `trial.hold(.Right, 1.2)` and `trial.press(.Space)` are keys, `trial.click(x, y)` is the mouse. See
[`examples/coins/coins_tests.blood`](../examples/coins/coins_tests.blood). For pictures, the state as text and the time of a frame use `tools/bit`.
