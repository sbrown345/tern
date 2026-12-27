// Checks that nothing far is drawn over something near: every open square, 3 spots in each, 16 headings, with monsters, barrels, items, shots, rockets and blasts scattered about and doors shut, half open and open.
// bun demos/kitbash/depth.ts <debug prg> [levels, such as 0,1] [folder for pictures of the worst views, each also with the wrong pixels marked]
import { resolvePath, setPath } from "../../src/sim/debug.ts";
import type { Canvas } from "../../src/gfx/canvas.ts";
import type { Overdraw } from "../../src/sim/overdraw.ts";
import type { Simulator } from "../../src/sim/sim.ts";
import { MFloat, type Value } from "../../src/vm/values.ts";
import { begin, play } from "./state.ts";

const [prg, levels = "0,1,2,3,4", folder = "", job] = process.argv.slice(2);
const WIDE = 18, WORKERS = 6, HEADINGS = 16, SPOTS = [[0.5, 0.5], [0.22, 0.3], [0.8, 0.72]] as const, OPEN = [0, 0.5, 1];
const EVERY_PIXELS = 2, SKY_BIT = 256, RAISED_BIT = 512, WALL = 1.5, RAMP = 5, AIR = 7, PIT = 8, STEPS = 6;
// In a hall the squares of its gallery come after those of its floor.
const HIGH = 14, CELLS = WIDE * HIGH;
// Walls are rounded to pixels and slants, and a thing is flat but stands for something round.
const SURFACE_SLACK = 0.2, THING_SLACK = 0.5, SLACK_PART = 0.05;
// In a level whose view tips, by how much of it goes down for each square ahead.
const TIPS = [0, 0.466, 0.2, -0.466];
// Towards the solid half of a square cut in half, by its kind, and along its wall from the left end, by the wall's side.
const CUTS = [[0, 0], [1, 1], [-1, -1], [-1, 1], [1, -1]], ALONG = [[1, 0], [-1, 0], [0, -1], [0, 1]], ALONG_CUTS = [[1, -1], [-1, 1], [1, 1], [-1, -1]];
const inCut = (kind: number, x: number, y: number) => kind < 0 && ((x % 1) - 0.5) * CUTS[-kind]![0]! + ((y % 1) - 0.5) * CUTS[-kind]![1]! > 0;
// In a square cut in half, all on its open side.
const spotsIn = (kind: number) => (kind < 0 ? [[0.25, 0.25], [0.35, 0.1], [0.1, 0.35]].map(([x, y]) => [0.5 - x! * CUTS[-kind]![0]!, 0.5 - y! * CUTS[-kind]![1]!] as const) : SPOTS);
const CRATE = 4, EDGE_SAMPLES = 3;
// How far under the horizon Deck.mc paints the floor's far end itself.
const FLOOR_FOG = 24;
const MARK = 0xffff00ff, WORST = 12, MOST_WRONG_PART = 0.0005;

interface Flight { west: number; east: number; foot: number; head: number; high: number }
interface Eye { x: number; y: number; z: number; sin: number; cos: number }

// How far along a ray, to `u` and `v` on the screen, some of a flight's steps are first met: by a front, a top or the flight's open east side.
function meets({ west, east, foot, head, high }: Flight, eye: Eye, u: number, v: number, first = 0, end = STEPS): number {
  const dx = eye.sin + u * eye.cos, dy = eye.cos - u * eye.sin, rise = high / STEPS, run = (head - foot) / STEPS;
  let near = Infinity;
  const test = (z: number, fits: (x: number, y: number, h: number) => boolean) => {
    if (z > 0.1 && z < near && fits(eye.x + dx * z, eye.y + dy * z, eye.z - v * z)) near = z;
  };
  for (let i = first; i < end; i++) {
    const y0 = foot + (i + 0.5) * run, y1 = Math.min(y0 + run, head), top = (i + 1) * rise;
    if (dy > 0) test((y0 - eye.y) / dy, (x, _, h) => x > west && x < east && h > top - rise && h < top);
    if (v > 0) test((eye.z - top) / v, (x, y) => x > west && x < east && y > y0 && y < y1);
    if (dx < 0) test((east - eye.x) / dx, (_, y, h) => y > y0 && y < y1 && h > 0 && h < top);
  }
  return near;
}

