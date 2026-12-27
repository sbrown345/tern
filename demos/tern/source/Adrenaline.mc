import Toybox.Attention;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;

const RUSH_SPEED = 4.6;
// How fast it can turn after the player, in radians a second.
const RUSH_TURNS = 1.6;
const RUSH_FROM = 0.55;
// Time slows once it is so near and coming at the player, and comes back by itself once it is as near as the second.
const SLOWS_FROM = 2.25;
const SLOWS_TO = 1.15;
const RUSH_HITS = 0.42;
const RUSH_PASSES = 0.45;
const RUSH_WIDE = 0.18;
const RUSH_POWER = 5.0;
const RUSH_MS = 6000;
const SLOW = 0.035;
const SLOW_STEP_MS = 10;
const TURNS_TO_MS = 260;
const GUN_DROPS_MS = 240;
// A finger that was walking when time slowed lifts without leaving a mark.
const DEAF_MS = 300;
const FULL_MS = 420;
const FIRST_SHOT_MS = 90;
const SHOTS_APART_MS = 115;
const VOLLEY_ENDS_MS = 260;
const VOLLEY_HURTS = 2;
const TRACE_MS = 130;
const FINGER = 0.1;
const HEART_SLOW_MS = 900;
const HEART_FAST_MS = 380;
const BEZEL_GAP = 5;
const BEZEL_SPAN = 26;
const BEZEL_PEN = 12;
const MARK_LEAST = 24;
// Of the rings that darken the rim, from the edge in.
const SHADE_PEN = 26;
const SHADES = [0xA0100406, 0x50100406] as Array<Number>;
const HINT_FROM_MS = 350;
const HEART = CUE_MORE + 2;

enum { RUSH_IDLE, RUSH_THINK, RUSH_FIRE }
enum { MARK_PLACE, MARK_CHARGE, MARK_MACHINE, MARK_BARREL, MARK_SHOT }

// Whether the player has come through such a moment, and so knows what to do.
var lived as Boolean = false;

// A charge that a machine has sent at the player. It welds a plate over whatever it hits.
(:extendedCode)
class Charge {
    var x as Float;
    var y as Float;
    var z as Float;
    var dx as Float;
    var dy as Float;
    var age as Number = 0;
    var puffIn as Float = 0.0;
    // The place it is meant to mend, or null for one that is sent at the player.
    var mends as Array<Float>?;

    function initialize(x_ as Float, y_ as Float, z_ as Float, dx_ as Float, dy_ as Float) {
        x = x_;
        y = y_;
        z = z_;
        dx = dx_;
        dy = dy_;
    }
}

// Where the player has tapped, or what: a mark on a thing goes with it.
(:extendedCode)
class Mark {
    var kind as Number;
    var on as Monster or Charge or Barrel or Shot or Null;
    var x as Float;
    var y as Float;
    var z as Float;

    function initialize(kind_ as Number, on_ as Monster or Charge or Barrel or Shot or Null, x_ as Float, y_ as Float, z_ as Float) {
        kind = kind_;
        on = on_;
        x = x_;
        y = y_;
        z = z_;
    }

    function follow() as Void {
        if (on == null) { return; }
        x = (on as Charge).x;
        y = (on as Charge).y;
    }
}

// The moment before a hit that would kill: time nearly stops, the player taps what to shoot, and then the gun fires at each in turn.
(:extendedCode)
class Adrenaline {
    var phase as Number = RUSH_IDLE;
    var charge as Charge?;
    var marks as Array<Mark> = [] as Array<Mark>;
    var most as Number = 0;
    // Real time since time slowed, or since it came back.
    var since as Number = 0;
    var fired as Number = 0;
    private var mStory as Story;
    private var mTurned as Number = 0;
    private var mFullFor as Number = 0;
    private var mBeatIn as Number = 0;
    private var mOwed as Float = 0.0;

    function initialize(story as Story) {
        mStory = story;
    }

    function busy() as Boolean {
        return phase != RUSH_IDLE;
    }

