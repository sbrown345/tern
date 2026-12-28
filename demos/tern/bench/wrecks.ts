import { resolvePath, setPath } from "../../../src/sim/debug.ts";
import { begin, play } from "../../kitbash/state.ts";
import { LEVELS } from "./levels.ts";

// bun demos/tern/bench/wrecks.ts Tern.prg   holds a wreck's pieces above, at and below the eye, lying and in the air, and fails if one ends the app, as a pen narrower than 1 pixel does, or if none shows under the eye
const OVER_EYE = [1.2, 0.3, 0.01, 0.0001, 0, -0.0001, -0.01, -0.3], LEFT = [1, 0.001];
// Of a piece, as Wrecks.mc numbers them.
const BIT_Z = 2, BIT_LIES = 11, BIT_LEFT = 12;

const [prg] = process.argv.slice(2);
if (!prg) throw new Error("bun demos/tern/bench/wrecks.ts Tern.prg");
const { session, number } = play(prg, 7), { sim } = session;
const wreck = "view.world.script.mWrecks.mWrecks[0]";
begin(session, LEVELS.indexOf("stores"));
session.run("call view.loose 1.5 true; wait 200ms; set view.frozen true");
const pieces = (resolvePath(sim, `${wreck}.mBits`) as unknown[]).length, eye = number("view.walls.eye");
if (!pieces) throw new Error("the explosion left no pieces");
const place = (over: number, lies: number, left: number) => {
  for (let i = 0; i < pieces; i++) {
    for (const [bit, value] of [[BIT_Z, eye + over], [BIT_LIES, lies], [BIT_LEFT, left]] as const) setPath(sim, `${wreck}.mBits[${i}][${bit}]`, value.toFixed(6));
  }
  session.run("frames 2");
  return sim.screenshot().px;
};
const wrong: string[] = [];
for (const lies of [0, 1]) for (const left of LEFT) for (const over of OVER_EYE) {
  if (!sim.crash) place(over, lies, left);
  if (sim.crash && !wrong.length) wrong.push(`pieces ${lies ? "that lie" : "in the air"} ${over} over the eye: ${JSON.stringify(sim.crash).slice(0, 400)}`);
}
if (!wrong.length) {
  const hidden = place(0.3, 1, 1).slice(), shown = place(-0.3, 1, 1);
  if (!shown.some((colour, i) => colour !== hidden[i])) wrong.push("no piece shows under the eye");
}
console.log(wrong.length ? `WRONG\n  ${wrong.join("\n  ")}` : `${pieces} pieces at ${OVER_EYE.length} heights: right`);
if (wrong.length) process.exit(1);
