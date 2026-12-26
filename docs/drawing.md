# Drawing large scenes

What the renderer does so that a game can be large, what it cost, and what comes next. Measured on an RTX 3070 at 1280x720 with 4 samples.

## In a game

- Nodes with the same shape and the same look are drawn together, also when their colours, places and sizes differ. `scene.box(...)` in a loop is enough.
  The card then draws only the copies that are in the picture, so 50,000 trees are fine (`examples/forest`).
- Memory: what `scene.box`, `scene.add` and the like made goes with its node. What you made with `scene.geometry`, `scene.material` or `scene.texture` stays until
  `scene.free_geometry`, `scene.free_material` or `scene.free_texture`. An old name of a freed thing does nothing. `scene.reshape` changes a shape in place.
- One frame has up to 64 lights beside the sun, and 24 shadow pictures for them: a point light needs 6, a spot needs 1. The
  sun has its own. A light that comes too late has no shadow.
- Many large meshes of your own in one frame: `shapes` says how many, `shape(number)` makes one on any thread, and `shaped` gets them all, still before the picture.

## Now: the card picks the copies

Things with the same geometry and the same material are one draw. Before each frame a compute shader (`packages/render/shaders/sieve.glsl`) looks at
every copy, for the camera and for each shadow picture:

1. Is it in the picture, or does its shadow fall into the picture?
2. How fine must it be there? Each copy gets its own level of its mesh.

It writes lists, and each list is one draw whose length the card knows alone. The processor does nothing for things that stay where they are (see below).
The order of the copies stays the same, so the same frame always gives the same picture.

| Scene | | Triangles | Sun shadow | Solid | The sieve itself |
| --- | --- | --- | --- | --- | --- |
| `city`, 7,000 things | before | 31.1 million | 4.2 ms | 0.75 ms | |
| | now | 0.8 million | 0.22 ms | 0.16 ms | 0.03 ms |
| 95,000 trees (`forest`, but larger) with 2,800 to 4,900 triangles | before | 1735 million | 546 ms | 88 ms | |
| | now | 55 million | 9.9 ms | 12.5 ms | 0.2 ms |

It works by itself, on Vulkan and in a browser. It needs nothing that MoltenVK does not have, but nobody tried it on a Mac. Things that are drawn whole, as before:

- one copy, or fewer than 2,048 triangles in all copies;
- blended things, because their order counts;
- things with a room of their own (`Stage.set_room`: crowds, particles);
- own shaders that set `POSITION`, read `INSTANCE_ID`, or read `INSTANCE_CUSTOM` in `vertex()`. When `vertex()` only moves corners, each copy
  gets twice its room and 2 metres more. A shader that moves them farther must read `INSTANCE_CUSTOM`, or its copies vanish at the rim of the picture.

`app.menu.ui.screen.sieve = false` turns it off, to compare. The number of triangles in `tools/bit GAME report` comes back from the card two frames
later. A browser does not give it back, so there the number is only that of the things drawn whole.

## Now: things that rest cost nothing

A call such as `move_to`, `turn_to`, `show`, `paint` or `attach` puts its node on a list. The next picture looks only at the nodes on that list and at what they
carry. A copy that changed sends its own row to the card, and not all copies of its shape. A copy that goes away gives its row to the last one.

| 100,000 boxes, a release build | before | now: the processor | now: the whole frame |
| --- | --- | --- | --- |
| nothing moves | 25.5 ms | 0.07 ms | 0.43 ms |
| one box moves | about the same | 0.08 ms | 0.41 ms |
| a group of 500 boxes goes away and a new one comes, in each frame | | 0.41 ms | 0.43 ms |
| a ray through the scene (`scene.cast`, `app.pick`) | 7.2 ms | 0.003 ms | |

- `tools/bit GAME report` has a line for it: `nodes      649 of 100003 are looked at in a frame, the others rest; these changed: stones[] 100 %`.
  `expect report.looked_at < 700` is a limit for a test.
- A call counts as a change also when the value is the same as before. So do not call `move_to` in each turn for a thing that stands still.
- Rays, `app.pick()` and particles that meet the scene ask a tree of boxes. The first question makes the tree, which takes about 50 ms for 100,000 nodes, so ask once in `start` when a game is that
  large. Later the tree takes only what changed.
