import { createHash } from "node:crypto";
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { encodeWav } from "monkeyjump";
import { type Files, FILES, FULL, isBed, PRIVATE, put, RESOURCES, SMALL } from "./soundfiles.ts";

// bun game/art/sounds.ts
// Gets Tern's sounds ready for the watch: the takes in tern-sounds, which ../audio/sounds.json and ../audio/layers.json say how to ask for again, into ../resources/audio, ../sound, ../audio/files.json and ../source/Heard.mc.
// Run getsounds.ts first. Afterwards commit and push what changed in .cache/tern-sounds too.

const EFFECT_RATE = 32000, BED_RATE = 24000;
const here = import.meta.dir, takes = join(PRIVATE, "takes");
type Take = { bed?: number[]; loud: number; most_ms?: number; takes?: number; also?: string; asked?: string; layers?: Layer[][] };
// A take, how many ms in it starts, how loud and how fast it is, and how long it goes on. The watch plays one sound at a time, so a shot and what it hits are one.
type Layer = [string, number, number, number, number?];
const sounds = JSON.parse(readFileSync(join(here, "..", "audio", "sounds.json"), "utf8")) as Record<string, Take>;
mkdirSync(join(PRIVATE, "watch"), { recursive: true });

function decoded(name: string, rate: number, filters: string) {
  const run = Bun.spawnSync(["ffmpeg", "-v", "error", "-i", join(takes, `${name}.flac`), "-af", filters, "-ac", "1", "-ar", String(rate), "-f", "f32le", "-"]);
  if (!run.success) throw new Error(`${name}: ${run.stderr.toString()}`);
  return new Float32Array(new Uint8Array(run.stdout).buffer);
}
const most = (v: Float32Array) => v.reduce((m, x) => Math.max(m, Math.abs(x)), 1e-9);

// The loudest tenth of a second, as that is how loud a short sound seems.
function loudest(v: Float32Array, rate: number) {
  const n = Math.min(v.length, rate / 10);
  let sum = 0, best = 0;
  v.forEach((x, i) => {
    sum += x * x - (i >= n ? v[i - n]! ** 2 : 0);
    best = Math.max(best, sum);
  });
  return Math.sqrt(best / n);
}

// Bends what would clip.
const soft = (x: number) => (Math.abs(x) < 0.7 ? x : Math.sign(x) * (0.7 + 0.28 * Math.tanh((Math.abs(x) - 0.7) / 0.28)));

const LEAD_S = 0.004, QUIET = 0.012;
function trimmed(name: string, most_ms = Infinity) {
  const raw = decoded(name, EFFECT_RATE, "highpass=f=70");
  const quiet = QUIET * most(raw);
  const first = Math.max(0, raw.findIndex((x) => Math.abs(x) > 3 * quiet) - LEAD_S * EFFECT_RATE);
  const last = raw.findLastIndex((x) => Math.abs(x) > quiet);
  return raw.slice(first, Math.min(last, first + (most_ms / 1000) * EFFECT_RATE));
}

function mixed(layers: Layer[]) {
  const all = layers.map(([name, at, gain, speed, most_ms]) => {
    const v = trimmed(name, most_ms), much = gain / loudest(v, EFFECT_RATE);
    const read = (i: number) => (v[Math.floor(i)] ?? 0) * (1 - (i % 1)) + (v[Math.floor(i) + 1] ?? 0) * (i % 1);
    return { from: Math.round((at / 1000) * EFFECT_RATE), v: Float32Array.from({ length: Math.floor(v.length / speed) }, (_, i) => read(i * speed) * much) };
  });
  const out = new Float32Array(Math.max(...all.map(({ from, v }) => from + v.length)));
  for (const { from, v } of all) v.forEach((x, i) => (out[from + i]! += x));
  return out;
}

function effect(name: string, { loud, most_ms = Infinity, layers }: Take, take = 0) {
  const kept = layers ? mixed(layers[take]!).slice(0, (most_ms / 1000) * EFFECT_RATE) : trimmed(name, most_ms);
  const gain = loud / loudest(kept, EFFECT_RATE), fadeIn = 0.002 * EFFECT_RATE, fadeOut = Math.min(0.12 * EFFECT_RATE, kept.length / 4);
  return kept.map((x, i) => soft(x * gain) * Math.min(1, i / fadeIn, (kept.length - 1 - i) / fadeOut));
}

// Comes up gently, as it starts anew after every other sound, and after itself. The two together are the hole in it that is heard each time.
const RISES_S = 0.3, FALLS_S = 0.1, BED_MOST = 0.3;
function bed(name: string, { loud }: Take) {
  const raw = decoded(name, BED_RATE, "highpass=f=70,acompressor=threshold=-35dB:ratio=3:attack=80:release=600");
  const gain = loud / Math.sqrt(raw.reduce((s, x) => s + x * x, 0) / raw.length), rises = RISES_S * BED_RATE, falls = FALLS_S * BED_RATE;
  return raw.map((x, i) => Math.tanh((x * gain) / BED_MOST) * BED_MOST * Math.sin((Math.PI / 2) * Math.min(1, i / rises, (raw.length - 1 - i) / falls)));
}

