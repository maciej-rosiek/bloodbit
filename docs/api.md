# What a game can call

One line for each group. **`tools/bit api WORD`** shows the exact form, the fields and their first values from the code, for example
`tools/bit api tween` or `tools/bit api Light`. `tools/bit api` alone lists all names. When you know the task but no name: `tools/bit how WORDS`, or its list [tasks.md](tasks.md). Other packages have their own page:
[entities](ecs.md), [bodies and walkers](bump.md), [paths and crowds](ways.md), [saving](saving.md), [release to players](shipping.md), [optional packages](packages.md), [playing together](peers.md), [work on all threads](jobs.md), [a world that remembers](records.md), [orders and a simulation beside the picture](orders.md), [build tools and maps of values](plans.md), [people with a day, needs and a memory](folk.md), [roads, rails and pipes](roads.md), [goods and deliveries](goods.md), [stories](story.md), [sound](sound.md), [2D games of pixels](pixel.md), [sharp 2D](drawn.md), [old computers](retro.md), [large lands](land.md), [voxels](voxel.md), [menus](menus.md), [languages and games for all people](people.md), [models and files](assets.md), [content files](content.md), [levels from parts](building.md), [a program or a page round the game](messages.md).

A game is `impl bloodbit.Game`. Only `start` is a must, it builds the scene. `turn` comes before each frame, `window` gives the title and the size. All else
hangs on `app`. The smallest one is [`examples/cube/cube.blood`](../examples/cube/cube.blood).

**Labels.** The last value of most calls is a struct, and you name only the fields that you change: `app.scene.sphere(0.5, at: .{ y: 1.0 }, colour: 0xe8590c)`.
All fields have a first value. A place is `.{ x: 1.0, y: 2.0 }` or `bloodbit.vec3(1.0, 2.0, 0.0)`, a colour is a number like `0xe8590c`.
Only the fields of such a last struct have labels. A plain value has none, also when it has a first value: `mesh.facet(a, b, c, green)`, not `colour: green`.

## app

- `app.seconds` (since the last frame), `app.time` (since the start), `app.every(2.5)` is true once in 2.5 seconds (`app.every(2.5, 0.6)`: the first time after 0.6), `app.quit()`.
- Window: `app.size()` is the room for menus in points, without the notch and the bars of a phone; places and the mouse count from its corner, and its middle is that of the window. `app.whole_size()` is the window with those edges, `app.mouse_part()` the mouse as a part of it. Words are as large on a dense screen as on another one. `app.aspect()`, `app.full_screen(true)`, `app.resize(1280, 720)`. `app.catch_mouse(true)` hides the mouse and gives only its
  movement, `app.mouse_caught()` says whether it is so.
- Mouse and scene: `app.pick()` is the node below the mouse with place and normal (`Hit`), `app.ray()` the ray.
- Files (asked for in `start`, read before the next frame): `app.model("fox", at: .{ x: 2.0 })`, `app.material("bricks", 4.0)`, `app.texture("sign.png")`, `app.sound("hit.ogg")`. `app.bytes(path)` gives any file when it is there, `app.pixels(path)` the pixels of a picture.
  `app.font("pacifico")` gives all words on the window the letters of a TTF file. A name without an ending is a file in `assets` that [`tools/bit add`](assets.md) made.
- Files and large shapes while the game runs: the same calls in `turn` read on other threads, get the shaders ready there, and give the card at most 4 MB in each frame, so the game goes on. `app.loading()` has `left` and `share` for a bar, and `app.ready(node)` tells when a model is seen.
  `app.grow(7, material)` does it for a mesh from code: another thread calls `fn grow(number: u64) -> stage.Mesh` of the game. `examples/arrive` has 1.28 million triangles coming beside a walking knight. A browser has no other threads here: it reads and builds in the frame, and only the way to the card goes in parts.
- Long work of the game: `app.beside(move value)` gives it to another thread, `app.back(away)` takes it back; with `now: true` the picture waits and `Game.worked` has the results, `after: [other.number]` waits for another job, `Job.more` cuts a long one into parts ([jobs](jobs.md)).
- Weapons, levels and prices as text: `let weapons: bloodbit.Book<Weapon> = app.content("weapons")` reads `assets/weapons.toml` into structs with `@derive(bloodbit.Content)`, mistakes come
  with file and line in `app.faults`, and `app.renew("weapons", mut me.weapons)` takes new values while the game runs: [content files](content.md).
- Even steps for rules and weight: keep a `Steady {}` in the game, then `for _ in 0..me.beat.steps(app.seconds) { me.space.step(me.beat.each) }`. `me.beat.between()` says how
  far the picture is between two steps.
- What stays for the next start: `app.save("best", 12)`, and `app.saved<i64>("best")` also in `start` (`.None` at first). A struct needs `@derive(bind.Pack)`, which is part
  of Blood. `app.unsave("best")` throws it away. It lies in one file of the system, in a browser in the storage of the page.
  A run without a window saves nothing, unless `BLOODBIT_SAVES=file` names a file.
- The whole game as a text file, with scene, camera and bodies: `app.save_game("quick", me)` and `app.load_game("quick", mut me)`, with `@derive(papers.Kept)` on the struct of the game: [saving](saving.md).
- Achievements from `assets/awards.toml` with `app.awards("awards")`: `app.award("first")`, `app.awarded("first")`, `app.standings()` for a menu. Statistics `app.count("coins")` and `app.counted("coins")`, best results `app.score("round", 43232, true)` and `app.best("round")`.
  The shop gets them, and `app.shop()` is its name. `Window.reports` is the address for reports after a crash, and `app.reports.words` its words: [release to players](shipping.md).
