# Trial 2-reuse: only work out what changed

**Verdict: WON.** With a link open, moving play is about 8% faster at no cost in memory. A camera that stands still is 36% faster, for 0.41 MB. Neither reaches the goals of 60 ms and at worst 100 ms.

All times are mj's predictions for the fenix 9 Pro 51 mm (firmware 8.26 timings), not the watch. Milliseconds a frame, release builds.

## The idea and how it was adapted

Voxide and Tundra only work out again what changed. In Tern that came to two parts:

1. **Within a frame** (helps moving play): the same number was worked out, or the same strip laid, several times for one link.
2. **From one frame to the next** (only a still camera): the floors and ceilings of both rooms are the same picture, and are painted before anything that moves.

Every update has to redraw the whole screen on this watch, so a kept picture still has to be drawn each frame.

## What the trace said

Debug build, before the open link of the `still` scene, 129 ms:

| Part | ms | Can be kept? |
|---|---|---|
| Floor and ceiling strips, 4 planes and the skirt | 26.6 | only while the camera is still |
| `Walls.draw`, `face` | 25.6 | `past` was read again for every wall |
| The ring | 16.7 | worked out twice, and drawn for the end off the screen too |
| Turning the plans | 9.5 | only while the camera is still |
| Both `Cast.gather` | 5.2 | the hole was read again for every thing |
| The outlines | 4.9 | its upper and lower half share their depths and columns |

At most about 15 ms could go in moving play, and about 50 ms more while still.

## Versions

- Scenes `still`, `stirs` (a machine moves beyond the link) and `turns`: `bd5816ae`. Pinned views get the same time step whatever a frame takes: `6e6cbc5d`. Before that, blades and hovering made builds of different speed differ.
- **V1**, `19c67bbf`: half the outline's sums, in points that are reused. The ring reads each corner once and leaves out pieces off the screen. The skirt goes in bands, so no strip is laid for every piece. The floor beyond stops where its clip does. The fog is no longer filled twice. `Walls.draw` and `Cast.gather` read the hole once.
- **V2**, `bea016a3`: V1 plus `Backdrop`, a kept picture of the floors and ceilings of both rooms. It starts once the camera has stood still for 3 frames and adds 8 strips a frame. The end of a link that is out of view is left out.

p50 / p95 / max:

| Scene | Baseline | V1 | V2 |
|---|---|---|---|
| closed | 53.6 / 73.5 / 79.2 | 53.5 / 73.0 / 78.7 | 53.7 / 73.2 / 78.9 |
| open | 101.8 / 136.3 / 150.9 | 94.8 / 123.5 / 133.7 | 94.5 / 122.3 / 136.1 |
| still | 134.3 / 135.9 / 136.9 | 121.9 / 123.5 / 123.9 | 86.5 / 129.9 / 137.3 |
| stirs | 138.5 / 140.1 / 141.3 | 125.8 / 127.5 / 128.3 | 90.4 / 134.1 / 141.5 |
| turns | 132.8 / 140.5 / 141.9 | 123.8 / 129.5 / 132.1 | 121.7 / 129.6 / 132.3 |
| crossing | 104.6 / 127.2 / 137.7 | 99.6 / 123.7 / 135.2 | 100.4 / 123.2 / 137.8 |
| combat | 102.0 / 160.9 / 186.5 | 91.7 / 148.0 / 172.6 | 93.9 / 148.9 / 173.0 |
| stores | 55.4 / 70.6 / 83.6 | 56.3 / 70.4 / 85.1 | 57.6 / 71.8 / 88.6 |
| waterworks | 58.3 / 101.7 / 115.0 | 74.1 / 100.0 / 116.3 | 58.3 / 102.4 / 117.9 |
| tram | 59.8 / 79.8 / 119.3 | 61.7 / 83.5 / 118.9 | 55.1 / 87.6 / 119.1 |

Mean of `open`: 96.4, 88.6, 88.7. Frames over 100 ms of its 126: 64, 42, 43.

The baseline's `closed` and `open` differ a little from the common brief because of the pinned time step. The three story scenes replay buttons at fixed times, so a build of another speed walks another way: compare them only roughly. `combat` and `crossing` drift for the same reason. With the bot and an equal time step for both builds, the story levels take the same time within 0.2 ms (67.3 to 67.3, 68.0 to 67.8, 72.9 to 72.7).

**Moving:** V1 is all of the win. V2 adds nothing there.

**Still:** frames 2 to 11 build the picture and take 123 to 137 ms, no more than the baseline. From then on a frame takes 85.6 ms against 133.5, and as much is saved with a machine moving beyond. When nothing moves, the player sees no difference, so this is worth something only when they stand and watch or aim, and for the battery.

**Only turning:** nothing could be kept exactly. Every wall, strip and plan changes with the heading. A plan can't serve both views either: even with equal headings they look at different places on the floor's picture. The gain there is V1's.

## Pixels

- `closed` and `turns`: 0 differ.
- `open`: one pixel in one view, on the ring. The lower half now has the upper half's columns, and the two cosines had differed in the seventh digit.
- `still` and `stirs`, once the picture is kept: 3127 pixels. 3057 are plain fog, one 16-bit step of red (4 of 255) darker, as the kept picture has 16 bits. The other 70 (by up to 16) lie outside the round screen.
- Both builds played in step: 289 views with a door opening, a machine waking, a shot, a rocket, a pause, a new end of the link while standing still, a walk through, and the app covered and shown again. Nothing differs but the fog. The bot in all three story levels and three Kitbash levels: 0 differ. For Tern's levels all calls were made free, as the water goes by the clock.

## Memory and stack

- Graphics memory in the workshop: 4.60 MB, V1 4.60, V2 5.02. The other levels are unchanged, as they have no link in the benchmark.
- Stack: no crash at 226 slots. The gameplay script needs 221 or 222 slots in both the baseline and V2. An early V1 overflowed, so `Walls.draw` gave up other locals for its new ones.

## Open

- MJ Stores is flat, so a link can hold there. It peaks at 6.47 MB, and V2's picture would bring it to about 6.88, over the 6.8 limit. Before the linker is given to the player there, take V1 alone or make room. Without memory for the picture V2 carries on without it, but that path wasn't tried.
- Not run on the watch. The gain while still hangs on what drawing into a picture (0.59 ms more) and one full-screen picture cost there.
- Kitbash with the bot needs 227 slots in levels 1 and 2, over the benchmark's 226. The baseline does too.