// A train's closed wagon and its open one, as in Train.mc: from west to east, then how high.
const TRAIN_HALF = 0.44, wagonsOf = (nose: number) => [[nose - 2, nose, 1], [nose - 4, nose - 2, 0.3]] as const;

// How far along a ray it first meets a box on the floor.
function meetsBox(west: number, south: number, east: number, north: number, high: number, eye: Eye, u: number, v: number): number {
  let near = 0.05, far = Infinity;
  for (const [from, by, low, top] of [[eye.x, eye.sin + u * eye.cos, west, east], [eye.y, eye.cos - u * eye.sin, south, north], [eye.z, -v, 0, high]] as const) {
    if (Math.abs(by) < 1e-9 && (from < low || from > top)) return Infinity;
    const ends = [(low - from) / by, (top - from) / by];
    near = Math.max(near, Math.min(...ends));
    far = Math.min(far, Math.max(...ends));
  }
  return near < far ? near : Infinity;
}

interface Truth { near: Float32Array; pond: Float32Array; pit: Uint8Array }
interface View { level: string; at: string; seed: number; wrong: number; pairs: Record<string, number> }

function open(level: string) {
  const { session } = play(prg!), { sim } = session;
  session.run("wait 1s");
  begin(session, level);
  session.run("wait 4s");
  const sees = resolvePath(sim, "view.world.level.sees") as (number[] | null)[], cells = resolvePath(sim, "view.world.level.cells") as number[];
  const lay = resolvePath(sim, "view.world.level.lay") as number[], ramp = resolvePath(sim, "view.world.level.ramp") as number[];
  const tall = resolvePath(sim, "view.world.level.tall") === true, raised = (resolvePath(sim, "view.world.level.raised") as MFloat).v;
  const tips = (resolvePath(sim, "view.world.level.tips") as Value[]).length > 0, wire = (resolvePath(sim, "view.world.level.wire") as Value[]).map((v) => (v instanceof MFloat ? v.v : Number(v)));
  // A view tips in a level made for it, and from a wire.
  const tipsAt = (x: number, y: number) => tips || (wire.length > 0 && x >= Math.min(wire[0]!, wire[2]!) && x <= Math.max(wire[0]!, wire[2]!) + 1 && y >= Math.min(wire[1]!, wire[3]!) && y <= Math.max(wire[1]!, wire[3]!) + 1);
  const track = resolvePath(sim, "view.world.level.track") as number[];
  const row = (i: number) => Math.floor(i / WIDE) % HIGH;
  const squares = sees.flatMap((seen, i) => (seen ? [i] : []));
  const many = Object.fromEntries(["monsters", "barrels", "items", "doors"].map((kind) => [kind, (resolvePath(sim, `view.world.${kind}`) as Value[]).length]));
  const put = (path: string, value: number) => setPath(sim, `view.world.${path}`, value.toFixed(4));

  // Holds the camera, and scatters everything over the squares near it by chance, the same for the same seed.
  function hold(at: string, seed: number) {
    let dice = seed * 7919 + 17;
    const chance = () => (dice = (dice * 1103515245 + 12345) & 0x7fffffff) / 0x7fffffff;
    const [x, y] = at.split(" ").map(Number) as [number, number], here = Math.floor(y) * WIDE + Math.floor(x);
    const near = squares.filter((i) => i !== here && cells[i] !== PIT && !(cells[i]! < 0) && (sees[here]![i >> 5]! >> (i & 31)) & 1 && Math.hypot((i % WIDE) + 0.5 - x, row(i) + 0.5 - (y % HIGH)) < 6.5);
    if (track.length) {
      if (Math.floor(y) !== track[0]) session.run(`set view.world.level.train.nose ${(track[1]! + 4.35 + chance() * (track[2]! - track[1]! - 3.7)).toFixed(3)}`);
      const nose = (resolvePath(sim, "view.world.level.train.nose") as MFloat).v, clear = near.filter((i) => row(i) !== track[0] || (i % WIDE) - 0.3 > nose || (i % WIDE) + 1.3 < nose - 4);
      near.splice(0, near.length, ...clear);
    }
    // The game counts the steps of a hall to its floor alone, and the squares seen from their upper half to the gallery too.
    const onFloor = (i: number) => (cells[i % CELLS] === RAMP ? i % CELLS : i);
    const cell = () => onFloor(near[Math.floor(chance() * near.length)] ?? here);
    session.run(`call view.hold ${at} ${OPEN[seed % OPEN.length]!.toFixed(1)}; call view.hang 0.0 2.0 false; call view.hang 0.0 2.0 true; call view.loose 1.0 false; call view.loose 1.0 true`);
    session.run(`call view.lean ${(tipsAt(x, y) ? TIPS[Math.floor(seed / 5) % TIPS.length]! : 0).toFixed(3)}`);
    const place = (thing: string, i: number, off: number, height: "z" | "height", up: number) => {
      const px = (i % WIDE) + 0.5 + (chance() - 0.5) * off, py = row(i) + 0.5 + (chance() - 0.5) * off;
      put(`${thing}.x`, px);
      put(`${thing}.y`, py);
      const stands = cells[i % CELLS] === RAMP ? ((py - ramp[1]!) * raised) / (ramp[3]! - ramp[1]!) : (tall ? i >= CELLS : lay[i]! & RAISED_BIT) ? raised : 0;
      put(`${thing}.${height}`, stands + up);
      return i;
    };
    for (let i = 0; i < many.monsters!; i++) place(`monsters[${i}]`, cell(), 0.5, "z", 0);
    for (let i = 0; i < many.barrels!; i++) setPath(sim, `view.world.barrels[${i}].cell`, String(place(`barrels[${i}]`, cell(), 0, "z", 0)));
    for (let i = 0; i < many.items!; i++) setPath(sim, `view.world.items[${i}].cell`, String(place(`items[${i}]`, cell(), 0, "z", 0)));
    place("shots[0]", cell(), 0.8, "z", 0.6);
    place("shots[1]", cell(), 0.8, "z", 0.6);
    place("flying[0]", cell(), 0.8, "z", 0.5);
    place("blasts[0]", cell(), 0.8, "height", 0.5);
    // It notes where what never moves is only once a square.
    setPath(sim, "view.mCast.mHere", "-1");
    session.run("frames 1");
    if (sim.crash) throw new Error(JSON.stringify(sim.crash));
  }
  return { session, squares, hold, cells };
}

