# MJ Tern: the big features

Spoilers. Ten ideas that show what a fēnix 9 Pro can do, and what became of each. An idea is only turned down after it has been built and measured. Times are predictions of `mj` for firmware 8.26, not from a watch.

| | Feature | Place | State |
| --- | --- | --- | --- |
| B | [Adrenaline](#b-adrenaline) | First in The Tram, then rarely | **In the story.** Also playable in the Trial Room |
| H | A machine that only moves when you don't see it | The Drain | **Playable.** Four squares high. On your way back it walks only while its lamp is out of your sight. Once the gate is open it hunts you in plain sight |
| A | Shoot out the power. Emergency lamps come back one by one | Blackout Stores | **In the story.** [How it works](#a-the-blackout) |
| E | Cut holes you can walk through. Machines mend them | The Breach | **In the story.** [How it works](#e-the-holes) |
| F | Thick clouds of drifting specks that light colours and blasts throw about | Garden. Later Outside and Reactor | **In the story.** [How it works](#f-the-specks) |
| G | Cameras that open doors and set traps far away | The Loop | **In the story.** [How it works](#g-the-cameras) |
| C | The Petrel fills the window, and its shadow crosses the room | Star Deck | **In the story.** [How it works](#c-the-petrel) |
| I | A helmet that shows the same place at another time | Garden | **In the story.** [How it works](#i-the-visor) |
| D | A machine of liquid metal that falls apart and gathers again | Coolant Hall | **In the story.** [How it works](#d-the-liquid-metal) |
| J | A boss as large as the room | Reactor | **In the story.** [How it works](#j-the-keeper) |

## How each one gets in

1. It is built in the **Trial Room**, the last level in the list.
2. It is measured there: how long frames take, and how much memory it needs.
3. It gets one place in the story, for a reason that the story gives.
4. This page says what landed, what didn't and why.

## A. The blackout

You shoot the fuse box and the station goes black. One red lamp comes on at the far end of the hall, then the next one nearer, then all of them. Two flyers stand between the racks that weren't there before. You walk back through the red dark, and at the loading bay somebody puts the power back.

- **The lamps are baked.** They never move, so the bake works out a second set of wall colours for them, with their shadows. The watch swaps to it, which costs nothing. As live lights, two lamps took 14 ms and the other four stayed dark.
- **Still live:** their light on the machines and the floor, and the lamps while they come on one by one.
- **The hall's roof isn't drawn** while the lamps are so low. It was black anyway, and that saves about 4 ms.

| Cost | p50 | p95 | Longest |
| --- | --- | --- | --- |
| The dark hall, camera held, with every lamp on | 69 ms | 83 ms | 108 ms |
| The whole level, played | 78 ms | 109 ms | 131 ms |

Before the blackout the level took 66 and 94 ms. 77 of its 780 frames now take over 100 ms, most of them in the fight on the walkway, which overlooks the whole hall.

## F. The specks

Pollen hangs in the Garden's air. It is in the Trial Room too, where charges can be fired through it.

- **They come in clouds.** Each cloud is one of three pictures of 120 to 330 specks, with a place in the room, so it moves past you properly as you walk. It turns slowly and bobs. Far clouds fade out.
- **More specks cost nothing, more clouds do.** The first try had 60 small clouds in view and took 52 ms. A third as many, each wider and denser, look the same and took 17.
- **Light colours them.** A charge turns them violet as it passes, and its blast orange.
- **Blasts and shots push them.** The cloud flies outwards, spreads and drifts back. A whole cloud moves, not each speck.
- **The lamps' beams** in the Garden are three see-through shapes in each other, with specks of their own.

| Cost | |
| --- | --- |
| 16 clouds in view, in the Trial Room | 14 ms |
| About 6 clouds in view, in the Garden | 6 to 11 ms |
| Both beams in view | Up to 9 ms before they lost a quarter of their shapes |

## I. The visor

The Garden has gone wild. A gardener's visor lies by the lake, and through it you see the room as it was 214 days ago: a summer sky, trimmed beds, and the machines tending them. Ivy hides both lamps now, so you find them in the past. Swipe down for the visor and up to take it off. You can walk about in either time.

- **One map, two of everything on it.** Each part of a wall has a twin, and each floor and ceiling a second picture. The level's lists of walls are the same, so the watch only reads another table.
- **The past is lit by its own lamps.** They are baked as the emergency lamps are in Blackout Stores, and they stay on when the Keeper puts the others out.
- **The wipe is two still pictures.** The room is drawn once at each time, then the visor's edge slides over the two. Drawing both rooms in every frame took 200 ms a frame.
- **It shows, it doesn't change.** What you do there happens now: turn a hidden lamp and the ivy is off it.

| Cost | p50 | p95 | Longest |
| --- | --- | --- | --- |
| The level, camera held | 69 ms | 101 ms | 115 ms |
| The level, played, debug build | 70 ms | 110 ms | 284 of 1,147 frames over 100 ms |

Its pictures take 5.23 of the 6.8 MB, against 3.61 before, and 0.87 more while the visor moves. The slow views look across the lake along the whole room. A third time would not fit.

## B. Adrenaline

A machine sends a charge at you. Just before it hits, time nearly stops and you are turned to face it. Tap what to shoot. Then the gun fires at each mark in the order you tapped.

- **It can be lost.** The charge creeps closer while you think, so the same choice that saves you at once kills you 3.5 s later.
- **The order matters.** Shoot the flyers first and the charge last, and you get all three if you are quick.
- **START** fires early. **BACK** takes the last mark away, or pauses if there is none.
- A mark goes to a charge, a machine, a drum of fuel or a fireball near the finger, or else to the wall.
- The volley takes no cells, so nobody dies for having run out.

Played by a script in the Trial Room, with three marks:

| Marks | Ends |
| --- | --- |
| Charge, flyer, drum | Alive |
| Flyer, flyer, charge | Alive, both flyers down |
| The same after 3.5 s | Dead |
| None | Dead, 3.9 s after time slowed |
| Two on the walls | Dead |

| Cost | p50 | Longest |
| --- | --- | --- |
| Time slowed | 91 ms | 92 ms |
| The volley | 70 to 82 ms | 98 ms |

Of the 91 ms the room itself takes 77. The dark rim takes most of the rest. It needs no more graphics memory.

**In The Tram**

The train breaks the hull. A heavy on the far side sends a charge at the hole to mend it, and you see that happen. Then you ride out of the same hole, and its next charge is on the way. You get two marks:

| Marks | Ends |
| --- | --- |
| Charge, drum | Alive. The drum takes the heavy with it |
| Flyer, charge | Alive, one flyer down |
| Flyer, flyer | Dead |
| None | Dead |

It takes about 100 ms a frame there, up to 112, and the volley up to 125. The gun drops out of the way of what there is to tap. The charge doesn't light the walls while time is slow, and the machines think in one frame of three, which together saved about 20 ms. The ride steps you back from the cab first, which would hide half of what comes.

**Still open**

- Keep one picture of the frozen room and draw only what changes. It would take 0.41 MB, more than The Tram has free.
- Its other places in the story.
- Whether a hurried tap on a watch counts as a tap. If the finger slides, the watch may call it a drag, which now does nothing.

## D. The liquid metal

A pool on the floor of the coolant hall gets up in your shape and comes at you. Four shots tear it open, and it falls apart in up to 13 lumps that bounce, slide back together and get up again. No shot kills it. Burst it within 4.6 squares of the leak and it runs there instead, to fill the break. Freeze it there within seven seconds, or it comes out again.

- **It is a set of pictures of one model,** nine sides of each pose: six of its walk, four of its rise, two of a strike and two in which it tears. Each lump and pool is a picture too. Where they fly and how they gather is worked out as you play.
- **Its shine is painted in.** It doesn't mirror the room it is in.
- **All of it shares one light a frame.** A light for each lump cost 0.5 ms a lump more.

| Cost | p50 | p95 | Longest |
| --- | --- | --- | --- |
| The level, camera held | 55 ms | 70 ms | 83 ms |
| The level, played, debug build | 61 ms | 102 ms | 36 of 638 frames over 100 ms |

Its pictures take 5.07 of the 6.8 MB, about 1 MB of it for the metal.

## J. The Keeper

What looks after the station is a lamp 1.9 squares wide, on a neck that hangs from a rail round the Reactor's core. Its light looks for you. Stand in it for 0.7 seconds and the lamp turns red, rears up and slams down where you stood. While it lies there, shoot it: its shutter closes for eight seconds, and only then does a breaker hold. Five low alcoves are too small for it. You can't kill it. After the third breaker your gun goes down, and it makes way.

- **Its head can point anywhere.** It is alike all round its axis, so 17 pictures by the angle to your eye are enough, turned on the screen as it lies. Twelve more have the shutter half shut and shut.
- **Its neck is nine pieces on a curve** from the rail to the back of its head, each placed in the room by itself. Pieces off the screen or behind the head aren't drawn.
- **It is not solid.** You can walk through its neck, and its light doesn't stop at a wall.

| Cost | p50 | p95 | Longest |
| --- | --- | --- | --- |
| The level, camera held | 71 ms | 97 ms | 117 ms |
| The level, played, debug build | 84 ms | 105 ms | 119 of 1,187 frames over 100 ms |

It misses the goal of 100 ms by a little. The Keeper takes about 18 ms of a frame. Its level takes 5.6 of the 6.8 MB. `depth.ts` marks 0.185% of its pixels, over the limit of 0.05%: nearly all are a dark strip at the foot of the farthest walls.

## G. The cameras

The Loop's crew rooms repeat until you turn back. A screen by the door shows you from behind, and on the third round a machine that you can't see in the room. In the watch room, buttons under two live screens set off the canisters beside the machines in the next hall.

- **Each camera takes one picture of its empty room** while the level loads. After that the watch draws only whoever moves, over a copy of it, every 180 ms and for one camera a frame. It leaves out whoever a wall hides, and puts back the strips of the empty picture that hide a part of someone.
- **The screens hang on their walls.** Each is drawn in up to six upright pieces, so it leans as the wall does.
- **The person on them is you,** in seven poses from sixteen sides.

| Cost | p50 | p95 | Longest |
| --- | --- | --- | --- |
| The level, camera held | 62 ms | 101 ms | 123 ms |
| The level, played, debug build | 82 ms | 119 ms | 210 of 1,137 frames over 100 ms |

It misses the goal of 100 ms. The slow views look across the watch room at both live screens, with the hall's machines behind them. Its pictures take 6.11 of the 6.8 MB at most.

## C. The Petrel

The Star Deck is a tall room with one side of glass, twelve squares wide. Two breakers roll the shutters up. The planet is behind them, and then the ship that should have fetched everyone slides past without stopping. Its shadow crosses the floor, the ring shudders, and cups and canisters lift off. Three flyers wake at the glass and are only shapes against the light.

- **The ship is two flat pictures, not a model.** Its hull passes seven squares beyond the glass and its near racks four, so they slide over each other. Each is drawn in slanted upright strips, as far as the window shows it, so it has true perspective from anywhere in the room.
- **Its shadow is worked out.** The sun comes in through each pane and lands on the floor. The part of it that the ship stands in front of is left out.
- **Everything beyond the glass is copied to buffers** while the level loads. A picture's first use from a resource took up to 180 ms.

| Cost | p50 | p95 | Longest |
| --- | --- | --- | --- |
| The level, camera held | 64 ms | 85 ms | 106 ms |
| The level, played, debug build | 87 ms | 119 ms | 137 of 656 frames over 100 ms |

The slow ones are the fight, with the ship still in view. Its pictures take 5.88 of the 6.8 MB.

## E. The holes

The Breach has six rooms and no open doors. You blow a hole in a cracked wall and walk through it. Two machines come to weld it shut behind you, a plate at a time. The last wall is the hull. It tears open five squares wide with the planet behind it, and the air carries the machines out past you. All twelve lamps on the crew's ring drop, and then you go out too.

- **The hole is cut out of the wall's picture.** The room behind it is drawn first, as it is through a doorway. The hole has a ragged edge of eight corners, with bent metal round it that glows for five seconds.
- **A machine finds its own way to the hole,** and only welds while nobody stands in it. Shoot it and its plates fall off.
- **You can't get stuck.** With no charges and none in reach, a pack turns up behind you.
- **Past the hull there is nothing:** no floor, walls or ceiling, only stars and a picture of the planet that turns with you.
- **Adrenaline** comes back here with five marks. The drum of fuel between the two heavies takes both.

| Cost | p50 | p95 | Longest |
| --- | --- | --- | --- |
| The level, camera held | 61 ms | 90 ms | 108 ms |
| The film at the end | 109 ms | | 155 ms |

A glowing hole adds about 11 ms, and one frame of the film takes 374 ms, in the dark of a blink, while the station's picture loads. Its pictures take 4.5 of the 6.8 MB at the end of loading.
