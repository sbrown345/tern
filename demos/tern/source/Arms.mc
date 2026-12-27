import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

// The gun's other drums, after the engine's own two. All but the charges take cells.
const ARC = 2;
const RIVETS = 3;
const FLARE = 4;
const LINKER = 5;
const EVERY_DRUM = [GUN, LAUNCHER, ARC, RIVETS, FLARE, LINKER] as Array<Number>;
const TAKES = [1, 0, 2, 2, 3, 0] as Array<Number>;
const DRUM_NAMES = ["BOLTS", "CHARGES", "ARC", "RIVETS", "FLARES", "LINKER"] as Array<String>;
const DRUM_COLOURS = [AMMO_COLOUR, ROCKET_COLOUR, 0x70D8FF, 0xFFE0A0, 0x60FF98, 0x90B8FF] as Array<Number>;
const RAY_MOST = 12.0;
const EMPTY_WAIT_MS = 350;

const ARC_REACH = 5.5;
const ARC_JUMPS = 2.8;
const ARC_HITS = 3;
const ARC_MS = 260;
const ARC_WAIT_MS = 620;
const ARC_STUNS_MS = 750;
const ARC_JOINTS = 6;
const ARC_FLICKER_MS = 35;
const ARC_POWER = 4.5;
const ARC_FIRST = 2;

const RIVETS_MANY = 5;
const RIVETS_APART = 0.065;
const RIVETS_WAIT_MS = 760;
const RIVETS_PUSH = 0.22;
const TRACER_MS = 90;
const SPARKS_MS = 320;
const SPARKS_EACH = 3;

const FLARE_SPEED = 5.5;
const FLARE_BURNS_MS = 11000;
const FLARE_FADES_MS = 1200.0;
const FLARE_BITES_MS = 550;
const FLARE_NEAR = 0.85;
const FLARE_WAIT_MS = 900;
const FLARES_MOST = 2;
const FLARE_TAIL = 0.45;
const FLARE_POWER = 4.2;

const LINK_WAIT_MS = 380;
const LINK_MS = 160;
// How near its wall the player goes through, and how far behind it a long frame may have put them.
const LINK_CLEAR = 0.03;
const BETWEEN = 0.49 - RADIUS;
const LINK_DEEPEST = 0.5;
const LINK_LEADS = 2.4;

// How far to the right of the player the gun's shots leave it.
const DRUM_ASIDE = 0.035;
// Of a charge in flight: from its middle to either end, and half as wide as it is.
const CHARGE_HALF = 0.17;
const CHARGE_WIDE = 0.11;
const CHARGE_ROLLS = 5.0;

// A flare, in the air or where it stuck.
class Burner {
    var x as Float;
    var y as Float;
    var z as Float;
    var dx as Float;
    var dy as Float;
    var age as Number = 0;
    var gone as Float = 0.0;
    var stuck as Boolean = false;
    var on as Monster?;
    var bites as Number = FLARE_BITES_MS;

    function initialize(x_ as Float, y_ as Float, z_ as Float, dx_ as Float, dy_ as Float) {
        x = x_;
        y = y_;
        z = z_;
        dx = dx_;
        dy = dy_;
    }

    function power() as Float {
        var left = FLARE_BURNS_MS - age;
        return (left < FLARE_FADES_MS ? left / FLARE_FADES_MS : 1.0) * (0.86 + 0.14 * Math.sin(age / 47.0).toFloat());
    }
}

// What the gun does with its other drums, and what that leaves in a level.
class Arms {
    var gates as Array<Gate?> = [null, null] as Array<Gate?>;
    var burners as Array<Burner> = [] as Array<Burner>;
    private var mStory as Story;
    // Which end the next shot puts up.
    var end as Number = 0;
    // What a shot went through or hit, each x, y and height, and for how much longer it shows. Of `mBolt` each is joined to the one before it and the first to the gun, of `mSparks` each to the gun.
    private var mBolt as Array<Array<Float> > = [] as Array<Array<Float> >;
    private var mBoltFor as Number = 0;
    private var mBoltKind as Number = ARC;
    private var mSparks as Array<Array<Float> > = [] as Array<Array<Float> >;
    private var mSparksFor as Number = 0;
    // Whether the rivets are yet to be seen, however long the frame since they left.
    private var mFresh as Boolean = false;

    function initialize(story as Story) {
        mStory = story;
    }

    function linked() as Boolean {
        return gates[0] != null && gates[1] != null;
    }

