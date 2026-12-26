# What a new agent can do

Five fixed tasks ([#111](https://github.com/maciej-rosiek/bloodbit/issues/111)) say whether the engine is easy for an agent that never saw it. Do them again before a version, and after a large change of the documents.

## How

- Each agent gets a folder that `tools/new.sh` made, the words of one task, and nothing else. It begins with the `AGENTS.md` there. No recipe, unless the run tests the recipes.
- It changes only the game. It stops after about 60 calls of tools.
- At the end it says what is true of the list "Done" in [games.md](games.md#the-way-of-a-game), each thing that it searched for and did not find, each wrong turn and what would have prevented it, and what it built although the engine has it.
- Each problem is repaired or gets an issue. The words that found nothing go into [tasks.md](tasks.md).

## The tasks

1. **platformer**: a jump and run game in 2D: at least three platforms, coins to collect, spikes that hurt, a way to win and a way to lose, and start again.
2. **shooter**: a shooter in first person: a yard with walls and some cover, enemies that come nearer and hurt, shooting with an aim mark, health, a score, a way to win and to lose, and start again.
3. **defence**: a tower defence game: enemies come in waves along a path, the player places towers with money, towers shoot by themselves, the numbers of towers and waves are in a text file, a way to win and to lose, and start again.
4. **puzzle**: a sliding-block or light-switch puzzle (your choice) with a start screen, three levels, undo, a count of moves, a best result for each level that stays after the game closes, and a pause menu.
5. **adventure**: a small adventure in third person with an animated figure downloaded from the internet (free licence): it walks, runs and jumps on uneven ground with some steps, has footstep or jump sounds, collects three things and brings them to a goal within a time limit. A way to win and to lose, and start again.

## Results

"Made" means: the game can be won and lost, its tests pass, and `check` finds no fault. Nobody asked a person whether it is fun.

| When | Task | Made | Calls | Tokens | Minutes |
| --- | --- | --- | --- | --- | --- |
| 26 December 2026, `31018a1`, Claude Opus 5.6 | platformer | yes | 45 | 145,000 | 13 |
| | shooter | yes | 54 | 203,000 | 13 |
| | defence | yes | 44 | 170,000 | 13 |
| | puzzle (cannot be lost) | yes | 51 | 163,000 | 9 |
| | adventure | yes | 57 | 185,000 | 14 |

**Read these numbers with care.** All five agents ran at the same time on one computer. They also had the older `AGENTS.md` of the engine in their context, with the words to ignore it, so they knew more than a true newcomer. No run was repeated, and there is no run from before the new documents to compare with.

What they found and what was repaired: files beside the code are missing in a finished game, which `pack` and `web` now say, `click` took only one word of a button, `game` as the name of a game and as a step gave no answer, an empty list was "no value", promises broke after `app.start_again()`,
a `Trial` did not start again and could not do an action of the mouse, `api` did not know a call as a game writes it, and about twenty questions had no answer in `tools/bit how`. The five games became the [recipes](games.md#recipes).
