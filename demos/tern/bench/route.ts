import { readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { MFloat, resolvePath, type Session } from "monkeyjump";
import { play } from "../../kitbash/state.ts";
import { LEVELS } from "./levels.ts";

// bun demos/tern/bench/route.ts Tern.prg level [steps.txt] [loud]
// Plays a level to its exit by where to go, not by recorded buttons, which end up elsewhere as soon as a frame takes a little longer. Writes what it did as steps for `mj record`.
//
// A route such as stores.txt has one move a line: to X Y, dash X Y, which does not stop to fight, round N, which walks east until a level's rooms have come round so often, face DEGREES, through DEGREES, which walks that way until a link has put the player somewhere else, press, swipe, down, skip, wait MS, fight, which can go on until PATH > NUMBER, blast X Y, which turns to a wall and sends charges at it until it is open, shoot PATH STATE, which fires at what is there until its state is that, until PATH < NUMBER, and mark THING..., which waits for time to slow and taps what is named: charge, or drum and which.

const TICK_MS = 100;
const PATIENCE = 200;
const NEAR = 0.18;
const FACED = 0.03;
const STEERS = 3;
const WALKS_WITHIN = 0.5;
const AIMED = 0.12;
const TAPS_AFTER_MS = 500;
const TAPS_APART_MS = 300;
const DRUM_MIDDLE = 0.35;
const LEAP_SQUARES = 1;
const LAUNCHER = 1;
const THINKS = 1;
const WON = 2;

type Machine = { x: number; y: number; far: number };

export class Player {
  readonly steps: string[] = [];

  constructor(readonly session: Session, readonly level: number) {}

  run(step: string) {
    if (this.session.sim.crash) return;
    this.steps.push(step);
    this.session.run(step);
  }

  read(path: string): number {
    const value = resolvePath(this.session.sim, path);
    return value instanceof MFloat ? value.v : Number(value);
  }

  world(path: string): number {
    return this.read(`view.world.${path}`);
  }

  // Whether there is nothing left to play: the exit is reached or the player is dead.
  get over(): boolean {
    return !!this.session.sim.crash || resolvePath(this.session.sim, "view.world") === null || this.read("view.number") !== this.level || this.world("over") !== 0;
  }

  get won(): boolean {
    return !this.session.sim.crash && (this.read("view.number") !== this.level || this.world("over") === WON);
  }

  // Whether time stands still for marks, which walking and fighting leave to the next move.
  get slow(): boolean {
    return this.world("script.rush.phase") === THINKS;
  }

  begin(loud = false) {
    this.run("wait 1s");
    if (loud) this.run("call view.turnSound");
    this.run(`call view.begin ${this.level} false`);
    while (!this.session.sim.crash && resolvePath(this.session.sim, "view.walls") === null) this.tick();
  }

  play(route: string) {
    for (const line of route.split("\n").map((l) => l.trim()).filter(Boolean)) {
      if (this.over) return;
      if (!this.#move(line) && !this.over) throw new Error(`${LEVELS[this.level]}: gave up on "${line}" at ${this.world("x").toFixed(1)} ${this.world("y").toFixed(1)}`);
    }
  }

  tick() {
    this.run(`wait ${TICK_MS}ms`);
  }

  #move(line: string): boolean {
    const [what, ...rest] = line.split(/\s+/);
    if (what === "to") return this.#go(Number(rest[0]), Number(rest[1]));
    if (what === "dash") return this.#go(Number(rest[0]), Number(rest[1]), false);
    if (what === "round") return this.#until(() => this.world("script.rounds.many") >= Number(rest[0]) || (this.#toward(Math.PI / 2, 1), false));
    if (what === "face") return this.#until(() => this.#toward((Number(rest[0]) * Math.PI) / 180, 0) < FACED);
    if (what === "through") return this.#through((Number(rest[0]) * Math.PI) / 180);
    if (what === "press") return this.run("press start"), true;
    if (what === "swipe") return this.run("call view.swipe"), true;
    if (what === "down") return this.run("call view.swipeDown"), true;
    if (what === "skip") return this.run("call view.skip"), true;
    if (what === "fight" && rest.length > 0) return this.#until(() => this.world(rest[0]!) > Number(rest[2]) || (this.#fight(), false));
    if (what === "fight") return this.#fight();
    if (what === "shoot") return this.#shoot(rest[0]!, Number(rest[1]));
    if (what === "blast") return this.#blast(Number(rest[0]), Number(rest[1]));
    if (what === "until") return this.#until(() => (rest[1] === "<" ? this.world(rest[0]!) < Number(rest[2]) : this.world(rest[0]!) > Number(rest[2])));
    if (what === "mark") return this.#mark(rest);
    if (what === "wait") {
      for (let ms = 0; ms < Number(rest[0]); ms += TICK_MS) this.tick();
      return true;
    }
    throw new Error(`no such move: ${line}`);
  }

  #until(done: () => boolean): boolean {
    let ticks = 0;
    while (!this.over && !done() && ticks++ < PATIENCE) this.tick();
    if (!this.over) this.#control(0, 0);
    return ticks <= PATIENCE;
  }

  #control(walk: number, turn: number) {
    // A scene lets go of both.
    if (walk !== this.world("walk")) this.run(`set view.world.walk ${walk.toFixed(1)}`);
    if (turn !== this.world("turn")) this.run(`set view.world.turn ${turn.toFixed(2)}`);
  }

  // Turns to a heading, and walks once it is about right. Returns how far off it is.
  #toward(heading: number, walk: number): number {
    const off = Math.atan2(Math.sin(heading - this.world("heading")), Math.cos(heading - this.world("heading")));
    this.#control(Math.abs(off) < WALKS_WITHIN ? walk : 0, Math.max(-1, Math.min(1, off * STEERS)));
    return Math.abs(off);
  }

  #go(x: number, y: number, fights = true): boolean {
    return this.#until(() => {
      if (fights && this.#nearest()) this.#fight();
      if (this.over || this.slow) return true;
      const [dx, dy] = [x - this.world("x"), y - this.world("y")];
      if (Math.hypot(dx, dy) < NEAR) return true;
      this.#toward(Math.atan2(dx, dy), 1);
      return false;
    });
  }

  #through(heading: number): boolean {
    let [x, y] = [this.world("x"), this.world("y")];
    return this.#until(() => {
      const [wasX, wasY] = [x, y];
      [x, y] = [this.world("x"), this.world("y")];
      if (Math.hypot(x - wasX, y - wasY) > LEAP_SQUARES) return true;
      this.#toward(heading, 1);
      return false;
    });
  }

  #nearest(): Machine | undefined {
    const many = (resolvePath(this.session.sim, "view.world.monsters") as unknown[]).length;
    return Array.from({ length: many }, (_, i) => i)
      .filter((i) => this.#flag(i, "awake") && this.#flag(i, "sees") && this.world(`monsters[${i}].dyingFor`) < 0)
      .map((i) => ({ x: this.world(`monsters[${i}].x`) - this.world("x"), y: this.world(`monsters[${i}].y`) - this.world("y") }))
      .map(({ x, y }) => ({ x, y, far: Math.hypot(x, y) }))
      .sort((a, b) => a.far - b.far)[0];
  }

  #flag(machine: number, name: string): boolean {
    return resolvePath(this.session.sim, `view.world.monsters[${machine}].${name}`) === true;
  }

  #fight(): boolean {
    return this.#until(() => {
      const at = this.#nearest();
      if (!at || this.slow) return true;
      if (this.#toward(Math.atan2(at.x, at.y), 0) < AIMED && resolvePath(this.session.sim, "view.world.armed") === true) this.run("press start");
      return false;
    });
  }

  #shoot(at: string, state: number): boolean {
    return this.#until(() => {
      if (this.world(`${at}.state`) === state) return true;
      if (this.#toward(Math.atan2(this.world(`${at}.x`) - this.world("x"), this.world(`${at}.y`) - this.world("y")), 0) < AIMED) this.run("press start");
      return false;
    });
  }

  #blast(x: number, y: number): boolean {
    const many = (resolvePath(this.session.sim, "view.world.doors") as unknown[]).length;
    const door = Array.from({ length: many }, (_, i) => `doors[${i}]`).find((d) => this.world(`${d}.x`) === x && this.world(`${d}.y`) === y);
    if (!door) throw new Error(`no wall to blast at ${x} ${y}`);
    const drum = this.world("weapon");
    this.run(`set view.world.weapon ${LAUNCHER}`);
    const opened = this.#until(() => {
      if (this.world(`${door}.open`) >= 1) return true;
      const off = this.#toward(Math.atan2(x + 0.5 - this.world("x"), y + 0.5 - this.world("y")), 0);
      if (off < FACED && this.world("rockets") > 0 && (resolvePath(this.session.sim, "view.world.flying") as unknown[]).length === 0) this.run("press start");
      return false;
    });
    this.run(`set view.world.weapon ${drum}`);
    return opened;
  }

  #mark(things: string[]): boolean {
    if (!this.#until(() => this.slow)) return false;
    this.run(`wait ${TAPS_AFTER_MS}ms`);
    for (const thing of things) {
      const on = thing === "charge" ? "script.rush.charge" : `barrels[${thing.slice("drum".length) || 0}]`;
      const height = thing === "charge" ? this.world(`${on}.z`) : DRUM_MIDDLE;
      const view = (name: string) => this.read(`view.walls.${name}`);
      const [dx, dy] = [this.world(`${on}.x`) - view("x"), this.world(`${on}.y`) - view("y")];
      const scale = view("focal") / (dx * view("sin") + dy * view("cos"));
      this.run(`tap ${Math.round(view("middle") + (dx * view("cos") - dy * view("sin")) * scale)} ${Math.round(view("horizon") + (view("eye") - height) * scale)}`);
      this.run(`wait ${TAPS_APART_MS}ms`);
    }
    return true;
  }
}

export const routeOf = (level: string) => readFileSync(join(import.meta.dir, `${level}.txt`), "utf8");

if (import.meta.main) {
  const [prg, level, out, loud] = process.argv.slice(2);
  if (!prg || !level || !LEVELS.includes(level)) throw new Error(`bun demos/tern/bench/route.ts Tern.prg ${LEVELS.join("|")} [steps.txt]`);
  const player = new Player(play(prg).session, LEVELS.indexOf(level));
  player.begin(loud === "loud");
  player.play(routeOf(level));
  if (out) writeFileSync(out, player.steps.join("; "));
  const { crash, clock } = player.session.sim;
  console.log(`${level}: ${crash ? `crashed: ${JSON.stringify(crash).slice(0, 600)}` : player.won ? "reached the exit" : "did not reach the exit"} after ${(clock / 1e6).toFixed(1)} s`);
  if (!player.won) process.exit(1);
}
