import { mkdirSync } from "node:fs";
import { join } from "node:path";
import { render, resolvePath } from "../../../src/sim/debug.ts";
import type { Session } from "../../../src/session.ts";
import { MDict, MDouble, MFloat, MObj, type Value } from "../../../src/vm/values.ts";
import { play } from "../../kitbash/state.ts";
import { LEVELS } from "./levels.ts";
import { Player, routeOf } from "./route.ts";

// bun demos/tern/bench/saves.ts Tern.prg out-dir [level [part of the route, 0 to 1]]
// Plays each level part of the way, saves through the menu, starts the app again, loads that game and plays on to the exit. Fails if anything of the level isn't as it was, if a picture of the view has no source, or if the exit can't be reached. Writes the view as it was and as the list of saves shows it.

const PARTS = [0.35, 0.7];
const AT_ONCE = 10;
const TRIES = 80;
const AS_MUCH = 1e-4;
// Of a pixel, in each colour.
const FAR_OFF = 24;
// How much of the screen the list of saves leaves free, and what lies over a view in play.
const ROWS = [0.2, 0.55];

// What a loaded level works out again or does without: what is drawn, what has just been heard, seen or said, and what flies.
const LEFT_OUT = new Set([
  "field", "says", "saysFor", "cue", "busy", "flash", "lightFor", "swapFor", "sinceLaunch", "hurtFor", "hurtWay", "shots", "flying", "blasts", "puffs", "flashes", "last", "shook", "waysVersion", "propsVersion", "walk", "turn", "strafe",
  "mReload", "mRefused", "mSpeed", "mTurning", "mSideways", "knowsSwipe", "warden",
  "poseFor", "painFor", "mPushFor", "mPushX", "mPushY", "driftX", "driftY", "dyingMs", "asked",
  "mesh", "meshes", "cameras", "mFeeds", "motes", "outlook", "mWrecks", "kept", "mRunning", "mHealth", "mSwings", "mHere", "mAt", "mCue", "lids", "blinkMs", "words", "hint", "wordsFor", "wordsMs", "onSign", "caption", "captionFor", "line", "lineFor", "next", "spaceFor", "spaceMs", "hand",
  "punch", "hits", "burners", "mTicksFor", "mFatal", "mLaunched", "mBolt", "mBoltFor", "mBoltKind", "mTracers", "mTracersFor", "mFresh", "rush", "mWrecksFrom", "mHitsFrom", "mOwn", "mMan", "mBurns", "hole", "mHoles", "box", "mPoints", "mManyPoints", "mFewPoints", "mMiddle", "wall",
  "ways", "welds", "mFinds", "mWorld", "ready", "mBreath", "mHullDue", "mFree", "mFlinch", "mSeesFor", "mStrike", "mPair", "mStepMs", "mSpeedX", "mSpeedY", "claw", "mTint", "mTints", "mUnlit", "mLook", "mDisc", "mPictures", "mKeys", "mShades", "changed", "mAge", "mPooled", "mThrownX", "mThrownY", "mTurned", "hits", "mHits", "thrownX", "thrownY", "drops", "mSince",
  "mShown", "mShownLight", "mWanted", "books", "sees", "mBook", "mBookOf", "mWall", "mDawn", "mDawns", "mFrost", "mSeen", "mMirrored", "mPlated", "mirrors", "pits", "links", "story", "lay", "mGlows", "mOther", "tints",
]);

// Of a ride that is over, and of a giant: its claw starts again, and a foot in the air is put down.
const PAST = /^world\.script\.(lampZ|mFalls|mGone|giant\.(mAimX|mAimY|mWaits|mFeet\[\d\]\[2\]))$/;

type Things = Map<string, string | number>;

// Everything that can be reached from an object, by its path. One that has been met before is named by where.
function things(session: Session, root: Value): Things {
  const out: Things = new Map(), met = new Map<object, string>();
  const vm = session.sim.vm;
  const walk = (path: string, v: Value) => {
    if (v instanceof MFloat || v instanceof MDouble) return void out.set(path, v.v);
    if (typeof v === "number") return void out.set(path, v);
    if (Array.isArray(v) || (v instanceof MObj && v.f.size > 0)) {
      const seen = met.get(v);
      if (seen !== undefined) return void out.set(path, v instanceof MObj ? `is ${seen}` : "again");
      met.set(v, path);
      if (Array.isArray(v)) {
        out.set(`${path}.size`, v.length);
        v.forEach((x, i) => walk(`${path}[${i}]`, x as Value));
        return;
      }
      for (const [id, x] of v.f) {
        const name = vm.symName(id).match(/(\w+)>?$/)?.[1] ?? "";
        if (!LEFT_OUT.has(name)) walk(`${path}.${name}`, x);
      }
    } else if (!(v instanceof MObj) && !(v instanceof MDict)) out.set(path, render(vm, v, 0));
  };
  walk("world", root);
  return out;
}

function differ(a: Things, b: Things): string[] {
  const same = (x: string | number | undefined, y: string | number | undefined) => typeof x === "number" && typeof y === "number" ? Math.abs(x - y) < AS_MUCH : x === y;
  return [...new Set([...a.keys(), ...b.keys()])].filter((k) => !PAST.test(k) && !same(a.get(k), b.get(k))).map((k) => `${k}: ${a.get(k)} became ${b.get(k)}`);
}

export function until(session: Session, what: string, done: () => boolean) {
  for (let i = 0; i < 400; i++) {
    if (session.sim.crash) {
      throw new Error(`${what}: ${JSON.stringify(session.sim.crash).slice(0, 700)}`);
    }
    if (done()) return;
    session.run("wait 50ms");
  }
  throw new Error(`${what} never came`);
}