    // Returns how many ms the drum takes to be ready again.
    function shoot(world as World) as Number {
        var weapon = world.weapon;
        if (world.ammo < TAKES[weapon]) {
            world.sound(CUE_EMPTY);
            return EMPTY_WAIT_MS;
        }
        if (weapon == LINKER) {
            link(world);
            return LINK_WAIT_MS;
        }
        world.ammo -= TAKES[weapon];
        if (weapon == FLARE) {
            if (burners.size() >= FLARES_MOST) { burners.remove(burners[0]); }
            burners.add(new Burner(world.x, world.y, world.z + FLIGHT_HEIGHT, Math.sin(world.heading).toFloat(), Math.cos(world.heading).toFloat()));
            world.sound(CUE_FLARE);
            world.hear();
            return FLARE_WAIT_MS;
        }
        world.lightFor = LIGHT_MS;
        world.flashes = weapon == ARC ? ARC_LIGHT : MUZZLE_LIGHT;
        if (weapon == RIVETS) { world.flash = FLASH_MS; }
        world.sound(weapon == ARC ? CUE_ARC : CUE_RIVETS);
        through(world, weapon);
        world.hear();
        return weapon == ARC ? ARC_WAIT_MS : RIVETS_WAIT_MS;
    }

    // Shoots from the player, or from the other end of a link that they aim into.
    function through(world as World, weapon as Number) as Void {
        var x = world.x;
        var y = world.y;
        var heading = world.heading;
        var goes = false;
        var s = Math.sin(heading).toFloat();
        var c = Math.cos(heading).toFloat();
        var ray = cast(world, x, y, s, c, RAY_MOST);
        var into = met(ray, x + s * ray[0], y + c * ray[0]);
        if (into != null) {
            var to = into.carry(other(into), x + s * ray[0], y + c * ray[0], s, c, false);
            world.x = to[0] + 0.05 * to[2];
            world.y = to[1] + 0.05 * to[3];
            world.heading = Math.atan2(to[2], to[3]).toFloat();
            goes = true;
        }
        if (weapon == ARC) {
            arc(world);
        } else if (weapon == RIVETS) {
            scatter(world);
        } else if (goes) {
            bolt(world);
        }
        if (goes && weapon != GUN) {
            // Only as far as the link shows from here.
            mBolt = [[x + s * ray[0], y + c * ray[0], GATE_UP] as Array<Float>] as Array<Array<Float> >;
            mSparks = mBolt;
        }
        world.x = x;
        world.y = y;
        world.heading = heading;
        if (weapon == GUN && !goes) { mStory.struck(world); }
    }

    private function bolt(world as World) as Void {
        var m = world.aimed();
        if (m != null) {
            world.strike(m, 1);
        } else {
            blow(world);
        }
    }

    // Sets off the canister in the sights, or tells the story what was hit instead.
    private function blow(world as World) as Void {
        var b = world.barrelBefore(null);
        if (b != null) {
            b.fuse = 0;
        } else {
            mStory.struck(world);
        }
    }

    // Lightning, from one machine on to the next.
    private function arc(world as World) as Void {
        mBolt = [] as Array<Array<Float> >;
        mBoltFor = ARC_MS;
        mBoltKind = ARC;
        var s = Math.sin(world.heading).toFloat();
        var c = Math.cos(world.heading).toFloat();
        var m = world.aimed();
        if (m == null || (m.x - world.x) * s + (m.y - world.y) * c > ARC_REACH) {
            var far = cast(world, world.x, world.y, s, c, ARC_REACH)[0];
            mBolt.add([world.x + s * far, world.y + c * far, world.z + EYE] as Array<Float>);
            blow(world);
            return;
        }
        var struck = [] as Array<Monster>;
        while (m != null && struck.size() < ARC_HITS) {
            mBolt.add([m.x, m.y, m.z + MONSTER_HEIGHT[m.kind]] as Array<Float>);
            struck.add(m);
            world.strike(m, struck.size() == 1 ? ARC_FIRST : 1);
            m.painFor = ARC_STUNS_MS;
            var next = null as Monster?;
            var nearest = ARC_JUMPS;
            for (var i = 0; i < world.monsters.size(); i++) {
                var n = world.monsters[i];
                if (n.dyingFor >= 0 || struck.indexOf(n) >= 0) { continue; }
                var gap = Math.sqrt((n.x - m.x) * (n.x - m.x) + (n.y - m.y) * (n.y - m.y)).toFloat();
                if (gap >= nearest || !world.level.clear(m.x, m.y, m.z + CHEST, n.x, n.y, n.z + CHEST, world.doors)) { continue; }
                nearest = gap;
                next = n;
            }
            m = next;
        }
    }

