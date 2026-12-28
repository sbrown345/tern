import { resolvePath } from "../../../src/sim/debug.ts";
import { begin, play } from "../../kitbash/state.ts";

// bun demos/tern/bench/deaf.ts Tern.prg   fails if START, UP, DOWN, a tap or a swipe does anything before the title has shown for half a second, however it came up, or if one does nothing later, or if BACK, play or the pause menu waits too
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
  const state = () => `at ${number("view.at")}, row ${number("view.menu.pick")}, ${at("view.world") === null ? "no level" : "a level"}${at("view.menu.lists") === true ? ", levels" : ""}${at("view.loud") === true ? ", sound" : ""}${at("view.pilot") === null ? "" : ", demo"}`;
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

// Where the title's Play and its speaker are, and the pause menu's third row.
const PLAY = [233, 206], SPEAKER = [233, 420], BESIDE_SPEAKER = [[233, 384], [70, 390], [396, 390], [233, 460]], SAVE = [233, 163];

// Slides by so much, if at all, just before it lifts.
function finger(g: Game, [x, y]: number[], ms: number, dy = 0) {
  const it = g.sim.touchDown(x!, y!);
  g.session.run(`wait ${ms}ms`);
  for (let i = 1; i <= 5 && dy; i++) {
    it.move(x!, y! + (dy * i) / 5);
    g.session.run("wait 12ms");
  }
  it.lift();
  g.session.run("wait 5ms");
}

const button = (name: string) => (g: Game, ms: number) => void g.session.run(`press ${name} ${ms}ms; wait 1ms`);
const INPUTS: Record<string, (g: Game, ms: number) => void> = {
  START: button("start"), UP: button("up"), DOWN: button("down"),
  "a tap on Play": (g, ms) => finger(g, PLAY, ms),
  "a tap on the speaker": (g, ms) => finger(g, SPEAKER, ms),
  ...Object.fromEntries(BESIDE_SPEAKER.map((at) => [`a tap near the speaker, at ${at.join(" ")}`, (g: Game, ms: number) => finger(g, at, ms)])),
  "a swipe up": (g, ms) => finger(g, [233, 300], ms, -150),
  "a swipe down": (g, ms) => finger(g, [233, 150], ms, 150),
  "a swipe up from no row": (g, ms) => finger(g, [233, 455], ms, -150),
};

for (const [way, come] of Object.entries(WAYS)) for (const [input, does] of Object.entries(INPUTS)) {
  // The end of the demo takes a while to come to.
  if (way === "the demo ends" && input !== "START" && input !== "a tap on Play") continue;
  check(`${input} as ${way}`, (g) => {
    come(g);
    const got: string[] = [];
    const early = (when: string, ms: number) => {
      does(g, ms);
      if (g.state() !== QUIET) got.push(`${when}: ${g.state()}`);
    };
    early("at once", 100);
    if (got.length) return got;
    g.waitTo(SOON_MS);
    early("soon", 20);
    g.waitTo(SOON_MS + 100);
    early("let go after half a second", 200);
    g.waitTo(LATER_MS);
    if (g.state() !== QUIET) got.push(`by itself: ${g.state()}`);
    does(g, 100);
    if (g.state() === QUIET || g.sim.crash) got.push("nothing later");
    return got;
  });
}

const inPlay = (g: Game) => {
  begin(g.session, 0);
  g.session.run("wait 1s");
  if (g.state() !== "at 1, row 0, a level") throw new Error(`not in play: ${g.state()}`);
};
check("a finger that stays down from the pause menu to the title", (g) => {
  inPlay(g);
  g.session.run("press back; wait 300ms");
  const it = g.sim.touchDown(SAVE[0]!, SAVE[1]!);
  g.session.run("wait 50ms");
  g.row(ROW_TITLE);
  g.waitTo(LATER_MS);
  it.lift();
  g.session.run("wait 50ms");
  return g.state() === QUIET ? [] : [g.state()];
});
check("a finger in play and in the pause menu, at once", (g) => {
  inPlay(g);
  const got: string[] = [];
  const it = g.sim.touchDown(20, 233);
  g.session.run("wait 200ms");
  if (g.number("view.world.turn") >= 0) got.push("no turn");
  it.lift();
  g.session.run("wait 100ms; press back");
  if (g.number("view.at") !== 2) got.push("BACK does not pause");
  g.session.run("swipe up; wait 1ms");
  if (g.number("view.menu.pick") !== 1) got.push(`a swipe picks row ${g.number("view.menu.pick")}`);
  finger(g, [233, 233], 1);
  if (g.state() === "at 2, row 1, a level") got.push("a tap does nothing");
  return got;
});
check("a swipe right as the app opens is left for BACK", (g) => {
  g.waitTo(SOON_MS);
  let left = false;
  const inner = g.sim as unknown as { dispatch(calls: [string, unknown[]][]): boolean };
  const dispatch = inner.dispatch.bind(g.sim);
  inner.dispatch = (calls) => {
    const handled = dispatch(calls);
    if (calls[0]![0] === "onSwipe") left = !handled;
    return handled;
  };
  g.session.run("swipe right; wait 100ms");
  return left && g.state() === QUIET ? [] : [`${left ? "left" : "taken"}, ${g.state()}`];
});
check("BACK as the app opens", (g) => {
  g.waitTo(SOON_MS);
  g.session.run("press back; wait 100ms");
  return g.sim.exited ? [] : ["the app stays"];
});
check("UP twice then START for the demo", (g) => {
  g.waitTo(LATER_MS);
  g.session.run("press up; press up; press start; wait 100ms");
  return g.at("view.pilot") !== null ? [] : [g.state()];
});
process.exit(wrong ? 1 : 0);
