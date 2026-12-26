# When bloodbit 1.0 is ready

Each line is a check that a command or the CI can answer with yes or no. A line gets its tick only with a link to the run, test or picture.

## Features
- [ ] Every issue from #1 to #19 is closed, with an example, a test and a picture. A feature that a platform cannot have says so when it is asked for, and the game goes on without it.
- [ ] Three small but whole games, each made by a new agent that knows only the README: one with physics and a character, one with thousands of units, one with downloaded models, animation and sound.

## Platforms
- [x] Linux, Windows, macOS and web: the CI builds, tests, paints each example, opens a window and starts a finished game on a system without tools. Runs: [Linux](https://github.com/anything-that-has-blood/bloodbit/actions/runs/51786236452), [Windows](https://github.com/anything-that-has-blood/bloodbit/actions/runs/51784637343), [macOS](https://github.com/anything-that-has-blood/bloodbit/actions/runs/51783596271), [web](https://github.com/anything-that-has-blood/bloodbit/actions/runs/51783709622).
- [ ] Each platform ran on a real graphics card at least once, with the name of the card in `docs/platforms.md`.

## Correct
- [ ] No message from the Vulkan validation layer in any example, also with synchronisation checks.
- [ ] No example grows in memory over 20,000 frames, on the processor or on the card.
- [x] A window that is resized or minimised hundreds of times does not end the game (`tools/shake.sh`, in the checks of each push on Wayland and X11). A lost card ends it with a clear text and the code 3. [ ] Nobody moved a window to another screen or lost a true card yet.
- [x] Every reader of files (models, pictures, sounds, fonts, saves) lives through 10,000 broken files without a crash or a hang: the tests with "broken" in their name, and `sh tools/broken.sh` for the readers of `add`.
- [x] `gpu`, `render`, `window` and `host` have tests. [ ] Each repaired fault has a test that failed before.
- [x] A wrong use of the API gives an error with the name of the thing and the likely repair. No silent white picture, no crash ([`fault_tests.blood`](../packages/bloodbit/fault_tests.blood)).
- [ ] The same input gives the same state on all platforms.

## Fast
- [ ] A changed line shows in the open game in under 3 seconds; a small game starts in under 1 second.
- [ ] 10,000 nodes with 100 materials, and 100,000 moving entities, at 60 frames a second on a card of the RTX 3070 class. The numbers are in the CI history and a loss of more than 10 % fails.
- [ ] Measured against three.js and Godot with the same three scenes, with the numbers in the docs, good or bad.

## For agents
- [x] No example is longer than its three.js version ([sizes.md](sizes.md)). [ ] The public API fits in 5,000 tokens.
- [x] The fixed tasks, done by a new agent: all solved, with the number of turns, tokens and minutes written down for each version. Do them again before each version: [newcomers.md](newcomers.md).

## Ready to rely on
- [x] A [list of changes](changes.md) exists, and `tools/check.sh` compares its number with `bloodbit.VERSION`. [ ] Names of the public API are fixed, and versions follow semantic versioning.
- [x] Each public function has a line that says what it does (`tools/bit api --check`). [ ] Each package has a page of at most one screen.
- [ ] Exact versions of all libraries and of Blood, their licences, and a script that finds new versions.
- [ ] The lower packages contain only what bloodbit uses, with names of their own.
- [x] A release on GitHub with ready C libraries, so that setup compiles none: [0.1.0](https://github.com/anything-that-has-blood/bloodbit/releases/tag/v0.1.0). The CI makes [a new game on clean systems](https://github.com/anything-that-has-blood/bloodbit/actions/runs/51969756893) with it.
