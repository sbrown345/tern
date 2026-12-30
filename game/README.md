# Tern

You are the mechanic of Tern, a small space station. The lights go out, the crew sleep on, and the machines that look after the place no longer listen. [PLAN.md](PLAN.md) has the whole story and every level, with spoilers. There are twelve levels, for the fēnix 9 Pro 51 mm: Blackout Stores, the Garden, The Drain, Waterworks, The Tram, The Loop, the Star Deck, The Breach, Outside, the Cold Store, the Coolant Hall and the Reactor, and a workshop to try the gun in.

| Control | What it does |
| --- | --- |
| UP and DOWN in a menu, or a tap | Choose a row. **LEVELS** goes straight to any level, and marks the one you are in |
| MAP in the pause menu | The plan of the level, with an arrow where you are and the way out in green. BACK, START or a tap closes it |
| CONTROLS on the title or in the pause menu | Two pages: what the buttons do, then what a finger does. UP, DOWN, START or a tap turns them, and BACK closes them |
| DEMO on the title | The game plays its whole story by itself. Press any button to pause it and play on from there |
| ABOUT on the title | That Tern was made with monkeyjump, and a code for each repository that a phone opens |
| The speaker on the title | Turn the sound on. Every launch starts silent on a watch, and with sound in a browser, which `web.jungle` builds |
| Any button but BACK, a tap or a swipe in the title's first half second | Nothing, so that a second press while the app opens starts no level |
| START | Pick the row. In a level, fire. When a hand shows, press what is in front of you, or take the zip line |
| UP, DOWN | Walk, step back, or stop |
| Hold a finger on the left or right | Turn |
| Hold a finger in a top corner | Walk and turn at once, round a bend. If UP already walks, only steer |
| Hold a finger in the middle, or in a bottom corner | Walk, or strafe |
| Swipe up | Turn the gun to its next drum, or take the visor off |
| Swipe down | Put the visor on, once you have it |
| Any button in a scene | Skip it |
| BACK | Pause, or go on. While a level loads, go to the title. On the title, leave |
| SAVE, LOAD in the menu | Keep the game as it is, or pick a saved one by its picture. UP, DOWN or a swipe turns to the next, START or a tap loads it, and a swipe left then START deletes it |

Walls with a blue stripe are the hull. A charge opens them too, but each hole costs the sleepers some of their air.

## How it works

Tern has no engine of its own. `monkey.jungle` takes in [`source/engine`](../engine/source/engine) from Kitbash, and [`art/bake.py`](art/bake.py) runs Kitbash's. What is here is what makes it Tern:

