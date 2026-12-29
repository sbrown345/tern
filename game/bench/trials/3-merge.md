# Trial 3: merge equal neighbours, drop covered draws

All numbers are mj's predictions for a fēnix 9 Pro, in ms unless marked. Nothing has run on the watch. The baseline is `8a8c241a`, release build.

| Half | Verdict |
| --- | --- |
| (a) Merge equal neighbours | **LOST.** What keeps the picture saves about half a ms. What saves more changes the picture. |
| (b) Drop covered draws | **WON, small.** 0.5 to 3.5 ms off the mean in levels with one floor height. The goals of 60 and 100 ms are not met. |

The committed game holds only (b), in `fb6ec1dc`.

## (b) Drop covered draws

### What the trace said

`bench/covered.ts` finds draws of which nothing is left to see at the end of the frame. Native time a view, the most that leaving them out could save before the code round them:

| Scene | All draws | Covered or off screen | Largest parts |
| --- | --- | --- | --- |
| closed | 9.6 | 2.2 | floor and ceiling strips 1.2, walls 0.3, fog 0.3 |
| open | 20.3 | 6.8 | link's ring 1.9, link's strips 1.3, room's strips 1.2, link's fog 1.0 |
| still | 39.3 | 8.7 | link's ring 5.4, link's strips 1.7, room's strips 0.6 |

The link's ring, strips and fog belong to trial 2 (`19c67bbf`), so this trial left them alone.

### How it was adapted

The books already list a view's walls from far to near. `Walls.shut` starts at the nearest and closes the view in from both sides with full-height walls. Once they meet, everything behind is left out: farther walls, models, floor and ceiling strips, and a link's end. It looks at 7 walls at most. After a look that finds nothing it rests for 3 frames. Levels with more than one floor height skip it.

### Versions

| Version | Idea | Result |
| --- | --- | --- |
| 1 | One pass over all walls for the farthest depth that shows | Lost: `still` 3 ms slower, and a divide by zero in `crossing` |
| 2 | From the nearest wall on, up to 16 walls | `still` faster, but `closed` 0.8 and `open` 1.3 slower, as looks that find nothing cost 1 to 5 ms |
| 3 | At most 7 walls, and the rest of 3 frames | Won: `fb6ec1dc` |

Versions 1 and 2 were built and measured but not committed. Mean / p50 / p95 / most:

| Scene | Baseline | Version 1 | Version 2 | Version 3 |
| --- | --- | --- | --- | --- |
| closed | 55.2 / 53.6 / 73.5 / 79.2 | 54.9 / 55.5 / 74.5 / 79.0 | 56.0 / 55.1 / 75.5 / 79.3 | 54.6 / 54.0 / 73.7 / 79.3 |
| open | 96.4 / 101.8 / 136.3 / 150.9 | 96.9 / 99.4 / 136.2 / 176.6 | 97.7 / 105.1 / 133.4 / 178.9 | 95.0 / 101.5 / 128.7 / 151.1 |
| still | 133.6 / 134.3 / 135.9 / 136.9 | 136.6 / 137.4 / 139.0 / 140.2 | 126.1 / 126.8 / 128.4 / 129.7 | 123.7 / 124.3 / 126.0 / 137.4 |
| stirs | 138.0 / 138.5 / 140.1 / 141.3 | 141.0 / 141.6 / 143.4 / 144.4 | 130.5 / 130.9 / 132.5 / 134.2 | 128.1 / 128.6 / 130.4 / 141.6 |
| turns | 129.0 / 132.8 / 140.5 / 141.9 | 129.5 / 133.6 / 142.1 / 143.7 | 126.8 / 129.7 / 139.0 / 141.6 | 126.3 / 129.3 / 139.8 / 139.9 |
| crossing | 103.4 / 104.6 / 127.2 / 137.7 | crashed | 103.2 / 105.8 / 130.5 / 152.4 | 103.9 / 104.8 / 129.7 / 142.8 |
| combat | 99.2 / 102.0 / 160.9 / 186.5 | 98.7 / 100.0 / 166.8 / 185.7 | 101.0 / 104.3 / 158.4 / 191.0 | 97.3 / 98.9 / 154.5 / 187.2 |
| stores | 56.3 / 55.4 / 70.6 / 83.6 | 48.3 / 49.7 / 72.2 / 79.8 | 54.6 / 62.5 / 73.3 / 95.9 | 55.3 / 55.1 / 71.6 / 120.7 |
| waterworks | 61.6 / 58.3 / 101.7 / 115.0 | 74.7 / 78.0 / 104.0 / 122.7 | 61.8 / 51.9 / 100.1 / 121.1 | 62.7 / 60.7 / 102.6 / 116.3 |
| tram | 58.5 / 59.8 / 79.8 / 119.3 | 61.0 / 60.1 / 85.9 / 120.5 | 54.0 / 45.4 / 93.1 / 122.4 | 46.5 / 36.1 / 90.3 / 120.7 |

