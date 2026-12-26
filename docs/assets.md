# Models, pictures, sounds and fonts from other tools

`tools/bit search WORDS` finds assets on the platforms, with a list and one picture of the previews. `tools/bit add WHAT` brings one into the game: it
downloads, checks and repairs it, and writes one form that loads fast into the folder `assets`. `tools/bit add --help` shows all words.

```sh
tools/bit search wooden barrel --kind model --licence cc0
tools/bit add polyhaven:Barrel_01 --height 0.9      # an id of a platform
tools/bit add https://ambientcg.com/a/Bricks097     # the page of an asset
tools/bit add https://example.org/fox.glb --author "A Name" --licence CC-BY-4.0
tools/bit add ~/Downloads/pack.zip --only barrel    # a file or a folder that you have
```

| What | Written as | In a game |
| --- | --- | --- |
| a model | `assets/fox.model` | `app.model("fox")` |
| pictures of one material (a folder or a ZIP) | `assets/bricks.material` | `app.material("bricks")` |
| one picture | `assets/sign.picture` | `app.texture("sign")` |
| a sky with true light | `assets/sky.hdr` | `bloodbit.Sky { picture: app.texture("assets/sky.hdr") }` |
| a sound | `assets/bell.ogg` | `app.sound("assets/bell.ogg")` |
| a font | `assets/pacifico.ttf` | `app.font("pacifico")`, for all words on the window |

Beside each file lies one with `.txt` at the end: title, author, licence, address, and what was changed. `assets/CREDITS.txt` holds all of them, and
`tools/bit pack` puts it into the finished game. A warning comes when a licence is not known, or does not allow sale or changes.

## In a game

