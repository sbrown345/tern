// Photographs of the coolant hall all the way round, without the metal, for mirror_sheets.py: bun demos/tern/art/cast/hall.ts tern.prg
import { begin, play } from "../../../kitbash/state.ts";
import { setPath } from "../../../../src/sim/debug.ts";

const COOLANT_HALL = "10";
const { session } = play(process.argv[2]!);
begin(session, COOLANT_HALL);
session.run("wait 3s; call view.skip; frames 2");
setPath(session.sim, "view.world.script.silver", "null");
for (let heading = 0; heading < 360; heading += 15) session.run(`call view.hold 9.5 7.5 ${heading}.0 0.0; frames 2; shot out/hall/h-${heading}.png`);
if (session.sim.crash) throw new Error(JSON.stringify(session.sim.crash));
