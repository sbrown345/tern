import { join } from "node:path";

const game = join(import.meta.dir, "..");
export const RESOURCES = join(game, "resources", "audio");
export const PRIVATE = join(game, "..", ".cache", "tern-sounds");
export const FILES = join(game, "audio", "files.json");
export type Files = Record<string, { rate: number; samples: number; sha256: string }>;
