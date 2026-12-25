# MJ Tern

> **Playable demo, in plain grey.** **Purpose:** Find out whether [MJ Kitbash](../kitbash)'s engine can tell a story. **Goal:** 10 fps or more in play, and a new player who always knows where to go without being told.

You are the mechanic of Tern, a small space station. The lights go out, the crew sleep on, and the machines that look after the place no longer listen. Three levels are here so far, for the fēnix 9 Pro 51 mm: Blackout Stores, Waterworks and The Tram. Their walls, machines and tools are simple stand-ins.

| Control | What it does |
| --- | --- |
| UP and DOWN on the title | Choose a level |
| START | Play. In a level, fire. When a hand shows, press what is in front of you |
| UP, DOWN | Walk, step back, or stop |
| Hold a finger on the left or right | Turn |
| Hold a finger in the middle, or in a bottom corner | Walk, or strafe |
| Swipe up | Change between the gun and charges |
| Any button in a scene | Skip it |
| BACK | Pause, then go to the title, then leave |

Walls with a blue stripe are the hull. A charge opens them too, but each hole costs the sleepers some of their air.

## How it works

Tern has no engine of its own. `monkey.jungle` takes in [`source/engine`](../kitbash/source/engine) from Kitbash, and [`art/bake.py`](art/bake.py) runs Kitbash's. What is here is what makes it Tern:

- **Levels.** [`levels`](levels) has one file for each: its map, heights, lamps, props, things, scenes and script. Nothing else has to change with a level, apart from its name in `art/plan.py`.
- **Script.** A level's script is a list of rules such as `when(shot("1"), prop("1", 1), scene("lamps"))`. [`art/story.py`](art/story.py) has every event and act, and turns them into numbers. `source/Story.mc` runs them.
- **Scenes.** `film` moves the camera between places at set times and does things on the way. A scene that has been seen isn't shown again when you retry.
- **Into the player's eyes.** Each level starts behind the mechanic, and the camera flies into the back of their head. A level names its `flight`: where the camera is first, and how long it takes. The mechanic's picture is let go of afterwards.
- **Things seen from every side.** `MODELS` in `art/plan.py` lists the machines and loose things. Each is rendered from up to nine sides, whose mirror images make sixteen, and `Cast.model` picks the one that fits how it stands. A machine turns round in 1.1 s, through the sides between.
- **Lamps.** A machine's amber lamp is a picture of its own, so it stays bright in the dark and shows which way the machine faces. It turns red when it strikes.
- **Changing walls.** A prop is a wall with more than one part, such as a valve that is open or shut.
- **Straight edges.** A wall right beside you gets its rails drawn again as polygons, as its picture's pixels are coarse from there.

## A new machine

Replace its function in [`art/machines.py`](art/machines.py): built round 0, 0, 0 with its front towards -y, in the pose it's asked for. Then set its scale and where its lamp is in `MODELS`, render and bake it:

```sh
blender -b --factory-startup --python demos/tern/art/render.py -- props flyer0-0 flyer0-1
uv run demos/tern/art/bake.py flyer
```

The names of its pictures are the machine, its pose and which of its sides. Without any, `render.py` renders everything, which needs Blender 5.3 and [uv](https://docs.astral.sh/uv/). It renders on an NVIDIA card or a Mac's own graphics, else slowly on the processor. Only the NVIDIA way has been tried:

```sh
blender -b --factory-startup --python demos/tern/art/render.py -- walls
blender -b --factory-startup --python demos/tern/art/render.py -- relief
blender -b --factory-startup --python demos/tern/art/render.py -- props
uv run demos/tern/art/bake.py
```

A level alone needs neither Blender nor its renders to have changed: `uv run demos/tern/art/bake.py Stores` bakes it by its `tag`, from renders made before.

## Speed

On firmware 8.26, as mj predicts it. None of it has been checked on the watch. The camera is held in every open square at twelve headings, without lights from shots:

| Level | p50 | p95 | Most |
| --- | --- | --- | --- |
| Blackout Stores | 42.8 ms | 52.2 ms | 58.9 ms |
| Waterworks | 51.6 ms | 71.8 ms | 86.3 ms |
| The Tram | 50.4 ms | 65.9 ms | 78.1 ms |

Waterworks and The Tram miss the goal of 45 and 57 ms. Played from start to exit, Waterworks takes 59 ms at p50 and 86 ms at p95, and The Tram 65 and 85 ms. The flights into the player's eyes there run at about 12 fps.

## Build

```sh
bun src/cli.ts build demos/tern --release
bun src/cli.ts web demos/tern out/tern.html --build --debug
```

Kitbash's checks take Tern's builds too:

```sh
bun demos/kitbash/held.ts demos/tern/bin/Tern.prg 0 none
bun demos/kitbash/depth.ts demos/tern/bin/Tern.prg 0,1,2
```
