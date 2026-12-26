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

| Idea | From | On its own | In Tern |
| --- | --- | --- | --- |
| 1. Lists of what can be seen, worked out in advance | Crash Bandicoot | Lost | No. A bug that it found is fixed |
| 2a. Work out a link's view once a frame | Tundra | Won | Yes |
| 2b. Keep floors and ceilings while the camera is still | Voxide | Won when still | Decided after trial 3 |
| 3. Merge equal neighbours, drop covered draws | Voxide, PSX-Minecraft | Running | |
| 4. Get first uses ready early | Ridge Racer, Soul Reaver | Won for first uses | Yes |

Each has its own page with every version, table and pixel check: [1](bench/trials/1-visibility.md), [2](bench/trials/2-reuse.md), [4](bench/trials/4-prewarm.md).
