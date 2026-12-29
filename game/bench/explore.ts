import { mkdirSync, rmSync, writeFileSync } from "node:fs";
import { availableParallelism } from "node:os";
import { join } from "node:path";
import type { SessionSnapshot } from "monkeyjump";
import { play, playUnseen } from "../../engine/state.ts";
import { LEVELS, WORKSHOP } from "./levels.ts";
import { Player, routeOf } from "./route.ts";
import { insideWall } from "./wall.ts";

// bun game/bench/explore.ts Tern.prg out-dir [level | all] [paths for each level]
// Plays each level's route, keeps the game as it was every few seconds of it, and goes on from there at random, with buttons and fingers, many times over. Fails on a crash, a player inside a wall, or a new hazard, such as pictures that hold more of the graphics pool than a watch has survived. Each one is played again from the start with the screen drawn, and leaves its steps and pictures in out-dir.

// Of one process, which first plays the route.
const PATHS_AT_ONCE = 100;
const PATH_MS = 10_000;
const TICK_MS = 100;
const APART_MS = 2000;
const STACK_SLOTS = 226;
// Each takes about half a gigabyte.
const AT_ONCE = Math.min(10, availableParallelism());
const LAST_PICTURES = 8;
const STORY = LEVELS.slice(0, WORKSHOP);
const ZONES = ["left", "right", "strafe left", "strafe right", "walk", "back", "bend left", "bend right"];

type Moment = { snapshot: SessionSnapshot; steps: string[]; atMs: number };
type Failure = { what: string; where: string; steps: string[]; clock: number };

const [prg, out, only = "all", many = String(PATHS_AT_ONCE), seed] = process.argv.slice(2);
if (!prg || !out || (only !== "all" && !STORY.includes(only)) || !(Number(many) >= 1)) throw new Error("bun game/bench/explore.ts Tern.prg out-dir [level | all] [paths for each level]");

if (seed !== undefined) process.exit(explore(prg, out, only, Number(many), Number(seed)) ? 0 : 1);
const waiting = STORY.filter((level) => only === "all" || level === only).flatMap((level) =>
  Array.from({ length: Math.ceil(Number(many) / PATHS_AT_ONCE) }, (_, i) => [level, String(Math.min(PATHS_AT_ONCE, Number(many) - i * PATHS_AT_ONCE)), String(i + 1)]));
let failed = false;
await Promise.all(Array.from({ length: AT_ONCE }, async () => {
  for (let next = waiting.shift(); next; next = waiting.shift()) failed = (await Bun.spawn(["bun", import.meta.path, prg, out, ...next], { stdout: "inherit", stderr: "inherit" }).exited) !== 0 || failed;
}));
process.exit(failed ? 1 : 0);

function open(prg: string, level: string, start: typeof play) {
  const { session, number } = start(prg);
  session.sim.vm.stackSlots = STACK_SLOTS;
  return { player: new Player(session, LEVELS.indexOf(level)), number };
}