// The steps in the place of a ramp, in a level that has them.
function flightOf(sim: Simulator): Flight | null {
  if (resolvePath(sim, "view.world.level.cellar") !== true && resolvePath(sim, "view.world.level.tall") !== true) return null;
  const [west, foot, east, head] = resolvePath(sim, "view.world.level.ramp") as [number, number, number, number];
  return { west, east, foot, head, high: (resolvePath(sim, "view.world.level.raised") as MFloat).v };
}

// Keeps, for each pixel, how far off what is painted there is, how near the nearest thing painted there was, and which they were.
class Depths {
  private shown = new Float32Array();
  private least = new Float32Array();
  private shownBy = new Uint8Array();
  private leastBy = new Uint8Array();
  private names: string[] = [];
  private canvas: Canvas | null = null;

  constructor(private sim: Simulator) {}

  begin(canvas: Canvas) {
    if (canvas !== this.sim.screen) return;
    const size = canvas.w * canvas.h;
    canvas.owner = new Uint32Array(size);
    canvas.paints = new Uint16Array(size);
    canvas.drawNo = 1;
    this.canvas = canvas;
    this.names = ["nothing"];
    this.shown = new Float32Array(size).fill(Infinity);
    this.least = new Float32Array(size).fill(Infinity);
    this.shownBy = new Uint8Array(size);
    this.leastBy = new Uint8Array(size);
  }

  finish() {}

