import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

const MOST_WRECKS = 4;
const WRECK_SPARKS = 9;
const WRECK_SPARKS_MS = 620.0;
const WRECK_SPARK_TAIL = 0.045;
const WRECK_SPARK_FALLS = 2.2;
const WRECK_FLASH_MS = 130.0;
const WRECK_GLOWS_MS = 420.0;
const WRECK_SMOKE_FROM = 260;
const WRECK_SMOKE_MS = 1500.0;
const WRECK_PUFFS = 4;
const WRECK_SMOKE = 0x90847C;
const WRECK_FALLS = 5.0;
const WRECK_BOUNCES = 0.35;
const WRECK_LIES = 0.02;
// Each piece in turn shrinks away, as every one costs time in each frame.
const WRECK_GOES_FROM = 3000;
const WRECK_GOES_APART = 400;
const WRECK_GOES_MS = 450.0;
const WRECK_MARK_FROM = 200;
const WRECK_NEAREST = 0.3;
// The air that a hole lets out takes loose pieces along.
const GASH_PULLS_MS = 3000;
const GASH_PULL = 9.0;
const GASH_REACH = 5.0;
const GASH_UP = 0.6;
const GASH_PLANET_UP = -0.02;
// How many pixels of a torn edge glow.
const GASH_EDGE = 4;
const GASH_PLATES = [0x3E4146, 0x2A2C30, 0x4A4E54, 0x34373C] as Array<Number>;

enum { WRECK_CANISTER, WRECK_MACHINE, WRECK_CHARGE }
// Of each kind: how many pieces fly off it, how large it all is, and the colours of its pieces.
const WRECK_PIECES = [6, 5, 3] as Array<Number>;
const WRECK_SIZES = [1.0, 0.6, 0.8] as Array<Float>;
const WRECK_COLOURS = [[0xE8DCC4, 0xE05A28, 0x6A6660, 0xE8DCC4], [0xD8CCB4, 0x8A5A38, 0x4A4E56, 0xB8B0A0], [0x5A5650, 0x3C3A3A, 0x6A6660, 0x4A4640]] as Array<Array<Number> >;

enum { BIT_X, BIT_Y, BIT_Z, BIT_GOES_X, BIT_GOES_Y, BIT_GOES_Z, BIT_WIDE, BIT_TALL, BIT_TURN, BIT_SPIN, BIT_TIPS, BIT_LIES, BIT_LEFT }

// What an explosion leaves besides its fireball: sparks, pieces that fly and then lie there, smoke, and a burnt floor.
(:extendedCode)
class Wreck {
    var x as Float;
    var y as Float;
    var z as Float;
    // Who or what blew up, to know it by.
    var of as Object;
    var age as Number = 0;
    private var mKind as Number;
    private var mFoot as Float;
    private var mBits as Array<Array<Float> > = [] as Array<Array<Float> >;
    // Of each spark which way it goes.
    private var mSparks as Array<Float> = [] as Array<Float>;

    function initialize(of_ as Object, kind as Number, x_ as Float, y_ as Float, z_ as Float, level as Level) {
        of = of_;
        mKind = kind;
        x = x_;
        y = y_;
        z = z_;
        mFoot = level.height(x, y, z);
        var size = WRECK_SIZES[kind];
        for (var i = 0; i < WRECK_PIECES[kind]; i++) {
            var way = TURN * (i + chance()) / WRECK_PIECES[kind];
            var speed = (0.8 + 1.6 * chance()) * size;
            mBits.add([x, y, z, speed * Math.sin(way), speed * Math.cos(way), (1.2 + 1.7 * chance()) * size, (0.045 + 0.05 * chance()) * size, (0.03 + 0.03 * chance()) * size, TURN * chance(), 7.0 - 14 * chance(), (6 + 9 * chance()) / 1000, 0.0, 1.0] as Array<Float>);
        }
        for (var i = 0; i < WRECK_SPARKS; i++) {
            var way = TURN * (i + chance()) / WRECK_SPARKS;
            var up = 1.3 * chance() - 0.25;
            var speed = (2.0 + 2.6 * chance()) * size;
            mSparks.add(speed * Math.sin(way).toFloat());
            mSparks.add(speed * Math.cos(way).toFloat());
            mSparks.add(speed * up);
        }
    }

