import { resolvePath } from "../../../src/sim/debug.ts";
import { play } from "../../kitbash/state.ts";
import { LEVELS } from "./levels.ts";

// bun demos/tern/bench/short.ts Tern.prg   fails if a level that finds too little graphics memory loads for ever, or if a buffer that is refused once makes one load again
const AT_TITLE = 0, AT_PLAY = 1, STACK_LEFT = 236, SOON_S = 60, TOO_LITTLE = 3 * 2 ** 20, REFUSES_EVERY = 40;
const number = LEVELS.indexOf("waterworks");
let wrong = 0;

function start(demo: boolean) {
  const { session } = play(process.argv[2]!, 7), { sim } = session;
  sim.vm.stackSlots = STACK_LEFT;
  const at = (path: string) => resolvePath(sim, path);
  const said = (what: RegExp) => sim.log.filter((l) => what.test(l.text)).length;
  const until = (seconds: number, done: () => boolean) => {
    for (let i = 0; i < seconds * 10 && !sim.crash && !done(); i++) session.run("wait 100ms");
    return !sim.crash && done();
  };
  session.run(`wait 1s; call view.${demo ? `demo ${number}` : `start ${number}`}`);
  return { session, sim, at, said, until, plays: () => at("view.world") !== null && Number(at("view.world.ms")) > 3000 };
}

function say(what: string, right: boolean, sim: { crash: unknown }) {
  console.log(`${what}: ${right ? "right" : `WRONG ${JSON.stringify(sim.crash)?.slice(0, 400) ?? ""}`}`);
  if (!right) wrong++;
}

{
  const { session, sim, at, said, until, plays } = start(false);
  let right = until(SOON_S, plays);
  const { graphicsPool } = sim.profile;
  sim.profile.graphicsPool = TOO_LITTLE;
  session.run("call view.pack");
  right &&= until(SOON_S, () => Number(at("view.at")) === AT_TITLE) && at("view.gaveUp") === true && said(/^G level/) === 3 && said(/^G gives up/) === 1;
  session.run("wait 1s");
  sim.profile.graphicsPool = graphicsPool;
  session.run("press start");
  right &&= until(SOON_S, plays) && Number(at("view.at")) === AT_PLAY && at("view.gaveUp") === false;
  say("too little for a level", right, sim);
}
{
  const { session, sim, said, until, plays } = start(true);
  let right = until(SOON_S, plays);
  const { graphicsPool } = sim.profile;
  sim.profile.graphicsPool = TOO_LITTLE;
  session.run("call view.pack");
  right &&= until(SOON_S, () => said(/^D \d+ gave up/) === 1);
  sim.profile.graphicsPool = graphicsPool;
  right &&= until(SOON_S, () => said(new RegExp(`^D ${number + 2} begins`)) === 1);
  say("too little in the demo", right, sim);
}
{
  const { sim, at, said, until } = start(true);
  const charge = sim.chargeGraphicsPool.bind(sim);
  let made = 0;
  sim.chargeGraphicsPool = (bitmap, bytes) => ++made % REFUSES_EVERY !== 0 && charge(bitmap, bytes);
  const right = until(400, () => said(new RegExp(`^D ${number + 2} begins`)) === 1) && said(/^G /) === 0 && Number(at("refusals")) > 10;
  say("a buffer refused now and then", right, sim);
}
process.exit(wrong ? 1 : 0);
