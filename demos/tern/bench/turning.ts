import { readFileSync } from "node:fs";
import { join } from "node:path";
import { resolvePath, setPath } from "../../../src/sim/debug.ts";
import { valueToJson } from "../../../src/sim/sim.ts";
import { begin, play } from "../../kitbash/state.ts";
import { LEVELS } from "./levels.ts";

// bun demos/tern/bench/turning.ts Tern.prg [level]   turns on the spot beside every thing that sticks out of a wall, and fails if one changes its shape
const DISTANCES = [0.3, 0.5, 0.9], TURNS = [-45, -30, -15, 15, 30, 45], ALONG = 24, UP = 24, LOWEST = 0.35, HIGHEST = 0.9, DARK = 12, LEAST_SEEN = 40, MOST_OFF = 0.75, AT_ONCE = 6, RAISED = 1 << 24;

const [prg, only] = process.argv.slice(2);
if (!prg) throw new Error("bun demos/tern/bench/turning.ts Tern.prg [level]");
const baked = readFileSync(join(import.meta.dir, "../source/Baked.mc"), "utf8");
const sticksOut: number[] = JSON.parse(/STICKS_OUT = (\[[^\]]*\])/.exec(baked)![1]!);

if (only) process.exit(check(only) ? 0 : 1);
const waiting = LEVELS.filter((l) => l !== "workshop" && l !== "trial");
let failed = false;
await Promise.all(Array.from({ length: AT_ONCE }, async () => {
  for (let next = waiting.shift(); next; next = waiting.shift()) failed = (await Bun.spawn(["bun", import.meta.path, prg, next], { stdout: "inherit", stderr: "inherit" }).exited) !== 0 || failed;
}));
process.exit(failed ? 1 : 0);

function check(level: string): boolean {
  const { session, number } = play(prg!, 3), { sim } = session;
  begin(session, LEVELS.indexOf(level));
  const numbers = (path: string) => valueToJson(resolvePath(sim, path)) as number[];
  const parts = numbers("view.walls.level.parts");
  const beside = numbers("view.walls.level.walls").filter((f) => sticksOut.includes(parts[f >> 14 & 31]!) && (f >> 12 & 3) === 1);
  if (!beside.length) return true;
  session.run("wait 8s; call view.skip; wait 1s");
  setPath(sim, "view.safe", "true");
  setPath(sim, "view.frozen", "true");
  let right = true;
  for (const f of beside) {
    const run = f >> 10 & 3, along = [[1, 0], [-1, 0], [0, -1], [0, 1]][run]!, into = [[0, 1], [0, -1], [1, 0], [-1, 0]][run]!, facing = [0, 180, 90, 270][run]!, raised = f >= RAISED ? (f >> 24 & 7) / 2 : 0;
    const middle = [(f & 31) + along[0]! / 2, (f >> 5 & 31) + along[1]! / 2];
    // The colours of a grid of places on the wall, and what the view took.
    const look = (away: number, turn: number) => {
      session.run(`call view.hold ${(middle[0]! - into[0]! * away).toFixed(3)} ${(middle[1]! - into[1]! * away).toFixed(3)} ${(facing + turn + 360) % 360}.0 0.0; frames 3`);
      if (sim.crash) throw new Error(JSON.stringify(sim.crash).slice(0, 400));
      const { px, w } = sim.screen, focal = number("view.walls.focal"), horizon = number("view.walls.horizon"), eye = number("view.walls.eye"), t = turn * Math.PI / 180, zoom = w / 2 / focal;
      const colours: (number[] | null)[] = [];
      for (let i = 0; i < ALONG; i++) for (let j = 0; j < UP; j++) {
        const u = (i + 0.5) / ALONG - 0.5, high = raised + LOWEST + (HIGHEST - LOWEST) * (j + 0.5) / UP;
        const across = u * Math.cos(t) - away * Math.sin(t), deep = u * Math.sin(t) + away * Math.cos(t);
        const x = Math.round((focal + focal * across / deep) * zoom), y = Math.round((horizon - (high - eye) * focal / deep) * zoom);
        const seen = deep > 0.05 && Math.hypot(x - w / 2, y - w / 2) < w / 2 - 4 && y < w * 0.58;
        const p = seen ? px[y * w + x]! : 0;
        colours.push(seen ? [p >> 16 & 255, p >> 8 & 255, p & 255] : null);
      }
      return { colours, ms: sim.frames.at(-1)!.us / 1000 };
    };
    for (const away of DISTANCES) {
      const ahead = look(away, 0), offs: string[] = [], took = [ahead.ms];
      if (ahead.colours.filter((c) => c && Math.max(...c) >= DARK).length < LEAST_SEEN) { console.log(`${level} ${middle} at ${away}: not in view`); continue; }
      for (const turn of TURNS) {
        const turned = look(away, turn);
        took.push(turned.ms);
        const both = turned.colours.flatMap((c, i) => { const a = ahead.colours[i]; return c && a ? [[c, a] as const] : []; });
        if (both.length < LEAST_SEEN) { offs.push("-"); continue; }
        // One less how well the two agree, as a turn changes how bright the lamps and the lantern make a wall, and in what colour.
        let shared = 0, now = 0, then = 0;
        for (const n of [0, 1, 2]) {
          const [c, a] = [0, 1].map((w) => both.reduce((sum, b) => sum + b[w]![n]!, 0) / both.length) as [number, number];
          for (const b of both) { shared += (b[0][n]! - c) * (b[1][n]! - a); now += (b[0][n]! - c) ** 2; then += (b[1][n]! - a) ** 2; }
        }
        const off = 1 - shared / Math.sqrt(now * then || 1);
        if (off > MOST_OFF) right = false;
        offs.push(off.toFixed(3) + (off > MOST_OFF ? "!" : ""));
      }
      console.log(`${level} ${middle} at ${away}: off by ${offs.join(" ")}, ${(took.reduce((a, b) => a + b, 0) / took.length).toFixed(1)} ms a frame, at most ${Math.max(...took).toFixed(1)}`);
    }
  }
  console.log(`${level}: ${right ? "right" : "WRONG: something changes its shape as the player turns"}`);
  return right;
}