// A sound that is often heard has other takes: shot2 after shot.
for (const [name, it] of Object.entries(sounds)) for (let n = 2; n <= (it.takes ?? 1); n++) sounds[name + n] = { ...it, takes: undefined, also: name };
const names = Object.keys(sounds), lasts = new Map<string, number>(), files: Files = {};
// The engine asks for Silence by name, and here that is the first level's bed.
const id = (name: string) => (sounds[name]!.bed?.includes(0) ? "Silence" : name[0]!.toUpperCase() + name.slice(1));
for (const name of names) {
  const it = sounds[name]!, rate = it.bed ? BED_RATE : EFFECT_RATE;
  const made = it.bed ? bed(name, it) : effect(name, it, it.also ? Number(name.slice(it.also.length)) - 1 : 0);
  const wav = encodeWav(made, rate);
  put(name, wav, encodeWav);
  writeFileSync(join(PRIVATE, "watch", `${name}.wav`), wav);
  files[name] = { rate, samples: made.length, sha256: createHash("sha256").update(wav).digest("hex") };
  lasts.set(name, Math.round((1000 * made.length) / rate));
  console.log(name.padEnd(12), `${lasts.get(name)} ms`.padStart(9), `peak ${most(made).toFixed(2)}`);
}
writeFileSync(FILES, `{\n${names.map((n) => `  ${JSON.stringify(n)}: ${JSON.stringify(files[n])}`).join(",\n")}\n}\n`);
const listed = (some: string[]) => `<resources>\n    <!-- If the build can't find these .wav files, run: bun game/art/getsounds.ts -->\n    <audios>\n${some.map((n) => `        <audio id="${id(n)}" filename="${n}.wav"/>`).join("\n")}\n    </audios>\n</resources>\n`;
writeFileSync(join(RESOURCES, "own.xml"), listed(names.filter((n) => !isBed(n))));
for (const dir of [FULL, SMALL]) writeFileSync(join(dir, "beds.xml"), listed(names.filter(isBed)));

// In the order of the engine's CUE_ numbers, then Tuning.mc's.
const effects = names.filter((n) => !sounds[n]!.bed && !sounds[n]!.also), beds = names.filter((n) => sounds[n]!.bed);
const takesOf = (n: string) => [n, ...names.filter((other) => sounds[other]!.also === n)];
const under: string[] = [];
for (const n of beds) for (const level of sounds[n]!.bed!) under[level] = n;
writeFileSync(join(here, "..", "source", "Heard.mc"), `// Written by art/sounds.ts.
import Toybox.Audio;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

const CUE_MS = [${effects.map((n) => Math.max(...takesOf(n).map((take) => lasts.get(take)!))).join(", ")}] as Array<Number>;
const BED_MS = ${lasts.get(beds[0]!)};

// The app's own sounds, from CUE_MORE on.
function moreCues() as Array<ResourceId> {
    return [${effects.slice(effects.indexOf("drip")).map((n) => `Rez.Audios.${id(n)}`).join(", ")}] as Array<ResourceId>;
}

// Other takes of a sound, after its CUE_ number.
function otherTakes() as Array<Array<Number or ResourceId> > {
    return [${effects.flatMap((n, cue) => (sounds[n]!.takes ? [`[${[cue, ...takesOf(n).slice(1).map((take) => `Rez.Audios.${id(take)}`)].join(", ")}]`] : [])).join(", ")}] as Array<Array<Number or ResourceId> >;
}

// What each level sounds like while nothing happens.
function beds() as Array<ResourceId> {
    return [${under.map((n) => `Rez.Audios.${id(n)}`).join(", ")}] as Array<ResourceId>;
}

class Heard extends Sound {
    private var mCue as Number = CUE_NONE;
    private var mUntil as Number = 0;

    private var mTakes as Array<Array<Audio.AudioResource>?> = new [CUE_MS.size()] as Array<Array<Audio.AudioResource>?>;
    private var mTurn as Number = 0;

    function initialize() {
        Sound.initialize();
        if (!plays()) { return; }
        var others = otherTakes();
        for (var i = 0; i < others.size(); i++) {
            var cue = others[i][0] as Number;
            var takes = [Sound.clip(cue)] as Array<Audio.AudioResource>;
            for (var j = 1; j < others[i].size(); j++) { takes.add(WatchUi.loadResource(others[i][j] as ResourceId) as Audio.AudioResource); }
            mTakes[cue] = takes;
        }
    }

    protected function clip(cue as Number) as Audio.AudioResource {
        var takes = mTakes[cue];
        if (takes == null) { return Sound.clip(cue); }
        mTurn = (mTurn + 1) % 6;
        return takes[mTurn % takes.size()];
    }

    // Starting the clip that plays would stop it.
    function play(cue as Number) as Void {
        var now = System.getTimer();
        if (cue == mCue && now < mUntil && mTakes[cue] == null) { return; }
        mCue = cue;
        mUntil = now + lasts(cue);
        Sound.play(cue);
    }

    protected function quietLasts() as Number {
        return BED_MS;
    }

    protected function lasts(cue as Number) as Number {
        return CUE_MS[cue];
    }
}
`);