    // A handful of rivets, which throw back what they hit.
    private function scatter(world as World) as Void {
        mSparks = [] as Array<Array<Float> >;
        mSparksFor = SPARKS_MS;
        mFresh = true;
        var struck = [] as Array<Monster>;
        var times = [] as Array<Number>;
        for (var i = 0; i < RIVETS_MANY; i++) {
            var way = world.heading + (i - RIVETS_MANY / 2 + (Math.rand() % 100 - 50) / 160.0) * RIVETS_APART;
            var s = Math.sin(way).toFloat();
            var c = Math.cos(way).toFloat();
            var far = cast(world, world.x, world.y, s, c, RAY_MOST)[0];
            var hit = null as Monster?;
            for (var k = 0; k < world.monsters.size(); k++) {
                var m = world.monsters[k];
                var ahead = (m.x - world.x) * s + (m.y - world.y) * c;
                if (m.dyingFor >= 0 || ahead < 0.2 || ahead > far || ((m.x - world.x) * c - (m.y - world.y) * s).abs() > MONSTER_SIZE[m.kind] / 2) { continue; }
                far = ahead;
                hit = m;
            }
            mSparks.add([world.x + s * far, world.y + c * far, world.z + EYE + (i * 2 % 5 - 2) * 0.035 * far] as Array<Float>);
            if (hit == null) { continue; }
            var known = struck.indexOf(hit);
            if (known < 0) {
                struck.add(hit);
                times.add(1);
            } else {
                times[known]++;
            }
        }
        for (var i = 0; i < struck.size(); i++) {
            var m = struck[i];
            var dx = m.x - world.x;
            var dy = m.y - world.y;
            var far = Math.sqrt(dx * dx + dy * dy).toFloat() + 0.01;
            world.strike(m, times[i]);
            m.push(dx / far, dy / far, RIVETS_PUSH * times[i]);
        }
        if (struck.size() == 0) { blow(world); }
    }

    // Puts the next end of the link on the wall ahead.
    private function link(world as World) as Void {
        var s = Math.sin(world.heading).toFloat();
        var c = Math.cos(world.heading).toFloat();
        var level = world.level;
        var ray = cast(world, world.x, world.y, s, c, RAY_MOST);
        mBolt = [[world.x + s * ray[0], world.y + c * ray[0], GATE_UP] as Array<Float>] as Array<Array<Float> >;
        mBoltFor = LINK_MS;
        mBoltKind = LINKER;
        var made = null as Gate?;
        if (level.flat && level.train == null && ray[1] >= 0) {
            var side = ray[1].toNumber();
            // Not over a crate or a drum of fuel, as the player would come out in it.
            if (world.floorAt(ray[2] + 0.5 + FACES_X[side], ray[3] + 0.5 + FACES_Y[side])) { made = gate(level, ray[2].toNumber(), ray[3].toNumber(), side); }
        }
        if (made == null) {
            world.say(level.flat && level.train == null ? "IT WON'T HOLD THERE" : "TOO UNEVEN FOR A LINK");
            world.sound(CUE_LOCKED);
            return;
        }
        leave(gates[end], world);
        gates[end] = made;
        end = 1 - end;
        world.flashes = ARC_LIGHT;
        world.lightFor = LIGHT_MS;
        world.sound(CUE_LINK);
    }

    // Puts a player who stands in either end back in front of its wall.
    function stepOut(world as World) as Void {
        leave(gates[0], world);
        leave(gates[1], world);
    }

    private function leave(old as Gate?, world as World) as Void {
        if (old == null) { return; }
        var cell = world.y.toNumber() * LEVEL_WIDE + world.x.toNumber();
        if (cell != old.cell && cell != old.inside) { return; }
        var short = RADIUS + 0.01 - old.out(world.x, world.y);
        if (short <= 0) { return; }
        world.x += short * old.facesX;
        world.y += short * old.facesY;
    }