Stores, waterworks and tram replay buttons, so each build walks another way there and the rows only show that nothing crashes. Most of the gain in `still` and `stirs` is a second link end hidden behind walls, which trial 2 also leaves out.

`crossing` is no faster: the mean is 0.5 slower and the slowest frame 5.1 slower.

### The same walk in both builds

`bench/walk.ts`, 900 frames a level with equal time steps, mean:

| Level | Baseline | Version 3 |
| --- | --- | --- |
| Stores | 52.2 | 49.7 |
| Waterworks (more than one floor height) | 67.3 | 67.4 |
| Tram | 61.1 | 57.5 |
| Workshop | 51.4 | 50.4 |

p95 is up to 0.6 higher. The slowest frame went from 85.3 to 89.5 in the workshop and from 71.2 to 72.5 in stores.

`bench/squares.ts` holds the camera in the middle of every square at 8 headings. Mean difference: stores −1.0, waterworks +0.1, tram −1.3, workshop −0.4. The gain sits in some views (5 % of the stores' save 8.8 or more), and a typical stores view pays 0.4.

### On top of trial 2

Merged with `19c67bbf` in a scratch build, against that commit alone: closed −0.7, open −0.8, still −1.2, turns −0.7, and the walks −1.0 (workshop), −2.5 (stores) and −3.5 (tram). 0 pixels differ in closed, open, still and turns. The merge conflicts were moved lines only.

### Pixels, memory, stack

- **Benchmark:** 0 pixels differ in closed, open, still, stirs and turns.
- **All squares, same clock:** 7 of 3,008 Tern views differ, by 2 to 24 pixels, and 14 of 3,104 Kitbash views (levels 0, 2 and 4), by 4 to 89. In the ones looked at, a near wall's top edge sits a few rows low, and a sliver of a farther wall used to show over it. Fog shows there now.
- **No old frame shows through:** with the screen painted magenta before each frame, the same 5 tram views as in the baseline keep a few magenta pixels, none in the stores and none in those Kitbash levels.
- **Graphics memory:** the same in every scene, at most 6.47 MB.
- **Stack:** all scenes run within 226 slots.

### Gameplay tried

The benchmark plays the link, walking through it, a fight, and the three story levels by recorded buttons. Kitbash builds, and 600 frames of walking in each of its five levels ran without a crash: mean 53.9 to 51.3, 57.3 to 57.3, 65.0 to 62.8, 63.5 to 63.5 and 57.8 to 54.6. Nobody has played it by hand.

## (a) Merge equal neighbours

A view has 9 to 13 walls, in about 2 more pieces than walls. Of those, 1.1 to 2.5 could join a neighbour with the same look and light. Every version was a scratch build against the baseline, none committed. Difference of the mean:

| Build | closed | open | turns | Walks | Picture |
| --- | --- | --- | --- | --- | --- |
| Join like walls, same light, from 2.2 squares off | −0.5 | −0.9 | −0.5 | −0.2 to −0.3 | needs new wall sheets, about 0.3 MB each (estimate) |
| Join like walls in any light: the most it could save | −1.3 | −2.8 | −3.7 | −1.1 to −1.6 | wrong light |
| One slice a wall at most | −0.5 | −0.5 | −1.6 | −1.6 to −2.2 | up to 105,977 pixels differ |
| 10 floor and 6 ceiling strips for 20 and 12 | −4.9 | −7.0 | −11.6 | −2.2 to −4.9 | ceiling lines break, corners are coarser |
| 16 floor strips for 20 | −1.3 | −1.9 | −3.1 | −1.2 to 0.0 | up to about 34,700 pixels differ |

One plan for the strips of both rooms was not built. The edge between the rooms is slanted, and strips are cut straight.

## What stays open

- Views that walls don't close pay about 0.4, and up to 1.3 on a frame that looks in vain.
- Doors don't count as closing walls.
- The slowest frame of the stores replay is 120.7 against 83.6, on another walk. It is one frame in 1,079 and the walk with equal steps doesn't show it, but its cause wasn't traced.
- Fewer strips are the one large saving found in (a). They cost picture quality, so that is the user's choice.
- Nothing was checked on the watch.
