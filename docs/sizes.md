# How long a game is

Characters of each example here and in three.js, without comments and without the spaces before a line. `tools/check.sh` fails when an example is
longer than its twin, or more than 10 % longer than in this table. `python3 tools/sizes.py --write` writes the table again.

The twins are in `compare/three`, written for three.js 0.187.0. All ran in a browser and show the same scene. `hero` needs `Knight.glb` beside it, from
https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0 (CC0); it is not in this repository, because the engine reads its own form.
Examples without a twin use what three.js alone does not have: bodies, voxels, entities, particles, words in the world, pictures of pixels, or drawing that the card decides.

**Length that comes from the language**, in these 15 examples:

- `bloodbit.` before each type and function: 5 % of all characters. Blood has no way to use the names of another package without it.
- The function `main`, about 115 characters in each game: only `main` may allow the use of C libraries, so the engine cannot do it.

| Example | bloodbit | three.js | Part |
| --- | ---: | ---: | ---: |
| bells | 2268 | 3696 | 61 % |
| chrome | 1845 | 3378 | 54 % |
| city | 2323 | 4345 | 53 % |
| coins | 3395 | 4196 | 80 % |
| cube | 537 | 1520 | 35 % |
| hero | 1555 | 3584 | 43 % |
| lights | 1198 | 2238 | 53 % |
| materials | 1961 | 3255 | 60 % |
| mist | 2054 | 3490 | 58 % |
| paint | 2119 | 2637 | 80 % |
| pick | 1583 | 3573 | 44 % |
| shapes | 1504 | 2978 | 50 % |
| tree | 1236 | 2299 | 53 % |
| tweens | 1116 | 2707 | 41 % |
| walk | 1573 | 3524 | 44 % |
| **all** | 26267 | 47420 | 55 % |
