import { resolvePath } from "../../../src/sim/debug.ts";
import type { Session } from "../../../src/session.ts";
import { play } from "../../kitbash/state.ts";
import { LEVELS } from "./levels.ts";
import { Player, routeOf } from "./route.ts";
import { look, save, until } from "./saves.ts";

// bun demos/tern/bench/memory.ts Tern.prg [level [part [saved]]]   fails if a level that is left stays in memory, or if the watch has little room to spare, for the app or for its pictures, as one comes and goes, or as a game is saved, loaded and played on
const PARTS = [0.05, 0.17, 0.3, 0.5, 0.7, 0.85], SAVED_AT = [0.35, 0.7], AT_ONCE = 10, MOST_KEPT = 1024, SPARE = 32 * 1024, MOST_OF_POOL = 0.85, AT_DEAD = 3;

const [prg, only, part, saved] = process.argv.slice(2);
if (!prg) throw new Error("bun demos/tern/bench/memory.ts Tern.prg [level [part [saved]]]");
if (only && part && saved) playedOn(prg, only, Number(part));
else if (only && part) check(prg, only, Number(part));
else {
  const waiting = LEVELS.filter((l) => l !== "workshop" && l !== "trial" && (!only || l === only)).flatMap((l) => [...SAVED_AT.map((p) => [l, String(p), "saved"]), ...PARTS.map((p) => [l, String(p)])]);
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
  const { step, wrong, end } = measured(session);
  step("after dying", () => {
    session.run("set view.world.over 1");
    for (let i = 0; i < 40 && !sim.crash && Number(at("view.at")) !== AT_DEAD; i++) session.run("wait 100ms");
    const died = at("view.world");
    session.run("wait 1500ms; press start; wait 100ms");
    if (at("view.world") === died) wrong.push("START doesn't start the level again after dying");
    loaded();
  });
  step("again", () => { session.run("call view.resume; call view.enter " + at("view.number")); loaded(); });
  step("to the last level", () => { session.run("call view.start 11"); loaded(); });
  step("to the title", () => session.run("call view.pause; wait 200ms; call view.leave; wait 1s"));
  if (!sim.crash && at("view.world") !== null) wrong.push("the title holds a level");
  step("back in", () => { session.run(`call view.start ${number}`); loaded(); });
  step("left and back in", () => { session.run(`call view.pause; wait 200ms; call view.leave; wait 1s; call view.start ${number}`); loaded(); });
  step("to another", () => { session.run(`call view.start ${LEVELS.indexOf(level === "hullwalk" ? "garden" : "hullwalk")}`); loaded(); });
  end(`${level} at ${part}`);
}

function playedOn(prg: string, level: string, part: number) {
  const player = new Player(play(prg, 7).session, LEVELS.indexOf(level)), { session } = player;
  const at = (path: string) => resolvePath(session.sim, path);
  const lines = routeOf(level).split("\n").map((l) => l.trim()).filter(Boolean), cut = Math.round(lines.length * part);
  player.begin();
  const { step, wrong, end } = measured(session);
  step("playing", () => player.play(lines.slice(0, cut).join("\n")));
  step("saving", () => save(player, level));
  step("to the title", () => session.run("call view.leave; wait 1s"));
  step("its picture", () => look(session));
  step("loading", () => {
    session.run("press start");
    until(session, "the loaded level", () => at("view.walls") !== null && at("view.mWallsBehindCard") === null && at("view.world.script.mStarted") === true);
  });
  step("playing on", () => player.play(lines.slice(cut).join("\n")));
  if (!wrong.length && !player.won) wrong.push("did not reach the exit");
  end(`${level} saved at ${part}`);
}

// Runs steps and notes the most memory that each takes.
function measured(session: Session) {
  const { sim } = session, peaks: string[] = [], wrong: string[] = [];
  let locked = 0;
  const charge = sim.chargeGraphicsPool.bind(sim);
  sim.chargeGraphicsPool = (bitmap, bytes) => {
    locked = Math.max(locked, sim.lockedGraphics() + bytes);
    return charge(bitmap, bytes);
  };
  const step = (what: string, how: () => void) => {
    if (sim.crash) return;
    sim.peakHeap = 0;
    locked = sim.lockedGraphics();
    how();
    peaks.push(`${what} ${Math.round(sim.peakHeap / 1024)} and ${(locked / 2 ** 20).toFixed(2)} MB`);
    if (sim.crash) wrong.push(`${what}: ${JSON.stringify(sim.crash).slice(0, 400)}`);
    else if (sim.peakHeap > sim.memoryLimit() - SPARE) wrong.push(`${what} leaves less than ${SPARE / 1024} KB`);
    if (locked > sim.profile.graphicsPool * MOST_OF_POOL) wrong.push(`${what} locks ${Math.round((locked / sim.profile.graphicsPool) * 100)}% of the graphics memory`);
  };
  const end = (name: string) => {
    if (sim.leakedHeap > MOST_KEPT) wrong.push(`${Math.round(sim.leakedHeap / 1024)} KB can't be freed`);
    console.log(`${name}: app memory in KB and pictures in MB at most: ${peaks.join(", ")}: ${wrong.length ? `WRONG\n  ${wrong.join("\n  ")}` : "right"}`);
    if (wrong.length) process.exit(1);
  };
  return { step, wrong, end };
}
