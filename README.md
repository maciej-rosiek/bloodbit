# bloodbit

A small game engine in [Blood](https://blood-lang.org), for 3D and for [2D games of pixels](docs/pixel.md), made for agents: no editor, only code, text and pictures. New parts are written in Blood first: [the rule](docs/engine.md#rules).
A game is one struct with two functions. `start` builds the scene, and `turn` comes before each frame.

![Spheres, bricks and glass](docs/pictures/materials.png)

## Start

You need `git`, `cmake`, `ninja`, a C++ compiler and `curl`; [`tools/setup.sh`](tools/setup.sh) names the packages of your system. It gets Blood itself.

```sh
git clone https://github.com/maciej-rosiek/bloodbit.git && cd bloodbit
sh tools/setup.sh      # once
sh tools/run.sh cube   # builds an example and opens it
```

**On a Mac** you need macOS 15 or newer on Apple silicon, and [Homebrew](https://brew.sh). Do this first, then the three lines above:

```sh
xcode-select --install     # the C++ compiler and git of Apple
brew install cmake ninja   # for web pages also: brew install lld rust node
```

The setup gets the rest: Blood, the shader compiler, and MoltenVK, which gives a Mac Vulkan. More in [docs/platforms.md](docs/platforms.md).

Your own game, with bloodbit as a Git submodule:

```sh
sh tools/new.sh ../my-game
cd ../my-game && sh bloodbit/tools/setup.sh && sh run.sh
```

| System | State |
| --- | --- |
| Linux (Wayland, X11) | works, tested before each push |
| Web (WebGPU) | works, checked by the CI: [all examples](https://bloodbit.maciej-rosiek.workers.dev) |
| macOS | works [on an Apple M4 Pro](docs/platforms.md) |
| Windows | tested in the CI, but not yet tried [on a real graphics card](docs/platforms.md) |

## Examples

**[Play them in your browser](https://bloodbit.maciej-rosiek.workers.dev)** (Chrome or another browser with WebGPU): click a picture.

### Games

| | | |
| --- | --- | --- |
| [![Coins](docs/pictures/coins.png)](https://bloodbit.maciej-rosiek.workers.dev/coins/)<br>**[coins](https://bloodbit.maciej-rosiek.workers.dev/coins/)**: a small game with keys, labels and an own shader ([code](examples/coins/coins.blood)) | [![Cave](docs/pictures/cave.png)](https://bloodbit.maciej-rosiek.workers.dev/cave/)<br>**[cave](https://bloodbit.maciej-rosiek.workers.dev/cave/)**: a platform game of pixels, with light ([code](examples/cave/cave.blood)) | [![Pinball](docs/pictures/pinball.png)](https://bloodbit.maciej-rosiek.workers.dev/pinball/)<br>**[pinball](https://bloodbit.maciej-rosiek.workers.dev/pinball/)**: a fast ball, bumpers and flippers ([code](examples/pinball/pinball.blood)) |
| [![Breach](docs/pictures/breach.png)](https://bloodbit.maciej-rosiek.workers.dev/breach/)<br>**[breach](https://bloodbit.maciej-rosiek.workers.dev/breach/)**: a house to shoot at; what loses its hold falls ([code](examples/breach/breach.blood)) | [![Drive](docs/pictures/drive.png)](https://bloodbit.maciej-rosiek.workers.dev/drive/)<br>**[drive](https://bloodbit.maciej-rosiek.workers.dev/drive/)**: a road without an end, in 256 colours ([code](examples/drive/drive.blood)) | [![Chick](docs/pictures/chick.png)](https://bloodbit.maciej-rosiek.workers.dev/chick/)<br>**[chick](https://bloodbit.maciej-rosiek.workers.dev/chick/)**: a figure drawn by the program, that eats seeds ([code](examples/chick/chick.blood)) |
| [![Sneak](docs/pictures/sneak.png)](https://bloodbit.maciej-rosiek.workers.dev/sneak/)<br>**[sneak](https://bloodbit.maciej-rosiek.workers.dev/sneak/)**: a house at night, and guards that see what is before them ([code](examples/sneak/sneak.blood)) | [![Tarn](docs/pictures/tarn.png)](https://bloodbit.maciej-rosiek.workers.dev/tarn/)<br>**[tarn](https://bloodbit.maciej-rosiek.workers.dev/tarn/)**: a land of blocks to dig and build in, with lakes, caves and things that come at night ([code](examples/tarn/tarn.blood)) | [![Golf](docs/pictures/golf.png)](https://bloodbit.maciej-rosiek.workers.dev/golf/)<br>**[golf](https://bloodbit.maciej-rosiek.workers.dev/golf/)**: three small holes from a text file ([code](examples/golf/golf.blood)) |
| [![Underbough](docs/pictures/underbough.png)](https://bloodbit.maciej-rosiek.workers.dev/underbough/)<br>**[underbough](https://bloodbit.maciej-rosiek.workers.dev/underbough/)**: dig, build and light caves under an old tree, seen from the side ([code](examples/underbough/underbough.blood)) | [![Gates](docs/pictures/gates.png)](https://bloodbit.maciej-rosiek.workers.dev/gates/)<br>**[gates](https://bloodbit.maciej-rosiek.workers.dev/gates/)**: three levels with plates, gates, guards and slow motion ([code](examples/gates/gates.blood)) | [![Tag](docs/pictures/tag.png)](https://bloodbit.maciej-rosiek.workers.dev/tag/)<br>**[tag](https://bloodbit.maciej-rosiek.workers.dev/tag/)**: two players in one window, a small map, a portal, a mirror and a film of the yard ([code](examples/tag/tag.blood)) |
| [![Tale](docs/pictures/tale.png)](https://bloodbit.maciej-rosiek.workers.dev/tale/)<br>**[tale](https://bloodbit.maciej-rosiek.workers.dev/tale/)**: a guard, a smith and a lost ring: talks with choices from a text file ([code](examples/tale/tale.blood)) | [![Stroll](docs/pictures/stroll.png)](https://bloodbit.maciej-rosiek.workers.dev/stroll/)<br>**[stroll](https://bloodbit.maciej-rosiek.workers.dev/stroll/)**: sharp 2D: a drawn figure made of limbs, layers of a forest, a lantern and 10,000 leaves ([code](examples/stroll/stroll.blood)) | [![Duel](docs/pictures/duel.png)](https://bloodbit.maciej-rosiek.workers.dev/duel/)<br>**[duel](https://bloodbit.maciej-rosiek.workers.dev/duel/)**: a fight whose abilities, poison, loot and potions are a text file ([code](examples/duel/duel.blood)) |
| [![Arcade](docs/pictures/arcade.png)](https://bloodbit.maciej-rosiek.workers.dev/arcade/)<br>**[arcade](https://bloodbit.maciej-rosiek.workers.dev/arcade/)**: a wall of blocks on an old television, whose glass is an effect over the picture ([code](examples/arcade/arcade.blood)) | [![Puck](docs/pictures/puck.png)](https://bloodbit.maciej-rosiek.workers.dev/puck/)<br>**[puck](https://bloodbit.maciej-rosiek.workers.dev/puck/)**: air hockey against the computer, or against somebody in a second window ([code](examples/puck/puck.blood)) | |

### First steps

| | | |
| --- | --- | --- |
| [![Cube](docs/pictures/cube.png)](https://bloodbit.maciej-rosiek.workers.dev/cube/)<br>**[cube](https://bloodbit.maciej-rosiek.workers.dev/cube/)**: the smallest program, the place to start ([code](examples/cube/cube.blood)) | [![Shapes](docs/pictures/shapes.png)](https://bloodbit.maciej-rosiek.workers.dev/shapes/)<br>**[shapes](https://bloodbit.maciej-rosiek.workers.dev/shapes/)**: ready shapes and your own meshes ([code](examples/shapes/shapes.blood)) | [![Tree](docs/pictures/tree.png)](https://bloodbit.maciej-rosiek.workers.dev/tree/)<br>**[tree](https://bloodbit.maciej-rosiek.workers.dev/tree/)**: nodes that carry nodes ([code](examples/tree/tree.blood)) |
| [![Tweens](docs/pictures/tweens.png)](https://bloodbit.maciej-rosiek.workers.dev/tweens/)<br>**[tweens](https://bloodbit.maciej-rosiek.workers.dev/tweens/)**: smooth changes of place, turn, size and colour ([code](examples/tweens/tweens.blood)) | [![Pick](docs/pictures/pick.png)](https://bloodbit.maciej-rosiek.workers.dev/pick/)<br>**[pick](https://bloodbit.maciej-rosiek.workers.dev/pick/)**: what is below the mouse ([code](examples/pick/pick.blood)) | [![Walk](docs/pictures/walk.png)](https://bloodbit.maciej-rosiek.workers.dev/walk/)<br>**[walk](https://bloodbit.maciej-rosiek.workers.dev/walk/)**: first person ([code](examples/walk/walk.blood)) |
| [![Paint](docs/pictures/paint.png)](https://bloodbit.maciej-rosiek.workers.dev/paint/)<br>**[paint](https://bloodbit.maciej-rosiek.workers.dev/paint/)**: a menu with sliders, a field and a check ([code](examples/paint/paint.blood)) | [![Bells](docs/pictures/bells.png)](https://bloodbit.maciej-rosiek.workers.dev/bells/)<br>**[bells](https://bloodbit.maciej-rosiek.workers.dev/bells/)**: sound that comes from a place, with an echo ([code](examples/bells/bells.blood)) | [![Trek](docs/pictures/trek.png)](https://bloodbit.maciej-rosiek.workers.dev/trek/)<br>**[trek](https://bloodbit.maciej-rosiek.workers.dev/trek/)**: a knight on steps, a slope and a hill, whose feet stay on the ground ([code](examples/trek/trek.blood)) |
| [![Golem](docs/pictures/golem.png)](https://bloodbit.maciej-rosiek.workers.dev/golem/)<br>**[golem](https://bloodbit.maciej-rosiek.workers.dev/golem/)**: a stone figure that came without bones and walks ([code](examples/golem/golem.blood)) | [![Faces](docs/pictures/faces.png)](https://bloodbit.maciej-rosiek.workers.dev/faces/)<br>**[faces](https://bloodbit.maciej-rosiek.workers.dev/faces/)**: robots that are angry, surprised and sad ([code](examples/faces/faces.blood)) | [![Bazaar](docs/pictures/bazaar.png)](https://bloodbit.maciej-rosiek.workers.dev/bazaar/)<br>**[bazaar](https://bloodbit.maciej-rosiek.workers.dev/bazaar/)**: a market with menus: own style, lists, bags, signs, icons, three languages, a map, a pause ([code](examples/bazaar/bazaar.blood)) |
| [![Lane](docs/pictures/lane.png)](https://bloodbit.maciej-rosiek.workers.dev/lane/)<br>**[lane](https://bloodbit.maciej-rosiek.workers.dev/lane/)**: a road, bridges and a house from curves, outlines and cuts ([code](examples/lane/lane.blood)) | | [![Hark](docs/pictures/hark.png)](https://bloodbit.maciej-rosiek.workers.dev/hark/)<br>**[hark](https://bloodbit.maciej-rosiek.workers.dev/hark/)**: music that follows the danger, sounds behind walls, an echo, a cart that drives by ([code](examples/hark/hark.blood)) |

### Looks and effects

| | | |
| --- | --- | --- |
| [![Materials](docs/pictures/materials.png)](https://bloodbit.maciej-rosiek.workers.dev/materials/)<br>**[materials](https://bloodbit.maciej-rosiek.workers.dev/materials/)**: roughness, metal, textures, glass ([code](examples/materials/materials.blood)) | [![Lights](docs/pictures/lights.png)](https://bloodbit.maciej-rosiek.workers.dev/lights/)<br>**[lights](https://bloodbit.maciej-rosiek.workers.dev/lights/)**: sun, point and spot lights with shadows ([code](examples/lights/lights.blood)) | [![City](docs/pictures/city.png)](https://bloodbit.maciej-rosiek.workers.dev/city/)<br>**[city](https://bloodbit.maciej-rosiek.workers.dev/city/)**: sun shadows that are sharp near and far at once ([code](examples/city/city.blood)) |
| [![Chrome](docs/pictures/chrome.png)](https://bloodbit.maciej-rosiek.workers.dev/chrome/)<br>**[chrome](https://bloodbit.maciej-rosiek.workers.dev/chrome/)**: metal, smooth and rough, that shows the room around it ([code](examples/chrome/chrome.blood)) | [![Mist](docs/pictures/mist.png)](https://bloodbit.maciej-rosiek.workers.dev/mist/)<br>**[mist](https://bloodbit.maciej-rosiek.workers.dev/mist/)**: fog, glow (bloom) and dark corners (ambient occlusion) ([code](examples/mist/mist.blood)) | [![Sparks](docs/pictures/sparks.png)](https://bloodbit.maciej-rosiek.workers.dev/sparks/)<br>**[sparks](https://bloodbit.maciej-rosiek.workers.dev/sparks/)**: fire, smoke and fireflies from particles, trees from sprites ([code](examples/sparks/sparks.blood)) |
| [![Speed](docs/pictures/speed.png)](https://bloodbit.maciej-rosiek.workers.dev/speed/)<br>**[speed](https://bloodbit.maciej-rosiek.workers.dev/speed/)**: motion blur, and views of what the renderer knows ([code](examples/speed/speed.blood)) | [![Signs](docs/pictures/signs.png)](https://bloodbit.maciej-rosiek.workers.dev/signs/)<br>**[signs](https://bloodbit.maciej-rosiek.workers.dev/signs/)**: pictures on the ground and walls (decals), words in the world, and lines that show a plan ([code](examples/signs/signs.blood)) | [![Hero](docs/pictures/hero.png)](https://bloodbit.maciej-rosiek.workers.dev/hero/)<br>**[hero](https://bloodbit.maciej-rosiek.workers.dev/hero/)**: a downloaded model with clips that mix and the dance of another figure, and a downloaded material ([code](examples/hero/hero.blood)) |
| [![Direct](docs/pictures/direct.png)](https://bloodbit.maciej-rosiek.workers.dev/direct/)<br>**[direct](https://bloodbit.maciej-rosiek.workers.dev/direct/)**: 128 lamps in a still picture. May freeze slow devices ([code](examples/direct/direct.blood)) | [![Relight](docs/pictures/relight.png)](https://bloodbit.maciej-rosiek.workers.dev/relight/)<br>**[relight](https://bloodbit.maciej-rosiek.workers.dev/relight/)**: 128 moving lamps on the GPU. May freeze slow devices ([code](examples/relight/relight.blood)) | [![Rays](docs/pictures/rays.png)](https://bloodbit.maciej-rosiek.workers.dev/rays/)<br>**[rays](https://bloodbit.maciej-rosiek.workers.dev/rays/)**: mirrors, glass, a knight who walks and bounced light. May freeze slow devices ([code](examples/rays/rays.blood)) |
| [![Glow](docs/pictures/glow.png)](https://bloodbit.maciej-rosiek.workers.dev/glow/)<br>**[glow](https://bloodbit.maciej-rosiek.workers.dev/glow/)**: soft light in two dimensions: lamps, lava, the sky, and walls that give their colour on ([code](examples/glow/glow.blood)) | [![Wheel](docs/pictures/wheel.png)](https://bloodbit.maciej-rosiek.workers.dev/wheel/)<br>**[wheel](https://bloodbit.maciej-rosiek.workers.dev/wheel/)**: a big wheel drawn with a quarter of the pixels and made as large as the window in three ways ([code](examples/wheel/wheel.blood)) | [![Shore](docs/pictures/shore.png)](https://bloodbit.maciej-rosiek.workers.dev/shore/)<br>**[shore](https://bloodbit.maciej-rosiek.workers.dev/shore/)**: water and mist that know the ground, and tables of colours for an evening and a night ([code](examples/shore/shore.blood)) |
| [![Forge](docs/pictures/forge.png)](https://bloodbit.maciej-rosiek.workers.dev/forge/)<br>**[forge](https://bloodbit.maciej-rosiek.workers.dev/forge/)**: rain that ends at a roof, sparks that bounce, leaves in a whirl, a rocket with a trail ([code](examples/forge/forge.blood)) | [![Studio](docs/pictures/studio.png)](https://bloodbit.maciej-rosiek.workers.dev/studio/)<br>**[studio](https://bloodbit.maciej-rosiek.workers.dev/studio/)**: lacquer, velvet, drawn figures with outlines, a camera that focuses and an eye that gets used to the dark ([code](examples/studio/studio.blood)) | [![Outfit](docs/pictures/outfit.png)](https://bloodbit.maciej-rosiek.workers.dev/outfit/)<br>**[outfit](https://bloodbit.maciej-rosiek.workers.dev/outfit/)**: helmets and coats that change while a figure moves, and what it does in a text file ([code](examples/outfit/outfit.blood)) |
| [![Comic](docs/pictures/comic.png)](https://bloodbit.maciej-rosiek.workers.dev/comic/)<br>**[comic](https://bloodbit.maciej-rosiek.workers.dev/comic/)**: a lighthouse in ink, by an optional package with a filter over the picture ([code](examples/comic/comic.blood)) | | |

### Physics

| | | |
| --- | --- | --- |
| [![Court](docs/pictures/court.png)](https://bloodbit.maciej-rosiek.workers.dev/court/)<br>**[court](https://bloodbit.maciej-rosiek.workers.dev/court/)**: a character that climbs steps, and balls that jump off everything ([code](examples/court/court.blood)) | [![Tower](docs/pictures/tower.png)](https://bloodbit.maciej-rosiek.workers.dev/tower/)<br>**[tower](https://bloodbit.maciej-rosiek.workers.dev/tower/)**: weight, a chain and a motor, saved in the middle of the fall ([code](examples/tower/tower.blood)) | [![Toys](docs/pictures/toys.png)](https://bloodbit.maciej-rosiek.workers.dev/toys/)<br>**[toys](https://bloodbit.maciej-rosiek.workers.dev/toys/)**: physics in two dimensions, to pull and blow up ([code](examples/toys/toys.blood)) |

### Large worlds

| | | |
| --- | --- | --- |
| [![Swarm](docs/pictures/swarm.png)](https://bloodbit.maciej-rosiek.workers.dev/swarm/)<br>**[swarm](https://bloodbit.maciej-rosiek.workers.dev/swarm/)**: 100,000 moving things on all threads ([code](examples/swarm/swarm.blood)) | [![Forest](docs/pictures/forest.png)](https://bloodbit.maciej-rosiek.workers.dev/forest/)<br>**[forest](https://bloodbit.maciej-rosiek.workers.dev/forest/)**: 50,000 trees with all their twigs; the card draws only those in the picture ([code](examples/forest/forest.blood)) | [![Valley](docs/pictures/valley.png)](https://bloodbit.maciej-rosiek.workers.dev/valley/)<br>**[valley](https://bloodbit.maciej-rosiek.workers.dev/valley/)**: a land of 512 x 128 x 512 voxels to dig in ([code](examples/valley/valley.blood)) |
| [![Town](docs/pictures/town.png)](https://bloodbit.maciej-rosiek.workers.dev/town/)<br>**[town](https://bloodbit.maciej-rosiek.workers.dev/town/)**: 5,000 people on their way through streets, over stairs and a bridge; close a gate and they find another way ([code](examples/town/town.blood)) | [![Alps](docs/pictures/alps.png)](https://bloodbit.maciej-rosiek.workers.dev/alps/)<br>**[alps](https://bloodbit.maciej-rosiek.workers.dev/alps/)**: mountains of 2.5 x 2.5 km to walk on, to roll boulders down and to blow holes into ([code](examples/alps/alps.blood)) | [![Rocks](docs/pictures/rocks.png)](https://bloodbit.maciej-rosiek.workers.dev/rocks/)<br>**[rocks](https://bloodbit.maciej-rosiek.workers.dev/rocks/)**: 14 towers of sandstone with a million triangles each; each part is as fine as the picture needs ([code](examples/rocks/rocks.blood)) |
| [![Arrive](docs/pictures/arrive.png)](https://bloodbit.maciej-rosiek.workers.dev/arrive/)<br>**[arrive](https://bloodbit.maciej-rosiek.workers.dev/arrive/)**: mountains with a million triangles, a statue and a floor come while a knight walks on ([code](examples/arrive/arrive.blood)) | [![Homes](docs/pictures/homes.png)](https://bloodbit.maciej-rosiek.workers.dev/homes/)<br>**[homes](https://bloodbit.maciej-rosiek.workers.dev/homes/)**: houses that leave the memory and come back as the player left them, with a save of a few lines ([code](examples/homes/homes.blood)) | [![Hamlet](docs/pictures/hamlet.png)](https://bloodbit.maciej-rosiek.workers.dev/hamlet/)<br>**[hamlet](https://bloodbit.maciej-rosiek.workers.dev/hamlet/)**: houses for money with undo, and 50,000 people at up to 64 times the speed ([code](examples/hamlet/hamlet.blood)) |
| [![Knoll](docs/pictures/knoll.png)](https://bloodbit.maciej-rosiek.workers.dev/knoll/)<br>**[knoll](https://bloodbit.maciej-rosiek.workers.dev/knoll/)**: houses along a road by a drag, a wood in a free outline, and the noise of a sawmill as colours on the hills ([code](examples/knoll/knoll.blood)) | [![Thorp](docs/pictures/thorp.png)](https://bloodbit.maciej-rosiek.workers.dev/thorp/)<br>**[thorp](https://bloodbit.maciej-rosiek.workers.dev/thorp/)**: ten people with a day, thirst and a memory; steal a cup, go away for three days, and the guards know it ([code](examples/thorp/thorp.blood)) | [![Errands](docs/pictures/errands.png)](https://bloodbit.maciej-rosiek.workers.dev/errands/)<br>**[errands](https://bloodbit.maciej-rosiek.workers.dev/errands/)**: a market square that another program or the page plays by messages ([code](examples/errands/errands.blood)) |
| [![Flyover](docs/pictures/flyover.png)](https://bloodbit.maciej-rosiek.workers.dev/flyover/)<br>**[flyover](https://bloodbit.maciej-rosiek.workers.dev/flyover/)**: draw streets, bridges and rails in the hills; 200 cars and two trains find their way at once ([code](examples/flyover/flyover.blood)) | [![Loaf](docs/pictures/loaf.png)](https://bloodbit.maciej-rosiek.workers.dev/loaf/)<br>**[loaf](https://bloodbit.maciej-rosiek.workers.dev/loaf/)**: five porters carry grain, flour and bread; take the mill away, and each place says what it lacks ([code](examples/loaf/loaf.blood)) | [![Dominoes](docs/pictures/dominoes.png)](https://bloodbit.maciej-rosiek.workers.dev/dominoes/)<br>**[dominoes](https://bloodbit.maciej-rosiek.workers.dev/dominoes/)**: 100,000 dominoes in one line; only those that fall cost time ([code](examples/dominoes/dominoes.blood)) |

## More

- [docs/api.md](docs/api.md): what a game can call. [docs/tasks.md](docs/tasks.md): which part does what, with an example. [AGENTS.md](AGENTS.md): where agents and other contributors begin, with a page to [make a game](docs/games.md) and one to [work on the engine](docs/engine.md).
- [docs/roadmap.md](docs/roadmap.md): what exists and what comes next. [docs/release.md](docs/release.md): what version 1.0 needs.

## Licence

MIT, see [LICENSE](LICENSE). Some parts are the work of others and keep their licences: [THIRD_PARTY.md](THIRD_PARTY.md).
Give both files to the players with your game. Your game can have any licence.
