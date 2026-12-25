# Roadmap

The conditions for version 1.0 are in [release.md](release.md).

**The rule of the design: agents make games with this engine, and agents work on the engine. It has no editor and no tool
windows. What counts is how fast an agent sees the result of a change, as text and as a picture.** Labels, buttons and menus for the
players of a game stay possible, but they are not a focus.

The order of the work: all platforms (done); the short API (done); the rest of "Made for agents"; glTF together with
"Assets from online platforms"; the rest of "Missing, by value for a small game"; the large goals.

Measured against [Shallot](https://github.com/dylanebert/shallot) (small) and [three.js](https://threejs.org) (complete).
"Have" means: with an example that ran and a picture that somebody looked at.

## Have

| Feature | Like in three.js | Where |
| --- | --- | --- |
| Box, sphere, plane, quad, cylinder, cone, torus, capsule | `BoxGeometry` and others | `bloodbit.box` ... |
| Own meshes | `BufferGeometry` | `bloodbit.mesh`, `Mesh.corner`, `Mesh.triangle` |
| Physically based material with textures, normal maps, emission | `MeshStandardMaterial` | `Standard` |
| Unlit, clear and cut out materials | `MeshBasicMaterial`, `transparent`, `alphaTest` | `Standard` |
| Own shaders | `ShaderMaterial` | `Scene.shader` |
| Directional, point, spot and ambient light, sky light | `DirectionalLight` ... `HemisphereLight` | `Light`, `Sky` |
| Shadows for directional, point and spot lights | `castShadow` | `Light.shadow` |
| Shadows of the sun in up to four steps, sharp near and far at once | `CSM` | by itself, `Light.steps`, `Light.reach` |
| Memory that comes back, shapes that change | `dispose`, `BufferAttribute.needsUpdate` | `Scene.free_geometry`, `free_material`, `free_texture`, `reshape` |
| Scene tree | `Object3D`, `Group` | `Scene` |
| Many copies in one draw | `InstancedMesh` | by itself for the same geometry and material |
| Entities in tight arrays, with rules on all threads | (none) | `ecs`, `bloodbit.Crowd`, [docs/ecs.md](ecs.md) |
| Perspective and flat cameras | `PerspectiveCamera`, `OrthographicCamera` | `Lens` |
| Orbit and first-person controls | `OrbitControls`, `PointerLockControls` | `Orbit`, `Walk` |
| Picking, with a tree for large meshes | `Raycaster`, (three-mesh-bvh) | `App.pick`, `Scene.cast` |
| Bodies, line and shape casts, touches | (Rapier) | `bump.Space`, `Scene.body`, [docs/bump.md](bump.md) |
| Bodies with weight, friction, joints with motors, breaking, sleep | (Rapier) | `Space.step`, `hinge`, `pin`, `weld`, `rope` |
| A character that walks, climbs steps and slides along walls | (Rapier) | `bump.Walker`, `Walk.step` |
| Tweens | (Tween.js) | `Scene.tween` |
| Tone mapping (neutral, filmic), exposure, 4 samples for each pixel | `toneMapping` | `Scene.tone`, `Scene.exposure` |
| Motion of each pixel, motion blur, views of depth, normals, motion and light | `motionBlur`, `velocity` | `Scene.motion_blur`, `Scene.view` |
| Fog, near and high, with the glow of the sun | `Fog`, `FogExp2` | `Scene.fog` |
| The scene or an HDR panorama in metal and glass, and as light on all things | `PMREMGenerator`, `CubeCamera`, `RGBELoader` | `Scene.surroundings`, `Sky.picture` |
| Bloom | `UnrealBloomPass` | `Scene.bloom` |
| Ambient occlusion (GTAO), only on the light of the sky | `GTAOPass` | `Scene.occlusion` |
| Particles that the card moves; soft before things, with a sheet of pictures | none | `Scene.particles`, `burst` |
| Sprites, free or upright, many in one draw | `Sprite` | `Scene.sprite`, `Scene.sprites` |
| Decals: pictures on what is there, with light and shadow | `DecalGeometry` | `Scene.decal`, `Scene.decals` |
| Words in the world, with a rim, also through walls | (`troika-three-text`) | `Scene.words` |
| Lines with a width; lines for one turn that show what a game thinks | `Line2`, `BoxHelper`, `ArrowHelper` | `Scene.lines`, `Scene.sketch` |
| Sound: Ogg Vorbis and WAV, from a node or everywhere, groups with volume and effects, sounds made from numbers | `Audio`, `PositionalAudio`, `AudioListener` | `App.sound`, `App.play`, `Sounds` |
| Fewer triangles for large meshes that are small in the picture | `LOD` | by itself |
| Many copies: the card draws only those in the picture and in each shadow, each as fine as it must be | (none) | by itself, [docs/drawing.md](drawing.md) |
| Chance that repeats in a run without a window | `MathUtils.seededRandom` | `App.chance` |
| Worlds of voxels, hits that break them, loose parts that fall, files of MagicaVoxel, meshes as voxels (optional) | none | package `voxel`, [docs/voxel.md](voxel.md) |
| Files of a game's own | `FileLoader` | `App.bytes` |
| Menus: panels, columns, rows, grids, sliders, checks, fields, bars, pictures | (HTML) | `App.menu` |
| Labels and buttons | (HTML) | `App.label`, `App.button` |
| Shaders ready made with a finished game | | `tools/pack.sh` |
| One command for agents: build, new code in an open game, steps, small pictures, the scene as text, tests with steps | (none) | `tools/bit` |
| Tests of the rules without a window and a graphics card, about 1,000 times faster than the clock | (none) | `bloodbit.trial` |
| What is slow, as text: each part of a frame, who costs it, slow frames, two runs compared, a profile by function | `stats.js`, `renderer.info` | `tools/bit GAME report`, `without`, `profile` |
| The same input gives the same state: record, play again, jump, save and load | (none) | `tools/bit`, `BLOODBIT_TAPE` |

## In the lower packages, not yet in `bloodbit`

These parts work in `engine`, `render` or `host`. They have no short API and no example here, so nobody tried them through `bloodbit`.

| Feature | Where it is | What is left |
| --- | --- | --- |
| Lists, scroll boxes, themes, 2D drawing | `engine` | a short API; labels over 3D places |
| Softer edges (SMAA), upscaling (FSR 1) | `app.menu.ui.screen.smooth`, `.sharpness` | an example with pictures side by side |
| Colour tables | `render` (`Renderer.grade`) | a field in `Scene` |
| Looks that read depth, normals and light of the screen | `stage/look.blood` | an example: water or fog |

## Made for agents

1. **One command for all**: done, `tools/bit`, and `tools\bloodbit.ps1 bit` on Windows, where the game starts again instead of taking the new code.
2. **The scene as text**: done, the steps `see`, `why`, `value`, `follow`, `until`, `expect`.
3. **Pictures that cost few tokens**: done, `look`, `views`, `moments`, `diff`.
4. **Time under control**: done, `at`, `save`, `load`, `same`, `load crash`. A state is the input that leads to it, so a jump back plays from the start.
5. **Several values at once**: done, `values PATH 0 0.5 1`. Left: values of a constant in the code.
6. **Tests of the rules of a game** without a graphics card, faster than real time: done, `bloodbit.trial`.
7. **Errors that help**: the file, the line, the wrong value and the likely repair. Checks for NaN, missing files and wrong sizes at the
   border of the API. A game that nobody watches never hangs: it ends with an error.
8. **A small text of the API**: one file of at most about 5,000 tokens, made from the code and checked by the CI, and short examples that
   the CI runs. One way to do each thing, with the names of three.js where they fit.
9. **Everything as text files**: scenes, materials, settings. No binary project files.
10. **Limits in the CI**: the time from a changed line to a picture, the time to start, the time of a frame, memory.
11. **A check that looks for faults** ([#27](https://github.com/maciej-rosiek/bloodbit/issues/27)): `tools/bit GAME check` finds flicker, stutter, broken menus and crashes.
12. **Short reading of code** ([#28](https://github.com/maciej-rosiek/bloodbit/issues/28)): `tools/bit code NAME` prints one function with its callers, and no command prints pages of text.

### The short API comes first

Blood needs more code than C# or JavaScript for the same thing, and more code costs an agent more tokens. The API must make up for it.

- Good defaults everywhere: a game names only what differs. No setup code that is the same in each game.
- Each example also exists in three.js, in its shortest normal form. The target: the bloodbit example has not more characters. The CI
  prints the table, and fails when an example grows by more than 10 % and the commit gives no reason.
- Code that repeats in the examples and the template (loops over nodes, input, timers, conversions, errors) moves into the engine.
- Short is not cryptic: full words, one way to do each thing, and errors at compile time where Blood can find them.
- Where the length comes from the language, it goes into the list below with a small example, for the makers of Blood.

**State:** done. 15 examples have 26,267 characters, their twins in three.js 47,420, see [sizes.md](sizes.md). `tools/check.sh` holds the limit.

**Length that comes from the language**, in these 15 examples:

- `bloodbit.` before each type and function: 5 % of all characters. Blood has no way to use the names of another package without it.
- The function `main`, about 115 characters in each game: only `main` may allow the use of C libraries, so the engine cannot do it.

### What is slow, and what went wrong, as text

1. **A report of a run**: done, `report`. Left: memory for each kind.
2. **"Why was this frame slow"**: done, in `report`.
3. **Two runs compared**: done, `report as old`, `report against old`.
4. **The code of the game by function**: done, `profile`, on Linux and macOS. Left: what each function allocates.
5. **Parts switched off to measure them**: done, `without`.
6. **State on request**: done, `see`, `value`, `follow`, `until`, `load crash`. Left: a log with a filter.
7. **Views of a frame**: `layers` shows depth, normals and light. Left: overdraw, wires, one pass alone. Messages of the Vulkan validation with the name of the
   node or shader. A RenderDoc capture on request, if RenderDoc is installed.
8. The measuring costs almost nothing when it is off: done. Numbers from software drawing, a development build or a busy computer are marked.

## Assets from online platforms

`tools/bit search` and `tools/bit add` find an asset, download it, check it, repair it and write the form of the engine; [`docs/assets.md`](assets.md) has the
formats, the platforms with their terms, and what is repaired. Still missing:

1. **Clips for another skeleton** of the same kind, for example the dances of Mixamo on a knight of KayKit.
2. **Shape keys** (morph targets): `add` leaves them out and says so.
3. **Small packed pictures for phones**: a card without BC3 gets plain pictures now, which take four times the room; ASTC would keep them small.
4. **`bloodbit-read` ready to download**, so that `add` needs no C++ compiler. It was built on Linux only.
5. **Poly Pizza**: its API needs a key, and a person must read its terms first.

## Missing, by value for a small game

0. **Characters** ([#22](https://github.com/maciej-rosiek/bloodbit/issues/22)): one line for stand, walk, run and jump, limbs that reach a place, clips on any skeleton, automatic rigging, loose parts.
0. **Menus** ([#25](https://github.com/maciej-rosiek/bloodbit/issues/25)): own style, lists that scroll, signs over things, movement, icons and more languages, ready parts such as a pause menu, and actions that get their key, gamepad button, touch button and hint in one line.
0. **Content files** ([#26](https://github.com/maciej-rosiek/bloodbit/issues/26)): text into a struct, errors with file and line, new values in an open game.
1. **Shape keys** (morph targets) of models: faces that speak. Models, clips and skins work, see [`docs/assets.md`](assets.md).
10. **A time for each part of a frame**, on the processor and on the graphics card (part of "What is slow").
12. **Loading while the game runs**: a new model is read between two frames today, and a large one stops the game for a moment.
13. **Save and load** of a whole scene as data. `app.save` keeps values and structs, and an `ecs.World` as its bytes.
17. **Terrain**, and **ways to walk**: package `ways` is there (`docs/ways.md`), its example `town` is not finished.
19. **Touch** for games that are no web page. On the web `app.touch` puts a stick and buttons on a phone. A true phone and true gamepads must still try it.
20. **More weight**: free convex shapes, vehicles, cloth, and a step on many threads. Bodies, joints and motors work, see [`docs/bump.md`](bump.md).
21. **Voxels**: clear voxels, strain (a beam that breaks under its load), and a mesh with pictures turned into voxels.

## Large goals

Each one is a project of its own. They come after the list above; only the first small steps and the choices that keep them possible come
earlier. One rule for all: the game asks for a feature, the engine asks the card at the start, and falls back by itself. The API stays the
same on all platforms. So the `gpu` package gets, in this order: storage buffers, compute, indirect draws, and one table of what the card can do.

What the platforms can do (read in December 2026):

| | Vulkan (Linux, Windows) | macOS through MoltenVK | macOS through KosmicKrisp | Web (WebGPU) |
| --- | --- | --- | --- | --- |
| Compute, storage buffers, indirect draws | yes | yes | yes | yes |
| Many indirect draws with a count from the card | yes, `VK_KHR_draw_indirect_count` | [yes](https://github.com/KhronosGroup/MoltenVK/blob/main/Docs/MoltenVK_Runtime_UserGuide.md) | [yes](https://gitlab.freedesktop.org/mesa/mesa/-/blob/main/docs/features.txt) | no, [still a proposal](https://github.com/gpuweb/gpuweb/issues/2315) |
| Mesh shaders | newer cards, `VK_EXT_mesh_shader` | not in its list | not in its list | no, [an open wish](https://github.com/gpuweb/gpuweb/issues/3015) |
| Ray queries | newer cards, `VK_KHR_ray_query` | not in its list | not in its list | no, [a proposal](https://github.com/gpuweb/gpuweb/issues/11056) |

Metal itself has mesh shaders and ray tracing. To use them, the engine needs the Metal part of NRI in place of Vulkan on macOS. Nobody tried
that here.

1. **Entities and systems as data**, as in Unity DOTS: done, see [ecs.md](ecs.md). Left: entities as parents of nodes, and drawing between two fixed steps.
2. **Drawing decided by the graphics card.**
   - Gives: the card throws away what is hidden, for whole things and for clusters of triangles. Works without mesh shaders. The base for 3.
   - First: compute, storage buffers, indirect draws, the frame plan, one buffer with all things.
   - Platforms: all. The web makes one indirect draw for each group in place of one for all.
   - Small step: an example with 100,000 boxes behind a wall, with the number of drawn ones.
3. **Virtual geometry**, like Nanite.
   - Gives: models with millions of triangles at the cost of the pixels; each cluster has its own detail.
   - First: 2, and a tool that cuts a mesh into clusters with levels.
   - Platforms: mesh shaders where the card has them, else compute and indirect draws. The web gets the second way with limits for memory.
     A card that can do neither draws the normal levels of detail.
   - Small step: one dense model, clusters coloured by level.
5. **Global illumination.**
   - Gives: light that comes back from walls, without baking.
   - First: the frame plan with motion, depth and normals. Later 6.
   - Platforms: probes or screen space on all; rays where 6 works.
   - Small step: a room with one coloured wall, with and without.
6. **Ray tracing** with ray queries: shadows, reflections, light.
   - First: a structure of the scene for the card, storage buffers. NRI can do it, and `nri.c` switches it off today.
   - Platforms: Vulkan cards with `VK_KHR_ray_query`. On others shadow maps and screen space stay.
   - Small step: the sun shadow of the `lights` example by rays, beside the shadow map.
7. **Upscaling behind one interface.**
   - Have: FSR 1, made of one picture, on all platforms.
   - First: motion for each pixel, a camera that moves by parts of a pixel.
   - Next: [FSR 2](https://github.com/GPUOpen-Effects/FidelityFX-FSR2) (MIT licence; the licence of the parts of FSR 3 is not checked yet). It is made of compute shaders, so all platforms with
     compute are possible; the web is not tried.
   - Then DLSS: only NVIDIA cards, only Windows and Linux. It is a closed library with [its own licence](https://github.com/NVIDIA/DLSS/blob/main/LICENSE.txt),
     which does not allow to pass it on by itself. So it is an add-on that a developer downloads. It never goes into this repository.
   - Small step: one example with the picture at half the size, upscaled by each way, side by side.

## Not planned

- An editor, or any window of a tool.
- Networking. A game can use the `http` package of Blood.
- Virtual reality, node-based materials.
- The many old and special loaders and materials of three.js.
