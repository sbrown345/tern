import { resolvePath, type Session } from "monkeyjump";

const LEVEL_WIDE = 18;
const SOLID = 0;
const CRATE = 4;

// Where the player is, if that is inside a wall or a crate. An open link lets them stand in the wall it is on.
export function insideWall(session: Session, number: (path: string) => number): string | undefined {
  const at = (path: string) => resolvePath(session.sim, path);
  const [x, y] = [number("view.world.x"), number("view.world.y")];
  if (Number.isNaN(x + y)) return "no place for the player";
  if (at("view.world.staged") === true) return undefined;
  const cell = Math.floor(y) * LEVEL_WIDE + Math.floor(x);
  const what = (at("view.world.level.cells") as number[])[cell];
  if (what !== SOLID && what !== CRATE) return undefined;
  const ends = [0, 1].filter((i) => at(`view.world.script.arms.gates[${i}]`) !== null).map((i) => number(`view.world.script.arms.gates[${i}].inside`));
  return ends.includes(cell) ? undefined : `${x.toFixed(2)}, ${y.toFixed(2)}`;
}