    // One machine of a group sends a charge at a place, or at the player, who will have so many marks.
    function launch(group as Number, many as Number, mends as Array<Float>?, world as World) as Void {
        for (var i = 0; i < world.monsters.size() && charge == null; i++) {
            var m = world.monsters[i];
            if (m.group != group || m.dyingFor >= 0) { continue; }
            var dx = (mends == null ? world.x : mends[0]) - m.x;
            var dy = (mends == null ? world.y : mends[1]) - m.y;
            var far = Math.sqrt(dx * dx + dy * dy).toFloat() + 0.01;
            dx /= far;
            dy /= far;
            charge = new Charge(m.x + RUSH_FROM * dx, m.y + RUSH_FROM * dy, m.z + CHEST, dx, dy);
            (charge as Charge).mends = mends;
            m.poseFor = SWUNG_MS;
            most = many;
            world.sound(CUE_LAUNCH);
        }
    }

    // Goes by the world's own time.
    function advance(step as Number, world as World) as Void {
        var c = charge;
        if (c == null) { return; }
        c.age += step;
        var mends = c.mends;
        var dx = (mends == null ? world.x : mends[0]) - c.x;
        var dy = (mends == null ? world.y : mends[1]) - c.y;
        var far = Math.sqrt(dx * dx + dy * dy).toFloat() + 0.001;
        // From the side it is on, no more than it can turn.
        var off = (dx * c.dy - dy * c.dx) / far;
        var most_ = RUSH_TURNS * step / 1000;
        off = off > most_ ? most_ : off < -most_ ? -most_ : off;
        var wasX = c.dx;
        c.dx += off * c.dy;
        c.dy -= off * wasX;
        var by = RUSH_SPEED * step / 1000;
        var ahead = dx * c.dx + dy * c.dy;
        // Nor past the player in a long frame.
        if (ahead > 0 && by > ahead) { by = ahead; }
        c.x += c.dx * by;
        c.y += c.dy * by;
        c.puffIn -= by;
        if (c.puffIn <= 0) {
            c.puffIn = PUFF_EVERY / 2;
            world.puffs.add(new Remains(c.x - 0.2 * c.dx, c.y - 0.2 * c.dy, c.z, true));
        }
        dx = (mends == null ? world.x : mends[0]) - c.x;
        dy = (mends == null ? world.y : mends[1]) - c.y;
        if (dx * dx + dy * dy < RUSH_HITS * RUSH_HITS) {
            burst(world);
            if (mends != null) { return; }
            world.hurt(world.health, c.x - c.dx, c.y - c.dy);
            phase = RUSH_IDLE;
        } else if (c.age > RUSH_MS || !world.level.clear(c.x, c.y, c.z, c.x + 0.1 * c.dx, c.y + 0.1 * c.dy, c.z, world.doors) || !world.floorAt(c.x, c.y) && world.level.cells[c.y.toNumber() * LEVEL_WIDE + c.x.toNumber()] != CELL_PIT) {
            burst(world);
        }
    }

    private function burst(world as World) as Void {
        var c = charge as Charge;
        charge = null;
        world.blasts.add(new Remains(c.x, c.y, c.z, false));
        world.shook = true;
        world.sound(CUE_BOOM);
    }

    // Whether nothing but this moment can save the player.
    private function dooms(world as World) as Boolean {
        var c = charge;
        if (c == null || c.mends != null || world.staged || world.over != OVER_NOT) { return false; }
        var dx = world.x - c.x;
        var dy = world.y - c.y;
        var ahead = dx * c.dx + dy * c.dy;
        return ahead > 0 && ahead < SLOWS_FROM && (dx * c.dy - dy * c.dx).abs() < RUSH_PASSES && world.level.clear(c.x, c.y, c.z, world.x, world.y, world.z + EYE, world.doors);
    }

    // Takes real time and returns how much of it passes in the world.
    function pace(ms as Number, world as World) as Number {
        if (phase == RUSH_IDLE) {
            if (!dooms(world)) { return ms; }
            phase = RUSH_THINK;
            since = 0;
            fired = 0;
            marks = [] as Array<Mark>;
            mTurned = 0;
            mFullFor = 0;
            mBeatIn = 0;
            mOwed = 0.0;
        }
        since += ms;
        world.halt();
        if (world.over != OVER_NOT) {
            phase = RUSH_IDLE;
            return ms;
        }
        if (phase == RUSH_FIRE) {
            while (fired < marks.size() && since >= FIRST_SHOT_MS + fired * SHOTS_APART_MS) { shoot(marks[fired], world); }
            if (fired == marks.size() && since > FIRST_SHOT_MS + fired * SHOTS_APART_MS + VOLLEY_ENDS_MS) {
                phase = RUSH_IDLE;
                lived = true;
            }
            return ms;
        }
        face(ms, world);
        beat(ms, world);
        mFullFor = marks.size() < most ? 0 : mFullFor + ms;
        if (mFullFor > FULL_MS || charge == null || left(world) <= 0) { release(); }
        mOwed += ms * SLOW;
        // The machines take so long to think that they do it in one frame of three.
        if (mOwed < SLOW_STEP_MS) { return 0; }
        var whole = mOwed.toNumber();
        mOwed -= whole;
        return whole;
    }

