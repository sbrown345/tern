# Notes for agents working on Tern

Tern is a first-person shooter for the fēnix 9 Pro 51 mm. It is built and tested with globally installed [monkeyjump](https://github.com/sbrown345/monkeyjump) (`mj build`, `mj run`, `mj web`, `mj device`, `mj update`), and imports monkeyjump's TypeScript scripting API via `"monkeyjump": "link:monkeyjump"`.

| What | Where |
| --- | --- |
| The game, and how each part works | [`game`](game/README.md) |
| Its story and plan, with spoilers | [PLAN.md](game/PLAN.md) |
| Levels | `game/levels`, one file each |
| Voice lines | `game/voice/lines.json` |
| Scripts that play and measure it | `game/bench` |
| The 3D engine, shared with Kitbash | `engine/source/engine` |
| How everything drawn on screen should look | [tern-design.md](docs/tern-design.md). Read it before you draw anything |

For watch app work, use [the app skill](https://github.com/sbrown345/monkeyjump/blob/main/skills/monkeyjump/SKILL.md). Use Bun, not Node.

## Building

Run `bun game/art/getsounds.ts` yourself, without asking the user, in a new checkout and whenever a build says `Could not resolve audio file`. It fetches Tern's sound effects from the private repo `tern-sounds`. Never commit them here, and never publish a build made with its `--standins`, which are low quality. To make or change a sound or a voice line, follow [game/audio/README.md](game/audio/README.md).

Build Tern once at a time on the whole computer. Builds that overlap have run it out of memory. On Linux:

```sh
flock ~/.cache/tern-build.lock systemd-run --user --scope -q -p MemoryMax=18G env JAVA_TOOL_OPTIONS=-Xmx16g mj build game --release
```

Leave out `--release` for the debug build, which logs the DEMO and saves and loads in the middle of each level. That build needs the most memory: with a 10 GB Java heap under a 12 GB cap it ran out.

## Rules

- **mj is ours to fix.** When the watch does something mj doesn't, that is a bug in mj. Fix it in the same turn, before you work round it in Tern: [When the watch and mj differ](https://github.com/sbrown345/monkeyjump/blob/main/skills/monkeyjump/watch.md#when-the-watch-and-mj-differ). Make the fix in the monkeyjump repo, by that repo's AGENTS.md. Once it is on monkeyjump's `main`, run `mj update`.
- **Graphics memory stays under 6.8 MB.** A real watch restarted with that much of its 8 MB held. Two scripts fail from there on. `bun game/bench/whole.ts Tern.prg` plays the story straight through. `bun game/bench/memory.ts Tern.prg` dies, restarts, leaves and changes level all through it. Run `memory.ts` after any change to what a level loads or frees.
- **Clean room.** Never decompile, disassemble or inspect Garmin's JARs or binaries. Work only from public docs, compiled test output and black-box runs in Garmin's simulator or on a watch.
- **Keep it public-safe.** No local paths, usernames, credentials, Garmin files or other games' data in Git.
- **No skills.sh.** Never use skills.sh, `npx skills`, `bunx skills` or `convex ai-files`: skills.sh has listed malicious skills.
- **Mute test browsers.** Launch every one with `--mute-audio`. Headless ones play sound too.
- Include only the changes the task needs. List other work worth doing at the end.

## The watch

It is the user's own. Read [watch.md](https://github.com/sbrown345/monkeyjump/blob/main/skills/monkeyjump/watch.md) before any `device` command.

- Ask before writing to it, pushing to it or deleting from it.
- Never tell the user to hold LIGHT. A long hold starts an SOS.
- Don't ask the user to play levels through as a test. Ask them to pick **DEMO** on the debug build's title. It plays the whole story by itself and logs it. Run `game/bench/demo.ts` on that build in mj first.

## Checks

- While you work, run the bench scripts for what you changed. When it is finished, run `bunx tsc --noEmit -p .` and the relevant Tern bench scripts.
- Don't repeat a check that passed unless its inputs changed.
- Look at a change you can see before you call it done, and link the picture.

## Comments

Write a comment only for what the code can't say: a fact forced from outside (Garmin's VM, a watch measurement), or why the code does something a reader would otherwise "fix". Put units and meanings in names.

## Accuracy claims

Say whether a number is mj's prediction or measured on the watch. Give both when you have them ("27.0 against 27.5 ms"), and name the firmware.

## Landing work

`origin` is `sbrown345/tern`. Commit verified work on a branch, then ask the user before you push to `main`. Fetch and rebase onto `origin/main` first, and rerun the checks if that brought in changes. Every pushed commit must be signed. No pull requests, and never force-push.
