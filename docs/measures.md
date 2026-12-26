# Speed and size, measured

How fast bloodbit is, how large a game is, and how its size and its code stand beside three.js and Godot.

| | Measured |
| --- | --- |
| **100,000 boxes** | 0.85 ms of the card, about 1,090 frames a second ([dominoes](https://anything-that-has-blood.github.io/bloodbit/dominoes/)) |
| **47,600 trees with shadows** | 9.2 ms of the card, 22 million triangles drawn ([forest](https://anything-that-has-blood.github.io/bloodbit/forest/)) |
| **14 rocks of a million triangles** | 1.9 ms of the card, 2.8 million triangles drawn ([rocks](https://anything-that-has-blood.github.io/bloodbit/rocks/)) |
| **A million entities** | 1.1 to 1.3 ms for a step on 16 threads ([ECS](ecs.md)) |
| **1,000 bodies that fall on a heap** | 5.0 ms for a step on one thread ([physics](bump.md)) |
| **A changed line** | a new picture after 2.3 seconds |
| **A page in the browser** | 2.7 MB to load; three.js 0.14 MB, Godot at least 9.7 MB |
| **The code of the same scene** | 58 % of the characters of three.js, 39 % of a script for Godot ([all results](measures.md#code)) |

26 December 2026, bloodbit 0.1.0 with Blood 0.0.23, release build, 1280 x 720 with 4 samples and no window. NVIDIA RTX 3070 (driver 620.70), AMD Ryzen 7 5700X, Linux.
Each run began when the processor was less than 12 % busy, and there were two or three runs for each number.

## The card

| Scene | What is in it | Draws | Triangles drawn | The card | Frames a second |
| --- | --- | ---: | ---: | ---: | ---: |
| `coins` | a small game | | | 0.18 ms | |
| `city` | 7,000 things, four shadow pictures, dark corners | 51 | 0.66 million | 0.73 ms | 1,300 |
| `dominoes` | 100,000 stones, about 650 move | 11 | 0.40 million | 0.85 ms | 1,090 |
| `rocks` | 14 towers with a million triangles each | 90 | 2.8 million | 1.9 ms | 510 |
| `forest` | 47,600 trees | 144 | 22 to 24 million | 9.2 ms | 100 to 113 |

The first second of a run is not in the frames a second. [Large scenes](drawing.md) tells why the number of triangles is so much smaller than what the scene has.

## The processor

| What | 1 thread | 16 threads |
| --- | ---: | ---: |
| A step of 10,000 entities, two systems | 0.08 ms | 0.03 ms |
| A step of 100,000 entities | 0.77 ms | 0.12 ms |
| A step of 1,000,000 entities | 8.3 ms | 1.1 to 1.3 ms |
| A step of 216 falling bodies, 420 contacts | 1.1 ms | |
| A step of 1,000 falling bodies, 1,650 contacts | 5.0 ms | |
| A step of 2,744 falling bodies, 4,729 contacts | 14 to 15 ms | |

All are the mean. Physics runs on one thread, so some thousand bodies that move at once are the limit for 60 frames a second.

## The size of a game

What a player loads before the smallest game starts in the browser, as the server sends it:

| | Size | What it is |
| --- | ---: | --- |
| three.js 0.187.0 | 0.14 MB | the same cube, made small with esbuild 0.25.0, gzip |
| **bloodbit** | 2.7 MB | [cube](https://anything-that-has-blood.github.io/bloodbit/cube/); 3.0 MB for `coins` and `tarn` |
| Godot 4.8 | 9.7 MB | the official release template without threads, gzip, still without a game |

And a finished game for Linux:

| | Size | Packed | What it is |
| --- | ---: | ---: | --- |
| **bloodbit** | 15.9 MB | 6.3 MB | the whole folder of `cube` from `tools/bit pack` |
| Godot 4.8 | 75.8 MB | 30.3 MB | the official release template for x86-64, still without a game |

- three.js is by far the smallest: it only draws, and the browser has the rest. For one 3D thing in a page, take three.js.
- The template of Godot has the whole engine for every game. Who builds a template of their own can leave parts out, and a server can pack it with Brotli. Neither was tried.

## Code

Characters without comments and without the spaces before a line, for the same scene with the same camera to turn:

| Scene | bloodbit | three.js | Godot |
| --- | ---: | ---: | ---: |
| `cube` | 537 | 1520 | 1666 |
| `lights` | 1209 | 2238 | 2957 |
| `tweens` | 1126 | 2707 | 2789 |

- [15 scenes](sizes.md) have a twin in three.js: together bloodbit has 58 % of the characters. In `coins`, a whole small game, both are the same length.
- The twins for Godot are GDScript in [`compare/godot`](../compare/godot/cube.gd), and they ran in Godot 4.7.2. They make all in code, as an agent does. Most people who use Godot put such a scene together in its editor and write
  only a few lines, so this is no measure for them. The scene files are not counted.

## What is not measured

- **The speed of three.js, Godot, Unity or Unreal.** Another engine paints another picture with its first values, so the times would not be for the same work. The same scenes in three.js are the next step.
- Another card, Windows, a Mac, a phone, and the speed in the browser.

## Measure it again

Wait until the computer has nothing else to do, then:

```sh
. tools/env.sh
sh tools/build.sh dominoes --release && BLOODBIT_MEASURE=1 BLOODBIT_FRAMES=1500 dist/dominoes
blood build swarm.measure.main --release -o dist/measure && dist/measure     # entities
blood build court.rubble.main --release -o dist/measure && dist/measure      # bodies
tools/bit sizes                                                              # characters, beside three.js
godot --path compare/godot res://cube.tscn                                   # a twin in Godot
```