    // How much of the time to think is left, of 1.
    function left(world as World) as Float {
        var c = charge;
        if (c == null) { return 0.0; }
        var dx = world.x - c.x;
        var dy = world.y - c.y;
        return (Math.sqrt(dx * dx + dy * dy).toFloat() - SLOWS_TO) / (SLOWS_FROM - SLOWS_TO);
    }

    // Turns the player to what is coming, wherever they looked.
    private function face(ms as Number, world as World) as Void {
        var c = charge;
        if (c == null || mTurned >= TURNS_TO_MS) { return; }
        var turn = Math.atan2(c.x - world.x, c.y - world.y).toFloat() - world.heading;
        turn = turn > Math.PI ? turn - TURN : turn < -Math.PI ? turn + TURN : turn;
        var rest = TURNS_TO_MS - mTurned;
        world.heading += turn * (ms < rest ? ms.toFloat() / rest : 1.0);
        world.heading = world.heading < 0 ? world.heading + TURN : world.heading >= TURN ? world.heading - TURN : world.heading;
        mTurned += ms;
    }

    private function beat(ms as Number, world as World) as Void {
        mBeatIn -= ms;
        if (mBeatIn > 0) { return; }
        mBeatIn = HEART_FAST_MS + ((HEART_SLOW_MS - HEART_FAST_MS) * left(world)).toNumber();
        if (world.cue == CUE_NONE) { world.sound(HEART); }
        if (Attention has :vibrate) { Attention.vibrate([new Attention.VibeProfile(45, 60), new Attention.VibeProfile(0, 90), new Attention.VibeProfile(30, 50)] as Array<Attention.VibeProfile>); }
    }

    // How far the heart is into a beat, from 1 to 0.
    function throb() as Float {
        return mBeatIn <= 0 ? 0.0 : mBeatIn.toFloat() / HEART_SLOW_MS;
    }

    // How far the gun is down out of the way of what there is to tap, of 1.
    function lowered() as Float {
        return phase != RUSH_THINK ? 0.0 : since < GUN_DROPS_MS ? since.toFloat() / GUN_DROPS_MS : 1.0;
    }

    function release() as Void {
        if (phase != RUSH_THINK) { return; }
        phase = RUSH_FIRE;
        since = 0;
    }

    // Takes the last mark away, or returns false if there is none.
    function undo() as Boolean {
        if (phase != RUSH_THINK || marks.size() == 0) { return false; }
        marks.remove(marks[marks.size() - 1]);
        return true;
    }

    function tap(x as Number, y as Number, walls as Walls, world as World) as Void {
        if (phase != RUSH_THINK || since < DEAF_MS || marks.size() >= most) { return; }
        marks.add(nearest(x, y, walls, world));
    }

    // What is under the finger, or else the wall behind it.
    private function nearest(x as Number, y as Number, walls as Walls, world as World) as Mark {
        var best = null as Mark?;
        var least = 1.0;
        var all = targets(world);
        for (var i = 0; i < all.size(); i++) {
            var t = all[i];
            var at = place(walls, t.x, t.y, t.z);
            if (at == null) { continue; }
            var reach = halfOf(t) * walls.focal / at[2];
            if (reach < 2 * FINGER * walls.middle) { reach = 2 * FINGER * walls.middle; }
            var part = Math.sqrt((at[0] - x) * (at[0] - x) + (at[1] - y) * (at[1] - y)).toFloat() / reach;
            // What comes at the player is what they mean, if it is in front of something else.
            if (t.kind == MARK_CHARGE) { part *= 0.6; }
            if (part >= least || !world.level.clear(world.x, world.y, world.z + EYE, t.x, t.y, t.z, world.doors)) { continue; }
            least = part;
            best = t;
        }
        if (best != null) { return best; }
        var way = world.heading + Math.atan2(x - walls.middle, walls.focal).toFloat();
        var s = Math.sin(way).toFloat();
        var c = Math.cos(way).toFloat();
        var far = (mStory.arms as Arms).cast(world, world.x, world.y, s, c, RAY_MOST)[0];
        var ahead = far * Math.cos(way - world.heading).toFloat();
        var z = walls.eye + (walls.horizon - y) * ahead / walls.focal;
        return new Mark(MARK_PLACE, null, world.x + s * far, world.y + c * far, z);
    }

