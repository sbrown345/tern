import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

// A hole's middle and its size, in squares: how far it goes to either side, up and down.
// After the kinds of door among a level's `leaves`.
const MENDED_LEAF = HULL + 1;
const TEAR_WIDE = 0.41;
const TEAR_UP = 0.66;
const TEAR_TOP = 0.62;
const TEAR_FOOT = 0.60;
const TEAR_CORNERS = 8;
const TEAR_NEAREST = 0.07;
// How far a hole's metal is bent out at the least, of the way across it.
const PETALS_OUT = 0.11;
// How much of the way to its middle a hole's edge is.
const RIM = 0.075;
const HOT_MS = 5200;
const HOT_COLOURS = [0xFFF0C0, 0xFF9A30, 0xE04810, 0x802010, 0x301C18] as Array<Number>;
const NOTICED_MS = 900;
const MEND_MS = 5200;
// A hole is shut a plate at a time, as each new size of it takes new pictures.
const PLATES = 5;
const MENDER_SPEED = 1.7;
// Of squares that a way to a hole is found by in one step.
const MENDER_FINDS = 16;
const MENDER_KEEPS = 0.9;
const WELD_LIGHT = 3.2;
const WELD_BEAM = 0x90D8FF;
const WELD_CORE = 0xF4FCFF;
const WELD_SPARKS = 7;
const WELD_BEAT_MS = 620;
// Between walls that shut again, a player with no charges would have no way on.
const STUCK_MS = 2500;
const PACK_NEAREST = 2;

// A hole that a blast has left in a wall.
(:extendedCode)
class Tear {
    var door as Door;
    var which as Number;
    var cell as Number;
    var age as Number = 0;
    // For how long a machine has mended it.
    var mended as Number = 0;
    var mender as Monster?;
    var welds as Boolean = false;
    var ways as Field;
    private var mPlates as Number = 0;
    // Of each corner from the left: how far up and how far down it goes from the middle, in squares.
    private var mTops as Array<Float> = [] as Array<Float>;
    private var mFeet as Array<Float> = [] as Array<Float>;
    // Round from the left over the top, how far along the wall and how far up from the middle.
    var corners as Array<Float> = [] as Array<Float>;

    function initialize(which_ as Number, world as World) {
        which = which_;
        door = world.doors[which];
        cell = door.y * LEVEL_WIDE + door.x;
        ways = new Field(world.level.cells.size());
        ways.aim(cell);
        for (var i = 0; i <= TEAR_CORNERS; i++) {
            var round = Math.sin(Math.PI * i / TEAR_CORNERS).toFloat();
            round = Math.sqrt(round < 0 ? 0 : round).toFloat();
            var rough = (i * 5 + which * 3) % 7 / 7.0;
            mTops.add(TEAR_TOP * round * (1 - 0.36 * rough));
            mFeet.add(TEAR_FOOT * round * (0.82 + 0.18 * rough));
        }
        cut();
    }

    function size() as Float {
        return 1 - mPlates.toFloat() / PLATES;
    }

    private function cut() as Void {
        var size = size();
        var tops = [] as Array<Float>;
        var feet = [] as Array<Float>;
        for (var i = 0; i < HOLE_COLUMNS; i++) {
            var at = (i + 0.5) * TEAR_CORNERS / HOLE_COLUMNS;
            var k = at.toNumber();
            at -= k;
            tops.add(size * (mTops[k] + (mTops[k + 1] - mTops[k]) * at));
            feet.add(size * (mFeet[k] + (mFeet[k + 1] - mFeet[k]) * at));
        }
        door.hole = new Hole(0.5, TEAR_WIDE * size, TEAR_UP, tops, feet);
        var many = 2 * TEAR_CORNERS;
        corners = [] as Array<Float>;
        for (var i = 0; i < many; i++) { corners.add(-size * TEAR_WIDE * Math.cos(Math.PI * i / TEAR_CORNERS).toFloat()).add(size * (i <= TEAR_CORNERS ? mTops[i] : -mFeet[many - i])); }
    }

    function mend(ms as Number) as Boolean {
        if (mended == 0) { door.leaf = MENDED_LEAF; }
        mended += ms;
        if (mended >= MEND_MS) { return true; }
        var plates = mended * PLATES / MEND_MS;
        if (plates != mPlates) {
            mPlates = plates;
            cut();
        }
        return false;
    }

    // With nobody to hold them, the plates come off again.
    function fall() as Void {
        mended = 0;
        mPlates = 0;
        door.leaf = door.kind;
        cut();
    }

