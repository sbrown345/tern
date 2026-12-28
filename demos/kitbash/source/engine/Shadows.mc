import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;

const MOST_SHADOWS = 3;
const SHADOWS_LATE_MS = 100;
const SHADOWS_LATER_MS = 135;
const SHADOWS_EARLY_MS = 85;
const CHOOSES_EVERY_FRAMES = 3;
const SHADOW_FADES_MS = 240.0;
const SHADOW_TURNS_MS = 90.0;
const SHADOW_FADES_FROM = 6.0;
const SHADOW_GONE_AT = 8.0;
// By how much another machine has to be nearer to take a shadow over.
const SHADOW_KEEPS = 0.5;
// The picture has one shadow in so many strengths, side by side.
const SHADOW_STRENGTHS = 4;
const SHADOW_WEAKEST = 0.75;
const SHADOW_FULL_LIGHT = 300.0;
const SHADOW_LONGER_A_SQUARE = 0.4;
const SHADOW_LONGEST = 0.8;
const LAMP_SHADOW_LONGEST = 0.5;
const LANTERN_SHADOW = 0.7;
const LANTERN_WEIGHT = 200.0;
// Against the lamps, which have most of the room to themselves.
const LIVE_COUNTS = 2.0;
const UNDER_WALL = 0.35;
const SHADOW_NEAREST = 0.15;
const LEAST_SHADOW = 0.04;
const SHADOW_REACH = [0.30, 0.50, 0.55] as Array<Float>;

enum { SHADOW_LIES, SHADOW_BLOCKED, SHADOW_FALLS }

class Shadow {
    var who as Monster?;
    var x as Float = 0.0;
    var y as Float = 0.0;
    var reach as Float;
    var strong as Float;
    var stays as Boolean = true;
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

    function initialize(who_ as Monster?, reach_ as Float, strong_ as Float) {
        who = who_;
        reach = reach_;
        strong = strong_;
    }
}

// What the nearest machines throw on the floor. `Lights.pools` draws them on each floor as soon as that is there, so all that stands on it hides them.
class Shadows {
    private var mSheet as Graphics.BufferedBitmap;
    private var mAll as Array<Shadow> = [] as Array<Shadow>;
    private var mLevel as Level?;
    private var mAlarmed as Boolean = false;
    private var mMost as Number = MOST_SHADOWS;
    private var mLast as Number = 0;
    private var mTurn as Number = 0;
    private var mSize as Number;
    private var mMatrix as Graphics.AffineTransform = new Graphics.AffineTransform();
    private var mLook as { :transform as Graphics.AffineTransform, :bitmapX as Number, :bitmapY as Number, :bitmapWidth as Number, :bitmapHeight as Number };

    function initialize(picture as Graphics.BitmapType) {
        mSize = picture.getHeight();
        mSheet = Graphics.createBufferedBitmap({:width => picture.getWidth(), :height => mSize, :alphaBlending => Graphics.ALPHA_BLENDING_FULL}).get() as Graphics.BufferedBitmap;
        mSheet.getDc().drawBitmap(0, 0, picture);
        mLook = {:transform => mMatrix, :bitmapX => 0, :bitmapY => 0, :bitmapWidth => mSize, :bitmapHeight => mSize};
    }

    function picture() as Graphics.BufferedBitmap {
        return mSheet;
    }

    function drop() as Void {
        mAll = [] as Array<Shadow>;
        mLevel = null;
    }