- **Levels.** [`levels`](levels) has one file for each: its map, heights, lamps, props, things, scenes and script. Nothing else has to change with a level, apart from its name in `art/plan.py`.
- **Script.** A level's script is a list of rules such as `when(shot("1"), prop("1", 1), scene("lamps"))`. [`art/story.py`](art/story.py) has every event and act, and turns them into numbers. `source/Story.mc` runs them.
- **Scenes.** `film` moves the camera between places at set times and does things on the way. A scene that has been seen isn't shown again when you retry.
- **Into the player's eyes.** Each level starts behind the mechanic, and the camera flies into the back of their head. A level names its `flight`: where the camera is first, and how long it takes. His pictures are let go of afterwards.
- **Things seen from every side.** `MODELS` in `art/plan.py` lists the machines and loose things. Each is rendered from up to nine sides, whose mirror images make sixteen, and `Cast.model` picks the one that fits how it stands. They are packed tightly into one sheet, and `MODEL_CELLS` says where each is and where in it the thing's own middle is. A machine turns round in 1.1 s, through the sides between.
- **People.** The mechanic is a posed 3D body, rendered from every side in Unreal: a MetaHuman, moved by CMU's motion capture. The renders aren't in Git. [`art/people.py`](art/people.py) makes the watch's pictures of them, and `source/Worker.mc` moves and draws him, both in a room and before the camera is in his eyes. It loads two frames at a time, and only from the side that he is seen from. He moves by the length of his steps, so his feet don't slide. A level's `worker` says where he is and what he does over and over: `wait`, `walk`, `turn`, `fix` and `ready`. He only fixes what is still there. In the first level he sleeps on the floor and wakes, and the player opens their eyes and stands up. `bun game/bench/worker.ts Tern.prg` checks it. The Loop's camera screens show him from a small sheet of their own. The liquid metal's figure is still made from an older body, [`art/mechanic.glb`](art/mechanic.glb).
- **Light on whoever stands there.** The bake works out the lamps' colour for every square, and the watch tints a figure with that of the four squares round it. The shading on a figure doesn't turn with the lamps.
- **Shadows.** The nearest two machines, the heavy and The Drain's machine included, throw a soft shadow away from the light. The strongest light on a machine counts for nearly all of it, whether a flare, an explosion or the lantern, and where none is near, the lamps do. A polished floor only has them under such a light, as it mirrors the machines anyway. `Shadows.mc` in Kitbash's engine stretches one picture for each of them, which is the sprite `shade` and which [`art/shadow.py`](art/shadow.py) makes. They are drawn right after the floor and the light on it, so walls, steps and machines hide them, and they end where the floor does, at water, pits and steps. A shadow turns and fades over a few frames, and after a slow frame only the nearest machine keeps one. The Keeper, which is a lamp, has none, nor has what is seen through a link, but for a flyer's old spot.
- **Things of flat faces.** The workbench where you start is real geometry. [`art/mesh.py`](art/mesh.py) builds it and bakes its light, and works out for every half square which faces show there and in what order. `Mesh.mc` only turns their corners and fills them. Small flat things, such as the tools on the wall, are pictures. After three slow frames in a row it draws a plainer stand-in, until the bench has been out of sight.
- **The machine in The Drain.** It is four squares high and walks. `source/Giant.mc` moves a skeleton of joints: four feet that step in pairs, knees that bend to reach them, and the hull above. Each foot, shin, thigh and the hull is a picture, chosen by the side you see it from and stretched between its joints. Shins and thighs have 32 sides. `art/cast/limbs.py` renders them, and a level's `models` names those it needs. The head and claw are pictures from all round, bent to fit the view, as in MJ Vitrine II: `art/cast/orbit.py` renders them, `around_sheets.py` packs them and `Impostor.mc` draws them. A level's `shaft` names the squares with no roof, so that it has room to stand.
- **Lamps.** A machine's amber lamp is a picture of its own, so it stays bright in the dark and shows which way the machine faces. It turns red when it strikes.
- **The gun.** [`art/star/gun.py`](art/star/gun.py) models it, and [`art/hand.py`](art/hand.py) makes the watch's pictures. For charges only the drum is drawn anew, in violet or dark.
- **The flyer.** [`art/cast`](art/cast) has it. Its blades are one picture that turns, and it lies on the floor with its lamp out until its level lets the machines hear.
- **The heavy.** A gantry with a claw, also in `art/cast`. It opens the claw to warn you, then snaps it shut. Those two poses are photographed from as near as you see them. The first claw that comes at you opens slowly, under the words STEP BACK, and so does each one until you have got out of the way of one (`teach` in `Story.mc`). Waterworks and The Tram have little graphics memory left, so their `small` names it and they get its smaller pictures.
- **Changing walls.** A prop is a wall with more than one part, such as a valve that is open or shut.
- **Straight edges.** A wall right beside you gets its rails drawn again as polygons, as its picture's pixels are coarse from there.

