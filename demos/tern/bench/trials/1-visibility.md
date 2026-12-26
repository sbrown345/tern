# Trial 1: baked visible lists

**Verdict: LOST for the idea, with a small win found on the way.** Tighter baked lists save 1 to 2 ms a frame, can miss a strip or a sliver of wall, and cost memory. They are not in the last commit. What is in it: the rim of a link is drawn only where it is on the screen, and a wall that the baseline sometimes dropped is back.

All numbers are mj's predictions, not the watch's. Times are in ms.

## The idea

Crash Bandicoot worked out offline what can be seen, and only looked it up while playing. Our books already do that for each square and each of 16 headings. The trial made them finer: for each quarter of a square and half of a heading, which walls, strips of floor and ceiling, and still things show. The camera stays free and doors still open and close.

## What the trace said

Of a frame in the workshop, the most that perfect lists could save:

| | now | perfect walls and strips | things too |
|---|---|---|---|
| no link | 46.8 | 41.6 | 38.8 |
| looking through a link | 87.0 | 78.0 | 72.2 |

So 8 ms at most without a link and 15 ms with one. That alone can't reach 60 ms a frame with links open. Finer lists get only part of it: a book holds 17.0 walls now, 14.2 for quarters and halves, 12.6 for sixteenths and quarters.

The trace also found that 1,740 of 3,992 lines of the links' rims were wholly off the screen.

## Versions

- **1** (`157b4501`): the watch narrows each book for where the player is. Entering a new square took too long (272 ms at worst).
- **2** (`e5f2e81c`): where a wall shows from is in its own number, so skipping it costs nothing more. Things and machines by quarter square.
- **3** (`49fbd8fe`): a list by direction for the room beyond a link, and no rim lines off the screen.
- **4** (`e3bb20ea`, `bee4acaf`): 3 without the list by direction, one strip of safety margin, and Kitbash baked too.
- **5** (the last commit): no new lists. Only the rim lines from version 3, with a cheaper test, and the fix for the lost wall.

Mean / median / 95th percentile / worst:

| scene | baseline | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|
| closed | 55.2/53.6/73.5/79.2 | 53.3/54.8/69.7/74.6 | 53.4/54.8/69.7/74.6 | 53.8/54.8/69.7/74.6 | 55.2/53.6/73.5/79.2 |
| open | 96.4/101.8/136.3/150.9 | 93.7/95.7/135.6/157.8 | 92.3/94.3/132.8/163.8 | 93.0/98.0/132.1/160.3 | 94.3/101.0/132.5/151.3 |
| still | 133.6/134.3/135.9/136.9 | 134.7/135.4/136.0/137.3 | 129.7/130.4/131.0/132.3 | 129.6/130.3/131.1/133.1 | 128.8/129.5/131.1/132.1 |
| stirs | 138.0/138.5/140.1/141.3 | 139.0/139.5/140.5/141.6 | 134.0/134.5/135.5/136.6 | 133.9/134.6/136.3/137.4 | 133.2/133.6/135.3/136.5 |
| turns | 129.0/132.8/140.5/141.9 | 128.5/132.1/140.6/143.6 | 126.9/129.6/138.7/146.5 | 126.7/129.0/137.1/140.6 | 126.5/129.1/136.9/138.6 |
| crossing | 103.4/104.6/127.2/137.7 | 99.6/99.8/118.4/131.5 | 96.9/100.7/114.0/127.4 | 100.1/103.2/120.9/128.6 | 101.0/104.3/118.2/124.6 |
| combat | 99.2/102.0/160.9/186.5 | 95.6/95.5/162.0/185.5 | 94.0/91.2/157.1/180.7 | 95.0/92.8/160.6/183.1 | 97.2/98.7/158.0/181.7 |

- The recorded story scenes ran with version 4 too, but it plays them differently, so their times can't be compared. Stores had one frame of 140.9 (83.6 at most in the baseline), which was not looked into.
- Version 1 ran only on the older benchmark, so it can't be compared with this table: closed 53.7/54.2/71.3/76.3, open 96.0/100.2/136.2/272.1, crossing 99.4/101.5/115.2/134.7, combat 97.4/96.2/166.1/278.2.
- Crossing and combat depend on how long frames take, so they are looser than the others. With only the lost wall fixed, the baseline's crossing goes from 103.4 to 101.7 on average.
- Version 5 against the baseline with that wall fixed, frame by frame: `open` is slower in 16 of 126 (3.1 at most) and up to 6.3 faster. `still` and `stirs` are 4.7 faster in every frame. `turns` is slower in 11 of 60 (1.9 at most).
- The story scenes are the same for version 5 as for the baseline: stores 56.3, waterworks 61.6 and tram 58.5 on average.

Version 4 on the story levels, in held views (median/95th/worst):

| level | baseline | 4 |
|---|---|---|
| 0 stores | 44.8/55.6/68.5 | 44.6/55.6/68.4 |
| 1 waterworks | 55.1/82.7/110.7 | 55.4/82.8/111.4 |
| 2 tram | 53.8/71.7/86.4 | 53.2/71.1/85.8 |
| 3 workshop | 50.0/67.9/76.7 | 48.5/64.4/71.9 |

A minute of the bot on each level gave the same picture: medians within 1.5 of each other, either way.

## Pixels

- **Version 5:** 0 differing pixels in every fixed view (`closed`, `open`, `still`, `stirs`, `turns`), against the baseline with only its lost wall fixed. 0 of 1,600 random views with a link open differ either, half of them lit by gun flashes.
- **Against the untouched baseline**, 6 of 126 views in `open` differ (4,226 pixels at most). In the three with the most, a black hole in the baseline is a wall now. The baseline with only that fix differs in the same 6. It came from a link's end on a wall that wasn't in the book: the first wall of the book was then left out.
- **Version 4:** 0 differing pixels in the fixed views, but not in random ones. Of 500 a level: 1, 10, 2 and 2 on levels 0 to 3, and 2 of 400 with a link. Nearly all are slivers one or two rows high where a far wall looks out past a near one.
- **Version 4 in Kitbash:** 21 of 2,700 random views differ. In one, on level 6, a strip of roof is gone (487 pixels on the round screen). The bake looks from 25 places in a square, which is too few. Three more views differ by about 500 to 860 pixels and aren't fully explained.

## Memory, loading and stack

- Version 5: app memory 485.1 KB at most in the workshop with a link open, against 484.9. Graphics memory is the same, 6.47 MB at most.
- Version 4: 36 KB more app memory (685 KB in the waterworks, where the limit is 768). Loading takes the same time.
- Every version from 2 on stays within 226 stack slots in all scenes.

## What was played

- The benchmark's scenes for every version, with links, crossings, all the guns and the three recorded story levels.
- The bot for a minute on each Tern level with version 4, and on the workshop with version 5.
- Kitbash builds to the same bytes as the baseline with version 5. With version 4 the bot played levels 0, 1, 5 and 6 for 40 seconds.

## Open

- The goals of 60 and 100 ms aren't met. Links still take about 130 ms close up.
- A wall drawn before a link's own isn't lit by gun flashes. The baseline does that too, and it is left alone.
- In Kitbash the baseline runs out of stack at 226 slots with the bot on levels 0, 1 and 6. This trial didn't cause or fix that.
- If the lists are ever tried again: look from at least 81 places in a square. That bake took about 3 minutes for one level.