    private function halfOf(m as Mark) as Float {
        return m.kind == MARK_MACHINE ? MONSTER_SIZE[(m.on as Monster).kind] / 2 : m.kind == MARK_BARREL ? BARREL_WIDE / 2 : RUSH_WIDE;
    }

    private function targets(world as World) as Array<Mark> {
        var all = [] as Array<Mark>;
        var c = charge;
        if (c != null) { all.add(new Mark(MARK_CHARGE, c, c.x, c.y, c.z)); }
        for (var i = 0; i < world.monsters.size(); i++) {
            var m = world.monsters[i];
            if (m.dyingFor < 0) { all.add(new Mark(MARK_MACHINE, m, m.x, m.y, m.z + MONSTER_HEIGHT[m.kind])); }
        }
        for (var i = 0; i < world.barrels.size(); i++) {
            var b = world.barrels[i];
            all.add(new Mark(MARK_BARREL, b, b.x, b.y, b.z + 0.35));
        }
        for (var i = 0; i < world.shots.size(); i++) {
            var s = world.shots[i];
            all.add(new Mark(MARK_SHOT, s, s.x, s.y, s.z));
        }
        return all;
    }

    // One of the volley, which takes no cells. It is spent on something that an earlier one has dealt with, too.
    private function shoot(m as Mark, world as World) as Void {
        fired++;
        m.follow();
        world.lightFor = LIGHT_MS;
        world.flashes = MUZZLE_LIGHT;
        var kills = world.kills;
        var arms = mStory.arms as Arms;
        arms.land(m.x, m.y, m.z, GUN, -1);
        if (m.kind == MARK_CHARGE) {
            if (charge != null) { burst(world); }
        } else if (m.kind == MARK_MACHINE) {
            if ((m.on as Monster).dyingFor < 0) { world.strike(m.on as Monster, VOLLEY_HURTS); }
        } else if (m.kind == MARK_BARREL) {
            var b = m.on as Barrel;
            b.fuse = 0;
        } else if (m.kind == MARK_SHOT) {
            world.shots.remove(m.on as Shot);
        } else {
            var was = world.heading;
            world.heading = Math.atan2(m.x - world.x, m.y - world.y).toFloat();
            mStory.struck(world);
            world.heading = was;
        }
        world.sound(world.kills > kills ? CUE_SLAIN : m.kind == MARK_MACHINE ? CUE_STRUCK : CUE_SHOT);
        arms.punch.start(GUN, false, 1);
    }

    // Where a place shows on the screen and how far ahead that is, or null behind the player.
    private function place(walls as Walls, x as Float, y as Float, z as Float) as Array<Float>? {
        return (mStory.arms as Arms).place(walls, x, y, z);
    }

    function shine(lights as Lights, world as World) as Void {
        var c = charge;
        // Its glow stays, but time that stands still can't spare what its light on the walls takes.
        if (c != null && phase != RUSH_THINK) { lights.add(c.x, c.y, 0.0, RUSH_POWER, FIRE_LIGHT, LIGHT_REACH, world); }
    }

