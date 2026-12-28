import { setPath, resolvePath } from "../../../src/sim/debug.ts";
import { MFloat } from "../../../src/vm/values.ts";
import { play } from "../../kitbash/state.ts";

// bun demos/tern/bench/walk.ts OLD.prg NEW.prg [levels, such as 0,1,2] [frames]
// Walks through both builds with the same time step for every frame, so that they go the same way: ahead with a slow turn, and another way once something is in front. Compares frame times and pixels.

const [old, now, levels = "0,1,2", frames = "400", job] = process.argv.slice(2);
if (!old || !now) throw new Error("bun demos/tern/bench/walk.ts OLD.prg NEW.prg [levels] [frames]");

if (job) {
  const { session } = play(job, 77), { sim } = session, out: [string, number, number, string][] = [];
  const number = (path: string) => {
    const value = resolvePath(sim, path), n = value instanceof MFloat ? value.v : Number(value);
    if (Number.isNaN(n)) throw new Error(`${path} is no number`);
    return n;
  };
  // The game's clock goes by frames, so that a faster build shows lamps and dust at the same moment.
  let shown = 0;
  sim.nowMs = () => 5000 + 50 * shown;
  sim.onFrame = () => { shown++; };
  session.run(`call view.begin ${levels} false`);
  while (resolvePath(sim, "view.walls") === null && !sim.crash) session.run("frames 1");
  shown = 100;
  session.run("frames 8; call view.skip; frames 40; call view.skip; frames 2");
  let x = 0, y = 0, heading = number("view.world.heading"), moves = 0;
  for (let i = 0; i < Number(frames) && !sim.crash; i++) {
    setPath(sim, "view.mLast", "-1000");
    if (resolvePath(sim, "view.world") === null) break;
    const [toX, toY] = [number("view.world.x"), number("view.world.y")];
    if (Math.hypot(toX - x, toY - y) < 0.03) heading += 1.9;
    else moves++;
    [x, y] = [toX, toY];
    heading = (heading + 0.03 * Math.sin(i / 9)) % (2 * Math.PI);
    setPath(sim, "view.world.heading", heading.toFixed(4));
    setPath(sim, "view.world.walk", "1.0");
    setPath(sim, "view.world.health", "100");
    const from = sim.frames.length;
    session.run("frames 1");
    const ms = sim.frames.slice(from).reduce((sum, f) => sum + f.us, 0) / 1000, { px, w } = sim.screen, round = new Uint32Array(px);
    for (let p = 0; p < round.length; p++) if ((p % w + 0.5 - w / 2) ** 2 + (Math.floor(p / w) + 0.5 - w / 2) ** 2 > (w / 2) ** 2) round[p] = 0;
    out.push([`${number("view.number")} ${number("view.world.x").toFixed(3)} ${number("view.world.y").toFixed(3)}`, ms, sim.frames.length - from, Bun.hash(round.buffer).toString()]);
  }
  console.log(JSON.stringify({ out, moves, crash: sim.crash ?? null }));
} else {
  await Promise.all(levels.split(",").map(async (level) => {
    const [a, b] = await Promise.all([old, now].map(async (prg) => JSON.parse(await new Response(Bun.spawn(["bun", import.meta.path, old, now, level, frames, prg], { stderr: "inherit" }).stdout).text())));
    const many = Math.min(a.out.length, b.out.length);
    let same = 0;
    while (same < many && a.out[same][0] === b.out[same][0]) same++;
    const part = (r: typeof a, p: number) => r.out.slice(0, same).map((f: number[]) => f[1]!).sort((x: number, y: number) => x - y)[Math.floor(p * (same - 1))].toFixed(1);
    const mean = (r: typeof a) => (r.out.slice(0, same).reduce((sum: number, f: number[]) => sum + f[1]!, 0) / same).toFixed(2);
    const wrong = a.out.slice(0, same).flatMap((f: string[], i: number) => (f[3] === b.out[i][3] ? [] : [i]));
    console.log(`level ${level}: ${same} of ${many} frames in step, ${a.moves} of them walking, mean ${mean(a)} to ${mean(b)}, p50 ${part(a, 0.5)} to ${part(b, 0.5)}, p95 ${part(a, 0.95)} to ${part(b, 0.95)}, max ${part(a, 1)} to ${part(b, 1)}, pictures that differ: ${wrong.length} ${wrong.slice(0, 5)}`, a.crash ?? "", b.crash ?? "");
  }));
}
