import { mkdirSync } from "node:fs";
import { join } from "node:path";
import { resolvePath } from "monkeyjump";
import { play } from "../../engine/state.ts";

// bun game/bench/screens.ts Tern.prg out-dir [screen...]
// Takes a picture of each screen with words on it: the menus, the cards, the signs and what play shows. Each has a watch of its own, and AT_ONCE of them run together.

const AT_ONCE = 8;
const IN_LEVEL = "wait 1s; call view.begin 1 false; until view.walls != null 20s; wait 200ms; call view.skip; wait 1500ms";
const PAUSED = `${IN_LEVEL}; press back; wait 300ms`;
const SAVED = `${PAUSED}; press down; press down; press start; until view.note == "Saved" 20s`;
const SIGN = (words: string, hint: string) => `${IN_LEVEL}; set view.world.script.words "${words}"; set view.world.script.hint "${hint}"; set view.world.script.wordsMs 0; set view.world.script.wordsFor 6000; wait 2s`;
const SCREENS: Record<string, string> = {
  title: "wait 1500ms",
  "title-second": "wait 2s; press down; wait 400ms",
  "title-sound": "wait 1s; call view.turnSound; wait 400ms",
  "title-saves": `${SAVED}; relaunch; wait 1500ms`,
  buttons: "wait 2s; press down; press down; press start; wait 400ms",
  touches: "wait 2s; press down; press down; press start; press down; wait 400ms",
  about: "wait 2s; press down; press down; press down; press down; press start; wait 400ms",
  "pause-buttons": `${PAUSED}; press up; press up; press up; press up; press start; wait 400ms`,
  levels: "wait 2s; press down; press start; wait 400ms",
  "levels-middle": "wait 2s; press down; press start; wait 200ms; press down; press down; press down; press down; press down; press down; wait 400ms",
  "levels-last": "wait 2s; press down; press start; wait 200ms; press up; wait 400ms",
  "levels-here": `${PAUSED}; press down; press down; press down; press start; wait 400ms`,
  "levels-other": `${PAUSED}; press down; press down; press down; press start; press down; press down; wait 400ms`,
  map: `${PAUSED}; press down; press start; wait 400ms`,
  loading: "wait 1s; call view.begin 1 false; wait 1200ms",
  play: IN_LEVEL,
  pause: PAUSED,
  "pause-last": `${PAUSED}; press up; wait 300ms`,
  saving: `${PAUSED}; press down; press down; press start; wait 150ms`,
  "saved-note": `${SAVED}; wait 200ms`,
  debug: `${PAUSED}; press up; press start; wait 300ms`,
  saves: `${SAVED}; relaunch; wait 2s; press down; press start; wait 6s`,
  "saves-delete": `${SAVED}; relaunch; wait 2s; press down; press start; wait 6s; swipe left; wait 300ms`,
  sign: SIGN("No power", "Find both breakers"),
  "sign-long": SIGN("Out across\\nthe Star Deck", "Burst it close to the leak, and wait"),
  hint: `${IN_LEVEL}; call view.world.say "Red buttons set off traps"; wait 200ms`,
  caption: `${IN_LEVEL}; set view.world.script.caption "Night 61"; set view.world.script.captionFor 5000; wait 200ms`,
  subtitle: `${IN_LEVEL}; set view.world.script.line 2; set view.world.script.lineFor 5000; wait 200ms`,
  hand: `${IN_LEVEL}; set view.world.script.crewFor 5000; wait 200ms`,
  dead: `${IN_LEVEL}; call view.world.hurt 500 0 0; wait 3s`,
  end: `${IN_LEVEL}; set view.pastMs 6130000; set view.holes 2; set view.at 5; wait 300ms`,
  "good-night": `wait 1s; call view.begin 11 false; until view.walls != null 30s; wait 500ms; set view.world.over 2; wait 2s; press start; wait 3s`,
};

if (import.meta.main) {
  const [prg, out, ...only] = process.argv.slice(2);
  if (!prg || !out) throw new Error("bun game/bench/screens.ts Tern.prg out-dir [screen...]");
  mkdirSync(out, { recursive: true });
  if (only.length === 1) {
    const steps = SCREENS[only[0]!];
    if (!steps) throw new Error(`No such screen: ${only[0]}. There are ${Object.keys(SCREENS).join(", ")}`);
    const { session } = play(prg, 7);
    session.run(steps);
    if (session.sim.crash) throw new Error(`${only[0]}: ${JSON.stringify(session.sim.crash).slice(0, 700)}`);
    session.shot(join(out, `${only[0]}.png`));
    console.log(`${only[0]}: at ${resolvePath(session.sim, "view.at")}`);
  } else {
    const waiting = only.length ? only : Object.keys(SCREENS);
    let failed = false;
    await Promise.all(Array.from({ length: AT_ONCE }, async () => {
      for (let next = waiting.shift(); next; next = waiting.shift()) failed = (await Bun.spawn(["bun", import.meta.path, prg, out, next], { stdout: "inherit", stderr: "inherit" }).exited) !== 0 || failed;
    }));
    process.exit(failed ? 1 : 0);
  }
}
