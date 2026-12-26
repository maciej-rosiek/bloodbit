# More than one view, and cameras that behave

`examples/tag` has all of this: two players in one window, a small map, two doors that lead to each other, a mirror, a screen that films the yard,
portraits in the menu, and a key that brings both players into one picture.

![Two players in one window, with a small map, a portal and a screen](pictures/tag.png)

## More cameras in a frame

Each picture belongs to a node of `scene.camera`. It moves with the node, it is there as long as the node is shown, and it goes with the node.

- `app.scene.split([first, second])` gives each camera a part of the window: two side by side, or one over the other with `true` as the last
  argument; more get a grid. The first one becomes `scene.eye`. `app.scene.split([])` gives the whole window back.
- `app.scene.inset(above, .{ x: 0.75, y: 0.05, width: 0.2, height: 0.3 })` lays the picture of a camera over a part of the window, such as a small map. The numbers
  go from 0 to 1. A second call moves it. A camera with `flat` sees no depth, which a map wants.
- `let film = app.scene.film(camera, .{ width: 480, height: 270 })` is what the camera sees, as a texture: `scene.quad(4.0, 2.25, picture: film, unlit: true)` is a
  screen in the world.
- `app.menu.film(row, app.scene.film(face, .{ width: 96, height: 96, finished: true, only: hero }), 48.0, 48.0)` puts it into a menu. `only` shows one
  node and what it carries, and `finished` gives the picture the tone and the glow of the scene.
- `app.scene.hide_from(above, roof)`: this camera does not see the node. Its shadow stays.
- `app.scene.stop_showing(camera)` ends its picture and gives the texture back.

`app.pick()`, `app.scene.ray` and `app.scene.seen` know the parts of the window: a click belongs to the camera that has this part. Signs over things, sounds and subtitles
belong to `scene.eye`.

## Mirrors and portals

- `app.scene.mirror(quad)` makes a flat node a mirror on its side of +z.
- `app.scene.portal(here, there)`: who looks at `here` looks out of the front of `there`. A second call with both turned round is the way back.
  `app.scene.through(here, app.scene.world(hero))` is the place where the hero comes out; the game decides when. `tag.blood` does it in ten lines.
- Each camera of the window has its own picture in them. They are drawn only when that camera has them in its picture and stands before them. The last argument is
  the sharpness: `app.scene.mirror(quad, 0.5)` has half the pixels each way.
- A mirror in a mirror, and a mirror in a `film`, show the picture that `scene.eye` had there a frame before. It stands a little wrong.
- With `ray_tracing` a mirror and a portal are white, because rays do not know shaders of a game. There a mirror is `metalness: 1.0, roughness: 0.0`, and a portal is not possible.
- Light brighter than white is cut in the picture of a mirror, a portal and a film.

## Cameras that behave

`bloodbit.Follow` is a camera for one target. The game keeps it in its struct and calls it in each turn:

```
me.view.update(mut app, me.walker.at)
me.view.avoid(mut app, me.space)
```

- `distance`, `turn`, `lift` and `above` say where it stands, and `soft` how slowly it comes. `ahead` looks before a moving target, in seconds.
- `behind` goes behind the target: 4 is quick, 0 leaves the turn to the game or to the player (`view.look(across, up)`). `heading` is for targets that also walk backwards.
- `avoid` brings it before a wall of a `bump.Space` at once, and softly back.
- `view.frame(mut app, [red, blue])` in place of `update` holds two or more players in one picture, between `nearest` and `farthest`.
- `view.jump()` after a target was moved far away.

`app.scene.look_through(camera, 0.8)` changes to another camera in 0.8 seconds, also while both move. `app.scene.shake(camera, 0.6)` shakes one, and it ends by itself. A setting for players who get
sick from that: `app.scene.shaking = 0.0`.

## What it costs

Each picture is drawn on its own, with its shadows of the sun. The shadows of lamps and the surroundings for metal are painted one time for all. `tag` without mirrors, map and films needs 0.28 ms of an
RTX 3070 for one view in 1280 x 640 and 0.40 ms for two halves; with all of it, about ten pictures, 1.25 ms. `tools/bit GAME report` names the times by the cameras.
Meshes with clusters (100,000 triangles and more) take their coarser levels in all cameras but `scene.eye`. With `ray_tracing` each camera needs its own room on the card.

`tools/bit tag camera guard look` takes the picture of any camera of the game by its name, over the whole window.