if (import.meta.main) {
  const [prg, out, only, part] = process.argv.slice(2);
  if (!prg || !out) throw new Error("bun demos/tern/bench/saves.ts Tern.prg out-dir [level [part]]");
  mkdirSync(out, { recursive: true });
  if (only && part) check(prg, out, only, Number(part));
  else {
    const waiting = LEVELS.filter((l) => l !== "workshop" && l !== "trial" && (!only || l === only)).flatMap((l) => PARTS.map((p) => [l, String(p)]));
    let failed = false;
    await Promise.all(Array.from({ length: AT_ONCE }, async () => {
      for (let next = waiting.shift(); next; next = waiting.shift()) failed = (await Bun.spawn(["bun", import.meta.path, prg, out, ...next], { stdout: "inherit", stderr: "inherit" }).exited) !== 0 || failed;
    }));
    process.exit(failed ? 1 : 0);
  }
}

// Saves through the menu, once the level is as a save can keep it.
export function save(player: Player, level: string) {
  const { session } = player;
  const at = (path: string) => resolvePath(session.sim, path);
  // A machine on its way down isn't kept.
  const dying = () => (at("view.world.monsters") as Value[]).some((_, i) => (at(`view.world.monsters[${i}].dyingFor`) as number) >= 0);
  // The Silver in drops is kept as run together again: SILVER_TEARS and SILVER_BURSTS.
  const scattered = () => level === "coolant" && [4, 5].includes(at("view.world.script.silver.state") as number);
  let note = "";
  for (let i = 0; i < TRIES; i++) {
    if (dying() || scattered()) {
      session.run("wait 200ms");
      continue;
    }
    session.run("call view.pause; press down; press down; press start");
    until(session, "the end of saving", () => !session.sim.crash && at("view.mSaving") === null);
    note = String(at("view.note"));
    if (note === "Saved") return;
    session.run("call view.resume; wait 500ms");
    if (player.over) throw new Error(`${level}: over before it could be saved (${note})`);
  }
  throw new Error(`${level}: ${note}`);
}

// From the title to the picture of the game that was saved last. Returns how many ms that took to draw.
export function look(session: Session) {
  const at = (path: string) => resolvePath(session.sim, path);
  session.run("wait 2s; press down; press start");
  const since = session.sim.clock;
  until(session, "the picture", () => at("view.seen") !== null && at("view.seen.mNext") === at("view.seen.mPieces") && (at("view.seen.mPiece") as Value[]).length === 0);
  return (session.sim.clock - since) / 1000;
}

function check(prg: string, out: string, level: string, part: number) {
  const player = new Player(play(prg, 7).session, LEVELS.indexOf(level));
  const { session } = player;
  const at = (path: string) => resolvePath(session.sim, path);
  const lines = routeOf(level).split("\n").map((l) => l.trim()).filter(Boolean);
  const cut = Math.round(lines.length * part);
  player.begin();
  player.play(lines.slice(0, cut).join("\n"));
  const wrong: string[] = [];

  save(player, level);
  const before = things(session, at("view.world"));
  const saved = [...session.sim.storage].filter(([k]) => /^[sp]\d/.test(k)).map(([, v]) => JSON.stringify(v).length);
  const from = (session.sim.storage.get("p0.0") as Value[])[1] as number[];
  const painted = ((session.sim.storage.get("p0.0") as Value[])[4] as Value[][]).filter((colours) => colours.length).length;
  const nowhere = from.filter((f) => f >> 16 === 0).length;
  if (nowhere) wrong.push(`${nowhere} of ${from.length} pictures have no source`);

  session.run("set view.frozen true; call view.resume; set view.world.armed false; wait 100ms");
  const name = join(out, `${level}-${part}`);
  const was = session.sim.screenshot();
  session.shot(`${name}-was.png`);

  session.run("relaunch");
  const drawnMs = look(session);
  session.run("wait 400ms");
  const now = session.sim.screenshot();
  session.shot(`${name}-saved.png`);

  session.run("press start");
  let after: Things | undefined;
  session.sim.onFrame = () => {
    if (after || at("view.world") === null || at("view.walls") === null || at("view.world.script.mStarted") !== true) return;
    after = things(session, at("view.world"));
  };
  until(session, "the loaded level", () => after !== undefined);
  session.sim.onFrame = undefined;
  wrong.push(...differ(before, after!));

  let far = 0;
  const first = Math.round(was.h * ROWS[0]!), last = Math.round(was.h * ROWS[1]!);
  for (let y = first; y < last; y++) for (let x = 0; x < was.w; x++) {
    const a = was.px[y * was.w + x]!, b = now.px[y * was.w + x]!;
    if ([0, 8, 16].some((s) => Math.abs((a >> s & 255) - (b >> s & 255)) > FAR_OFF)) far++;
  }
  const off = (100 * far / ((last - first) * was.w)).toFixed(1);

  player.play(lines.slice(cut).join("\n"));
  if (session.sim.crash) wrong.push(JSON.stringify(session.sim.crash).slice(0, 700));
  else if (!player.won) wrong.push("did not reach the exit");
  console.log(`${level} at ${part}: ${saved.reduce((a, b) => a + b, 0)} characters in ${saved.length} values, ${painted} painted pictures, ${off}% of the view differs, drawn in ${Math.round(drawnMs)} ms, ${wrong.length ? `WRONG\n  ${wrong.slice(0, 25).join("\n  ")}` : "right"}`);
  if (wrong.length) process.exit(1);
}
