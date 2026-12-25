# Roadmap

**The rule of the design: agents make games with this engine, and agents work on the engine. It has no editor and no tool
windows. What counts is how fast an agent sees the result of a change, as text and as a picture.** Labels, buttons and menus for the
players of a game stay possible, but they are not a focus.

The order of the work: first all platforms, then "Made for agents", then "Missing, by value for a small game", then the large goals.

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
| Scene tree | `Object3D`, `Group` | `Scene` |
| Many copies in one draw | `InstancedMesh` | by itself for the same geometry and material |
| Perspective and flat cameras | `PerspectiveCamera`, `OrthographicCamera` | `Lens` |
| Orbit and first-person controls | `OrbitControls`, `PointerLockControls` | `Orbit`, `Walk` |
| Picking | `Raycaster` | `App.pick`, `Scene.cast` |
| Tweens | (Tween.js) | `Scene.tween` |
| Tone mapping (neutral, filmic), exposure, 4 samples for each pixel | `toneMapping` | `Scene.tone`, `Scene.exposure` |
| Labels and buttons | (HTML) | `App.label`, `App.button` |
| Shaders ready made with a finished game | | `tools/pack.sh` |

## In the lower packages, not yet in `bloodbit`

These parts work in `engine`, `render` or `host`. They have no short API and no example here, so nobody tried them through `bloodbit`.

| Feature | Where it is | What is left |
| --- | --- | --- |
| Sound in space, buses, Ogg Vorbis, WAV | `sound`, `engine/sound.blood` | `app.sound(path)`, a player on a node, the listener on the camera, a free test sound |
| Fields, lists, scroll boxes, themes, 2D drawing | `engine` | an example for a menu; labels over 3D places |
| Softer edges (SMAA), upscaling (FSR 1) | `app.ui.screen.smooth`, `.sharpness` | an example with pictures side by side |
| Colour tables | `render` (`Renderer.grade`) | a field in `Scene` |
| Looks that read depth, normals and light of the screen | `stage/look.blood` | an example: water or fog |
| Fewer triangles for far meshes | `stage/simplify.blood` | make the levels when a geometry is large |
| New code in a running game | `host/renewal.blood`, `hot` | `bloodbit.play_on` and a script |

## Made for agents

1. **One command for all**: build, run, look and test, with short answers as text. It keeps one hidden game open, takes changed code
   into it, plays steps (camera, keys, mouse, time) and answers with text and pictures.
2. **The scene as text**: what is on the screen, with name, place, size in pixels and what hides it. And an answer to "why do I not see
   this node": outside the view, a size of zero, no light, behind something, clear.
3. **Pictures that cost few tokens**: a part of the picture, several views or moments in one sheet, and a comparison with an earlier
   picture as numbers and the changed area.
4. **Time under control**: stop, step, jump, a fixed seed, save and restore the whole state, play input again. The same input gives the
   same picture.
5. **Several values at once**: one scene with N values of a parameter gives one sheet.
6. **Tests of the rules of a game** without a graphics card, faster than real time.
7. **Errors that help**: the file, the line, the wrong value and the likely repair. Checks for NaN, missing files and wrong sizes at the
   border of the API. A game that nobody watches never hangs: it ends with an error.
8. **A small text of the API**: one file of at most about 5,000 tokens, made from the code and checked by the CI, and short examples that
   the CI runs. One way to do each thing, with the names of three.js where they fit.
9. **Everything as text files**: scenes, materials, settings. No binary project files.
10. **Limits in the CI**: the time from a changed line to a picture, the time to start, the time of a frame, memory.

## Missing, by value for a small game

1. **glTF and GLB**: meshes, materials and nodes from Blender. The material already has the layout of glTF for its pictures.
2. **Forgetting** geometries, materials and textures: today they stay until the game ends.
3. **Animation**: keyframes for nodes, then skins with bones. A mixer that blends two clips.
4. **Sound** in the API (see above).
5. **Collisions**: ball, box and capsule against each other and against meshes; a character that walks on ground and slides along walls.
6. **Fixed time steps** for the rules of a game, apart from the frames.
7. **Particles and sprites**: pictures that face the camera, thousands in one draw.
8. **Fog**, near and high.
9. **Ambient occlusion** (SSAO) and **bloom**.
10. **A time for each part of a frame**, on the processor and on the graphics card.
11. **A frame plan with motion for each pixel**: which pass reads what of which. Upscaling, global illumination and ray tracing need it first.
12. **Assets made ready once**: compressed textures, prepared meshes, and loading while the game runs.
13. **Save and load** of a scene as data, and files from the turn of a game (`app.read`, `app.write`).
14. **Shadows of the sun in steps** (cascades), sharp near and far at once.
15. **Faster picking** for large meshes: today a line tries every triangle of each mesh whose box it meets.
16. **Pictures of the surroundings** (environment maps) for metal and glass. Today they see only the sky colours.
17. **Terrain**, and **ways to walk** (pathfinding).
18. **Lines, text in 3D, decals**, debug drawing.
19. **Gamepads and touch.**
20. Bodies with weight and joints (Shallot has them through box3d).

## Not planned

- An editor, or any window of a tool.
- Networking. A game can use the `http` package of Blood.
- Virtual reality, node-based materials.
- The many old and special loaders and materials of three.js.
