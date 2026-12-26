# Roadmap

The conditions for version 1.0 are in [release.md](release.md).

**The rule of the design: agents make games with this engine, and agents work on the engine. It has no editor and no tool
windows. What counts is how fast an agent sees the result of a change, as text and as a picture.** Labels, buttons and menus for the
players of a game stay possible, but they are not a focus.

**Each game decides where it runs, not the engine.** The engine has all options, for native programs and for the web, and says what each one costs:

- A game for both gets the best picture that each system can show, and its code stays the same.
- A game can say that it needs something, such as ray tracing. Then it may build its rules on it. The web build, or the start on a card that cannot do it, ends with a clear text.
- The limits of the web never stop a feature for native programs, and a native feature never breaks the web.
- `tools/bit` tells an agent before the choice which features of a game are missing or simpler on which system.

The second and the last point are open work.

**The core comes before optional packages.** The core is what each game has: `bloodbit` and the packages below it, such as `render`, `bump`, `ways` and `sound`. An optional package is one that only
some games name, and the core never names it ([packages.md](packages.md)). Each issue has a label that says where its work goes: [`core`](https://github.com/anything-that-has-blood/bloodbit/issues?q=is%3Aopen+label%3Acore),
[`optional package`](https://github.com/anything-that-has-blood/bloodbit/issues?q=is%3Aopen+label%3A%22optional+package%22), [`tools`](https://github.com/anything-that-has-blood/bloodbit/issues?q=is%3Aopen+label%3Atools) or [`example`](https://github.com/anything-that-has-blood/bloodbit/issues?q=is%3Aopen+label%3Aexample). When a package needs something from the core, its issue has both.

The order of the work:

1. Faults that hide other faults: the CI stops on Linux before its last tests ([#131](https://github.com/anything-that-has-blood/bloodbit/issues/131)), and the ready `bloodbit-read` is missing ([#132](https://github.com/anything-that-has-blood/bloodbit/issues/132)).
2. "Made for agents", because it makes all other work faster.
3. The core that much other work builds on: exact places as `f64`, as decided ([#41](https://github.com/anything-that-has-blood/bloodbit/issues/41)), work on all threads ([#78](https://github.com/anything-that-has-blood/bloodbit/issues/78)), more content than memory ([#89](https://github.com/anything-that-has-blood/bloodbit/issues/89)).
4. Phones, as far as they need no true phone: the world is missing in the simulator of iOS 26 ([#130](https://github.com/anything-that-has-blood/bloodbit/issues/130)). Then the simulator tries the keyboard ([#93](https://github.com/anything-that-has-blood/bloodbit/issues/93)), a report after a crash ([#95](https://github.com/anything-that-has-blood/bloodbit/issues/95)) and `pocket` ([#97](https://github.com/anything-that-has-blood/bloodbit/issues/97)).
5. The rest of the core, in the lists below and in the large goals. Time and difficulty are no reason to leave a large goal out.
6. Optional packages and the large examples, when a game needs them. Terraforming ([#76](https://github.com/anything-that-has-blood/bloodbit/issues/76)) and vehicles ([#72](https://github.com/anything-that-has-blood/bloodbit/issues/72)) come first, because others build on them.

Measured against [Shallot](https://github.com/dylanebert/shallot) (small) and [three.js](https://threejs.org) (complete).
This page lists only open work below the table "Have". A finished thing moves into that table, in the same commit.
"Have" means: with an example that ran and a picture that somebody looked at.

## Have

| Feature | Like in three.js | Where |
| --- | --- | --- |
| A whole third-person game: rockets, ragdolls, gems, levels, weapons to choose | Animated glTF models, particles and lights | [temple](../examples/temple/temple.blood) |
| Camera framing on narrow screens and pinch zoom | Camera distance and orthographic size | `Lens.fit`, `Orbit.fit`, [lane](../examples/lane/lane.blood), [wheel](../examples/wheel/wheel.blood) |
| Box, sphere, plane, quad, cylinder, cone, torus, capsule | `BoxGeometry` and others | `bloodbit.box` ... |
| Own meshes | `BufferGeometry` | `bloodbit.mesh`, `Mesh.corner`, `Mesh.triangle` |
| Physically based material with textures, normal maps, emission | `MeshStandardMaterial` | `Standard` |
| Unlit, clear and cut out materials | `MeshBasicMaterial`, `transparent`, `alphaTest` | `Standard` |
| Own shaders | `ShaderMaterial` | `Scene.shader` |
| GPU sampling of 256 point lights, screen-space shadows, temporal reuse and filtering on Vulkan and WebGPU | — | [relight](../examples/relight/relight.blood), `Scene.sampled_lights` |
| CPU stills with reservoir sampling of point lights, ray shadows and a variance-guided spatial filter | — | [direct](../examples/direct/direct.blood), `Scene.direct`, `Direct.pixels` |
| Rays with one tree for each mesh and one over the copies, so that moving things are cheap, and light that follows things and the camera from picture to picture | — | [rays](../examples/rays/rays.blood), key 3 |
| Rays that read pictures: colours, bumps, roughness, glow, holes, see-through parts, and a picture of the sky | — | [rays](../examples/rays/rays.blood), the wall, the floor and the lattice |
| Shine on all surfaces and lamps on rough metal with rays, as bright as without rays | — | [rays](../examples/rays/rays.blood), the ball, the floor and the lattice |
| Models with bones and shapes in rays, moved by the card, with their tree fitted again (or built again for ray queries) | — | [rays](../examples/rays/rays.blood), key 4 |
| Native Vulkan ray queries through NRI with automatic fallback to shader traversal | — | [rays](../examples/rays/rays.blood), `BLOODBIT_SOFTWARE_RAYS=1` forces the fallback |
| GPU path tracing on Vulkan and WebGPU with off-screen shadows, reflections, glass, diffuse bounces and progressive filtering | — | [rays](../examples/rays/rays.blood), `Scene.ray_tracing` |
| Directional, point, spot and ambient light, sky light | `DirectionalLight` ... `HemisphereLight` | `Light`, `Sky` |
| Shadows for directional, point and spot lights | `castShadow` | `Light.shadow` |
| Shadows of the sun in up to four steps, sharp near and far at once | `CSM` | by itself, `Light.steps`, `Light.reach` |
| Memory that comes back, shapes that change | `dispose`, `BufferAttribute.needsUpdate` | `Scene.free_geometry`, `free_material`, `free_texture`, `reshape` |
| Corners of a mesh once in main memory, not twice, and free memory goes back to the system after many meshes | (none) | `Stage.unload`, by itself |
| Corners of 36 bytes in place of 60, for each mesh without a second uv and custom numbers, and for voxels | (none) | `Mesh.squeeze`, by itself; `stage.Form` |
| Scene tree | `Object3D`, `Group` | `Scene` |
| Many copies in one draw | `InstancedMesh` | by itself for the same geometry and material |
| Entities in tight arrays, with rules on all threads | (none) | `ecs`, `bloodbit.Crowd`, [docs/ecs.md](ecs.md) |
| Work of a game on all threads: many jobs at once, those for this picture first, one after another, long ones in parts, the same result with each number of threads; poses and bones of figures too; `report` tells who did what | (none) | `app.beside`, `Game.worked`, [docs/jobs.md](jobs.md), `examples/town` |
| Perspective and flat cameras | `PerspectiveCamera`, `OrthographicCamera` | `Lens` |
| Orbit and first-person controls | `OrbitControls`, `PointerLockControls` | `Orbit`, `Walk` |
| Picking, with a tree for large meshes | `Raycaster`, (three-mesh-bvh) | `App.pick`, `Scene.cast` |
| Bodies, line and shape casts, touches | (Rapier) | `bump.Space`, `Scene.body`, [docs/bump.md](bump.md) |
| Bodies with weight, friction, joints with motors, breaking, sleep | (Rapier) | `Space.step`, `hinge`, `pin`, `weld`, `rope` |
| A character that walks, climbs steps and slides along walls | (Rapier) | `bump.Walker`, `Walk.step` |
| Large lands: a map of heights with levels of detail, four paints, a body, digging | (none) | `land.Land`, `Space.land`, [docs/land.md](land.md), `examples/alps` |
| Ways round walls, over stairs and bridges, for one walker or for thousands | (recast-navigation) | `ways.Map`, `Flow`, `Crowd`, [docs/ways.md](ways.md), `examples/town` |
| Tweens | (Tween.js) | `Scene.tween` |
| Tone mapping (neutral, filmic), exposure, 4 samples for each pixel | `toneMapping` | `Scene.tone`, `Scene.exposure` |
| Motion of each pixel, motion blur, views of depth, normals, motion and light | `motionBlur`, `velocity` | `Scene.motion_blur`, `Scene.view` |
| Soft edges in the finished picture (SMAA) | `SMAAPass` | `app.menu.ui.screen.smooth`, `examples/shore` |
| Colour tables from code, `.cube` files and pictures, with a strength | `LUTPass`, `LUTCubeLoader` | `Scene.grade`, `Scene.table`, `App.table`, `examples/shore` |
| Looks that read the depth and the light of the screen: water with foam, mist without an edge | `Water`, `DepthTexture` | `Scene.shader`, `examples/shore` |
| Fog, near and high, with the glow of the sun and its beams | `Fog`, `FogExp2` | `Scene.fog`, `Fog.beams` |
| The scene or an HDR panorama in metal and glass, and as light on all things | `PMREMGenerator`, `CubeCamera`, `RGBELoader` | `Scene.surroundings`, `Sky.picture` |
| Bloom | `UnrealBloomPass` | `Scene.bloom` |
| A camera that focuses, an eye that adapts, shadows where things touch | `BokehPass`, `AdaptiveToneMappingPass`, none | `Scene.focus`, `Scene.adaptation`, `Scene.contacts`; [studio](../examples/studio/studio.blood) |
| Lacquer, cloth, drawn light in steps, lines round things | `MeshPhysicalMaterial`, `MeshToonMaterial`, `OutlinePass` | `Standard.coat`, `sheen`, `toon`, `Scene.outline` |
| Ambient occlusion (GTAO), only on the light of the sky | `GTAOPass` | `Scene.occlusion` |
| Particles that the card moves; soft before things, with a sheet of pictures | none | `Scene.particles`, `burst` |
| Particles that end, lie or bounce where they meet the scene, start others, are shapes, and are pulled or whirled; trails behind blades and rockets | none | `Particles.meets`, `then`, `shape`, `force`, `Scene.trail`; [forge](../examples/forge/forge.blood) |
| Sprites, free or upright, many in one draw | `Sprite` | `Scene.sprite`, `Scene.sprites` |
| Decals: pictures on what is there, with light and shadow | `DecalGeometry` | `Scene.decal`, `Scene.decals` |
| Words in the world, with a rim, also through walls | (`troika-three-text`) | `Scene.words` |
| Lines with a width; lines for one turn that show what a game thinks | `Line2`, `BoxHelper`, `ArrowHelper` | `Scene.lines`, `Scene.sketch` |
| Sound: Ogg Vorbis and WAV, from a node or everywhere, groups with volume and effects, sounds made from numbers | `Audio`, `PositionalAudio`, `AudioListener` | `App.sound`, `App.play`, `Sounds` |
| Fewer triangles for large meshes that are small in the picture | `LOD` | by itself |
| Many copies: the card draws only those in the picture and in each shadow, each as fine as it must be | (none) | by itself, [docs/drawing.md](drawing.md) |
| Things that rest cost nothing: only nodes that changed are looked at and sent to the card. 100,000 boxes take 0.07 ms of the processor, and rays find their way through them in 0.003 ms | `matrixAutoUpdate = false` by hand | by itself, [dominoes](../examples/dominoes/dominoes.blood), [docs/drawing.md](drawing.md) |
| What stands behind something is not drawn | (none) | by itself, [docs/drawing.md](drawing.md) |
| Fewer pixels, made as large as the window: from one picture (FSR 1), from many, or by a network (DLSS, Linux with an RTX card, a developer adds it) | FSR 2, DLSS | `app.menu.ui.screen.sharpness`, `.growth`, `wheel`, [docs/drawing.md](drawing.md) |
| A limit for frames, fewer pixels when the phone is hot, few frames for a picture that stands still; only the emulator tried it | Adaptive Performance (Unity) | `app.menu.ui.screen.most_frames`, `.heat`, [docs/platforms.md](platforms.md#heat-and-battery) |
| Packed pictures in one form for computers and phones: BC3 becomes ASTC while the game loads | KTX2 with Basis | by itself, [docs/assets.md](assets.md#pictures-on-a-phone) |
| Meshes with millions of triangles: each part is as fine as its place in the picture needs | (none) | by itself, `rocks`, [docs/drawing.md](drawing.md) |
| Chance that repeats in a run without a window | `MathUtils.seededRandom` | `App.chance` |
| Worlds of voxels, hits that break them, loose parts that fall, files of MagicaVoxel, meshes as voxels (optional) | none | package `voxel`, [docs/voxel.md](voxel.md) |
| A whole game of blocks in a land that is made while the player walks: dig, build, make tools, trees that fall, day and night, lakes, caves (4096 x 4096 blocks) | (none) | [tarn](../examples/tarn/tarn.blood), `World.wear` |
| Games of pixels: sprites and maps from text, from picture files and from rules, words, light, walls that stop it, dust, a picture that follows and takes the shape of the window or the phone (optional) | (Phaser) | package `pixel`, [docs/pixel.md](pixel.md) |
| Physics in two dimensions: weight, joints with motors, belts, platforms with one way, casts, who sees whom, ways round walls, water that flows and carries, a hero that runs, jumps, swims and climbs (optional) | (Rapier 2D) | package `flat`, [docs/pixel.md](pixel.md) |
| A land in two dimensions to dig and build in: a map of numbers whose bodies follow each change (`flat.Land`), slopes, water, trees that fall, wagons, day and night, a test yard | (none) | [underbough](../examples/underbough/underbough.blood), [docs/pixel.md](pixel.md) |
| Soft light in two dimensions (radiance cascades): lamps with a size, shapes that shine, a sun, a sky, haze, walls that give their colour on (optional) | (none) | `Screen.radiance`, `Screen.sun`, `Screen.haze`, [glow](../examples/glow/glow.blood), [docs/pixel.md](pixel.md#soft-light) |
| The look and sound of old computers: a world in 256 colours, drawn figures with a dark line, tunes and motors (optional) | none | package `retro`, [docs/retro.md](retro.md) |
| Sound that the game makes while it plays | `AudioWorklet` | `Sounds.live` |
| Feel in numbers: turns from a key to an answer, speed and stop, the curve of a jump, presses too early and too late, when the camera loses the player, hits without a sound or a movement; each value can be a limit in a test | (none) | `tools/bit GAME feel`, [judge.md](judge.md), [court](../examples/court/test.txt) |
| Ears: what clips, what covers what, what begins too late, which change and which action has no sound, a picture of the loudness; limits in a test | (none) | `tools/bit GAME hear all`, [judge.md](judge.md#ears-what-a-player-heard), [coins](../examples/coins/test.txt) |
| Places in words: a thing on another one, beside it or down on the ground, places by chance with a distance; what floats, sticks, has a strange size or cannot be reached; the level as letters | (none) | `Scene.put_on`, `Scene.put_beside`, `bloodbit.spots`, `tools/bit GAME places`, [judge.md](judge.md#places-what-floats-sticks-or-cannot-be-reached), [lane](../examples/lane/lane.blood) |
| Time as a tree: back to the first turn where something is true, the line that wrote a value last, several ways from one moment side by side, and what new code changes in all saved tapes | (none) | `tools/bit GAME when`, `who`, `fork`, `tapes`, [judge.md](judge.md#time-back-to-the-cause-several-ways-old-tapes), [coins](../examples/coins/test.txt) |
| Ready to take: versions with a list of changes, NRI, SDL and `tools/bit` ready made for three systems, and one command that brings a game to a newer engine and names the changed calls in its code | (npm) | [release 0.1.0](https://github.com/anything-that-has-blood/bloodbit/releases/tag/v0.1.0), `tools/bit update`, `sh tools/release.sh`, [changes.md](changes.md) |
| Sound that reacts: music in layers that changes on the bar, variants, walls that muffle, places with an echo or a sound of their own, quiet music while somebody speaks, Doppler; `tools/bit GAME hear` tells what sounds | (other libraries) | [hark](../examples/hark/hark.blood), [sound.md](sound.md) |
| Files of a game's own | `FileLoader` | `App.bytes` |
| Models, pictures and shapes from code that come while the game runs: other threads read, build and get the shaders ready, the card gets 4 MB in each frame. 1.28 million triangles: the slowest frame has 9 ms, and 814 ms when the turn itself builds them (RTX 3070, release build) | `Loader`, `compileAsync` | `App.model` and the others in `turn`, `App.grow`, `App.loading`, `App.ready`, `examples/arrive` |
| Menus: panels, columns, rows, grids, sliders, checks, fields, bars, pictures | (HTML) | `App.menu` |
| Menus with a look of their own, lists that scroll, signs over things, movement, icons in words, Arabic and Chinese, shapes, bags, a small map, arrows to what is out of sight, a pause menu with settings | (HTML) | [bazaar](../examples/bazaar/bazaar.blood), [docs/menus.md](menus.md) |
| Labels and buttons | (HTML) | `App.label`, `App.button` |
| Shaders ready made with a finished game | | `tools/bit pack` |
| Short games: 15 examples have 45 % fewer characters than the same ones in three.js | (none) | [docs/sizes.md](sizes.md) |
| Two pages for the two kinds of work, a game and the engine, and an answer to "how do I make ..." with the part, its page and its example | (none) | [games.md](games.md), [engine.md](engine.md), `tools/bit how`, [tasks.md](tasks.md) |
| Recipes: five small whole games to begin with, with tests and notes | (none) | `sh tools/new.sh ../my-game shooter`, [games.md](games.md#recipes) |
| One command for agents: build, new code in an open game, steps, small pictures, the scene as text, tests with steps | (none) | `tools/bit` |
| Tests of the rules without a window and a graphics card, about 1,000 times faster than the clock | (none) | `bloodbit.trial` |
| What is slow, as text: each part of a frame, who costs it, slow frames, two runs compared, a profile by function | `stats.js`, `renderer.info` | `tools/bit GAME report`, `without`, `profile` |
| Frames a second in a corner of each example, and behind `debug` the longest and shortest frame, the processor, the card, draws and triangles | `stats.js` | `BLOODBIT_METER=1` |
| What one picture does not show: flicker, jumps, menus that are cut or covered in five windows, late frames, clips that carry a body away from its node, a bad end | (none) | `tools/bit GAME check`, `checks/faulty` |
| A wrong use of the engine is told once, with the name of the thing and the repair: a removed node, a freed texture, a number that is none, a wrong name of an action, a clip or a uniform, no camera | (warnings of Three.js) | `packages/bloodbit/faults.blood` |
| Files that are damaged, a window that changes all the time, a lost card with words and a code of its own | (none) | `tools/broken.sh`, `tools/shake.sh` |
| One function with its callers and what it calls; the outline of a file; answers in pages | (editor) | `tools/bit code NAME` |
| The whole API as one short page, checked against the code | (web pages) | [docs/api.md](api.md), `tools/bit api WORD` |
| Rules that must hold after each turn, said once by the game; the command stops in the turn that breaks one, with the values. A finished game contains none of it | (none) | `fn promises`, `tools/bit`, `bloodbit.trial`, `examples/coins` |
| Bots that play hundreds of sessions on all threads: crashes, turns that never end, broken rules, whether the game can be won and after how long; each finding as a tape | (none) | `tools/bit GAME bots`, `examples/coins` |
| Soft noise on a plane and in space, with a seed and layers, the same numbers on all systems | `SimplexNoise`, `ImprovedNoise` | `geo.Noise`, `geo.chance_at`, `examples/tarn`, `examples/underbough` |
| Two to eight computers in one game that send only what the players press: turns are played again when a message comes late, lost messages do no harm, and the states are compared | (none) | `peers` with [puck](../examples/puck/puck.blood), `tools/bit state`, [docs/peers.md](peers.md) |
| A camera high over a town: keys, wheel towards the mouse, a hand that pulls the ground, one and two fingers, a gamepad; it glides to a place and stays with somebody. Characters that go over a path by one call, look ahead, move their feet and say when they are there | MapControls | `app.survey`, `look_to`, `look_after`, `scene.go`, `arrived`, in `errands`, `knoll` and `flyover` |
| A program or a page round the game that says what happens in it and hears what the player does: lines of text in and out, on the tape like keys | (none) | `app.messages`, `app.post`, `BLOODBIT_MESSAGES`, `examples/errands`, [docs/messages.md](messages.md) |
| Levels that give back all that they made, timers, signals between things that do not know each other, slow motion for all or for some | (own code) | `app.go_to`, `app.timer`, `app.send`, `app.speed`, `scene.pace`, `examples/gates` |
| Words in many languages from a file, with the forms of words for numbers; a change while the game runs; larger words, subtitles with an arrow to the side of the sound, buttons of the gamepad in the settings; a check for missing words, words that do not fit, pale words and colours that some eyes cannot tell apart; a screen reader in the browser | (own code) | `app.languages`, `app.tell`, `app.subtitle`, `tools/bit GAME check words colours`, `examples/coins`, [people.md](people.md) |
| The program that reads files of other tools comes ready for Linux, Windows and macOS, with a checksum in the repository; no C++ compiler for `tools/bit add` | | `tools/reader.sh`, `tools/reader/ready.txt`, [assets.md](assets.md) |
| More than one view in a frame: split screen, a small map, what a camera sees as a texture for materials and menus, mirrors and portals; cameras that follow, look ahead, stay before walls, hold more players, shake and change softly | `setViewport`, `Reflector`, `WebGLRenderTarget` | `Scene.split`, `inset`, `film`, `mirror`, `portal`, `bloodbit.Follow`, `examples/tag`, [cameras.md](cameras.md) |
| Levels from parts: curves for roads, fences and things that move along them; extruded and turned outlines; shapes cut out of shapes; kits on a grid from a plan in letters; copies of things, kinds that are like others; lamps, cameras and facts from Blender; levels from Tiled and LDtk | `CatmullRomCurve3`, `ExtrudeGeometry`, `LatheGeometry`, `TubeGeometry` | [building.md](building.md), [lane](../examples/lane/lane.blood) |
| Achievements, statistics, best scores and saves in the cloud of Steam, with a folder as a stand-in for tests; after a crash the player can send the tape, which plays the fault again; signed programs; upload to itch.io and Steam of only what changed | (none) | [docs/shipping.md](shipping.md), `App.award`, `Window.reports`, `tools/bit ship`, `examples/coins` |
| Things for money through the App Store and Google Play: prices, buy, restore, a sale that a crash cannot lose or count twice, with a folder as a stand-in for tests | (none) | `app.offers`, [things for money](shipping.md#things-for-money), `examples/bazaar` |
| A world as data: lasting names, saves of only the differences, places that sleep, values that change with the hours, events that wait for all who listen, layers of packs, and `tools/bit` says who changed what and when | none | the package `records`, [records](records.md), [homes](../examples/homes/homes.blood) |
| Orders as plain data: ask for the price and the reason first, do one or a whole row, undo and redo; a world in even steps on another thread, from a pause to 64 times as fast, with the same end at each speed; `tools/bit` asks, does and runs years as a table | none | the package `orders`, [orders](orders.md), [hamlet](../examples/hamlet/hamlet.blood), `app.beside` |
| Build tools: a plan half clear at the pointer that says what fits and why not, rows along a road, areas, free outlines, curves, copies, snap and turn, with a mouse, a gamepad or fingers; marks on the ground that keep their width; maps of values that add up or flow, in colours on the ground with a legend | none | the packages `plans` and `spread`, [build tools](plans.md), [knoll](../examples/knoll/knoll.blood) |
| A city builder: streets that a shader paints from one small picture of the tiles, zones that grow, power, demand and taxes, traffic, a day and a night with light in the windows of models from anywhere; meteors, earthquakes, tornados and fires that break its buildings | none | [mayor](../examples/mayor/mayor.blood) |
| Houses that fall down and burn: any model breaks at a plane that sinks, towers fall over, fire goes to the neighbours with flames, soot, smoke and light, and rubble stays | pieces with physics for each wall ([breach](../examples/breach/breach.blood) has them for blocks) | the package `wreck`, [falling and fire](wreck.md), [ember](../examples/ember/ember.blood), [mayor](../examples/mayor/mayor.blood) |
| People with a day, needs and a memory from one text file: work, tavern and sleep with exceptions for rain, patrols, chase and flight; near ones walk, 50,000 far ones cost nothing until their next change; witnesses, guards, groups that like or hate, things with an owner; three days at once; `why` for each person | none | the package `folk`, [people](folk.md), [thorp](../examples/thorp/thorp.blood) |
| Roads, rails and pipes as free curves on hills: junctions, bridges and tunnels, the price or the reason before the click, cut and filled land, undo; 200 cars for an hour without a jam that stays, lanes and lights; trains that never meet on a single line; flow through pipes; who waits and for what in words | no roundabouts, no slip roads, no level crossings | the package `roads`, [roads](roads.md), [flyover](../examples/flyover/flyover.blood) |
| Goods, stores and deliveries: recipes and places from one file, nothing promised twice, carriers of any kind, sums that always add up, and the reason why a place stands still, back to its beginning; charts with the values in words, values over time that stay small, tables with thousands of rows that sort and search | a carrier has one load at a time | the package `goods`, [goods](goods.md), `menu.chart`, `menu.table`, `History`, [loaf](../examples/loaf/loaf.blood) |
| Optional packages with one contract: work around a turn and in even steps, what they keep, words and checks for `tools/bit`, commands, filters over the picture; new ones and those of others with an exact commit | jsm addons | `tube` with [arcade](../examples/arcade/arcade.blood), `Game.parts`, `Part`, `Scene.filters`, `tools/bit package`; [packages](packages.md), [comic](../examples/comic/comic.blood) |
| Stories as text: talks with choices and conditions, quests, styles in a line, letters one by one, what was said before, skip, voices, other languages; a check that goes all ways and finds what nobody can reach | (none) | [docs/story.md](story.md), packages `story` and `talk`, `tools/bit story`, `examples/tale` |
| Sharp 2D: thousands of pictures in one draw, layers that go by at their own speed, atlases packed from a folder, bumps made from a drawing, lamps, shapes with smooth edges, figures made of limbs with clips as text (optional) | (other libraries) | [stroll](../examples/stroll/stroll.blood), [drawn.md](drawn.md) |
| Rules as data: abilities with cost, cooldown, reach and conditions, effects that last and stack, bags, things to wear, loot, recipes; a number says why it is what it is, and how far it can go (optional) | (none) | [duel](../examples/duel/duel.blood), [rules.md](rules.md) |
| The same input gives the same state: record, play again, jump, save and load | (none) | `tools/bit`, `BLOODBIT_TAPE` |
| A whole game as a text file that a person and an agent can change: nodes, shapes, materials, lamps, bodies. After loading, the bodies go on bit for bit | `ObjectLoader`, `toJSON` | `App.save_game`, `App.load_game`, [saving](saving.md), `examples/tower` |
| Actions with a key, a button of the gamepad, a button for fingers and a hint on the window, all in one line; `check` finds those that nothing explains | (own code) | `app.action`, `app.hints`, `tools/bit GAME do jump` |
| A stick and buttons for the thumbs on a phone, laid by the engine for each window so that none covers another one or lies under the notch, and kept apart from the fingers on the game | (own code) | `app.touch`, `packages/bloodbit/glass.blood` |
| A character that stands, walks, runs, jumps and falls by its speed; feet on steps and slopes, a head that looks, a hand that reaches | `CCDIKSolver`, own code | `scene.stride`, `scene.plant`, `scene.gaze`, `scene.reach`, `examples/trek` |
| Clips that move their figure over the ground, steps of the feet, moments of a clip with a name | (own code) | `scene.moved`, `scene.stepped`, `scene.mark`, `scene.marked`, `examples/trek` |
| Clips of one figure for another one, whatever the names of the bones, the size and the stand | (Mixamo, a website) | `tools/bit add run.fbx --onto hero`, [assets.md](assets.md), `examples/hero` |
| Clothes, helmets and coats that change on one skeleton; states as text that say why; clips on top of clips; motion matching | none | `scene.wear`, `State`, `Motions.turn`, `Act.adds`, `scene.steps`; [outfit](../examples/outfit/outfit.blood) |
| Capes, hair and tails that swing; a character that falls together and gets up again | (own code, a physics library) | `scene.sway`, `tools/bit add --loose Cape`, `scene.fall`, `scene.limp`, `scene.rise`, `examples/trek` |
| Faces that smile, blink and speak (shape keys, morph targets), by the game and by clips | (inside Three.js) | `scene.face`, `scene.faces`, `examples/faces` |
| A skeleton for a person or an animal that has none, from its shape alone, with four poses to look at | (Mixamo, a website) | `tools/bit add statue.glb --rig human`, [assets.md](assets.md), `examples/golem` |
| Content files: TOML into structs, limits, names of other entries, mistakes with file and line, new values in an open game | `JSON` and a schema library | `app.content`, `app.renew`, `docs/content.md`, `examples/golf` |

## Made for agents

What works is in the table above. Open:

- **What new agents found** ([newcomers.md](newcomers.md)). Faults first: two agents in one folder close each other's game ([#126](https://github.com/anything-that-has-blood/bloodbit/issues/126)), `check` misses panels that cover each other on a phone ([#128](https://github.com/anything-that-has-blood/bloodbit/issues/128)), bold letters touch ([#122](https://github.com/anything-that-has-blood/bloodbit/issues/122)).
  Then: bots that do not paint ([#123](https://github.com/anything-that-has-blood/bloodbit/issues/123)), the mouse and tapes in `Trial` ([#125](https://github.com/anything-that-has-blood/bloodbit/issues/125)), figures and steps without a key ([#124](https://github.com/anything-that-has-blood/bloodbit/issues/124)), a hint for Escape ([#127](https://github.com/anything-that-has-blood/bloodbit/issues/127)), a recipe with rooms ([#129](https://github.com/anything-that-has-blood/bloodbit/issues/129)).
- **Everything as text files**: scenes, materials, settings. No binary project files.
- **Limits in the checks**: the time from a changed line to a picture, the time to start, the time of a frame, memory.
- **Several values of a constant in the code** at once, as `values` does for a field.
- **More in `report` and `profile`**: memory for each kind, what each function allocates, a log with a filter.
- **`tools/bit` and the fields of a game**: `set` changes nodes but no field of the game, and `click` finds a button by its words but no field by its hint.
- **More views of a frame**: overdraw, wires, one pass alone. Messages of the Vulkan validation with the name of the node or shader. A RenderDoc capture on
  request, if RenderDoc is installed.
- **A clean end**: a checked program leaves its device open, because the validation would name each buffer that is still there. Free all before the end, then the validation can also find leaks.


**Judgement for agents.** Agents write code that compiles, but they do not know whether the game is good. These are tools beside the engine: no game must use them, a finished game
contains nothing of them, and the engine measures while the game sets the limits. The reasons and first steps are in [ideas.md](ideas.md). In this order:

1. **`fork` from a copy of the state**: it plays the input again for each way, which costs more the later the moment is.
2. **Players send tapes**: after a crash this works ([shipping.md](shipping.md#reports-after-a-crash)). Open: a key for a fault that is no crash.
3. **Bots that know more**: they go on from the best moment for a goal, not yet from states that nobody saw. Clumsy, normal and good bots would give a curve of how hard a game is.

## Assets from online platforms

`tools/bit search` and `tools/bit add` find an asset, download it, check it, repair it and write the form of the engine; [`docs/assets.md`](assets.md) has the
formats, the platforms with their terms, and what is repaired. Still missing:

1. **Clips for another animal**: `--onto` knows persons only.
2. **Poly Pizza**: its API needs a key, and a person must read its terms first.

## Windows without a computer with Windows

We have no computer with Windows, so [Wine](https://www.winehq.org) stands in for it: it starts the Windows program on Linux with the true card. Tried on 25 December 2026: the program of
the CI painted all 39 examples on an RTX 3070, and all pictures agree with `docs/pictures` ([platforms.md](platforms.md)). Open:

- **One command for it** ([#39](https://github.com/anything-that-has-blood/bloodbit/issues/39)): the CI keeps its `.exe` files for some days (a side branch did it for the trial), and the command gets them, plays all examples with Wine and compares the
  pictures. The pictures took about one minute.
- **A window, keys, sound and a gamepad with Wine.** Not tried: the hidden display of the trial could not show a Vulkan window of the Linux program either.
- What Wine cannot tell: faults of the Windows drivers of NVIDIA, AMD and Intel, and of Windows itself. The CI tests Windows itself with software drawing
  ([#29](https://github.com/anything-that-has-blood/bloodbit/issues/29)). Both together on one computer stay open until somebody with such a computer plays a game.

## More of it in Blood

The engine is written in Blood, but not all of it. In December 2026 `packages` has 37,700 lines of Blood, 5,600 of GLSL (shaders), 1,000 of JavaScript (the page of a browser) and 800 of C (calls to SDL
and NRI, and the profiler). The tools have 2,200 lines of C++ (`bloodbit-read`) and 900 of shell, PowerShell and Python. SDL, NRI, `glslang` and, for the web, naga come from others.

Less of that means fewer things to install, one language to read and repair, and the checks of Blood everywhere. A step counts only when nothing gets slower, all pictures stay the same,
and it works on all four systems. In this order, because the first ones cost little and help most:

1. **The tools of this repository**: `tools/bit` has `api`, `sizes`, `together`, `compare`, `site` and `web`, so nobody needs Python for the engine any more.
   The two tools for the web are Blood too: `tools/bit browser` plays a page in Chrome, and a game compiles its shaders for browsers itself (`bloodbit.web_shaders`), so nobody needs Node either.
   `tools/bit web` makes the page of a game on Windows too, where the shell script before it could not.
   `tools/bit pack` makes a finished game on Linux, macOS and Windows; before it a shell script and a PowerShell one did the same twice. The apps for phones are still made by shell scripts (`tools/mobile`).
   `bricks.py` goes when somebody paints that picture again.
2. **The readers of `tools/bit add`**: formats move from C++ to Blood one by one. PNG, JPEG, WebP, BMP and TGA have: progressive JPEG is now the same as in libjpeg, which it was not.
   WAV has too, with a writer for Ogg Vorbis: its files have about two thirds of the size of those before, with no more noise.
   glTF, GLB and VRM have: 135 sample files, nearly all of Khronos, give the same shapes, bones and clips as before, and their JPEG pictures are now exactly those of libjpeg. OBJ, STL and PLY have too.
   FLAC and MP3 have: 64 test files of the IETF give exactly the same numbers as before, and those of MPEG the same to a hundred thousandth. Rare and difficult
   ones (FBX, Draco, meshopt, KTX2, EXR, DDS) stay in `bloodbit-read`, which only they need. TTF, OTF and HDR have too: 126 fonts and skies give exactly the same files.
   - Small step: DDS, and ZIP files, so that a folder of pictures needs no other program.
3. **The C between Blood and the libraries**: `sdl.c`, `nri.c` and `sampler.c`. Blood can call SDL itself: the test of the gamepads does it. NRI gives tables of pointers to functions, so first try
   whether Blood can call those. The profiler works inside of a signal, where Blood may not be allowed to run.
   - Small step: the gamepads of `sdl.c` in Blood.
4. **Shaders** ([#44](https://github.com/anything-that-has-blood/bloodbit/issues/44)): today GLSL, compiled by `glslang` (C++) and naga (Rust). A compiler of our own for our part of GLSL gives a web page without Rust, and a game that compiles new looks without another program.
   Shaders written in Blood itself come after that, and need help from the language.
   - Small step: one shader of a whole picture from GLSL to SPIR-V, with the same pixels.
5. **Vulkan called from Blood, without NRI**: the largest step. It fits together with ray tracing and mesh shaders, which need more of Vulkan than now.
   - Small step: `cube` through it, beside NRI.

What stays: the drivers of the card, the JavaScript that a browser demands (as little as possible), and SDL, because windows, keys and sound on three systems are much work and give a player nothing new.

## Missing, by value for a small game

- **bloodbit without a submodule**: a plain Git dependency in `package.blood`. Today that could give a game two copies of the engine when a package of somebody else names it too. And Clang, which Blood needs to link a game, is still installed by a person.
- **Touch**: the stick and the buttons of `app.touch` work on the web and in the apps for phones. A true phone and true gamepads must still try them.
- **More weight**: free convex shapes, cloth, and a step on many threads. Bodies, joints and motors work, see [`docs/bump.md`](bump.md).
- **Screen readers outside of the browser** ([#62](https://github.com/anything-that-has-blood/bloodbit/issues/62)): a window on Linux, Windows and macOS does not say its menus yet (AT-SPI, UI Automation, NSAccessibility).
- **Phones** ([#61](https://github.com/anything-that-has-blood/bloodbit/issues/61)): [apps](platforms.md#phones) for Android ([#90](https://github.com/anything-that-has-blood/bloodbit/issues/90)) and the iPhone ([#91](https://github.com/anything-that-has-blood/bloodbit/issues/91)) come first. `cube` and `coins` run on the Android emulator and in the iPhone simulator with one command (`tools/bit coins phone`), and `pack` makes the apps for both stores with the name, the icon and the version of the game. Menus keep away from the notch, have the size of the system on a dense screen, and open the keyboard ([#93](https://github.com/anything-that-has-blood/bloodbit/issues/93)). A game can shake the phone, share, ask for a review and remind the player ([#97](https://github.com/anything-that-has-blood/bloodbit/issues/97)), and sends its report after a crash by itself ([#95](https://github.com/anything-that-has-blood/bloodbit/issues/95)). `tools/bit GAME store` makes the [pictures for the stores](shipping.md#pictures-for-the-stores) ([#96](https://github.com/anything-that-has-blood/bloodbit/issues/96)). Next: true phones.
- **The web page on a phone**: true phones, limits for memory and heat, and a button for the whole screen that lays the game on its side. Two-dimensional games fit a phone that stands (`Screen.fit`), but `drive` is still a strip there.
- **HDR screens** ([#74](https://github.com/anything-that-has-blood/bloodbit/issues/74)): a picture with more than 8 bits and menus that stay readable. It waits for a person with such a screen.
- **Other shops**: Epic, GOG and consoles have no achievements and no cloud here; only Steam, Apple and Google have ([docs/shipping.md](shipping.md)).

In optional packages, when a game needs it:

- **In two dimensions** ([pixel.md](pixel.md)):
  - soft light (`screen.radiance`): many threads or the graphics card for large pictures, and glass that colours the light;
  - a step on many threads: more than half of the time was the search for contacts, which is now twice as fast on one thread. Threads pay only from about 10,000 moving bodies on, and `turn` cannot reach them yet.
- **Sharp 2D** ([drawn.md](drawn.md)): limbs that bend, files of DragonBones, lamps with shadows.
- **Voxels**, most of it found while `tarn` was made:
  - clear voxels (glass, water in the grid), strain (a beam that breaks under its load), and a mesh with pictures turned into voxels;
  - a land without an end: a grid has at most 4096 voxels on a side, and the game itself makes and forgets its parts today;
  - light that walls stop: a lamp without a shadow shines through rock, and `tarn` only guesses how dark a cave is from nine rays;
  - pictures on voxels, and another look for the top and the sides of one;
  - shapes smaller than a voxel: steps, fences, doors;
  - the bodies of small parts in the ground on other threads, and seams without tiny light dots where a large face meets small ones.

## Worlds that live

For large role-playing games, colonies, cities and factories. **Optional packages**, and the rules of a game stay in the game. The order counts.

- **Terraforming** ([#76](https://github.com/anything-that-has-blood/bloodbit/issues/76), one part is core: only the changed part of a picture goes to the card): brushes that raise, lower, level and smooth the land, and level ground under a building. Cuts and embankments beside roads are there already ([roads](roads.md)).
- Example: **a whole city builder** ([#77](https://github.com/anything-that-has-blood/bloodbit/issues/77)): `borough` with zones, land value, services and taxes, which uses all of these together and shows how fast they are at full size.

## Action, films, vehicles, armies

**Optional packages** too, with the [contract for packages](packages.md).

- **Action** ([#70](https://github.com/anything-that-has-blood/bloodbit/issues/70)): blows with their times, hit zones, combos, dodge, lock on, weapons that shoot; climb, hang on a ledge, swim, take cover.
- **Film scenes** ([#71](https://github.com/anything-that-has-blood/bloodbit/issues/71)): a short text that says who, where, when and which camera, with a way to skip it.
- **Vehicles** ([#72](https://github.com/anything-that-has-blood/bloodbit/issues/72)): wheels with springs and grip, motors and gears as numbers, simple aeroplanes and boats, drivers of the computer.
- **Armies** ([#73](https://github.com/anything-that-has-blood/bloodbit/issues/73)): selection, orders, formations, and fog over land that nobody sees.

## An open world the size of a large city

What stops a game such as Grand Theft Auto VI when all other lists here are done. The first two stop it today, so they come first. The limits were measured in December 2026; the numbers are in the issues.

Core:

- **Work of a game on all threads** ([#78](https://github.com/anything-that-has-blood/bloodbit/issues/78)): jobs, their order, parts, poses and bones are there, see [jobs.md](jobs.md). Left: the places of all limbs in the world on all threads (now a third of the frame of a crowd), and the step of `bump` ([#42](https://github.com/anything-that-has-blood/bloodbit/issues/42)).
- **More content than memory** ([#89](https://github.com/anything-that-has-blood/bloodbit/issues/89)): packed files, clips and sounds in parts, and a limit for memory that holds.
- **Many people near and far** ([#82](https://github.com/anything-that-has-blood/bloodbit/issues/82)): 500 figures cost 16 ms, nearly all of it on the processor. Also hair, and bodies that keep their balance.
- **A city that loads in parts** ([#81](https://github.com/anything-that-has-blood/bloodbit/issues/81)): far blocks as one mesh, interiors, and what comes first.
- **Ways over a large land** ([#80](https://github.com/anything-that-has-blood/bloodbit/issues/80)): tiles that come and go, and a coarse map over them.
- **Light for a whole city** ([#83](https://github.com/anything-that-has-blood/bloodbit/issues/83)): 6 and 9 of the large goals, and rays without a small limit.

Optional packages:

- **People and traffic as one city** ([#79](https://github.com/anything-that-has-blood/bloodbit/issues/79)): a car is a number far away, and a body with weight when somebody hits it.
- **Cars that break** ([#84](https://github.com/anything-that-has-blood/bloodbit/issues/84)) and **a search by the police** ([#85](https://github.com/anything-that-has-blood/bloodbit/issues/85)).

A tool and an example:

- **Content for a large world** ([#86](https://github.com/anything-that-has-blood/bloodbit/issues/86)): made from rules, built in parts, tested by itself.
- **Downtown** ([#87](https://github.com/anything-that-has-blood/bloodbit/issues/87)): one district as an example that uses all of these together, with the limits that nobody measured yet.

## A world the size of a planet

What a game such as Microsoft Flight Simulator needs when all other lists here are done. Aircraft systems, navigation, air traffic, live weather and the map data itself stay in such a game.

Core, because many games use them:

- **Exact places on a whole planet** ([#41](https://github.com/anything-that-has-blood/bloodbit/issues/41)): the form is decided: a place in the world is three `f64` (`geo.Place`), and all that is relative stays `f32`. A tile with an `f32` place in it was slower, and it lost 2.6 m in an hour of small steps. Open: to build it, before the rest of 12 below.
- **Steering wheels, pedals, flight sticks and throttles** ([#104](https://github.com/anything-that-has-blood/bloodbit/issues/104)): several devices for one player, and force in the wheel. Only gamepads work today.
- **A sky with true air** ([#105](https://github.com/anything-that-has-blood/bloodbit/issues/105)): colours from the height of the sun and the camera, far mountains that fade, clouds to fly through.
- **Packed files from a server** ([#106](https://github.com/anything-that-has-blood/bloodbit/issues/106)): a store on the disk with a limit, and a journey without a network.
- **Wind and gravity that depend on the place** ([#107](https://github.com/anything-that-has-blood/bloodbit/issues/107)): one wind for plants, cloth, particles and bodies, and a walker that knows its own "up".

Optional packages and a tool. They wait until a game needs them:

- **A round world** ([#108](https://github.com/anything-that-has-blood/bloodbit/issues/108)): the package `globe`, tiles from the whole planet to a runway.
- **Flight** ([#109](https://github.com/anything-that-has-blood/bloodbit/issues/109)): forces on each part of a wing, stall, propellers and jets.
- **True land from map data** ([#110](https://github.com/anything-that-has-blood/bloodbit/issues/110)): `tools/bit` reads heights, pictures from above, roads and houses.

## Useful for fewer games

Core:

- **Devices** ([#59](https://github.com/anything-that-has-blood/bloodbit/issues/59)): the gyro, the touchpad and the light of a gamepad, pen, microphone, video. Phones tell their [tilt and turns](platforms.md#tilt) already.

Optional packages:

- **Mods** ([#56](https://github.com/anything-that-has-blood/bloodbit/issues/56)): content and safe code from players.
- **Online services** ([#57](https://github.com/anything-that-has-blood/bloodbit/issues/57)): lobby, matchmaking, chat, voice. The state of the game over a network is 14 below.
- **Live games** ([#58](https://github.com/anything-that-has-blood/bloodbit/issues/58)): statistics, remote settings, experiments. Purchases go through the App Store and Google Play; those of Steam, subscriptions and a check by a server are open.

## Next for tarn

[`tarn`](../examples/tarn/tarn.blood) shows all that the engine can do ([the rule](engine.md#rules)). Each of these goes into it when the engine has it, or is only missing there:

- **Camera framing** can fit a future overview of the island. Walking keeps the camera at eye level so it cannot back through walls.
- **Many lights**: `scene.sampled_lights` for all lamps and for glowing ember and crystal, in place of the nearest 12 lamps without shadows.
- **Ray tracing** and **light from walls** (5 and 4 below): caves that are dark by themselves, sun that comes in through a hole, lamps that colour the rock.
  Rays do not run the shader of its blocks yet (8 below).
- **Air and water** (9 below): beams of light in the morning fog, water that flows, mirrors the trees and bends light.
- **Shadows and views without a limit** (3 and 12 below): a view of more than 200 metres, and a land without an end.
- **Already in the engine, not yet in the game**: `scene.occlusion`, `app.share` for a picture of what the player built, `app.rumble` when a block breaks, particles for fireflies, rain and snow, `scene.surroundings` for copper and crystal, `ways` for creatures that find their way, with the searches in `app.beside`,
  models with clips for the creatures, decals for cracks in a block that breaks, an echo in caves.
- **Fire that spreads**: the package `wreck` breaks models, and the houses of `tarn` are blocks of the land. A fire there must take blocks away one by one.
- **Together over a network** (14 below): build with friends.
- **The game itself**: doors, seeds and fields, more creatures, a map, more than one land to keep.

Known problems of `tarn`:

- **Memory**: about 380 MB at the start and 410 MB after a long way on Linux (it was 510 and 840 MB). The driver of the card has about 200 MB of it, the grid 10 MB. A corner has 36 bytes (it was 60);
  places in whole voxels could make it smaller still. `tools/bit` needs some hundred MB more for the same game, not examined yet.
- **Light and water**: lamps shine through rock, and water stands still. Both wait for the points above.
- **Not tried yet**: a computer with Windows or macOS, a true phone, and the sounds and the tune by a person who listens.

## Large goals

Each one is a project of its own. They come after the list above; only the first small steps and the choices that keep them possible come
earlier. One rule for all: the game asks for a feature, the engine asks the card at the start, and falls back by itself, unless the game says that it
needs the feature. The API stays the same on all platforms.

What the platforms can do (read in December 2026):

| | Vulkan (Linux, Windows) | macOS through MoltenVK | macOS through KosmicKrisp | Web (WebGPU) |
| --- | --- | --- | --- | --- |
| Compute, storage buffers, indirect draws | yes | yes | yes | yes |
| Many indirect draws with a count from the card | yes, `VK_KHR_draw_indirect_count` | [yes](https://github.com/KhronosGroup/MoltenVK/blob/main/Docs/MoltenVK_Runtime_UserGuide.md) | [yes](https://gitlab.freedesktop.org/mesa/mesa/-/blob/main/docs/features.txt) | no, [still a proposal](https://github.com/gpuweb/gpuweb/issues/2315) |
| Mesh shaders | newer cards, `VK_EXT_mesh_shader` | not in its list | not in its list | no, [an open wish](https://github.com/gpuweb/gpuweb/issues/3015) |
| Ray queries | newer cards, `VK_KHR_ray_query` | not in its list | not in its list | no, [a proposal](https://github.com/gpuweb/gpuweb/issues/11056) |

Metal itself has mesh shaders and ray tracing. To use them, the engine needs the Metal part of NRI in place of Vulkan on macOS. Nobody tried
that here.

**The star to reach: a world with any number of triangles and any number of lights, where light behaves as in nature, and where a game that wants it still runs in a browser.**

### Shapes without a limit

1. What stands behind something is not drawn: done, see [drawing.md](drawing.md).
2. Virtual geometry: done, see [drawing.md](drawing.md). Open: parts of a mesh that load while the game runs, and more than 16 copies.
3. **Pictures and shadows without a limit** ([#40](https://github.com/anything-that-has-blood/bloodbit/issues/40)) (virtual textures, virtual shadow maps).
   - Gives: only the parts of a texture that the picture shows lie on the card, and one very large shadow picture is painted only where somebody sees it.
   - First: 1. Loading while the game runs is there. Shadows as fine as the triangles of 2 need it.
   - Small step: the sun shadow of `city` in pages, beside the four steps of today.

### Light as in nature

One ladder. Each step gives a better picture alone, and is the way back for cards that cannot do the next one. Today light goes from the lamp to a thing and into the eye; a
second way exists only for the sky, one place with `scene.surroundings`, and dark corners.

4. **Light from walls** (global illumination, [#18](https://github.com/anything-that-has-blood/bloodbit/issues/18)): a red wall makes the floor beside it red, and a room is bright from one window.
   - Gives: light that comes back from walls, without baking.
   - First: the frame plan with motion, depth and normals. Later 5.
   - Platforms: probes or screen space on all; rays where 5 works.
   - Small step: a room with one coloured wall, with and without.
   - A way to try: [radiance cascades on surfaces](https://aevyrie.github.io/surface-cascades/), which run in a browser without cards for rays. In two dimensions they work already (`packages/pixel/cascade.blood`).
5. **Ray queries for moving objects and raster shadows** ([#18](https://github.com/anything-that-has-blood/bloodbit/issues/18)).
   - The path tracer has one structure for each mesh and one over the copies, with cards for rays and without. A move writes only the copies that changed.
   - The card moves the triangles of models with bones by itself. Still open are ray shadows in the raster renderer, and an update in place for a mesh that `scene.reshape` changes in each picture (now its tree is built again).
   - Small step: the sun shadow of the `lights` example by rays, beside the shadow map.
6. **Any number of lights with shadows** ([#83](https://github.com/anything-that-has-blood/bloodbit/issues/83)), also lamps with a surface (windows, tubes, screens). The ordinary path has 64 lights and 24 shadow pictures. The sampled path adds 256 diffuse point lights with screen-space shadows.
   - How: each pixel tries a few lights by chance and learns from its neighbours and from the last frame (ReSTIR, [MegaLights](https://dev.epicgames.com/documentation/unreal-engine/megalights-in-unreal-engine)).
   - First: 5 and 7. Without rays: more lights by cells of the picture, with shadows for the most important ones.
   - Small step: 1,000 lamps in `city`, with the time of the card.
7. **A filter against noise.** Steps 5, 6 and 8 have few rays for each pixel, so the raw picture is full of dots. The filter uses motion, depth and normals, which the renderer has.
   - The CPU example uses initial weighted sampling from [ReSTIR](https://research.nvidia.com/labs/rtr/publication/bitterli2020spatiotemporal/) and spatial filtering inspired by [SVGF](https://research.nvidia.com/labs/rtr/publication/schied2017spatiotemporal/). The GPU path reprojects lamp choices and diffuse light and rejects history by surface depth and normal. Still open are sharing reservoirs between neighbours, off-screen visibility for the raster path and specular light reuse. The path tracer also follows each thing and the camera, and its filter is as wide as the noise that is left; mirrors and glass keep few pictures, so they have noise while something moves.
   - References for the GPU passes include [web-gi’s temporal resampling](https://github.com/nemolize/web-gi/blob/HEAD/src/gi/shaders/restir-di.wgsl) and [WebGPU temporal denoisers](https://pmndrs.github.io/denoiser/docs/guides/realtime-denoisers).
   - The filters of NVIDIA ([NRD](https://github.com/NVIDIA-RTX/NRD)) and its [RTXDI](https://github.com/NVIDIA-RTX/RTXDI) have a licence of their own, not an open one. So we write ours from the published papers.
8. **Path tracing for moving games**: the portable tracer already follows rays from the eye through glass and mirrors and between coloured walls.
   - It reads the pictures of the standard material, colours of corners, holes and a picture of the sky.
   - Models play their clips in it. Still open are fog, shaders of a game, area lights, and the way of what a mirror shows, for less noise in it.
   - Compare the light of a moving room with the same room seen from a fixed camera after many frames.
9. **Air, water and skin** ([#83](https://github.com/anything-that-has-blood/bloodbit/issues/83)): beams of light in fog, clouds (those to fly through are [#105](https://github.com/anything-that-has-blood/bloodbit/issues/105)), waves that bend and focus light, glass that bends it, skin, leaves and wax that let it through, hair.
   - First: single steps are possible at once, beams from the sun before all. The exact picture of 8 says how near they are.

### Sharp and smooth

10. Fewer pixels, made as large as the window: done with FSR 1, a way of our own and DLSS, see [drawing.md](drawing.md). Open: DLSS on Windows.

### Worlds

11. **More for entities** ([ecs.md](ecs.md)): entities as parents of nodes, and drawing between two fixed steps.
12. **Large worlds that load in parts.** ([#41](https://github.com/anything-that-has-blood/bloodbit/issues/41))
    - Gives: a land of many kilometres with plants, wind and weather, without a stop while the player moves.
    - First: a land that comes in parts from the disk, and places that stay exact on a whole planet. The form of these places comes before all else.
    - Platforms: all; the web has one thread and less memory, so it sees less far.
    - Small step: a walk of 4 km in a straight line, with a limit for memory and for the slowest frame.
13. **Matter that moves** ([#42](https://github.com/anything-that-has-blood/bloodbit/issues/42)): water that flows, cloth, soft bodies, smoke that goes round things, and things that break anywhere, not only voxels.
    - First: "More weight" from the list above, and compute shaders. What counts for the rules of a game must stay the same on all systems, so it stays on the processor.
    - Small step: a flag in the wind.
14. **A server for a game over a network.** ([#43](https://github.com/anything-that-has-blood/bloodbit/issues/43), in the optional package `peers`) Built late, but nothing before it may make it impossible.
    The first way is there: players who send only their input, see [peers.md](peers.md). The CI compares the state of three games after 10,000 turns on all systems.
    - Gives: the server holds the state and sends each player what they may see (many players, secrets, worlds that stay).
    - First: a game that runs without a window as a server, and the difference between two states in few bytes.
    - Platforms: all; a browser cannot open plain UDP, so it needs WebRTC or WebTransport. Nobody tried either here.
    - Small step: `puck` with a server that has the only true state, tested on one computer with late and lost messages.
    - Until then a game can use the `http` package of Blood, for example for a list of best scores.

### Beyond

Factories for assets, worlds with proof, characters that think, and a video model that paints over the picture: ideas 9 to 12 in [ideas.md](ideas.md). Not decided yet.

## Later

- **Consoles** ([#60](https://github.com/anything-that-has-blood/bloodbit/issues/60)). Keep the way open by the [rules in engine.md](engine.md#ready-for-phones-and-consoles). Each needs a contract with its maker and a target in Blood.
- **Tests of macOS at home** ([#29](https://github.com/anything-that-has-blood/bloodbit/issues/29)). It works on a true Mac, and the CI tests it.

## Not planned

- An editor, or any window of a tool.
- Virtual reality, node-based materials.
- The many old and special loaders and materials of three.js.