- Things for money from `assets/offers.toml` with `app.offers("offers")`: `app.wares()` for a menu, `app.price("gems")`, `app.buy("golden_hat")`, `app.owns("golden_hat")`, `app.collect("gems")`, `app.restore_bought()`: [things for money](shipping.md#things-for-money).

## Levels, timers and signals

- `app.go_to("cellar")` ends the level after this turn and calls `fn enter(mut me: Self, mut app: App, level: str)` of the game. In `start` it names the first level. The same name again is a
  new start of the level, and `app.level()` is the name of the open one.
- The engine takes away all that the old level made: nodes, controls, sounds that play, timers, and geometries, materials and textures that nothing else uses. What `start` made stays, and so does
  a node after `app.stays(node)`. Bodies belong to the `bump.Space` of the game: begin with a new one in `enter`. Sounds from `app.sound` and `app.sounds.make` are not freed, so ask for them in `start`.
- `let fuse = app.timer(2.0)`, then `if app.rang(fuse) { ... }` in the one turn in which it rings. `app.timer(5.0, again: true)` rings each 5 s. `app.timer_left(fuse)`, `app.stop_timer(fuse)`.
- `app.send("open", value: 1.0, from: lever)` tells all parts of the game that something happened. They hear it in the next turn, whatever their order is: `if app.heard("open")`, or
  `for one in app.signals("open")` with `one.value` and `one.from`.
- `app.speed = 0.3` is slow motion for all: `app.seconds`, timers, tweens, clips. Menus and sounds keep their pace. `app.scene.pace(crowd, 0.2)` does it for one node and all that it carries; for
  movements of your own multiply `app.seconds` with `app.scene.pace_of(node)`. Particles that fly already keep their pace. For a pause see `app.pause_menu()`.
- A saved game knows its level, its timers and its pace. `tools/bit GAME level cellar` goes there at once, and `bots` begin in the open level. See [`examples/gates`](../examples/gates/gates.blood).

## Values

- `vec2`, `vec3`, `ZERO`, `ONE`, `UP`, `DOWN`, `LEFT`, `RIGHT`, `AHEAD` (-z). Vectors have `add`, `sub`, `scale`, `dot`, `cross`, `length`, `normalized`, `lerp`.
- Colours are numbers: `0xff8800`, `rgb(1.0, 0.5, 0.0)`, `hsv(hue, 0.8, 1.0)`, `blend(a, b, 0.5)`, `WHITE`, `BLACK`.
- Turns are angles in radians round x, y and z: `turn: .{ y: 1.5 }`. For a turn as a quaternion: `euler(x, y, z)`, `turned(axis, angle)`. `around(angle, radius, y)` is a place on a circle. Numbers: `PI`, `TAU`, `sin`, `cos`, `mix`, `clamp`, `radians`, `degrees`.
- Triangles of a shape, for `scene.geometry`, `scene.add` and `scene.stamp`: `box`, `sphere`, `cylinder`, `cone`, `torus`, `capsule`, `plane`, `quad`, and `mesh()` for triangles of your own:
  `mesh.facet(a, b, c, geo.hex(0x4f8fc0))` is a flat triangle, `mesh.quad` a flat face, and `mesh.corner(stage.Corner { place, normal, colour, uv })` with `mesh.triangle` gives smooth ones. `tools/bit api Mesh` has all.
  Read a corner with `mesh.place(i)`, `normal`, `light`, `uvs` and `custom`, not from `numbers`: the scene gives a mesh a smaller `stage.Form` when nothing is lost.

## app.scene

- Shapes: `scene.box(x, y, z)`, `scene.sphere(radius)`, `scene.cylinder(radius, height)`, `scene.cone(radius, height)`, `scene.capsule(radius, height)`,
  `scene.torus(radius, pipe)`, `scene.plane(width, depth)` lies, `scene.quad(width, height)` stands. Each gives a `Node` and takes the labels of `Thing`: where it is
  (`at`, `turn`, `size`, `parent`), and its look (`colour`, `alpha`, `roughness`, `metalness`, `emission`, `emission_energy`, `picture`, `unlit`, `shadow` and more).
  Equal shapes and equal looks are kept once, so a thousand boxes are cheap and need no other call.
- Triangles of your own: `scene.add(mesh, colour: 0xff8800)`. For many equal ones make one `Geometry` with `scene.geometry(mesh)` and call `scene.mesh(geometry, at: ..)`.
- `scene.material(colour: .., roughness: ..)` is a `Material` to give to many things (`material: stone`) or to change later. `scene.group()` is an empty node.
  `scene.remove(node)` takes it with all below it.
- Many copies: the card draws only those in the picture and in each shadow, by itself; `app.menu.ui.screen.sieve = false` turns it off to compare. An own shader that moves corners far needs care: [drawing.md](drawing.md).
- Place: `scene.move_to`, `scene.move_by`, `scene.turn_to(node, .{ y: 1.5 })`, `scene.turn_by(node, .{ y: app.seconds })`, `scene.set_turn(node, quaternion)`, `scene.size_to(node, 2.0)`,
  `scene.stretch_to(node, .{ x: 1.0, y: 2.0, z: 1.0 })`, `scene.look_at`. Ask: `scene.position`, `scene.turn`, `scene.size` (in the parent), `scene.world_position`,
  `scene.world_turn`, `scene.world` (in the scene).
- Place in words: `scene.put_on(lamp, table)`, `scene.put_beside(chair, table, way, gap: 0.1, faces: true)`, `scene.put_down(crate)`, `bloodbit.spots(mut app.chance, middle, width, depth, count, apart)`, see [judge.md](judge.md#places-what-floats-sticks-or-cannot-be-reached).
- Tree: `scene.attach(node, parent)`, `scene.parent`, `scene.children`, `scene.holds`, `scene.alive`, `scene.name(node, "door")`.
- Look: `scene.show(node, false)`, `scene.shown`, `scene.paint(node, 0xff0000)` (its colour), `scene.tint(node, 0xffffff, 2.0)` (times the colour, also of all below it), `scene.cast_shadow(node, false)`, `scene.set_material`, `scene.set_geometry`, `scene.reshape` (new triangles for a
  geometry), `scene.change` (new values for a material).
  `scene.material_of(node)` is the material that a shape has now, `scene.picture_of(material, "picture")` its picture and `scene.numbers_of(material, "colour")` its colour: give them to a shader of your own to dress models from anywhere (`examples/mayor/walls.blood`).
  `scene.text_of(material)` is the text of its shader and `scene.texts_of(material)` also the one that it gets when its pictures come. `scene.shader_of(material, text)` makes another look with the same numbers and pictures, `scene.set_shader(material, text)` changes the look itself, and `scene.give_like(new, old)` brings the numbers and pictures over again.
- Filters of the whole picture with a shader of your own: `scene.filters.push(.{ shader: "vec3 paint(vec2 at) { return picture(at).bgr; }", values: [1.0] })`, see [packages](packages.md#filters).
- Shaders: `scene.shader(text)` is a material from a shader in the language of Godot. `scene.give(material, "speed", [2.0])` and
  `scene.give_texture(material, "picture", texture)` set its values. `scene.texture(Pixels { .. })` is a `Texture` from numbers, and `scene.repaint(texture, bytes)` gives it others, also in every frame.
  `uniform vec4 places[8];` is an array: `scene.give(material, "places", numbers)` with four numbers for each. `ivec4` and `mat4` have arrays too. `scene.give_node(node, geo.vec4(..))` gives four numbers to one node; the shader reads them in `vertex()` as `INSTANCE_CUSTOM`.
  A page and a finished game have only the shaders that are known after `start`. Name a later one there: `scene.shader_later(text)`; `tools/bit GAME` says which ones are missing.
  `render_mode stands_still` says that a corner stays in its place in the world, however `vertex()` comes to it: then motion blur does not smear it when the node is used for another place.
- For moving lights on Vulkan and WebGPU, put up to 256 extra point lights in `app.scene.sampled_lights`. For example,
  `app.scene.sampled_lights.push(bloodbit.Light { at: .{ y: 3.0 }, energy: 5.0 })`. Each uses world-space `at`, `colour`, `energy`, `reach` and `shadow`.
  Move them in place so their indices stay the same. Clear the list to remove the passes. They add diffuse light to opaque surfaces. Shadows use the depth in the picture,
  so objects outside the view and hidden surfaces can leak light. Each pixel tries eight lamps and reconsiders the previous winner. Motion, depth and normals guide reuse.
  The filter averages up to twelve frames of weight and can lag rapid changes. Set `app.scene.filter_light = false` for raw samples and to clear history.
  [Relight](../examples/relight/relight.blood) switches with **1**. These lighting demos can freeze slower devices.
- Set `app.scene.ray_tracing = true` to trace the whole picture on Vulkan or WebGPU. [Rays](../examples/rays/rays.blood) shows a mirror, glass and a shadow from outside the view.
  Drag to orbit, press **1** to toggle filtering, **2** to hide the overhead shade, **3** to let a ball roll or **4** to let a knight walk. Save work first on mobile or slower machines. Start at a small resolution.
  On native Vulkan, NRI ray-query support (tier 2 or higher) selects hardware acceleration automatically. WebGPU and other devices use a tree built in Blood.
  Run with `BLOODBIT_MEASURE=1` to see `hardware rays` or `trace rays` in the GPU timings. Set `BLOODBIT_SOFTWARE_RAYS=1` before launch to force portable traversal.
  Each different mesh is stored once, with a tree of its own, and all its copies share it: up to 700,000 triangles in all different meshes together, and up to 65,536 copies.
  Models play their clips, and faces, capes and dolls move too, also in mirrors and shadows. The card moves the triangles of each such model for the rays in each picture where a bone moves (0.3 ms for
  three knights on an RTX 3070), so each copy of a model with bones counts as 1.3 different meshes against the limit.
  A thing that moves costs only its copies. `scene.reshape` builds the tree of that mesh again, so change large shapes rarely.
  A GPU shader traces up to six hits per pixel, with the sun and up to 320 ordinary and sampled lamps combined.
  Light from the pictures before follows each thing and the camera. A still view gathers up to 512 pictures, a moving camera 64 (fewer on smooth surfaces, because their shine moves with the eye), and a moving thing or lamp 10, so light that
  changes fast comes a little late. What mirrors and glass show keeps 8 pictures while something moves, so it has more noise then. With samples on, the edges get SMAA. `Gathered` and `Learned` count as `Sharpened` with rays.
  `app.scene.filter_light = false` disables accumulation and smoothing. Debug views still use rasterisation.
  Rays read all of `bloodbit.Standard`: colour, `picture`, `normal`, `orm` and `glow` with `repeat` and `sharp`, `emission`, `metalness`, `roughness`, `unlit`, and the colours of corners.
  The sun and lamps give rough metal its light, and all surfaces and glass their shine, with the same formula as without rays. Smooth surfaces also mirror what is around them.
  Rays go through the holes of `cutoff`, and with `clear: true` through a picture as far as its alpha says, also for shadows. `alpha` without a picture is glass that bends light. The sky may be a picture.
  The card keeps the pictures of all traced materials in one size, that of the largest (at most 2048 pixels, all together 192 MB, 256 pictures), so one very large picture makes the others smaller when there are many.
  A shader of your own gives only the textures and numbers that have the names of `Standard`. Rays skip fog, decals, motion blur and screen-space occlusion.
- For a still picture, `let light = scene.direct(256, 144, lamps)` traces white diffuse surfaces from the camera on the CPU. Give it a list of point lights
  (`Light` with world-space `at`, `colour`, `energy`, `reach` and `shadow`). It uses the geometry of `scene.cast`. All visible meshes block rays, even glass.
  It ignores materials, sky and scene lights. Each pixel takes `samples` (default 2), each choosing one of `tries` random candidates (8) by brightness. The same `seed` (1) repeats the picture.
  `Direct.pixels(0)` gives the raw estimate. `light.pixels()` filters it in three passes (up to five) using depth, normals, object and noise estimates.
  Both return opaque sRGB bytes with light above white clipped. Use `scene.texture(light.pixels())` as in [direct](../examples/direct/direct.blood).
- Light: `scene.sun(at: ..)` shines from there to `to`, `scene.lamp(at: .., reach: 8.0)` shines all round, `scene.spot(at: .., to: .., angle: 0.4)` is a cone. Shadows have room for 4 lamps (24 pictures, 6 for a lamp and 1 for a spot); the light of the others goes through walls. All take the
  labels of `Light`: `colour`, `energy`, `shadow`, `reach`, `parent`. `scene.set_light` changes it.
- Camera: `scene.camera(at: .., to: ..)`, labels of `Lens`: `angle`, `flat` (no perspective, so high), `near`, `far`; `scene.set_lens` changes it. `scene.eye` is the camera that counts.
  `app.orbit(target: .{ y: 0.8 }, distance: 5.0)` is a camera that the player turns round a place. `scene.seen(place, aspect)` is where a place is in the picture.
- Narrow windows, such as a phone held upright: `scene.camera(at: .., to: .., fit: 1.5)` and `app.orbit(fit: 1.0)` go back when the window is narrower than `fit` (width divided by height), so that nothing is cut at the
  sides. A flat camera shows more height. Without `fit` nothing changes. In a room, where walls are behind the camera, use a wider `angle` instead (`examples/chrome`).
- Surroundings for metal, glass and soft light: `scene.surroundings = .Some(Surroundings { at: .. })` sees the scene from one place, and its `picture` can be a panorama (`app.texture("sky.hdr")`).
- Fewer pixels for a slow card: `app.menu.ui.screen.sharpness = 0.5` and `app.menu.ui.screen.growth = .Gathered` (from many pictures), `.Learned` (NVIDIA DLSS, after `sh tools/dlss.sh`; without it the same as `.Gathered`), `.Sharpened` (from one, FSR 1) or `.Stretched`; see `docs/drawing.md`.
- Fewer frames for a calm game: `app.menu.ui.screen.most_frames = 30`; a phone starts with 60. Heat (`screen.heat`) and a picture that stands still lower frames and pixels by themselves, see [platforms.md](platforms.md#heat-and-battery).
- Whole picture: `scene.sky` (there is a blue one from the start; `.None` takes it away, then `scene.background` and `scene.ambient` count; `scene.ambient` also lies over the sky, so make it dark for a night), `scene.fog`, `scene.bloom`, `scene.occlusion`, `scene.exposure`, `scene.tone`, `scene.view` (depth, normals, motion, light).
- What a camera does: `scene.focus = .Some(.{ on: hero })` makes soft what is nearer and farther (`metres` in the place of a node, `depth`, `blur`), `scene.adaptation = .Some(.{})` lets the eye get used to a dark cave and a bright
  day (`key`, `least`, `most`, `seconds`; on top of `exposure`), `scene.contacts = .Some(.{})` adds the thin shadows of the sun where things touch. `examples/studio` has all of this and the next line. With rays none of them counts but the adaptation.
- Looks of materials: `coat: 1.0, coat_roughness: 0.03` is lacquer over paint, `sheen: 0xb79ae8` the fluff of velvet, `toon: 2.0` light in two steps. `scene.outline(node, colour: 0xffc23a, width: 5.0)` draws a line round a node and all that it carries,
  `scene.no_outline(node)` takes it away. Shaders of your own set `CLEARCOAT`, `CLEARCOAT_ROUGHNESS`, `SHEEN`, `SHEEN_ROUGHNESS` and `TOON`.
- Colours of the finished picture: `let evening = app.table("evening.png")` (or a `.cube`) and `app.scene.grade = .Some(.{ table: evening, strength: 0.5 })`; `scene.table(|colour| ...)` makes one from code. To make such a file, put `examples/shore/plain.png` beside a picture of the game in a paint program, change both, and cut the strip out again.
- Soft edges: `app.menu.ui.screen.samples` is 1, 2, 4 (from the start) or 8 for each pixel, sharp but dear on a slow card. `app.menu.ui.screen.smooth = true` finds the edges in the finished picture (SMAA), which is cheap and also softens the edges inside of looks; use it with `samples = 1`.
- Water and mist read what is behind them: a `uniform sampler2D depths : hint_depth_texture;` and a `hint_screen_texture` in the shader. `examples/shore` has both to copy: foam where the water is shallow, ground that the waves bend, mist without an edge.
- Somebody goes somewhere: `scene.go(ada, map.path(at, door), speed: 1.6)` (labels of `Trip`: `speed`, `soon`, `still`) moves a node over these places in the next turns. It looks where it goes, and a model with clips walks or runs.
  `scene.arrived()` has those who came there since the last turn, `scene.going(ada)` and `scene.halt(ada)`. 400 such people with clips run at 210 frames a second on a M4 Pro, 1,000 at 88 (1280 x 720). They do not make room for each other: `ways.Crowd` does that.
- Movement: `scene.tween(node, .Move(place), seconds: 0.5, ease: .Back)`. A `Change` is `.Move`, `.Turn`, `.Size` or `.Paint`. `Ease` is `.Linear`, `.In`, `.Out`,
  `.InOut`, `.Back`, `.Bounce` or `.Elastic`, `Repeat` is `.Once`, `.Again` or `.BackAndForth`. `scene.stop(node)` ends it, `scene.tweening(node)` asks.
- Models: `scene.play(fox, "Run", once: true, then: "Idle", part: "chest", speed: 1.5, fade: 0.2)`, `scene.blend(fox, "Walk", "Run", 0.4)`, `scene.rest`,
  `scene.playing`, `scene.clips` (names and seconds), `scene.find(fox, "Head")` is a limb as a node, `scene.name_of`, `scene.room` (the box round it). For a model that code makes:
  `scene.keep_model` and `scene.model`.
- Characters: `scene.stride(hero, me.walker.speed, ground: me.walker.stands())` in each turn picks the clips for standing, walking, running, jumping, falling and landing, and their speed, so
  that the feet do not slide. It finds the clips by their names; `walk: "Jog_Fwd"` and the like name others (`Gait`). Then, over the clip:
  `scene.plant(hero, me.space, layers: YARD)` puts the feet on steps and slopes, `scene.gaze(hero, place)` turns the head, `scene.reach(hero, "hand.r", place, 0.5)` brings a hand halfway to a place.
- Clothes: `scene.wear(hero, app.model("mage"), parts: ["Hat"], hides: ["Hair", "upperarm.l"])` puts parts of another model on a figure whose limbs have the same names. `hides` takes away what lies
  below: whole shapes by a word, or only the triangles that one limb moves. `scene.take_off(hat)` ends it. Bring only the parts into the game with `tools/bit add knight.glb --parts Helmet,Cape`.
- States as text: `app.content("hero")` reads a `Book<State>` from `assets/hero.toml`, with a clip for each state and rules like `go = [{ to = "sits", when = "tired and speed < 0.2" }]`.
  `me.does.turn(mut app.scene, hero, me.states, [("tired", 1.0), ("speed", speed)], speed: me.walker.speed)` in each turn plays it. `me.does.why` says which rule led here and with which numbers, also in
  `tools/bit GAME "value does.why"`; `states_faults` finds rules that nobody can read and states that nothing leads to. A state without a clip leaves the say to `stride`, or to `steps` with `steps = true`.
- Clips on top: `scene.play(hero, "Breathe", part: "chest", adds: true)` adds what the clip changes to all others; `scene.gaze(hero, place, 1.0, "chest")` aims with the upper body.
- Motion matching: `scene.steps(hero, speed)` in the place of `stride` looks 10 times in a second for the moment of all clips that fits best to the feet and to the way, also back and to the sides.
  `scene.stepping(hero)` names the clip. `examples/outfit` has all of this.
- What a clip does: `scene.play(hero, "Dodge", once: true, travels: true)` keeps the figure over its node, and `scene.moved(hero)` is the way that the clip went in this turn, for
  `scene.move_by` or a walker (it turns nothing). `scene.stepped(hero)` is true when a foot comes to the ground. `scene.mark(hero, "Slice", "hit", 0.4)` in `start` names a moment, and
  `scene.marked(hero, "hit")` is true when the clip comes to it. `examples/trek` has all of this.
- Loose parts: `scene.sway(hero, "Cape1", clear: [("chest", 0.2)])` lets a limb and all that hangs on it swing, in each turn after the lines above. A `Sway` has `stiff`, `drag`, `heavy`,
  `widest`, `wind`. A cape without bones gets them with `tools/bit add hero.glb --loose Cape`.
- Faces: `scene.face(hero, "smile", 0.8, 0.3)` moves a shape of the model (shape key, morph target) softly over 0.3 seconds, on top of the clips; 0 takes it away. `scene.faces(hero)`
  has the names. A mouth that speaks sets it in every turn with 0 seconds.
- A character that falls together: `let doll = scene.fall(hero, mut me.space, speed: me.walker.speed)`, then in each turn `me.space.step(app.seconds)` and `scene.limp(doll, mut me.space)`. `blast: place, hard: 6.0` throws the limbs away from an explosion, each with a push of its own.
  `space.push(doll.part(app.scene, "head"), hard, at)` hits a limb. `me.walker.at = scene.rise(doll, mut me.space)` ends it, and the next clip takes over softly.
- Things that fall down and burn: the package `wreck`, see [wreck.md](wreck.md).
- Particles: `scene.particles(at: ..)` with the labels of `Particles` (`upright: true` keeps the top of a picture up, for flames), `scene.burst(node, 200)`, `scene.set_particles`, `scene.flying`. Pictures in the scene: `scene.sprite`, `scene.sprites`.
  `meets: .Ends`, `.Rests` or `.Bounces` lets them stop, lie or bounce where they come to the shapes of the scene, `then: node, then_count: 8` starts particles of another node where one ends, `shape: geometry` makes them
  leaves or shells with light and shadow, and `force: Force { at, reach, pull, turn }` (and `force_too`) pulls, pushes or whirls them. All of this works in every browser too. The way is known at the birth: shapes that move
  later do not count, shapes on bones and entities never do. `examples/forge` has all of it.
- A trail behind a sword, a rocket or a tyre: `scene.trail(sword, at: .{ y: 0.3 }, tip: .{ y: 1.1 }, life: 0.2, slowest: 3.0)`. Without `at` and `tip` it looks at the camera and is `width` wide; `length` ends it by metres.
  It fades and goes by itself when its node is removed. `scene.set_trail(trail, draws: false, ..)` ends it, `scene.trail_length` measures it.
- Levels from parts: `scene.another(node, at: ..)` is another one of a node with all that it carries. The package `build` has curves, extruded and turned outlines, shapes cut out of shapes, kits on a grid, and levels
  from Tiled and LDtk. Lamps, cameras and facts of a model from Blender: `scene.find`, `scene.fact(node, "team")`, `scene.with_fact`. See [building.md](building.md).
- Marks: `scene.decal(at: ..)` throws a picture on solid things, `scene.words("Hello", at: ..)` is text in the scene (`scene.set_words`), `scene.lines(lines)` keeps
  `Lines`. Lines, rings and areas that lie on hills and keep their width on the window: `plans.Marks` ([build tools](plans.md)). `scene.sketch` holds lines for one turn only: `app.scene.sketch.arrow(from, to)`, `ball`, `box`, `axes`, `path`. Use it to see what your code thinks.
- A node that nobody changes costs nothing, so 100,000 of them are fine; `tools/bit GAME report` names those that change ([how](drawing.md#now-things-that-rest-cost-nothing)).
- Rays: `scene.cast(ray)` finds the first node.
- Mistakes: `scene.trouble("no road to the town")` writes it once on the error output, also when each frame says it.

## app.input

The first gamepad is the seat 0; `seat: 1` and so on are for more players, up to 4.

- `input.way()` is where the player wants to go: W, A, S, D, the arrows, the left stick and the cross in one. x is right, y is forward (-z of the scene). It is for walking, while the key is down. For one step with each press ask `input.pressed(.Right)` or an action.
- What the player can do: `app.action("jump", "Jump", keys: [.Space], pad: [.South])` in `start`, then `input.did("jump")` (began now) and `input.does("jump")` (goes on). The window shows
  "Space Jump", or "A Jump" when the player has a gamepad, a click there does the same, and a phone gets a button for it. Without `pad` it takes the first button that is free. `mouse: [.Left]` is possible too.
  `app.hints(true, way: "Walk", at: .Bottom)` says where the hints stand and what `input.way()` does, `app.hints(false)` hides them and the buttons of a phone while a menu is open.
  Without words (`""`) an action has no hint. `input.bind("jump", keys: [.J])` gives it other keys, for example from the settings.
- Keys (`Key`): `input.held(.W)`, `input.pressed(.Space)`, `input.released(.Space)`, `input.axis(.A, .D)` is -1, 0 or 1.
- Mouse (`Button`): `input.mouse`, `input.moved`, `input.wheel`, `input.button(.Left)`, `input.clicked(.Left)`, `input.let_go(.Left)`. One finger is the left button, and two give `input.pinch`:
  `distance *= std.f32.exp(-app.input.pinch)` goes near as they part. `app.orbit` does this by itself.
- Gamepad (`PadButton` by its place, `Side`): `input.stick(.Right)`, `input.trigger(.Left)`, `input.pad_pressed(.Start)`, `input.pad_held`, `input.pad_released`,
  `input.pad_here()`. `app.rumble(0.5, 0.2, 0.1)` shakes it, or the phone when there is none.
- Tilt of a phone: `app.tilts()` in `start`, then `input.tilt()` is as `input.way()`: x to the right, y away from the player, at most 1 long. How the player holds the phone at that moment is level; call it again
  for another level, and `app.tilts(false)` ends it. `input.swung` is how far the phone turned since the last frame, in radians, to aim with it: `turn -= app.input.swung.x`. A computer has neither, so add the keys:
  `app.input.tilt().add(app.input.way())` (`examples/marble`). A test: `trial.tilt(1.0, 0.0, 2.0)`.
- The system round the game: `app.open_page("https://example.org")`, `app.share("I won", true)` (words, and with `true` the picture), `app.ask_review()`,
  `app.remind("mill", "The mill is full", "Fetch the flour", 3600.0)` (a notification after so many seconds) and `app.forget_reminder("mill")`. See [platforms.md](platforms.md#what-a-phone-does-for-a-game).
- Phones: `app.action` puts its buttons there by itself and hides the names of the keys, and `app.hints(true, way: "Walk")` adds a stick; a game with a pause menu and no action has one by itself. `app.fingers()` tells a game that has other words about keys. By hand: `app.touch([(.South, "Jump")])` in `start` puts a stick and these buttons on the page or in a phone app. They act as the gamepad of the seat 0, and other fingers stay the mouse. None covers another one on any phone, up to 6 for the right thumb, and a finger that begins on them or close beside them never reaches the game below. So ask `app.fingers()` when an action aims with the mouse, and take the way of the stick (`examples/underbough`). `.Start` and `.Back` are small and above, for a pause or another view, and `.Left` and `.Right` lie under the left thumb. Call it again when the screen changes: `app.touch([], false)` takes all away for a menu.
- The cross and the lower button work the menus while a control has the focus. A key or a button that a menu took does not reach the game.
- Cameras that know all of this: one call in `start` and nothing in `turn`. `app.orbit()` turns round a place (labels of `Orbit`: `target`, `distance`, `turn`, `lift`, `drift`), `app.walk()`
  is first person, and `app.survey()` looks down on a town or a field (labels of `Survey`: `target`, `distance`, `nearest`, `farthest`, `low`, `high`, `home`, `reach`, `edge`, `pull`). `app.look_to(place, 20.0)` glides there,
  `app.look_after(node)` stays with somebody until the player moves the camera. Over hills keep a `Survey` in the game: `me.eye.update(mut app, ground)`, see `examples/knoll`. `app.hold_camera()` gives the camera back to the game. For a walk that walls stop: `Walk.step` with a `bump.Walker`, see `examples/walk`.
- A camera that follows somebody, stays before walls and holds two players: `bloodbit.Follow`. A split screen, a small map, a screen in the world, a thing in a menu, mirrors and portals:
  `scene.split`, `inset`, `film`, `mirror`, `portal`. A soft change and a shake: `scene.look_through(camera, 0.8)`, `scene.shake(camera, 0.6)`. See [cameras.md](cameras.md).

## Menus

- One line: `app.label("Score")` (at 16, 12), `app.button("Again", 16.0, 40.0)`, `app.say(label, "3")`, `app.clicked(button)`.
- More: `app.menu` (`Menu`). `menu.panel(.TopRight)` at a `Corner` (`menu.anchor(panel, .Bottom)` moves it, for example when a phone turns; `menu.columns(grid, 1)` does the same for a grid), in it `menu.row`, `menu.column`, `menu.grid`, then `menu.label`, `menu.button`, `menu.check`,
  `menu.slider`, `menu.bar` (with a colour), `menu.field`, `menu.picture` (a file), `menu.image` (from `Pixels`; `menu.repaint` changes it). Ask with `menu.clicked`, `menu.changed`, `menu.value`, `menu.on`, `menu.words`, `menu.sent`.
- Look: `menu.style(bloodbit.Style { box: 0x2f1d12, mark: 0xe9a13b, font: "assets/pirata.ttf" })` for all menus, or for one panel. Charts (`menu.chart`, `menu.plot`), values over time (`bloodbit.History`) and large tables (`menu.table`, `menu.fill`) are there too. More to all of this: [menus.md](menus.md).
- More parts: `menu.list(panel, 300.0, 250.0)` scrolls, `menu.text(panel, words, 330.0)` breaks lines, earlier in a narrower window, `menu.drawing` and `menu.draw` show shapes (`Stroke`), `app.sign(node, 2.0)` is a column over a node.
- Movement: `menu.open(panel, .Left)`, `menu.close(panel, .Left)`, `menu.tween(label, .Count(250.0), seconds: 0.6)`, also `.Fill`, `.Fade`, `.Slide`.
- Abilities, effects that last, bags, loot and recipes as a text file: `rules.read(mut app, "laws")`, `laws.use_on(mut hero, mut wolf, "strike")`, `hero.why("speed")`: [rules.md](rules.md), `examples/duel`.
- Sharp 2D: `drawn.board(mut app)` in `start`, then in each turn `board.on(layer, pace)`, `board.art(art, at)`, `board.disc`, `board.lamp`, `board.puppet` and `board.show(mut app)`: [drawn.md](drawn.md), `examples/stroll`.
  Many equal things without entities: fill a `Sheet` with `sheet.put(stamp, at: ..)` or `sheet.lay`, then `app.lay(mut sheet)` in each turn. Keep the sheet in a field of the game: a new sheet is a new group of things, and the old one stays.
- Talks, choices and quests from a text file: `talk.open(mut app, "town")` in `start`, `call.part(mut me.talk, mut app)` in `fn parts` ([packages](packages.md)), or `me.talk.turn(mut app)` in `turn`, `me.talk.begin(mut app, "gate")`: [story.md](story.md), `examples/tale`. Styles in words: `"[b]bold[/] [#fc4]gold[/]"`.
- Icons in words: `menu.icon("coin", "assets/coin.png")`, then `"12 [coin]"`. Arabic and Hebrew work at once, Chinese after `menu.letters_from("assets/noto.ttf")`.
- Words in many languages from a file: `app.languages("words")`, `app.tell(label, "count", [("found", "3")])`, `app.word(name)`, `app.speak("de")`. Words for a sound: `app.subtitle(bark, "[A dog barks]")`.
  Words for a screen reader: `app.announce(words)`. See [people.md](people.md).
- Ready: `app.pause_menu()` (go on, settings with sound, picture, language, size of words, subtitles and keys, start again, quit), `app.settings(panel)`, a check box of the game in them with `app.option("rain", "Rain")` and `app.chosen("rain")`, `menu.bag(panel, 6, 24)` with `menu.give`, `menu.take`, `menu.goods`, `menu.lay`,
  `app.map(panel, hero, 170.0)` with `app.map_mark` and `app.map_ground`, and arrows to what the camera does not see with `app.point_to(enemy, hero)`.

- Frames a second: `app.show_frames()` in `start`, or `BLOODBIT_METER=1`, shows them in the lower right corner of the window, on a phone where no thumb lies, with a link `debug` (or F3) to the shortest, mean and longest frame, the work of the processor and
  the card, the draws and the triangles. `if app.debugs() { app.debug("Enemies", "12") }` adds a line of the game while the panel is open. All examples have it. For a finished game it is off.

## Sound

- `let hit = app.sound("hit.ogg")` in `start`, `app.play(hit)` later. `Playback` has volume, pitch, a place or a node, repeats.
- `app.play` gives a `Voice`: `app.sounds.stop(voice)`, `app.sounds.pause(voice, true)`, `app.sounds.playing(voice)`, `app.sounds.change(voice, how)`.
- `app.sounds.group(0.5)` is a `Group` for music or steps, with `app.sounds.set_volume` and `app.sounds.set_effects`. `app.sounds.make(numbers)` makes a sound from code.
- Music in layers that follows the game on the bar (`app.music`, `app.layer`, `app.beat`), one of several sounds (`bloodbit.variants`), walls (`app.muffle`), echo (`app.sounds.zone`), quiet music while somebody speaks (`app.sounds.hush`): [sound.md](sound.md), `examples/hark`.
- A sound that the game makes while it plays: `app.sounds.live(numbers)` in each turn, as many as `app.sounds.wanted(app.seconds)` says.

## Chance and noise

- `app.chance.single()` is a number from 0 up to 1, `app.chance.within(1, 7)` a whole one from 1 to 6. `tools/bit` and tests give the same numbers each time.
- `(geo.Noise { seed, wide: 40.0, layers: 4 }).flat(x, z)` is soft noise from 0 to 1 for hills, `.deep(place)` for caves and clouds. `wide` is the distance over which it changes; each further
  layer is half as wide and counts half. For lands of blocks take `.flat_block(x, y)` and `.deep_block(x, y, z)`: they count in whole numbers and stay exact far from the middle.
- `geo.chance_at(x, y, z, seed)` is a number that belongs to a square or a block, for trees and stones. All of them give the same numbers on all systems, so a saved game needs only the seed and what
  the player changed. See [`examples/tarn/land.blood`](../examples/tarn/land.blood).

## Tests of the rules

`bloodbit.trial<Coins>()` starts a game without a window and a graphics card, for `blood test`: ten minutes of a small game take about half a second. A `Trial` has
the fields `game` and `app`. `trial.wait(1.0)` plays on, `trial.hold(.Right, 1.2)` and `trial.press(.Space)` are keys (`press` is one turn with the key and one more that lets it go, the step `press` of `tools/bit` has only one turn), `trial.hold_all([.Shift, .W], 1.0)` are several keys at once, `trial.down(.Right)` and `trial.up(.Right)` keep a key over several calls, `trial.act("jump")` is an action, also one of the mouse, `trial.click(x, y)` is the mouse, `trial.fingers()` gives the player a phone. See
[`examples/coins/coins_tests.blood`](../examples/coins/coins_tests.blood). A function of a test that plays needs `{ std.sys.Host, std.tasks.Tasks }`, and the test provides `{ std.sys.Host, std.tasks.PoolTasks }`. For pictures, the state as text and the time of a frame use `tools/bit`, and
`tools/bit GAME check` looks for clips that carry a body away from its node, flicker, jumps, broken menus, actions that no hint explains, missing words of a language, words and things that some people cannot see, and late frames.

**Promises** are rules that hold after each turn. The game says them once, and `tools/bit`, tapes and `trial` ask for them after each turn:

```blood
fn promises(me: Coins, app: bloodbit.App, mut told: bloodbit.Promises) {
    told.between("the ball stays between the walls", app.scene.position(me.ball).x, -7.5, 7.5)
    told.rises("coins found in one round", me.found.to_f32(), me.began)
    told.holds("a coin is on the ground or gone", me.height >= 0.0, [me.height])
}
```

- `rises` and `falls` compare with the turn before. The last number names the round: when it changes, the value may begin again. It also may after `app.start_again()`.
- `tools/bit` stops in the turn that breaks one: `broken promise in turn 64 (1.067 s): the ball stays between the walls: 7.5776386 is not in 0.0 to 7.5`. The game stands there, so `look`
  shows it, and the next call goes on. This also happens when changed code plays the old input again. Each rule is told once until the game starts again.
- A `Trial` ends the test. With `trial.forgiving = true` it goes on, and `trial.promises.broken` has the rules that broke. To try a state, write it into the fields first: `trial.game.found = 11`.
- The program that a player gets never asks, and the rules are not in it.

**The same state everywhere.** `app.scene.state()` is a number for where all nodes are, how they are turned, and their colours: two computers that play the same game compare it. Cameras are
not in it, because they follow the shape of the window; `state(true)` has them. `tools/bit state coins` plays the built game for 10,000 turns, with keys of its actions by chance, and says where
the state on the page `dist/coins-web` first differs. The CI does it with `coins`, `tower` and `puck` on Linux, Windows, macOS and in a browser. Use `bloodbit.sin` and `cos`, not those of `std`: these can differ in the last bit.

**Bots** play many short sessions on all threads, without a window: `tools/bit coins bots 1000 for 60`. A game needs no code for them. They use its actions, the arrow keys, some
common keys and the mouse.

```
500 sessions, 1782841 turns in 2.4 s, 742850 in a second
by chance 24 of 500 won, the middle one after 50.7 s, the fastest after 26.1 s
the shortest that wins: `load bots-won`, 26.1 s
```

- A fault is a broken promise, a wrong use of the engine, a crash or a turn that never ends. Each comes with the shortest tape that shows it: `load bots-1`, or `load crash`.
- A goal tells them more: `told.goal(me.found == COINS, (COINS - me.found).to_f32())` in `promises`, with how much is missing. The first half of the sessions plays by chance alone and shows
  how hard the game is for somebody who does not know it. When nobody won, the other half goes on from the best moments. `load bots-near` is the best one when still nobody won: look there for a gate
  that never opens. It is no proof that nobody can win.
- `load bots-still` is a session in which the scene stopped to move for 10 s.
- `expect bots.won = 1` and `expect bots.faults = 0` after `bots` are limits in a test, see [`examples/coins/test.txt`](../examples/coins/test.txt).
- They play up to 60 s of your time. The same seed gives the same sessions when that is enough for all. For a large game use `tools/bit GAME fast bots 100 for 20`.

## Before an expensive demo

`app.menu.native_warning(words)` returns a panel and a start button in a native window. Wait for the click and remove the panel before doing the work.
It returns `.None` in hidden runs and on the web. For the web, [head.html](../examples/relight/web/head.html) sets a `bloodbit-warning` meta tag.
Players can skip the demo, cap the longer side at 800 pixels or choose full resolution before the game loads.
