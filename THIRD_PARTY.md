# Work of others

bloodbit itself is under the MIT licence in [LICENSE](LICENSE). The works below keep their own licences.
A program that you make with bloodbit contains all of this, so give both files with it.

| Work | Licence | How it is used | Where |
| --- | --- | --- | --- |
| [Godot Engine](https://github.com/godotengine/godot) | MIT | ported to Blood | `packages/engine`, `packages/stage/levels.blood`, `packages/sound`, `packages/engine/theme` (signs, `theme.txt`), names of the shading language |
| [meshoptimizer](https://github.com/zeux/meshoptimizer) | MIT | ported to Blood | `packages/stage/simplify.blood` |
| [ARM optimized routines](https://github.com/ARM-software/optimized-routines) | MIT | ported to Blood | `packages/geo/sincos.blood` |
| [.NET runtime](https://github.com/dotnet/runtime) | MIT | ported to Blood | `packages/geo/chance.blood` |
| [SMAA](https://github.com/iryoku/smaa) | MIT | changed copy | `packages/render/shaders/smaa_*` |
| [AMD FidelityFX Super Resolution 1](https://github.com/GPUOpen-Effects/FidelityFX-FSR) | MIT | copy | `packages/render/shaders/ffx_*` |
| [stb_dxt](https://github.com/nothings/stb) | public domain | its method | `packages/stage/packing.blood` |
| [ufbx](https://github.com/ufbx/ufbx) | MIT or public domain | how it cuts faces into triangles | `packages/bring/wavefront.blood` |
| [minimp3](https://github.com/lieff/minimp3) | CC0 1.0 | its tables of words, and how it finds the frames | `packages/sound/mp3.blood`, `packages/sound/mp3_words.blood` |
| [Holographic Radiance Cascades](https://arxiv.org/abs/2505.02041), a paper of Freeman, Sannikov and Margel | (a paper) | its method, with code of our own | `packages/pixel/cascade.blood` |
| [three.js](https://github.com/mrdoob/three.js) | MIT | small parts ported to GLSL | the neutral tone mapping in `packages/render/shaders/finish.glsl`, the light of the sky on smooth surfaces in `packages/render/shaders/surface_end.glsl` |
| [Open Sans](https://github.com/googlefonts/opensans) | SIL OFL 1.1 | copy | `packages/engine/theme/OpenSans_SemiBold.ttf` |
| [Noto Sans SC](https://github.com/notofonts/noto-cjk) | SIL OFL 1.1 | some letters of it | `examples/bazaar/noto_sans_sc.ttf` |
| [DejaVu Sans](https://dejavu-fonts.github.io) | Bitstream Vera and Arev licences | copy | `packages/engine/theme/DejaVuSans.ttf` |
| [Geist](https://github.com/vercel/geist-font), [IBM Plex Mono](https://github.com/IBM/plex), [Jersey 10](https://github.com/scfried/soft-type-jersey) | SIL OFL 1.1 | copies of the Latin letters, from Fontsource 6.0.0 | `packages/bit/site`, only on the site and in no game. The licence is `fonts-licence.txt` there |
| [NRI](https://github.com/NVIDIA-RTX/NRI) | MIT | fetched and linked by `tools/setup.sh`, also as a part of the release `ready` with its licence | not in this repository |
| [SDL](https://github.com/libsdl-org/SDL) | zlib | fetched and linked by `tools/setup.sh`, also as a part of the release `ready` with its licence | not in this repository |
| [MoltenVK](https://github.com/KhronosGroup/MoltenVK) | Apache 2.0 | fetched by `tools/setup.sh` on macOS and by the iOS packer, included in each Apple build with its licence | not in this repository |
| [Blood packages `image`, `svg`, `xml`, `color`](https://github.com/anomalyco/blood) | MIT | fetched and linked by `blood` | not in this repository |

`tools/bit add` uses these libraries in a program of its own, `bloodbit-read`. `tools/reader.sh` fetches them by exact version, and the release
[`reader`](https://github.com/anything-that-has-blood/bloodbit/releases/tag/reader) has the finished program with the texts of their licences. They are not in this
repository, and never in a game.

| Work | Licence | For |
| --- | --- | --- |
| [cgltf](https://github.com/jkuhlmann/cgltf) 1.15 | MIT | glTF and GLB that are packed |
| [ufbx](https://github.com/ufbx/ufbx) 0.25.0 | MIT or public domain | FBX |
| [Draco](https://github.com/google/draco) 1.5.9 | Apache 2.0 | packed meshes in glTF |
| [meshoptimizer](https://github.com/zeux/meshoptimizer) 1.3 | MIT | packed meshes in glTF |
| [stb_image, stb_truetype](https://github.com/nothings/stb) | MIT or public domain | pictures in packed models; the reader of OTF curves in `packages/bring/font.blood` follows stb_truetype |
| [libwebp](https://github.com/webmproject/libwebp) 1.6.0 | BSD 3-Clause | WebP |
| [TinyEXR](https://github.com/syoyo/tinyexr) 3.5.0 | BSD 3-Clause | EXR |
| [Basis Universal](https://github.com/BinomialLLC/basis_universal) 2.50 | Apache 2.0 | KTX2 |
| [bcdec](https://github.com/iOrange/bcdec) | MIT or public domain | DDS |
| [dr_libs](https://github.com/mackron/dr_libs) | MIT-0 or public domain | WAV, MP3, FLAC |
| [libogg](https://github.com/xiph/ogg) 1.3.6, [libvorbis](https://github.com/xiph/vorbis) 1.3.7 | BSD 3-Clause | writes Ogg Vorbis |
| [miniz](https://github.com/richgel999/miniz) 3.1.2 | MIT | ZIP |

These assets are in the examples:

| Asset | Licence | Where |
| --- | --- | --- |
| Rogue, and clothes of the knight and the mage of the [KayKit Adventurers](https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0) by Kay Lousberg | CC0 1.0 | `examples/outfit/*.model` |
| Knight of the [KayKit Adventurers](https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0) by Kay Lousberg | CC0 1.0 | `examples/hero/knight.model`, `examples/rays/knight.model`, `examples/arrive/knight.model` |
| [Brick Wall 001](https://polyhaven.com/a/brick_wall_001) by Dimitrios Savva and Rob Tuytel, Poly Haven | CC0 1.0 | `examples/hero/bricks.material`, `examples/rays/bricks.material`, `examples/arrive/bricks.material` |

The full texts for the two fonts are in `packages/engine/theme/LICENSES.txt`.

## MIT licence

It applies to these works:

- Godot Engine: Copyright (c) 2014-present Godot Engine contributors (see AUTHORS.md).
  Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur.
- meshoptimizer: Copyright (c) 2016-2025 Arseny Kapoulkine
- ARM optimized routines: Copyright (c) 2018 Arm Limited
- .NET runtime: Copyright (c) .NET Foundation and Contributors
- SMAA: Copyright (C) 2013 Jorge Jimenez, Jose I. Echevarria, Belen Masia, Fernando Navarro, Diego Gutierrez
- AMD FidelityFX Super Resolution 1: Copyright (c) 2021 Advanced Micro Devices, Inc. All rights reserved.
- three.js: Copyright © 2010-2025 three.js authors
- NRI: Copyright (c) 2021, NVIDIA CORPORATION. All rights reserved.
- Blood packages `image`, `svg`, `xml`, `color`: Copyright (c) 2026 Anomaly

```
Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated
documentation files (the "Software"), to deal in the Software without restriction, including without limitation the
rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit
persons to whom the Software is furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all copies or substantial portions of the
Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE
WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR
COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR
OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
```

## zlib licence

It applies to SDL:

```
Copyright (C) 1997-2026 Sam Lantinga <slouken@libsdl.org>

This software is provided 'as-is', without any express or implied
warranty.  In no event will the authors be held liable for any damages
arising from the use of this software.

Permission is granted to anyone to use this software for any purpose,
including commercial applications, and to alter it and redistribute it
freely, subject to the following restrictions:

1. The origin of this software must not be misrepresented; you must not
   claim that you wrote the original software. If you use this software
   in a product, an acknowledgment in the product documentation would be
   appreciated but is not required.
2. Altered source versions must be plainly marked as such, and must not be
   misrepresented as being the original software.
3. This notice may not be removed or altered from any source distribution.
```

## Forgotten Temple

[Poly Haven](https://polyhaven.com) models and materials, the explosions of [Unity Labs Paris](https://unity.com/blog/engine-platform/free-vfx-image-sequences-flipbooks)
and the walk of [Quaternius](https://quaternius.com/packs/universalanimationlibrary.html) are CC0 1.0.
The robot, the aliens, the ruins, the launcher, the rocket and the other things are models from Sketchfab under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
One more clip of the robot is from the [Godot TPS demo](https://github.com/godotengine/tps-demo), copyright 2018 Juan Linietsky and Fernando Miguel Calabró, [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/).
Bloodbit converts and scales them. [The credits](examples/temple/CREDITS.txt) name each author, with links and changes.

## Mayor

The buildings, cars and trees come from [Sketchfab](https://sketchfab.com), most under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The pictures of the ground from [Poly Haven](https://polyhaven.com)
and [ambientCG](https://ambientcg.com) and the sounds of [Kenney](https://kenney.nl) are CC0 1.0,
as are the flames, the smoke and the explosions of [Unity Labs Paris](https://unity.com/blog/engine-platform/free-vfx-image-sequences-flipbooks) and the sounds of the disasters by Joth, mieki256, AntumDeluge and Tsorthan Grove from [OpenGameArt](https://opengameart.org). The music is "On My Way", "Backbay Lounge", "Lobby Time", "Late Night Radio" and "Limit 70" by Kevin MacLeod ([incompetech.com](https://incompetech.com)), CC BY 4.0.
Bloodbit converts and scales the models. See the example's CREDITS.txt for each author and address.
The icons are from [Lucide](https://lucide.dev) 0.544.0, Copyright (c) for portions of Lucide are held by Cole Bemis 2013-2022 as part of Feather (MIT). All other copyright (c) for Lucide are held by Lucide Contributors 2022:

```
ISC License

Permission to use, copy, modify, and/or distribute this software for any purpose with or without fee is hereby granted, provided that the above
copyright notice and this permission notice appear in all copies.

THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF
MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES
WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF OR
IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.
```
