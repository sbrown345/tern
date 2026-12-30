import { mkdirSync, writeFileSync } from "node:fs";
import { join } from "node:path";

const game = join(import.meta.dir, "..");
export const RESOURCES = join(game, "resources", "audio");
export const PRIVATE = join(game, "..", ".cache", "tern-sounds");
export const FILES = join(game, "audio", "files.json");
// The level backgrounds and the speech, for a jungle to pick one of: as they were made, or small enough for the store.
export const FULL = join(game, "sound", "full");
export const SMALL = join(game, "sound", "small");
export type Files = Record<string, { rate: number; samples: number; sha256: string }>;

const FULL_RATE = 24000, SMALL_RATE = 16000, REACH = 32, KEPT_OF_BAND = 0.95;

function smaller(samples: Float32Array) {
  const step = FULL_RATE / SMALL_RATE, band = KEPT_OF_BAND / step;
  return Float32Array.from({ length: Math.floor(samples.length / step) }, (_, i) => {
    const at = i * step;
    let sum = 0, weights = 0;
    for (let k = Math.ceil(at - REACH); k <= at + REACH; k++) {
      const x = k - at, weight = (x === 0 ? 1 : Math.sin(Math.PI * band * x) / (Math.PI * band * x)) * Math.cos((Math.PI * x) / (2 * REACH + 2)) ** 2;
      sum += weight * (samples[k] ?? 0);
      weights += weight;
    }
    return sum / weights;
  });
}

export const isBed = (name: string) => name.startsWith("bed");

// Puts one sound where a build looks for it. A level's background goes there twice, as it is and at a lower rate.
export function put(name: string, wav: Uint8Array, encodeWav: (samples: Float32Array, rate: number) => Uint8Array) {
  if (!isBed(name)) return writeFileSync(join(RESOURCES, `${name}.wav`), wav);
  const data = new DataView(wav.buffer, wav.byteOffset + 44, wav.byteLength - 44);
  const samples = Float32Array.from({ length: data.byteLength / 2 }, (_, i) => data.getInt16(2 * i, true) / 32768);
  for (const [dir, sound] of [[FULL, wav], [SMALL, encodeWav(smaller(samples), SMALL_RATE)]] as const) {
    mkdirSync(dir, { recursive: true });
    writeFileSync(join(dir, `${name}.wav`), sound);
  }
}
