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

## Next: what stands behind something

Not measured yet: how much of the time in `forest` goes to trees that others hide. Measure that first (draw the depth, then count the copies
that a pyramid of it would drop); when it is less than a third, leave this out. The way for it, in two parts of one frame:

1. Draw what was visible in the last frame.
2. Make a pyramid of its depth (each level has the farthest depth of four pixels), test all others against it, and draw what is new.

So nothing appears a frame late. The solid pass is then two passes with 4 samples, which costs time in every scene, so it must turn itself on
by the number of triangles.

## Later: clusters

Meshes with a million triangles are not fine or coarse as a whole. The way for them:

- cut meshes into clusters of 128 triangles with [meshoptimizer](https://github.com/zeux/meshoptimizer) (MIT) when an asset is made, with groups that get simpler together, so that no gaps appear;
- pick clusters in the same sieve, with their error in pixels, and write one list of triangles for each thing;
- mesh shaders are only a faster way for the last step, and neither WebGPU nor MoltenVK has them, so they come last.

No game here has such a mesh yet, and `tools/bit add` makes assets smaller. So the first step is an example with one.
