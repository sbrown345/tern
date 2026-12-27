import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;

// How wide a cloud is, in squares, and the pixels of its pictures, each for clouds that are farther off.
const CLOUD_WIDE = 2.4;
const CLOUD_PIXELS = [288, 144, 72] as Array<Number>;
const CLOUD_SPECKS = [330, 240, 120] as Array<Number>;
// Nearer than this a cloud isn't drawn, and from there on it comes in bit by bit.
const CLOUD_NEAREST = 0.75;
const CLOUD_WHOLE = 1.5;
const CLOUD_FARTHEST = 7.0;
// From here on they fade out.
const CLOUD_FADES = 3.0;
const CLOUD_SHADES = 12;
const CLOUD_TURNS_MS = 9000.0;
const CLOUD_BOBS_MS = 2300.0;
const CLOUD_BOBS = 0.12;
// What a blast, and something that flies through, does to those near by.
const BLOWN_FROM = 3.0;
const BLOWN = 5.0;
const STIRRED_FROM = 0.8;
const STIRRED = 3.0;
const CLOUD_DRAG = 1.6;
const CLOUD_PULL = 1.1;
const CLOUD_STILL = 0.004;

enum { C_X, C_Y, C_Z, C_TURN, C_CELL, C_OFF_X, C_OFF_Y, C_OFF_Z, C_GOES_X, C_GOES_Y, C_GOES_Z, C_STIRRED }

// Whether a wall stands on the way to something so far east and north, as far as three places on it tell.
function walled(cells as Array<Number>, x as Float, y as Float, east as Float, north as Float) as Boolean {
    for (var part = 0.25; part < 1; part += 0.25) {
        if (cells[(y + part * north).toNumber() * LEVEL_WIDE + (x + part * east).toNumber()] == CELL_SOLID) { return true; }
    }
    return false;
}

// Specks that drift in the air, in clouds that each have a place in the level. Light falls on them, and what flies through stirs them.
class Motes {
    // How many clouds the last frame drew.
    var drawn as Number = 0;
    private var mClouds as Array<Array<Float> > = [] as Array<Array<Float> >;
    private var mPictures as Array<Graphics.BufferedBitmap> = [] as Array<Graphics.BufferedBitmap>;
    private var mMatrix as Graphics.AffineTransform = new Graphics.AffineTransform();
    private var mSeed as Number = 7;
    private var mColour as Number;
    // The colour from none of it to all, in the lamps' light that there is.
    private var mTints as Array<Number> = [] as Array<Number>;
    private var mBright as Float = -1.0;

    // From west, south to east, north, how low and high they hang, how many there are to a square, and their colour.
    function initialize(level as Level?, from as Array) {
        mColour = from[7] as Number;
        // Now, as it takes most of a second.
        for (var i = 0; i < CLOUD_PIXELS.size(); i++) { paint(i); }
        for (var y = from[1] as Number; y < from[3] as Number; y++) {
            for (var x = from[0] as Number; x < from[2] as Number; x++) {
                var cell = y * LEVEL_WIDE + x;
                if ((level as Level).cells[cell] == CELL_SOLID || chance() > from[6] as Float) { continue; }
                var top = (level as Level).isLow(x + 0.5, y + 0.5) ? WALL : from[5] as Float;
                mClouds.add([x + chance(), y + chance(), (from[4] as Float) + (top - (from[4] as Float)) * chance(), chance() * TURN, cell.toFloat(), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0] as Array<Float>);
            }
        }
    }

    function pictures() as Array<Graphics.BufferedBitmap> {
        return mPictures;
    }

    private function chance() as Float {
        mSeed = (mSeed * 1103 + 12345) % 65536;
        return mSeed / 65536.0;
    }

