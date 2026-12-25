# bloodbit

A small 3D game engine in [Blood](https://blood-lang.org), made for agents: no editor, only code, text and pictures.
A game is one struct with two functions. `start` builds the scene, and `turn` comes before each frame.

![Spheres, bricks and glass](docs/pictures/materials.png)

## Start

You need `git`, `cmake`, `ninja`, a C++ compiler and `curl`; [`tools/setup.sh`](tools/setup.sh) names the packages of your system. It gets Blood itself.

```sh
git clone https://github.com/maciej-rosiek/bloodbit.git && cd bloodbit
sh tools/setup.sh      # once
sh tools/run.sh cube   # builds an example and opens it
```

Your own game, with bloodbit as a Git submodule:

```sh
sh tools/new.sh ../my-game
cd ../my-game && sh bloodbit/tools/setup.sh && sh run.sh
```

| System | State |
| --- | --- |
| Linux (Wayland, X11) | works, checked by the CI |
| Windows, macOS, web | [in progress](https://github.com/maciej-rosiek/bloodbit/issues/1) |

## A whole program

A cube turns, a sun throws shadows, and the mouse moves the camera: [`examples/cube`](examples/cube/cube.blood).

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

## Examples

| | | |
| --- | --- | --- |
| [![Shapes](docs/pictures/shapes.png)](examples/shapes/shapes.blood)<br>**[shapes](examples/shapes/shapes.blood)**: ready shapes and your own meshes | [![Materials](docs/pictures/materials.png)](examples/materials/materials.blood)<br>**[materials](examples/materials/materials.blood)**: roughness, metal, textures, glass | [![Lights](docs/pictures/lights.png)](examples/lights/lights.blood)<br>**[lights](examples/lights/lights.blood)**: sun, point and spot lights with shadows |
| [![Tree](docs/pictures/tree.png)](examples/tree/tree.blood)<br>**[tree](examples/tree/tree.blood)**: nodes that carry nodes | [![Tweens](docs/pictures/tweens.png)](examples/tweens/tweens.blood)<br>**[tweens](examples/tweens/tweens.blood)**: smooth changes of place, turn, size and colour | [![Pick](docs/pictures/pick.png)](examples/pick/pick.blood)<br>**[pick](examples/pick/pick.blood)**: what is below the mouse |
| [![Walk](docs/pictures/walk.png)](examples/walk/walk.blood)<br>**[walk](examples/walk/walk.blood)**: first person | [![Coins](docs/pictures/coins.png)](examples/coins/coins.blood)<br>**[coins](examples/coins/coins.blood)**: a small game with keys, labels and an own shader | [![Bells](docs/pictures/bells.png)](examples/bells/bells.blood)<br>**[bells](examples/bells/bells.blood)**: sound that comes from a place, with an echo |
| [![Paint](docs/pictures/paint.png)](examples/paint/paint.blood)<br>**[paint](examples/paint/paint.blood)**: a menu with sliders, a field and a check | [![Swarm](docs/pictures/swarm.png)](examples/swarm/swarm.blood)<br>**[swarm](examples/swarm/swarm.blood)**: 100,000 moving things on all threads | [![Speed](docs/pictures/speed.png)](examples/speed/speed.blood)<br>**[speed](examples/speed/speed.blood)**: motion blur, and views of what the renderer knows |
| [![Mist](docs/pictures/mist.png)](examples/mist/mist.blood)<br>**[mist](examples/mist/mist.blood)**: fog, glow (bloom) and dark corners (ambient occlusion) | | |

Move a thing, in one line:

```blood
app.scene.tween(ball, .Move(bloodbit.vec3(3.0, 0.3, 0.0)), bloodbit.Motion { seconds: 2.0, ease: .Bounce, repeat: .BackAndForth })
```

Play a sound that comes from a thing:

```blood
let hit = app.sound("assets/hit.ogg")
let _ = app.play(hit, bloodbit.Playback { from: ball, volume: 0.7 })
```

## More

- [AGENTS.md](AGENTS.md): commands, facts and rules for agents and other contributors.
- [docs/roadmap.md](docs/roadmap.md): what exists and what comes next. [docs/release.md](docs/release.md): what version 1.0 needs.

## Licence

MIT, see [LICENSE](LICENSE). Some parts are the work of others and keep their licences: [THIRD_PARTY.md](THIRD_PARTY.md).
Give both files to the players with your game. Your game can have any licence.
