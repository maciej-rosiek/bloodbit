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
| bells | 2320 | 3696 | 62 % |
| chrome | 1946 | 3378 | 57 % |
| city | 2371 | 4345 | 54 % |
| coins | 4194 | 4196 | 99 % |
| cube | 537 | 1520 | 35 % |
| hero | 1557 | 3584 | 43 % |
| lights | 1209 | 2238 | 54 % |
| materials | 2014 | 3255 | 61 % |
| mist | 2180 | 3490 | 62 % |
| paint | 2319 | 2637 | 87 % |
| pick | 1594 | 3573 | 44 % |
| shapes | 1553 | 2978 | 52 % |
| tree | 1247 | 2299 | 54 % |
| tweens | 1126 | 2707 | 41 % |
| walk | 1713 | 3524 | 48 % |
| **all** | 27880 | 47420 | 58 % |
