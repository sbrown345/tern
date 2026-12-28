import { resolvePath } from "../../../src/sim/debug.ts";
import { play } from "../../kitbash/state.ts";
import { LEVELS } from "./levels.ts";
import { Player, routeOf } from "./route.ts";

// bun demos/tern/bench/memory.ts Tern.prg [level [part]]   fails if a level that is left stays in memory, or if the watch has little room to spare as one comes and goes
const PARTS = [0.05, 0.17, 0.3, 0.5, 0.7, 0.85], AT_ONCE = 10, MOST_KEPT = 1024, SPARE = 32 * 1024;

const [prg, only, part] = process.argv.slice(2);
if (!prg) throw new Error("bun demos/tern/bench/memory.ts Tern.prg [level [part]]");
if (only && part) check(prg, only, Number(part));
else {
  const waiting = LEVELS.filter((l) => l !== "workshop" && l !== "trial" && (!only || l === only)).flatMap((l) => PARTS.map((p) => [l, String(p)]));
  let failed = false;
  await Promise.all(Array.from({ length: AT_ONCE }, async () => {
    for (let next = waiting.shift(); next; next = waiting.shift()) failed = (await Bun.spawn(["bun", import.meta.path, prg, ...next], { stdout: "inherit", stderr: "inherit" }).exited) !== 0 || failed;
  }));
  process.exit(failed ? 1 : 0);
}

function check(prg: string, level: string, part: number) {
  const number = LEVELS.indexOf(level);
  const player = new Player(play(prg, 7).session, number);
  const { session } = player, { sim } = session;
  const at = (path: string) => resolvePath(sim, path);
  const loaded = () => {
    for (let i = 0; i < 200 && !sim.crash && (at("view.walls") === null || at("view.mWallsBehindCard") !== null); i++) session.run("wait 100ms");
    session.run("wait 1s");
  };
  const lines = routeOf(level).split("\n").map((l) => l.trim()).filter(Boolean);
  player.begin();
  player.play(lines.slice(0, Math.round(lines.length * part)).join("\n"));
  const peaks: string[] = [], wrong: string[] = [];
  const step = (what: string, how: () => void) => {
    if (sim.crash) return;
    sim.peakHeap = 0;
    how();
    peaks.push(`${what} ${Math.round(sim.peakHeap / 1024)}`);
    if (sim.crash) wrong.push(`${what}: ${JSON.stringify(sim.crash).slice(0, 400)}`);
    else if (sim.peakHeap > sim.memoryLimit() - SPARE) wrong.push(`${what} leaves less than ${SPARE / 1024} KB`);
  };
  step("again", () => { session.run("call view.resume; call view.enter " + at("view.number")); loaded(); });
  step("to the last level", () => { session.run("call view.start 11"); loaded(); });
  step("to the title", () => session.run("call view.pause; wait 200ms; call view.leave; wait 1s"));
  if (!sim.crash && at("view.world") !== null) wrong.push("the title holds a level");
  step("back in", () => { session.run(`call view.start ${number}`); loaded(); });
  step("left and back in", () => { session.run(`call view.pause; wait 200ms; call view.leave; wait 1s; call view.start ${number}`); loaded(); });
  step("to another", () => { session.run(`call view.start ${LEVELS.indexOf(level === "hullwalk" ? "garden" : "hullwalk")}`); loaded(); });
  if (sim.leakedHeap > MOST_KEPT) wrong.push(`${Math.round(sim.leakedHeap / 1024)} KB can't be freed`);
  console.log(`${level} at ${part}: KB at most: ${peaks.join(", ")}: ${wrong.length ? `WRONG\n  ${wrong.join("\n  ")}` : "right"}`);
  if (wrong.length) process.exit(1);
}
