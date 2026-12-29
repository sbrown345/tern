// bun game/bench/touch.ts Tern.prg   fails if a control stays on after its finger has lifted and another has landed, in one frame or later, or if a scene, a swipe or a button breaks what a finger or a button does
import { playUnseen } from "../../engine/state.ts";
import { Player } from "./route.ts";

const TRIAL_ROOM = 13;
const CONTROLS = ["left", "right", "strafe left", "strafe right", "walk", "back", "bend left", "bend right", "back left", "back right"];
let stuck = 0;
for (const first of CONTROLS) for (const second of CONTROLS) {
  const player = new Player(playUnseen(process.argv[2]!, 77).session, TRIAL_ROOM);
  const moves = () => ["turn", "strafe", "walk"].map((way) => Number(player.world(way).toFixed(2))).join(" ");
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

const wrong = (what: string, steps: string[], want: string) => {
  const player = new Player(playUnseen(process.argv[2]!, 77).session, TRIAL_ROOM);
  player.begin(true);
  player.run(`wait 1s; ${steps.join("; wait 200ms; ")}; wait 200ms`);
  const got = ["turn", "strafe", "walk"].map((way) => Number(player.world(way).toFixed(2))).join(" ");
  if (got === want) return;
  console.log(`${what}: ${got}, not ${want}`);
  stuck++;
};
const land = (zone: string) => `call view.touch.land "${zone}"`;
const SWIPE = "set view.touch.mSwiped true", LIFT = "call view.touch.lift";
wrong("a finger held through a scene", [land("right"), "set view.world.staged true", "set view.world.staged false"], "1 0 0");
wrong("UP while a finger walks", [land("walk"), "press up"], "0 0 1");
wrong("lifting after that", [land("walk"), "press up", LIFT], "0 0 0");
wrong("a swipe from a turn during a button walk", ["press up", land("right"), SWIPE], "0 0 1");
wrong("a swipe from a turn", [land("right"), SWIPE], "0 0 0");
wrong("a top corner", [land("bend left")], "-1 0 0.65");
wrong("a lowest corner", [land("back right")], "1 0 -0.65");
wrong("lifting from a top corner", [land("bend right"), LIFT], "0 0 0");
wrong("a top corner during a button walk", ["press up", land("bend right")], "1 0 1");
wrong("lifting after that", ["press up", land("bend right"), LIFT], "0 0 1");
wrong("UP twice", ["press up", "press up"], "0 0 0");
console.log(`${stuck} wrong`);
process.exit(stuck ? 1 : 0);
