# How long a game is

Characters of each example here and in three.js, without comments and without the spaces before a line. `tools/check.sh` fails when an example is
longer than its twin, or more than 10 % longer than in this table. `tools/bit sizes write` writes the table again.

The twins are in `compare/three`, written for three.js 0.187.0. All ran in a browser and show the same scene. `hero` needs `Knight.glb` beside it, from
https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0 (CC0); it is not in this repository, because the engine reads its own form.
Examples without a twin use what three.js alone does not have: bodies, voxels, entities, particles, words in the world, pictures of pixels, or drawing that the card decides.

**Length that comes from the language**, in these 15 examples:

- `bloodbit.` before each type and function: 5 % of all characters. Blood has no way to use the names of another package without it.
- The function `main`, about 115 characters in each game: only `main` may allow the use of C libraries, so the engine cannot do it.

| Example | bloodbit | three.js | Part |
| --- | ---: | ---: | ---: |
| bells | 2309 | 3696 | 62 % |
| chrome | 1884 | 3378 | 55 % |
| city | 2371 | 4345 | 54 % |
| coins | 3751 | 4196 | 89 % |
| cube | 537 | 1520 | 35 % |
| hero | 1546 | 3584 | 43 % |
| lights | 1198 | 2238 | 53 % |
| materials | 2003 | 3255 | 61 % |
| mist | 2180 | 3490 | 62 % |
| paint | 2119 | 2637 | 80 % |
| pick | 1583 | 3573 | 44 % |
| shapes | 1543 | 2978 | 51 % |
| tree | 1236 | 2299 | 53 % |
| tweens | 1116 | 2707 | 41 % |
| walk | 1713 | 3524 | 48 % |
| **all** | 27089 | 47420 | 57 % |
