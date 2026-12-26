# <img src="packages/bit/site/drop.svg" height="32" alt=""> bloodbit

[![Linux and Windows](https://github.com/anything-that-has-blood/bloodbit/actions/workflows/check.yml/badge.svg?branch=main)](https://github.com/anything-that-has-blood/bloodbit/actions/workflows/check.yml)
[![macOS](https://github.com/anything-that-has-blood/bloodbit/actions/workflows/check-macos.yml/badge.svg?branch=main)](https://github.com/anything-that-has-blood/bloodbit/actions/workflows/check-macos.yml)
[![Site](https://github.com/anything-that-has-blood/bloodbit/actions/workflows/site.yml/badge.svg?branch=main)](https://anything-that-has-blood.github.io/bloodbit/)
[![Tests](https://img.shields.io/endpoint?url=https://anything-that-has-blood.github.io/bloodbit/tests.json)](https://github.com/anything-that-has-blood/bloodbit/actions/workflows/check.yml)
[![Examples](https://img.shields.io/endpoint?url=https://anything-that-has-blood.github.io/bloodbit/examples.json)](https://anything-that-has-blood.github.io/bloodbit/examples/)
[![Blood 0.0.23](https://img.shields.io/badge/Blood-0.0.23-b81937)](https://github.com/anomalyco/blood)
[![MIT licence](https://img.shields.io/badge/licence-MIT-blue)](LICENSE)

A game engine for 3D and 2D, made for agents and written in [Blood](https://blood-lang.org). Tell an agent what game you want: it writes the game, plays it, looks at the picture and repairs what is wrong. There is no editor, only code, text and pictures.

## Games to play in your browser

| [![A mech fires a rocket at an alien in wet ruins](docs/shots/temple.png)](https://anything-that-has-blood.github.io/bloodbit/temple/) | [![A meteor hits the towers of a city by a river](docs/shots/mayor.png)](https://anything-that-has-blood.github.io/bloodbit/mayor/) |
| :-- | :-- |
| [**Forgotten Temple**](https://anything-that-has-blood.github.io/bloodbit/temple/): fight more and more aliens, take gems and choose new weapons | [**mayor**](https://anything-that-has-blood.github.io/bloodbit/mayor/): build a city, then let a meteor, an earthquake or a tornado break it |
| [![A brick house full of holes, a van, and a water tower that falls](docs/pictures/breach.png)](https://anything-that-has-blood.github.io/bloodbit/breach/) | [![A land of blocks with red trees](docs/pictures/tarn.png)](https://anything-that-has-blood.github.io/bloodbit/tarn/) |
| [breach](https://anything-that-has-blood.github.io/bloodbit/breach/): shoot the house, and what loses its hold falls | [tarn](https://anything-that-has-blood.github.io/bloodbit/tarn/): dig, build, and survive the night |
| [![A small figure of pixels above a cave](docs/pictures/underbough.png)](https://anything-that-has-blood.github.io/bloodbit/underbough/) | [![A walker with a lantern in falling leaves](docs/pictures/stroll.png)](https://anything-that-has-blood.github.io/bloodbit/stroll/) |
| [underbough](https://anything-that-has-blood.github.io/bloodbit/underbough/): caves below an old tree | [stroll](https://anything-that-has-blood.github.io/bloodbit/stroll/): 10,000 leaves and one lantern |

There are [more than 60 others](https://anything-that-has-blood.github.io/bloodbit/examples/).

## What it has

| Part | What is there |
| --- | --- |
| **Light** | [ray tracing and path tracing](https://anything-that-has-blood.github.io/bloodbit/rays/) with global illumination, reflections and glass, on cards with and without ray queries; [hundreds of lights](https://anything-that-has-blood.github.io/bloodbit/relight/), cascaded shadows, HDR sky, [2D global illumination](https://anything-that-has-blood.github.io/bloodbit/glow/) |
| **Picture** | Vulkan and WebGPU, PBR materials, [your own shaders](https://anything-that-has-blood.github.io/bloodbit/shore/), [bloom, fog, ambient occlusion](https://anything-that-has-blood.github.io/bloodbit/mist/), [depth of field](https://anything-that-has-blood.github.io/bloodbit/studio/), motion blur, SMAA, [upscaling with FSR 1, or DLSS as an add-on on Linux](docs/drawing.md#fewer-pixels), GPU particles, decals |
| **Large scenes** | [GPU-driven drawing](docs/drawing.md), instancing, occlusion culling, automatic levels of detail, [meshes with millions of triangles](https://anything-that-has-blood.github.io/bloodbit/rocks/), [terrain](docs/land.md) |
| **ECS and threads** | [entities in tight arrays with systems on all threads](docs/ecs.md), [a job system](docs/jobs.md), loading while the game runs |
| **Physics** | [rigid bodies, joints, motors, ray casts, character controller](docs/bump.md), [2D physics and water](docs/pixel.md), [voxel worlds that break](docs/voxel.md), [buildings that fall down and burn](docs/wreck.md) |
| **Networking** | [rollback multiplayer](docs/peers.md) for 2 to 8 players, the same state on each computer; you bring the connection |
| **Animation** | skeletons, blending, inverse kinematics, [clips for another skeleton](docs/assets.md#clips-for-another-skeleton), tweens |
| **World and AI** | [pathfinding and crowds](docs/ways.md), [people with a day and needs](docs/folk.md), [quests and dialogue](docs/story.md), [abilities and loot](docs/rules.md), [saves](docs/saving.md) |
| **2D** | [pixel art, tile maps, 2D light](docs/pixel.md), [sprites, atlases, parallax](docs/drawn.md), [levels from Tiled and LDtk](docs/building.md#levels-from-tiled-and-ldtk) |
| **Sound and menus** | [3D sound, echo, music in layers](docs/sound.md), [menus](docs/menus.md), keys, gamepad and touch, [languages, subtitles, screen reader](docs/people.md) |
| **Assets** | [glTF, FBX, OBJ, Blender](docs/assets.md), search and download of free assets with one command |
| **For agents** | [play, look, measure and test with one command](docs/games.md#the-loop), hot reload, [record and replay, time travel](docs/judge.md#time-back-to-the-cause-several-ways-old-tapes), [bots that play your game](docs/games.md#the-loop) |

[The roadmap](docs/roadmap.md#have) has the whole list, and also what is missing.

**Measured** on an RTX 3070: 100,000 boxes in 0.85 ms, 47,600 trees with shadows in 9.2 ms, a million entities in about 1.2 ms. [Speed and size](docs/measures.md) has all numbers, also beside three.js and Godot.

## A whole game

```rust
namespace cube

struct Cube { cube: bloodbit.Node }

impl bloodbit.Game for Cube {
    fn start(mut app: bloodbit.App) -> Cube {
        app.orbit(distance: 5.0, target: .{ y: 0.8 })
        app.scene.sun()
        app.scene.plane(12.0, 12.0, colour: 0xced4da)
        Cube { cube: app.scene.box(1.0, 1.0, 1.0, colour: 0xe8590c, roughness: 0.35, at: .{ y: 1.0 }) }
    }

    fn turn(mut me: Cube, mut app: bloodbit.App) { app.scene.turn_by(me.cube, y: app.seconds) }
}

pub fn main() -> u8 needs { std.sys.Host } { provide { std.Unsafe, bloodbit.Machine } { bloodbit.play<Cube>() } }
```

This is [examples/cube/cube.blood](examples/cube/cube.blood): [an orange cube that turns](https://anything-that-has-blood.github.io/bloodbit/cube/). `start` builds the scene, and `turn` comes before each frame. A changed line is a picture after about 3 seconds, and a game needs about [half of the characters](docs/sizes.md) that the same scene needs in three.js.

## Make a game

Say this to your agent:

> Set up bloodbit from github.com/anything-that-has-blood/bloodbit and make a game with me.

Or do it yourself: [get started](docs/start.md), then [make a game](docs/games.md). Read the documentation at **https://anything-that-has-blood.github.io/bloodbit/docs/**.

## Status

bloodbit is not 1.0 yet, and Blood is pre-alpha: calls can still change. The same game runs on Linux, macOS, Windows and in the browser; [the page of the platforms](docs/platforms.md) says how each one was tried. [The roadmap](docs/roadmap.md) says what comes next.

## Work on bloodbit

People and agents begin in [AGENTS.md](AGENTS.md).

## Licence

[MIT](LICENSE). Your game can have any licence. Some parts are the work of others and keep their licences: give [THIRD_PARTY.md](THIRD_PARTY.md) and [LICENSE](LICENSE) to the players with your game.
