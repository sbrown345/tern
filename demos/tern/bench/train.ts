import { resolvePath, setPath } from "../../../src/sim/debug.ts";
import { begin, play } from "../../kitbash/state.ts";
import { LEVELS } from "./levels.ts";
import { Player } from "./route.ts";
import { look, save, until } from "./saves.ts";

// bun demos/tern/bench/train.ts Tern.prg   stands in the way of The Tram's train as it breaks through the wall, and fails if that leaves the player in a wall, or over the gap without the train under them, also when it is saved and loaded on the way
const STEPS = 30, SAVED_AFTER = [1, 3, 5, 8], AT_ONCE = 10, NEAR = 1e-3, LEVEL_WIDE = 18, SOLID = 0, PIT = 8, WALKS = ["1.0", "0.0"], HEADINGS = [0, 0.6, 1.2, 1.57, 2.3, 3.14], PLACES = [[9.66, 5.2], [9.66, 5.36], [9.66, 5.5], [9.66, 5.8], [8.9, 5.5]] as const;

const [prg, place, savedAfter] = process.argv.slice(2);
if (!prg) throw new Error("bun demos/tern/bench/train.ts Tern.prg");
if (place === undefined) {
  const waiting = PLACES.flatMap((_, i) => ["0", ...SAVED_AFTER.map(String)].map((after) => [String(i), after]));
  let failed = false;
  await Promise.all(Array.from({ length: AT_ONCE }, async () => {
    for (let next = waiting.shift(); next; next = waiting.shift()) failed = (await Bun.spawn(["bun", import.meta.path, prg, ...next], { stdout: "inherit", stderr: "inherit" }).exited) !== 0 || failed;
  }));
  process.exit(failed ? 1 : 0);
}
const [x, y] = PLACES[Number(place)]!, after = Number(savedAfter), wrong: string[] = [];
const headings = after ? HEADINGS.slice(2, 4) : HEADINGS;
for (const walk of WALKS) for (const heading of headings) {
  const found = one(walk, heading);
  if (found) wrong.push(`walk ${walk}, heading ${heading}: ${found}`);
}
console.log(`from ${x}, ${y}${after ? `, saved after ${after} steps` : ""}: ${wrong.length} of ${WALKS.length * headings.length} wrong${wrong.map((w) => `\n  ${w}`).join("")}`);
if (wrong.length) process.exit(1);

function one(walk: string, heading: number): string | undefined {
  const { session, number } = play(prg!, 1), { sim } = session, world = (path: string) => number(`view.world.${path}`), at = (path: string) => resolvePath(sim, path);
  begin(session, LEVELS.indexOf("tram"));
  session.run("wait 6s; call view.skip; wait 500ms");
  const cells = [...at("view.world.level.cells") as number[]];
  for (const [path, value] of Object.entries({ x, y, z: 0, heading, "level.train.nose": 8.6, "level.train.speed": 4 })) setPath(sim, `view.world.${path}`, value.toFixed(3));
  setPath(sim, "view.world.level.train.mWay", "1");
  const follow = (steps: number) => {
    setPath(sim, "view.world.walk", walk);
    for (let i = 0; i < steps; i++) {
      setPath(sim, "view.world.health", "100");
      session.run("wait 100ms");
      if (sim.crash) throw new Error(JSON.stringify(sim.crash).slice(0, 700));
      const [atX, atY] = [world("x"), world("y")], on = cells[Math.floor(atY) * LEVEL_WIDE + Math.floor(atX)];
      if (on === SOLID || on === PIT && at("view.world.level.train.aboard") !== true) return `${on === PIT ? "over the gap" : "in a wall"} at ${atX.toFixed(2)}, ${atY.toFixed(2)} after ${i + 1} steps`;
    }
    return undefined;
  };
  if (!after) return follow(STEPS);
  const early = follow(after);
  if (early) return early;
  save(new Player(session, LEVELS.indexOf("tram")), "tram");
  const kept = ["x", "y", "level.train.nose"], before = kept.map(world);
  session.run("call view.leave");
  look(session);
  session.run("press start");
  let loaded: number[] | undefined;
  sim.onFrame = () => {
    if (!loaded && at("view.world") !== null && at("view.walls") !== null && at("view.world.script.mStarted") === true) loaded = kept.map(world);
  };
  until(session, "the loaded level", () => loaded !== undefined && at("view.mWallsBehindCard") === null);
  sim.onFrame = undefined;
  const moved = kept.filter((_, i) => Math.abs(before[i]! - loaded![i]!) > NEAR);
  return moved.length ? `${moved.join(" and ")} changed as it was loaded: ${before} became ${loaded}` : follow(STEPS);
}
