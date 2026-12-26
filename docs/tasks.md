# What do you want to do?

`tools/bit how WORDS` searches this list first, then the other pages, the examples and the names of the API. Each line is one task: its name, other words for it, the parts that do it, the page and an example.
The page has the exact calls; `tools/bit api NAME` shows one from the code. A line without a page needs only [api.md](api.md).

## Begin

- **A new game** (start, project, template, hello world): `sh tools/new.sh ../my-game`, see [games.md](games.md), [cube](../examples/cube/cube.blood)
- **A newer engine for my game** (update, upgrade, version, release notes, what changed, breaking changes): `bloodbit/tools/bit update`, see [changes.md](changes.md), [games.md](games.md#start)
- **A whole small game to learn from** (sample, tutorial, complete, win, lose, round, restart): one file with keys, words, a shader, saves and tests, [coins](../examples/coins/coins.blood), [its tests](../examples/coins/coins_tests.blood)
- **Work on the engine** (feature, repair, contribute, renderer): [engine.md](engine.md), what is planned: [roadmap.md](roadmap.md), what is only an idea: [ideas.md](ideas.md), how well new agents do: [newcomers.md](newcomers.md)
- **A package of my own or of somebody else** (plugin, library, extension, addon): `tools/bit package new NAME`, see [packages.md](packages.md)

- **Begin with a small whole game** (recipe, starter, kit, genre, platformer, shooter, tower defence, puzzle, adventure): `sh tools/new.sh ../my-game shooter`, see [the recipes](games.md#recipes): [platformer](../recipes/platformer/platformer.blood), [shooter](../recipes/shooter/shooter.blood), [defence](../recipes/defence/defence.blood), [puzzle](../recipes/puzzle/puzzle.blood), [adventure](../recipes/adventure/adventure.blood)

## The player moves

- **Walk in first person** (fps, shooter, mouse look, eyes): `app.walk()`, with walls `Walk.step` and a `bump.Walker`, see [bump.md](bump.md), [walk](../examples/walk/walk.blood), a whole game [shooter](../recipes/shooter/shooter.blood)
- **Endless third-person shooting** (survivors, horde, upgrades, choose a weapon, gems, mouse capture, rocket launcher, monster, rain, temple): [temple](../examples/temple/temple.blood) follows a mech through an arena, `horde.blood` says who comes when, `perks.blood` what a level offers.
- **Walk in third person** (character controller, run, jump, stairs, slope, gravity, ground): `bump.Walker` with a `bloodbit.Follow` camera, see [bump.md](bump.md), [court](../examples/court/court.blood), with an animated figure [trek](../examples/trek/trek.blood), a whole game [adventure](../recipes/adventure/adventure.blood)
- **Jump and run in 2D** (platformer, side scroller, jump, second jump in the air, double jump, late jump, coyote time, one way platform, ladder, slope, tiles): `pixel` paints, `flat` moves the figure, see [pixel.md](pixel.md), [cave](../examples/cave/cave.blood), a whole game [platformer](../recipes/platformer/platformer.blood)
- **Move from above in 2D** (top down, stealth, twin stick, maze): `flat.Space` and `input.way`, see [pixel.md](pixel.md), [sneak](../examples/sneak/sneak.blood)
- **Keys, gamepad and fingers at once** (controls, input, buttons, remap, touch, mobile, controller): `app.action`, `input.way`, `app.hints`, [coins](../examples/coins/coins.blood)
- **A camera** (follow, orbit, top view, zoom, shake, cut, collision, cinematic): `app.orbit`, `app.walk`, `bloodbit.Follow`, `scene.shake`, see [cameras.md](cameras.md), [tag](../examples/tag/tag.blood)
- **A camera in 2D** (follow the hero, side view, scroll): `screen.follow`, see [pixel.md](pixel.md), [cave](../examples/cave/cave.blood)
- **A camera over a town** (strategy, rts, top down, bird, pan, city builder): `app.survey`, `app.look_to`, `app.look_after`, [knoll](../examples/knoll/knoll.blood), [mayor](../examples/mayor/mayor.blood)
- **Several views** (split screen, minimap, mirror, portal, security camera, two players): `scene.split`, `scene.inset`, `scene.mirror`, `scene.portal`, see [cameras.md](cameras.md), [tag](../examples/tag/tag.blood)
- **Play over a network** (multiplayer, online, coop, versus, lan, rollback): the package `peers`, see [peers.md](peers.md), [puck](../examples/puck/puck.blood)

## Others in the world

- **An enemy that follows** (chase, pathfinding, navigation, monster, ai, path, round walls, hunt): the package `ways`, see [ways.md](ways.md), [town](../examples/town/town.blood); in 2D [sneak](../examples/sneak/sneak.blood)
- **A figure goes to a place** (walk to, click to move, npc, route): `scene.go` with a path of the package `ways`, `scene.arrived`, see [ways.md](ways.md)
- **A platform that moves** (lift, raft, elevator, carries the hero): `space.carry` before the step of the hero, see [pixel.md](pixel.md), [cave](../examples/cave/cave.blood); the same call of `bump` in 3D, see [bump.md](bump.md)
- **An enemy that walks to and fro** (patrol, platform, turn round, goomba, stomp, jump on the head): the guards in [cave](../examples/cave/cave.blood) and [sneak](../examples/sneak/sneak.blood)
- **Move along a fixed route** (waypoints, track, road, conveyor, slow down, progress, creep): the metres of each one and a list of places, `Field.place` in [content.blood of defence](../recipes/defence/content.blood); a figure that only goes there `scene.go`
- **An enemy that sees** (sight, vision, cone, line of sight, guard, stealth, patrol): in 2D `space.sees`, see [pixel.md](pixel.md), [sneak](../examples/sneak/sneak.blood); in 3D `space.ray` from the eyes, see [bump.md](bump.md)
- **Waves of enemies** (spawn, spawner, horde, tower defence, timer): `app.every` or `app.timer` and `scene.add` in `turn`, from numbers in the code [shooter](../recipes/shooter/shooter.blood), from a text file [defence](../recipes/defence/defence.blood), for thousands entities, see [ecs.md](ecs.md), [swarm](../examples/swarm/swarm.blood), ways for many [town](../examples/town/town.blood)
- **Thousands of things that move** (crowd, bullets, swarm, ecs, entities, particles with rules): the package `ecs`, see [ecs.md](ecs.md), [swarm](../examples/swarm/swarm.blood)
- **Work that takes too long for one frame** (thread, job, async, background, parallel, stutter, lag): `app.beside` and `app.back`, see [jobs.md](jobs.md), [town](../examples/town/town.blood)
- **People with a day and needs** (npc, villager, schedule, behaviour, faction, crime): the package `folk`, see [folk.md](folk.md), [thorp](../examples/thorp/thorp.blood)

## Hits, weight and force

- **Things touch or stop each other** (collision, hitbox, trigger, overlap, wall, pickup, collect): `bump.Space` in 3D, `flat.Space` in 2D, see [bump.md](bump.md), [court](../examples/court/court.blood); for a round pickup the distance of two places is enough, [coins](../examples/coins/coins.blood)
- **Shoot and aim** (gun, bullet, projectile, weapon, raycast, laser, crosshair, aim mark, gun in the hand, hitscan): in first person a ray from `Walk.at` along `Walk.turn()` (`app.ray` is the same as long as the mouse is caught, but on a phone it goes through the finger), then `space.ray` or `scene.cast`, see [bump.md](bump.md), aim mark and gun in the hand [shooter](../recipes/shooter/shooter.blood), [breach](../examples/breach/breach.blood)
- **Bodies that fall and push** (physics, rigid body, gravity, joint, hinge, rope, motor, ragdoll, stack): `bump` with `heavy`, see [bump.md](bump.md), [tower](../examples/tower/tower.blood); in 2D [pixel.md](pixel.md), [toys](../examples/toys/toys.blood), [pinball](../examples/pinball/pinball.blood)
- **Break and dig** (destruction, voxel, blocks, minecraft, mine, explode): the package `voxel`, see [voxel.md](voxel.md), [breach](../examples/breach/breach.blood), [valley](../examples/valley/valley.blood), [tarn](../examples/tarn/tarn.blood); in 2D [underbough](../examples/underbough/underbough.blood)
- **A door that opens, with a key** (lock, room, building, indoors, open a wall): move its node, `space.carry` its body, and give it to the `ways.Map` with `map.refresh`; the key is a field of the game, see [bump.md](bump.md) and [ways.md](ways.md)
- **Shots that run out** (ammunition, ammo, magazine, reload, boxes to pick up, second gun): numbers in the game, a box is picked up by its distance, a magazine in [shooter](../recipes/shooter/shooter.blood)
- **Click on a thing** (pick, select, mouse, drag, point and click, hover, board game, grid, chosen square, cursor on the ground, place a tower, build): `app.pick`, `app.ray`, [pick](../examples/pick/pick.blood), squares [defence](../recipes/defence/defence.blood), whole buildings [plans.md](plans.md)

## Rules of the game

- **Health, damage and abilities** (hp, life, heal, medicine, attack, mana, stats, buff, cooldown, spell, combat, fight, level up, experience): the package `rules`, numbers in a text file, see [rules.md](rules.md), [duel](../examples/duel/duel.blood)
- **Lives and a wound** (hearts, lose, hurt, red flash, invincible, blink, knock back, spikes, fall down): [platformer](../recipes/platformer/platformer.blood), the red rim is `scene.filters` in [shooter](../recipes/shooter/shooter.blood)
- **Win, lose and play again** (game over, end screen, victory, restart, round): a stage in the game, a panel with a button, `app.start_again` or a function that begins a round, [shooter](../recipes/shooter/shooter.blood), [puzzle](../recipes/puzzle/puzzle.blood)
- **Buy and upgrade** (money, price, coins, shop, tower, sell): [defence](../recipes/defence/defence.blood)
- **Carry a thing** (pick up, bring, deliver, on the back, in the hand): attach it with `scene.attach` to a limb from `scene.find`, or move it with the hero, [adventure](../recipes/adventure/adventure.blood)
- **Inventory, loot and crafting** (bag, items, equipment, recipe, drop, chest, shop): rules in [rules.md](rules.md), [duel](../examples/duel/duel.blood); the cells on the window `menu.bag`, see [menus.md](menus.md), [bazaar](../examples/bazaar/bazaar.blood)
- **Dialogue and quests** (talk, conversation, story, choice, npc speech, mission, visual novel): the packages `story` and `talk`, see [story.md](story.md), [tale](../examples/tale/tale.blood)
- **Levels, doors and switches** (next level, room, scene change, event, signal, trigger, key, lever): `app.go_to`, `app.send`, `app.heard`, [gates](../examples/gates/gates.blood)
- **Undo a move** (redo, take back, history, sokoban, puzzle, chess): keep a list of the moves in the game and take the last one back, `Board.undo` in [board.blood of puzzle](../recipes/puzzle/board.blood); with the package `orders` for a large simulation, see [orders.md](orders.md)
- **Time** (timer, countdown, clock, delay, pause, slow motion, speed up, turn based, every second): `app.timer`, `app.every`, `app.speed`, [gates](../examples/gates/gates.blood)
- **Chance** (random, dice, shuffle, seed, procedural, noise, roguelike): `app.chance`, `geo.Noise`, `geo.chance_at`, [land.blood of tarn](../examples/tarn/land.blood)
- **Numbers and levels in text files** (data, config, balance, toml, tuning, hot reload): `app.content`, see [content.md](content.md), [golf](../examples/golf/golf.blood)
- **High score and achievements** (score, best, leaderboard, trophy, statistics): `app.save("best", ..)`, `app.score`, `app.award`, see [shipping.md](shipping.md), [coins](../examples/coins/coins.blood)
- **Things for money** (purchase, in-app purchase, buy, price, restore, store, unlock, premium): `app.offers`, `app.buy`, `app.owns`, see [shipping.md](shipping.md#things-for-money), [bazaar](../examples/bazaar/bazaar.blood)
- **Save and checkpoint** (load, continue, persist, savegame, respawn, slot, test a save between two starts): a value `app.save`, the whole game `app.save_game`, see [saving.md](saving.md), [tower](../examples/tower/tower.blood)
- **A world that remembers** (persistent, open world, chest stays open, differences, mods): the package `records`, see [records.md](records.md), [homes](../examples/homes/homes.blood)

## Build and manage

- **The player builds** (city builder, disaster, placement, blueprint, snap, undo, heat map): the packages `plans` and `spread`, see [plans.md](plans.md), [knoll](../examples/knoll/knoll.blood), a whole city with zones, money, growth and disasters in [mayor](../examples/mayor/mayor.blood)
- **Houses fall down and burn** (destroy a building, collapse, demolish, destruction, rubble, ruin, fire that spreads, burn, flames, soot, firefighter, dust): the package `wreck`, see [wreck.md](wreck.md), [ember](../examples/ember/ember.blood)
- **Roads and rails** (traffic, cars, trains, junction, bridge, pipe): the package `roads`, see [roads.md](roads.md), [flyover](../examples/flyover/flyover.blood)
- **Goods and factories** (economy, production, storage, delivery, resource, factory, money): the package `goods`, see [goods.md](goods.md), [loaf](../examples/loaf/loaf.blood)
- **Orders with a price and undo** (command, strategy, simulation, fast forward, replay): the package `orders`, see [orders.md](orders.md), [hamlet](../examples/hamlet/hamlet.blood)

## Places

- **A level as text** (map, letters, ascii, tilemap, grid): `space.tiles` and `pixel.places` in 2D, see [pixel.md](pixel.md), [map.blood of platformer](../recipes/platformer/map.blood)
- **A level from parts** (level design, kit, curve, spline, fence, boolean, hole, prefab, tiled, ldtk, blender): the package `build`, see [building.md](building.md), [lane](../examples/lane/lane.blood)
- **Put things in their place** (on the table, beside, stack, snap to the ground, scatter trees, random positions, furniture): `scene.put_on`, `scene.put_beside`, `scene.put_down`, `bloodbit.spots`, see [judge.md](judge.md#places-what-floats-sticks-or-cannot-be-reached), [lane](../examples/lane/lane.blood)
- **Is the level right** (floating, stuck in a wall, overlap, wrong size, scale, unreachable, map of the level): `tools/bit GAME places`, `places plan`, `places reach walker coins`, see [judge.md](judge.md#places-what-floats-sticks-or-cannot-be-reached)
- **Why has a value this number** (debug, breakpoint, watch, which line changed it, when did it begin, step back): `tools/bit GAME when PATH < 3`, `who PATH`, see [judge.md](judge.md#time-back-to-the-cause-several-ways-old-tapes)
- **Try several ways from one moment** (what if, compare, branch, fork): `tools/bit GAME fork hold Right 1 or do jump then PATH`, see [judge.md](judge.md#time-back-to-the-cause-several-ways-old-tapes)
- **What does my change do to the game** (regression, replay, golden test, old recordings): `tools/bit GAME save GAME/tapes/NAME.tape`, `tapes`, see [judge.md](judge.md#time-back-to-the-cause-several-ways-old-tapes), [coins](../examples/coins/test.txt)
- **A large land** (terrain, heightmap, hills, mountains, landscape, uneven ground from noise, valley): the package `land`, see [land.md](land.md), [alps](../examples/alps/alps.blood), a small one [valley.blood of adventure](../recipes/adventure/valley.blood)
- **A forest or a city with many things** (trees, grass, instancing, culling, performance, open world): the same shape in a loop, see [drawing.md](drawing.md), [forest](../examples/forest/forest.blood), [city](../examples/city/city.blood), 100,000 nodes that rest [dominoes](../examples/dominoes/dominoes.blood), meshes with millions of triangles [rocks](../examples/rocks/rocks.blood)
- **Load while the game runs** (loading screen, streaming, progress bar): `app.loading`, `app.ready`, `app.grow`, [arrive](../examples/arrive/arrive.blood)
- **Water** (sea, lake, shore, foam, waves): a shader that reads the depth, [shore](../examples/shore/shore.blood); water that flows in 2D [underbough](../examples/underbough/underbough.blood)

## On the window

- **Main menu, pause and settings** (title screen, options, start screen, choose a level, quit, volume): `app.pause_menu`, `app.settings`, `menu.panel`, see [menus.md](menus.md), [bazaar](../examples/bazaar/bazaar.blood), start screen and levels [puzzle](../recipes/puzzle/puzzle.blood)
- **Words and bars on the window** (hud, ui, gui, interface, label, health bar, button, slider, text, message in the middle, value of a bar): `app.label`, `app.menu`, `menu.set`, see [menus.md](menus.md), [paint](../examples/paint/paint.blood)
- **Keys after a click on a button** (focus, Enter begins, button keeps the keys, Space): `menu.focus(button)` gives a button the keys, `menu.focus(bloodbit.Control {})` gives them back to the game, see [menus.md](menus.md)
- **Menus on a phone** (tall window, portrait, upright, layout, narrow): `menu.anchor` moves a panel, `menu.text` fits its lines again, `app.size` tells the shape, look with `resize 390 844`, see [menus.md](menus.md)
- **Show the way to the goal** (arrow, marker, compass, objective, map mark): `app.map` with `app.map_mark`, and a beam of light over the thing, [adventure](../recipes/adventure/adventure.blood)
- **Show where enemies are that nobody sees** (off screen indicator, threat arrow, radar, danger behind): `app.point_to`, see [menus.md](menus.md), [temple](../examples/temple/radar.blood)
- **The body is not where the game thinks it is** (root motion, a clip slides, attack moves the character): `scene.play` with `travels: true`, and `tools/bit GAME check clips` finds it, see [api.md](api.md)
- **Signs over things** (name tag, floating text, damage number, marker, range circle, ring on the ground, decal, debug line): `app.sign`, `scene.decal`, `scene.lines`, see [menus.md](menus.md), [signs](../examples/signs/signs.blood)
- **Charts and tables** (graph, statistics, list, history): `menu.chart`, `menu.table`, see [menus.md](menus.md), [loaf](../examples/loaf/loaf.blood)
- **Languages, large words, subtitles** (translate, localisation, accessibility, colour blind, screen reader): `app.languages`, `app.subtitle`, see [people.md](people.md), [coins](../examples/coins/coins.blood)

## Look

- **Shapes and materials** (mesh, model from code, texture, metal, glass, colour, procedural): `scene.box`, `scene.sphere`, `scene.add`, [shapes](../examples/shapes/shapes.blood), [materials](../examples/materials/materials.blood), a tree of nodes [tree](../examples/tree/tree.blood)
- **Models, pictures, sounds and fonts from the internet** (asset, download, import, gltf, fbx, obj, sprite sheet, free): `tools/bit search`, `tools/bit add`, see [assets.md](assets.md)
- **A figure that moves its limbs** (animation, skeleton, clip, rig, walk cycle, blend, attack animation): `scene.play`, `scene.stride`, see [assets.md](assets.md), [hero](../examples/hero/hero.blood), feet on the ground [trek](../examples/trek/trek.blood), a mesh without bones [golem](../examples/golem/golem.blood), faces [faces](../examples/faces/faces.blood), clothes [outfit](../examples/outfit/outfit.blood)
- **Smooth changes** (tween, ease, juice, bounce, fade, lerp, slide, smoothly): `scene.tween`, `menu.tween`, [tweens](../examples/tweens/tweens.blood)
- **Fire, smoke, sparks and trails** (particles, explosion, effect, vfx, rain, dust, magic): [sparks](../examples/sparks/sparks.blood), particles that hit things [forge](../examples/forge/forge.blood)
- **Light and shadow** (sun, lamp, night, torch, spot, day and night): `scene.sun`, [lights](../examples/lights/lights.blood), many lamps [relight](../examples/relight/relight.blood), [direct](../examples/direct/direct.blood), reflections [chrome](../examples/chrome/chrome.blood), path tracing [rays](../examples/rays/rays.blood)
- **Fog, glow and other effects** (bloom, ambient occlusion, depth of field, motion blur, outline, toon, post processing, shader): [mist](../examples/mist/mist.blood), [studio](../examples/studio/studio.blood), [speed](../examples/speed/speed.blood), [comic](../examples/comic/comic.blood), old television [arcade](../examples/arcade/arcade.blood)
- **Sharp 2D** (sprite, card game, puzzle, vector, parallax, drawing, cartoon): the package `drawn`, see [drawn.md](drawn.md), [stroll](../examples/stroll/stroll.blood)
- **Pixel art** (retro, sprite, 8 bit, tilemap, 2d light): the packages `pixel` and `flat`, see [pixel.md](pixel.md), [cave](../examples/cave/cave.blood), soft light [glow](../examples/glow/glow.blood)
- **The look of old computers** (racing, road, 256 colours, chiptune, vga): the package `retro`, see [retro.md](retro.md), [drive](../examples/drive/drive.blood), [chick](../examples/chick/chick.blood)

## Sound

- **Sounds and music** (audio, sfx, song, footsteps, echo, volume, 3d sound): `app.sound`, `app.play`, `app.music`, see [sound.md](sound.md), [hark](../examples/hark/hark.blood), [bells](../examples/bells/bells.blood)
- **Sounds from numbers, without files** (synthesize, beep, noise, footstep from code, tone): `app.sounds.make`, steps that fit the ground `scene.stepped`, [sounds.blood of adventure](../recipes/adventure/sounds.blood)

## Test, measure, bring to players

- **Test a game** (unit test, bot, promise, invariant, playtest, balance, difficulty): `bloodbit.trial`, `fn promises`, `tools/bit GAME bots`, see [the loop](games.md#the-loop), [coins_tests.blood](../examples/coins/coins_tests.blood)
- **Hold two keys in a test, or play a whole game** (pilot, script, winning run, press, walkthrough): `trial.hold_all`, `trial.down` and `trial.up` for a pilot that decides in each turn, `trial.act`, `trial.turn` for other events, a file of steps for `tools/bit`, see [api.md](api.md#tests-of-the-rules), [win.txt of defence](../recipes/defence/win.txt)
- **Do the controls feel good** (jump height, input lag, responsive, coyote time, buffer, camera loses the player, hit feedback, juice): `tools/bit GAME feel`, `feel hit health`, limits with `expect feel.jump.time < 0.8`, see [judge.md](judge.md), [test of court](../examples/court/test.txt)
- **Is the sound right** (loudness, clipping, too quiet, missing sound, mix, mastering, late sound): `tools/bit GAME hear all`, see [judge.md](judge.md#ears-what-a-player-heard), [sound.md](sound.md), [test of coins](../examples/coins/test.txt)
- **Play the web page by a script** (browser test, click, keys, screenshot of the page, late shader): `tools/bit browser NAME click 640 400 wait 3 look as hit`, see [games.md](games.md#play-the-page-too)
- **What large games taught** (lessons, advice, mistakes, before I begin, plan, assets, art style): [games.md](games.md#what-large-games-taught)
- **See it as on a phone** (portrait, touch buttons, thumb, small window): `tools/bit GAME resize 780 1688 phone look` with the notch, the buttons and the size of the words; the page with `tools/bit browser FOLDER --portrait`, see [platforms.md](platforms.md)
- **Find why it is slow** (performance, fps, frame rate, lag, profile, optimise): `tools/bit GAME report`, see [the loop](games.md#the-loop), [drawing.md](drawing.md), fewer pixels [wheel](../examples/wheel/wheel.blood)
- **Show the frames a second and a debug screen** (fps counter, debug bar, F3, overlay, statistics): `app.show_frames()`, with lines of the game by `app.debug("Enemies", "12")`, see [api.md](api.md#menus), [mayor](../examples/mayor/mayor.blood)
- **How fast and how small is the engine** (benchmark, numbers, download size, compare, three.js, godot): [measures.md](measures.md), [sizes.md](sizes.md)
- **Hot phone, battery, limit the frame rate** (fps cap, vsync, throttling, power saving): the engine does it, `app.menu.ui.screen.most_frames`, see [platforms.md](platforms.md#heat-and-battery), [pocket](../examples/pocket/pocket.blood)
- **Notch, safe area, keyboard on a phone, small words on a dense screen**: the engine does it, see [menus.md](menus.md#phones)
- **Tilt the phone to steer, turn it to aim** (accelerometer, gyro, gyroscope, motion sensor, motion controls): `app.tilts`, `app.input.tilt`, `app.input.swung`, see [api.md](api.md), [marble](../examples/marble/marble.blood)
- **Vibration, share, rate the game, open a link, notification** (haptics, review, reminder, push): `app.rumble`, `app.share`, `app.ask_review`, `app.open_page`, `app.remind`, see [platforms.md](platforms.md#what-a-phone-does-for-a-game), [pocket](../examples/pocket/pocket.blood)
- **Web, phone, Windows, macOS** (browser, android, ios, platform, export, build, port): `tools/bit web`, `tools/bit pack`, `tools/bit NAME phone` for an Android phone, its emulator or the iPhone simulator, see [platforms.md](platforms.md)
- **Release** (steam, itch, testflight, app store, google play, store, publish, crash report, cloud save, ship): see [shipping.md](shipping.md)
- **Name, icon and version of an app** (app id, bundle, package name, app icon, build number, sign, aab, apk): `bloodbit.Window { id, icon, version }`, see [shipping.md](shipping.md#name-id-icon-and-version)
- **Screenshots for the stores** (store page, feature graphic, app store pictures, play store): `tools/bit GAME store`, see [shipping.md](shipping.md#pictures-for-the-stores)
- **Privacy policy, data safety, age rating** (GDPR, data collection, children, privacy label): what the engine keeps and sends, see [shipping.md](shipping.md#privacy-and-age)
- **Another program talks to the game** (server, script, api, messages, remote, embed, iframe): `app.messages`, `app.post`, see [messages.md](messages.md), [errands](../examples/errands/errands.blood)