  draw(canvas: Canvas) {
    if (canvas !== this.canvas) return;
    const no = canvas.drawNo++, surface = this.surface();
    if (!surface) {
      // The black of a pit hides what was mirrored there.
      if (this.sim.vm.frames[this.sim.vm.frames.length - 1]!.fn.name.includes("chasm")) canvas.owner!.forEach((by, i) => {
        if (by !== no) return;
        this.shown[i] = Infinity;
        this.shownBy[i] = 0;
      });
      return;
    }
    const flipped = (resolvePath(this.sim, "view.walls.flip") as MFloat).v < 0, [name, depth] = flipped ? [`${surface[0]} upside down`, surface[1]] as const : surface;
    const mirrored = name.endsWith("upside down"), { shown, least, shownBy, leastBy } = this, owner = canvas.owner!;
    let which = this.names.indexOf(name);
    if (which < 0) which = this.names.push(name) - 1;
    const middle = canvas.w / 2, horizon = (resolvePath(this.sim, "view.walls.horizon") as MFloat).v;
    for (let y = 0; y < canvas.h; y += EVERY_PIXELS) for (let x = 0, i = y * canvas.w; x < canvas.w; x += EVERY_PIXELS, i += EVERY_PIXELS) {
      if (owner[i] !== no) continue;
      const z = depth((x + 0.5 - middle) / middle, (y + 0.5 - horizon) / middle);
      shown[i] = z;
      shownBy[i] = which;
      if (!mirrored && z <= least[i]!) {
        least[i] = z;
        leastBy[i] = which;
      }
    }
  }

