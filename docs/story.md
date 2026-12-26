# Stories as text

Two packages that a game can take: `story` reads and plays a story, without a window. `talk` shows it in a box. The example [`tale`](../examples/tale/town.talk) uses all of this page.

```
people Guard, Smith
begins gate
given coins = 3
let polite = false

quest ring "The lost ring"
    ask: Ask at the forge
    find: Look in the grass

== gate
Guard (angry): Halt! The gate is [b]shut[/]. #halt voice
* By whose order? #order
    Guard: The smith's. #smith
+ if coins >= 2: Here, {coins} coins. -> bribe #pay
+ I come back later. -> end #later
quest ring ask

== bribe
send open_gate
if ring is done and not polite:
    Guard: You again. #again
else:
    Guard: Go in. #go
set polite = true
```

| Line | What it does |
| --- | --- |
| `== gate` | begins a scene. At its end the talk ends |
| `Guard (angry): words #id` | somebody says something, in a mood. Without a name nobody says it; such words that have a `: ` in them begin with `: ` |
| `* words -> scene` | a choice that is gone when it was taken. What stands further in belongs to it. Without `->` the story goes on after the choices |
| `+ words` | a choice that stays |
| `* if coins > 2: words` | a choice with a condition |
| `if`, `else if`, `else:` | what stands further in happens only then |
| `-> gate`, `-> end` | goes to a scene, or ends the talk |
| `set coins = coins - 1` | changes a value of the story |
| `send open_gate` | tells it to the game: `if me.talk.story.took("open_gate") { ... }` |
| `quest ring find` | goes to a step of a quest. Each quest has the last step `done` |
| `# words` | a remark, not for the player |

Before the first scene: `let` makes a number, `true` or `false`, or a `"text"`. `given` is one that the game changes. `begins` has the scenes that the game begins; without it that is the first one. `people` has all names, so that a wrong one is found.

Conditions have `==`, `!=`, `<`, `>`, `<=`, `>=`, `and`, `or`, `not`, sums and brackets, `ring is find`, `ring reached find` (this step or a later one) and `seen gate` (the player was in this scene before).

## In the game

```blood
struct Town { talk: talk.Talk }

fn start(mut app: bloodbit.App) -> Town {
    let said = talk.open(mut app, "town")              // assets/town.talk
    said.person("Guard", 0x8cb8ff, "assets/guard.png")
    Town { talk: move said }
}

fn turn(mut me: Town, mut app: bloodbit.App) {
    me.talk.turn(mut app)
    if me.talk.busy() { return }
    if app.input.did("talk") { me.talk.begin(mut app, "gate") }
}
```

- The box shows the letters one by one (`talk.pace` in a second). The player has "Go on", "By itself", "Skip" (stops at the first line that is new), and "Before" with all that was said. Keys, mouse, fingers, gamepad and the screen reader of a browser work.
- `me.talk.story` is the story: `put("coins", .Number(3.0))`, `number("coins")`, `truth("polite")`, `step("ring")`, `go_on("ring", "find")`. `me.talk.tasks(mut app)` are the open quests with what is to do now.
- **Save:** `app.save("story", me.talk.story.memory)`, and in `start` `said.story.memory = app.saved<story.Memory>("story") ?? said.story.memory`. A talk in the middle is not in it.
- A box of your own: use only the package `story`. `story.Talk` has `now`, `next()`, `choose(0)`, and works in a test without a window.

## Other languages

The name after `#` is the name of the line in the [file of languages](people.md): `#halt` in the scene `gate` is `halt` in the table `[de.gate]`. Quests are `ring` and `ring_find` in `[de.quest]`, names stand in `[de.people]`, and the buttons in
`[de.talk]` (`next`, `auto`, `hurry`, `past`, `close`). `tools/bit GAME check words` finds what is missing.

`#halt voice` also plays `voices/gate.halt.ogg` beside the story. There is one voice for all languages.

## What is checked

`tools/bit story GAME` goes all ways through the story and tells, with the line:

- lines that nobody can reach, and choices whose condition is never true;
- places where all choices can be gone and nothing comes after them;
- scenes, values, quests, steps and people that do not exist, with the likely name; sums that do not fit;
- lines without an `#id`, when others have one.

What the game decides (`given` values and the steps of quests) counts as open, so both ways are taken. A story that counts without an end has too many moments; then it looks at 50,000 of them, says so, and does not call a line unreachable.
The box tells the same in `app.faults` at each start, and also each line of the first language that is too long for it.
