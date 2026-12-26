# Trial 4: do the cold work before play needs it

**Verdict: WON, for first uses.** The slowest frame at a level's start, at a hole in a wall, at another try after dying, at the first swipe to the charges and at the first look through a link got 14 to 507 ms shorter. The slow frames near an open link hardly changed (`open` p95 136.3 to 134.1 ms, `turns` 140.5 to 138.7 ms), as nearly all of their time is plain drawing. This trial can't bring those under 100 ms.

All numbers are mj's predictions for a fenix 9 Pro 51 mm, from release builds. Nothing here was run on a watch.

## The idea

Ridge Racer and Soul Reaver load what play will need before it needs it, spread over quiet frames. Here:

- **While the level loads.** The level's first frame, which decodes and builds the most, is drawn behind the loading card. The tables for each brightness that the story dims the lamps to are made there too.
- **While a link is made.** With the linker in hand, any frame that has taken less than 80 ms makes one piece: the second cast, then the walls beyond each end by heading, then the things in the other room.
- **In quiet frames** (under 50 ms, nothing in the air). The next drum's name and number are drawn. Once there is nothing left to make, the game asks again only every 300 ms.
- **Kept instead of made again.** Eight wall pictures with a link's hole in them per end, the workbench's mesh for another try, and the map of ways without its doors.
- **Later instead of now.** The note that the player knows the swipe is saved at the next pause or load, not in the frame of the swipe.

The engine's hooks are general (`Stage.spare`, `Script.brights`), and do nothing in Kitbash.

## What the trace said

`bun demos/tern/bench/why.ts PRG PLAY` prints the slowest frames of a play and what each was made of. `run.ts` writes the same for each scene.

| Event | Slowest frame | Cold work in it |
| --- | --- | --- |
| Level 0 starts | 576.7 ms | Decoding the opening's picture 318, mesh 102, script 27, JSON 19, ways 18, workbench picture 15 |
| Other levels start | 121 to 143 | Ways 18 to 19, tints 9 to 13, words 15 (workshop), floor strips 6 to 7 |
| Another try after dying | 285.0 | Mesh 102, ways 37, script and JSON 47 |
| A charge opens a wall | 106.2 | Ways 18 |
| First swipe | | Saving to storage 19 |
| Charges first chosen | 68.0 | Words and numbers 4 to 6 each, and a buffer 1.2 to 1.4 for each |
| First look through a link | 195.7 | Second cast 12, hole 8, walls beyond 6, things in sight 5 |
| Turning before a link | 166.1 | Hole 6 to 8 at each new slant, not only the first |
| First sound of each kind | | 14 each time, not only the first. No 247 ms cold start fell in play |

**The 150 to 187 ms frames are plain drawing.** The slowest frame of `combat`, 186.5 ms, had 9.2 ms of work that is done once. The slowest of `open`, 150.9 ms, had about 31, and the ones after it 6 to 9. The rest comes again in every frame: floor and ceiling strips 26 to 32, walls 14 to 18, the link's ring 11 to 17, turning the plan 9.5, machines 5 to 8, lights 6 to 9. mj models no garbage cost, so none shows.

So the most that this idea could save was about 30 ms on the first look, 6 on a frame with a new slant, and nearly all of a level's first frame.

## The versions

| | Commit | What it did | Result |
| --- | --- | --- | --- |
| 1 | `f6d79eba` | Loading, quiet frames under 50 ms, kept pictures | Starts and holes fixed. The first look stayed at 196.5 ms, as no frame near a link is that quick |
| 2 | `9eab27a9` | Link pieces in any frame under 80 ms, and every slant of the hole cut ahead | First look 183.7 ms. Cutting ahead took 0.4 MB and made `combat` 3 ms slower on average, for nothing in p95 |
| 3 | `b370fc6f` | Cheaper hole cuts (8.3 to 6.6 ms), walls beyond in frames up to 130 ms | First look 176.1 ms, but the other end went from 134 to 142 ms and `still` to 145 at most |
| **Final** | `76e941ee`, tidied in `09a1e7a4` | Version 3 without cutting ahead, and with version 2's 80 ms limit | The table below |

Versions 1 to 3 also cost about 1 ms in every quiet frame, for asking whether anything was left. Held views showed it. The final version costs less than 0.1 ms with a still camera.

## Final against the baseline

Frame times in ms, baseline to final. Pool is the most graphics memory in use.

| Scene | p50 | p95 | Max | Over 100 ms | Pool MB |
| --- | --- | --- | --- | --- | --- |
| closed | 53.6 → 54.4 | 73.5 → 73.6 | 79.2 → 79.6 | 0 → 0 | 4.56 → 4.58 |
| open | 101.8 → 101.6 | 136.3 → 134.1 | 150.9 → 140.6 | 64 → 66 | 4.60 → 4.74 |
| still | 134.3 → 134.9 | 135.9 → 136.7 | 136.9 → 136.9 | 60 → 60 | 4.59 → 4.59 |
| stirs | 138.5 → 139.1 | 140.1 → 141.0 | 141.3 → 141.1 | 60 → 60 | 4.59 → 4.59 |
| turns | 132.8 → 132.5 | 140.5 → 138.7 | 141.9 → 140.9 | 60 → 60 | 4.60 → 4.74 |
| crossing | 104.6 → 100.5 | 127.2 → 125.7 | 137.7 → 138.2 | 61 → 49 | 4.62 → 4.60 |
| combat | 102.0 → 98.5 | 160.9 → 161.6 | 186.5 → 180.8 | 97 → 86 | 4.59 → 4.71 |
| start0 | 70.2 → 69.8 | 576.7 → 70.8 | 576.7 → 70.8 | 1 → 0 | 6.47 → 6.47 |
| start1 | 89.0 → 84.3 | 121.3 → 106.7 | 121.3 → 106.7 | 5 → 5 | 6.44 → 6.44 |
| start2 | 90.9 → 90.4 | 138.6 → 95.1 | 138.6 → 95.1 | 1 → 0 | 6.36 → 6.36 |
| start3 | 81.8 → 81.8 | 142.8 → 87.1 | 142.8 → 87.1 | 1 → 0 | 4.56 → 4.56 |
| hole | 60.0 → 65.7 | 103.7 → 86.9 | 106.2 → 89.3 | 2 → 0 | 6.47 → 6.47 |
| firsts | 70.0 → 69.9 | 159.3 → 159.6 | 195.7 → 181.9 | 70 → 70 | 4.59 → 4.69 |
| loud | 73.4 → 72.9 | 164.4 → 164.9 | 203.4 → 191.9 | 73 → 70 | 4.59 → 4.71 |

