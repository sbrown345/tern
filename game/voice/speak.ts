// Gets the lines of lines.json ready for ../sound, as WAV in full and as Opus in small: takes/NAME.flac, spoken by ElevenLabs' Eleven v4, or for a line
// that has none yet a stand-in by Kokoro, an open text-to-speech model (Apache 2.0) that runs on this machine.
//   cd game/voice && bun install && bun speak.ts
import { existsSync, mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { FULL, SMALL } from "../art/soundfiles.ts";

type Speaker = "mechanic" | "keeper";
const VOICES: Record<Speaker, { voice: string; speed: number }> = { mechanic: { voice: "bm_george", speed: 0.95 }, keeper: { voice: "bf_emma", speed: 0.82 } };
const RATE = 24000, LOUD = 0.17, PEAK = 0.95;
const OPUS = ["-c:a", "libopus", "-b:a", "24k", "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact"];
const here = import.meta.dir, cache = join(here, "..", "..", "out", "tern", "voice");
const lines = JSON.parse(readFileSync(join(here, "lines.json"), "utf8")) as Record<string, [speaker: Speaker, words: string, acting: string]>;
mkdirSync(cache, { recursive: true });
for (const dir of [FULL, SMALL]) mkdirSync(dir, { recursive: true });

// Every line goes through ffmpeg: no silence round it, low sounds that the watch's speaker can't play taken out, and evened out. The Keeper speaks over the station's own loudspeakers.
const EVEN = "silenceremove=start_periods=1:start_threshold=-42dB,areverse,silenceremove=start_periods=1:start_threshold=-42dB,areverse,highpass=f=120,acompressor=threshold=-20dB:ratio=3";
const FILTERS: Record<Speaker, string> = { mechanic: EVEN, keeper: `${EVEN},highpass=f=300,lowpass=f=6000,apad=pad_dur=0.25,aecho=0.8:0.6:38|71:0.32|0.2` };

async function said(name: string, speaker: Speaker, words: string) {
  const take = join(here, "takes", `${name}.flac`);
  if (existsSync(take)) return take;
  const { voice, speed } = VOICES[speaker];
  const file = join(cache, `${name}-${Bun.hash(`${voice} ${speed} ${words}`).toString(16)}.wav`);
  if (!existsSync(file)) {
    const { KokoroTTS } = await import("kokoro-js");
    model ??= KokoroTTS.from_pretrained("onnx-community/Kokoro-82M-v1.0-ONNX", { dtype: "fp32", device: "cpu" });
    writeFileSync(file, Buffer.from((await (await model).generate(words, { voice: voice as "bm_george", speed })).toWav()));
  }
  return file;
}
let model: ReturnType<(typeof import("kokoro-js"))["KokoroTTS"]["from_pretrained"]> | undefined;

function wav(samples: Float32Array) {
  const out = Buffer.alloc(44 + 2 * samples.length);
  out.write("RIFF", 0), out.writeUInt32LE(36 + 2 * samples.length, 4), out.write("WAVEfmt ", 8), out.writeUInt32LE(16, 16), out.writeUInt16LE(1, 20), out.writeUInt16LE(1, 22);
  out.writeUInt32LE(RATE, 24), out.writeUInt32LE(2 * RATE, 28), out.writeUInt16LE(2, 32), out.writeUInt16LE(16, 34), out.write("data", 36), out.writeUInt32LE(2 * samples.length, 40);
  samples.forEach((v, i) => out.writeInt16LE(Math.round(Math.max(-1, Math.min(1, v)) * 32767), 44 + 2 * i));
  return out;
}

const names = Object.keys(lines), lasts: number[] = [];
for (const [name, [speaker, words]] of Object.entries(lines)) {
  const file = await said(name, speaker, words);
  const run = Bun.spawnSync(["ffmpeg", "-v", "error", "-i", file, "-af", FILTERS[speaker], "-ac", "1", "-ar", String(RATE), "-f", "f32le", "-"]);
  if (!run.success) throw new Error(run.stderr.toString());
  const raw = new Float32Array(new Uint8Array(run.stdout).buffer);
  const heard = raw.filter((v) => Math.abs(v) > 0.02), most = raw.reduce((m, v) => Math.max(m, Math.abs(v)), 0);
  const gain = Math.min(LOUD / Math.sqrt(heard.reduce((s, v) => s + v * v, 0) / heard.length), PEAK / most);
  const full = wav(raw.map((v) => v * gain));
  writeFileSync(join(FULL, `${name}.wav`), full);
  // Opus slows the app while it plays, so only speech, which is short and rare, is stored as it.
  const small = Bun.spawnSync(["ffmpeg", "-v", "error", "-i", "-", ...OPUS, "-f", "ogg", "-"], { stdin: full });
  if (!small.success) throw new Error(small.stderr.toString());
  writeFileSync(join(SMALL, `${name}.ogg`), small.stdout);
  lasts.push(Math.round((1000 * raw.length) / RATE));
  console.log(name.padEnd(12), `${lasts.at(-1)} ms`);
}

// Two rows at most. The upper one is nearer the screen's round edge, so it has less room, and a row best ends where a sentence does.
const ROOM = [0.7, 0.8] as const, SENTENCE_BONUS = 4;
function rows(words: string) {
  if (words.length <= 22) return words;
  const gaps = [...words].flatMap((c, i) => (c === " " ? [i] : []));
  const cost = (at: number) => Math.max(at / ROOM[0], (words.length - at - 1) / ROOM[1]) - (/[.,]/.test(words[at - 1]!) ? SENTENCE_BONUS : 0);
  const at = gaps.reduce((a, b) => (cost(b) < cost(a) ? b : a));
  return `${words.slice(0, at)}\\n${words.slice(at + 1)}`;
}

const id = (name: string) => `Say${name[0]!.toUpperCase()}${name.slice(1)}`;
for (const [dir, kind] of [[FULL, "wav"], [SMALL, "ogg"]] as const) writeFileSync(join(dir, "voice.xml"), `<resources>\n<audios>\n${names.map((n) => `    <audio id="${id(n)}" filename="${n}.${kind}"/>`).join("\n")}\n</audios>\n</resources>\n`);
writeFileSync(join(here, "..", "source", "Lines.mc"), `// Written by voice/speak.ts.
import Toybox.Lang;

// In the order of voice/lines.json: the recordings, their words, whether the Keeper says them and how many ms they last.
function spokenLines() as Array<ResourceId> {
    return [${names.map((n) => `Rez.Audios.${id(n)}`).join(", ")}] as Array<ResourceId>;
}
enum { ${names.map((n) => `SAY_${n.toUpperCase()}`).join(", ")} }
const SPOKEN = [${names.map((n) => JSON.stringify(rows(lines[n]![1])).replaceAll("\\\\n", "\\n")).join(", ")}] as Array<String>;
const KEEPER_SAYS = [${names.map((n) => lines[n]![0] === "keeper").join(", ")}] as Array<Boolean>;
const SPOKEN_MS = [${lasts.join(", ")}] as Array<Number>;
`);
console.log((lasts.reduce((a, b) => a + b) / 1000).toFixed(1), "s in all");
