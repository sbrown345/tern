# Palettes in Tern

Two trials in the Coolant Hall, and why Tern has no palette floor. Spoilers for Tern.

A palette picture holds numbers, and a list says which colour each number is. Setting a list takes about 20 µs, so a change of list repaints the whole picture for almost nothing. That was timed on a watch with 2 to 64 colours, and the lists here have about 250. **Nothing here has run on a watch.** Every time below is `mj`'s prediction for a fēnix 9 Pro 51 mm on firmware 8.26.

## How Tern draws one

`drawBitmap2` turns, scales and tints pictures, but refuses one with a palette. So the picture in use is first drawn with `drawBitmap` into a small buffer, the plate, and the engine draws the plate as it draws anything else. The plate is made again only when the list or the pose changes.

## The metal that mirrors its room

Each pixel of the metal stores one of 254 numbers, and pixels that see much the same parts of the hall share one. The watch picks one of 32 lists by where you stand. A lamp or a shot nearby is painted over the numbers that face it.

| | Before | Now |
| --- | --- | --- |
| Walking round it, p50 / p95 ms | 62.6 / 69.1 | 65.7 / 74.0 |
| A frame with a gun flash, ms | 71.3 | 77.1 |
| Bursting, p50 / most ms | 95.0 / 97.7 | 95.0 / 110.4 |
| Graphics memory, most in the level, MB | 5.22 | 4.72 |
| App memory in use, KB | about 504 | about 557 |

What it can't do: it mirrors the hall as seen from one spot, never itself, and it doesn't dim with the lamps. In the Trial Room it still shows the Coolant Hall.

## Frost on the leak

Each pixel stores when it freezes, in 31 steps, and which of 8 ways its crystal leans. A list that moves on by a step freezes a little more, with a white edge. Once it has grown, each list makes another way of leaning shine, so the ice glitters as you walk by. It starts when the metal freezes and stays, and `source/Frost.mc` draws it.

| | Without | With |
| --- | --- | --- |
| While it grows, p50 / p95 ms | 52.5 / 55.4 | 60.5 / 67.0 |
| Walking past, p50 / p95 ms | 49.9 / 58.5 | 60.4 / 67.2 |
| Graphics memory, MB | 4.61 | 4.71 |

In the scene itself, with steam and words, frames are 66.7 ms at p50 and 92.4 at most.

About 3 of those milliseconds draw it, 2 set the list and fill the plate, and 2 or 3 sort its three pieces among what stands in the room. The hall is empty by then.

## Why there is no palette floor

A palette floor is one tile that repeats, and moving over it is a change of list. In MJ Sluice it takes a moving frame from 65.3 to 56.1 ms and costs 0.5 MB. Its floor and ceiling fell from 13.5 to 3.1 ms.

- **It would lose the light.** Tern's floors are maps with pools of lamplight, grilles and doorsteps painted in. A tile has none of them.
- **There is less to win.** All of Tern's floors and ceilings take 5 to 12 ms a frame, by level, so a tile would save 4 to 9 ms at best. That scales Sluice's result and isn't a trial.
- **Memory is short.** Just turning round at the start, Blackout Stores and The Tram already peak at 6.7 of the 6.8 MB that are safe.

If it is ever tried, start in the Cold Store. Its floor is nearly one white all over, and it peaks at 6.2 MB.

## Making the pictures again

`bake.py` writes the metal's sheet in plain colours, so run the last three after it. The hall's photographs need a build of Tern.

```sh
blender -b --factory-startup --python demos/tern/art/cast/mirror.py
bun demos/tern/art/cast/hall.ts out/tern.prg
uv run demos/tern/art/cast/mirror_sheets.py
uv run --with numpy --with pillow demos/tern/art/leakice.py
```