    function set(age_ as Number, mended_ as Number, mender_ as Monster?) as Void {
        age = age_;
        mended = mended_;
        mender = mender_;
        mPlates = mended * PLATES / MEND_MS;
        cut();
    }

    // Which corner the weld is at, and how far on to the next.
    function weldAt() as Float {
        return (mended % (MEND_MS / PLATES)).toFloat() / (MEND_MS / PLATES) * 2 * TEAR_CORNERS;
    }

    function hot() as Number {
        var part = age.toFloat() / HOT_MS * (HOT_COLOURS.size() - 1);
        var k = part.toNumber();
        if (k >= HOT_COLOURS.size() - 1) { return HOT_COLOURS[HOT_COLOURS.size() - 1]; }
        part -= k;
        var from = HOT_COLOURS[k];
        var to = HOT_COLOURS[k + 1];
        var out = 0;
        for (var shift = 0; shift < 24; shift += 8) {
            var one = from >> shift & 255;
            out |= (one + ((to >> shift & 255) - one) * part).toNumber() << shift;
        }
        return out;
    }
}

// The holes of a level, and the machines that shut them. Those mind nothing else.
(:extendedCode)
class Mends {
    var tears as Array<Tear> = [] as Array<Tear>;
    private var mGroup as Number;
    private var mWorld as World?;
    private var mStuckFor as Number = 0;
    private var mFinds as Number = 0;

    function initialize(group as Number) {
        mGroup = group;
    }

    function tear(which as Number, world as World) as Void {
        mWorld = world;
        // The hull goes all at once.
        if (world.doors[which].kind == HULL) { return; }
        tears.add(new Tear(which, world));
    }

    // For a saved game: each hole's door, its age, how far it is mended and which machine does that.
    function keep(world as World) as Array {
        var out = [mStuckFor] as Array;
        for (var i = 0; i < tears.size(); i++) {
            var t = tears[i];
            out.add([t.which, t.age, t.mended, t.mender == null || (t.mender as Monster).dyingFor >= 0 ? -1 : living(world).indexOf(t.mender)]);
        }
        return out;
    }

    function take(a as Array, world as World) as Void {
        mWorld = world;
        mStuckFor = a[0] as Number;
        for (var i = 1; i < a.size(); i++) {
            var from = a[i] as Array<Number>;
            var made = new Tear(from[0], world);
            made.set(from[1], from[2], from[3] < 0 ? null : world.monsters[from[3]]);
            tears.add(made);
        }
    }

    // Returns the door whose hole has just been shut, or -1.
    function advance(step as Number, world as World) as Number {
        mWorld = world;
        for (var i = 0; i < world.monsters.size(); i++) {
            if (world.monsters[i].group == mGroup) { world.monsters[i].awake = false; }
        }
        mStuckFor = stuck(world) ? mStuckFor + step : 0;
        if (mStuckFor > STUCK_MS) { supply(world); }
        // The holes take turns to find their ways.
        mFinds++;
        var shut = -1;
        for (var i = tears.size() - 1; i >= 0; i--) {
            var t = tears[i];
            t.age += step;
            t.welds = false;
            if (i == mFinds % tears.size()) { t.ways.work(world, MENDER_FINDS); }
            var m = t.mender;
            if (m != null && m.dyingFor >= 0) {
                t.mender = null;
                t.fall();
                m = null;
            }
            if (m == null) {
                if (t.age > NOTICED_MS) { send(t, world); }
                continue;
            }
            m.painFor -= step;
            if (m.painFor > 0 || !comes(t, m, step, world) || blocked(t, world)) { continue; }
            t.welds = true;
            if (!t.mend(step)) { continue; }
            t.door.hole = null;
            t.door.open = 0.0;
            t.door.leaf = MENDED_LEAF;
            world.unlock();
            world.sound(CUE_LOCKED);
            tears.remove(t);
            shut = t.which;
        }
        return shut;
    }

    private function stuck(world as World) as Boolean {
        if (world.rockets > 0 || world.flying.size() > 0) { return false; }
        for (var i = 0; i < world.items.size(); i++) {
            if (world.items[i].kind == ITEM_ROCKETS && world.field.steps[world.items[i].cell] != FAR) { return false; }
        }
        return true;
    }