    // On one side of a solid square, or null where nothing holds it: on glass, on what a hand can press or where the other end is.
    private function gate(level as Level, column as Number, row as Number, side as Number) as Gate? {
        var held = gates[1 - end];
        if (held != null && held.inside == row * LEVEL_WIDE + column && held.side == side || mStory.isProp(column, row)) { return null; }
        // One wall can be in the lists alone, with the loft over it and with the wall beside it.
        var all = [] as Array<Number>;
        for (var i = 0; i < level.walls.size(); i++) {
            var f = level.walls[i];
            var long = f >> 12 & 3;
            if ((f >> 10 & 3) != side || long == 0 || (f >> 24 & 7) != 0) { continue; }
            var x = f & 31;
            var y = f >> 5 & 31;
            var fits = side == 0 ? y == row && x <= column && column < x + long : side == 1 ? y == row + 1 && x - long <= column && column < x : side == 2 ? x == column && y - long <= row && row < y : x == column + 1 && y <= row && row < y + long;
            if (!fits) { continue; }
            if (level.parts[f >> 14 & 31] == SPACE_PART) { return null; }
            all.add(i);
        }
        return all.size() == 0 ? null : new Gate(end, column, row, side, all, level);
    }

    function other(gate as Gate) as Gate {
        return gates[1 - gate.which] as Gate;
    }

    // The open end that a ray meets, or null.
    private function met(ray as Array<Float>, x as Float, y as Float) as Gate? {
        if (!linked() || ray[1] < 0) { return null; }
        for (var i = 0; i < 2; i++) {
            var g = gates[i] as Gate;
            if (g.inside == ray[3].toNumber() * LEVEL_WIDE + ray[2].toNumber() && g.side == ray[1].toNumber() && g.along(x, y).abs() < GATE_WIDE) { return g; }
        }
        return null;
    }

    // How far off the first thing is that stops a shot, up to `most`, then the side that a solid square meets it with, or -1, and that square.
    function cast(world as World, x as Float, y as Float, dx as Float, dy as Float, most as Float) as Array<Float> {
        var level = world.level;
        var column = x.toNumber();
        var row = y.toNumber();
        var stepX = dx > 0 ? 1 : -1;
        var stepY = dy > 0 ? 1 : -1;
        var acrossX = dx.abs() < 0.0001 ? 9999.0 : 1 / dx.abs();
        var acrossY = dy.abs() < 0.0001 ? 9999.0 : 1 / dy.abs();
        var nextX = (dx > 0 ? column + 1 - x : x - column) * acrossX;
        var nextY = (dy > 0 ? row + 1 - y : y - row) * acrossY;
        while (true) {
            var far = nextX < nextY ? nextX : nextY;
            if (far >= most) { return [most, -1.0, 0.0, 0.0] as Array<Float>; }
            var side = 0;
            if (nextX < nextY) {
                column += stepX;
                nextX += acrossX;
                side = dx > 0 ? 2 : 3;
            } else {
                row += stepY;
                nextY += acrossY;
                side = dy > 0 ? 0 : 1;
            }
            var what = level.cells[row * LEVEL_WIDE + column];
            if (what == CELL_SOLID) { return [far, side.toFloat(), column.toFloat(), row.toFloat()] as Array<Float>; }
            if (what < 0 || what >= CELL_DOOR && world.doors[what - CELL_DOOR].open < DOOR_OPEN_ENOUGH) { return [far, -1.0, 0.0, 0.0] as Array<Float>; }
        }
        return [most, -1.0, 0.0, 0.0] as Array<Float>;
    }

    // Whether the player can go on into the wall at some place, as there is an open end in it.
    function opens(world as World, x as Float, y as Float) as Boolean {
        if (!linked()) { return false; }
        for (var i = 0; i < 2; i++) {
            var g = gates[i] as Gate;
            if (world.y.toNumber() * LEVEL_WIDE + world.x.toNumber() == g.cell && y.toNumber() * LEVEL_WIDE + x.toNumber() == g.inside && g.along(world.x, world.y).abs() < FITS) { return true; }
        }
        return false;
    }

    // Sends a rocket that has met a wall on through an open end there.
    function passes(r as Rocket) as Boolean {
        if (!linked()) { return false; }
        for (var i = 0; i < 2; i++) {
            var g = gates[i] as Gate;
            if (g.out(r.x, r.y).abs() > 2 * ROCKET_STEP || g.along(r.x, r.y).abs() > GATE_WIDE || r.dx * g.facesX + r.dy * g.facesY >= 0) { continue; }
            var to = g.carry(other(g), r.x, r.y, r.dx, r.dy, true);
            r.x = to[0] + 0.05 * other(g).facesX;
            r.y = to[1] + 0.05 * other(g).facesY;
            r.dx = to[2];
            r.dy = to[3];
            r.gone = SETTLES_IN;
            r.puffAt = r.gone + PUFF_EVERY;
            return true;
        }
        return false;
    }

