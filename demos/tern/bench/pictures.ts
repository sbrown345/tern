import { resolvePath } from "../../../src/sim/debug.ts";
import { play } from "../../kitbash/state.ts";
import { LEVELS } from "./levels.ts";

// bun demos/tern/bench/pictures.ts Tern.prg   fills the list of saves with other levels, leaves each level for the title, and looks through all the pictures. Fails if one can't be drawn, or if they lock more of the graphics memory than leaves room for the largest picture.

const AT_ONCE = 6, MOST_SAVES = 10, MOST_OF_POOL = 0.75;
const [prg, only] = process.argv.slice(2);
if (!prg) throw new Error("bun demos/tern/bench/pictures.ts Tern.prg [level]");
const levels = LEVELS.filter((l) => l !== "workshop" && l !== "trial");

if (only) {
  const { session } = play(prg);
  const { sim } = session;
  const at = (path: string) => resolvePath(sim, path);
  const until = (what: string, done: () => boolean) => {
    for (let i = 0; i < 600 && !done(); i++) {
      if (sim.crash) throw new Error(`${only}, ${what}: ${JSON.stringify(sim.crash).slice(0, 700)}`);
      session.run("wait 50ms");
    }
    if (!done()) throw new Error(`${only}, ${what}: never came`);
  };
  const others = levels.filter((l) => l !== only);
  const order = [...others.slice(0, MOST_SAVES - 1), only];
  session.run("wait 1s");
  for (const level of order) {
    session.run(`call view.begin ${LEVELS.indexOf(level)} false`);
    until(`loading ${level}`, () => at("view.walls") !== null);
    until(`saving ${level}`, () => {
      session.run("wait 1s; call view.pause; call view.save");
      until("the end of saving", () => at("view.mSaving") === null);
      const saved = at("view.note") === "SAVED";
      if (!saved) session.run("call view.resume");
      return saved;
    });
    session.run("call view.leave; wait 300ms");
  }
  let locked = 0;
  const wrong: string[] = [];
  session.run("call view.browse");
  for (const by of [...Array(MOST_SAVES).fill(1), ...Array(3).fill(-1)]) {
    until("a picture", () => {
      locked = Math.max(locked, sim.lockedGraphics());
      return at("view.seen") !== null && at("view.seen.mNext") as number >= (at("view.seen.mPieces") as number) && (at("view.seen.mPiece") as unknown[]).length === 0 || (at("view.mFailed") as number) > 0;
    });
    for (let i = 0; i < 12; i++) {
      session.run("wait 100ms");
      locked = Math.max(locked, sim.lockedGraphics());
    }
    session.run(`call view.turn ${by}`);
  }
  if ((at("view.saves") as unknown[]).length !== MOST_SAVES) wrong.push("not all saves are listed");
  wrong.push(...new Set(sim.log.map((l) => l.text).filter((l) => /^picture of save/.test(l))));
  const part = locked / sim.profile.graphicsPool;
  if (part > MOST_OF_POOL) wrong.push("locks too much of the graphics memory");
  if (sim.crash) wrong.push(JSON.stringify(sim.crash).slice(0, 700));
  console.log(`left ${only}, ${MOST_SAVES} pictures: ${Math.round(part * 100)}% of the graphics memory locked at most: ${wrong.length ? `WRONG\n  ${wrong.join("\n  ")}` : "right"}`);
  if (wrong.length) process.exit(1);
} else {
  const waiting = [...levels];
  let failed = false;
  await Promise.all(Array.from({ length: AT_ONCE }, async () => {
    for (let next = waiting.shift(); next; next = waiting.shift()) failed = (await Bun.spawn(["bun", import.meta.path, prg, next], { stdout: "inherit", stderr: "inherit" }).exited) !== 0 || failed;
  }));
  process.exit(failed ? 1 : 0);
}
