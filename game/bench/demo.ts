import { resolvePath } from "monkeyjump";
import { playUnseen } from "../../engine/state.ts";
import { LEVELS } from "./levels.ts";

// bun game/bench/demo.ts Tern.prg [level]
// Lets the watch's own demo play, from the title to the end of the story, or from the start of each level to the next. `pane` is the short one that passes the Star Deck's window twice. Fails if it gets stuck, dies, doesn't come back from its save or leaves that behind.

const AT_ONCE = 6;
const STACK_LEFT = 236;
const MOST_MINUTES = 40;
const [prg, only] = process.argv.slice(2);
if (!prg) throw new Error("bun game/bench/demo.ts Tern.prg [level | whole | pane]");

if (only) {
  const { session } = playUnseen(prg);
  const { sim } = session;
  sim.vm.stackSlots = STACK_LEFT;
  const from = LEVELS.indexOf(only);
  session.run("wait 2s");
  if (from < 0) session.run(only === "pane" ? "call view.lookOut" : "press up; wait 200ms; press up; wait 200ms; press up; wait 200ms; press start");
  else session.run(`call view.demo ${from}`);
  const said = () => sim.log.map((l) => (typeof l === "string" ? l : l.text)).filter((l) => l.startsWith("D "));
  const over = () => said().some((l) => (from < 0 ? / done /.test(l) : l.startsWith(`D ${from + 1} won`)));
  for (let s = 0; s < MOST_MINUTES * 60 && !sim.crash && !over(); s++) session.run("wait 1s");
  const lines = said();
  const wrong: string[] = [];
  if (sim.crash) wrong.push(JSON.stringify(sim.crash).slice(0, 700));
  else if (!over()) wrong.push("never came to its end");
  wrong.push(...lines.filter((l) => /died|stuck|gave up|no room|no picture|save: (?!Saved)/.test(l)));
  const loads = lines.filter((l) => / loaded /.test(l)).length, wins = lines.filter((l) => / won /.test(l)).length;
  if (loads !== (only === "pane" ? 2 : wins)) wrong.push(`${loads} saves loaded in ${wins} levels`);
  if ((sim.storage.get("saves") as unknown[] | undefined)?.length) wrong.push("left a save behind");
  if (from < 0 && resolvePath(sim, "view.pilot") !== null) wrong.push("still plays");
  if (from < 0 || wrong.length) console.log(lines.join("\n"));
  console.log(`${only}: ${(sim.clock / 6e7).toFixed(1)} minutes, ${wrong.length ? `WRONG\n  ${wrong.join("\n  ")}` : "right"}`);
  if (wrong.length) process.exit(1);
} else {
  const waiting = ["whole", "pane", ...LEVELS.filter((l) => l !== "workshop" && l !== "trial")];
  let failed = false;
  await Promise.all(Array.from({ length: AT_ONCE }, async () => {
    for (let next = waiting.shift(); next; next = waiting.shift()) failed = (await Bun.spawn(["bun", import.meta.path, prg, next], { stdout: "inherit", stderr: "inherit" }).exited) !== 0 || failed;
  }));
  process.exit(failed ? 1 : 0);
}
