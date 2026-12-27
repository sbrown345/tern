// bun demos/tern/bench/worker.ts Tern.prg [folder for stills]   fails if the mechanic's feet slide or he stops doing his round
import { mkdirSync } from "node:fs";
import { play } from "../../kitbash/state.ts";
import { Player } from "./route.ts";

const WORKSHOP = 12, WALKS = 1, STEP = 0.14 * (0.64 / 1.64), ROUND_MS = 45_000, TICK_MS = 50;
const NAMES = ["idle", "walk", "fix", "ready"];
const [prg, folder] = process.argv.slice(2);
const player = new Player(play(prg!, 7).session, WORKSHOP);
const { sim } = player.session;
player.begin();
player.run("wait 500ms");
if (folder) mkdirSync(folder, { recursive: true });
const man = (path: string) => player.world(`script.worker.${path}`);
let slid = 0, walked = 0, was = { x: man("x"), y: man("y"), frame: -1, move: 0 };
const REACHES = [0.45, 0.56], FIXES = 2;
const canister = [0, 1, 2, 3, 4].filter((i) => player.world(`barrels[${i}].x`) === 8.5 && player.world(`barrels[${i}].y`) === 6.5)[0];
let astray = 0;
const seen: string[] = [];
const from = sim.frames.length;
for (let ms = 0; ms < ROUND_MS && !sim.crash; ms += TICK_MS) {
  player.run(`wait ${TICK_MS}ms`);
  const now = { x: man("x"), y: man("y"), frame: man("frame"), move: man("move") };
  const gone = Math.hypot(now.x - was.x, now.y - was.y);
  if (now.move === WALKS && was.move === WALKS && gone > 0) {
    walked += gone;
    const frames = (now.frame - was.frame + 8) % 8;
    if (Math.abs((((gone / STEP - frames + 4) % 8) + 8) % 8 - 4) > 1.01) slid++;
  }
  const what = `${NAMES[now.move]}`;
  if (seen.at(-1) !== what) {
    seen.push(what);
    if (folder) player.run(`shot ${folder}/${String(seen.length).padStart(2, "0")}-${what}.png`);
  }
  if (now.move === FIXES) {
    const off = Math.hypot(8.5 - now.x, 6.5 - now.y);
    if (off < REACHES[0]! || off > REACHES[1]!) astray++;
  }
  was = now;
}
const times = sim.frames.slice(from).map((f) => f.us / 1000);
console.log(seen.join(" "));
console.log(`walked ${walked.toFixed(2)} squares, slid in ${slid} steps; frames ${(times.reduce((a, b) => a + b, 0) / times.length).toFixed(0)} ms on average, longest ${Math.max(...times).toFixed(0)}; pictures ${(sim.graphicsPoolLive() / 2 ** 20).toFixed(2)} MB, most ever ${(sim.graphicsPoolPeak / 2 ** 20).toFixed(2)}`);
player.run(`set view.world.barrels[${canister}].fuse 1; wait 1s`);
let idly = 0;
for (let ms = 0; ms < ROUND_MS && !sim.crash; ms += TICK_MS) {
  player.run(`wait ${TICK_MS}ms`);
  if (man("move") === FIXES) idly++;
}
console.log(`out of the canister's reach ${astray} times, and once it is gone he fixed nothing ${idly} times`);
if (sim.crash) console.log(JSON.stringify(sim.crash).slice(0, 600));
process.exit(slid || astray || idly || sim.crash || walked === 0 ? 1 : 0);
