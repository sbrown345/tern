import { resolvePath } from "../../../src/sim/debug.ts";
import { play } from "../../kitbash/state.ts";
import { WORKSHOP } from "./levels.ts";

// bun demos/tern/bench/links.ts Tern.prg [level]
// Random play with links from six seeds. Fails when the player gets into a wall, or on a crash with STACK_SLOTS.

const STACK_SLOTS = 226;
const LINKER = 5;
const DRUMS = 6;
const TURNS = 700;
const LEVEL_WIDE = 18;
const SOLID = [0, 4];
// Farther than anybody walks in one turn, in squares.
const CROSSES_FROM = 1;

const [prg, level = String(WORKSHOP), job] = process.argv.slice(2);
if (!prg) throw new Error("bun demos/tern/bench/links.ts Tern.prg [level]");
if (job === undefined) {
  const children = [1, 2, 3, 4, 5, 6].map((seed) => Bun.spawn(["bun", import.meta.path, prg, level, String(seed)], { stdout: "inherit", stderr: "inherit" }));
  process.exit((await Promise.all(children.map((c) => c.exited))).some((code) => code !== 0) ? 1 : 0);
}

let seed = (Number(job) + 1) * 7919;
const random = () => (seed = (seed * 48271) % 2147483647) / 2147483647;
const { session, number } = play(prg, seed);
const sim = session.sim;
(sim.vm as unknown as { stackSlots: number }).stackSlots = STACK_SLOTS;
const go = (script: string) => {
  session.run(script);
  if (sim.crash) throw new Error(JSON.stringify(sim.crash).slice(0, 900));
};
const at = (name: string) => number(`view.world.${name}`);
const side = () => (random() < 0.5 ? "1.0" : "-1.0");

go(`wait 1s; call view.begin ${level} false; wait 6s; set view.safe true`);
const cells = resolvePath(sim, "view.world.level.cells") as number[];
const slips: string[] = [];
const times: Record<"linked" | "not", number[]> = { linked: [], not: [] };
let linked = 0;
let crossed = 0;
let was = [NaN, NaN];
for (let turn = 0; turn < TURNS && at("over") === 0 && number("view.number") === Number(level); turn++) {
  if (turn % 4 === 0) {
    go(`set view.world.health 100; set view.world.ammo 60; set view.world.rockets 5; set view.world.walk ${random() < 0.85 ? "1.0" : "-1.0"}; set view.world.strafe ${random() < 0.3 ? side() : "0.0"}; set view.world.turn ${random() < 0.4 ? "0.00" : (random() * 2 - 1).toFixed(2)}`);
  }
  if (random() < 0.25) go(`set view.world.weapon ${random() < 0.6 ? LINKER : Math.floor(random() * DRUMS)}; press start`);
  const before = linked;
  const drawn = sim.frames.length;
  go("wait 100ms");
  if (resolvePath(sim, "view.world") === null) break;
  const [x, y] = [at("x"), at("y")];
  if (Number.isNaN(x + y)) throw new Error("no place for the player");
  if (Math.hypot(x - was[0]!, y - was[1]!) > CROSSES_FROM) crossed++;
  was = [x, y];
  const cell = Math.floor(y) * LEVEL_WIDE + Math.floor(x);
  const ends = [0, 1].filter((i) => resolvePath(sim, `view.world.script.arms.gates[${i}]`) !== null).map((i) => number(`view.world.script.arms.gates[${i}].inside`));
  if (at("staged") === 0 && number("view.number") === Number(level) && SOLID.includes(cells[cell]!) && !ends.includes(cell)) slips.push(`${x.toFixed(2)}, ${y.toFixed(2)} at turn ${turn}`);
  if (ends.length === 2) linked++;
  times[linked === before ? "not" : "linked"].push(...sim.frames.slice(drawn).map((f) => f.us / 1000));
}
const spread = (ms: number[]) => {
  ms.sort((a, b) => a - b);
  return ms.length === 0 ? "none" : `p50 ${ms[ms.length >> 1]!.toFixed(0)}, p95 ${ms[Math.floor(ms.length * 0.95)]!.toFixed(0)}, max ${ms.at(-1)!.toFixed(0)} ms`;
};
console.log(`level ${level}, seed ${job}: ${linked} turns with a link open, crossed ${crossed} times, ${slips.length} in a wall ${slips[0] ?? ""}; frames linked ${spread(times.linked)}; not ${spread(times.not)}`);
if (slips.length > 0) process.exit(1);
