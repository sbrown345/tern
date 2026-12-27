import { writeFileSync } from "node:fs";
import { resolvePath } from "../../../src/sim/debug.ts";
import { play } from "../../kitbash/state.ts";
import { LEVELS } from "./levels.ts";
import { Player, routeOf } from "./route.ts";

// bun demos/tern/bench/whole.ts Tern.prg [steps.txt] [loud]
// Plays the story from the title to the end as one game, with whatever health and drums each level leaves the player. Writes the steps for `mj record`.

const FILM_S = 58;
const [prg, out, loud] = process.argv.slice(2);
if (!prg) throw new Error("bun demos/tern/bench/whole.ts Tern.prg [steps.txt] [loud]");
const { session, number } = play(prg);
const { sim } = session;
const steps: string[] = [];
let failed = "";
for (let level = 0, film = false; !film && !failed; level++) {
  const name = LEVELS[level]!;
  const player = new Player(session, level);
  if (level === 0) player.begin(loud === "loud");
  const since = sim.clock;
  try {
    player.play(routeOf(name));
    if (!player.won) failed = `${name}: did not reach the exit`;
  } catch (e) {
    failed = String(e);
  }
  if (sim.crash) failed = `${name}: ${JSON.stringify(sim.crash).slice(0, 600)}`;
  console.log(`${name}: ${((sim.clock - since) / 1e6).toFixed(0)} s, health ${resolvePath(sim, "view.world") === null ? "carried on" : number("view.world.health")}`);
  // The next level comes by itself, and after the last the film.
  while (!failed && !film && (number("view.number") === level || resolvePath(sim, "view.walls") === null)) {
    player.tick();
    film = resolvePath(sim, "view.finale") !== null;
  }
  if (film) player.run(`wait ${FILM_S}s`);
  steps.push(...player.steps);
}
// Such as pictures that hold more of the graphics pool than a watch has survived.
const hazard = sim.warnings.find((w) => w.kind === "hazard");
if (hazard) failed ||= hazard.text;
if (out) writeFileSync(out, steps.join("; "));
console.log(failed || `the whole story in ${(sim.clock / 6e7).toFixed(1)} minutes`);
if (failed) process.exit(1);