- `tools/bit search wooden barrel` finds assets online: a list with ids, licences and triangles, and one picture of the previews. `--kind material`, `--licence cc0`.
- `tools/bit add polyhaven:Barrel_01` (your own game: `bloodbit/tools/bit add ...`) downloads, repairs and writes `assets/barrel-01.model`. It also takes
  an https address, the page of an asset, `font:Pacifico`, and files that you have. For Kenney, itch.io and others a person downloads the file first.
  It answers with the size in metres, the clips, the names of the limbs, the licence, what it changed, and a picture in `.cache/look`.
  Look at it: a wrong front needs `--front`, a wrong size `--height`. `tools/bit add --help` shows all words, [formats](#formats) all kinds of files.
- `tools/bit add dance.fbx --onto hero` gives the clips of one figure to another one, whatever its skeleton is.
- `tools/bit add statue.obj --rig human` (or `animal`) makes a skeleton for a mesh that has none, and paints four poses.
- `let fox = app.model("fox")` shows it. In `start` the model is whole. For that the engine runs `start` a second time when a game asks for models.
- `app.scene.play(fox, "Run")` plays a clip and fades the old one out. `app.scene.play(fox, "Hit", once: true, then: "Run")` plays it one time,
  `part: "chest"` moves only that limb and what it carries, and `app.scene.blend(fox, "Walk", "Run", 0.4)` keeps two clips in step.
- `app.scene.stride(hero, speed, ground: true)` picks the clip for the speed of a character by itself, `plant` puts its feet on the ground, `gaze` turns its head and `reach` its hand: `examples/trek`.
- `app.scene.find(fox, "Head")` gives a limb as a node: hide it, or attach a sword to it. A turn that `turn` gives to a limb counts over the clip.
- `app.font("pacifico")` gives all words on the window the letters of `assets/pacifico.ttf`. A sky (`.hdr`) goes into `bloodbit.Sky { picture: app.texture("sky") }`.
- `app.material("bricks", 20.0)` is a material with all its pictures, 20 times over the mesh. `app.texture("sign")` is a picture that `add` made.
- Beside each asset lies a text file with author, licence and address. `add` writes them all into `assets/CREDITS.txt`, which goes into the finished game.

## Where assets come from

The program talks to a platform only when it has an official interface for programs. For the others you download the file in a browser and give it to `add`.
It asks one thing after the other, only over https, and calls itself `asset-tool/1.0` (`BLOODBIT_CLIENT` changes that). Checked in December 2026.

| Platform | How | Account | Licence of the assets | Terms |
| --- | --- | --- | --- | --- |
| [Poly Haven](https://polyhaven.com) | `search`, `polyhaven:ID` | no | CC0 | [API](https://github.com/Poly-Haven/Public-API): free; wants the name of the program in each request, and "Powered by Poly Haven" where a program shows its content |
| [ambientCG](https://ambientcg.com) | `search`, `ambientcg:ID` | no | CC0 | [API v3](https://docs.ambientcg.com/api/) |
| [Google Fonts](https://fonts.google.com) | `font:FAMILY` | no | OFL, Apache 2.0 or UFL | the files of its [repository](https://github.com/google/fonts) |
| [Sketchfab](https://sketchfab.com) | `search`, `sketchfab:UID` | `SKETCHFAB_TOKEN` for the download | Creative Commons, each its own | [Download API](https://sketchfab.com/developers/download-api): show author and licence |
| [Freesound](https://freesound.org) | `search --kind sound`, `freesound:NUMBER` | `FREESOUND_TOKEN` | CC0, CC BY, CC BY-NC | [API](https://freesound.org/docs/api/terms_of_use.html): free only for things that earn no money. It gives the listening copy |
| GitHub and other addresses | `https://...` | no | say it with `--licence` | for example the packs of [KayKit](https://github.com/KayKit-Game-Assets) (CC0) and the [samples of Khronos](https://github.com/KhronosGroup/glTF-Sample-Assets) |
| [Kenney](https://kenney.nl/support) | file | no | CC0 | no interface for programs |
| [Quaternius](https://quaternius.com/faq.html) | file | no | CC0, newer packs QAL | no interface for programs |
| [Poly Pizza](https://poly.pizza) | file | for its API | CC0 or CC BY | it has an API with a key, but its page stands behind a check for people, so its terms were not read |
| [OpenGameArt](https://opengameart.org/content/faq) | file | no | each its own | its questions and answers name no interface |
| [itch.io](https://itch.io/docs/api/overview) | file | for some | each its own | the API is only for the things of the account itself |
| Mixamo, Fab | file | yes | terms of Adobe and Epic | no public interface known |

Keys come only from the environment. curl reads them itself, so they are in no file and in no list of processes.

## Formats

Real files of these sources were read and looked at.

| Kind | Formats | Tried with files of |
| --- | --- | --- |
| Models | glTF, GLB; also with Draco, meshopt, KTX2 | Khronos, KayKit, Kenney, Poly Haven, three.js |
| | FBX 7.4 binary | Blender 2.79 and 2.93, Mixamo, KayKit |
| | OBJ with MTL, STL (text and binary), PLY (text and binary) | assimp, tinyobjloader, 3ds Max, Stanford |
| | `.blend`, USD, USDZ: only with [Blender](https://www.blender.org) on the PATH | Godot demos, usd-wg, three.js |
| Pictures | PNG, JPEG, WebP, TGA, BMP, KTX2 (Basis, BC1 to BC7, plain), DDS (BC1 to BC7) | ambientCG, Poly Haven, Google, three.js, bcdec |
| Light | HDR, EXR, BC6H in DDS | Poly Haven, bcdec |
| Sound | WAV, FLAC, MP3, Ogg Vorbis | Python, IETF, three.js, Kenney |
| Fonts | TTF, OTF (its curves become those of TTF) | Google Fonts, Adobe |

Not read: ETC and ASTC, HDR in KTX2, Opus, WOFF.

A sound becomes Ogg Vorbis with one or two channels, a tenth of a WAV file or less.

## What `add` repairs

- **Size**: glTF and FBX know their unit. For OBJ, STL and PLY it guesses metres, centimetres or millimetres, and says so. `--height 1.8` or `--scale 0.01` set it.
- **Place**: the model stands on the ground. Its middle moves to the origin only when the origin lies outside of it. `--origin keep` changes nothing.
- **Front**: glTF looks along +z and this engine along -z, so the model turns round. `--front +x` helps when a file is made in another way.
- **Shape**: missing normals, corners that are there twice, triangles without a surface, and up to ten simpler shapes for far away.
- **Pictures**: the longest side is 1024 (`--texture`), with smaller copies, packed as BC3 (a quarter of the room, also [on a phone](#pictures-on-a-phone)). Occlusion, roughness and metal
  from up to three pictures become one. Smoothness becomes roughness, and a normal map for DirectX is turned round.
  Equal pictures of more than one model or material lie one time in `assets/shared`, and one time on the card. `add` makes and tidies that folder; keep it with the models.
- **Clips**: keys that a straight line replaces go away, tracks that move nothing too, and `Armature|Run` becomes `Run`. `--clips walk,run` keeps only some.
- **Shapes** (shape keys, morph targets): they stay, up to 256 for a mesh, and `add` lists their names; `scene.face(hero, "smile", 1.0)` shows one, and up to 12 can have a say
  in a mesh at a time. Clips of glTF files move them too, clips of FBX files do not.

### Pictures on a phone

A model has its pictures in one form, BC3. The engine asks the card what it reads, in an app and in a browser alike:

| The card reads | It gets | Room for 1024 x 1024 with smaller copies |
| --- | --- | --- |
| BC3: computers | the blocks as they are | 1.3 MB |
| ASTC: phones | the same blocks, packed again while the game loads (`packages/stage/repack.blood`) | 1.3 MB |
| neither | plain pixels | 5.3 MB |

So an app carries no second form, and a web page need not know the card before it loads. A picture of 1024 x 1024 takes about 20 ms of one thread of a computer.

- **Quality**, read back with the decoder of ARM (astcenc 5.7.1): colours differ from BC3 by 1 of 255 at most. A cover that changes inside a block has four steps in place of eight, so soft edges are a little coarser. The first part of a normal map has as many steps as the second one now; in a test picture of waves its mean error is 3.6 of 255, with BC3 1.4, and the second part has 3.8 in both.
- `BLOODBIT_PACKS=astc` or `plain` plays a card that knows less, also behind the address of a page (`?BLOODBIT_PACKS=plain`). `BLOODBIT_MEASURE=1` says which form the card got.

**Tried** with [hero](../examples/hero/hero.blood) on the Android emulator in all three forms, and in Chrome with BC3 and plain pixels. **Not tried:** ASTC in a browser and on a true phone.

Lamps, cameras and custom properties of Blender and glTF files come with the model ([levels from Blender](building.md)), those of `.fbx` do not. The engine has one way for all pictures of a material to lie on a mesh. `add` says when it
leaves something out.

## Clips for another skeleton

`tools/bit add run.fbx --onto hero` takes only the clips of a file and fits them to the skeleton of `assets/hero.model`. A file without a mesh is enough, such as the
animations of Mixamo "without skin". `--clips walk,run` takes some, and `--name run` is the name when the file has one clip. The game plays them as its own:
`app.scene.play(hero, "run")`.

- **Bones** are found by their names: Mixamo, Unreal, Blender and Rigify, 3ds Max Biped, VRM, KayKit and the like. When the names tell nothing, the shape of the skeleton does: two feet, two
  hands, a head. `add` says which bones find no partner; they stay with the bone above.
- **Another stand** (arms out or down), another size and longer or shorter arms and legs do not matter. The feet go as far as the legs are long, so they do not slide or sink.
- A figure that looks to the other side gets the clips turned round.
- It works for persons, not for animals. Look at the picture: arms that go through a wide body need a person.

## Bones for a cape

`tools/bit add knight.glb --parts Helmet,Cape` brings only the shapes with these words in their names, at their places, for `scene.wear`.

`tools/bit add knight.glb --loose Cape` gives each part with this word in its name a row of four bones, `Cape1` to `Cape4`, from where it hangs to its end. The part keeps its place and moves with
the limb that carried it. In the game `app.scene.sway(knight, "Cape1")` lets it swing. It bends as one strip and does not fold to the sides. `examples/trek` has such a cape.

## A skeleton for a mesh without one

`tools/bit add statue.glb --rig human` finds the places of 21 joints from the shape, gives each corner its bones, and paints four poses: arms up, a step, it sits, it turns.
Look at them. `--rig animal` does it for an animal with four legs: 17 joints, and 3 more when it has a tail. A second command gives a person its clips:

```sh
tools/bit add golem.obj --rig human
tools/bit add knight.glb --onto golem --clips Idle,Walking,Running
```

- **How it must stand**: a person upright, with its legs apart and its arms away from its body, out to the sides or halfway down. An animal on its four legs. Both look to the front (`--front`).
- When the shape does not fit, nothing is written, and the message says why: "its legs are not apart", "its left arm touches the body", "it has no front left leg", "its feet point back".
- **What moves a corner** is the nearest bone on a way through the body. So the hand next to the thigh stays free of the leg, and separate stones that touch hold together.
- Tried with a bare figure, a man in a coat and a hat, a soldier in armour, a robot, a fox. Hips, knees and elbows came to 0-9 % of the height from where the maker had put them; legs that touch
  each other up to the knee are the hardest. A long coat, a cape or a tool in the hand moves with the bone next to it. Fingers and a mouth get no bones.
- A model that has a skeleton gets the new one in its place, and loses its clips.

`examples/golem` was made in this way.

## Files are not trusted

The formats that most people use are read in Blood: glTF, GLB and VRM, OBJ, STL and PLY, PNG, JPEG, WebP, BMP, TGA and HDR pictures, TTF and OTF fonts, and sounds in Ogg Vorbis, FLAC, MP3 and WAV (not the rare ADPCM).
`bloodbit-read` (C++) reads all others, and glTF packed with Draco, meshopt or KTX2. It is a program of its own, so a broken file cannot harm the command or a game.
Both have limits for the size of a file (1 GB), corners (20 million),
pictures (512, up to 16384 pixels a side) and nodes (100,000), and `bloodbit-read` for memory and time too. Neither opens a file outside the folder of the model, a ZIP cannot write outside its
folder, and nothing in a file is ever started. Blender opens files with scripts switched off.
A game reads only the form of the engine, and that reader checks each number that names a part.

The first `add` of a file that needs it gets `bloodbit-read` ready made (5 to 11 MB) from the release `reader` of the repository and compares it with the checksum in `tools/reader/ready.txt`. The build server made it from
`tools/reader`; `sh tools/reader.sh build` builds it on your computer. When you change `tools/reader`, no ready program fits any more and yours is built. The workflow `reader` then makes new
ones on `main`, and its last job tells the lines for `ready.txt`. On another processor than x86-64 (Linux, Windows) it is always built.

`sh tools/broken.sh` damages each file of `tools/reader/samples` in 10,000 ways and reads it; a crash or a hang is a fault. `sh tools/broken.sh 10000 fox.glb` does
it with your file, and `CHECKED=1` builds the readers with sanitizers first. Run it when you change `tools/reader` or the version of a library.
The readers in Blood have the same in `blood test --release packages/bring`: thousands of broken files in each run.
