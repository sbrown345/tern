import { resolvePath } from "../../../src/sim/debug.ts";
import { begin, play } from "../../kitbash/state.ts";
import { LEVELS } from "./levels.ts";

// bun demos/tern/bench/onward.ts Tern.prg
// Goes from each level of the story to the next and into the end's film, as one game. Fails on a crash, or if anything of a level that was left can't be freed.

const OVER_CLEAR = 2;
const SETTLES = 9;
const [prg] = process.argv.slice(2);
if (!prg) throw new Error("bun demos/tern/bench/onward.ts Tern.prg");
const { session } = play(prg);
const { sim } = session;
const kb = (bytes: number) => Math.round(bytes / 1024);
const run = (steps: string) => {
  session.run(steps);
  if (sim.crash) throw new Error(JSON.stringify(sim.crash).slice(0, 900));
};
begin(session, 0);
let most = 0;
for (let film = false; !film; ) {
  const level = Number(resolvePath(sim, "view.number"));
  run(`wait ${SETTLES}s`);
  const used = sim.memoryUsed();
  most = Math.max(most, used);
  console.log(`${LEVELS[level]}: ${kb(used)} KB of ${kb(sim.memoryLimit())}, ${kb(sim.leakedHeap)} KB lost`);
  if (sim.leakedHeap > 0) throw new Error(`${LEVELS[level]}: ${sim.leakedHeap} bytes that nothing can free`);
  run(`set view.world.over ${OVER_CLEAR}`);
  for (let i = 0; i < 100 && !film && Number(resolvePath(sim, "view.number")) === level; i++) {
    run("wait 100ms");
    film = resolvePath(sim, "view.finale") !== null;
  }
  while (!film && resolvePath(sim, "view.walls") === null) run("wait 100ms");
}
run("wait 60s");
console.log(`the end, with ${kb(sim.memoryUsed())} KB. At most ${kb(most)} KB in play`);
