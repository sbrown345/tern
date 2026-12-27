import { join } from "node:path";
import { writeFileSync } from "node:fs";
import { encodeWav } from "../../../src/sim/sound.ts";

// bun demos/tern/art/sounds.ts
// Tern's own sounds. The rest are Kitbash's.

const RATE = 16000;
const DIR = join(import.meta.dir, "..", "resources", "audio");

function save(name: string, seconds: number, peak: number, sample: (t: number, u: number) => number) {
  const n = Math.round(seconds * RATE);
  const out = Float32Array.from({ length: n }, (_, i) => sample(i / RATE, i / n));
  const loudest = out.reduce((m, v) => Math.max(m, Math.abs(v)), 1e-9);
  const fade = RATE * 0.003;
  writeFileSync(join(DIR, `${name}.wav`), encodeWav(out.map((v, i) => (v / loudest) * peak * Math.min(1, i / fade, (n - 1 - i) / fade)), RATE));
}

// A drop closes a bubble under it, whose note climbs. Then the same from the far wall, twice.
const plink = (t: number) => (t < 0 ? 0 : Math.sin(2 * Math.PI * (1050 * t + 2600 * t * t)) * Math.exp(-t * 34));
save("drip", 0.75, 0.42, (t) => plink(t) + 0.3 * plink(t - 0.19) + 0.12 * plink(t - 0.4));

let seed = 71, low = 0, lower = 0;
const noise = () => ((seed = (Math.imul(seed, 1103515245) + 12345) & 0x7fffffff) / 0x7fffffff) * 2 - 1;
save("falls", 1.1, 0.4, (_, u) => {
  low += (noise() - low) * 0.22;
  lower += (low - lower) * 0.02;
  return (low - lower) * Math.sin(Math.PI * u) ** 0.8;
});

// Two low thumps, the second softer. A watch's speaker hardly plays the thump itself, so each has a knock on top.
const thump = (t: number) => (t < 0 ? 0 : Math.sin(2 * Math.PI * (150 * t - 160 * t * t)) * Math.exp(-t * 26) + 0.35 * Math.sin(2 * Math.PI * 420 * t) * Math.exp(-t * 90));
save("heart", 0.42, 0.6, (t) => thump(t) + 0.6 * thump(t - 0.17));

// Tons of steel put down on plate: the knock, the plate that rings after it, and grit.
const bell = (t: number, hz: number, dies: number) => Math.sin(2 * Math.PI * hz * t) * Math.exp(-t * dies);
save("stomp", 0.5, 0.8, (t) => 1.2 * thump(t) + 0.5 * bell(t, 187, 9) + 0.3 * bell(t, 311, 12) + 0.16 * bell(t, 743, 20) + 0.5 * noise() * Math.exp(-t * 45) + 0.07 * noise() * Math.exp(-t * 9));

// A winch that winds up, in time with the claw's rise.
let turned = 0;
save("servo", 0.74, 0.5, (_, u) => {
  turned += (230 + 520 * u * u) / RATE;
  const saw = 2 * (turned % 1) - 1;
  low += (saw - low) * 0.35;
  return low * (0.55 + 0.45 * Math.sin(2 * Math.PI * turned * 0.125)) * Math.min(1, u * 8);
});

// Breath in a helmet: in through the valve, a rest, out against the glass. The second is short of air.
const band = (hz: number) => { let a = 0, b = 0; return (v: number) => { const k = 2 * Math.sin(Math.PI * hz / RATE); a += k * (v - a - 0.7 * b); b += k * a; return a; }; };
for (const [name, seconds, peak] of [["breath", 2.2, 0.32], ["gasp", 0.95, 0.5]] as const) {
  const into = band(1500), out = band(800);
  save(name, seconds, peak, (_, u) => (u < 0.42 ? into(noise()) * Math.sin(Math.PI * u / 0.42) ** 1.5 * 0.8 : u > 0.5 ? out(noise()) * Math.sin(Math.PI * ((u - 0.5) / 0.5) ** 0.7) ** 1.3 : 0));
}

// A sleeve over frosted glass: a rasp that squeaks a little as it slows.
const rasp = band(2600);
save("rub", 0.5, 0.3, (_, u) => (rasp(noise()) * 0.9 + 0.12 * Math.sin(2 * Math.PI * (1500 + 500 * u) * u * 0.5) * u) * Math.sin(Math.PI * u) ** 0.8);
