# Roadmap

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

## Missing, by value for a small game

1. **glTF and GLB**: meshes, materials and nodes from Blender. The material already has the layout of glTF for its pictures.
2. **Animation**: keyframes for nodes, then skins with bones. A mixer that blends two clips.
3. **Sound** in the API (see above).
4. **Collisions**: ball, box and capsule against each other and against meshes; a character that walks on ground and slides along walls.
5. **Particles and sprites**: pictures that face the camera, thousands in one draw.
6. **Fog**, near and high.
7. **Ambient occlusion** (SSAO) and **bloom**.
8. **Save and load** of a scene as data, and files from the turn of a game (`app.read`, `app.write`).
9. **Shadows of the sun in steps** (cascades), sharp near and far at once.
10. **Faster picking** for large meshes: today a line tries every triangle of each mesh whose box it meets.
11. **Pictures of the surroundings** (environment maps) for metal and glass. Today they see only the sky colours.
12. **Lines, text in 3D, decals**, debug drawing.
13. **Gamepads and touch.**
14. **Forgetting** geometries, materials and textures: today they stay until the game ends.
15. **Shaders ready made** with the game, so that players need no `glslang`; one packed file for a finished game.
16. Bodies with weight and joints (Shallot has them through box3d).
17. Windows and macOS.

## Not planned

- An editor.
- A web build: Blood code needs Vulkan here, and three.js is there already.
- Networking. A game can use the `http` package of Blood.
- Virtual reality, ray tracing, node-based materials.
- The many old and special loaders and materials of three.js.
