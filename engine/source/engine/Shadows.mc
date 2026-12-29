import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;

const SHADOWS_LATE_MS = 100;
const SHADOWS_EARLY_MS = 78;
const SHADOW_FADES_MS = 240.0;
const SHADOW_TURNS_MS = 90.0;
const SHADOW_FADES_FROM = 4.0;
const SHADOW_GONE_AT = 5.5;
// The picture has one shadow in so many strengths, side by side.
const SHADOW_STRENGTHS = 4;
const SPOT_STRENGTH = 1;
const SHADOW_WEAKEST = 0.68;
const SHADOW_FULL_LIGHT = 300.0;
const SHADOW_LONGER_A_SQUARE = 0.5;
const SHADOW_LONGEST = 0.9;
const LAMP_SHADOW_LONGEST = 0.5;
const LANTERN_SHADOW = 0.7;
const LANTERN_WEIGHT = 200.0;
// Against the lamps, which have most of the room to themselves.
const LIVE_COUNTS = 3.0;
// How much sooner a full live light brings one out.
const LIVE_HURRIES = 3;
const UNDER_WALL = 0.35;
const SHADOW_NEAREST = 0.15;
const LEAST_SHADOW = 0.04;
const SHADOW_REACH = [0.30, 0.50, 0.55] as Array<Float>;

enum { SHADOW_LIES, SHADOW_BLOCKED, SHADOW_FALLS }

class Shadow {
    var who as Monster?;
    var x as Float = 0.0;
    var y as Float = 0.0;
    var reach as Float = 0.0;
    var strong as Float = 0.0;
    // How far it reaches from under its machine, and how much farther on one side, east and north. The lights would have it reach `turn`, which follows `to`.
    var half as Float = 0.0;
    var overX as Float = 0.0;
    var overY as Float = 0.0;
    var turnX as Float = 0.0;
    var turnY as Float = 0.0;
    var toX as Float = 0.0;
    var toY as Float = 0.0;
    var live as Float = 0.0;
    // Of its square: how high the floor is, or below 0 without one, how far that goes on, which corners it lacks, and the lamps' share.
    var cell as Number = -1;
    var foot as Float = -1.0;
    var west as Float = 0.0;
    var east as Float = 0.0;
    var south as Float = 0.0;
    var north as Float = 0.0;
    var corners as Number = 0;
    var onEdge as Boolean = false;
    var lampX as Float = 0.0;
    var lampY as Float = 0.0;
    var lamps as Float = 0.0;
    // The floor it is drawn on this frame, or below 0 for none.
    var on as Float = -1.0;
    var matrix as Graphics.AffineTransform = new Graphics.AffineTransform();
    var look as { :transform as Graphics.AffineTransform, :bitmapX as Number, :bitmapY as Number, :bitmapWidth as Number, :bitmapHeight as Number };

    function initialize(size as Number) {
        look = {:transform => matrix, :bitmapX => 0, :bitmapY => 0, :bitmapWidth => size, :bitmapHeight => size};
    }
}

// What the nearest machines throw on the floor. `Lights.pools` draws them on each floor as soon as that is there, so all that stands on it hides them.
class Shadows {
    // Whether there is one to draw this frame.
    var any as Boolean = false;
    private var mSheet as Graphics.BufferedBitmap;
    private var mOne as Shadow;
    private var mOther as Shadow;
    private var mLevel as Level?;
    private var mAlarmed as Boolean = false;
    private var mBoth as Boolean = true;
    private var mLast as Number = 0;
    private var mOdd as Boolean = false;
    private var mIdle as Boolean = false;
    private var mSize as Number;

    function initialize(sheet as Graphics.BufferedBitmap) {
        mSheet = sheet;
        mSize = sheet.getHeight();
        mOne = new Shadow(mSize);
        mOther = new Shadow(mSize);
    }

    function drop() as Void {
        mOne = new Shadow(mSize);
        mOther = new Shadow(mSize);
        mLevel = null;
    }

