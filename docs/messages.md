# Messages: a program or a page round the game

Another program can say what happens in a game, and hear what the player does there: a server, a script, a page with the game in it. The engine has only the door. Connections, accounts and the state of the
world belong to the program outside. [`examples/errands`](../examples/errands/errands.blood) is a market square that is played like this.

```blood
for line in app.messages() { me.obey(mut app, line) }      // in `turn`: what came since the last one, in its order
app.post("clicked ada")                                    // to the outside
```

- A message is one line of text. JSON is a good form: `@derive(std.Json) struct Errand { who: str, to: str = "" }`, then `std.json.decode<Errand>(line)` and `std.json.encode(news)`.
- `app.scene.go(ada, map.path(at, door), speed: 1.6)` lets somebody walk there by one call, and `scene.arrived()` says when to answer. `app.look_after(ada)` shows the player who is meant.
- While a menu of `app.pause` stands before the game, messages wait for the next turn.
- Say `app.post("ready")` in `start`. Then the other side knows when it can send what the game must know first.
- Messages are input, like keys: a tape has them, so `load`, `same` and a report after a crash play them again. A report shows them to whoever reads it, so send no secrets.

## A program

`BLOODBIT_MESSAGES=1` opens the door: standard input goes in, standard output comes out. Errors and notes of the engine go to standard error.

```sh
(echo '{"who":"ada","to":"forge","does":"Mends a gate"}'; cat) | BLOODBIT_MESSAGES=1 dist/errands
```

The other program must read what the game says, or the game waits when the pipe is full. When that program ends, the game goes on. Phones have no such door.

## A page

```js
document.addEventListener("bloodbit", () => {              // the door is open; put this script into web/head.html
    bloodbit.onmessage = (line) => console.log(line);
    bloodbit.send({ who: "ada", to: "forge" });            // a text, or a value that becomes JSON
});
```

A page that shows the game in a frame uses `postMessage`, both ways with `{ bloodbit: ... }`:

```js
addEventListener("message", ({ source, data }) => { if (source === frame.contentWindow) hear(data.bloodbit); });
frame.contentWindow.postMessage({ bloodbit: { who: "ada", to: "forge" } }, "https://games.example.com");
```

The game hears only a page of its own origin. Another one must stand in its `web/head.html`: `<meta name="bloodbit-parent" content="https://my.example.com">`.
A page in a hidden tab stands still, and all messages come in the first turn after it.

## Tests

- `tools/bit errands 'message {"who": "ada", "to": "forge"}' wait 4` sends one, and the answer has a line `posted ...` for what the game said.
- In Blood: `trial.turn([.Message("...")])`, then `trial.app.posted()`.
- In a file of `BLOODBIT_HANDS`: `10 message {"who":"ada","to":"forge"}` in frame 10.