    // Leaves a pack on the nearest floor that is not in view, or else on the nearest.
    private function supply(world as World) as Void {
        var steps = world.field.steps;
        var least = FAR;
        var best = -1;
        for (var cell = 0; cell < CELLS; cell++) {
            var far = steps[cell];
            if (far == FAR || far < PACK_NEAREST || world.level.cells[cell] != CELL_FLOOR) { continue; }
            var dx = cell % LEVEL_WIDE + 0.5 - world.x;
            var dy = cell / LEVEL_WIDE + 0.5 - world.y;
            if (dx * Math.sin(world.heading) + dy * Math.cos(world.heading) > 0) { far += LEVEL_WIDE; }
            if (far >= least) { continue; }
            least = far;
            best = cell;
        }
        if (best < 0) { return; }
        world.items.add(new Item([ITEM_ROCKETS, best % LEVEL_WIDE, best / LEVEL_WIDE] as Array<Number>, world.level));
        world.say("Charges behind you");
        mStuckFor = 0;
    }

    private function blocked(t as Tear, world as World) as Boolean {
        if ((world.x - t.door.x - 0.5).abs() < MENDER_KEEPS && (world.y - t.door.y - 0.5).abs() < MENDER_KEEPS) { return true; }
        for (var i = 0; i < world.monsters.size(); i++) {
            var m = world.monsters[i];
            if (m.dyingFor < 0 && (m.goal == t.cell || m.y.toNumber() * LEVEL_WIDE + m.x.toNumber() == t.cell)) { return true; }
        }
        return false;
    }

    // The nearest machine that has nothing to do.
    private function send(t as Tear, world as World) as Void {
        var least = FAR;
        for (var i = 0; i < world.monsters.size(); i++) {
            var m = world.monsters[i];
            var far = t.ways.steps[m.goal];
            if (m.group != mGroup || m.dyingFor >= 0 || far >= least || busy(m)) { continue; }
            least = far;
            t.mender = m;
        }
    }

    private function busy(m as Monster) as Boolean {
        for (var i = 0; i < tears.size(); i++) {
            if (m == tears[i].mender) { return true; }
        }
        return false;
    }

    // Takes a machine on to the square before a hole. Returns whether it is there.
    private function comes(t as Tear, m as Monster, step as Number, world as World) as Boolean {
        var dx = m.goal % LEVEL_WIDE + 0.5 - m.x;
        var dy = m.goal / LEVEL_WIDE % LEVEL_HIGH + 0.5 - m.y;
        var by = MENDER_SPEED * step / 1000;
        var far = Math.sqrt(dx * dx + dy * dy).toFloat();
        if (far > by) {
            m.x += dx / far * by;
            m.y += dy / far * by;
            m.facing = Math.atan2(dx, dy).toFloat();
            m.driftX = dx / far * MENDER_SPEED;
            m.driftY = dy / far * MENDER_SPEED;
            return false;
        }
        m.x += dx;
        m.y += dy;
        var steps = t.ways.steps;
        var least = steps[m.goal];
        if (least <= 1) {
            m.driftX = 0.0;
            m.driftY = 0.0;
            m.facing = Math.atan2(t.door.x + 0.5 - m.x, t.door.y + 0.5 - m.y).toFloat();
            return least == 1;
        }
        var links = world.level.links[m.goal] as Array<Number>;
        for (var i = 0; i < links.size(); i++) {
            if (steps[links[i]] < least && !world.claimed(links[i])) {
                least = steps[links[i]];
                m.goal = links[i];
            }
        }
        return false;
    }

    // Where the weld is in the wall that the player sees: x, y and how high.
    private function spot(t as Tear, side as Number) as Array<Float> {
        var at = t.weldAt();
        var i = at.toNumber() % (2 * TEAR_CORNERS);
        var next = (i + 1) % (2 * TEAR_CORNERS);
        var part = at - at.toNumber();
        var corners = t.corners;
        i *= 2;
        next *= 2;
        var along = 0.5 + corners[i] + (corners[next] - corners[i]) * part;
        return [t.door.x + side % 2 + RUNS_X[side] * along, t.door.y + (side == 1 || side == 2 ? 1 : 0) + RUNS_Y[side] * along, t.door.z + TEAR_UP + corners[i + 1] + (corners[next + 1] - corners[i + 1]) * part] as Array<Float>;
    }

    private function sideOf(d as Door, x as Float, y as Float) as Number {
        return d.across ? y < d.y + 0.5 ? 0 : 1 : x < d.x + 0.5 ? 2 : 3;
    }

    function shine(lights as Lights, world as World) as Void {
        for (var i = 0; i < tears.size(); i++) {
            var t = tears[i];
            if (!t.welds) { continue; }
            var m = t.mender as Monster;
            var side = sideOf(t.door, m.x, m.y);
            var at = spot(t, side);
            lights.add(at[0] + 0.2 * FACES_X[side], at[1] + 0.2 * FACES_Y[side], 0.0, WELD_LIGHT * (0.7 + 0.3 * Math.sin(world.ms / 37.0).toFloat()), ARC_LIGHT, LIGHT_REACH, world);
        }
    }

