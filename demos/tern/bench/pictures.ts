import { existsSync, mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { resolvePath } from "../../../src/sim/debug.ts";
import { valueToJson } from "../../../src/sim/sim.ts";
import { Session } from "../../../src/session.ts";
import { play } from "../../kitbash/state.ts";
import { LEVELS } from "./levels.ts";
import { Player, routeOf } from "./route.ts";

// bun demos/tern/bench/pictures.ts Tern.prg out-dir [from [level]]
// Looks through ten saves at once: after the app opens, after each level is left for the title, and from each level's pause. The saves come from halfway through other levels and stay in out-dir, so that another build can be given them. Fails if a picture can't be drawn, or if the app has too much of the graphics memory locked.

const AT_ONCE = 8, SAVED_AFTER = 0.5;
const MOST_SAVES = 10, MOST_OF_POOL = 0.75;
const ID = 0, LEVEL = 1;
const [prg, out, from, level] = process.argv.slice(2);
if (!prg || !out) throw new Error("bun demos/tern/bench/pictures.ts Tern.prg out-dir [from [level]]");
const levels = LEVELS.filter((l) => l !== "workshop" && l !== "trial");
type Stored = Record<string, unknown>;
const fileOf = (l: string) => join(out, `${l}.json`);

function until(session: Session, what: string, done: () => boolean) {
  for (let i = 0; i < 600; i++) {
    if (session.sim.crash) throw new Error(`${what}: ${JSON.stringify(session.sim.crash).slice(0, 500)}`);
    if (done()) return;
    session.run("wait 50ms");
  }
  throw new Error(`${what} never came`);
}

function halfway(session: Session, l: string) {
  const player = new Player(session, LEVELS.indexOf(l));
  const lines = routeOf(l).split("\n").map((x) => x.trim()).filter(Boolean);
  player.begin();
  const half = Math.round(lines.length * SAVED_AFTER);
  player.play(lines.slice(0, half).join("\n"));
  return { player, rest: lines.slice(half) };
}

function make(l: string) {
  const { session } = play(prg!, 7);
  const at = (path: string) => resolvePath(session.sim, path);
  const { player, rest } = halfway(session, l);
  for (;;) {
    session.run("call view.pause; call view.save");
    until(session, "the end of saving", () => at("view.mSaving") === null);
    if (String(at("view.note")) === "Saved" || !rest.length) break;
    session.run("call view.resume");
    player.play(rest.shift()!);
  }
  if (String(at("view.note")) !== "Saved") throw new Error(`${l} can't be saved: ${at("view.note")}`);
  writeFileSync(fileOf(l), JSON.stringify(Object.fromEntries([...session.sim.storage].map(([k, v]) => [k, valueToJson(v)]))));
}

// The save of each level is number 0 of its own file.
function together(names: string[]): Stored {
  const all: Stored = {}, list: number[][] = [];
  names.forEach((l, id) => {
    const one = JSON.parse(readFileSync(fileOf(l), "utf8")) as Stored;
    for (const [k, v] of Object.entries(one)) {
      if (k === "s0") all[`s${id}`] = v;
      else if (k.startsWith("p0.")) all[`p${id}.${k.slice(3)}`] = v;
    }
    const entry = (one.saves as number[][])[0]!;
    list.push(entry.map((v, i) => (i === ID ? id : i === LEVEL ? LEVELS.indexOf(l) : v)));
  });
  return { ...all, saves: list };
}

function look(how: string, l?: string) {
  const names = [...levels.filter((x) => x !== l), ...(l ? [l] : [])].slice(-MOST_SAVES);
  const session = new Session(prg!, { randomSeed: 7, storage: together(names) });
  session.start();
  const { sim } = session;
  const at = (path: string) => resolvePath(sim, path);
  const title = `${how}${l ? ` ${l}` : ""}`;
  const wrong: string[] = [];
  let locked = 0;
  session.run("wait 1s");
  if (l) halfway(session, l);
  if (l) session.run("call view.pause; wait 200ms");
  if (how === "left") session.run("call view.leave; wait 1s");
  try {
    session.run("call view.browse");
    for (const by of [...Array(MOST_SAVES).fill(1), -1, -1, -1]) {
      until(session, "a picture", () => {
        locked = Math.max(locked, sim.lockedGraphics());
        return at("view.seen") !== null && Number(at("view.seen.mNext")) >= Number(at("view.seen.mPieces")) && (at("view.seen.mPiece") as unknown[]).length === 0;
      });
      for (let i = 0; i < 12 && !sim.crash; i++) {
        session.run("wait 100ms");
        locked = Math.max(locked, sim.lockedGraphics());
      }
      session.run(`call view.turn ${by}`);
    }
  } catch (e) {
    wrong.push(String(e));
  }
  wrong.push(...new Set(sim.log.map((x) => x.text).filter((x) => /^picture of save/.test(x))));
  const part = locked / sim.profile.graphicsPool;
  if (part > MOST_OF_POOL) wrong.push("locks too much of the graphics memory");
  console.log(`${title}: at most ${Math.round(part * 100)}% of the graphics memory locked: ${wrong.length ? `WRONG\n  ${wrong.join("\n  ")}` : "right"}`);
  if (wrong.length) process.exit(1);
}

async function each(jobs: string[][]) {
  let failed = false;
  await Promise.all(Array.from({ length: AT_ONCE }, async () => {
    for (let next = jobs.shift(); next; next = jobs.shift()) failed = (await Bun.spawn(["bun", import.meta.path, prg!, out!, ...next], { stdout: "inherit", stderr: "inherit" }).exited) !== 0 || failed;
  }));
  return !failed;
}

mkdirSync(out, { recursive: true });
if (from === "make") make(level!);
else if (from) look(from, level);
else {
  const made = await each(levels.filter((l) => !existsSync(fileOf(l))).map((l) => ["make", l]));
  const right = made && (await each([["opened"], ...levels.flatMap((l) => [["left", l], ["paused", l]])]));
  process.exit(right ? 0 : 1);
}
