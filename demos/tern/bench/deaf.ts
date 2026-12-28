import { resolvePath } from "../../../src/sim/debug.ts";
import { play } from "../../kitbash/state.ts";

// bun demos/tern/bench/deaf.ts Tern.prg   fails if START, UP or DOWN does anything before the title has shown for half a second, however it came up, or if one does nothing later
const AT_TITLE = 0, ROW_TITLE = 5, LAST_LEVEL = 11, TOO_LITTLE = 3 * 2 ** 20;
const SOON_MS = 300, LATER_MS = 700;
const prg = process.argv[2]!;
let wrong = 0;

function open() {
  const { session, number } = play(prg, 7), { sim } = session;
  const at = (path: string) => resolvePath(sim, path);
  let shownAt = -1;
  // The first frame that isn't all black.
  sim.onFrame = () => {
    if (number("view.at") !== AT_TITLE || at("view.pilot") !== null || at("view.finale") !== null) shownAt = -1;
    else if (shownAt < 0 && sim.screenshot().px.some((p) => (p & 0xffffff) !== 0)) shownAt = sim.clock / 1000;
  };
  const until = (what: string, done: () => boolean) => {
    for (let i = 0; i < 4000 && !sim.crash && !done(); i++) session.run("wait 50ms");
    if (sim.crash || !done()) throw new Error(`${what} never came: ${JSON.stringify(sim.crash)?.slice(0, 400)}`);
  };
  const row = (which: number) => session.run(`set view.menu.pick ${(at("view.menu.mRows") as number[]).indexOf(which)}; press start`);
  const title = () => {
    for (let i = 0; i < 4000 && !sim.crash && shownAt < 0; i++) session.run("wait 10ms");
    if (shownAt < 0) throw new Error(`no title: ${JSON.stringify(sim.crash)?.slice(0, 400)}`);
  };
  const waitTo = (afterMs: number) => {
    title();
    const left = Math.round(shownAt + afterMs - sim.clock / 1000);
    if (left > 0) session.run(`wait ${left}ms`);
  };
  const state = () => `at ${number("view.at")}, row ${number("view.menu.pick")}, ${at("view.world") === null ? "no level" : "a level"}${at("view.menu.lists") === true ? ", levels" : ""}${at("view.pilot") === null ? "" : ", demo"}`;
  return { session, sim, at, number, until, row, waitTo, state, playing: () => at("view.walls") !== null && number("view.at") === 1 };
}
type Game = ReturnType<typeof open>;

const WAYS: Record<string, (g: Game) => void> = {
  "the app opens": () => {},
  "Exit to title": (g) => {
    g.session.run("call view.start 0");
    g.until("the level", g.playing);
    g.session.run("call view.pause; wait 300ms");
    g.row(ROW_TITLE);
  },
  "a level is given up": (g) => {
    g.session.run("call view.start 3");
    g.until("the level", g.playing);
    const pool = g.sim.profile.graphicsPool;
    g.sim.profile.graphicsPool = TOO_LITTLE;
    g.session.run("call view.pack");
    g.until("giving up", () => g.at("view.gaveUp") === true);
    g.sim.profile.graphicsPool = pool;
  },
  "the demo ends": (g) => {
    g.session.run(`call view.demo ${LAST_LEVEL}`);
    g.until("the demo's end", () => g.at("view.flown") === true);
  },
};

const QUIET = `at ${AT_TITLE}, row 0, no level`;

function check(what: string, how: (g: Game) => string[]) {
  let got: string[];
  try { got = how(open()); } catch (e) { got = [String(e)]; }
  console.log(`${what}: ${got.length === 0 ? "right" : `WRONG, ${got.join("; ")}`}`);
  if (got.length) wrong++;
}

for (const [way, come] of Object.entries(WAYS)) {
  for (const button of ["start", "up", "down"]) {
    // The end of the demo takes a while to come to.
    if (way === "the demo ends" && button !== "start") continue;
    check(`${button.toUpperCase()} as ${way}`, (g) => {
      come(g);
      const got: string[] = [];
      const press = (when: string, ms: number) => {
        g.session.run(`press ${button} ${ms}ms; wait 1ms`);
        if (g.state() !== QUIET) got.push(`${when}: ${g.state()}`);
      };
      press("at once", 100);
      if (got.length) return got;
      g.waitTo(SOON_MS);
      press("soon", 20);
      g.waitTo(SOON_MS + 100);
      press("let go after half a second", 200);
      g.waitTo(LATER_MS);
      if (g.state() !== QUIET) got.push(`by itself: ${g.state()}`);
      g.session.run(`press ${button}`);
      if (g.state() === QUIET || g.sim.crash) got.push("nothing later");
      return got;
    });
  }
}
check("BACK as the app opens", (g) => {
  g.waitTo(SOON_MS);
  g.session.run("press back; wait 100ms");
  return g.sim.exited ? [] : ["the app stays"];
});
check("UP then START for the demo", (g) => {
  g.waitTo(LATER_MS);
  g.session.run("press up; press start; wait 100ms");
  return g.at("view.pilot") !== null ? [] : [g.state()];
});
process.exit(wrong ? 1 : 0);