    private function paint(n as Number) as Void {
        var wide = CLOUD_PIXELS[n];
        var picture = Graphics.createBufferedBitmap({:width => wide, :height => wide, :alphaBlending => Graphics.ALPHA_BLENDING_PARTIAL}).get() as Graphics.BufferedBitmap;
        var dc = picture.getDc();
        dc.setColor(0x000000, 0x000000);
        dc.clear();
        for (var i = 0; i < CLOUD_SPECKS[n]; i++) {
            var turn = chance() * TURN;
            var out = Math.sqrt(chance()) * (0.5 + 0.5 * chance());
            var light = (70 + 185 * chance() * chance()).toNumber();
            var size = light > 190 && n < 2 ? 3 : n < 2 ? 2 : 1;
            dc.setColor(light * 0x010101, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(wide / 2 * (1 + out * Math.sin(turn)), wide / 2 * (1 + out * Math.cos(turn)), size, size);
        }
        mPictures.add(picture);
    }

    private function push(x as Float, y as Float, z as Float, from as Float, much as Float) as Void {
        for (var i = 0; i < mClouds.size(); i++) {
            var c = mClouds[i];
            var dx = c[C_X] + c[C_OFF_X] - x;
            var dy = c[C_Y] + c[C_OFF_Y] - y;
            if (dx.abs() > from || dy.abs() > from) { continue; }
            var dz = c[C_Z] + c[C_OFF_Z] - z;
            var far = dx * dx + dy * dy + dz * dz;
            if (far > from * from) { continue; }
            far = Math.sqrt(far).toFloat() + 0.1;
            var by = much * (1 - far / (from + 0.1)) / far;
            c[C_GOES_X] += dx * by;
            c[C_GOES_Y] += dy * by;
            c[C_GOES_Z] += dz * by;
            c[C_STIRRED] = 1.0;
        }
    }

    function advance(step as Number, w as World) as Void {
        for (var i = 0; i < w.blasts.size(); i++) {
            if (w.blasts[i].age <= step) { push(w.blasts[i].x, w.blasts[i].y, w.blasts[i].height, BLOWN_FROM, BLOWN); }
        }
        var t = step / 1000.0;
        for (var i = 0; i < w.flying.size(); i++) { push(w.flying[i].x, w.flying[i].y, w.flying[i].z, STIRRED_FROM, STIRRED * t * 10); }
        for (var i = 0; i < w.shots.size(); i++) { push(w.shots[i].x, w.shots[i].y, w.shots[i].z, STIRRED_FROM, STIRRED * t * 5); }
        for (var i = 0; i < mClouds.size(); i++) {
            var c = mClouds[i];
            if (c[C_STIRRED] == 0) { continue; }
            var most = 0.0;
            for (var k = 0; k < 3; k++) {
                var goes = c[C_GOES_X + k];
                goes -= (goes * CLOUD_DRAG + c[C_OFF_X + k] * CLOUD_PULL) * t;
                c[C_GOES_X + k] = goes;
                c[C_OFF_X + k] += goes * t;
                most += goes.abs() + c[C_OFF_X + k].abs();
            }
            if (most < CLOUD_STILL) { c[C_STIRRED] = 0.0; }
        }
    }

    private function shade(bright as Float) as Void {
        mBright = bright;
        mTints = [] as Array<Number>;
        for (var i = 0; i <= CLOUD_SHADES; i++) {
            var part = bright * i / CLOUD_SHADES;
            mTints.add(((mColour >> 16) * part).toNumber() << 16 | ((mColour >> 8 & 255) * part).toNumber() << 8 | ((mColour & 255) * part).toNumber());
        }
    }

    function draw(dc as Graphics.Dc, walls as Walls, w as World, lights as Lights) as Void {
        drawn = 0;
        var sees = w.level.sees[w.y.toNumber() * LEVEL_WIDE + w.x.toNumber()];
        if (sees == null) { return; }
        var x = walls.x;
        var y = walls.y;
        var sin = walls.sin;
        var cos = walls.cos;
        var focal = walls.focal;
        var middle = walls.middle;
        var clouds = mClouds;
        if (walls.bright != mBright) { shade(walls.bright); }
        var tints = mTints;
        var lit = lights.many > 0;
        // From a low room they are only seen through its doorway.
        var inside = w.level.isLow(x, y);
        var now = System.getTimer();
        var turned = now % 65536 * TURN / CLOUD_TURNS_MS;
        var bobs = now / CLOUD_BOBS_MS;
        dc.setBlendMode(Graphics.BLEND_MODE_ADDITIVE);
        for (var i = 0, end = clouds.size(); i < end; i++) {
            var c = clouds[i];
            var dx = c[C_X] - x;
            var dy = c[C_Y] - y;
            var ahead = dx * sin + dy * cos;
            if (ahead < CLOUD_NEAREST || ahead > CLOUD_FARTHEST) { continue; }
            var aside = dx * cos - dy * sin;
            if (aside.abs() > ahead + 0.5 * CLOUD_WIDE) { continue; }
            var cell = c[C_CELL].toNumber();
            if ((sees[cell / 32] >> (cell % 32) & 1) == 0) { continue; }
            if (inside && walled(w.level.cells, x, y, dx, dy)) { continue; }
            var wide = CLOUD_WIDE;
            var z = c[C_Z] + (CLOUD_BOBS * Math.sin(bobs + c[C_TURN])).toFloat();
            if (c[C_STIRRED] > 0) {
                dx += c[C_OFF_X];
                dy += c[C_OFF_Y];
                z += c[C_OFF_Z];
                ahead = dx * sin + dy * cos;
                if (ahead < CLOUD_NEAREST) { continue; }
                aside = dx * cos - dy * sin;
                wide += c[C_OFF_X].abs() + c[C_OFF_Y].abs();
            }
            var scale = focal / ahead;
            var pixels = scale * wide;
            var size = pixels > 210 ? 0 : pixels > 105 ? 1 : 2;
            var part = ahead < CLOUD_WHOLE ? (ahead - CLOUD_NEAREST) / (CLOUD_WHOLE - CLOUD_NEAREST) : ahead > CLOUD_FADES ? (CLOUD_FARTHEST - ahead) / (CLOUD_FARTHEST - CLOUD_FADES) : 1.0;
            var tint = tints[(part * CLOUD_SHADES).toNumber()];
            if (lit) { tint = lights.on(tint, c[C_X], c[C_Y]); }
            var turn = i % 2 == 0 ? turned + c[C_TURN] : c[C_TURN] - turned;
            var grow = pixels / CLOUD_PIXELS[size];
            var a = (grow * Math.cos(turn)).toFloat();
            var b = (grow * Math.sin(turn)).toFloat();
            var half = CLOUD_PIXELS[size] / 2;
            mMatrix.setMatrix([a, -b, middle + aside * scale - (a - b) * half, b, a, walls.horizon + (walls.eye - z) * scale - (a + b) * half]);
            dc.drawBitmap2(0, 0, mPictures[size], {:transform => mMatrix, :tintColor => tint});
            drawn++;
        }
        dc.setBlendMode(Graphics.BLEND_MODE_DEFAULT);
    }
}

function blankMotes() as Array<Graphics.BufferedBitmap> {
    return (new Motes(null, [0, 0, 0, 0, 0.0, 0.0, 0.0, 0])).pictures();
}
