# Menus

`app.menu` puts panels, words, buttons, lists and more on the window. Mouse, fingers, keys and gamepad work in all of them. The example
[`bazaar`](../examples/bazaar/bazaar.blood) uses everything on this page. The names of all calls: `tools/bit api Menu`.

## A look of your own

```blood
app.menu.style(bloodbit.Style { words: 0xf5e6c8, box: 0x2f1d12, button: 0x7d4c25, mark: 0xe9a13b, size: 17, corner: 7, font: "assets/pirata.ttf" })
```

One call in `start` changes all menus, also the hints and the pause menu. Fields that you do not name keep a dark, quiet look. `box_picture` and `button_picture` are
pictures as frames: their corners of `cut` pixels keep their size. A second value gives the look to one panel only: `app.menu.style(look, panel)`. Without a call the menus look as before.

## Phones

You do nothing for them. A point of a menu is as large as a point of the system, so 16 points are easy to read on a dense screen too. All that lies on a side or in the middle of the
window, `app.label(words, x, y)` and `menu.move_to` keep away from the notch and the bars, also after the phone turns, while the picture and a control that fills the window reach its edges. Both sides
keep the same distance, so the middle stays the middle. A press on a `menu.field` opens the keyboard above which the field stays; Enter, the back button and a press elsewhere close it.

`tools/bit GAME resize 1688 780 phone look` shows a phone that lies, `resize 780 1688 phone` one that stands: two pixels for each point, a notch, and the stick and buttons of `app.touch`.
`check menus` looks at both. Such a window is only 390 points wide, so a long row needs `menu.columns(grid, 1)` there, and with `app.fingers()` the buttons on the glass may do the work of a list.

## Lists and long words

`menu.list(panel, 300.0, 250.0)` is a column that scrolls when more is in it than fits: with the wheel, a finger, the bar, and with the keys, which bring each control into view.
`menu.text(panel, words, 330.0)` breaks long words into lines of that width, and shorter ones as long as the window is narrower.

## The mouse and the keys

- All of a panel takes the click, also a drawing or a label in it. While the game has the mouse with `app.catch_mouse(true)`, the menus feel no mouse: call `app.catch_mouse(false)` before a panel with buttons.
- `menu.focus(button)` lets Enter, Space and the lower button of a gamepad press it. A button keeps the keys after a click too, so Space and the arrows do not reach the game: `menu.focus(bloodbit.Control {})` gives them back. A hidden button has no keys.

## Signs over things

```blood
let sign = app.sign(guard, 2.0)          // 2 metres over the node
app.menu.label(sign, "Guard")
let health = app.menu.bar(sign, 1.0, 0x7cc25a)
```

The sign follows the node in every frame, behind all panels. It is gone while the node is hidden, behind the camera, or more than `far` metres away (40 at first), and is removed
with the node. Walls do not hide it: `app.scene.cast` tells whether something is between, and `app.menu.show(sign, false)` hides the sign.

## Movement

`menu.open(panel, .Left)` lets a panel come from the left and become clear, `menu.close(panel, .Left)` takes it away again. `menu.tween(control, change, seconds: 0.6, ease: .Out)` has the
changes `.Count(250.0)` (the first number in the words of a label), `.Fill(0.5)` (a bar or a slider), `.Fade(0.4)` and `.Slide(x, y)`. `menu.tweening(control)` asks.

## Icons and languages

After `menu.icon("coin", "assets/coin.png")` the words `"12 [coin]"` show the picture, in labels, buttons and hints. Give the names before the words that use them.
`menu.icon_image` takes the picture from numbers.

Styles inside a line: `"[b]bold[/] and [#fc4]gold[/]"`. The colour has one letter each for red, green and blue, as in CSS, and `[/]` ends the last style. Labels, buttons and hints know them.
`menu.spell(label, 12)` shows only the first 12 letters, and `menu.count_letters(label)` says how many there are, for words that come one by one.