    // Just before the wall, as whoever looks at it sees that.
    function places() as Array<Array<Float> > {
        var out = [] as Array<Array<Float> >;
        var world = mWorld as World;
        for (var i = 0; i < tears.size(); i++) {
            var d = tears[i].door;
            if (world.x.toNumber() == d.x && world.y.toNumber() == d.y) {
                out.add([world.x + 0.1 * Math.sin(world.heading).toFloat(), world.y + 0.1 * Math.cos(world.heading).toFloat(), 0.0] as Array<Float>);
                continue;
            }
            var side = sideOf(d, world.x, world.y);
            out.add([d.x + 0.5 + 0.52 * FACES_X[side], d.y + 0.5 + 0.52 * FACES_Y[side], 0.0] as Array<Float>);
        }
        return out;
    }

    // A hole's bent metal and its edge.
    function show(dc as Graphics.Dc, walls as Walls, lights as Lights, which as Number) as Void {
        var t = tears[which];
        var d = t.door;
        var side = d.side(walls);
        var s = walls.sin;
        var c = walls.cos;
        var dx = d.x + side % 2 + 0.5 * RUNS_X[side] - walls.x;
        var dy = d.y + (side == 1 || side == 2 ? 1 : 0) + 0.5 * RUNS_Y[side] - walls.y;
        var ahead = dx * s + dy * c;
        var aside = dx * c - dy * s;
        var runAhead = RUNS_X[side] * s + RUNS_Y[side] * c;
        var runAside = RUNS_X[side] * c - RUNS_Y[side] * s;
        if (ahead + 0.5 * runAhead.abs() < TEAR_NEAREST) { return; }
        var up = walls.eye - d.z - TEAR_UP;
        var points = seen(walls, t.corners, ahead, aside, runAhead, runAside, up);
        if (outside(points, 2 * walls.middle, 2 * walls.horizon)) { return; }
        if (t.mended == 0) { petals(dc, points, lights.many > 0 ? 1.0 : (mWorld as World).lamps); }
        if (t.welds || t.age < HOT_MS) {
            dc.setColor(t.welds ? 0x506070 : t.hot(), Graphics.COLOR_TRANSPARENT);
            var middle = place(walls, ahead < TEAR_NEAREST ? TEAR_NEAREST : ahead, aside, up);
            rim(dc, points, middle, 0);
            rim(dc, points, middle, TEAR_CORNERS);
        }
        if (t.age < HOT_MS / 2 && t.mended == 0 && ahead > TEAR_NEAREST) {
            var at = place(walls, ahead, aside, up);
            lights.gleam(dc, at[0] as Float, at[1] as Float, 1.4 * walls.focal / (ahead < 0.3 ? 0.3 : ahead) * (1 - t.age * 2.0 / HOT_MS), 0x803008);
        }
        if (t.welds) { weld(dc, walls, lights, t, side); }
    }

    // Whether a hole is all round the view, or wholly beside it.
    private function outside(points as Array<Graphics.Point2D>, wide as Numeric, tall as Numeric) as Boolean {
        for (var i = 0; i < points.size(); i++) {
            var x = points[i][0];
            var y = points[i][1];
            if (x > 0 && x < wide && y > 0 && y < tall) { return false; }
        }
        // Its left and its right end.
        var left = points[0][0];
        var right = points[TEAR_CORNERS][0];
        return left > wide || right < 0 || left < 0 && right > wide;
    }

    // Half of the metal at a time, as many small shapes take the watch far longer.
    private function petals(dc as Graphics.Dc, points as Array<Graphics.Point2D>, whole as Float) as Void {
        for (var from = 0; from < 2 * TEAR_CORNERS; from += TEAR_CORNERS) {
            var shape = [] as Array<Graphics.Point2D>;
            var last = points[from];
            for (var i = from; i < from + TEAR_CORNERS; i++) {
                var next = points[(i + 1) % (2 * TEAR_CORNERS)];
                var across = points[(i + TEAR_CORNERS) % (2 * TEAR_CORNERS)];
                var jut = PETALS_OUT + i * 7 % 5 * 0.025;
                shape.add(last).add([(last[0] + next[0]) / 2 + (next[0] - across[0]) * jut, (last[1] + next[1]) / 2 + (next[1] - across[1]) * jut] as Graphics.Point2D);
                last = next;
            }
            shape.add(last).addAll(points.slice(from + 1, from + TEAR_CORNERS).reverse() as Array<Graphics.Point2D>);
            // Lit from above, so what is bent up is dark.
            var shade = ((from == 0 ? 50 : 92) * whole).toNumber();
            dc.setColor(shade << 16 | shade << 8 | shade + 6, Graphics.COLOR_TRANSPARENT);
            dc.fillPolygon(shape);
        }
    }