  // What the call that is drawing now draws, and how far off it is at a place on the screen, in halves of the screen from its middle.
  private surface(): [string, (u: number, v: number) => number] | null {
    const { vm, prg } = this.sim, frame = vm.frames[vm.frames.length - 1]!, scope = new Map<string, Value>([["self", frame.locals[0] ?? null]]);
    for (const l of prg.locals) if (l.start <= frame.pc && frame.pc <= l.end) scope.set(l.name, frame.locals[l.slot] ?? null);
    const number = (path: string) => {
      // The app's view, though what draws may have a `view` of its own.
      const v = path.startsWith("view.") ? resolvePath(this.sim, path) : resolvePath(this.sim, path, scope);
      return v instanceof MFloat ? v.v : Number(v);
    };
    const eye = { x: number("view.world.x"), y: number("view.world.y"), z: number("view.world.z") + 0.64, sin: Math.sin(number("view.world.heading")), cos: Math.cos(number("view.world.heading")) };
    const callers = (name: string) => {
      const caller = vm.frames[vm.frames.length - 2]!, local = prg.locals.find((l) => l.name === name && l.start <= caller.pc && caller.pc <= l.end)!;
      return caller.locals[local.slot];
    };
    const fn = frame.fn.name.replace(/^<.*<>|>$/g, ""), of = frame.fn.owner?.name ?? "";
    if (of === "Stairs") {
      const flight = flightOf(this.sim)!;
      if (fn === "post") return ["the rail", () => number("z")];
      if (fn === "rail") return ["the rail", (u) => Math.max(0, (flight.east - eye.x) / (eye.sin + u * eye.cos))];
      const i = scope.has("i") ? number("i") : Number(callers("i")), front = flight.foot + ((i + 0.5) * (flight.head - flight.foot)) / STEPS;
      return ["the steps", (u, v) => {
        const z = meets(flight, eye, u, v, fn === "far" ? i - 1 : i, i + 1);
        return z < Infinity ? z : Math.max(0, (front - eye.y) / (eye.cos - u * eye.sin));
      }];
    }
    if (of === "Train") {
      const [west, east, high] = wagonsOf(number("view.world.level.train.nose"))[1], middle = number("view.world.level.train.row") + 0.5;
      // Its edges are lines two pixels wide.
      return ["the open wagon", (u, v) => [0, 1, -1, 2, -2].reduce((z, off) => Math.min(z, z < Infinity ? z : meetsBox(west, middle - TRAIN_HALF, east, middle + TRAIN_HALF, high, eye, u + off / 227, v + Math.abs(off) / 227), z < Infinity ? z : meetsBox(west, middle - TRAIN_HALF, east, middle + TRAIN_HALF, high, eye, u, v + off / 227)), Infinity)];
    }
    if (of === "Sky" || fn === "far") return ["the sky", () => Infinity];
    if (of === "Strips" && fn === "lay") {
      const up = resolvePath(this.sim, "self.mUp", scope) === true, drop = number("drop");
      if (resolvePath(this.sim, "self.inWater", scope) === true) return ["a ceiling upside down", (_, v) => (v > 0 ? drop / v : Infinity)];
      const name = up ? "a ceiling" : Math.abs(eye.z - drop - number("view.world.level.raised")) < 0.01 ? "the raised floor" : "the low floor";
      return [name, (_, v) => (up ? (v < 0 ? drop / -v : Infinity) : v > 0 ? drop / v : Infinity)];
    }
    if (of === "Deck" && fn === "beyond") {
      const glass = (u: number) => { const z = (number("self.mAt") - eye.y) / (eye.cos - u * eye.sin); return z > 0 ? z : Infinity; };
      return ["the window", (u, v) => (v > 0 && v < (2 * FLOOR_FOG) / this.canvas!.h ? Math.min(eye.z / v, glass(u)) : glass(u))];
    }
    if (of === "Sunside") {
      if (fn === "beyond") return ["the sky", () => Infinity];
      if (fn === "lie") return ["the low floor", (_, v) => (v > 0 ? eye.z / v : Infinity)];
      // A sail, by the line that it stands on.
      if (fn === "show") {
        const ahead = number("ahead"), aside = number("aside"), deeper = number("deeper"), over = number("over");
        return ["a thing", (u) => { const at = (u * ahead - aside) / (over - u * deeper || 1e-9); return ahead + deeper * Math.min(1, Math.max(-1, at)); }];
      }
      return null;
    }
    if (of === "Hall" && fn === "plain") return ["a ceiling", (_, v) => (v < 0 ? (number("view.world.level.raised") - eye.z) / -v : Infinity)];
    if (fn === "lean" || fn === "between") {
      const foot = (resolvePath(this.sim, "view.world.level.ramp") as number[])[1]!, rise = number("view.world.level.rise");
      return ["the ramp", (u, v) => { const z = (eye.z - (eye.y - foot) * rise) / (v + rise * (eye.cos - u * eye.sin)); return z > 0 ? z : Infinity; }];
    }
    if (of === "Walls" && fn === "rails") {
      const left = number("left"), right = number("right"), near = 1 / number("za"), far = 1 / number("zb"), half = this.canvas!.w / 2;
      return ["a wall", (u) => 1 / (near + (far - near) * Math.min(1, Math.max(0, ((u + 1) * half - left) / (right - left))))];
    }
    if (of === "Walls") {
      const x0 = number("x0"), z0 = number("z0"), ax = number("ax"), az = number("az"), { fn: caller } = vm.frames[vm.frames.length - 2]!;
      const name = fn === "face" && caller.name.endsWith("leaf>") ? "a door" : "a wall";
      return [name, (u) => z0 + az * Math.min(1, Math.max(0, (u * z0 - x0) / (ax - u * az || 1e-9)))];
    }
    if (of === "Cast" && fn === "shade") {
      const drop = eye.z - number("foot");
      return ["a shade", (_, v) => (v > 0 ? drop / v : Infinity)];
    }
    if (of === "Cast" && fn === "steam") {
      const ahead = (number("it.x") - eye.x) * eye.sin + (number("it.y") - eye.y) * eye.cos;
      return ["a thing", () => ahead];
    }
    if (of === "Cast" && fn === "blades") {
      const ahead = (callers("ahead") as MFloat).v;
      return ["a thing", () => ahead];
    }
    if (of === "Cast") {
      const ahead = (number("x") - eye.x) * eye.sin + (number("y") - eye.y) * eye.cos;
      return ["a thing", () => ahead];
    }
    return null;
  }

