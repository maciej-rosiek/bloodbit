# bloodbit

A small 3D game engine in [Blood](https://blood-lang.org). A game is one struct with two functions: `start` builds the
scene, and `turn` comes before each frame. The engine draws with Vulkan. It has no editor and no big runtime.

It is young. It runs on Linux with Wayland; X11 needs one setting (see below). Other systems were not tried.

![Materials](docs/pictures/materials.png)

## Install

1. Install [Blood](https://blood-lang.org) 0.0.23, `clang` and `glslang` (it compiles the shaders when the game starts).
2. For the two C libraries: `git`, `cmake`, `ninja`, a C++ compiler, `pkg-config` and the headers of Wayland, ALSA,
   PulseAudio and PipeWire. On Arch: `pacman -S clang glslang cmake ninja wayland wayland-protocols libxkbcommon alsa-lib libpulse pipewire`.
3. Run:

```sh
git clone https://github.com/maciej-rosiek/bloodbit.git && cd bloodbit
sh tools/setup.sh      # once: builds NRI (graphics) and SDL (window, input, sound)
sh tools/run.sh cube   # builds an example and opens it
```

For windows on X11, run `X11=ON sh tools/sdl.sh` first. Nobody tried that yet.

## The first program

This is all of [`examples/cube/cube.blood`](examples/cube/cube.blood): a cube that turns, a sun with shadows, and a camera
that the mouse moves.

```blood
/// A cube turns over a floor. The mouse moves the camera.
namespace cube

pub struct Cube { cube: bloodbit.Node, orbit: bloodbit.Orbit }

impl bloodbit.Game for Cube {
    fn window() -> bloodbit.Window { bloodbit.Window { title: "Cube" } }

    fn start(mut app: bloodbit.App) -> Cube {
        let cube = app.scene.add(bloodbit.box(1.0, 1.0, 1.0), bloodbit.Standard { colour: bloodbit.hex(0xe8590c), roughness: 0.35 })
        app.scene.move_to(cube, bloodbit.vec3(0.0, 1.0, 0.0))
        let _ = app.scene.add(bloodbit.plane(12.0, 12.0), bloodbit.Standard { colour: bloodbit.hex(0xced4da) })
        let sun = app.scene.light(bloodbit.Light { kind: .Directional, energy: 1.8, shadow: true })
        app.scene.move_to(sun, bloodbit.vec3(-4.0, 6.0, 3.0))
        app.scene.look_at(sun, bloodbit.ZERO)
        let _ = app.scene.camera(bloodbit.Lens {})
        app.scene.sky = .Some(bloodbit.Sky { energy: 0.5 })
        Cube { cube, orbit: bloodbit.Orbit { target: bloodbit.vec3(0.0, 0.8, 0.0), distance: 5.0 } }
    }

    fn turn(mut me: Cube, mut app: bloodbit.App) {
        app.scene.turn_by(me.cube, bloodbit.UP, app.seconds)
        me.orbit.update(mut app)
    }
}

pub fn main() -> u8 needs { std.sys.Host } {
    provide { std.Unsafe, bloodbit.Machine } { bloodbit.play<Cube>() }
}
```

![The cube](docs/pictures/cube.png)

## A new game

```sh
sh tools/new.sh ../my-game
cd ../my-game && sh bloodbit/tools/setup.sh && sh run.sh
```

This copies [`template`](template) and puts bloodbit into the folder `bloodbit` as a Git submodule. A game needs
the package `bloodbit` in its `package.blood`, and `geo` and `stage` when its own functions name a `geo.Vec3` or a
`stage.Mesh`. A finished game needs its program and
the folder `bloodbit/packages` (shaders and font). It also needs `glslang` on the PATH, or the folder `.cache/bloodbit` with the shaders that an
earlier run of the same version compiled. `BLOODBIT_HOME` names the folder of bloodbit when it is somewhere else.

## What it has

| Part | What it does | Example |
| --- | --- | --- |
| Shapes | `box`, `sphere`, `plane`, `quad`, `cylinder`, `cone`, `torus`, `capsule`, or your own corners and triangles | [shapes](examples/shapes/shapes.blood) |
| Materials | `Standard`: colour, roughness, metal, emission, clear, cut out, unlit; pictures for colour, normals, occlusion, roughness, metal and glow | [materials](examples/materials/materials.blood) |
| Your own shaders | `scene.shader(text)` in the shading language of Godot: `vertex`, `fragment`, `light` | [coins](examples/coins/coins.blood) |
| Lights | directional, point and spot lights with soft shadows, a sky, light from everywhere | [lights](examples/lights/lights.blood) |
| Scene tree | nodes carry nodes: place, turn (quaternion), size, show, remove | [tree](examples/tree/tree.blood) |
| Cameras | `Orbit` round a place, `Walk` in first person, or your own | [walk](examples/walk/walk.blood) |
| Picking | `app.pick()`, `scene.cast(ray)`: node, place, normal, distance | [pick](examples/pick/pick.blood) |
| Tweens | place, turn, size and colour, with seven kinds of ease | [tweens](examples/tweens/tweens.blood) |
| Input | keys and mouse: held, pressed, released, moved, wheel | [coins](examples/coins/coins.blood) |
| Labels and buttons | `app.label`, `app.button`, `app.clicked`; much more in `app.ui` | [coins](examples/coins/coins.blood) |
| Picture | 4 samples for each pixel, tone mapping (neutral, filmic), exposure | all |

![Lights](docs/pictures/lights.png)
![Walk](docs/pictures/walk.png)
![Coins](docs/pictures/coins.png)

What is missing, and what comes next: [docs/roadmap.md](docs/roadmap.md).

## Good to know

- One unit is one metre, `y` is up, and a camera or a light looks along its own `-z`. Angles are in radians, but the angle of
  a `Lens` is in degrees.
- Triangles go clockwise when you look at their front.
- Nodes with the same geometry and the same material are drawn together. Make one geometry and one material, then many nodes.
- One frame has up to 64 lights beside the sun, and 24 shadow pictures for them: a point light needs 6, a spot needs 1. The
  sun has its own. A light that comes too late has no shadow.
- `start` and `turn` cannot read files, because traits in Blood are pure. `app.texture(path)` tells the engine to read a
  picture before the next frame. Paths count from the folder where the game starts.

## Pictures without a window

Each program can run hidden, for tests and for pictures. Run `. tools/env.sh` first: it puts `glslang` on the PATH.

| Variable | What it does |
| --- | --- |
| `BLOODBIT_PICTURE=out.png` | draws without a window, with turns of 1/60 s, and keeps frame 60 |
| `BLOODBIT_FRAMES=100` | stops after so many frames |
| `BLOODBIT_HANDS=file` | plays the mouse and the keys of a file, see [`packages/host/script.blood`](packages/host/script.blood) |
| `BLOODBIT_WINDOW=1` | opens a window all the same |
| `BLOODBIT_MEASURE=1` | writes the frames a second, the draws and the triangles |
| `BLOODBIT_CHECKED=1` | lets the graphics library look for mistakes |

## The packages

`bloodbit` is the one that games use. Below it: `geo` (vectors, turns, rays, colours), `stage` (what is drawn, as plain data;
meshes and shapes), `render` (the renderer), `gpu` (Vulkan through NRI), `window` (SDL), `sound` (mixer and Ogg Vorbis),
`engine` (menus, text, pictures, 3D things and sound in the shape of Godot), `host` (the main loop) and `hot` (new code in a running game).

## Licence

bloodbit is under the MIT licence, see [LICENSE](LICENSE). Parts of the engine are ports of Godot, meshoptimizer and others,
and the fonts are the work of others too. These parts keep their own licences: [THIRD_PARTY.md](THIRD_PARTY.md) names them all.

Give `LICENSE` and `THIRD_PARTY.md` to the players with each game. Your own game can have any licence.