- Figures with bones that play a clip are looked at in each frame ([#82](https://github.com/anything-that-has-blood/bloodbit/issues/82)).
- `examples/dominoes` has 100,000 stones, of which about 650 move.

## Now: what stands behind something

The camera first gets the copies that were seen in the last picture. Then the card looks how far away that is in each square of 8 x 8 pixels
(`packages/render/shaders/hide.glsl`), and paints in the same frame what is not behind it. So a thing is never missing, also when a door opens:
the pictures with and without this are the same to the last bit.

Measured in `forest`, 47,600 trees, only the camera (the shadows do not change):

| Where | Solid before | Solid now |
| --- | --- | --- |
| Between the trees, at the height of a person | 6.4 ms | 1.2 ms |
| Over the trees, where one sees most of them | 8.3 ms | 7.3 ms |
| 100,000 balls behind a wall | 16 million triangles | 12, those of the wall |

The look costs 0.1 to 0.3 ms, so it turns itself on when about a million triangles are in the picture: it guesses that from 64 copies of each thing.
It counts for the copies that the card picks (above). Things that are drawn whole hide others, but are never hidden themselves.
`app.menu.ui.screen.hide = false` turns it off; the key 2 in `forest` does that.

## Now: meshes with millions of triangles

A mesh with more than 100,000 triangles is not fine or coarse as a whole. The engine cuts it into clusters of at most 128 triangles
(`packages/stage/clusters.blood`). Eight neighbours together become half as many triangles, and are cut again, up to the top. The rim of such a
group stays where it is, and the next groups lie elsewhere, so fine and coarse clusters fit together without a gap; a test counts the open edges.

For each picture the card takes the clusters that are fine enough there, less than one pixel wrong, in the picture and not behind something
(`packages/render/shaders/cut.glsl`), and writes one list of triangles. When a picture would get more than a million triangles, all its clusters get coarser.

| `rocks`: 14 towers of sandstone with a million triangles each | Triangles | The card, all in all |
| --- | --- | --- |
| drawn whole | 70 million | 10.4 ms |
| as clusters | 2.8 million | 2.1 ms, of it 0.8 ms to pick them |

- It works by itself, on Vulkan and in a browser. The key 1 in `rocks` turns it off.
- To cut a million triangles takes a second. Threads beside the game do it, and until then the mesh is drawn whole. In a browser the game waits for it.
- The clusters need about twice the room of the triangles. All of a mesh lies on the card; nothing is loaded in parts.
- 16 copies of one thing at most, 64 in all. More copies of a mesh take its simpler shapes, as above. So do looks that the card cannot pick, and meshes whose copies have a room of their own.
- A mesh that changes is cut again.

Mesh shaders would only be a faster way for the last step, and neither WebGPU nor MoltenVK has them.

## Fewer pixels

`app.menu.ui.screen.sharpness = 0.5` draws the world with half the pixels each way, a quarter of all. The menus keep all pixels. `app.menu.ui.screen.growth` tells how the picture gets as large as the window:

| `growth` | How | The card, `wheel` at 2560 x 1440 | Apart from a picture with 16 times the pixels: still, moving |
| --- | --- | --- | --- |
| (all pixels, 4 samples) | | 0.64 ms | 1.9, 1.9 to 2.0 |
| `.Stretched` | soft steps between the pixels | | 6.0, 5.9 to 6.0 |
| `.Sharpened`, from the start | finds the edges in the one picture (AMD FSR 1) | 0.53 ms | 5.9, 5.8 to 5.9 |
| `.Gathered` | puts the last pictures together | 1.02 ms, of it 0.6 ms for the way itself | 3.2, 4.9 to 5.8 |
| `.Learned` | a network of NVIDIA puts the last pictures together (DLSS) | 3.39 ms, of it 3.0 ms for the way itself | 3.7, 4.2 to 4.5 |

The last column is the mean difference of a colour, of 255, in a small picture with many thin bars (`paint_tests.blood`). It holds for half the pixels each way. `.Gathered` costs the same for each scene, so it pays when the scene itself costs more than a millisecond.

`.Gathered` (`packages/render/shaders/gather.glsl`) has the idea of AMD FSR 2, but it is our own shader: one pass, and it runs in a browser. The camera moves by a part of a pixel for each picture. What the last pictures showed comes along with the motion of each pixel, and what does not fit any more is dropped. It softens edges too, so it uses neither `samples` nor `smooth`, and it helps with all pixels as well (`sharpness = 1.0`).

- Thin lines that move, or that are much thinner than a pixel of the small picture, can get gaps or flicker a little.
- A moving picture is softer than a still one, and then often only a little better than `.Sharpened`. Things that a look moves in `vertex()` by the clock have no motion of their own, and glass and smoke have none at all: they gather fewer pictures.
- In a browser the pictures on things are less sharp than on Vulkan, because WebGPU cannot shift their levels.
- `tools/bit` paints 40 pictures of the same moment before a look, so the look shows a still picture.

`.Learned` is **DLSS**, a closed library of NVIDIA, so it is not in this repository. A developer adds it on the own computer:

1. `sh tools/dlss.sh` tells the most important rules of [its licence](https://github.com/NVIDIA/DLSS/blob/main/LICENSE.txt), and `sh tools/dlss.sh accept` downloads it and builds NRI again. `sh tools/dlss.sh remove` takes it away.
2. `tools/build.sh` and `tools/bit` put the library beside the program. A game finds it only there.
3. A game that others get needs its own application number of NVIDIA: `APPLICATION_ID` in the sources of NRI. Now it is the one for trials.

- It works on Linux with an RTX card. Without the library, on another card, on Windows, macOS and in a browser, `.Learned` does the same as `.Gathered`, and no game must ask.
- It is the best one when the picture moves, and thin lines do not flicker. But it takes three milliseconds on an RTX 3070 at 2560 x 1440, so it pays only when the scene itself is heavy.
- It takes a third of the pixels each way, or a half and more. `sharpness = 0.4` becomes 0.5.

Not there: DLSS on Windows (the build of the libraries there does not know it yet), FSR 2 itself (it writes to pictures in ways that WebGPU does not allow), and XeSS.