  count(mark = false): { wrong: number; pairs: Record<string, number> } {
    const pairs: Record<string, number> = {}, { w, h } = this.canvas!, { near: truth, pond, pit } = this.truth();
    // The plan of the floor is made of whole pixels, so a bank is a little out on the screen.
    const beside = (i: number, fits: (mirrored: number) => boolean) => {
      for (let y = -EDGE_SAMPLES; y <= EDGE_SAMPLES; y++) for (let x = -EDGE_SAMPLES; x <= EDGE_SAMPLES; x++) if (fits(pond[i + (y * w + x) * EVERY_PIXELS]!)) return true;
      return false;
    };
    let wrong = 0;
    for (let y = 0; y < h; y += EVERY_PIXELS) for (let x = 0; x < w; x += EVERY_PIXELS) {
      if ((x + 0.5 - w / 2) ** 2 + (y + 0.5 - h / 2) ** 2 > (w / 2 - 1) ** 2) continue;
      const i = y * w + x, over = this.names[this.shownBy[i]!]!, under = this.names[this.leastBy[i]!]!;
      const slack = (near: number) => (over === "a thing" || under === "a thing" ? THING_SLACK : SURFACE_SLACK) + near * SLACK_PART;
      let why = "";
      if (over.endsWith("upside down")) {
        const z = this.shown[i]!;
        if (!beside(i, (p) => !Number.isNaN(p))) why = `${over} out of the water`;
        else if (!beside(i, (p) => Number.isNaN(p) || (z < p + slack(p) && (z > p - slack(z) || over.startsWith("a thing"))))) why = `${over} where something else is mirrored`;
      } else if (!Number.isNaN(pond[i]!) && (over === "the sky" || over === "nothing")) {
        if (!beside(i, (p) => !(p < Infinity))) why = "nothing where something is mirrored";
      } else if (this.shown[i]! > this.least[i]! + slack(this.least[i]!)) why = `${over} over ${under}`;
      else if (this.shown[i]! > truth[i]! + slack(truth[i]!)) why = `${over} where something near is missing`;
      if (over === "the low floor" && pit[i] && Array.from({ length: (2 * EDGE_SAMPLES + 1) ** 2 }, (_, n) => pit[i + ((Math.floor(n / (2 * EDGE_SAMPLES + 1)) - EDGE_SAMPLES) * w + (n % (2 * EDGE_SAMPLES + 1)) - EDGE_SAMPLES) * EVERY_PIXELS]).every(Boolean)) why = "the low floor over a pit";
      if (!why) continue;
      wrong++;
      if (mark) for (const at of [i, i + 1, i + w, i + w + 1]) this.canvas!.px[at] = MARK;
      pairs[why] = (pairs[why] ?? 0) + 1;
    }
    return { wrong, pairs };
  }