    // The upper or the lower half of a hole's edge.
    private function rim(dc as Graphics.Dc, points as Array<Graphics.Point2D>, middle as Graphics.Point2D, from as Number) as Void {
        var x = middle[0] * RIM;
        var y = middle[1] * RIM;
        var shape = points.slice(from, from + TEAR_CORNERS);
        var corner = points[(from + TEAR_CORNERS) % (2 * TEAR_CORNERS)];
        shape.add(corner);
        for (var i = from + TEAR_CORNERS; i >= from; i--) {
            corner = points[i % (2 * TEAR_CORNERS)];
            shape.add([corner[0] * (1 - RIM) + x, corner[1] * (1 - RIM) + y] as Graphics.Point2D);
        }
        dc.fillPolygon(shape);
    }

    // Places in a wall on the screen, each of `at` how far along it and how far up from its middle.
    private function seen(walls as Walls, at as Array<Float>, ahead as Float, aside as Float, runAhead as Float, runAside as Float, down as Float) as Array<Graphics.Point2D> {
        var out = [] as Array<Graphics.Point2D>;
        var focal = walls.focal;
        var middle = walls.middle;
        var level = walls.horizon;
        for (var i = 0; i < at.size(); i += 2) {
            var along = at[i];
            var far = ahead + runAhead * along;
            var scale = focal / (far < TEAR_NEAREST ? TEAR_NEAREST : far);
            out.add([middle + (aside + runAside * along) * scale, level + (down - at[i + 1]) * scale] as Graphics.Point2D);
        }
        return out;
    }

    private function place(walls as Walls, ahead as Float, aside as Float, down as Float) as Graphics.Point2D {
        var scale = walls.focal / ahead;
        return [walls.middle + aside * scale, walls.horizon + down * scale] as Graphics.Point2D;
    }

    private function weld(dc as Graphics.Dc, walls as Walls, lights as Lights, t as Tear, side as Number) as Void {
        var at = spot(t, side);
        var dx = at[0] - walls.x;
        var dy = at[1] - walls.y;
        var ahead = dx * walls.sin + dy * walls.cos;
        if (ahead < TEAR_NEAREST) { return; }
        var scale = walls.focal / ahead;
        var x = walls.middle + (dx * walls.cos - dy * walls.sin) * scale;
        var y = walls.horizon + (walls.eye - at[2]) * scale;
        var m = t.mender as Monster;
        var ms = (mWorld as World).ms;
        // From the other side only its sparks come through.
        if (sideOf(t.door, m.x, m.y) == side) {
            dx = m.x + 0.24 * Math.sin(m.turned) - walls.x;
            dy = m.y + 0.24 * Math.cos(m.turned) - walls.y;
            ahead = dx * walls.sin + dy * walls.cos;
            if (ahead > TEAR_NEAREST) {
                var from = place(walls, ahead.toFloat(), (dx * walls.cos - dy * walls.sin).toFloat(), walls.eye - m.z - MONSTER_HEIGHT[m.kind]);
                dc.setPenWidth(ms / 50 % 2 == 0 ? 5 : 3);
                dc.setColor(WELD_BEAM, Graphics.COLOR_TRANSPARENT);
                dc.drawLine(from[0], from[1], x, y);
                dc.setPenWidth(1);
                dc.setColor(WELD_CORE, Graphics.COLOR_TRANSPARENT);
                dc.drawLine(from[0], from[1], x, y);
            }
        }
        lights.gleam(dc, x, y, scale * (0.9 + 0.25 * Math.sin(ms / 41.0).toFloat()), 0x4888E0);
        lights.gleam(dc, x, y, scale * 0.3, WELD_CORE);
        dc.setColor(0xFFE8B0, Graphics.COLOR_TRANSPARENT);
        for (var k = 0; k < WELD_SPARKS; k++) {
            var part = ((ms + k * 89) % WELD_BEAT_MS) / WELD_BEAT_MS.toFloat();
            var aside = Math.sin(k * 2.4 + (ms + k * 89) / WELD_BEAT_MS).toFloat();
            dc.fillRectangle(x + scale * 0.34 * aside * part, y + scale * (0.62 * part * part - 0.2 * part), scale * 0.014 + 1, scale * 0.02 + 1);
        }
    }
}