    function step(world as World, lights as Lights, walls as Walls, cast as Cast) as Void {
        any = false;
        var first = cast.closest;
        var script = world.monsters.size() == 0 ? world.script : null;
        if (first == null && mIdle && script == null) { return; }
        var now = System.getTimer();
        var ms = now - mLast;
        mLast = now;
        var level = world.level;
        var one = mOne;
        var other = mOther;
        if (level != mLevel || level.alarmed != mAlarmed) {
            if (mLevel != null && level != mLevel) {
                drop();
                one = mOne;
                other = mOther;
            }
            mLevel = level;
            mAlarmed = level.alarmed;
            one.cell = -1;
            other.cell = -1;
        }
        if (script != null && script.casts(one)) {
            one.strong = 1.0;
            move(one, lights, walls, level, ms, true, true);
            return;
        }
        if (ms < SHADOWS_EARLY_MS) {
            mBoth = true;
        } else if (ms > SHADOWS_LATE_MS && !mIdle) {
            mBoth = false;
        }
        var second = mBoth ? cast.nextClosest : null;
        // A polished floor shows the machine itself there.
        if (level.polished && !lights.lasts()) {
            first = null;
            second = null;
        }
        var a = one.who;
        var b = other.who;
        if (a == null) {
            one.on = -1.0;
            a = first != b ? first : second;
            if (a != null) { take(one, a); }
        }
        if (b == null) {
            other.on = -1.0;
            b = first != a ? first : second;
            if (b != null && b != a) { take(other, b); }
        }
        mOdd = !mOdd;
        a = one.who;
        b = other.who;
        mIdle = a == null && b == null;
        if (a != null) {
            one.x = a.x;
            one.y = a.y;
            move(one, lights, walls, level, ms, a == first || a == second, mOdd);
        }
        if (b != null) {
            other.x = b.x;
            other.y = b.y;
            move(other, lights, walls, level, ms, b == first || b == second, !mOdd);
        }
    }

    private function take(it as Shadow, m as Monster) as Void {
        it.who = m;
        it.reach = SHADOW_REACH[m.kind];
        it.strong = 0.0;
        it.live = 0.0;
        it.cell = -1;
    }

    // Finds out how far the floor goes on round a square, and from which side its lamps shine.
    private function stand(it as Shadow, level as Level, cell as Number) as Void {
        var column = cell % LEVEL_WIDE;
        var row = cell / LEVEL_WIDE;
        it.cell = cell;
        var foot = level.height(column + 0.5, row + 0.5, 0.0);
        if (floor(level, cell, foot) != SHADOW_LIES) {
            it.foot = -1.0;
            return;
        }
        it.foot = foot;
        it.onEdge = false;
        it.corners = 0;
        for (var i = 0; i < 4; i++) {
            if (floor(level, cell + (i & 1) * 2 - 1 + ((i & 2) - 1) * LEVEL_WIDE, foot) == SHADOW_FALLS) {
                it.corners |= 1 << i;
                it.onEdge = true;
            }
        }
        it.east = column + 1 + run(it, level, 1);
        it.west = column - run(it, level, -1);
        it.north = row + 1 + run(it, level, LEVEL_WIDE);
        it.south = row - run(it, level, -LEVEL_WIDE);
        // One beside an edge is never reached past that.
        if (it.west == column) { it.corners &= ~5; }
        if (it.east == column + 1) { it.corners &= ~10; }
        if (it.south == row) { it.corners &= ~3; }
        if (it.north == row + 1) { it.corners &= ~12; }
        if (!level.glows) { return; }
        var x = column + 0.5;
        var y = row + 0.5;
        var west = sum(level.glow(x - 1, y));
        var east = sum(level.glow(x + 1, y));
        var south = sum(level.glow(x, y - 1));
        var north = sum(level.glow(x, y + 1));
        var all = (west + east + south + north) / 4.0 + 1;
        var overX = (west - east) / all;
        var overY = (south - north) / all;
        var long = Math.sqrt(overX * overX + overY * overY).toFloat();
        var fit = long > LAMP_SHADOW_LONGEST ? LAMP_SHADOW_LONGEST / long : 1.0;
        it.lampX = overX * fit;
        it.lampY = overY * fit;
        it.lamps = all / 3;
    }

    private function run(it as Shadow, level as Level, by as Number) as Float {
        for (var i = 1; i <= 2; i++) {
            var what = floor(level, it.cell + i * by, it.foot);
            if (what == SHADOW_FALLS) { it.onEdge = true; }
            if (what != SHADOW_LIES) { return i == 1 ? (what == SHADOW_BLOCKED ? UNDER_WALL : 0.0) : 1.0; }
        }
        return 2.0;
    }

    private function floor(level as Level, cell as Number, foot as Float) as Number {
        var what = level.cells[cell];
        var x = cell % LEVEL_WIDE;
        var y = cell / LEVEL_WIDE;
        if (what == CELL_CRATE) {
            var pool = level.pool;
            return pool.size() > 0 && x >= pool[0] && y >= pool[1] && x < pool[2] && y < pool[3] ? SHADOW_FALLS : SHADOW_BLOCKED;
        }
        if (what == CELL_SOLID) { return SHADOW_BLOCKED; }
        if (what == CELL_GOO || what == CELL_PIT || what == CELL_AIR || what == CELL_RAMP) { return SHADOW_FALLS; }
        return level.height(x + 0.5, y + 0.5, 0.0) == foot ? SHADOW_LIES : SHADOW_FALLS;
    }