    function advance(step as Number, world as World) as Void {
        mBoltFor -= step;
        mSparksFor -= step;
        if (linked()) { walk(step, world); }
        for (var i = burners.size() - 1; i >= 0; i--) {
            var b = burners[i];
            b.age += step;
            if (b.age >= FLARE_BURNS_MS) {
                burners.remove(b);
            } else {
                burn(b, step, world);
            }
        }
    }

    // Draws the player to the middle of an end that they walk into, and puts them out of the other.
    private function walk(step as Number, world as World) as Void {
        var s = Math.sin(world.heading).toFloat();
        var c = Math.cos(world.heading).toFloat();
        for (var i = 0; i < 2; i++) {
            var g = gates[i] as Gate;
            var cell = world.y.toNumber() * LEVEL_WIDE + world.x.toNumber();
            if (cell != g.cell && cell != g.inside) { continue; }
            var goes = (s * g.facesX + c * g.facesY) * world.walk + (c * g.facesX - s * g.facesY) * world.strafe;
            var out = g.out(world.x, world.y);
            var along = g.along(world.x, world.y);
            if (out < -LINK_DEEPEST) { continue; }
            if (out < RADIUS - LINK_CLEAR) {
                // Between its sides, or the player would come out within reach of a wall beside the other end and could go on into that.
                var over = along > BETWEEN ? along - BETWEEN : along < -BETWEEN ? along + BETWEEN : 0.0;
                world.x -= over * RUNS_X[g.side];
                world.y -= over * RUNS_Y[g.side];
                along -= over;
            } else if (along.abs() > GATE_WIDE) {
                continue;
            }
            if (out >= LINK_CLEAR) {
                if (goes > -0.4 || out > 0.7) { continue; }
                var by = LINK_LEADS * step / 1000;
                by = along > by ? by : along < -by ? -by : along;
                world.x -= by * RUNS_X[g.side];
                world.y -= by * RUNS_Y[g.side];
                continue;
            }
            var to = g.carry(other(g), world.x, world.y, 0.0, 0.0, false);
            var short = 1.5 * LINK_CLEAR - other(g).out(to[0], to[1]);
            if (short < 0) { short = 0.0; }
            world.x = to[0] + short * other(g).facesX;
            world.y = to[1] + short * other(g).facesY;
            var heading = world.heading + g.turnTo(other(g));
            world.heading = heading < 0 ? heading + TURN : heading >= TURN ? heading - TURN : heading;
            world.sound(CUE_THROUGH);
            return;
        }
    }

    private function burn(b as Burner, step as Number, world as World) as Void {
        var on = b.on;
        if (on != null) {
            b.x = on.x;
            b.y = on.y;
            if (on.dyingFor >= 0) { b.on = null; }
        }
        if (!b.stuck) {
            fly(b, FLARE_SPEED * step / 1000, world);
            return;
        }
        b.bites -= step;
        if (b.bites > 0) { return; }
        b.bites = FLARE_BITES_MS;
        for (var i = 0; i < world.monsters.size(); i++) {
            var m = world.monsters[i];
            if (m.dyingFor < 0 && (m.x - b.x).abs() + (m.y - b.y).abs() < FLARE_NEAR) { world.strike(m, 1); }
        }
    }

    private function fly(b as Burner, far as Float, world as World) as Void {
        var ray = cast(world, b.x, b.y, b.dx, b.dy, far + 0.06);
        var free = ray[0] - 0.06;
        for (var i = 0; i < world.monsters.size(); i++) {
            var m = world.monsters[i];
            var ahead = (m.x - b.x) * b.dx + (m.y - b.y) * b.dy;
            if (m.dyingFor >= 0 || ahead < 0 || ahead > free + 0.2 || ((m.x - b.x) * b.dy - (m.y - b.y) * b.dx).abs() > MONSTER_SIZE[m.kind] / 2) { continue; }
            b.on = m;
            b.gone = SETTLES_IN;
            b.stuck = true;
            b.bites = 0;
            return;
        }
        b.x += b.dx * free;
        b.y += b.dy * free;
        b.gone += free;
        if (ray[0] >= far + 0.06) { return; }
        var into = met(ray, b.x, b.y);
        if (into == null) {
            b.stuck = true;
            world.sound(CUE_LOCKED);
            return;
        }
        var to = into.carry(other(into), b.x, b.y, b.dx, b.dy, true);
        b.x = to[0];
        b.y = to[1];
        b.dx = to[2];
        b.dy = to[3];
        b.gone = SETTLES_IN;
    }