    // The charge among the walls, seen from the front, as it only ever comes at the player.
    function show(dc as Graphics.Dc, walls as Walls, lights as Lights) as Void {
        var c = charge;
        var at = c == null ? null : place(walls, c.x, c.y, c.z);
        if (c == null || at == null) { return; }
        var x = at[0];
        var y = at[1];
        var r = walls.focal * RUSH_WIDE / at[2];
        lights.gleam(dc, x, y, r * (5.4 + 0.5 * Math.sin(c.age / 9.0).toFloat()), 0xC05818);
        var rings = [1.0, 0x23262C, 0.92, 0x7C8794, 0.74, 0x3A4048, 0.62, 0xB8682E, 0.48, 0x1A1512, 0.26, 0xFF5020, 0.13, 0xFFE8B0] as Array<Float or Number>;
        for (var i = 0; i < rings.size(); i += 2) {
            dc.setColor(rings[i + 1] as Number, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(x, y, r * rings[i]);
        }
        dc.setColor(0xD8DEE6, Graphics.COLOR_TRANSPARENT);
        for (var i = 0; i < 4; i++) {
            var way = c.age / 60.0 + i * Math.PI / 2;
            dc.fillCircle(x + 0.83 * r * Math.sin(way), y - 0.83 * r * Math.cos(way), 0.08 * r + 1);
        }
    }

    // What lies over the view while time is slow and while the gun fires. The gun's muzzle is at fromX, fromY.
    function over(dc as Graphics.Dc, walls as Walls, lights as Lights, screens as Screens, fromX as Float, fromY as Float) as Void {
        var middle = walls.middle;
        if (phase == RUSH_THINK) {
            bezel(dc, middle);
            if (!lived && marks.size() == 0 && since > HINT_FROM_MS) { screens.prompt(dc, "TAP WHAT TO SHOOT"); }
        }
        for (var i = 0; i < marks.size(); i++) {
            var m = marks[i];
            if (i >= fired) { m.follow(); }
            var at = place(walls, m.x, m.y, m.z);
            if (at == null) { continue; }
            if (i >= fired) {
                sign(dc, at, i, walls, screens);
                continue;
            }
            var ms = since - FIRST_SHOT_MS - i * SHOTS_APART_MS;
            if (ms > TRACE_MS) { continue; }
            (mStory.arms as Arms).streak(dc, [fromX, fromY] as Array<Float>, at, 7.0, 2.0, AMBER);
            (mStory.arms as Arms).streak(dc, [fromX, fromY] as Array<Float>, at, 2.5, 1.0, 0xFFF4D0);
            lights.gleam(dc, at[0], at[1], walls.focal * 0.7 / at[2], 0xE09030);
        }
    }

    // One piece round the edge for each mark, which goes out as it is used, on a rim that beats.
    private function bezel(dc as Graphics.Dc, middle as Float) as Void {
        var beats = throb();
        // All but the middle of the view goes dark.
        dc.setPenWidth(SHADE_PEN);
        for (var i = 0; i < SHADES.size(); i++) {
            dc.setStroke(SHADES[i]);
            dc.drawCircle(middle, middle, middle - SHADE_PEN * (i + 0.5));
        }
        dc.setPenWidth(6 + 14 * beats);
        dc.setColor(0x7A1410, Graphics.COLOR_TRANSPARENT);
        dc.drawCircle(middle, middle, middle - 2);
        dc.setPenWidth(BEZEL_PEN);
        var from = 90 + (most * BEZEL_SPAN - BEZEL_GAP) / 2;
        for (var i = 0; i < most; i++) {
            var at = from - i * BEZEL_SPAN;
            dc.setColor(i < marks.size() ? 0x4A3418 : AMBER, Graphics.COLOR_TRANSPARENT);
            dc.drawArc(middle, middle, middle - 20, Graphics.ARC_CLOCKWISE, at, at - BEZEL_SPAN + BEZEL_GAP);
        }
        dc.setPenWidth(1);
    }

    // A ring with its number. Later marks on the same thing go beside the first.
    private function sign(dc as Graphics.Dc, at as Array<Float>, i as Number, walls as Walls, screens as Screens) as Void {
        var m = marks[i];
        var same = 0;
        for (var k = 0; k < i; k++) {
            if (m.on != null && m.on == marks[k].on) { same++; }
        }
        var r = halfOf(m) * walls.focal / at[2] + 8;
        r = r < MARK_LEAST ? MARK_LEAST : r > walls.middle / 3 ? walls.middle / 3 : r;
        if (same == 0) {
            dc.setPenWidth(4);
            dc.setColor(AMBER, Graphics.COLOR_TRANSPARENT);
            for (var k = 0; k < 4; k++) { dc.drawArc(at[0], at[1], r, Graphics.ARC_COUNTER_CLOCKWISE, 90 * k + 18, 90 * k + 72); }
            dc.setPenWidth(1);
        }
        screens.figure(dc, i + 1, at[0] + (at[0] > walls.middle ? -1 : 1) * (r * 0.75 + 24 * same), at[1] - r * 0.75);
    }
}