- **The zip line in Waterworks.** Steam from two pipes shuts it off. Close both valves, one on the wall of the ledge and one down by the start. Its handle's lamp then turns green, and START near it takes hold.
- **The dark in The Drain.** The level has a `lantern` and no lamps, so all its light is the torch on your shoulder. Only parts in `CELLAR` can be used there. `LANTERN_DIES` in `source/Tuning.mc` says how far it reaches.
- **The hunt in The Drain.** `gaze` in a level's script says what the machine does. `gazes`: it stands, and its head turns to you while you can't see it. `gone`: it isn't there, which the story no longer uses. `stalks`: it walks only while its lamp is out of your sight. `hunts`: it walks all the time. Near enough, it stops and drops its claw where you stood a moment before. Without a place in its `gaze` it stays where it stands. A shot in its lamp blinds it for about two seconds. It can't follow you under the low roof.
- **The Garden.** `art/plants.py` has its walls, beds and plants, and `art/lawn.py` paints its sky and its floor. A level with `lawns` and `grass` gets that floor, and `torn` names the squares where the sky has come off. `haze` and `roofhaze` say how much darker walls and the high roof get for each square they are farther off.
- **A window in a wall.** `pane` in a level says where a round window is: its square, the way it faces, its height and width, and how high the planet stands. `PANES` in `art/plan.py` names the wall parts whose glass is cut out, and `Outlook.through` draws the live stars and planet there.
- **Specks and beams.** A level's `motes` is the box that specks drift in, and `beams` are the lamps that a script turns with `beam(n)`, or puts out with `beam(-1)`. `source/Motes.mc` and `source/Beams.mc` draw them. [FEATURES.md](FEATURES.md#f-the-specks) says how.
- **Holes in walls.** `K` in a map is a cracked wall and `H` a panel of the hull. A level's `mends` names the group of machines that weld its holes shut, in `source/Mends.mc`. `gale(x, y)` pulls everything loose to a place, and `fall()` drops the crew's lamps. A level has at most 11 doors, and a run of them side by side counts as one.
- **The liquid metal.** A level's `silver` says where it lies, and which prop is the leak it can fill, the square before that and what sprays from it. `metal(1)` wakes it and `freeze()` holds it in the leak. A rule on `plugged` or `frozen` runs when it gets there. `source/Silver.mc` moves it, and `art/cast/silver.py` makes its pictures. It mirrors the hall, and frost grows over the leak when it freezes: [PALETTES.md](PALETTES.md) says how, and which scripts to run after `bake.py`.
- **The Keeper.** A level's `keeper` is the middle of the core that it hangs round. `keeper("hangs")`, `"seeks"`, `"gazes"` and `"yields"` say what it does. A rule that starts with `blinded()` only holds while its eye is shut, and waits for another try if not. `source/Keeper.mc` moves it, and `art/cast/great.py` makes its pictures. A prop such as `5up` is the wall over prop `5`.
- **Open space.** `*` in a map is a square with nothing in it. It can't be walked on and can't touch the map's edge. `outlook` says which way the planet is, in degrees. `source/Outlook.mc` draws it.
- **Outside.** A level whose `shaft` covers all of it has no roof anywhere, and `sides` gives the walls' light by which way they face. `sails` lists the sun panels: where each mast stands, its width, foot and head, and whether it is shut, open or loose. `sail(n, 1)` in a script turns one across the sun. `source/Sunside.mc` draws the planet, the station, the sails and their shadows on the floor, and burns whoever is out of the shade for more than 1.5 seconds. The sails and shadows are real polygons. The station and the planet are one picture all the way round, which `art/afar.py` renders in Blender, so they don't shift as you walk. `flown` names the empty squares that a film flies over.
- **The Cold Store.** `polished` in a level is a box of floor that mirrors the walls and machines. `locked` keeps the gun from firing, and a rule on `clicked` runs when someone tries. `court` names a group of machines and the places they move to when the player comes near. `wipe()` shows whoever sleeps behind a capsule's glass, under frost that a finger wipes off, or START in strokes. `source/Court.mc` and `source/Rime.mc` do both, and `art/rime.py` makes the walls and capsules. Wren's face is a generated picture of nobody real.
- **The end.** After the Reactor `source/Finale.mc` plays a film with no level in memory. Tern leaves and the Petrel comes along straight lines. Seen from such a line a thing only changes by how far off each part of it is, so `art/farewell.py` renders both in Blender in slices across the line (`art/lines.py`), and the watch draws each slice as large as its own distance makes it. Farther off all the slices are one picture, in copies of several sizes that `art/slices.py` makes. All of it together needs more than the graphics pool holds, so `art/reel.py` cuts it into strips, and `source/Reel.mc` unpacks a strip at a time into the picture that comes next and lets go of those that are past. If the watch has no room for a slice, one of the copies stands in for all of them, and the film goes on. The sky, the lamps and the frost are drawn live. START or BACK skips to the last card. Each hole you made in the hull, but for the one in The Breach, leaves one of the sleepers' lamps amber.
- **Another time.** `then` in a level is what its visor says, and `THEN` in `art/plan.py` what each part was. `alarm` lists that time's lamps, and `then=True` or `now=True` on a thing says that it is only there in one of them. `visor(1)` in a script gives the player the visor and `visor(0)` lifts it. A prop that is something else in the past can only be pressed there. `source/Visor.mc` moves it.
- **A side of glass.** `deck` in a level says from where to where its window goes. `shutters(ms)`, `petrel()` and `adrift()` in a script open it, send the ship past and take away the weight. `source/Deck.mc` draws all of it. `glass` names the two halves of a pane, and `outlook_up` lifts the planet over the horizon.
- **A sunrise.** `dawn(ms)` in a script brings the sun up over the planet beyond a side of glass. Until then it is night there, with polar lights and lightning. The planet stays one picture: `source/Dawn.mc` lays two pictures of numbers over it, one that darkens and one that adds light, and gives each a new list of colours as the sun climbs. `art/dawn.py` makes them all from the planet's own picture. They leave the memory once the sun is up.
- **The heart.** `heart()` in a script starts the Reactor's core: fire climbs in its columns, and each beat sends light out through the room. Every pixel of `heartbeat.png` knows how far the light has to go to it, so one new list of colours moves all of it (`source/Heart.mc`). That only fits from one place, so the film's camera stays there. `art/heartbeat.py` makes it, and needs `art/heartroom.png` taken again if the room changes.
- **A lift.** `descend()` in a script takes the player down: the room stays, and the wall that the level names in `descent` slides up past them in the car's light. No floor moves, so nothing else has to know about heights. The Coolant Hall ends with one.
- **Ice.** A level's `ice` names the middle of a wall that faces south, and frost creeps over that wall as the player comes up to it. It uses the picture that the liquid metal's leak freezes with, and gives its memory back once the player is out of sight. A level can have this or a lift, not both. The Cold Store's way in has it.
- **Explosions.** `art/blast.py` works out the fireball as a volume of burning gas and draws its nine pictures, in about 12 s. `source/Wrecks.mc` adds what is different each time: sparks, pieces that bounce and shrink away, smoke, and under a canister a burnt floor.
- **Holes in the hull.** A door `H` that `hull` lists opens on the live sky when something explodes beside it, with the planet, torn plates that glow for a while and air that drags loose pieces out. `Gash` in `source/Wrecks.mc` draws it. A level with an `outlook` shows space by itself instead.
- **Saved games.** There is room for 10 saves, and each takes about 5 to 16 KB. `source/Saves.mc` stores what the level has come to, and a picture of the view. The watch lets no app store a picture that it drew, so `Tape.mc` in Kitbash's engine writes down one frame's drawing, and the list of saves draws that again from the game's own pictures without loading the level. The screens in The Loop show what their cameras see, drawn once more for the save. Shots, blasts and machines on their way down aren't kept, and no game can be saved during a scene, a ride or a rush. After a change to what `Story.keep` returns, or to a tape, raise `SAVE_VERSION`. A save of a level whose map has changed since starts that level again.
- **Speech.** `speak("NAME")` in a script says a line of [`voice/lines.json`](voice/lines.json) once in a game, with subtitles. The watch plays one sound at a time, so other sounds are left out meanwhile. The recordings are [ElevenLabs](https://elevenlabs.io) voices in `voice/takes`, and [`voice/speak.ts`](voice/speak.ts) gets them ready for the watch. A line without one is spoken by [Kokoro](https://huggingface.co/hexgrad/Kokoro-82M), an open model (Apache 2.0). After adding a line, bake everything, as the levels know lines by their number.
- **Sounds.** ElevenLabs made these too, from the words in [`audio/sounds.json`](audio/sounds.json). They are in a private repo, `tern-sounds`, as [Build](#build) explains. [`art/sounds.ts`](art/sounds.ts) trims and evens out its `takes`. Between other sounds each level plays a quiet bed of its own, which also keeps the watch's speaker warm. A sound that is often heard, such as the gun, has two or three takes that are played in turn. The watch plays only one sound at a time, so a shot, the hit and the kill are mixed into one clip beforehand: `layers` lists the parts of each, and [`audio/layers.json`](audio/layers.json) the words they were made from.
- **Menus, signs and words.** One design for all of them, which came from [Juice](https://www.tryjuice.ai) and is followed to the pixel: Orbitron and Roboto Mono, a slate pill for what is picked, line icons, discs for the levels' numbers and an outlined panel for the station's signs. `source/Screens.mc` draws it, with its measures in pixels of a 466-pixel screen. In play a colour means something, such as health, each drum's cells and the Keeper's words. Words are in sentence case.
- **Letters, logo and backgrounds.** [`art/letters.py`](art/letters.py) makes the watch's fonts, the icons, the name on the title and the pictures behind the title, the list of levels and the end of a life. The fonts are under the SIL Open Font License in [`art/fonts`](art/fonts), and Juice's pictures are in [`art/ui`](art/ui). [`art/outside.py`](art/outside.py) renders the station of the opening in Blender.
- **Tools for testing.** A debug build has a **DEBUG** row in the pause menu: frame times on the screen, no harm, full cells and charges, and the next level. In a page from `mj web --debug`, the **Station** tab shows the map with what the story waits for, and its buttons switch levels.

## A new machine

Build it in [`art/cast`](art/cast) from what `forge.py` has, as [`heavy.py`](art/cast/heavy.py) does: its front towards -y, in the pose it's asked for. Say in `roles.py` how it is photographed, in `sheets.py` which pictures the game needs, and in `MODELS` how many poses it has. Then render and bake it:

```sh
blender -b --factory-startup --python game/art/cast/render.py -- heavy warn,strike 0,1,2 all,lamp
uv run game/art/bake.py Drain
```

The numbers are its sides, from its front at 0 to its back at 8. `art/render.py` renders the rest, which needs Blender 5.3 and [uv](https://docs.astral.sh/uv/). It renders on an NVIDIA card or a Mac's own graphics, else slowly on the processor:

```sh
blender -b --factory-startup --python game/art/render.py -- walls
blender -b --factory-startup --python game/art/render.py -- relief
blender -b --factory-startup --python game/art/render.py -- props
blender -b --factory-startup --python game/art/render.py -- tiles
blender -b --factory-startup --python game/art/star/gun.py -- held charge spent lying
blender -b --factory-startup --python game/art/outside.py
sh game/art/cast/render_all.sh
uv run game/art/cast/sheets.py
uv run game/art/bake.py
```

A level alone needs neither Blender nor its renders to have changed: `uv run game/art/bake.py Stores` bakes it by its `tag`, from renders made before. After adding a part, bake everything, as the levels know parts by their number.

`bake.py` ends with [`art/trim.py`](art/trim.py), which keeps out of the app the wall pictures that no level loads and the slants that `Kit` never copies, as the store has room for 64 MB. If a level starts to need slants that were cut, it stops and says which picture to bake again. The smallest wall pictures are left out too, as `Kit` makes them from the middle ones. It also rewrites the PNGs in colours that look the same in the watch's 16 bits and take a third less room, so run it again after any other script here that makes pictures.

## The gun's drums

**LEVELS**, then **WREN'S WORKSHOP**, has all six to try, on machines that sleep. `source/Arms.mc` runs all but the charges.

**LEVELS**, then **TRIAL ROOM**, is where new ideas are tried. Walk north for the first, Adrenaline. [FEATURES.md](FEATURES.md) says which are in and what each costs.

| Drum | Takes | Does |
| --- | --- | --- |
| Bolts | 1 cell | The plain shot |
| Charges | 1 charge | Flies, lights the room and opens cracked walls |
| Arc | 2 cells | Lightning that jumps to as many as three machines and stuns them |
| Rivets | 2 cells | Five at once, which push back what they hit |
| Flares | 3 cells | Stick to a wall or a machine and burn there for 11 seconds, with green light |
| Linker | Nothing | Joins two walls. See, walk and shoot through |

`source/Punch.mc` has how each drum feels: how the gun jumps, its flash and its buzz on the wrist, and what a shot leaves where it lands. A wall keeps a dent that glows, for 7 seconds and seven dents at most. Doors and windows keep none. White strokes in the middle of the view mean a hit, and red ones a kill. As mj predicts it, a bolt into a near wall takes about 93 ms a frame for two frames, 82 before it had all that, and rivets about 105 ms, 84 before.

What shows in a link is the other room itself, drawn from where the eye would be behind its wall. The wall in front is then drawn again with an oval cut out of its picture (`Hole.mc` in the engine). A link holds on any bare wall of a level that is all on one height, but not on glass, on what a hand can press, or over a crate. Only the nearer end shows its room when both are in view. The other one is dark.

## Rooms of different heights

A level with a `roof` can have squares with a low ceiling of their own. `low` lists them as boxes: west, south, east and north. Everything else is as high as the roof, and the way from one to the other is an opening under a wall. Blackout Stores, Waterworks and The Tram are built like that.

- A wall in the high part is a plain wall, 1.5 squares high, with a loft over it. `lofts` says which loft goes over which part or letter, and `loft` the usual one. Together they have to reach the roof, or the bake stops.
- From afar, two squares of wall and loft are one picture. `STACKS` in `art/plan.py` names it. From under a low ceiling the lofts are drawn on their own, so two of them are one picture too. `unpaired` turns that off where there is no memory for it, as in Blackout Stores.
- A door needs a low square. The floor can be flat, or have `zones`, a track and pits.
- Water doesn't mirror a low ceiling. It stays black there.
- A sight line from the eye passes the low ceiling's height only once. So the watch draws the high ceiling, then what is above the low ones and partly hidden by them, then the low ceilings, then the rest.
- Long straight views cost most, as every wall has two parts. Bend the ways between halls.

## Emergency lamps

`alarm` in a level lists where they are. The bake makes the walls' colours by them alone, and `alarm(1)` in the script switches to those. A thing with `burns` lights the machines and the floor around it red, and the walls too until then.

## Speed

On firmware 8.26, as mj predicts it. None of it has been checked on the watch. The camera is held in every open square at twelve headings, without lights from shots:

| Level | p50 | p95 | Most |
| --- | --- | --- | --- |
| Blackout Stores | 61.4 ms | 82.8 ms | 108.6 ms |
| Garden | 69.2 ms | 101.0 ms | 115.0 ms |
| The Drain | 55.0 ms | 78.8 ms | 96.0 ms |
| Waterworks | 65.8 ms | 98.2 ms | 122.9 ms |
| The Tram | 62.7 ms | 86.7 ms | 101.2 ms |
| The Loop | 61.8 ms | 100.8 ms | 122.7 ms |
| Star Deck | 63.5 ms | 84.9 ms | 105.7 ms |
| The Breach | 60.7 ms | 90.4 ms | 108.1 ms |
| Outside | 70.9 ms | 90.2 ms | 100.7 ms |
| Cold Store | 72.8 ms | 102.9 ms | 134.1 ms |
| Coolant | 54.9 ms | 70.2 ms | 82.9 ms |
| Reactor | 71.1 ms | 96.9 ms | 116.7 ms |

Played from start to exit, The Drain takes about 62 ms at p50 and 85 ms at p95, with 5.95 of the 6.8 MB for pictures. Of the level's 1,483 frames, 13 take longer than 100 ms, up to 114 ms, all with the machine in view.

The tall halls made Waterworks and The Tram 10 to 12 ms slower than when all their rooms were one height. Played from start to exit, Blackout Stores takes about 78 ms at p50 and 109 ms at p95, with 77 of 780 frames over 100 ms, up to 131 ms, Waterworks 73 and 95 ms, and The Tram 78 and 104 ms, with 62 of 929 frames over 100 ms. Frames up to 133 ms come in The Tram's fight over the gulf. Walking past the workbench takes about 63 ms a frame, 25 of them for the bench. Its stand-in takes 18. The Garden takes 70 and 110 ms played, with 284 of 1,147 frames over 100 ms. It has no fights. A low doorway seen in its lake is black, as in Waterworks. Each jet of steam in view costs about 5 ms. The flights into the player's eyes there run at about 12 fps.

Outside takes 71 and 96 ms played, with 13 of 826 frames over 100 ms and 4.48 MB for pictures. `depth.ts` marks 0.133% of its pixels, over the limit of 0.05%: nearly all are steps along the floor's far edges against space.

The Cold Store takes 59 and 99 ms played, with 65 of 1,390 frames over 100 ms and 5.94 MB for pictures. The slowest, up to 142 ms, come while walking in, when the whole hall and its reflection are in view. `depth.ts` marks 0.238% of its pixels: the floor doesn't mirror a low doorway.

With both ends of a link open, whatever shows through the nearer one is a second view to draw. In random play on the levels after The Loop that takes 86 to 122 ms at p50 and 128 to 212 ms at p95, with single frames up to 274 ms in The Breach. An end more than three squares off shows only its glow.

Pictures hold at most 6.6 of the graphics pool's 8 MB, in The Tram. A real watch restarted once with 6.8 MB held, so `whole.ts` fails from there on.

The app has 764 KB of memory. A play through the whole story takes up to 604 KB in mj, and the watch needs more: a build that took 724 in mj ran out of memory on a fēnix 9 Pro (firmware 8.26) in the first level. So whatever belongs to one level, a menu or loading is marked `(:extendedCode)`, which the watch keeps out of app memory. The code that draws every frame is not. The story leaves nothing behind from one level to the next. The watch counts references, so `Story.drop` has to undo every pair of objects that hold each other.

The film at the end holds at most 5.8 MB of pictures. In mj, a debug build's frames take 35 ms on average and 54 ms at most while Tern flies away, and 25 to 35 ms on average in the rest. Only its first frame, which is black, takes longer than 100 ms. To see it without playing, choose Ending under Debug in the pause menu of a debug build, which also logs the frame times of each part.

The workshop is slower. With a link open it takes about 95 ms at p50 and 120 ms at p95, and a fight there 90 and 155 ms. A burning flare adds about 15 ms. [OPTIMIZATION-REPORT.md](OPTIMIZATION-REPORT.md) has what was tried to make it faster.

## Build

The sound effects aren't in Git here, as ElevenLabs' terms don't let them be published as separate files. Put them in `resources/audio` and `sound` once per checkout, and again when `audio/files.json` changes:

```sh
bun game/art/getsounds.ts              # Tern's own, for those who can read the private repo tern-sounds
bun game/art/getsounds.ts --standins   # low quality stand-ins of the same length, for everyone else
```

The speech and the levels' backgrounds are there twice. `sound/small` has speech as Opus and backgrounds at 16 kHz, which saves about 7 MB of the store's 64. `sound/full` has both as they were made, and a browser build uses it. For a watch with more room, put its own line in [`release.jungle`](release.jungle), such as `newwatch.resourcePath = resources;pilot/resources;sound/full`.

Only build with Tern's own for the store, a web page or a film. [Making the sounds and voices again](audio/README.md) has the models, voices and settings.

```sh
mj build game --release
mj web game out/tern.html --build --debug
```

To compare two builds, with the same camera path, link, fights and story routes, and the pixels that differ:

```sh
mj build game --release --out out/new.prg
bun game/bench/run.ts out/new.prg out/new out/old
bun game/bench/route.ts out/new.prg tram out/steps.txt   # plays a level to its exit, and writes its steps for `mj record`
bun game/bench/devtools.ts out/new.prg   # the Station tab in DevTools: a button for each level, and a map of it
bun game/bench/links.ts out/new.prg      # random play with links: nobody may end up in a wall
bun game/bench/explore.ts out/new.prg out/explore  # random play from moments all along each level: no crash, nobody in a wall, and room left for pictures. Name a level and a number for more paths, such as `tram 1000`
bun game/bench/whole.ts out/new.prg out/steps.txt   # the whole story from start to end, played as one game
bun game/bench/onward.ts out/new.prg     # the whole story as one game: no crash, and no memory kept from an old level
bun game/bench/touch.ts out/new.prg      # no control may stay on when one finger lifts and another lands
bun game/bench/saves.ts out/new.prg out/saves  # every level saved part of the way, loaded and played to its end
bun game/bench/memory.ts out/new.prg  # every level left and started again, and saved, loaded and played on, looking for memory never given back or too little left
bun game/bench/demo.ts out/new.prg  # the DEMO, which plays the whole story on the watch by itself. Give it a debug build, which also saves and loads halfway through each level
bun game/bench/pictures.ts out/new.prg out/pictures  # ten saves at once: the pictures of all of them, after the app opens and after each level
bun game/bench/routes.ts  # after changing a route: writes the routes for that DEMO
bun game/bench/screens.ts out/new.prg out/screens  # a picture of every menu, card and sign
bun game/bench/deaf.ts out/new.prg       # buttons and fingers do nothing until the title has shown for half a second
bun game/bench/film.ts out/new.prg       # the film at the end: frame times, and that it plays on when the watch refuses it memory
bun game/bench/leave.ts out/new.prg      # BACK on the loading card goes to the title
bun game/bench/turning.ts out/new.prg    # turning on the spot beside a wheel, switch or lever on a wall may not change its shape
bun game/bench/wrecks.ts out/new.prg     # a wreck's pieces above, at and below the eye may not end the app
bun game/bench/train.ts out/new.prg      # the train of The Tram breaking through beside the player may not leave them in a wall or over the gap, saved and loaded or not
```

Kitbash's checks take Tern's builds too:

```sh
bun engine/held.ts game/bin/Tern.prg 0 none
bun engine/depth.ts game/bin/Tern.prg 0,1,2,3
```
