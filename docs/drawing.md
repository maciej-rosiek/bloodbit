# Drawing large scenes

What the renderer does so that a game can be large, what it cost, and what comes next. Measured on an RTX 3070 at 1280x720 with 4 samples.

## Now: the card picks the copies

Things with the same geometry and the same material are one draw. Before each frame a compute shader (`packages/render/shaders/sieve.glsl`) looks at
every copy, for the camera and for each shadow picture:

1. Is it in the picture, or does its shadow fall into the picture?
2. How fine must it be there? Each copy gets its own level of its mesh.

It writes lists, and each list is one draw whose length the card knows alone. The processor does nothing for things that stay where they are.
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

## Now: what stands behind something

The camera first gets the copies that were seen in the last picture. Then the card looks how far away that is in each square of 8 x 8 pixels
(`packages/render/shaders/hide.glsl`), and paints in the same frame what is not behind it. So a thing is never missing, also when a door opens:
the pictures with and without this are the same to the last bit.

Measured in `forest`, 47,600 trees, only the camera (the shadows do not change):

| Where | Solid before | Solid now |
| --- | --- | --- |
| Between the trees, at the height of a person | 6.4 ms | 1.2 ms |
| Over the trees, where one sees most of them | 8.3 ms | 7.3 ms |
| 100,000 balls behind a wall (`paint_tests.blood`) | 16 million triangles | 12, those of the wall |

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
