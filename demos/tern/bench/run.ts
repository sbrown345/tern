import { existsSync, mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { resolvePath, setPath } from "../../../src/sim/debug.ts";
import { play } from "../../kitbash/state.ts";
import { LEVELS, WORKSHOP } from "./levels.ts";
import { Player, routeOf } from "./route.ts";
import { told, trace, type Step } from "./trace.ts";

// bun demos/tern/bench/run.ts Tern.prg out-dir [old-out-dir]
// Frame times of fixed scenes, and with an older run's folder the pixels that differ from it. Give it release builds. Each scene.txt in out-dir says what its slowest frames were made of.

const STACK_SLOTS = 226;
const LINKER = 5;
const STORY = LEVELS.filter((_, n) => n < WORKSHOP);
// Before an open link with the camera still, still while a machine moves in the room beyond, and only turning.
const STANDS = ["still", "stirs", "turns"];
const STARTS = LEVELS.map((name) => `start-${name}`);
const FIRSTS = [...STARTS, "hole", "firsts", "loud"];
const DRUMS = ["bolts", "charges", "arc", "rivets", "flares", "linker"];
const SCENES = ["closed", "open", ...STANDS, "crossing", "combat", ...STORY, ...FIRSTS];
const STAND = [1.6, 5.2, 310] as const;
const STAND_FRAMES = 60;
const MACHINES = 4;
const STIRRER = 3;
// Where the camera goes in the workshop: x, y and degrees, with STEPS views from each to the next.
const PATH = [[4.5, 7.5, 200], [2.8, 5.6, 262], [2.0, 5.5, 270], [1.6, 5.3, 300], [3.5, 5.5, 275], [5.5, 5.2, 360], [6.5, 6.4, 300], [8.5, 8.5, 250], [8.7, 3.6, 101], [5.5, 4.4, 10]];
const STEPS = 14;
const WORST = 10;
// Each takes about half a gigabyte.
const AT_ONCE = 5;

// How long the longest frame of something new took, with the button's own work, and the usual one round it.
type First = { what: string; worst: number; usual: number; made: string };
type Scene = { firsts: First[]; loadMs: number; heap: number;  name: string; ms: number[]; steps: Step[]; pictures: Uint32Array[]; pool: number; crash: string | null };

const [prg, out, old, only] = process.argv.slice(2);
if (!prg || !out) throw new Error("bun demos/tern/bench/run.ts Tern.prg out-dir [old-out-dir]");
mkdirSync(out, { recursive: true });

if (only) {
  const scene = run(only);
  const pixels = new Uint32Array(scene.pictures.reduce((sum, p) => sum + p.length, 0));
  scene.pictures.reduce((at, p) => (pixels.set(p, at), at + p.length), 0);
  await Bun.write(join(out, `${only}.pixels`), Bun.gzipSync(new Uint8Array(pixels.buffer), { level: 1 }));
  writeFileSync(join(out, `${only}.txt`), scene.steps.toSorted((a, b) => b.frameMs - a.frameMs).slice(0, WORST).map(told).join("\n"));
  const { ms } = scene;
  const sorted = ms.toSorted((a, b) => a - b);
  const part = (p: number) => sorted[Math.min(sorted.length - 1, Math.floor(p * sorted.length))] ?? 0;
  writeFileSync(join(out, `${only}.json`), JSON.stringify({ frames: ms.length, views: scene.pictures.length, mean: ms.reduce((a, b) => a + b, 0) / ms.length, p50: part(0.5), p95: part(0.95), max: sorted.at(-1), over100: ms.filter((q) => q > 100).length, pool: scene.pool, crash: scene.crash, firsts: scene.firsts, loadMs: scene.loadMs, heap: scene.heap, ms }));
} else {
  const waiting = SCENES.toSorted((a, b) => Number(STORY.includes(b)) - Number(STORY.includes(a)));
  let failed = false;
  await Promise.all(Array.from({ length: AT_ONCE }, async () => {
    for (let name = waiting.shift(); name; name = waiting.shift()) failed = (await Bun.spawn(["bun", import.meta.path, prg, out, old ?? "", name], { stdout: "inherit", stderr: "inherit" }).exited) !== 0 || failed;
  }));
  if (failed) process.exit(1);
  console.log("scene       frames   mean    p50    p95    max  >100  pool MB  views that differ (most pixels)");
  const read = (dir: string, name: string) => JSON.parse(readFileSync(join(dir, `${name}.json`), "utf8"));
  for (const name of SCENES) {
    const r = read(out, name);
    console.log(name.padEnd(11), String(r.frames).padStart(6), ...[r.mean, r.p50, r.p95, r.max].map((v: number) => v.toFixed(1).padStart(6)), String(r.over100).padStart(5), r.pool.toFixed(2).padStart(8), " ", old ? differ(name) : "", r.crash ?? "");
  }
  console.log("\nfirst use                    worst  usual  over it  the old worst");
  for (const name of FIRSTS) {
    const was = old && existsSync(join(old, `${name}.json`)) ? read(old, name) : null;
    const r = read(out, name);
    if (r.loadMs) console.log(`${name}: loads in ${r.loadMs.toFixed(0)} ms${was ? ` (${was.loadMs.toFixed(0)})` : ""}, at most ${r.heap} KB of memory${was ? ` (${was.heap})` : ""}`);
    r.firsts.forEach((f: First, i: number) => console.log(`  ${f.what.padEnd(24)}`, ...[f.worst, f.usual, f.worst - f.usual].map((v) => v.toFixed(1).padStart(6)), "  ", (was?.firsts[i]?.worst.toFixed(1) ?? "").padStart(6)));
  }
}

function differ(name: string): string {
  if (STORY.includes(name) || FIRSTS.includes(name) || name === "combat" || name === "crossing") return "-";
  const [a, b] = [old!, out!].map((dir) => new Uint32Array(Bun.gunzipSync(readFileSync(join(dir, `${name}.pixels`))).buffer));
  if (a!.length !== b!.length) return "another number of views";
  const each = a!.length / JSON.parse(readFileSync(join(out!, `${name}.json`), "utf8")).views;
  let views = 0;
  let most = 0;
  for (let from = 0; from < a!.length; from += each) {
    let count = 0;
    for (let i = from; i < from + each; i++) if (a![i] !== b![i]) count++;
    if (count) views++;
    most = Math.max(most, count);
  }
  return `${views} of ${a!.length / each} (${most})`;
}

function run(name: string): Scene {
  const { session } = play(prg!, 77);
  const sim = session.sim;
  const steps = trace(sim);
  (sim.vm as unknown as { stackSlots: number }).stackSlots = STACK_SLOTS;
  const scene: Scene = { firsts: [], loadMs: 0, heap: 0, name, ms: [], steps: [], pictures: [], pool: 0, crash: null };
  const go = (script: string) => {
    if (sim.crash) return;
    session.run(script);
    if (sim.crash) scene.crash = JSON.stringify(sim.crash).slice(0, 600);
  };
  const keep = (from: number) => {
    for (const s of steps.slice(from)) {
      scene.steps.push(s);
      scene.ms.push(s.frameMs);
    }
  };
  if (STORY.includes(name)) {
    const player = new Player(session, LEVELS.indexOf(name));
    player.begin();
    const from = steps.length;
    player.play(routeOf(name));
    if (!player.won) scene.crash = sim.crash ? JSON.stringify(sim.crash).slice(0, 600) : "did not reach the exit";
    // The next level loads in the last one.
    if (player.read("view.number") !== player.level) steps.pop();
    keep(from);
    scene.pool = sim.graphicsPoolPeak / 2 ** 20;
    return scene;
  }
  const first = (what: string, script: string, frames = 12) => {
    const from = steps.length;
    go(`${script}; frames ${frames}`);
    keep(from);
    const seen = steps.slice(from).toSorted((a, b) => b.stepMs - a.stepMs);
    if (seen[0]) scene.firsts.push({ what, worst: seen[0].stepMs, usual: seen[seen.length >> 1]!.stepMs, made: told(seen[0]) });
  };
  if (FIRSTS.includes(name)) {
    const level = STARTS.includes(name) ? STARTS.indexOf(name) : name === "hole" ? 0 : WORKSHOP;
    go(`wait 1s; call view.begin ${level} false`);
    const began = sim.clock;
    while (!sim.crash && resolvePath(sim, "view.walls") === null) go("frames 1");
    scene.loadMs = (sim.clock - began) / 1000;
    if (STARTS.includes(name)) {
      first("the level's first frame", "wait 1ms", 1);
      first("its first second", "wait 1ms");
    }
    if (name === "hole") {
      go("wait 1s; call view.skip; wait 500ms; set view.world.armed true; set view.world.weapon 1; set view.world.rockets 3; set view.world.x 13.6; set view.world.y 7.3; set view.world.heading 6.2; frames 8");
      first("a charge opens a wall", "press start", 20);
    }
    if (level === WORKSHOP && !STARTS.includes(name)) {
      go("wait 4s; set view.safe true");
      if (name === "loud") go("call view.turnSound; frames 12");
      go("set view.world.x 2.6; set view.world.y 5.5; set view.world.heading 4.712; frames 8");
      DRUMS.forEach((drum, i) => {
        if (i > 0) first(`${drum}: chosen`, "call view.swipe");
        first(`${drum}: fired`, "press start", i === 1 ? 24 : 12);
      });
      go("set view.world.x 5.5; set view.world.y 5.0; set view.world.heading 0.01; frames 8");
      first("the link's other end", "press start");
      go("frames 12");
      first("the first look through", "set view.world.x 1.6; set view.world.y 5.2; set view.world.heading 5.41");
      for (let i = 1; i <= 10; i++) go(`set view.world.heading ${(5.41 - 0.09 * i).toFixed(2)}; frames 1`);
      first("turning before it", "set view.world.turn 0.4", 24);
      go("set view.world.turn 0.0; set view.world.x 3.0; set view.world.y 5.5; set view.world.heading 4.712; frames 4");
      first("through it", "set view.world.walk 1.0", 20);
    }
    scene.pool = sim.graphicsPoolPeak / 2 ** 20;
    scene.heap = Math.round(sim.peakHeap / 1024);
    return scene;
  }
  go(`wait 1s; call view.begin ${WORKSHOP} false`);
  while (!sim.crash && resolvePath(sim, "view.walls") === null) go("wait 100ms");
  go("wait 5s; set view.safe true");
  const at = (x: number, y: number, degrees: number) => {
    setPath(sim, "view.world.x", x.toFixed(3));
    setPath(sim, "view.world.y", y.toFixed(3));
    setPath(sim, "view.world.heading", ((((degrees % 360) + 360) % 360) * Math.PI / 180).toFixed(4));
  };
  // A machine's hovering and its blades go by how long frames take, so each frame gets the longest step there is.
  const settle = () => {
    setPath(sim, "view.mLast", "-1000");
    for (let m = 0; m < MACHINES; m++) setPath(sim, `view.world.monsters[${m}].age`, "3000");
  };
  if (name !== "closed") {
    go(`set view.world.weapon ${LINKER}`);
    at(2.6, 5.5, 270);
    go("press start; wait 600ms");
    at(5.5, 5, 0);
    go("press start; wait 900ms");
  }
  if (name === "crossing") {
    // Through and back again, by walking.
    for (let turn = 0; turn < 3; turn++) {
      at(3.2, 5.5, 270);
      go("frames 2");
      const from = steps.length;
      go("set view.world.walk 1.0; wait 1600ms; set view.world.walk 0.0; set view.world.turn 1.0; wait 1200ms; set view.world.turn 0.0; wait 200ms");
      keep(from);
      if (!sim.crash && Number(resolvePath(sim, "view.world.y")) < 10) scene.crash ??= "didn't come out of the other end";
    }
    scene.pool = sim.graphicsPoolPeak / 2 ** 20;
    return scene;
  }
  if (STANDS.includes(name)) {
    at(...STAND);
    go("frames 2");
    for (let i = 0; i < STAND_FRAMES && !sim.crash; i++) {
      if (name === "turns") at(STAND[0], STAND[1], STAND[2] + 25 * Math.sin(i * 2 * Math.PI / STAND_FRAMES));
      setPath(sim, "view.world.ms", "6000");
      setPath(sim, "view.world.saysFor", "0");
      settle();
      if (name === "stirs") {
        setPath(sim, `view.world.monsters[${STIRRER}].x`, (4.5 + 2 * Math.sin(i / 6)).toFixed(3));
        setPath(sim, `view.world.monsters[${STIRRER}].age`, String(3000 + 50 * i));
      }
      const from = steps.length;
      go("frames 1");
      scene.pictures.push(new Uint32Array(sim.screen.px));
      keep(from);
    }
    scene.pool = sim.graphicsPoolPeak / 2 ** 20;
    return scene;
  }
  let view = 0;
  for (let leg = 1; leg < PATH.length; leg++) {
    for (let step = 0; step < STEPS && !sim.crash; step++, view++) {
      const [x0, y0, a0] = PATH[leg - 1]!;
      const [x1, y1, a1] = PATH[leg]!;
      const part = step / STEPS;
      const round = ((a1! - a0! + 540) % 360) - 180;
      at(x0! + (x1! - x0!) * part, y0! + (y1! - y0!) * part, a0! + round * part);
      const from = steps.length;
      if (name === "combat") {
        go("set view.world.health 100; set view.world.ammo 60; set view.world.rockets 5");
        if (view % 7 === 0) go(`set view.world.weapon ${Math.floor(view / 7) % LINKER}; wait 1ms; press start`);
        go("frames 1");
      } else {
        // Time stands still, so that each view is the same whatever a frame takes.
        setPath(sim, "view.world.ms", "6000");
        setPath(sim, "view.world.saysFor", "0");
        settle();
        go("frames 1");
        scene.pictures.push(new Uint32Array(sim.screen.px));
      }
      keep(from);
    }
  }
  scene.pool = sim.graphicsPoolPeak / 2 ** 20;
  return scene;
}