`still` and `stirs` got about 0.6 ms slower at p50. The story scenes replay recorded buttons and part ways between builds, so they only check for crashes: stores, waterworks and tram ran through with none.

| Slowest frame at a first use | Silent | Sound on |
| --- | --- | --- |
| Charges chosen | 68.0 → 52.5 | 84.0 → 64.1 |
| Charges fired | 81.7 → 83.2 | 101.7 → 100.0 |
| Arc fired | 78.4 → 78.4 | 93.6 → 93.7 |
| Rivets fired | 82.3 → 82.4 | 85.9 → 84.3 |
| Flares chosen | 54.2 → 50.8 | 61.6 → 51.4 |
| Flares fired | 74.6 → 73.8 | 89.9 → 90.7 |
| Linker chosen | 82.9 → 87.0 | 96.7 → 97.6 |
| Linker fired | 94.6 → 96.8 | 103.1 → 105.3 |
| The link's other end | 135.2 → 134.7 | 149.0 → 151.7 |
| First look through | 195.7 → 181.9 | 203.4 → 191.9 |
| Turning before it | 166.1 → 166.0 | 187.9 → 186.0 |
| Through it | 154.3 → 153.6 | 173.6 → 171.2 |

The linker's first frames got 1 to 4 ms longer, as the link's pieces are made there. The first use of bolts, and of choosing the arc and the rivets, moved by 2 ms at most.

| | Baseline | Final |
| --- | --- | --- |
| Another try after dying, slowest frame | 285.0 | 136.2 |
| Loading level 0, 1, 2, workshop | 5338, 6146, 5770, 3455 | 5999, 6277, 5955, 3601 |
| Most memory in use, same levels, KB | 614, 649, 596, 478 | 621, 653, 601, 482 |
| Bot in level 0, 1, 2, slowest frame | 581.2, 124.5, 144.3 | 96.7, 108.3, 119.0 |
| Held views in level 0, 1, 2, p50 | 44.8, 55.1, 53.8 | 45.0, 55.3, 54.0 |
| Held views in level 0, 1, 2, p95 | 55.6, 82.7, 71.7 | 55.9, 82.5, 71.8 |

**The loading time is mostly moved, not added.** The slow first frame used to come after the loading card had gone, and now comes before. Until the second frame, the player waits about one more ordinary frame, 70 to 90 ms. The card stood on the screen during that slow frame before too, so what a player gains there is a film that starts evenly.

**Pixels.** `closed`, `still` and `stirs` differ in none. `open` differs in 33 of 126 views and `turns` in 16 of 60, by up to 11,471 pixels, all from one bug in the baseline. It cut a hole into a picture without wiping it first, so strips of an earlier slant showed over the ceiling and floor above and below the link. With that wipe added to the baseline, both scenes differ in 0 pixels.

**Stack.** No scene crashed at the benchmark's 226 slots.

**Tests.** The full suite and the type check pass.

**Played.** The bot through levels 0 to 2. The recorded routes. The workshop with every drum, silent and with the sound on. A link crossed both ways. Title, start, opening, pause, back into play, death and another try, with pictures compared. The swipe's note is saved on pause. Kitbash builds, its bot finishes all five levels in all 20 tries, and its held views moved by 0.2 ms at most.

## What mj knows of cold costs

Measured on the watch, firmware 8.26 unless noted: decoding a picture at its first draw (`Resource.decode` and its kinds) and again after it left the pool (`Resource.redecode`), `WatchUi.loadResource`, `Resource.json`, `Graphics.createBufferedBitmap`, and a cold speaker (`Audio.play.first`, 247 ms after 2.3 s of silence). The shorter wait for a cue that is ready is from firmware 7.22. `Attention.vibrate`, 2 ms, is an estimate.

Where mj may be blind:

- The first draw of a new buffer. The measurement drew everything twice before timing it.
- The first play of each clip, beyond the speaker's own start.
- The first call into code, and the first glyphs of a font.
- Garbage, and memory that has to be tidied. mj charges nothing for either. This version makes a little less garbage at a retry and keeps up to 7 KB more.
- Decoding in a busy app: 53 to 58 ms on the watch where a quiet one took 35 to 40.
- The gap after a cold frame: 17.8 ms on the watch, 9.6 in mj.
- Which picture the pool drops first is an assumption.

If the watch charges for any of the first four, prewarming gains more there than these numbers say.

## Still open

- Run both builds on the watch, and compare the starts, a hole, a retry and the first look.
- No story level gives the linker yet. If one with 6.47 MB in use does, the kept hole pictures add about 0.14 MB, still under 6.8.
- A retry still finds the ways twice, 31 ms.
- The opening's picture as a palette would decode in about 53 ms instead of 318, but may change pixels.
- The two sides of a link share the second cast, so a glance from one to the other lists the things in sight again, about 5 ms.
