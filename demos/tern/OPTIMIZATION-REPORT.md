# Console ideas tried in Tern

Which tricks from console games made it into Tern, which didn't, and the proof for each. Every number is mj's prediction for a fēnix 9 Pro on firmware 8.26. None has been checked on the watch.

- **Goals:** 60 ms a frame in play, 100 ms at worst, under 6.8 MB of graphics memory.
- **Baseline:** `aef28898`, release build. The game itself is that of `1df30f46`. `8a8c241a` is the same game with more scenes in the benchmark.
- **Each trial** has its own checkout from the baseline, a real build and the same benchmark. An idea is only turned down with a measurement.

## Baseline

```sh
bun src/cli.ts build demos/tern --release --out out/base.prg
bun demos/tern/bench/run.ts out/base.prg out/base
```

| Scene | Frames | Mean | p50 | p95 | Most | Over 100 ms | Graphics memory |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Workshop, no link | 126 | 55.0 | 53.6 | 73.8 | 78.0 | 0 | 4.56 MB |
| Workshop, link open | 126 | 96.3 | 100.3 | 137.3 | 150.9 | 63 | 4.60 MB |
| Walking through the link | 93 | 103.4 | 104.6 | 127.2 | 137.7 | 61 | 4.62 MB |
| Fighting with a link open | 185 | 99.2 | 102.0 | 160.9 | 186.5 | 97 | 4.59 MB |
| Blackout Stores, start to exit | 1131 | 56.3 | 55.4 | 70.6 | 83.6 | 0 | 6.47 MB |
| Waterworks, start to exit | 961 | 61.6 | 58.3 | 101.7 | 115.0 | 61 | 6.45 MB |
| The Tram, start to exit | 1065 | 58.5 | 59.8 | 79.8 | 119.3 | 1 | 6.38 MB |

All of them ran within 226 stack slots. A second run gave the same times and pixels.

## Trials

| Idea | From | On its own | In Tern | Where |
| --- | --- | --- | --- | --- |
| 1. Lists of what can be seen, worked out in advance | Crash Bandicoot | Lost: 1 to 2 ms for 36 KB, and slivers of wall went missing | **No** | Branch `t3/tern-trial-1-baked-visible-lists`. A bug that it found is fixed in `e6ba3626` |
| 2a. Work out a link's view once a frame | Tundra | Won | **Yes** | `253b053a` |
| 2b. Keep floors and ceilings while the camera is still | Voxide | Won when still: 134 to 87 ms before a link | **Not yet.** It takes 0.41 MB, which puts Blackout Stores at about 6.88 MB, and saves nothing on the move. The Star Deck's window is the place to try it | `bea016a3` on `t3/tern-trial-2-reuse-the-link-view` |
| 3a. Merge equal neighbours | Voxide | Lost: half a ms unless the picture changes | **No** | [The write-up](bench/trials/3-merge.md) |
| 3b. Drop what walls hide | PSX-Minecraft | Won a little on the mean | **No,** after the retest below | `fb6ec1dc` on `t3/tern-trial-3-merge-spans-drop-covered` |
| 4. Get first uses ready early | Ridge Racer, Soul Reaver | Won for first uses | **Yes** | `b032a22c` |

Each has its own page with every version, table and pixel check: [1](bench/trials/1-visibility.md), [2](bench/trials/2-reuse.md), [3](bench/trials/3-merge.md), [4](bench/trials/4-prewarm.md). The branches are only on the machine they were made on.

## All that is in, together

Mean / p50 / p95 / most, in ms. The last column also has the new weapon heads, which came after the trials (`411c509e`).

| Scene | Baseline | Now |
| --- | --- | --- |
| Workshop, no link | 55.2 / 53.6 / 73.5 / 79.2 | 57.0 / 56.6 / 74.8 / 79.9 |
| Workshop, link open | 96.4 / 101.8 / 136.3 / 150.9 | 89.1 / 95.9 / 121.2 / 128.6 |
| Still before a link | 133.6 / 134.3 / 135.9 / 136.9 | 119.2 / 120.0 / 121.7 / 122.4 |
| Still, a machine moves beyond it | 138.0 / 138.5 / 140.1 / 141.3 | 123.4 / 124.1 / 125.9 / 126.4 |
| Turning before a link | 129.0 / 132.8 / 140.5 / 141.9 | 119.2 / 120.6 / 126.8 / 129.5 |
| Walking through the link | 103.4 / 104.6 / 127.2 / 137.7 | 96.0 / 99.1 / 109.5 / 116.4 |
| Fighting with a link open | 99.2 / 102.0 / 160.9 / 186.5 | 93.2 / 90.0 / 153.9 / 167.0 |

First uses, the slowest frame: the Stores' first 577 to 70 ms, a wall that a charge opens 106 to 90, the first look through a link 196 to 169.

- **Without a link nothing got faster.** The workshop is even 1 to 3 ms slower, and the story levels, held still at every square, take as long as before.
- **The goals are not met.** A link in view takes about 120 ms a frame, and Waterworks goes over 100 ms.
- **Graphics memory** is at most 6.47 MB, as before. Every scene and three whole routes fit in 226 stack slots.
- **Pixels:** the trials changed only the views in which a wall had been missing. The weapon heads change the gun on purpose.

## Why 3b is out

Put on top of all the rest at `411c509e`:

| | Without | With |
| --- | --- | --- |
| Equal walk, mean: Stores, Waterworks, Tram, Workshop | 52.9, 68.0, 62.3, 52.7 | 50.4, 68.1, 58.8, 51.6 |
| Equal walk, p95 | 65.0, 97.8, 81.3, 70.7 | 65.7, 97.8, 81.5, 71.2 |
| Every square, p95: Stores, Waterworks, Tram | 55.9, 82.6, 72.6 | 56.5, 82.7, 72.9 |
| Still before a link, mean | 119.2 | 120.3 |

It saves time where a near wall fills the view, which are the fast frames, and costs a little in the slow ones. The goal is about the slow ones. It also went one slot over the stack limit, which could be mended.

## A bug on the way

Stepping sideways right after a link could put the player inside the wall beside it. `6547947e` mends it, and `bench/links.ts` plays links at random from six seeds and fails if anybody ends up in a wall. Twelve runs of up to about 700 turns are clean.

## Run it again

```sh
bun src/cli.ts build demos/tern --release --out out/new.prg
bun demos/tern/bench/run.ts out/new.prg out/new out/base
bun demos/tern/bench/walk.ts out/base.prg out/new.prg 0,1,2,3 900
bun src/cli.ts build demos/tern --out demos/tern/bin/Tern.prg
bun demos/tern/bench/links.ts demos/tern/bin/Tern.prg 3
```

`walk.ts` goes the same way in both builds. The story levels in `run.ts` replay buttons, so two builds walk different ways there and their times don't compare.

## What is not known

- Whether the watch agrees. No build of Tern has run on one.
- What 16 floor strips instead of 20 look like in play. They save 1.3 to 3.1 ms in the workshop's scenes, and change up to about 34,700 pixels.
- What a player feels. Nobody has played these builds by hand on a watch.
