import { readFileSync } from "node:fs";
import { join } from "node:path";

const names = /for name in \(([^)]*)\)/.exec(readFileSync(join(import.meta.dir, "../art/plan.py"), "utf8"));
if (!names) throw new Error("art/plan.py lists no levels");
export const LEVELS = [...names[1]!.matchAll(/"(\w+)"/g)].map((m) => m[1]!);
export const WORKSHOP = LEVELS.indexOf("workshop");
