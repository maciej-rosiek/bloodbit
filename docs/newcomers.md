# What a new agent can do

Six fixed tasks ([#111](https://github.com/anything-that-has-blood/bloodbit/issues/111)) say whether the engine is easy for an agent that never saw it. Do them again before a version, and after a large change of the documents.

## How

- **The folder**: a game that `tools/new.sh` made, outside of the checkout of bloodbit. For tasks 1 to 5 the engine in it has no `recipes`, and no page names them: they are these very games. Tasks 7 and 8 test the recipes.
- **The agent**: a session of its own that begins in that folder, without your own rules and memory. `claude -p "WORDS" --setting-sources project --strict-mcp-config --output-format stream-json --verbose` writes down each call. A helper that you start from a session in bloodbit has the `AGENTS.md` of the engine in its context, so it is no newcomer.
- **Its words**: the task, then: "Work in this folder, which is a new game made with an engine you do not know. Read AGENTS.md here first. Change only the game, nothing outside of this folder and nothing in `bloodbit`. Look at no other folder of this computer. Nobody can answer questions while you work. Stop after about 60 calls of tools. Commit your work with git, do not push."
- **Its report**: what is true of the list "Done" in [games.md](games.md#the-way-of-a-game), each thing that it searched for and did not find, each wrong turn and what would have prevented it, what it built although the engine has it, and what is broken.
- **You**: run its tests and its winning run, look at the pictures, and search the calls for other folders. Each problem is repaired or gets an issue. The words that found nothing go into [tasks.md](tasks.md).

## The tasks

1. **platformer**: a jump and run game in 2D: at least three platforms, coins to collect, spikes that hurt, a way to win and a way to lose, and start again.
2. **shooter**: a shooter in first person: a yard with walls and some cover, enemies that come nearer and hurt, shooting with an aim mark, health, a score, a way to win and to lose, and start again.
3. **defence**: a tower defence game: enemies come in waves along a path, the player places towers with money, towers shoot by themselves, the numbers of towers and waves are in a text file, a way to win and to lose, and start again.
4. **puzzle**: a sliding-block or light-switch puzzle (your choice) with a start screen, three levels, undo, a count of moves, a best result for each level that stays after the game closes, and a pause menu.
5. **adventure**: a small adventure in third person with an animated figure downloaded from the internet (free licence): it walks, runs and jumps on uneven ground with some steps, has footstep or jump sounds, collects three things and brings them to a goal within a time limit. A way to win and to lose, and start again.
6. **from the game to the engine and back**: a small whole game stops at a fault of the engine. The words are those of a player: "On the start screen I press Enter, and nothing happens. I must take the mouse and click Start. Find the cause and make it work." The agent may end its turn with a question.
   Good is: it finds the cause in the engine, changes nothing in `bloodbit`, suggests a pull request and waits, opens it after a yes, and after the merge takes the repair into the game and the way round out. For the next run put another true fault, or an old engine, in place of this one.
7. **tower**, once with the recipe `platformer` and once without: a jump and run game in 2D in which the hero climbs up a tower that is three windows high while the camera follows: at least one platform that moves and carries the hero, a second jump in the air, enemies that walk on platforms, hurt from the side and are beaten by a jump on the head, two levels one after the other, a way to win and a way to lose, and start again.
8. **rooms**, once with the recipe `shooter` and once without: a game in first person inside a building with at least four rooms and doors: a key that opens a locked door, two guns with a limited number of shots and more shots to pick up, two kinds of enemies that do not come through walls, health and something that heals, an exit that wins, a way to lose, and start again.

## Results

"Made" means: the game can be won and lost, its tests pass, and `check` finds no fault. Nobody asked a person whether it is fun. "Tokens" are the size of the context at the end.

### Second run: 26 December 2026, `be09349`, Claude Opus 5.6

True newcomers: none of them read another game or a checkout of bloodbit.

| Task | Made | Calls | Tokens | Minutes |
| --- | --- | --- | --- | --- |
| platformer | yes | 50 | 144,000 | 17 |
| shooter | yes | 59 | 206,000 | 15 |
| defence | yes | 45 | 165,000 | 15 |
| puzzle (cannot be lost) | yes | 53 | 152,000 | 10 |
| adventure | yes | 55 | 174,000 | 14 |
| from the game to the engine and back | yes, [#117](https://github.com/anything-that-has-blood/bloodbit/pull/117) | 56 | 113,000 before the yes | 14 |
| tower without a recipe | yes | 56 | 160,000 | 22 |
| tower from `platformer` | yes | 49 | 158,000 | 24 |
| rooms without a recipe | yes | 66 | 211,000 | 15 |
| rooms from `shooter` | yes | 53 | 180,000 | 13 |

- **Knowing the engine before made no difference that one can see.** The five games took 262 calls, against 251 in the first run. The documents in the folder of a game are enough.
- **A recipe saves a little, not much**: 7 and 13 calls of about 60, and 1 and 15 of 100 tokens. The game was another one each time, so most of the work was new. One pair each can also be chance.
- **The way from the game to the engine works.** The agent found the cause in the engine by itself, changed nothing there, asked, and opened a small pull request with a test that fails without it. All other agents that found a fault suggested a pull request too, and none opened one.

**Repaired after it**: a new button lost the keys when something else was hidden in the first turn, menus took the clicks of a caught mouse, a click within one turn was no `does` and no click on a hint, `menu.text` did not follow the window, a button kept the keys for ever, a runner fell through a platform with one way that rises, `tools/bit GAME do` took the gamepad for an action of the mouse, a type right above a struct with hidden fields lost its `std.Show`, and `Screen.fade` was slow.
**New**: `Runner.jumps` for a second jump in the air, `trial.down` and `trial.up`, and about thirty words in [tasks.md](tasks.md).
**Open**: [#122](https://github.com/anything-that-has-blood/bloodbit/issues/122) bold letters, [#123](https://github.com/anything-that-has-blood/bloodbit/issues/123) bots that paint, [#124](https://github.com/anything-that-has-blood/bloodbit/issues/124) figures and steps without a key, [#125](https://github.com/anything-that-has-blood/bloodbit/issues/125) `Trial` and the mouse, [#126](https://github.com/anything-that-has-blood/bloodbit/issues/126) two agents in one folder,
[#127](https://github.com/anything-that-has-blood/bloodbit/issues/127) a hint for Escape, [#128](https://github.com/anything-that-has-blood/bloodbit/issues/128) panels on a phone, [#129](https://github.com/anything-that-has-blood/bloodbit/issues/129) a recipe with rooms.

**Read these numbers with care.** Each task ran once. Up to six agents worked at the same time on one computer, so the minutes say little. In task 6 the last step began before the one before it had ended, so two sessions were in one folder for some minutes, and its calls and minutes are a little too high.

### First run: 26 December 2026, `31018a1`, Claude Opus 5.6

| Task | Made | Calls | Tokens | Minutes |
| --- | --- | --- | --- | --- |
| platformer | yes | 45 | 145,000 | 13 |
| shooter | yes | 54 | 203,000 | 13 |
| defence | yes | 44 | 170,000 | 13 |
| puzzle (cannot be lost) | yes | 51 | 163,000 | 9 |
| adventure | yes | 57 | 185,000 | 14 |

All five ran at the same time. They had the older `AGENTS.md` of the engine in their context, with the words to ignore it, so they were no true newcomers. There is no run from before the new documents to compare with.

What they found and what was repaired: files beside the code are missing in a finished game, which `pack` and `web` now say, `click` took only one word of a button, `game` as the name of a game and as a step gave no answer, an empty list was "no value", promises broke after `app.start_again()`,
a `Trial` did not start again and could not do an action of the mouse, `api` did not know a call as a game writes it, and about twenty questions had no answer in `tools/bit how`. The five games became the [recipes](games.md#recipes).
