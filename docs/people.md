# Languages, and games for all people

`examples/coins` has all of this in few lines: three languages, larger words, subtitles, and a menu for them.

![The coin game in German with very large words and a subtitle](pictures/people.png)

## Words in a file

`app.languages("words")` in `start` reads `assets/words.toml`, with one table for each language:

```toml
[en]
language = "English"
count = "{found} of {all} {all:coin|coins}"
again = "Again"

[de]
language = "Deutsch"
count = "{found} von {all} {all:Münze|Münzen}"
again = "Noch einmal"
```

- `app.tell(control, "count", [("found", "3"), ("all", "12")])` puts the words on a label or a button. When the player changes the language, they change by themselves.
  When the game wrote other words over them with `app.say`, those stay.
- `app.word("count", [...])` gives the words as text, for all other places. `if app.language_changed() { ... }` is the turn to ask for them again.
- `{found}` is a value. `{all:coin|coins}` takes the word that belongs to the number, by the rules of the language: English and German have two forms, Polish and Russian three, Arabic six, Japanese one.
- `language` is the name of the language in its own words, for the button in the settings.
- The words of the engine are in tables of the same language: `[de.pause]` (`title`, `go_on`, `settings`, `again`, `quit`, `back`), `[de.settings]` (`sound`, `full`, `picture`, `fine`,
  `middle`, `fast`, `press`, `on`, `off`, `language`, `letters`, `normal`, `large`, `huge`, `subtitles`) and `[de.actions]` with the name of each `app.action`, and `way` for the words of `app.hints`.
  English ones are there without a table.

The player gets the language of the system, else the first one of the file. The settings have a button for another one; `app.speak("de")` does the same, and the engine keeps it. Without a window
the game has the first language, so that pictures and tests are the same on each computer. Save the file while the game runs, and the words change at once.

For the letters of each language see [Icons and languages](menus.md#icons-and-languages).

## What the player can set

`app.pause_menu()` or `app.settings(panel)` has a row for each of these when the game has a use for it:

- **Language**, with more than one in the file.
- **Size of words**: normal, large (1.25) and very large (1.5). It makes all menus larger.
- **Subtitles**: `app.subtitle(bark, "bark")` gives a sound its words, a name in the file or the words themselves. They stand on the window while the sound plays, with an arrow to the side from
  which it comes. A sound that the player is too far away to hear has none.
- **Keys and buttons**: the first key of each action. With a gamepad in the hands the same list shows and changes the buttons of the gamepad.

## Screen readers

In a browser a screen reader says which part of a menu has the keys, with its label and its state: `Sound, 100 %`. `app.announce("You found a key")` says more. The window of a computer does not
reach a screen reader yet.

## Checks

- `tools/bit GAME check words` finds words that a language does not have, places for values that differ, too few forms for numbers, and words that do not fit: it looks at the open menu in each
  language and in five windows, and with very large words.
- `tools/bit GAME check colours` finds words that are hard to read (a contrast under 3, as the WCAG counts it), and things that most people see at once but that look like what is round them to
  people who mix up red and green, or blue and yellow. One man of twelve does. A rim, another brightness or a sign repairs it.
- `check` without a word does both of them too. It looks at one place and time: open a menu first to check it, `tools/bit coins press Escape check words colours`.
- `tools/bit GAME language de look`, `letters huge look` and `eyes green look` (or `red`, `blue`) show the picture that such a player sees.
- For colours that a game chooses, a test: `assert bloodbit.least_difference([red_team, blue_team]) > 0.07`. `bloodbit.FOR_ALL_EYES` has eight that everybody can tell apart.
