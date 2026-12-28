# Notes for agents working on Tern

Tern is a first-person shooter for the fēnix 9 Pro 51 mm. This repo also holds a copy of [monkeyjump](https://github.com/sbrown345/monkeyjump) (`mj`), the simulator it is built and tested with, and mj's other demos.

| What | Where |
| --- | --- |
| The game, and how each part works | [`demos/tern`](demos/tern/README.md) |
| Its story and plan, with spoilers | [PLAN.md](demos/tern/PLAN.md) |
| Levels | `demos/tern/levels`, one file each |
| Voice lines | `demos/tern/voice/lines.json` |
| Scripts that play and measure it | `demos/tern/bench` |
| The 3D engine, shared with Kitbash | `demos/kitbash/source/engine` |
| How everything drawn on screen should look | [tern-design.md](docs/tern-design.md). Read it before you draw anything |
| The copy of mj | `src`, `test`, `tools`, `docs`, `skills`, `profiles` |

For watch app work, use [the app skill](skills/monkeyjump/SKILL.md). Use Bun, not Node, and read the skill's `mj` as `bun src/cli.ts`.

## Building

Build Tern once at a time on the whole computer. Builds that overlap have run it out of memory. On Linux:

```sh
flock ~/.cache/tern-build.lock systemd-run --user --scope -q -p MemoryMax=18G env JAVA_TOOL_OPTIONS=-Xmx16g bun src/cli.ts build demos/tern --release
```

Leave out `--release` for the debug build, which has the DEMO. That build needs the most memory: with a 10 GB Java heap under a 12 GB cap it ran out.

## Rules

- **mj is ours to fix.** When the watch does something mj doesn't, that is a bug in mj. Fix it in the same turn, before you work round it in Tern: [When the watch and mj differ](skills/monkeyjump/watch.md#when-the-watch-and-mj-differ). Make the fix in the monkeyjump repo, by that repo's AGENTS.md. Once it is on monkeyjump's `main`, run `bun src/cli.ts update` here. Don't edit the copy.
- **Graphics memory stays under 6.8 MB.** A real watch restarted with that much of its 8 MB held. Two scripts fail from there on. `bun demos/tern/bench/whole.ts Tern.prg` plays the story straight through. `bun demos/tern/bench/memory.ts Tern.prg` dies, restarts, leaves and changes level all through it. Run `memory.ts` after any change to what a level loads or frees.
- **Clean room.** Never decompile, disassemble or inspect Garmin's JARs or binaries. Work only from public docs, compiled test output and black-box runs in Garmin's simulator or on a watch.
- **Keep it public-safe.** No local paths, usernames, credentials, Garmin files or other games' data in Git.
- **No skills.sh.** Never use skills.sh, `npx skills`, `bunx skills` or `convex ai-files`: skills.sh has listed malicious skills.
- **Mute test browsers.** Launch every one with `--mute-audio`. Headless ones play sound too.
- Include only the changes the task needs. List other work worth doing at the end.

## The watch

It is the user's own. Read [watch.md](skills/monkeyjump/watch.md) before any `device` command.

- Ask before writing to it, pushing to it or deleting from it.
- Never tell the user to hold LIGHT. A long hold starts an SOS.
- Don't ask the user to play levels through as a test. Ask them to pick **DEMO** on the debug build's title. It plays the whole story by itself and logs it. Run `demos/tern/bench/demo.ts` on that build in mj first.

## Checks

- While you work, run the tests and bench scripts for what you changed. When it is finished, run `bunx tsc --noEmit -p .` and `bun run test`. If only Markdown changed, `bun test test/skill.test.ts test/timing-docs.test.ts` is enough.
- Don't repeat a check that passed unless its inputs changed.
- Look at a change you can see before you call it done, and link the picture.

## Comments

Write a comment only for what the code can't say: a fact forced from outside (Garmin's VM, a watch measurement), or why the code does something a reader would otherwise "fix". Put units and meanings in names. A test counts comments.

## Accuracy claims

Say whether a number is mj's prediction or measured on the watch. Give both when you have them ("27.0 against 27.5 ms"), and name the firmware.

## Landing work

`origin` is `sbrown345/tern`. Commit verified work on a branch, then ask the user before you push to `main`. Fetch and rebase onto `origin/main` first, and rerun the checks if that brought in changes. Every pushed commit must be signed. No pull requests, and never force-push.