    function step(world as World, lights as Lights, walls as Walls) as Void {
        var now = System.getTimer();
        var ms = now - mLast;
        mLast = now;
        mMost = ms > SHADOWS_LATER_MS ? 1 : ms > SHADOWS_LATE_MS ? 2 : ms < SHADOWS_EARLY_MS ? MOST_SHADOWS : mMost;
        var level = world.level;
        if (level != mLevel || level.alarmed != mAlarmed) {
            if (level != mLevel) { mAll = [] as Array<Shadow>; }
            mLevel = level;
            mAlarmed = level.alarmed;
            for (var i = 0; i < mAll.size(); i++) { mAll[i].cell = -1; }
        }
        mTurn++;
        var all = mAll;
        var own = world.script == null ? null : (world.script as Script).shadow();
        if (own != null) {
            if (all.size() == 0) { all.add(new Shadow(null, own[2], 1.0)); }
            all[0].x = own[0];
            all[0].y = own[1];
        } else if (all.size() == 0 && world.monsters.size() == 0) {
            return;
        } else if (all.size() == 0 && mTurn % 2 == 0 || mTurn % CHOOSES_EVERY_FRAMES == 0) {
            choose(world, walls);
            all = mAll;
        }
        var many = all.size();
        if (many == 0) { return; }
        var fades = ms / SHADOW_FADES_MS;
        var turns = ms / (ms + SHADOW_TURNS_MS);
        var due = mTurn % many;
        for (var i = many - 1; i >= 0; i--) {
            var it = all[i];
            var m = it.who;
            if (m != null) {
                it.x = m.x;
                it.y = m.y;
                if (!it.stays || m.dyingFor >= 0) {
                    it.strong -= fades;
                    if (it.strong <= 0) {
                        all.remove(it);
                        continue;
                    }
                } else if (it.strong < 1) {
                    it.strong = it.strong + fades > 1 ? 1.0 : it.strong + fades;
                }
            }
            var cell = it.y.toNumber() * LEVEL_WIDE + it.x.toNumber();
            if (cell != it.cell) {
                var isNew = it.cell < 0;
                stand(it, level, cell);
                aim(it, lights, walls);
                if (isNew) {
                    it.turnX = it.toX;
                    it.turnY = it.toY;
                }
            } else if (i == due) {
                aim(it, lights, walls);
            }
            it.turnX += (it.toX - it.turnX) * turns;
            it.turnY += (it.toY - it.turnY) * turns;
            if (it.foot >= 0) { fit(it); }
        }
    }

