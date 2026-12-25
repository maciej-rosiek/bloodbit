# Models, pictures, sounds and fonts from other tools

`tools/bit add FILE...` reads a file that somebody downloaded or made, repairs it, and writes one form that loads fast into the folder `assets`.
`tools/bit add --help` shows all words.

| What | Written as | In a game |
| --- | --- | --- |
| a model | `assets/fox.model` | `app.model("fox")` |
| pictures of one material (a folder or a ZIP) | `assets/bricks.material` | `app.material("bricks")` |
| one picture | `assets/sign.picture` | `app.texture("sign")` |
| a sound | `assets/bell.ogg` | `app.sound("assets/bell.ogg")` |

Beside each file lies one with `.txt` at the end: title, author, licence, address, and what was changed. `assets/CREDITS.txt` holds all of them, and
`tools/pack.sh` puts it into the finished game. A warning comes when a licence is not known, or does not allow sale or changes.

## Formats

"Tried" names the sources of the real files that were read and looked at.

| Kind | Formats | Tried |
| --- | --- | --- |
| Models | glTF, GLB, also with Draco | Khronos samples, KayKit |
| | FBX | KayKit (Blender) |
| Pictures of a material | JPEG | Poly Haven |

Other readers are in `tools/reader`, but nobody tried them with real files yet.

## What `add` repairs

- **Size**: glTF and FBX know their unit. For OBJ, STL and PLY it guesses metres, centimetres or millimetres, and says so. `--height 1.8` or `--scale 0.01` set it.
- **Place**: the model stands on the ground. Its middle moves to the origin only when the origin lies outside of it. `--origin keep` changes nothing.
- **Front**: glTF looks along +z and this engine along -z, so the model turns round. `--front +x` helps when a file is made in another way.
- **Shape**: missing normals, corners that are there twice, triangles without a surface, and up to ten simpler shapes for far away.
- **Pictures**: the longest side is 1024 (`--texture`), with smaller copies, packed as BC3 (a quarter of the room). Occlusion, roughness and metal
  from up to three pictures become one. Smoothness becomes roughness, and a normal map for DirectX is turned round.
- **Clips**: keys that a straight line replaces go away, tracks that move nothing too, and `Armature|Run` becomes `Run`. `--clips walk,run` keeps only some.

The engine has no cameras and lights of files, no shape keys (morph targets), and one way for all pictures of a material to lie on a mesh. `add` says when it
leaves something out.

## Files are not trusted

`bloodbit-read` is a program of its own, so a broken file cannot harm the command or a game. It has limits for the size of a file (1 GB), corners (20 million),
pictures (512, up to 16384 pixels a side), nodes (100,000), memory and time. It opens no file outside the folder of the model, and nothing in a file is ever started.
A game reads only the form of the engine, and that reader checks each number that names a part.