    private function chance() as Float {
        return (Math.rand() & 1023) / 1024.0;
    }

    // `gash` is a hole in the hull that air still goes out of.
    function advance(step as Number, level as Level, gash as Gash?) as Void {
        age += step;
        var t = (step > 100 ? 100 : step) / 1000.0;
        for (var i = mBits.size() - 1; i >= 0; i--) {
            var b = mBits[i];
            var left = 1 - (age - WRECK_GOES_FROM - WRECK_GOES_APART * i) / WRECK_GOES_MS;
            if (left <= 0) {
                mBits.remove(b);
                continue;
            }
            b[BIT_LEFT] = left < 1 ? left : 1.0;
            var pulled = gash != null && gash.pulls(b[BIT_X], b[BIT_Y]);
            if (b[BIT_LIES] > 0 && !pulled) { continue; }
            if (pulled) {
                var dx = (gash as Gash).x - b[BIT_X];
                var dy = (gash as Gash).y - b[BIT_Y];
                var far = Math.sqrt(dx * dx + dy * dy).toFloat() + 0.1;
                b[BIT_GOES_X] += GASH_PULL * t * dx / far;
                b[BIT_GOES_Y] += GASH_PULL * t * dy / far;
                b[BIT_GOES_Z] += (WRECK_FALLS + 14 * (mFoot + GASH_UP - b[BIT_Z]) - 4 * b[BIT_GOES_Z]) * t;
                b[BIT_LIES] = 0.0;
                if (far < 0.3) {
                    mBits.remove(b);
                    continue;
                }
            }
            b[BIT_GOES_Z] -= WRECK_FALLS * t;
            for (var k = 0; k < 2; k++) {
                var was = b[k];
                b[k] += b[BIT_GOES_X + k] * t;
                var what = level.cells[b[BIT_Y].toNumber() * LEVEL_WIDE + b[BIT_X].toNumber()];
                if (what == CELL_SOLID || what < 0) {
                    b[k] = was;
                    b[BIT_GOES_X + k] *= -WRECK_BOUNCES;
                }
            }
            b[BIT_Z] += b[BIT_GOES_Z] * t;
            b[BIT_TURN] += b[BIT_SPIN] * t;
            if (b[BIT_Z] > mFoot + WRECK_LIES) { continue; }
            b[BIT_Z] = mFoot + WRECK_LIES;
            if (b[BIT_GOES_Z] < -0.9) {
                b[BIT_GOES_X] *= 0.6;
                b[BIT_GOES_Y] *= 0.6;
                b[BIT_GOES_Z] *= -WRECK_BOUNCES;
            } else {
                b[BIT_LIES] = 1.0;
            }
        }
    }

    // Whether nothing more of it will show.
    function gone() as Boolean {
        return mKind != WRECK_CANISTER && mBits.size() == 0 && age > WRECK_SMOKE_FROM + WRECK_SMOKE_MS;
    }