    function shine(lights as Lights, world as World) as Void {
        for (var i = 0; i < burners.size(); i++) { lights.add(burners[i].x - 0.15 * burners[i].dx, burners[i].y - 0.15 * burners[i].dy, 0.0, FLARE_POWER * burners[i].power(), FLARE_LIGHT, LIGHT_REACH, world); }
        if (mBoltFor <= 0 || mBoltKind != ARC) { return; }
        var last = mBolt[mBolt.size() - 1];
        lights.add(last[0], last[1], 0.0, ARC_POWER * mBoltFor / ARC_MS, ARC_LIGHT, LIGHT_REACH, world);
    }

    function extras() as Array<Array<Float> > {
        var at = [] as Array<Array<Float> >;
        for (var i = 0; i < burners.size(); i++) { at.add([burners[i].x - 0.03 * burners[i].dx, burners[i].y - 0.03 * burners[i].dy, burners[i].z] as Array<Float>); }
        return at;
    }

    // One of the flares, among the walls.
    function show(dc as Graphics.Dc, walls as Walls, lights as Lights, i as Number) as Void {
        var b = burners[i];
        var at = settling(walls, b.x, b.y, b.z, b.dx, b.dy, b.gone, DRUM_ASIDE);
        if (at == null) { return; }
        var power = b.power();
        var scale = walls.focal / at[2];
        lights.gleam(dc, at[0], at[1], scale * 1.5 * power, 0x209850);
        lights.gleam(dc, at[0], at[1], scale * 0.5 * power, 0x90FFC0);
        if (!b.stuck) {
            var tail = settling(walls, b.x - FLARE_TAIL * b.dx, b.y - FLARE_TAIL * b.dy, b.z, b.dx, b.dy, b.gone - FLARE_TAIL, DRUM_ASIDE);
            if (tail != null) {
                streak(dc, at, tail, scale * 0.045, 0.5, 0x40D080);
                streak(dc, at, tail, scale * 0.02, 0.5, 0xC0FFD8);
            }
        }
        dc.setColor(0xF0FFF4, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(at[0], at[1], scale * 0.035 * power + 1);
        if (!b.stuck) { return; }
        // It drips.
        dc.setColor(0x90FFB0, Graphics.COLOR_TRANSPARENT);
        for (var k = 0; k < SPARKS_EACH; k++) {
            var part = (b.age + 230 * k) % 690 / 690.0;
            dc.fillRectangle(at[0] + scale * 0.12 * Math.sin(k * 2.1 + b.age / 690), at[1] + scale * b.z * part * part, scale * 0.012 + 1, scale * 0.03 + 1);
        }
    }

    // A charge on its way, from its nose to its burner as they really lie, so that it points where it goes.
    function flight(dc as Graphics.Dc, walls as Walls, lights as Lights, r as Rocket) as Void {
        var nose = tip(walls, r, CHARGE_HALF);
        var tail = tip(walls, r, -CHARGE_HALF);
        if (nose == null || tail == null) { return; }
        var wide = walls.focal * CHARGE_WIDE;
        // How squarely its flat end is seen: 1 from right behind it, 0 from the side, and less than that from ahead.
        var faces = (nose[2] - tail[2]) / (2 * CHARGE_HALF);
        lights.halo(dc, tail[0], tail[1], tail[2]);
        if (faces <= 0) { burner(dc, tail, wide / tail[2], faces, nose, r); }
        if (faces > 0) { dome(dc, nose, wide / nose[2]); }
        streak(dc, nose, tail, wide / nose[2], wide / tail[2], 0x59626E);
        // Lit from above.
        streak(dc, [nose[0], nose[1] - 0.35 * wide / nose[2]] as Array<Float>, [tail[0], tail[1] - 0.35 * wide / tail[2]] as Array<Float>, 0.4 * wide / nose[2], 0.4 * wide / tail[2], 0x98A4B2);
        if (faces <= 0) {
            dome(dc, nose, wide / nose[2]);
            return;
        }
        var half = wide / tail[2];
        disc(dc, tail, half, faces, 0x23262C);
        disc(dc, tail, half * 0.9, faces, 0x7C8794);
        disc(dc, tail, half * 0.64, faces, 0x9A5426);
        dc.setColor(0xD8DEE6, Graphics.COLOR_TRANSPARENT);
        for (var i = 0; i < 4; i++) {
            var way = r.gone * CHARGE_ROLLS + i * Math.PI / 2;
            dc.fillCircle(tail[0] + 0.77 * half * faces * Math.sin(way), tail[1] - 0.77 * half * Math.cos(way), 0.08 * half + 0.6);
        }
        burner(dc, tail, half, faces, nose, r);
    }

    private function disc(dc as Graphics.Dc, at as Array<Float>, half as Float, faces as Float, colour as Number) as Void {
        dc.setColor(colour, Graphics.COLOR_TRANSPARENT);
        dc.fillEllipse(at[0], at[1], half * faces.abs() + 1, half);
    }

    private function dome(dc as Graphics.Dc, at as Array<Float>, half as Float) as Void {
        dc.setColor(0x9A5426, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(at[0], at[1], half);
        dc.setColor(0xD08048, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(at[0], at[1] - 0.3 * half, half * 0.5);
    }

    // The flame goes out behind it, away from the nose.
    private function burner(dc as Graphics.Dc, at as Array<Float>, half as Float, faces as Float, nose as Array<Float>, r as Rocket) as Void {
        var flicker = 1 + 0.2 * Math.sin(r.gone * 40).toFloat();
        var end = [at[0] + (at[0] - nose[0]) * 0.8 * flicker, at[1] + (at[1] - nose[1]) * 0.8 * flicker] as Array<Float>;
        streak(dc, at, end, half * 0.6, 0.5, 0xFF70FF);
        disc(dc, at, half * 0.58 * flicker, faces, 0xFF70FF);
        streak(dc, at, [(at[0] + end[0]) / 2, (at[1] + end[1]) / 2] as Array<Float>, half * 0.3, 0.5, 0xFFF4FF);
        disc(dc, at, half * 0.34, faces, 0xFFF4FF);
    }

    // Where a part of a charge shows that is so far ahead of its middle, on its way from the gun to the middle of the view.
    private function tip(walls as Walls, r as Rocket, ahead as Float) as Array<Float>? {
        return settling(walls, r.x + ahead * r.dx, r.y + ahead * r.dy, r.z, r.dx, r.dy, r.gone + ahead, r.aside);
    }

    private function settling(walls as Walls, x as Float, y as Float, z as Float, dx as Float, dy as Float, gone as Float, aside as Float) as Array<Float>? {
        var off = gone < SETTLES_IN ? 1 - gone / SETTLES_IN : 0.0;
        return place(walls, x + dy * off * aside, y - dx * off * aside, z + off * (LAUNCH_HEIGHT - FLIGHT_HEIGHT));
    }

    // Where a place shows on the screen and how far ahead that is, or null behind the player.
    function place(walls as Walls, x as Float, y as Float, z as Float) as Array<Float>? {
        var dx = x - walls.x;
        var dy = y - walls.y;
        var ahead = dx * walls.sin + dy * walls.cos;
        if (ahead < NEAREST_THING) { return null; }
        var scale = walls.focal / ahead;
        return [walls.middle + (dx * walls.cos - dy * walls.sin) * scale, walls.horizon + (walls.eye - walls.flip * z) * scale, ahead] as Array<Float>;
    }

    // What the last shot leaves in the air, over the view and under the gun, which is held at x, y.
    function over(dc as Graphics.Dc, walls as Walls, lights as Lights, ms as Number, x as Float, y as Float) as Void {
        if (mBoltFor > 0) {
            var tip = mBoltKind == ARC ? ARC_TIPS[0] : MUZZLES[HEAD_LINKBLUE];
            var from = [x + tip[0], y + tip[1]] as Array<Float>;
            for (var i = 0; i < mBolt.size(); i++) {
                var to = place(walls, mBolt[i][0], mBolt[i][1], mBolt[i][2]);
                if (to == null) { break; }
                if (mBoltKind == ARC) {
                    if (i == 0) {
                        // From the other tips to where the bolt sets off.
                        for (var k = 1; k < ARC_TIPS.size(); k++) { crackle(dc, x + ARC_TIPS[k][0], y + ARC_TIPS[k][1], from, ms / ARC_FLICKER_MS + 3 * k); }
                    }
                    lightning(dc, from, to, i == 0 ? 11.0 : 40 / to[2], 40 / to[2], ms / ARC_FLICKER_MS + 7 * i);
                    lights.gleam(dc, to[0], to[1], walls.focal * 1.1 / to[2], lights.hue(ARC_LIGHT, 0.9 * mBoltFor / ARC_MS));
                } else {
                    streak(dc, from, to, 13.0, 3.0, GATE_COLOURS[1 - end]);
                    streak(dc, from, to, 5.0, 1.0, GATE_CORES[1 - end]);
                }
                from = to;
            }
        }
        if (mSparksFor <= 0) { return; }
        var since = SPARKS_MS - mSparksFor;
        for (var i = 0; i < mSparks.size(); i++) {
            var to = place(walls, mSparks[i][0], mSparks[i][1], mSparks[i][2]);
            if (to == null) { continue; }
            if (mFresh || since < TRACER_MS) {
                var barrel = BARRELS[i];
                streak(dc, [x + barrel[0], y + barrel[1]] as Array<Float>, to, 4.0, 1.5, 0xFFD070);
                lights.gleam(dc, to[0], to[1], walls.focal * 0.5 / to[2], 0xC08030);
            }
            var scale = walls.focal / to[2];
            dc.setColor(since < 150 ? 0xFFF0B0 : 0xFF9030, Graphics.COLOR_TRANSPARENT);
            for (var k = 0; k < SPARKS_EACH; k++) {
                var way = 2.4 * k + i;
                var far = since / 1000.0;
                dc.fillRectangle(to[0] + scale * far * Math.sin(way), to[1] + scale * far * (3 * far - 0.9 - 0.4 * Math.cos(way)), 2 + scale * 0.012, 2 + scale * 0.012);
            }
        }
        mFresh = false;
    }

    function streak(dc as Graphics.Dc, from as Array<Float>, to as Array<Float>, wide as Float, narrow as Float, colour as Number) as Void {
        var dx = to[0] - from[0];
        var dy = to[1] - from[1];
        var long = Math.sqrt(dx * dx + dy * dy).toFloat() + 0.01;
        dx /= long;
        dy /= long;
        dc.setColor(colour, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([[from[0] - dy * wide, from[1] + dx * wide], [from[0] + dy * wide, from[1] - dx * wide], [to[0] + dy * narrow, to[1] - dx * narrow], [to[0] - dy * narrow, to[1] + dx * narrow]] as Array<Graphics.Point2D>);
    }

    private function crackle(dc as Graphics.Dc, x as Float, y as Float, to as Array<Float>, seed as Number) as Void {
        var off = 6 + seed * 37 % 8;
        var dx = (to[0] - x) / 3;
        var dy = (to[1] - y) / 3;
        dc.setColor(0xB0E0FF, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(3);
        dc.drawLine(x, y, x + dx, y + dy - off);
        dc.drawLine(x + dx, y + dy - off, x + 2 * dx, y + 2 * dy + off);
        dc.drawLine(x + 2 * dx, y + 2 * dy + off, to[0], to[1]);
        dc.setPenWidth(1);
    }

    // A jagged band with a white core, in another shape for each `seed`.
    private function lightning(dc as Graphics.Dc, from as Array<Float>, to as Array<Float>, wide as Float, narrow as Float, seed as Number) as Void {
        var dx = to[0] - from[0];
        var dy = to[1] - from[1];
        var long = Math.sqrt(dx * dx + dy * dy).toFloat() + 0.01;
        dx /= long;
        dy /= long;
        for (var pass = 0; pass < 2; pass++) {
            var one = [] as Array<Graphics.Point2D>;
            var back = [] as Array<Graphics.Point2D>;
            for (var i = 0; i <= ARC_JOINTS; i++) {
                var part = i.toFloat() / ARC_JOINTS;
                var off = i == 0 || i == ARC_JOINTS ? 0.0 : ((seed * 37 + i * 61) * 29 % 101 / 50.0 - 1) * long * 0.09;
                var half = (wide + (narrow - wide) * part) * (pass == 0 ? 0.62 : 0.2) + 0.7;
                var px = from[0] + dx * long * part - dy * off;
                var py = from[1] + dy * long * part + dx * off;
                one.add([px - dy * half, py + dx * half] as Graphics.Point2D);
                back.add([px + dy * half, py - dx * half] as Graphics.Point2D);
            }
            for (var i = ARC_JOINTS; i >= 0; i--) { one.add(back[i]); }
            dc.setColor(pass == 0 ? 0x38A0FF : 0xF4FCFF, Graphics.COLOR_TRANSPARENT);
            dc.fillPolygon(one);
            if (pass > 0) { return; }
            // Two forks.
            for (var i = 1; i < 4; i += 2) {
                var way = (seed + i) % 2 == 0 ? 1 : -1;
                var far = long * (0.10 + (seed * 13 + i * 7) % 10 / 70.0);
                streak(dc, [one[i][0], one[i][1]] as Array<Float>, [one[i][0] + far * (0.6 * dx - way * dy), one[i][1] + far * (0.6 * dy + way * dx)] as Array<Float>, wide * 0.3, 0.8, 0x90D0FF);
            }
        }
    }
}