    private function choose(world as World, walls as Walls) as Void {
        var level = world.level;
        var x = walls.x;
        var y = walls.y;
        var sees = level.sees[y.toNumber() * LEVEL_WIDE + x.toNumber()];
        if (sees == null) { return; }
        var sin = walls.sin;
        var cos = walls.cos;
        var all = mAll;
        var monsters = world.monsters;
        var held = [] as Array<Number>;
        for (var k = 0; k < all.size(); k++) { held.add((monsters as Array).indexOf(all[k].who)); }
        var inSight = [] as Array<Number>;
        // How far ahead << 8 | which.
        var near = [] as Array<Number>;
        for (var i = 0, end = monsters.size(); i < end; i++) {
            var m = monsters[i];
            var toX = m.x;
            var toY = m.y;
            var cell = toY.toNumber() * LEVEL_WIDE + toX.toNumber();
            if ((sees[cell / 32] >> (cell % 32) & 1) == 0 || m.dyingFor >= 0) { continue; }
            toX -= x;
            toY -= y;
            var ahead = toX * sin + toY * cos;
            if (ahead < 0 || ahead > SHADOW_GONE_AT || (toX * cos - toY * sin).abs() > ahead + 1) { continue; }
            inSight.add(i);
            var at = held.indexOf(i);
            if (at >= 0 && all[at].stays) { ahead -= SHADOW_KEEPS; }
            near.add((ahead * 64 + 64).toNumber() << 8 | i);
        }
        var crowded = near.size() > mMost;
        if (crowded) {
            near.sort(null);
            near = near.slice(0, mMost);
        }
        for (var k = 0; k < near.size(); k++) { near[k] &= 255; }
        for (var k = held.size() - 1; k >= 0; k--) {
            var it = all[k];
            it.stays = near.indexOf(held[k]) >= 0;
            // One whose machine is out of sight makes room at once.
            if (inSight.indexOf(held[k]) < 0 && (it.who == null || (it.who as Monster).dyingFor < 0)) { all.remove(it); }
        }
        for (var k = 0; k < near.size() && all.size() < MOST_SHADOWS; k++) {
            if (held.indexOf(near[k]) < 0) {
                var m = monsters[near[k]];
                all.add(new Shadow(m, SHADOW_REACH[m.kind], crowded ? 0.0 : 1.0));
            }
        }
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
            if (what != SHADOW_LIES) { return i - 1 + (what == SHADOW_BLOCKED ? UNDER_WALL : 0.0); }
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

    // Shortens it to the floor there is.
    private function fit(it as Shadow) as Void {
        var overX = it.turnX;
        var overY = it.turnY;
        var half = it.reach;
        var over = Math.sqrt(overX * overX + overY * overY).toFloat() + 0.001;
        var x = it.x;
        var y = it.y;
        var east = it.east - x;
        var west = x - it.west;
        var north = it.north - y;
        var south = y - it.south;
        var most = half + over;
        if (it.corners == 0 && most <= east && most <= west && most <= north && most <= south) {
            it.half = half;
            it.overX = overX;
            it.overY = overY;
            return;
        }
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
        most = longest(over, half, overX > 0 ? east : west, wideX);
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

    // Those on the floors from one height to another.
    function draw(dc as Graphics.Dc, walls as Walls, from as Float, to as Float) as Void {
        var sin = walls.sin;
        var cos = walls.cos;
        var size = mSize;
        for (var i = mAll.size() - 1; i >= 0; i--) {
            var it = mAll[i];
            var up = it.foot;
            var half = it.half;
            if (up < from || up >= to || half < LEAST_SHADOW) { continue; }
            up = walls.eye - up;
            var overX = it.overX;
            var overY = it.overY;
            var x = it.x + overX / 2 - walls.x;
            var y = it.y + overY / 2 - walls.y;
            var ahead = x * sin + y * cos;
            if (ahead < SHADOW_NEAREST || ahead > SHADOW_GONE_AT || up <= 0) { continue; }
            var strong = SHADOW_WEAKEST + it.live;
            strong = strong > 1 ? it.strong : strong * it.strong;
            if (ahead > SHADOW_FADES_FROM) { strong *= (SHADOW_GONE_AT - ahead) / (SHADOW_GONE_AT - SHADOW_FADES_FROM); }
            var which = (strong * SHADOW_STRENGTHS + 0.5).toNumber() - 1;
            if (which < 0) { continue; }
            var lean = (x * cos - y * sin) / ahead;
            // Along it and across it, as the camera sees both.
            x = overX * cos - overY * sin;
            y = overX * sin + overY * cos;
            var over = Math.sqrt(x * x + y * y).toFloat();
            if (over < 0.01) {
                x = 1.0;
                y = 0.0;
            } else {
                x /= over;
                y /= over;
            }
            var long = half + over / 2;
            var deep = y * y * long * long + x * x * half * half;
            var square = ahead * ahead;
            if (square - deep < SHADOW_NEAREST) { continue; }
            var scale = walls.focal / ahead;
            // Its near end is larger on the screen than its far one, which moves its middle down.
            up *= scale * square / (square - deep);
            var down = up * 2 / (ahead * size);
            scale *= 2.0 / size;
            var a = (x - lean * y) * long * scale;
            var b = (y + lean * x) * half * scale;
            var c = -y * long * down;
            var d = x * half * down;
            var left = (which + 0.5) * size;
            mMatrix.setMatrix([a, b, walls.middle + lean * walls.focal - a * left - b * size / 2, c, d, walls.horizon + up - c * left - d * size / 2]);
            mLook[:bitmapX] = which * size;
            dc.drawBitmap2(0, 0, mSheet, mLook);
        }
    }
}
