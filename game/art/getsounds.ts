import { createHash } from "node:crypto";
import { existsSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { type Files, FILES, isBed, PRIVATE, put } from "./soundfiles.ts";

// bun game/art/getsounds.ts [--standins]
// Puts the sounds that a build needs into ../resources/audio, and the levels' backgrounds into ../sound: Tern's own from the private repo tern-sounds, or, only if asked, stand-ins as long as those.

const REPO = "https://github.com/sbrown345/tern-sounds.git";
const files = JSON.parse(readFileSync(FILES, "utf8")) as Files;

function git(...args: string[]) {
  const run = Bun.spawnSync(["git", ...args], { env: { ...process.env, GIT_TERMINAL_PROMPT: "0" }, stderr: "pipe" });
  if (!run.success) {
    console.error(`${run.stderr.toString().trim()}\n\nCouldn't get Tern's own sounds. They are in a private repo, as ElevenLabs' terms don't let them be published as files.\nTo build Tern with stand-ins, run: bun game/art/getsounds.ts --standins`);
    process.exit(1);
  }
}

async function own() {
  const { encodeWav } = await import("monkeyjump");
  if (existsSync(PRIVATE)) git("-C", PRIVATE, "pull", "--ff-only", "--quiet");
  else git("clone", "--quiet", REPO, PRIVATE);
  const wavs = Object.entries(files).map(([name, { sha256 }]) => {
    const wav = readFileSync(join(PRIVATE, "watch", `${name}.wav`));
    if (createHash("sha256").update(wav).digest("hex") !== sha256) throw new Error(`${name}.wav in tern-sounds isn't the one that game/audio/files.json names. Is this checkout of Tern up to date?`);
    return [name, wav] as const;
  });
  for (const [name, wav] of wavs) put(name, wav, encodeWav);
  console.log(`${wavs.length} of Tern's own sounds are in game/resources/audio and game/sound`);
}

const ENGINE = join(import.meta.dir, "..", "..", "engine", "resources", "audio"), ENGINE_RATE = 16000, WAV_HEADER = 44;
// What each sound of Tern's that the engine has none of is made from. The rest are of air or water.
const LIKE: Record<string, string> = {
  drip: "pickup", heart: "hurt", stomp: "boom", servo: "door", arc: "spit", rivets: "shot", flare: "launch", link: "key", through: "power",
  struck: "pain", slain: "kill", riddled: "kill", fried: "spit", sticks: "locked", linked: "key",
};

function noise(length: number, dull: number, swells: boolean) {
  let seed = length, slow = 0;
  return Float32Array.from({ length }, (_, i) => {
    seed = (Math.imul(seed, 1103515245) + 12345) & 0x7fffffff;
    slow += ((seed / 0x7fffffff) * 2 - 1 - slow) * dull;
    return slow * (swells ? Math.sin((Math.PI * i) / length) : Math.min(1, i / 7200, (length - i) / 2400));
  });
}

function fromEngine(name: string, rate: number, length: number, speed: number) {
  const wav = readFileSync(join(ENGINE, `${name}.wav`)), step = (ENGINE_RATE / rate) * speed, last = (wav.length - WAV_HEADER) / 2 - 1;
  const at = (i: number) => (i > last ? 0 : wav.readInt16LE(WAV_HEADER + 2 * i) / 32768);
  return Float32Array.from({ length }, (_, i) => {
    const x = i * step, whole = Math.floor(x);
    return (at(whole) * (1 - x + whole) + at(whole + 1) * (x - whole)) * Math.min(1, (length - 1 - i) / 160);
  });
}

async function standIns() {
  const { encodeWav } = await import("monkeyjump");
  for (const [name, { rate, samples }] of Object.entries(files)) {
    const [, base, take = "1"] = /^(.*?)(\d?)$/.exec(name)!.map((x) => x || undefined) as [string, string, string?];
    const like = LIKE[base] ?? base, bed = isBed(name);
    const made = !bed && existsSync(join(ENGINE, `${like}.wav`)) ? fromEngine(like, rate, samples, 1 + 0.08 * (Number(take) - 1)) : noise(samples, bed ? 0.02 : 0.15, !bed);
    const peak = made.reduce((m, x) => Math.max(m, Math.abs(x)), 1e-9), loud = bed ? 0.05 : 0.4;
    put(name, encodeWav(made.map((x) => (x / peak) * loud), rate), encodeWav);
  }
  console.log(`${Object.keys(files).length} LOW QUALITY STAND-INS are in game/resources/audio and game/sound. They only let you build and try Tern, and it sounds much better with its own sounds. Don't publish a build with these.`);
}

if (process.argv.includes("--standins")) await standIns();
else await own();
