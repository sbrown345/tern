import { codeRows } from "../../../src/sim/prof.ts";
import { resolvePath } from "../../../src/sim/debug.ts";
import type { Simulator } from "../../../src/sim/sim.ts";

// What is done once and kept, by the functions that do it.
const ONCE: Record<string, string[]> = {
  "hole cut": ["Hole.cut", "Hole.place"],
  "walls beyond": ["Walls.before"],
  "things in sight": ["Cast.findStill", "Cast.ranked"],
  "new cast": ["Cast.initialize", "Cast.known"],
  "link's place": ["Arms.link", "Arms.gate", "Gate.initialize", "Gate.corners", "Hole.initialize"],
  "words": ["Overlay.words"],
  "tints": ["Walls.dim", "dimmed", "Strips.shade"],
  "script": ["Story.begin", "Story.run", "Story.act", "Story.more", "Story.happen", "Story.findPresses"],
  "ways": ["World.survey"],
  "mesh": ["Mesh.initialize"],
};
const CALLS = /^(Resource\.|Graphics\.createBufferedBitmap|WatchUi\.loadResource|Audio\.|Attention\.|Application\.Storage)/;
// The code of quicker frames isn't sorted by function, which takes most of the time here.
const LOOKS_FROM_MS = 65;
const LISTED = 7;

// One frame, with whatever ran since the last one ended: a button's callback is part of what the player waits for.
export type Step = { at: number; stepMs: number; frameMs: number; bytecodeMs: number; place: string; once: Record<string, number>; calls: Record<string, number>; functions: Record<string, number>; native: Record<string, number> };

export function trace(sim: Simulator): Step[] {
  const steps: Step[] = [];
  const profile = sim.startCodeProfile();
  let last = sim.clock;
  sim.onFrame = (start, end) => {
    const rec = sim.frames.at(-1)!;
    const rows = end - last < LOOKS_FROM_MS * 1000 ? [] : codeRows(sim.prg, profile, "fn", 1000).map((r) => ({ ms: r.totalMs, key: r.key.replace(/<globals\/(.*?)\/<>(\w+)>/, "$2") }));
    const natives = Object.entries(rec.nativeUs).map(([k, us]) => [k, us / 1000] as const).sort((a, b) => b[1] - a[1]);
    steps.push({
      at: end / 1e6, stepMs: (end - last) / 1000, frameMs: (end - start) / 1000, bytecodeMs: rec.bytecodeUs / 1000, place: place(sim),
      once: Object.fromEntries(Object.entries(ONCE).map(([k, names]) => [k, rows.filter((r) => names.includes(r.key)).reduce((sum, r) => sum + r.ms, 0)] as const).filter(([, ms]) => ms >= 0.5)),
      calls: Object.fromEntries(natives.filter(([k, ms]) => CALLS.test(k) && ms >= 0.5)),
      functions: Object.fromEntries(rows.slice(0, LISTED).map((r) => [r.key, r.ms])),
      native: Object.fromEntries(natives.slice(0, LISTED)),
    });
    last = end;
    profile.bytecodeUs.fill(0);
    profile.nativeUs.fill(0);
  };
  return steps;
}

function place(sim: Simulator): string {
  const at = (k: string) => { const v = resolvePath(sim, `view.world.${k}`) as { v?: number } | number; return Number(typeof v === "object" ? v?.v : v).toFixed(1); };
  try { return `${at("x")} ${at("y")} ${at("heading")}`; } catch { return ""; }
}

export function told(s: Step): string {
  const list = (o: Record<string, number>) => Object.entries(o).map(([k, v]) => `${k} ${v.toFixed(1)}`).join(", ") || "none";
  return `${s.stepMs.toFixed(1)} ms at ${s.at.toFixed(2)} s, ${s.place}: onUpdate and present ${s.frameMs.toFixed(1)}, code ${s.bytecodeMs.toFixed(1)}\n  once: ${list(s.once)} | calls: ${list(s.calls)}\n  by function: ${list(s.functions)}\n  by call: ${list(s.native)}`;
}
