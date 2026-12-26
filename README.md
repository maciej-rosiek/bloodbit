# <img src="packages/bit/site/drop.svg" height="32" alt=""> bloodbit

[![Checks](https://github.com/anything-that-has-blood/bloodbit/actions/workflows/check.yml/badge.svg?branch=main)](https://github.com/anything-that-has-blood/bloodbit/actions/workflows/check.yml)
[![Site](https://github.com/anything-that-has-blood/bloodbit/actions/workflows/site.yml/badge.svg?branch=main)](https://anything-that-has-blood.github.io/bloodbit/)
[![Tests](https://img.shields.io/endpoint?url=https://anything-that-has-blood.github.io/bloodbit/tests.json)](https://github.com/anything-that-has-blood/bloodbit/actions/workflows/check.yml)
[![Examples](https://img.shields.io/endpoint?url=https://anything-that-has-blood.github.io/bloodbit/examples.json)](https://anything-that-has-blood.github.io/bloodbit/examples/)
[![Blood 0.0.23](https://img.shields.io/badge/Blood-0.0.23-b81937)](https://github.com/anomalyco/blood)
[![MIT licence](https://img.shields.io/badge/licence-MIT-blue)](LICENSE)

A game engine for 3D and 2D, made for agents and written in [Blood](https://blood-lang.org). Tell an agent what game you want: it writes the game, plays it, looks at the picture and repairs what is wrong. There is no editor, only code, text and pictures.

[![A brick house full of holes, a van, and a water tower that falls](docs/pictures/breach.png)](https://anything-that-has-blood.github.io/bloodbit/breach/)

**[Shoot this house in your browser](https://anything-that-has-blood.github.io/bloodbit/breach/)**: what loses its hold falls. Or try one of [more than 60 others](https://anything-that-has-blood.github.io/bloodbit/examples/).

| [![A walker with a lantern in falling leaves](docs/pictures/stroll.png)](https://anything-that-has-blood.github.io/bloodbit/stroll/) | [![A land of blocks with red trees](docs/pictures/tarn.png)](https://anything-that-has-blood.github.io/bloodbit/tarn/) | [![A small figure of pixels above a cave](docs/pictures/underbough.png)](https://anything-that-has-blood.github.io/bloodbit/underbough/) |
| --- | --- | --- |
| [stroll](https://anything-that-has-blood.github.io/bloodbit/stroll/): 10,000 leaves and one lantern | [tarn](https://anything-that-has-blood.github.io/bloodbit/tarn/): dig, build, and survive the night | [underbough](https://anything-that-has-blood.github.io/bloodbit/underbough/): caves below an old tree |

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