  // How far off the level's own walls, floors and ramp are, by a ray for each pixel. The edges of walls are left out, as their pictures have rounded ones.
  // `pond` is how far off what the water there mirrors is, or not a number where there is no water in sight.
  private truth(): Truth {
    const { sim } = this, { w, h } = this.canvas!, out = new Float32Array(w * h).fill(Infinity), pond = new Float32Array(w * h).fill(NaN), pit = new Uint8Array(w * h);
    const horizon = (resolvePath(sim, "view.walls.horizon") as MFloat).v;
    const at = (path: string) => { const v = resolvePath(sim, `view.world.${path}`); return v instanceof MFloat ? v.v : Number(v); };
    const list = (path: string) => resolvePath(sim, path) as number[], cells = list("view.world.level.cells"), lay = list("view.world.level.lay"), ramp = list("view.world.level.ramp");
    const tallness = (resolvePath(sim, "$.TALLNESS") as Value[]).map((v) => (v as MFloat).v);
    const ex = at("x"), ey = at("y"), ez = at("z") + 0.64, sin = Math.sin(at("heading")), cos = Math.cos(at("heading"));
    const open = list("$.OPEN_PARTS"), parts = list("view.world.level.parts"), flight = flightOf(sim), eye = { x: ex, y: ey, z: ez, sin, cos };
    const walls = list("view.world.level.walls").map((f) => {
      const side = (f >> 10) & 3, long = (f >> 12) & 3, [ax, ay] = (long ? ALONG[side]!.map((by) => by * long) : ALONG_CUTS[side]!) as [number, number], loft = f >> 27, base = (loft > 0 ? (f >> 24) & 7 : f >> 24) / 2;
      return { x: f & 31, y: (f >> 5) & 31, ax, ay, base, top: base + tallness[parts[(f >> 14) & 31]!]! + (loft > 0 ? tallness[parts[list("view.world.level.lofts")[loft - 1]!]!]! : 0), part: parts[(f >> 14) & 31]! };
    }).filter((f) => !open.includes(f.part));
    const lows = resolvePath(sim, "view.world.level.lows") as number[][];
    const roof = (resolvePath(sim, "view.world.level.roof") as MFloat).v, fires = resolvePath(sim, "view.world.level.flames") as number[][];
    const raised = at("level.raised"), tall = resolvePath(sim, "view.world.level.tall") === true;
    const isRaised = tall ? (cell: number) => cells[cell + CELLS]! > 0 && cells[cell + CELLS] !== AIR : (cell: number) => (lay[cell]! & RAISED_BIT) !== 0;
    const ice = resolvePath(sim, "view.world.level.polished") === true ? list("view.world.level.pool") : null;
    const isWater = (cell: number) => ice ? cells[cell]! > 0 && cell % WIDE >= ice[0]! && cell % WIDE < ice[2]! && Math.floor(cell / WIDE) >= ice[1]! && Math.floor(cell / WIDE) < ice[3]! : flight !== null && cells[cell] === CRATE && !fires.some(([x, y]) => y! * WIDE + x! === cell);
    const track = list("view.world.level.track"), wagons = track.length ? wagonsOf(at("level.train.nose")) : [], middle = wagons.length ? at("level.train.row") + 0.5 : 0;
    const rise = ramp.length ? raised / (ramp[3]! - ramp[1]!) : 0;
    for (let x = 0; x < w; x += EVERY_PIXELS) {
      const u = (x + 0.5 - w / 2) / (w / 2), dx = sin + u * cos, dy = cos - u * sin;
      const walled = walls.flatMap((f) => {
        const det = f.ax * dy - f.ay * dx, px = f.x - ex, py = f.y - ey;
        const z = (f.ax * py - f.ay * px) / det, t = (dx * py - dy * px) / det;
        return z > 0.1 && t >= 0 && t <= 1 ? [{ z, t, base: f.base, top: f.top }] : [];
      }).sort((a, b) => a.z - b.z), hits = walled.filter(({ t }) => t > 0.03 && t < 0.97);
      for (let y = 0; y < h; y += EVERY_PIXELS) {
        const v = (y + 0.5 - horizon) / (h / 2);
        // Outside, where no walls end it, a line goes on past the map's own edge.
        const cell = (z: number) => { const x = Math.floor(ex + dx * z); return x < 0 || x >= WIDE ? -1 : Math.floor(ey + dy * z) * WIDE + x; };
        let near = hits.find((f) => ez - v * f.z > f.base + 0.04 && ez - v * f.z < f.top - 0.12)?.z ?? Infinity;
        if (v > 0) {
          const low = ez / v, high = (ez - raised) / v;
          // A train's rails go on over a pit.
          if (low < near && cells[cell(low)] === PIT) pit[y * w + x] = Math.floor(ey + dy * low) === track[0] ? 0 : 1;
          else if (low < near && (cells[cell(low)] ?? 0) !== 0 && !inCut(cells[cell(low)]!, ex + dx * low, ey + dy * low)) near = low;
          if (lay.length && high > 0 && high < near && isRaised(cell(high))) {
            near = high;
            pit[y * w + x] = 0;
          }
        } else if (tall && ez < raised) {
          const over = (raised - ez) / -v, square = cell(over);
          if (over < near && cells[square]! > 0 && (lay[square]! & (SKY_BIT | RAISED_BIT)) !== SKY_BIT) near = over;
        } else if (lows.length && ez < WALL) {
          const over = (WALL - ez) / -v, px = ex + dx * over, py = ey + dy * over;
          if (over < near && (cells[cell(over)] ?? 0) !== 0 && lows.some(([west, south, east, north]) => px >= west! && py >= south! && px < east! && py < north!)) near = over;
        }
        for (const [west, east, high] of wagons) {
          const met = meetsBox(west, middle - TRAIN_HALF + 0.02, east, middle + TRAIN_HALF - 0.02, high - 0.06, eye, u, v);
          if (met < near && ez - v * met > 0.1) near = met;
        }
        if (flight) near = Math.min(near, meets(flight, eye, u, v));
        else if (rise) {
          const z = (ez - (ey - ramp[1]!) * rise) / (v + rise * dy);
          if (z > 0.1 && z < near && cells[cell(z)] === RAMP) near = z;
        }
        out[y * w + x] = near;
        if (v > 0 && near === ez / v && isWater(cell(near))) {
          const up = (f: { z: number }) => v * f.z - ez;
          const met = walled.find((f) => up(f) > f.base && up(f) < f.top);
          pond[y * w + x] = met && up(met) < roof ? met.z : (ez + roof) / v;
        }
      }
    }
    return { near: out, pond, pit };
  }
}

