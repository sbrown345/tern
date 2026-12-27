// bun demos/tern/bench/touch.ts Tern.prg   fails if a control stays on after its finger has lifted and another has landed, in one frame or later
import { play } from "../../kitbash/state.ts";
import { Player } from "./route.ts";

const TRIAL_ROOM = 13;
const CONTROLS = ["left", "right", "strafe left", "strafe right", "walk", "back"];
let stuck = 0;
for (const first of CONTROLS) for (const second of CONTROLS) {
  const player = new Player(play(process.argv[2]!, 77).session, TRIAL_ROOM);
  const moves = () => ["turn", "strafe", "walk"].map((way) => Number(player.world(way))).join(" ");
  player.begin(true);
  player.run("wait 1s");
  for (const between of ["", "wait 150ms;"]) {
    player.run(`call view.touch.land "${first}"; wait 400ms`);
    const held = moves();
    player.run(`call view.touch.lift; ${between} call view.touch.land "${second}"; wait 300ms; call view.touch.lift; wait 400ms`);
    if (held !== "0 0 0" && moves() === "0 0 0") continue;
    console.log(`${first}, then ${second}: ${held} while held, ${moves()} after`);
    stuck++;
    player.run("call view.world.halt; call view.touch.forget");
  }
}
console.log(`${stuck} stuck`);
process.exit(stuck ? 1 : 0);