    private function sum(tint as Number) as Number {
        return (tint >> 16) + (tint >> 8 & 255) + (tint & 255);
    }

    // Where all of the lights would have it. By their squares, the strongest counts for nearly all, and none takes over at once.
    private function aim(it as Shadow, lights as Lights, walls as Walls) as Void {
        if (it.foot < 0) { return; }
        var x = it.x;
        var y = it.y;
        var overX = it.lampX;
        var overY = it.lampY;
        var by = it.lamps * walls.bright;
        if (walls.lantern != null) {
            overX = x - walls.x;
            overY = y - walls.y;
            by = LANTERN_SHADOW / (Math.sqrt(overX * overX + overY * overY).toFloat() + 0.01);
            overX *= by;
            overY *= by;
            by = LANTERN_WEIGHT;
        }
        it.live = 0.0;
        if (lights.many > 0) {
            var fall = lights.fall(x, y);
            by = by * by + 1;
            var all = by + fall[2];
            overX = (overX * by + fall[0]) / all;
            overY = (overY * by + fall[1]) / all;
            it.live = Math.sqrt(fall[2]).toFloat() / SHADOW_FULL_LIGHT;
        }
        it.toX = overX;
        it.toY = overY;
    }

    // Brings it to where its machine is, as long as the floor lets it be, and works out how that looks.
    private function move(it as Shadow, lights as Lights, walls as Walls, level as Level, ms as Number, stays as Boolean, aims as Boolean) as Void {
        it.on = -1.0;
        var x = it.x;
        var y = it.y;
        var sin = walls.sin;
        var cos = walls.cos;
        var toX = x - walls.x;
        var toY = y - walls.y;
        var ahead = toX * sin + toY * cos;
        if (ahead > SHADOW_GONE_AT || ahead < -it.reach) {
            it.strong = 0.0;
            it.cell = -1;
            if (!stays) { it.who = null; }
            return;
        }
        var cell = y.toNumber() * LEVEL_WIDE + x.toNumber();
        var isNew = it.cell < 0;
        if (cell != it.cell) {
            stand(it, level, cell);
            aim(it, lights, walls);
        } else if (aims && (lights.many > 0 || it.live > 0 || walls.lantern != null)) {
            // The lamps alone shine from one side all over a square.
            aim(it, lights, walls);
        }
        var strong = it.strong;
        if (!stays) {
            strong -= ms / SHADOW_FADES_MS;
            if (strong <= 0) {
                it.who = null;
                return;
            }
            it.strong = strong;
        } else if (strong < 1) {
            strong += ms / SHADOW_FADES_MS * (1 + it.live * LIVE_HURRIES);
            if (strong > 1) { strong = 1.0; }
            it.strong = strong;
        }
        var overX = it.toX;
        var overY = it.toY;
        if (!isNew) {
            var turns = ms / (ms + SHADOW_TURNS_MS);
            overX = it.turnX + (overX - it.turnX) * turns;
            overY = it.turnY + (overY - it.turnY) * turns;
        }
        it.turnX = overX;
        it.turnY = overY;
        if (it.foot < 0) { return; }
        var up = walls.eye - it.foot;
        if (up <= 0) { return; }
        if (it.live < 1 - SHADOW_WEAKEST) { strong *= SHADOW_WEAKEST + it.live; }
        if (ahead > SHADOW_FADES_FROM) { strong *= (SHADOW_GONE_AT - ahead) / (SHADOW_GONE_AT - SHADOW_FADES_FROM); }
        var which = (strong * SHADOW_STRENGTHS + 0.5).toNumber() - 1;
        if (which < 0) { return; }

        var half = it.reach;
        var over = Math.sqrt(overX * overX + overY * overY).toFloat() + 0.001;
        var most = half + over;
        if (it.corners != 0 || x + most > it.east || x - most < it.west || y + most > it.north || y - most < it.south) {
            fit(it, over);
            half = it.half;
            overX = it.overX;
            overY = it.overY;
            over = Math.sqrt(overX * overX + overY * overY).toFloat();
            if (half < LEAST_SHADOW) { return; }
        }
        toX += overX / 2;
        toY += overY / 2;
        ahead = toX * sin + toY * cos;
        if (ahead < SHADOW_NEAREST) { return; }
        var lean = (toX * cos - toY * sin) / ahead;
        // Along it and across it, as the camera sees both.
        x = 1.0;
        y = 0.0;
        if (over > 0.01) {
            x = (overX * cos - overY * sin) / over;
            y = (overX * sin + overY * cos) / over;
        }
        var long = half + over / 2;
        var alongY = y * long;
        var acrossY = x * half;
        var square = ahead * ahead;
        var deep = square - alongY * alongY - acrossY * acrossY;
        if (deep < SHADOW_NEAREST) { return; }
        var size = mSize;
        var scale = walls.focal / ahead;
        // Its near end is larger on the screen than its far one, which moves its middle down.
        up *= scale * square / deep;
        var down = up * 2 / (ahead * size);
        scale *= 2.0 / size;
        var a = (x * long - lean * alongY) * scale;
        var b = (y * half + lean * acrossY) * scale;
        var c = -alongY * down;
        var d = acrossY * down;
        var left = (which + 0.5) * size;
        size /= 2;
        it.matrix.setMatrix([a, b, walls.middle + lean * walls.focal - a * left - b * size, c, d, walls.horizon + up - c * left - d * size]);
        it.look[:bitmapX] = which * mSize;
        it.on = it.foot;
        any = true;
    }

