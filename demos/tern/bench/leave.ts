// bun demos/tern/bench/leave.ts Tern.prg   fails if BACK on the loading card doesn't show the title soon, or if a level can't be played after it
import { resolvePath } from "../../../src/sim/debug.ts";
import { play } from "../../kitbash/state.ts";

const AT_TITLE = 0, AT_PLAY = 1, SOON_MS = 500;
let wrong = 0;
for (const afterMs of [50, 300, 800, 1500, 2500, 4000]) {
  const { session, number } = play(process.argv[2]!, 7);
  const read = (path: string) => resolvePath(session.sim, path);
  session.run(`wait 2s; press start; wait ${afterMs}ms`);
  const started = number("view.at") === AT_PLAY;
  const loading = read("view.walls") === null || read("view.mWallsBehindCard") !== null;
  session.run(`press back; wait ${SOON_MS}ms`);
  const at = number("view.at"), held = read("view.mKit") !== null || read("view.mWallsBehindCard") !== null;
  session.run("wait 500ms; press start");
  for (let i = 0; i < 200 && read("view.walls") === null && !session.sim.crash; i++) session.run("wait 100ms");
  const again = number("view.at") === AT_PLAY && read("view.walls") !== null && !session.sim.crash;
  const right = started && again && (!loading || (at === AT_TITLE && !held));
  console.log(`BACK ${afterMs} ms in, ${loading ? "loading" : "loaded"}: ${at === AT_TITLE ? "title" : "at " + at}${held ? ", pictures still held" : ""}, then ${again ? "plays" : "does not play"}${started ? "" : ", but START started nothing"}`);
  if (!right) wrong++;
}
for (const how of ["played", "paused", "demo"]) {
  const { session, number } = play(process.argv[2]!, 7);
  const read = (path: string) => resolvePath(session.sim, path);
  session.run(how === "demo" ? "wait 1s; call view.demo 0" : "wait 2s; press start");
  for (let i = 0; i < 200 && (read("view.world") === null || number("view.world.ms") < 2000) && !session.sim.crash; i++) session.run("wait 100ms");
  session.run("suspend 3s; wait 300ms");
  if (how !== "paused") session.run("call view.resume; wait 200ms");
  const loading = read("view.walls") === null;
  session.run(`press back; wait ${SOON_MS}ms`);
  const right = loading && number("view.at") === AT_TITLE && read("view.mKit") === null && read("view.world") === null && read("view.pilot") === null;
  console.log(`BACK as a level that was ${how} comes back: ${right ? "title" : `WRONG, at ${number("view.at")}${loading ? "" : ", not loading"}`}`);
  if (!right) wrong++;
}
console.log(`${wrong} wrong`);
process.exit(wrong ? 1 : 0);
