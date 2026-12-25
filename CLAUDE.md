# bloodbit, for contributors

A small 3D game engine in Blood. Read `README.md` first, then `docs/roadmap.md` for what comes next.

**The rule of the design: agents make games with this engine, and agents work on it. No editor, no tool windows. An agent must see the
result of a change fast, as text and as a picture.** Menus for the players of a game stay possible, but they are not a focus.

## Commands

- `sh tools/setup.sh`: once, builds the two C libraries into `packages/*/vendor` (not in Git).
- `sh tools/check.sh`: compiles all, runs the tests and the linter. About 5 seconds.
- `sh tools/build.sh NAME`, `sh tools/run.sh NAME`: one example.
- `. tools/env.sh; BLOODBIT_PICTURE=dist/x.png dist/NAME`: a picture without a window. Look at it.
- `sh tools/pictures.sh [NAMES]`: paints `docs/pictures` again from the built examples.
- `sh tools/hidden.sh dist/NAME`: a real window that nobody sees (needs `weston`). Use it with `BLOODBIT_WINDOW=1 BLOODBIT_FRAMES=100`.
- `. tools/env.sh` puts `blood` on the PATH; then `blood map --sig 'bloodbit.*'` lists an API and `blood guide` explains the language.

## Rules

- A feature is done when it has an example, a test and a picture that somebody looked at. Then its row in `docs/roadmap.md` and `README.md` changes.
- Most games name only `bloodbit`. Put helpers there when a game needs a value from below (`bloodbit.vec3`). Blood has no names for types of other packages, so a game that writes `geo.Vec3` in a function needs `geo` as well.
- `Scene` is plain data and knows no graphics card, so tests need no mocks. `sync.blood` alone hands it to the stage.
- The renderer knows only `stage`. It never sees `bloodbit` or `engine`.
- Almost no comments; `///` says what a thing is for. Short words. "Colour", not "color".
- bloodbit is under the MIT licence. Versions are exact. New work of others goes into `THIRD_PARTY.md` with its licence before it goes into the code.
- The numbers of the uniform block `Frame` are in two places: `packages/render/shaders/frame.glsl` and `Renderer.write_eye` with `push_lights`. Change both.

## Traps

- Depth is reversed: near is 1 and far is 0. `gl_Position.y` turns round at the end of the vertex shader.
- Colours in `stage.Lamp` and `Standard` are those of the screen. The colours of mesh corners go to the shader as they are.
- `std.Unsafe` cannot be in a bundle, so each `main` names it beside `bloodbit.Machine`.
- Trait functions cannot have `needs`. What a game wants from the machine goes into a list in `App`, and the loop does it.
