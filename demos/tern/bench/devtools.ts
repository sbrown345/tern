import { join } from "node:path";
import { liveApp } from "../../../src/web/debug/live-app.ts";
import { readAppTabs } from "../../../src/web/debug/app-tabs.ts";
import { play } from "../../kitbash/state.ts";

// bun demos/tern/bench/devtools.ts Tern.prg   fails if a button of the Station tab opens another level than it says, or if the tab can't draw a level
const { session } = play(process.argv[2]!, 7), { sim } = session;
const [tab] = await readAppTabs(await Bun.file(join(import.meta.dir, "../devtools.js")).text());
const nothing: object = new Proxy(function () {}, { get: () => nothing, set: () => true, apply: () => undefined });
const written: string[] = [];
const ctx = new Proxy({}, { get: (_, key) => (key === "fillText" ? (words: string) => written.push(words) : nothing), set: () => true }) as CanvasRenderingContext2D;
const live = () => liveApp(sim, () => nothing as HTMLCanvasElement);
const levels = tab!.buttons!(live()).filter(({ run }) => run.startsWith("view.begin("));
let wrong = 0;
for (const { name, run } of levels) {
  session.run(run.replace(/^view\.begin\((\d+), false\)$/, "call view.begin $1 false"));
  for (let s = 0; s < 40 && !sim.crash && (s < 2 || !tab!.size(live())); s++) session.run("wait 1s");
  written.length = 0;
  let said = "";
  try {
    if (!tab!.size(live())) throw new Error("the tab shows nothing");
    tab!.draw(ctx, live(), 0.02);
    if (!written[0]!.startsWith(`${name} `)) throw new Error(`it opened ${written[0]}`);
  } catch (e) { said = e instanceof Error ? e.message : String(e); wrong++; }
  console.log(`${name}: ${sim.crash ? "CRASHED" : said || "right"}`);
}
const names = (await Bun.file(join(import.meta.dir, "../source/Baked.mc")).text()).match(/levelNames\(\)[^\[]*<String> \{\s*return (\[.*?\])/)![1]!;
if (JSON.stringify(levels.map(({ name }) => name)) !== JSON.stringify(JSON.parse(names))) { console.log(`the game has ${names}`); wrong++; }
console.log(`${wrong} wrong of ${levels.length}`);
process.exit(wrong || sim.crash ? 1 : 0);