Latin, Greek, Cyrillic, Hebrew and Arabic letters are always there. Arabic letters are joined, and lines run from right to left where they must. For Chinese, Japanese or
Korean give a font: `menu.letters_from("assets/noto.ttf")` (TrueType). Such fonts have some megabytes; one with only the letters of the game has some kilobytes.
A field in which the player writes shows Arabic letters unjoined and from left to right. Letters of India and Thailand, which change their shape in other ways, are not joined.

## Parts that are ready

- **Pause**: `app.pause_menu()` in `start` is all. Escape, the button Start or a small button on a phone opens it: go on, settings, start again, quit. While it is open `turn` is not called,
  tweens, particles, clips and the sounds of things stand still. Water and grass, which move by a shader, go on. `app.pause(true)` opens it from the game, `app.paused()` asks,
  `app.start_again()` begins the game again. `bloodbit.PauseWords` has other words; a line with no words is not there. For more than one language see [people.md](people.md).
- **Settings**: sound, the fineness of the picture, the size of the words, the language, subtitles, the whole screen, and the first key (or button of the gamepad) of each `app.action`. The player presses a key, and an action that had it gets the old one.
  All of it stays with `app.save`. They are in the pause menu; `app.settings(panel)` puts them into a menu of your own.
  `app.option("rain", "Rain")` in `start` adds a check box of the game, for example for an effect that costs time. `app.chosen("rain")` asks for it in `turn`, and `app.choose("rain", false)` switches it, for example with a key.
- **Bags**: `let bag = menu.bag(panel, 6, 24)` is a grid of cells. `menu.give(bag, bloodbit.Goods { icon: "apple", count: 3, words: "Apple" })`, `menu.take(bag, "apple", 2)`, `menu.lay(bag, cell, goods)`
  and `menu.goods(bag, cell)`. The player drags a thing to another cell, also of another bag, or presses one cell and then the other. `menu.changed(bag)` tells it to the game.
- **Small map**: `let map = app.map(panel, hero, 170.0, metres: 60.0)` shows the hero in the middle. `app.map_mark(map, node, 0x7cc25a)` adds a dot, and `app.map_ground(map, shapes)` the ground in metres:
  `bloodbit.Stroke.box`, `disc`, `line` and `shape`. `turns: true` turns the map with the hero.
- **Arrows** to enemies or goals out of sight: `app.point_to(enemy, hero, colour: 0xff3b26, far: 18.0)` stands round the middle of the window while the camera does not see the node. A near one is larger, and the six nearest are there.
- **Charts**: `let chart = menu.chart(panel, 340.0, 110.0, .Lines)` (or `.Bars`, `.Shares`), then `menu.plot(chart, [bloodbit.Series { name: "bread", values }], days)` as often as it changes. The mouse over the chart or the slider below it
  chooses a time, and its values stand below in words, also for keys, a gamepad and a screen reader. `menu.chosen_time(chart)` tells it to the game. A series without a colour gets one that colour-blind players can tell from the others.
- **Values over time**: a `bloodbit.History` in the world gets `add(value)` once a day. `last(30)` gives exact values, up to 64 of them. `all()` gives everything, the older days in stretches of 8, 64 and 512 with mean, lowest and highest.
- **Large tables**: `let table = menu.table(panel, ["Name", "People"], 10)` shows 10 rows, and `menu.fill(table, rows)` gives it thousands of `bloodbit.TableRow { number, cells: [.Words("mill"), .Number(4.0)] }`.
  A press on a head sorts, the field above searches, and the wheel or the slider goes through the rows. `menu.chosen(table)` is the `number` of the row that was pressed in this turn, for example to show the house.
- **Shapes of your own**: `let place = menu.drawing(panel, 200.0, 100.0)`, then `menu.draw(place, [bloodbit.Stroke.disc(50.0, 50.0, 20.0, 0xff8800)])`, as often as it changes.