    // `tint` is the light that falls there.
    function show(dc as Graphics.Dc, walls as Walls, lights as Lights, tint as Number) as Void {
        if (walls.flip < 0) { return; }
        var dx = x - walls.x;
        var dy = y - walls.y;
        var ahead = dx * walls.sin + dy * walls.cos;
        if (ahead < WRECK_NEAREST) { return; }
        var scale = walls.focal / ahead;
        var atX = walls.middle + (dx * walls.cos - dy * walls.sin) * scale;
        var atY = walls.horizon + (walls.eye - z) * scale;
        var size = WRECK_SIZES[mKind];
        if (mKind == WRECK_CANISTER && age > WRECK_MARK_FROM) { mark(dc, walls, scale, atX, ahead); }
        if (age < WRECK_GLOWS_MS) {
            lights.gleam(dc, atX, atY, scale * size * 3.0, dimmed(0xC04C10, 1 - age / WRECK_GLOWS_MS));
            if (age < WRECK_FLASH_MS) { lights.gleam(dc, atX, atY, scale * size * 1.7, dimmed(0xFFE8B0, 1 - age / WRECK_FLASH_MS)); }
        }
        pieces(dc, walls, tint);
        if (age < WRECK_SPARKS_MS) { sparks(dc, walls); }
        if (age > WRECK_SMOKE_FROM && age < WRECK_SMOKE_FROM + WRECK_SMOKE_MS) { smoke(dc, walls, scale, atX, atY, size, multiplied(WRECK_SMOKE, tint)); }
    }

    private function mark(dc as Graphics.Dc, walls as Walls, scale as Float, atX as Float, ahead as Float) as Void {
        var sheet = walls.kit.sprites[SHADE_SPRITE];
        var wide = sheet.getWidth();
        var across = 1.5 * scale / wide;
        var down = across * (walls.eye - mFoot) / ahead;
        if (down <= 0) { return; }
        var matrix = new Graphics.AffineTransform();
        matrix.setMatrix([across, 0.0, atX - across * wide / 2, 0.0, down, walls.horizon + (walls.eye - mFoot) * scale - down * wide / 2]);
        dc.drawBitmap2(0, 0, sheet, {:transform => matrix});
    }