if (job === undefined) {
  const jobs = levels.split(",").flatMap((level) => Array.from({ length: WORKERS }, (_, w) => `${level},${w}`));
  const views: View[] = [];
  const next = async () => {
    for (let task = jobs.shift(); task; task = jobs.shift()) {
      const child = Bun.spawn(["bun", import.meta.path, prg!, levels, folder, task], { stderr: "inherit" });
      views.push(...await new Response(child.stdout).json() as View[]);
      if (await child.exited) throw new Error(`the check of ${task} failed`);
    }
  };
  await Promise.all(Array.from({ length: WORKERS }, next));
  let failed = false;
  for (const level of levels.split(",")) {
    const mine = views.filter((v) => v.level === level).sort((a, b) => b.wrong - a.wrong);
    const pairs = new Map<string, number>(), wrong = mine.reduce((sum, v) => sum + v.wrong, 0), pixels = mine.length * Math.PI * (233 / EVERY_PIXELS) ** 2;
    for (const v of mine) for (const [k, n] of Object.entries(v.pairs)) pairs.set(k, (pairs.get(k) ?? 0) + n);
    console.log(`level ${level}: ${mine.length} views, ${wrong} wrong pixels, ${((wrong / pixels) * 100).toFixed(3)}%, in ${mine.filter((v) => v.wrong > 0).length} views`);
    for (const [k, n] of [...pairs].sort((a, b) => b[1] - a[1]).slice(0, 8)) console.log(`  ${n} ${k}`);
    console.log(`  worst: ${mine.slice(0, WORST).map((v) => `${v.at} (${v.wrong})`).join(", ")}`);
    if (folder) {
      const { hold, session } = open(level), check = new Depths(session.sim), name = (i: number) => `${folder}/worst-${level}-${String(i).padStart(2, "0")}`;
      session.sim.overdraw = check as unknown as Overdraw;
      mine.slice(0, WORST).forEach((v, i) => {
        hold(v.at, v.seed);
        session.run(`shot ${name(i)}.png`);
        check.count(true);
        session.run(`shot ${name(i)}-marked.png`);
      });
    }
    failed ||= wrong / pixels > MOST_WRONG_PART;
  }
  if (failed) throw new Error("far things are drawn over near ones");
} else {
  const [level, worker] = job.split(",") as [string, string], { hold, squares, session, cells } = open(level);
  const check = new Depths(session.sim), out: View[] = [];
  session.sim.overdraw = check as unknown as Overdraw;
  for (let i = Number(worker); i < squares.length; i += WORKERS) for (const [sx, sy] of spotsIn(cells[squares[i]!]!)) for (let h = 0; h < HEADINGS; h++) {
    // A rider keeps to the middle of the wire, which runs from west to east.
    const at = `${(squares[i]! % WIDE) + sx} ${Math.floor(squares[i]! / WIDE) + (cells[squares[i]!] === PIT ? 0.5 : sy)} ${(h * 360) / HEADINGS + 4}`, seed = i * 100 + h;
    hold(at, seed);
    const { wrong, pairs } = check.count();
    out.push({ level, at, seed, wrong, pairs });
  }
  console.log(JSON.stringify(out));
}