function explore(prg: string, out: string, level: string, paths: number, seed: number): boolean {
  const { player, number } = open(prg, level, playUnseen);
  const { session } = player, { sim } = session;
  const moments: Moment[] = [], failures = new Map<string, Failure>();
  let hazards = 0;
  const wrong = (): Pick<Failure, "what" | "where"> | undefined => {
    if (sim.crash) return { what: `crash: ${JSON.stringify(sim.crash).slice(0, 600)}`, where: `${sim.crash.kind} ${sim.crash.detail}` };
    const hazard = sim.warnings.slice(hazards).find((w) => w.kind === "hazard");
    if (hazard) return { what: `hazard: ${hazard.text}`, where: hazard.text };
    const wall = player.over ? undefined : insideWall(session, number);
    return wall ? { what: `in a wall at ${wall}`, where: `wall ${wall.split(", ").map((at) => Math.floor(Number(at)))}` } : undefined;
  };
  // Of failures that differ only in numbers, such as bytes, the one with the fewest steps is kept.
  const note = () => {
    const found = wrong();
    if (!found) return false;
    const key = found.where.startsWith("wall") ? found.where : found.where.replace(/\d+/g, "#");
    const was = failures.get(key);
    if (!was || was.steps.length > player.steps.length) failures.set(key, { ...found, steps: [...player.steps], clock: sim.clock });
    return true;
  };

  player.begin();
  const keep = () => {
    const atMs = sim.clock / 1000;
    if (!player.over && atMs - (moments.at(-1)?.atMs ?? -Infinity) >= APART_MS) moments.push({ snapshot: session.snapshot(), steps: [...player.steps], atMs });
  };
  keep();
  for (const line of routeOf(level).split("\n").filter((l) => l.trim())) {
    if (player.over || note()) break;
    player.play(line);
    keep();
  }
  if (!note() && !player.won) throw new Error(`${level}: the route did not reach the exit`);

  let state = (seed * 7919) % 2147483647;
  const random = () => (state = (state * 48271) % 2147483647) / 2147483647;
  const one = <T>(of: readonly T[]) => of[Math.floor(random() * of.length)]!;
  let playedMs = 0;
  for (let path = 0; path < paths && moments.length > 0; path++) {
    const from = one(moments);
    session.restoreSnapshot(from.snapshot);
    player.steps.splice(0, Infinity, ...from.steps);
    hazards = sim.warnings.length;
    // Whether nothing went wrong and there is still something to play.
    const goes = (step: string) => {
      player.run(step);
      return !note() && !player.over;
    };
    const lasts = (ms: number) => {
      for (let t = 0; t < ms; t += TICK_MS) if (!goes(`wait ${TICK_MS}ms`)) return false;
      return true;
    };
    const until = from.atMs + PATH_MS;
    while (sim.clock / 1000 < until) {
      const pick = random();
      const on = pick < 0.5 ? goes(`call view.touch.land "${one(ZONES)}"`) && lasts(200 + random() * 1300) && goes("call view.touch.lift")
        : pick < 0.65 ? goes(`press ${random() < 0.8 ? "up" : "down"}`)
        : pick < 0.85 ? goes("press start") && lasts(200)
        : pick < 0.93 ? goes(`swipe ${random() < 0.8 ? "up" : "down"}`)
        : pick < 0.96 ? goes("press back") && lasts(300) && goes("press start")
        : lasts(500);
      if (!on || !lasts(TICK_MS)) break;
    }
    playedMs += sim.clock / 1000 - from.atMs;
  }

  let again = 0;
  for (const failure of failures.values()) {
    const folder = join(out, `${level}-${seed}-${++again}`);
    console.log(`${level}, seed ${seed}: WRONG, ${failure.what}\n  ${replay(prg, level, failure, folder)}`);
  }
  console.log(`${level}, seed ${seed}: ${paths} paths from ${moments.length} moments, ${(playedMs / 60_000).toFixed(1)} minutes of play, ${failures.size} wrong`);
  return failures.size === 0;
}

// Plays a failure's steps from the start, and pictures the last of them.
function replay(prg: string, level: string, { steps, clock }: Failure, folder: string): string {
  rmSync(folder, { recursive: true, force: true });
  mkdirSync(folder, { recursive: true });
  writeFileSync(join(folder, "steps.txt"), steps.join("; "));
  const { player } = open(prg, level, play), { session } = player;
  const waits = steps.flatMap((step, i) => (step.startsWith("wait") ? [i] : [])).slice(-LAST_PICTURES);
  steps.forEach((step, i) => {
    session.run(step);
    if (waits.includes(i) || i === steps.length - 1) session.shot(join(folder, `${(session.sim.clock / 1e6).toFixed(2)}s.png`));
  });
  session.sheet(join(folder, "sheet.png"));
  return `${session.sim.clock === clock ? "played again" : "NOT THE SAME when played again"}: ${folder}`;
}
