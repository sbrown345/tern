import { Session } from "../../src/session.ts";
import { resolvePath } from "../../src/sim/debug.ts";
import { valueToJson } from "../../src/sim/sim.ts";

// Starts a level and waits until it can be seen.
export function begin(session: Session, level: string | number, bot = false) {
  session.run(`call view.begin ${level} ${bot}`);
  while (resolvePath(session.sim, "view.walls") === null) {
    if (session.sim.crash) throw new Error(JSON.stringify(session.sim.crash));
    session.run("wait 100ms");
  }
  session.run("wait 200ms; call view.skip; wait 200ms");
}

// Starts the app and reads numbers in it by paths such as "view.world.health".
export function play(prg: string, randomSeed?: number) {
  const session = new Session(prg, { randomSeed });
  session.start();
  return { session, number: (path: string) => Number(valueToJson(resolvePath(session.sim, path))) };
}