    // Shortens it to the floor there is.
    private function fit(it as Shadow, over as Float) as Void {
        var overX = it.turnX;
        var overY = it.turnY;
        var half = it.reach;
        var x = it.x;
        var y = it.y;
        var east = it.east - x;
        var west = x - it.west;
        var north = it.north - y;
        var south = y - it.south;
        if (it.onEdge) {
            if (east < half) { half = east; }
            if (west < half) { half = west; }
            if (north < half) { half = north; }
            if (south < half) { half = south; }
        }
        var wideX = overX.abs() / over;
        var wideY = overY.abs() / over;
        var inX = x - x.toNumber();
        var inY = y - y.toNumber();
        if (it.corners != 0) {
            for (var i = 0; i < 4; i++) {
                if ((it.corners >> i & 1) == 0) { continue; }
                var toX = (i & 1) != 0 ? 1 - inX : inX;
                var toY = (i & 2) != 0 ? 1 - inY : inY;
                if (half > toX && half > toY) { half = toX > toY ? toX : toY; }
            }
        }
        var most = longest(over, half, overX > 0 ? east : west, wideX);
        most = longest(most, half, overY > 0 ? north : south, wideY);
        if (it.corners != 0) {
            for (var i = 0; i < 4; i++) {
                if ((it.corners >> i & 1) == 0) { continue; }
                var toX = (i & 1) != 0 ? 1 - inX : inX;
                var toY = (i & 2) != 0 ? 1 - inY : inY;
                // It clears a corner by staying short of it one way or the other. Away from its lean it reaches no farther than `half`.
                var byX = ((i & 1) != 0) == (overX > 0) ? longest(most, half, toX, wideX) : half > toX ? 0.0 : most;
                var byY = ((i & 2) != 0) == (overY > 0) ? longest(most, half, toY, wideY) : half > toY ? 0.0 : most;
                most = byX > byY ? byX : byY;
            }
        }
        it.half = half;
        it.overX = overX * most / over;
        it.overY = overY * most / over;
    }

    // How far over an oval may lean, up to `over`, to stay within `to` on an axis it leans along by `wide`.
    private function longest(over as Float, half as Float, to as Float, wide as Float) as Float {
        if (half + over <= to) { return over; }
        if (half >= to) { return 0.0; }
        var most = (to * to - half * half) / (wide * (to + half * wide) + 0.0001);
        return most < over ? most : over;
    }

    // A plain round one, so many pixels across and down, with its middle at `x` and `y`.
    function spot(dc as Graphics.Dc, x as Float, y as Float, across as Float, down as Float) as Void {
        var size = mSize;
        var matrix = new Graphics.AffineTransform();
        matrix.setMatrix([across / size, 0.0, x - across * (SPOT_STRENGTH + 0.5), 0.0, down / size, y - down / 2]);
        dc.drawBitmap2(0, 0, mSheet, {:transform => matrix, :bitmapX => SPOT_STRENGTH * size, :bitmapY => 0, :bitmapWidth => size, :bitmapHeight => size});
    }

    // Those on the floors from one height to another.
    function draw(dc as Graphics.Dc, from as Float, to as Float) as Void {
        var it = mOne;
        var on = it.on;
        if (on >= from && on < to) { dc.drawBitmap2(0, 0, mSheet, it.look); }
        it = mOther;
        on = it.on;
        if (on >= from && on < to) { dc.drawBitmap2(0, 0, mSheet, it.look); }
    }
}
