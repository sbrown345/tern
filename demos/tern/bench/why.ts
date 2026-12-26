import { readFileSync } from "node:fs";
import { join } from "node:path";
import { resolvePath, setPath } from "../../../src/sim/debug.ts";
import type { Session } from "../../../src/session.ts";
import { play } from "../../kitbash/state.ts";
import { told, trace } from "./trace.ts";

// bun demos/tern/bench/why.ts Tern.prg PLAY [how many]
// The slowest frames of a play and what each was made of. PLAY is a recorded route (stores, waterworks, tram), the bot in a level (bot0 to bot2), or shop. A debug or a release build will do.

const [prg, what, many = "10"] = process.argv.slice(2);
if (!prg || !what) throw new Error("bun demos/tern/bench/why.ts Tern.prg stores|waterworks|tram|bot0|bot1|bot2|shop [how many]");
const { session, number } = play(prg, 77);
const steps = trace(session.sim);
let from = 0;
drive(session, what);
if (session.sim.crash) console.log("CRASH", JSON.stringify(session.sim.crash).slice(0, 500));
const kept = steps.slice(from);
const ms = kept.map((s) => s.stepMs).sort((a, b) => a - b);
const at = (p: number) => ms[Math.min(ms.length - 1, Math.floor(p * ms.length))]!.toFixed(1);
console.log(`${what}: ${kept.length} frames, from one's end to the next's p50 ${at(0.5)} p95 ${at(0.95)} max ${at(1)}`);
for (const s of kept.toSorted((a, b) => b.stepMs - a.stepMs).slice(0, Number(many))) console.log(told(s));

function drive(s: Session, name: string) {
  const loaded = () => { while (!s.sim.crash && resolvePath(s.sim, "view.walls") === null) s.run("wait 50ms"); from = steps.length; };
  if (name.startsWith("bot")) {
    s.run(`wait 1s; call view.begin ${name.slice(3)} true`);
    loaded();
    s.run("set view.safe true");
    for (let t = 0; t < 480 && !s.sim.crash && number("view.world.over") === 0 && number("view.number") === Number(name.slice(3)); t++) s.run("wait 250ms");
    return;
  }
  if (name === "shop") {
    s.run("wait 1s; call view.begin 3 false");
    loaded();
    s.run("wait 4s; set view.safe true");
    const put = (x: number, y: number, way: number) => { setPath(s.sim, "view.world.x", x.toFixed(3)); setPath(s.sim, "view.world.y", y.toFixed(3)); setPath(s.sim, "view.world.heading", way.toFixed(3)); };
    for (let drum = 0; drum < 5; drum++) s.run(`set view.world.weapon ${drum}; set view.world.ammo 60; wait 400ms; press start; wait 1500ms`);
    s.run("set view.world.weapon 5");
    put(2.6, 5.5, 4.712); s.run("wait 400ms; press start; wait 600ms");
    put(5.5, 5, 0.01); s.run("wait 400ms; press start; wait 600ms");
    put(3.2, 5.5, 4.712);
    for (let i = 0; i < 3; i++) s.run("set view.world.walk 1.0; wait 1600ms; set view.world.walk 0.0; set view.world.turn 1.0; wait 1200ms; set view.world.turn 0.0; wait 300ms");
    return;
  }
  let started = false;
  for (const step of readFileSync(join(import.meta.dir, `${name}.txt`), "utf8").split("; ")) {
    if (s.sim.crash) return;
    s.run(step);
    if (!started && resolvePath(s.sim, "view.walls") !== null) { started = true; from = steps.length; }
  }
}
