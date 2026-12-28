import { join } from "node:path";
import { LEVELS } from "./levels.ts";
import { routeOf } from "./route.ts";

// bun demos/tern/bench/routes.ts
// Writes the routes of the story's levels for source/Pilot.mc, which plays them on the watch. Run it after changing a route.

const OFF_STORY = ["trial", "workshop"];
const names = LEVELS.filter((l) => !OFF_STORY.includes(l));
const lines = (level: string) => routeOf(level).split("\n").map((l) => l.trim()).filter(Boolean).map((l) => `${l};`).join("");
const escaped = (text: string) => text.replaceAll("<", "&lt;").replaceAll(">", "&gt;");
const id = (level: string) => `Route_${level}`;

const dir = join(import.meta.dir, "../pilot");
await Bun.write(join(dir, "resources/routes.xml"), `<strings>\n${names.map((l) => `    <string id="${id(l)}">${escaped(lines(l))}</string>`).join("\n")}\n</strings>\n`);
await Bun.write(join(dir, "source/Routes.mc"), `import Toybox.Lang;\n\n// Written by bench/routes.ts.\n(:debug)\nfunction pilotRoutes() as Array<ResourceId> {\n    return [${names.map((l) => `Rez.Strings.${id(l)}`).join(", ")}] as Array<ResourceId>;\n}\n`);
