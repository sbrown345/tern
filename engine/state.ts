import { MFloat, resolvePath, Session, valueToJson } from "monkeyjump";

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
export const play = (prg: string, randomSeed?: number) => start(prg, { randomSeed });

// The same game in the same watch time, but faster, as nothing is drawn on the screen: asking for a picture throws, and sim.screen holds nonsense.
export const playUnseen = (prg: string, randomSeed?: number) => start(prg, { randomSeed, screenUnseen: true });

function start(prg: string, opts: { randomSeed?: number; screenUnseen?: boolean }) {
  const session = new Session(prg, opts);
  session.start();
  const number = (path: string) => {
    const value = resolvePath(session.sim, path);
    return value instanceof MFloat ? value.v : Number(valueToJson(value));
  };
  return { session, number };
}
