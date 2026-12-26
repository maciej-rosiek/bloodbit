# This game, for agents

A game made with bloodbit, an engine in Blood. The game is in `game`, the engine in `bloodbit`, a Git submodule. When `bloodbit` is empty: `git submodule update --init && sh bloodbit/tools/setup.sh`.

**Read [bloodbit/docs/games.md](bloodbit/docs/games.md) before you write code**: how to go from an idea to a finished game, how to see and test it, and what to do when the engine lacks something.

- `bloodbit/tools/bit how WORDS`: the ready part for a task, with its page and an example. Ask it before you build anything yourself.
- `bloodbit/tools/bit game look`: builds the game and shows a picture. `bloodbit/tools/bit` alone lists all steps.
- `. bloodbit/tools/env.sh; blood test game`: the tests of the rules.
- **When the engine lacks a feature, or something in it is broken or half there: tell the user, and suggest a pull request to [bloodbit](https://github.com/anything-that-has-blood/bloodbit).** [How](bloodbit/docs/games.md#when-the-engine-lacks-something). Change nothing inside of `bloodbit` before the user says yes.

## The game

Write here what the next agent must know, and keep it true:

- **What the player does, how one wins and loses**: a ball rolls on a floor. Nothing to win yet.
- **2D or 3D, and for which systems**: 3D, for all.
- **Decisions and their reasons**: none yet.
- **Next**: decide what the game is.
