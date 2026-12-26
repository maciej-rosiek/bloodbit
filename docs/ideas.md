# Ideas: what no other engine gives an agent

Ideas from December 2026. 1 to 8 are now in [roadmap.md](roadmap.md), which counts for what gets built; 9 to 12 are not decided. Commands in this page do not exist yet, unless it says so.

**The goal: one sentence goes in, and a game comes out with the proof that it can be won, that it feels right, and that it runs everywhere.**

## What the research says

1. **The large engines give agents hands.** [Unreal 5.9](https://dev.epicgames.com/documentation/unreal-engine/unreal-engine-5-9-release-notes) has an MCP server with
   tools for profiles, assets and production, all experimental. Unity has a [command line and an API for agents](https://unity.com/blog/unite-seoul-keynote-2026-recap), and [prefers the command line](https://zenn.dev/erimgarak/articles/aaf8824ca1bd0f?locale=en)
   for agents with a terminal. So `tools/bit` is the right form, and hands alone are no advantage for long.
2. **Agents lack judgement, not code.** The numbers below are from four studies of 2026.

| Finding | Source |
| --- | --- |
| About 3 % of compile errors or fewer, for all agent programs but one. 91 % of the faults in building scenes are missing parts and wrong places or sizes | [UnityBench-Mini3D](https://arxiv.org/pdf/2610.35980) |
| Clear menus are better than good controls in 86 % of the games | [3D GameDev Arena](https://arxiv.org/pdf/2611.24073) |
| Players prefer games whose agents tested the running game. More type checks and unit tests made the rules more correct, but not the game more liked | the same |
| Only one of four agents got generated 3D models into working games, and seldom | the same |
| Pictures helped in one benchmark (41 to 52 % solved) and not in the other. So text and pictures are both needed | [GameDevBench](https://arxiv.org/html/2602.11103v2), UnityBench-Mini3D |
| To put a game into a state and test one rule there agrees with people in 92 %, to let an agent play freely in 59 % | [GameGen-Verifier](https://arxiv.org/abs/2605.07442) |

3. **Others have our base.** [Ludra](https://github.com/ersingvn/ludra), [kega](https://github.com/soyukke/kega), [renew](https://renew-engine.github.io/renew/) and
   [loom](https://github.com/wd30x/loom-engine) run without a window, repeat their input and answer as text. kega already explores states with bots. We must go further.
4. **We are fast enough to go further.** Measured here with `tools/bit` on a busy computer: a minute of `coins` plays in 0.05 s, 30 s of `tower` (bodies with weight)
   in 0.7 s. A thousand sessions of a small game are a matter of seconds on all threads. This is the advantage to use.

## The ideas, best first

| | Idea | Gives | Base that exists | Size |
| --- | --- | --- | --- | --- |
| 1 | Bots that play (first version done, [api.md](api.md#tests-of-the-rules)) | proof that a game can be won, and how hard it is | `trial`, tapes, `same` | middle |
| 2 | Promises (done, [api.md](api.md#tests-of-the-rules)) | rules that hold in every session | `expect` | small |
| 3 | Places in words (done, [judge.md](judge.md)) | things stand where they belong | `see`, `why`, `bump` | middle |
| 4 | Feel in numbers (done, [judge.md](judge.md)) | controls and camera that feel good | `follow`, tapes | small |
| 5 | Ears (done, [judge.md](judge.md)) | sound that an agent can judge | `BLOODBIT_SOUND` | small |
| 6 | Time as a tree (done, [judge.md](judge.md)) | the cause of a fault, not only its picture | tapes, `mark` | large |
| 7 | Players send tapes ([done](shipping.md)) | each fault of a player becomes a test | `BLOODBIT_TAPE` | middle |
| 8 | Play together | multiplayer without code for the network | same input, same state | large |
| 9 | A factory for assets | generated things that fit the game | `tools/bit add` | large |
| 10 | Worlds with proof | large lands where each place can be reached | `ways`, `voxel`, the sieve | large |
| 11 | Characters that think | people who talk and act, and still repeat | tapes | large |
| 12 | A painter on top | pictures from a video model, rules from the engine | depth, normals, motion | research |

### How they fit a general engine

1. **They are tools, not parts of a game.** They live in `tools/bit`, beside `report` and `check`. A finished game contains nothing of them.
2. **Nobody must use them.** A game without a goal, a promise or a named action builds and runs as before.
3. **The engine measures, the game judges.** "The jump takes 0.9 s" is a fact for each game. "Too slow" is only said when the game set a limit.
4. **Help for one kind of game is an optional package**, as `voxel` and `pixel` are.
5. **Proof with games that differ:** a tool is done when it is useful or silent in `coins`, `pinball`, `tower`, `swarm` and `paint`. A false alarm is a fault.

| Tool | Any game | More, when the game says it | Little use for |
| --- | --- | --- | --- |
| Bots | crashes, hangs, states never seen | a goal: can it be won, how hard is it | stories; deep strategy needs a bot of its own |
| Promises | no NaN, no endless growth | its own rules | |
| Places | what overlaps, a plan as text | what must stand, what must be reached | puzzles and games of pixels |
| Feel | turns from a key to a change | limits for jump, camera, hits | games in turns |
| Ears | loudness, clipping | which sound belongs to which event | games without sound |
| Time, tapes | all of it | | tapes of an old version may not fit new code |

One rule is for all games: time, chance and answers from outside (a server, a language model) come through the engine, or the input does not repeat.
A game that breaks it still runs, but loses bots, time and tapes.

### 1. Bots that play

`tools/bit coins bots 1000` plays a thousand sessions on all threads. A bot knows the named actions of the game and its goal, and goes on from the states that
nobody saw before. The answer is short: "won in 412 of 1000, middle 48 s; 31 sessions stuck at the gate; 2 crashes, `load crash-1`". Each finding is a tape.

- Clumsy, normal and good bots give a curve of difficulty. `values` over a field shows how it moves: "with `speed` 5 a clumsy player wins never".
- The method works: a fuzzer with snapshots [solved levels of Super Mario](https://arxiv.org/abs/2111.03013) faster than a perfect player needs for them.
- Limit: bots find what is broken or unfair. They do not know what is fun.
- First step: `coins` with its goal, random bots, and one gate that never opens, which the command must find.

### 2. Promises

A game says once what must always hold: health is never below 0, the player never leaves the level, from each state there is a way to win or to lose. The engine checks
it in every turn of every run, by bots, tests and agents. A broken promise stops the run and gives the tape. A second kind puts the game into a state, plays some
turns and looks at the result.

### 3. Places in words

- **Say it**: a lamp on the table, a chair beside it that looks at it, five trees in this area with 2 m between them. The engine counts the numbers from the true shapes.
- **Ask it**: `tools/bit GAME places` lists what floats, what sticks in a wall, what has a wrong size for its kind, what nobody can reach, and prints a plan of the level as text.

This attacks the most frequent fault of good agents. We found no engine that offers it in full.

### 4. Feel in numbers

Done but for the ranges ([judge.md](judge.md)). `tools/bit GAME feel` presses each action and measures: turns until something moves, time to full speed and to a stop, height and time of a jump, how long the camera
loses the player, and whether a hit has a sound, a movement and a flash. It compares with ranges for the kind of game. The ranges must come from good games that a
person chose, and they are advice, not a test.

### 5. Ears

An agent hears nothing. `tools/bit GAME hear` tells what plays, how loud it is, what covers what, what clips, what comes too late after its cause, and paints the sound as a
picture. No engine that we read about gives this to agents.

### 6. Time as a tree

- `when ball.at.y < 0` jumps to the first turn where it is true, `who score` names the line that wrote the value last, `because` follows the chain back.
- `fork` keeps the state, not the input, and tries ten ways from one moment. Today a jump back plays the input again, which costs little in `coins` and more with many bodies.
- New code runs against all old tapes, and the answer is what differs: "the boss now dies 4 s earlier".

[Tomorrow Corporation](https://news.ycombinator.com/item?id=43115910) shows how strong this is for people. An agent could use it a hundred times in an hour.

### 7. Players send tapes

A player presses one key at a fault. The game keeps the tape with seed and version, a few kilobytes in place of a video, and sends it only when the player agrees. An agent
plays it, repairs the game, and proves the repair with all tapes of all players. A game then becomes better each night. The words that a player types stay out of the tape.

### 8. Play together

When the same input gives the same state on all systems, players exchange only their input, and the engine plays the last turns again when a message comes late (rollback).
Games need no code for it, and bots can test it with lost and late messages. [Photon Quantum](https://blog.photonengine.com/the-evolution-of-deterministic-multiplayer-photon-quantum-now-a-unity-verified-solution/) sells this for Unity.

- Done for the rules of a game that stand in one struct: [peers.md](peers.md). The scene needs no copy that way.
- Decided: networking is a large goal in [roadmap.md](roadmap.md). This way fits small groups. Many players, secrets and worlds that stay need a server that decides, so both ways are there.
- The first step is done: the CI compares the state of two games after 10,000 turns between Linux, Windows, macOS and the web (`tools/bit state`). `exp`, `pow` and `atan2` of the systems can still differ.
  [Box3D](https://box2d.org/posts/2026/06/announcing-box3d/) reaches the same result on all platforms with normal numbers, renew with fixed-point numbers.

### 9. A factory for assets

`tools/bit make "a rusty robot, 1.8 m" --onto hero` asks a service or a local model, then does what agents fail at: size, front, ground, triangles, limbs, clips, body, and
four pictures in the light of the game. One file holds the style of the game (colours, roughness, detail), and each new thing is measured against it.

- Movement from words: [Kimodo](https://huggingface.co/nvidia/Kimodo-SOMA-SEED-v1.1) has open weights with a licence for commercial use, and Unreal 5.9 uses it too. It needs "clips on any skeleton" (#22).
- A real place as a level: [Gaussian splats](https://www.cgchannel.com/2026/02/3d-gaussian-splats-are-being-added-to-the-gltf-standard/) come to glTF, and Unreal 5.9 reads them. They need a plain mesh for bodies and do not take the light of the game.
- Services cost money and need a key. The credits must say what was generated, because [Steam asks for it](https://ai-game.dev/blog/steam-ai-generated-content-disclosure).

### 10. Worlds with proof

Land, rivers, roads, towns and plants from rules and a seed, loaded in parts while the player moves, with wind and weather. A rule can demand something: "three ways into the
castle, one of them hidden". The engine makes worlds until `ways` and the bots agree. Large engines make worlds, but leave the proof to testers.

### 11. Characters that think

First without a language model: plans and habits as plain data, and `why guard` answers "he heard a step at 12.4 s and saw nobody". Then a small local model for speech.
Its answers go onto the tape like a key, so the game still repeats. It is slow, so no turn waits for it. Steam wants such content declared, with guards against illegal content.

### 12. A painter on top

[Matrix-Game 4.0](https://arxiv.org/abs/2610.27999) lets a small engine hold the rules, and a video model paints over simple shapes: 480p at 60 frames a second on an RTX 5090. We already
have depth, normals and motion of each pixel. An experiment could send them to such a model. The state stays exact and only the picture is dreamed. Too heavy for players today.

## What the large engines have and we lack

| Theme | They have | Advice |
| --- | --- | --- |
| Characters | motion matching, retargeting, limbs that reach | #22 first. It is the largest gap in what a player sees |
| Light from walls | Lumen; Surface Cache in Unity 7 | yes, #18. [Radiance cascades on surfaces](https://aevyrie.github.io/surface-cascades/) run in a browser, but need 16 to 32 ms on an Apple M5 |
| Large worlds | streaming, terrain, plants in the wind | yes, as idea 10 |
| Behaviour | StateTree, behaviour trees | yes, as plain data, idea 11 |
| Film scenes | Sequencer, Timeline | yes, as a short text: who, where, when, camera |
| Access | screen readers in Godot, sizes, colours | yes. `see` already knows the words; give them to the player too |
| Languages | tables, letters of all scripts | yes, in #25. An agent can translate, and `check` finds words that do not fit |
| Phones | all three | yes, after the web version ran on true phones |
| Virtual geometry | Nanite | yes, as a large goal, #17 |
| MCP | Unreal, Unity | a thin layer over `tools/bit`, only for agents without a shell |
| Editor, node graphs, digital humans | all | no |

## Order

1. **Base, already on the roadmap:** named actions (#25, part 7), content files (#26), one line for a character (#22, part 5). Bots need the named actions.
2. **Judgement:** 2, 1, 4, 5, 3. This is what makes bloodbit different.
3. **Time:** the comparison between systems from 8, then 6 and 7.
4. **Reach:** 8, 9, 10, 11 and light from walls. 12 stays an experiment.

**The measure for all of it:** the five fixed tasks of [release.md](release.md), done by new agents with bloodbit, Godot and Unity, with blind votes of people. An idea that does
not move these numbers goes out again.

## Not certain

- The benchmarks are new, and two of them test other engines. Whether their faults are the same here must be measured.
- The state of Unity's tools and Steam's rules come from articles, not from the companies' own pages.
- Our speeds are of two small games without pictures, each measured a few times.
