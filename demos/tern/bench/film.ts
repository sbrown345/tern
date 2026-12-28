import { resolvePath } from "../../../src/sim/debug.ts";
import type { Canvas } from "../../../src/sim/raster.ts";
import { begin, play } from "../../kitbash/state.ts";

// bun demos/tern/bench/film.ts Tern.prg   the film at the end, started from a debug build's pause menu: how long its frames take, and that no picture is late, that it leaves room in the graphics pool, and that it plays to its end when the watch refuses it memory
const ROW_FILM = 15, FINALE_ENDS_MS = 54600, MOST_LOCKED = 0.85, WORST_FLIGHT_MS = 60;
const FIRST_TERN = 2, TERN_POSES = 30, THROWN_MS = 10600, POSE_MS = 440;
const PARTS: [string, number][] = [["capsule", 0], ["window", 8800], ["away", 10600], ["turn", 24000], ["ship", 28500], ["lamps", 37500], ["frost", 44500], ["", FINALE_ENDS_MS]];
// Of the times that the film asks for memory, which the watch refuses.
const REFUSES: Record<string, (ask: number, ms: number) => boolean> = {
  "gives all": () => false,
  "refuses every third": (ask) => ask % 3 === 0,
  "refuses seven of ten": (ask) => ask % 10 < 7,
  "refuses all": () => true,
  "refuses all in flight": (_, ms) => ms > 12000,
};
const how = process.argv[3];
if (how === undefined) {
  const runs = Object.keys(REFUSES).map((name) => Bun.spawn([process.execPath, import.meta.path, process.argv[2]!, name], { stdout: "inherit", stderr: "inherit" }));
  process.exit(Math.max(...(await Promise.all(runs.map((run) => run.exited)))));
}

const { session, number } = play(process.argv[2]!, 7), { sim } = session;
const at = (path: string) => resolvePath(sim, path);
begin(session, 0);
session.run("call view.pause; wait 200ms; call view.menu.debug; wait 100ms");
session.run(`set view.menu.pick ${(at("view.menu.mRows") as number[]).indexOf(ROW_FILM)}; press start`);
const ms = () => (at("view.finale") === null ? -1 : number("view.finale.ms"));
let asks = 0, refused = 0, late = 0, unheld = 0, locked = 0, last = sim.clock;
const refuses = () => {
  const no = ms() >= 0 && REFUSES[how]!(++asks, ms());
  if (no) refused++;
  return no;
};
const charge = sim.chargeGraphicsPool.bind(sim), against = sim.lockedAgainst.bind(sim);
sim.chargeGraphicsPool = (bitmap, bytes) => !refuses() && charge(bitmap, bytes);
sim.lockedAgainst = (image: Canvas, bytes: number) => against(image, bytes) ?? (ms() >= 0 && !sim.decodedImages.has(image) && refuses() ? 0 : undefined);
const drawn = sim.chargeImageDraw.bind(sim);
sim.chargeImageDraw = (image, bytes, screen) => {
  if (screen && ms() >= 0 && !sim.decodedImages.has(image)) unheld++;
  drawn(image, bytes, screen);
};
const frames: { ms: number; took: number }[] = [];
sim.onFrame = () => {
  const now = ms();
  if (now >= 0 && now < FINALE_ENDS_MS) {
    frames.push({ ms: now, took: (sim.clock - last) / 1000 });
    locked = Math.max(locked, sim.lockedGraphics());
    const since = (now - THROWN_MS) / POSE_MS, pose = since < 0 ? 0 : Math.floor((since * since) / (since + 1.2));
    if (now > THROWN_MS && pose < TERN_POSES && at(`view.finale.mReel.mHas[${FIRST_TERN + pose}]`) === null) late++;
  }
  last = sim.clock;
};
for (let i = 0; i < 90 && !sim.crash && !(ms() >= FINALE_ENDS_MS); i++) session.run("wait 1s");

const said = [`${how}: ${refused} of ${asks} refused, ${late} frames without their picture, ${(locked / 2 ** 20).toFixed(2)} MB held`];
const wrong: string[] = [];
if (sim.crash) wrong.push(`crash ${JSON.stringify(sim.crash).slice(0, 300)}`);
else if (ms() < FINALE_ENDS_MS) wrong.push(`never ended, at ${ms()}`);
if (unheld) wrong.push(`${unheld} pictures drawn that the app doesn't hold`);
if (locked > MOST_LOCKED * sim.profile.graphicsPool) wrong.push("holds more than 85% of the pool");
for (let i = 0; how === "gives all" && i + 1 < PARTS.length; i++) {
  const [name, from] = PARTS[i]!, took = frames.filter((f) => f.ms >= from && f.ms < PARTS[i + 1]![1]).map((f) => f.took).sort((a, b) => a - b);
  const worst = took.at(-1)!;
  said.push(`  ${name.padEnd(8)}${took.length} frames, mean ${(took.reduce((a, b) => a + b, 0) / took.length).toFixed(1)}, p95 ${took[Math.floor(took.length * 0.95)]!.toFixed(1)}, worst ${worst.toFixed(1)} ms`);
  if (name === "away" && worst > WORST_FLIGHT_MS) wrong.push("a frame of the flight takes too long");
}
if (how === "gives all" && late) wrong.push("a picture came late");
console.log([...said, ...wrong.map((w) => `  WRONG: ${w}`)].join("\n"));
process.exit(wrong.length ? 1 : 0);