    // Each a plate that tumbles, so that it is seen now broad and now thin, and catches more light when it is broad. A thick line is the cheapest there is.
    private function pieces(dc as Graphics.Dc, walls as Walls, tint as Number) as Void {
        var colours = WRECK_COLOURS[mKind];
        var fromX = walls.x;
        var fromY = walls.y;
        var sin = walls.sin;
        var cos = walls.cos;
        var eye = walls.eye;
        for (var i = 0; i < mBits.size(); i++) {
            var b = mBits[i];
            var dx = b[BIT_X] - fromX;
            var dy = b[BIT_Y] - fromY;
            var ahead = dx * sin + dy * cos;
            if (ahead < WRECK_NEAREST) { continue; }
            var scale = walls.focal / ahead;
            var up = eye - b[BIT_Z];
            var atX = walls.middle + (dx * cos - dy * sin) * scale;
            var atY = walls.horizon + up * scale;
            var turn = b[BIT_TURN];
            scale *= b[BIT_LEFT];
            var acrossX = scale * b[BIT_WIDE] * Math.cos(turn).toFloat();
            var acrossY = scale * b[BIT_WIDE] * Math.sin(turn).toFloat();
            var tips = 0.45;
            if (b[BIT_LIES] > 0) {
                if (up <= 0) { continue; }
                tips = up / ahead;
                acrossY *= tips;
            } else {
                tips = Math.sin(age * b[BIT_TIPS]).toFloat().abs();
            }
            dc.setColor(multiplied(dimmed(colours[i % 4], 0.45 + 0.55 * tips), tint), Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(2 * scale * b[BIT_TALL] * tips + 1.5);
            dc.drawLine(atX - acrossX, atY - acrossY, atX + acrossX, atY + acrossY);
        }
        dc.setPenWidth(1);
    }

    private function sparks(dc as Graphics.Dc, walls as Walls) as Void {
        var t = age / 1000.0;
        var past = t - WRECK_SPARK_TAIL;
        if (past < 0) { past = 0.0; }
        // The air slows them.
        var now = t * (1 - 0.55 * t);
        var long = now - past * (1 - 0.55 * past);
        var falls = WRECK_SPARK_FALLS * t * t;
        var fell = falls - WRECK_SPARK_FALLS * past * past;
        var part = age / WRECK_SPARKS_MS;
        dc.setColor(part < 0.3 ? 0xFFF4C0 : part < 0.65 ? 0xFFA038 : 0xC04810, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(part < 0.3 ? 3 : 2);
        var sin = walls.sin;
        var cos = walls.cos;
        var fromX = x - walls.x;
        var fromY = y - walls.y;
        var ahead = fromX * sin + fromY * cos;
        var aside = fromX * cos - fromY * sin;
        var all = mSparks;
        for (var i = 0; i < all.size(); i += 3) {
            var goesAhead = all[i] * sin + all[i + 1] * cos;
            var far = ahead + goesAhead * now;
            var goesUp = all[i + 2];
            var up = z + goesUp * now - falls;
            if (far < WRECK_NEAREST || up < mFoot) { continue; }
            var scale = walls.focal / far;
            var goesAside = all[i] * cos - all[i + 1] * sin;
            var atX = walls.middle + (aside + goesAside * now) * scale;
            var atY = walls.horizon + (walls.eye - up) * scale;
            dc.drawLine(atX, atY, atX - goesAside * long * scale, atY + (goesUp * long - fell) * scale);
        }
        dc.setPenWidth(1);
    }

    private function smoke(dc as Graphics.Dc, walls as Walls, scale as Float, atX as Float, atY as Float, size as Float, tint as Number) as Void {
        var matrix = new Graphics.AffineTransform();
        var look = {:transform => matrix, :tintColor => tint};
        for (var k = 0; k < WRECK_PUFFS; k++) {
            var part = (age - WRECK_SMOKE_FROM - 90 * k) / (WRECK_SMOKE_MS - 90 * WRECK_PUFFS);
            if (part <= 0 || part >= 1) { continue; }
            var sheet = walls.kit.sprites[STEAM_SPRITE + (part * STEAM_THINS).toNumber()];
            var half = sheet.getWidth() / 2;
            var grow = scale * size * (0.45 + 0.55 * part) / (2 * half);
            var turn = k * 2.1 + part * (k % 2 == 0 ? 1.1 : -1.1);
            var s = Math.sin(turn).toFloat() * grow;
            var c = Math.cos(turn).toFloat() * grow;
            var toX = atX + scale * size * (0.2 + 0.12 * part) * Math.sin(k * 2.4).toFloat();
            var toY = atY - scale * size * (0.55 * part + 0.13 * Math.cos(k * 2.4).toFloat());
            matrix.setMatrix([c, -s, toX - (c - s) * half, s, c, toY - (s + c) * half]);
            dc.drawBitmap2(0, 0, sheet, look);
        }
    }
}

// A hole blown in the hull: torn plates round the stars and the planet, and the air that goes out of it.
(:extendedCode)
class Gash {
    const SPIKES = 3;
    const STREAKS = 6;
    const GLOWS_MS = 5000.0;

    // The middle of the opening.
    var x as Float;
    var y as Float;
    private var mDoor as Door;
    private var mOutX as Number;
    private var mOutY as Number;
    var age as Number = 0;
    // Of each side's torn edge: its points, how far across the opening each is and how far up.
    private var mStrips as Array<Array<Float> > = [] as Array<Array<Float> >;
    // Null until the level's opening is over, as that has a large picture of its own.
    var sky as Outlook?;

    function initialize(door as Door, level as Level) {
        mDoor = door;
        var next = door.across ? LEVEL_WIDE : 1;
        var out = level.cells[door.y * LEVEL_WIDE + door.x + next] == CELL_SOLID ? 1 : -1;
        mOutX = door.across ? 0 : out;
        mOutY = door.across ? out : 0;
        x = door.x + 0.5 + 0.49 * mOutX;
        y = door.y + 0.5 + 0.49 * mOutY;
        var seed = 23;
        for (var side = 0; side < 4; side++) {
            var strip = [] as Array<Float>;
            for (var i = 0; i <= 2 * SPIKES; i++) {
                seed = (seed * 1103 + 12345) & 0xFFFF;
                var on = (i + (i == 0 || i == 2 * SPIKES ? 0 : (seed & 255) / 255.0 - 0.5)).toFloat() / (2 * SPIKES);
                var in = (i % 2 == 0 ? 0.01 : 0.06 + 0.2 * (seed >> 8 & 255) / 255).toFloat();
                // Along the foot and the top, then up the left and the right.
                strip.add(side < 2 ? on : side == 2 ? in : 1 - in);
                strip.add(side == 0 ? in : side == 1 ? 1 - in : on);
            }
            mStrips.add(strip);
        }
    }

    function open() as Boolean {
        return mDoor.open >= 1;
    }

    function pulls(fromX as Float, fromY as Float) as Boolean {
        return open() && age < GASH_PULLS_MS && (fromX - x).abs() + (fromY - y).abs() < GASH_REACH;
    }

    function advance(step as Number, films as Boolean) as Void {
        if (sky == null && !films) { sky = new Outlook((Math.toDegrees(Math.atan2(mOutX, mOutY)) + 366).toNumber() % 360, GASH_PLANET_UP, true); }
        if (open()) { age += step; }
    }

    // In front of the wall that stands behind the opening, and in the room before it.
    function places() as Array<Array<Float> > {
        var all = [[x, y, 0.7] as Array<Float>] as Array<Array<Float> >;
        if (age < GASH_PULLS_MS) { all.add([x - mOutX * 1.1, y - mOutY * 1.1, 0.7] as Array<Float>); }
        return all;
    }

    function show(dc as Graphics.Dc, walls as Walls, which as Number) as Void {
        if (walls.flip < 0) { return; }
        if (which == 1) {
            rush(dc, walls);
            return;
        }
        // The opening's left edge and its right: how far aside and how far ahead.
        var s = walls.sin;
        var c = walls.cos;
        var dx = x - walls.x;
        var dy = y - walls.y;
        var alongX = mOutY * 0.5;
        var alongY = -mOutX * 0.5;
        var z0 = (dx - alongX) * s + (dy - alongY) * c;
        var z1 = (dx + alongX) * s + (dy + alongY) * c;
        var x0 = (dx - alongX) * c - (dy - alongY) * s;
        var x1 = (dx + alongX) * c - (dy + alongY) * s;
        if (dx * mOutX + dy * mOutY < 0.05 || z0 < 0.05 && z1 < 0.05) { return; }
        if (z0 < 0.05) {
            x0 += (x1 - x0) * (0.05 - z0) / (z1 - z0);
            z0 = 0.05;
        } else if (z1 < 0.05) {
            x1 += (x0 - x1) * (0.05 - z1) / (z0 - z1);
            z1 = 0.05;
        }
        var width = dc.getWidth();
        var left = walls.middle + x0 * walls.focal / z0;
        var right = walls.middle + x1 * walls.focal / z1;
        if (right <= 0 || left >= width || right - left < 2) { return; }
        var far = z0 > z1 ? z0 : z1;
        var foot = mDoor.z;
        var top = walls.horizon + (walls.eye - foot - WALL) * walls.focal / far;
        var bottom = walls.horizon + (walls.eye - foot) * walls.focal / far;
        dc.setClip(left < 0 ? 0 : left, top < 0 ? 0 : top, (right > width ? width : right) - (left < 0 ? 0 : left) + 1, (bottom > width ? width : bottom) - (top < 0 ? 0 : top) + 1);
        var beyond = sky;
        if (beyond != null) {
            beyond.between(left, right, walls);
            beyond.draw(dc, walls);
        }
        dc.clearClip();
        rim(dc, walls, left, right, z0, z1, foot);
    }

    // The torn plates: a ragged strip along each side, and its edge for as long as it glows.
    private function rim(dc as Graphics.Dc, walls as Walls, left as Float, right as Float, z0 as Float, z1 as Float, foot as Float) as Void {
        var low = walls.horizon + (walls.eye - foot) * walls.focal / z0;
        var tall = WALL * walls.focal / z0;
        var lowBy = walls.horizon + (walls.eye - foot) * walls.focal / z1 - low;
        var tallBy = WALL * walls.focal / z1 - tall;
        var wide = right - left;
        var hot = age < GLOWS_MS ? 1 - age / GLOWS_MS : 0.0;
        for (var side = 0; side < mStrips.size(); side++) {
            var strip = mStrips[side];
            var points = [] as Array<Graphics.Point2D>;
            var edge = [] as Array<Graphics.Point2D>;
            for (var i = 0; i < strip.size(); i += 2) {
                var u = strip[i];
                var atX = left + wide * u;
                var atY = low + lowBy * u - (tall + tallBy * u) * strip[i + 1];
                points.add([atX, atY] as Graphics.Point2D);
                if (hot > 0) { edge.add([atX + (side == 2 ? GASH_EDGE : side == 3 ? -GASH_EDGE : 0), atY + (side == 0 ? -GASH_EDGE : side == 1 ? GASH_EDGE : 0)] as Graphics.Point2D); }
            }
            if (hot > 0) {
                dc.setColor(blended(GASH_PLATES[side], 0xFF7A20, hot), Graphics.COLOR_TRANSPARENT);
                dc.fillPolygon(edge);
            }
            dc.setColor(GASH_PLATES[side], Graphics.COLOR_TRANSPARENT);
            dc.fillPolygon(points);
        }
    }

    private function blended(from as Number, to as Number, part as Float) as Number {
        return dimmed(from, 1 - part) + dimmed(to, part);
    }

    // Specks and scraps, faster the nearer they are to the hole.
    private function rush(dc as Graphics.Dc, walls as Walls) as Void {
        var left = 1 - age / GASH_PULLS_MS.toFloat();
        dc.setPenWidth(2);
        for (var i = 0; i < STREAKS; i++) {
            var part = ((age + 131 * i) % 420) / 420.0;
            var near = part * part;
            var back = 2.6 * (1 - near);
            var spread = (1 - near) * 0.9 + 0.12;
            var way = i * 2.4 + age / 420 * 1.3;
            var aside = spread * Math.sin(way).toFloat();
            var up = 0.75 + 0.7 * spread * Math.cos(way).toFloat();
            var dx = x - mOutX * back + mOutY * aside - walls.x;
            var dy = y - mOutY * back + mOutX * aside - walls.y;
            var ahead = dx * walls.sin + dy * walls.cos;
            if (ahead < WRECK_NEAREST) { continue; }
            var scale = walls.focal / ahead;
            var atX = walls.middle + (dx * walls.cos - dy * walls.sin) * scale;
            var atY = walls.horizon + (walls.eye - mDoor.z - up) * scale;
            // Its tail points away from the hole.
            var long = 0.12 + 0.3 * part;
            dx -= mOutX * long;
            dy -= mOutY * long;
            ahead = dx * walls.sin + dy * walls.cos;
            if (ahead < WRECK_NEAREST) { continue; }
            scale = walls.focal / ahead;
            var light = (150 * left * (0.4 + 0.6 * part)).toNumber() + 40;
            dc.setColor(light * 0x010101, Graphics.COLOR_TRANSPARENT);
            dc.drawLine(atX, atY, walls.middle + (dx * walls.cos - dy * walls.sin) * scale, walls.horizon + (walls.eye - mDoor.z - up) * scale);
        }
        dc.setPenWidth(1);
    }
}

// All that has blown up in a level.
(:extendedCode)
class Wrecks {
    private var mWrecks as Array<Wreck> = [] as Array<Wreck>;
    private var mGashes as Array<Gash> = [] as Array<Gash>;
    private var mBarrels as Number;
    // For each place it gave: the wreck or the gash, and which of a gash's.
    private var mShown as Array<Array> = [] as Array<Array>;

    // `hull` lists the doors that are in the hull. A level that shows space by itself needs none.
    function initialize(world as World, hull as Array<Number>) {
        mBarrels = world.barrels.size();
        for (var i = 0; i < hull.size(); i++) { mGashes.add(new Gash(world.doors[hull[i]], world.level)); }
    }

    // For a saved game: how long each opening has been one. What lay about is gone.
    function keep() as Array {
        var out = [];
        for (var i = 0; i < mGashes.size(); i++) { out.add(mGashes[i].age); }
        return out;
    }

    function take(a as Array, world as World) as Void {
        mBarrels = world.barrels.size();
        for (var i = 0; i < a.size(); i++) { mGashes[i].age = a[i] as Number; }
    }

    function skies() as Array<Outlook> {
        var out = [] as Array<Outlook>;
        for (var i = 0; i < mGashes.size(); i++) {
            if (mGashes[i].sky != null) { out.add(mGashes[i].sky as Outlook); }
        }
        return out;
    }

    private function knows(it as Object) as Boolean {
        for (var i = 0; i < mWrecks.size(); i++) {
            if (mWrecks[i].of.equals(it)) { return true; }
        }
        return false;
    }

    private function add(it as Object, kind as Number, x as Float, y as Float, z as Float, level as Level) as Void {
        if (knows(it)) { return; }
        if (mWrecks.size() >= MOST_WRECKS) { mWrecks.remove(mWrecks[0]); }
        mWrecks.add(new Wreck(it, kind, x, y, z, level));
    }

    function advance(step as Number, world as World, films as Boolean) as Void {
        var level = world.level;
        var barrels = world.barrels.size();
        for (var i = 0; i < world.blasts.size(); i++) {
            var b = world.blasts[i];
            if (b.age <= step) { add(b, barrels < mBarrels ? WRECK_CANISTER : WRECK_CHARGE, b.x, b.y, b.height, level); }
        }
        mBarrels = barrels;
        for (var i = 0; i < world.monsters.size(); i++) {
            var m = world.monsters[i];
            // One that is thrown goes off in the air, half way through.
            if (m.dyingFor < 0 || m.dyingMs == THROWN_MS && m.dyingFor < THROWN_MS * THROWN_PART) { continue; }
            add(m, WRECK_MACHINE, m.x, m.y, m.z + MONSTER_HEIGHT[m.kind], level);
        }
        var pulls = null as Gash?;
        for (var i = 0; i < mGashes.size(); i++) {
            mGashes[i].advance(step, films);
            if (mGashes[i].open()) { pulls = mGashes[i]; }
        }
        for (var i = mWrecks.size() - 1; i >= 0; i--) {
            mWrecks[i].advance(step, level, pulls);
            if (mWrecks[i].gone()) { mWrecks.remove(mWrecks[i]); }
        }
    }

    function places() as Array<Array<Float> > {
        mShown = [] as Array<Array>;
        var all = [] as Array<Array<Float> >;
        for (var i = 0; i < mGashes.size(); i++) {
            if (!mGashes[i].open()) { continue; }
            var at = mGashes[i].places();
            for (var k = 0; k < at.size(); k++) { mShown.add([mGashes[i], k]); }
            all.addAll(at);
        }
        for (var i = 0; i < mWrecks.size(); i++) {
            all.add([mWrecks[i].x, mWrecks[i].y, mWrecks[i].z] as Array<Float>);
            mShown.add([mWrecks[i], 0]);
        }
        return all;
    }

    function show(dc as Graphics.Dc, walls as Walls, lights as Lights, i as Number) as Void {
        var it = mShown[i][0];
        if (it instanceof Gash) {
            it.show(dc, walls, mShown[i][1] as Number);
            return;
        }
        var w = it as Wreck;
        var tint = UNLIT;
        if (walls.lantern != null) {
            tint = (walls.lantern as Lantern).at(((w.x - walls.x) * walls.sin + (w.y - walls.y) * walls.cos).abs() * THING_AWAY);
        } else if (walls.level.glows) {
            tint = dimmed(walls.level.glow(w.x, w.y), walls.bright < 1 ? walls.bright : 1.0);
        }
        if (lights.many > 0) { tint = lights.on(tint, w.x, w.y); }
        w.show(dc, walls, lights, tint);
    }
}
