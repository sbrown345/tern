import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.WatchUi;

// As in art/petrel.py.
const SHIP_LONG = 30.0;
// The watch takes longer to draw from a large picture, even a small part of it.
const SHIP_PIECE = 5;
const RACKS_PIECE = 4;
// Where along the ship its near side begins.
const RACKS_FROM = 5.0;
const PANE_SILL = 0.46;
const PANE_HEAD = 3.02;
const PANE_POST = 0.085;
const PANE_WIDE = 2;
const SLAT_TALL = 0.32;
const SLAT_COLOUR = 0x1C2026;
const SLAT_LINE = 0x090B0E;
const SLAT_EDGE = 0xC08A3A;
// How far under the horizon the farthest strip of floor can begin.
const FLOOR_FOG = 24;
const PANE_NEAREST = 0.2;
// How far south and west the sun's light gets on its way down by one square.
const SUN_ALONG = 1.32;
const SUN_ASIDE = 0.35;
const SUN_FILL = 0x40;
// How much farther in it reaches while it is low.
const SUN_LOW_ALONG = 3.4;
const SUN_LOW_ASIDE = 0.8;
const SUN_SHADES = 6;
const BOLT_FILL = 0x207088C8;
// How far beyond the glass the ship passes, its far side and its near one.
const SHIP_FAR = 7.0;
const SHIP_NEAR = 4.0;
const SHIP_MIDDLE = 1.9;
const SHIP_SPEED = 2.1;
// Where its nose is at first, from the window's east end.
const SHIP_FROM = 7.0;
const SHIP_LEAST = 0.6;
const SHIP_EVEN = 3.4;
// How much farther off the far end of a strip can be than its near one, of 1.
const SHIP_TURNS = 0.2;
const FLOATS_MS = 5200.0;
const FLOATS_APART_MS = 260;
const FLOATS_LEAST = 0.55;

// A room with one side of glass: its shutters, the ship that passes beyond it, and the sun on the floor, which the ship takes away.
(:extendedCode)
class Deck {
    // The window goes from west to east at one y.
    private var mWest as Float;
    private var mEast as Float;
    private var mAt as Float;
    // How far up the shutters are, of 1, and how long all of that takes, or 0 while they don't move.
    var open as Float = 0.0;
    private var mOpensMs as Number = 0;
    // For how long the ship has been on its way, or -1 before that.
    private var mShipMs as Number = -1;
    // Its far side and its near one, each in pieces from its nose on.
    private var mShip as Array<Array<Graphics.BufferedBitmap> > = [] as Array<Array<Graphics.BufferedBitmap> >;
    // Null once the sun is up.
    private var mDawn as Dawn?;
    private var mDawns as Boolean = true;
    private var mFloatMs as Number = -1;
    private var mRest as Array<Float> = [] as Array<Float>;
    private var mMatrix as Graphics.AffineTransform = new Graphics.AffineTransform();

    function initialize(from as Array<Float>) {
        mWest = from[0];
        mEast = from[1];
        mAt = from[2];
        mShip = [pieces(Rez.Drawables.PetrelFar, 6), pieces(Rez.Drawables.PetrelNear, 4)] as Array<Array<Graphics.BufferedBitmap> >;
    }

    private function pieces(id as ResourceId, many as Number) as Array<Graphics.BufferedBitmap> {
        var picture = WatchUi.loadResource(id) as WatchUi.BitmapResource;
        var wide = picture.getWidth() / many;
        var out = [] as Array<Graphics.BufferedBitmap>;
        for (var i = 0; i < many; i++) {
            var made = Graphics.createBufferedBitmap({:width => wide, :height => picture.getHeight(), :alphaBlending => Graphics.ALPHA_BLENDING_PARTIAL}).get() as Graphics.BufferedBitmap;
            made.getDc().drawBitmap(-i * wide, 0, picture);
            out.add(made);
        }
        return out;
    }

    function rise(ms as Number) as Void {
        mOpensMs = ms;
    }

    function pass() as Void {
        mShipMs = 0;
    }

    function dawn(ms as Number) as Void {
        if (mDawn != null) { (mDawn as Dawn).rise(ms); }
    }

    // From now on nothing in the room weighs anything.
    function lift() as Void {
        mFloatMs = 0;
    }

    // `filmed` is whether a film still shows it. The dawn is only right from the film's own places.
    function advance(step as Number, world as World, filmed as Boolean) as Void {
        if (mOpensMs > 0) {
            open += step.toFloat() / mOpensMs;
            if (open >= 1) {
                open = 1.0;
                mOpensMs = 0;
            }
        }
        // Not while the level loads, as the last one's pictures still take up the memory then.
        if (mDawns) {
            mDawns = false;
            mDawn = new Dawn();
        }
        if (mDawn != null && (!(mDawn as Dawn).advance(step) || open > 0 && !filmed)) { mDawn = null; }
        if (mShipMs >= 0) {
            mShipMs += step;
            if (nose() + SHIP_LONG < mWest - SHIP_LONG) {
                mShipMs = -1;
                mShip = [] as Array<Array<Graphics.BufferedBitmap> >;
            }
        }
        if (mFloatMs >= 0) { drift(step, world); }
    }

    private function nose() as Float {
        return mEast + SHIP_FROM - SHIP_SPEED * mShipMs / 1000;
    }

    // Each thing leaves the floor a little after the one before, then hangs and turns.
    private function drift(step as Number, world as World) as Void {
        var props = world.props;
        if (mRest.size() == 0) {
            for (var i = 0; i < props.size(); i++) { mRest.add(props[i].z); }
        }
        mFloatMs += step;
        for (var i = 0; i < props.size(); i++) {
            var ms = mFloatMs - i * FLOATS_APART_MS;
            if (ms <= 0) { continue; }
            var part = ms >= FLOATS_MS ? 1.0 : ms / FLOATS_MS;
            part = part * part * (3 - 2 * part);
            props[i].z = mRest[i] + part * (FLOATS_LEAST + i * 5 % 7 * 0.13) + 0.05 * part * Math.sin(ms / 900.0).toFloat();
            props[i].facing += part * step * (i % 2 == 0 ? 0.0006 : -0.0009);
        }
        world.propsVersion++;
    }

    // What is beyond the glass, before any wall: the sky, the ship, then the shutters over both.
    function beyond(dc as Graphics.Dc, made as Walls, sky as Outlook) as Void {
        dc.setColor(0x000000, 0x000000);
        dc.fillRectangle(0, 0, dc.getWidth(), dc.getHeight());
        // The window's two ends, or as much of them as is ahead.
        var dy = mAt - made.y;
        var x0 = mWest - made.x;
        var x1 = mEast - made.x;
        var ahead0 = x0 * made.sin + dy * made.cos;
        var ahead1 = x1 * made.sin + dy * made.cos;
        if (ahead0 < PANE_NEAREST) {
            if (ahead1 < PANE_NEAREST) {
                dc.setColor(GROUND_FOG, GROUND_FOG);
                dc.fillRectangle(0, made.horizon, dc.getWidth(), FLOOR_FOG);
                return;
            }
            x0 += (PANE_NEAREST - ahead0) / made.sin;
            ahead0 = PANE_NEAREST;
        } else if (ahead1 < PANE_NEAREST) {
            x1 += (PANE_NEAREST - ahead1) / made.sin;
            ahead1 = PANE_NEAREST;
        }
        var near = made.focal / ahead0;
        var far = made.focal / ahead1;
        var left = made.middle + (x0 * made.cos - dy * made.sin) * near;
        var right = made.middle + (x1 * made.cos - dy * made.sin) * far;
        var eye = made.eye;
        var level = made.horizon;
        var foot = PANE_SILL + (PANE_HEAD - PANE_SILL) * open;
        if (open > 0) { out(dc, made, sky, left, right, eye - foot, near > far ? near : far); }
        // The sill's panels have gaps between them, and the floor's pictures don't end quite where the wall does.
        dc.setFill(0xFF000000 | SLAT_LINE);
        var up = eye - PANE_SILL + 0.03;
        var under = eye + 0.12;
        dc.fillPolygon([[left, level + up * near], [right, level + up * far], [right, level + (under * far < FLOOR_FOG ? FLOOR_FOG : under * far)], [left, level + (under * near < FLOOR_FOG ? FLOOR_FOG : under * near)]]);
        // Beside the window, the farthest floor, which no strip of it covers.
        dc.setColor(GROUND_FOG, GROUND_FOG);
        if (left > 0) { dc.fillRectangle(0, level, left, FLOOR_FOG); }
        if (right < 2 * made.middle) { dc.fillRectangle(right, level, 2 * made.middle - right, FLOOR_FOG); }
        if (open >= 1) { return; }
        dc.setFill(0xFF000000 | SLAT_COLOUR);
        up = eye - PANE_HEAD;
        under = eye - foot;
        dc.fillPolygon([[left, level + up * near], [right, level + up * far], [right, level + under * far], [left, level + under * near]]);
        dc.setPenWidth(3);
        dc.setColor(SLAT_LINE, Graphics.COLOR_TRANSPARENT);
        for (var z = under - SLAT_TALL; z > up; z -= SLAT_TALL) { dc.drawLine(left, level + z * near, right, level + z * far); }
        dc.setColor(SLAT_EDGE, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(left, level + under * near, right, level + under * far);
        dc.setPenWidth(1);
    }

    // The sky and the ship, only where the glass can show them: its sides, how far its top is under the eye, and the scale of its nearer end.
    private function out(dc as Graphics.Dc, made as Walls, sky as Outlook, left as Float, right as Float, up as Float, scale as Float) as Void {
        var wide = dc.getWidth();
        if (left < 0) { left = 0.0; }
        if (right > wide) { right = wide.toFloat(); }
        var top = made.horizon + up * scale;
        if (top < 0) { top = 0.0; }
        var foot = made.horizon + (made.eye - PANE_SILL) * scale;
        if (foot > dc.getHeight()) { foot = dc.getHeight().toFloat(); }
        if (right <= left || foot <= top) { return; }
        dc.setClip(left, top, right - left + 1, foot - top + 1);
        sky.draw(dc, made);
        if (mDawn != null) { (mDawn as Dawn).draw(dc, sky.left, sky.top); }
        if (mShipMs >= 0 && made.y < mAt) {
            layer(dc, made, mShip[0], SHIP_PIECE, nose(), mAt + SHIP_FAR);
            layer(dc, made, mShip[1], RACKS_PIECE, nose() + RACKS_FROM, mAt + SHIP_NEAR);
        }
        dc.clearClip();
    }

    // One of the ship's pictures, in upright strips as each is nearer or farther than the next.
    private function layer(dc as Graphics.Dc, made as Walls, pieces as Array<Graphics.BufferedBitmap>, squares as Number, nose as Float, at as Float) as Void {
        var all = (pieces.size() * squares).toFloat();
        var dy = at - made.y;
        // What of it the window shows from here.
        var by = dy / (mAt - made.y);
        var from = made.x + (mWest - made.x) * by - nose;
        var to = made.x + (mEast - made.x) * by - nose;
        if (from < 0) { from = 0.0; }
        if (to > all) { to = all; }
        var sin = made.sin;
        var cos = made.cos;
        var focal = made.focal;
        var tall = pieces[0].getHeight();
        var grain = pieces[0].getWidth() / squares;
        // Strips slant so that this height of the ship goes on from one to the next without a step.
        var even = made.eye - SHIP_EVEN;
        var row = (SHIP_MIDDLE - SHIP_EVEN) * grain + tall / 2;
        var most = sin.abs() * SHIP_LONG < SHIP_TURNS ? SHIP_LONG : SHIP_TURNS / sin.abs();
        var u = Math.floor(from).toFloat();
        while (u < to) {
            var x = nose + u - made.x;
            var ahead = x * sin + dy * cos;
            // Those that are farther can be wider.
            var long = Math.floor(most * ahead).toFloat();
            var piece = u.toNumber() / squares;
            var ends = (piece + 1) * squares - u;
            long = long < 1 ? 1.0 : long > ends ? ends : long;
            var beyond = ahead + long * sin;
            if (ahead > SHIP_LEAST && beyond > SHIP_LEAST) {
                var near = focal / ahead;
                var far = focal / beyond;
                var aside = x * cos - dy * sin;
                var left = made.middle + aside * near;
                var right = made.middle + (aside + long * cos) * far;
                if (left > 2 * made.middle) { return; }
                if (right > 0) {
                    var cut = (u.toNumber() - piece * squares) * grain;
                    var wide = long.toNumber() * grain;
                    // A pixel more, so that no gap shows between two. The matrix counts from the whole picture's corner.
                    var across = (right - left + 1) / wide;
                    var slant = even * (far - near) / wide;
                    var down = (near + far) / 2 / grain;
                    mMatrix.setMatrix([across, 0.0, left - cut * across, slant, down, made.horizon + even * near - row * down - cut * slant]);
                    dc.drawBitmap2(0, 0, pieces[piece], {:bitmapX => cut, :bitmapY => 0, :bitmapWidth => wide, :bitmapHeight => tall, :transform => mMatrix});
                }
            }
            u += long;
        }
    }

    // The sun through each pane, on the floor before any wall.
    function shine(dc as Graphics.Dc, made as Walls) as Void {
        if (open <= 0) { return; }
        var along = SUN_ALONG;
        var aside = SUN_ASIDE;
        var fill = SUN_FILL << 24 | 0xCFE6FF;
        var dawn = mDawn;
        if (dawn != null) {
            // Low sun comes in far and gold.
            var up = dawn.sun;
            if (up <= 0 && dawn.flash <= 0) { return; }
            if (up > 0) {
                var strong = up > 0.3 ? 1.0 : up / 0.3;
                along += SUN_LOW_ALONG * (1 - up) * (1 - up);
                aside += SUN_LOW_ASIDE * (1 - up) * (1 - up);
                // In steps, as 16 bits round each of many shades to another hue.
                up = Math.round(up * SUN_SHADES).toFloat() / SUN_SHADES;
                fill = (SUN_FILL * Math.ceil(strong * SUN_SHADES) / SUN_SHADES).toNumber() << 24 | (255 - 48 * up).toNumber() << 16 | (160 + 70 * up).toNumber() << 8 | (70 + 185 * up).toNumber();
            } else {
                fill = BOLT_FILL;
            }
        }
        var foot = PANE_SILL + (PANE_HEAD - PANE_SILL) * open;
        var sin = made.sin;
        var cos = made.cos;
        // Where the light through the window's west end lands, from over the sill and from under the shutters.
        var x = mWest - aside * PANE_SILL - made.x;
        var y = mAt - along * PANE_SILL - made.y;
        var ahead0 = x * sin + y * cos;
        var aside0 = x * cos - y * sin;
        x = mWest - aside * foot - made.x;
        y = mAt - along * foot - made.y;
        var ahead1 = x * sin + y * cos;
        var aside1 = x * cos - y * sin;
        var fall = made.eye * made.focal;
        var focal = made.focal;
        var middle = made.middle;
        var level = made.horizon;
        dc.setFill(fill);
        // The ship's shadow comes in where its near side stands before the sun.
        var from = mShipMs < 0 ? 0.0 : nose() - aside * SHIP_NEAR / along - mWest;
        for (var pane = 0.0; pane < mEast - mWest; pane += PANE_WIDE) {
            var a = pane + PANE_POST;
            var b = pane + PANE_WIDE - PANE_POST;
            if (mShipMs >= 0) {
                if (a < from) {
                    if (b > from) { b = from; }
                } else if (b > from + SHIP_LONG) {
                    if (a < from + SHIP_LONG) { a = from + SHIP_LONG; }
                } else { continue; }
            }
            var z0 = ahead0 + a * sin;
            var z1 = ahead0 + b * sin;
            var z2 = ahead1 + b * sin;
            var z3 = ahead1 + a * sin;
            if (z0 > PANE_NEAREST && z1 > PANE_NEAREST && z2 > PANE_NEAREST && z3 > PANE_NEAREST) {
                var left = middle + (aside0 + a * cos) * focal / z0;
                var right = middle + (aside0 + b * cos) * focal / z1;
                if (left > 2 * middle && middle + (aside1 + a * cos) * focal / z3 > 2 * middle) { continue; }
                dc.fillPolygon([[left, level + fall / z0], [right, level + fall / z1], [middle + (aside1 + b * cos) * focal / z2, level + fall / z2], [middle + (aside1 + a * cos) * focal / z3, level + fall / z3]]);
            } else if (z0 > PANE_NEAREST || z1 > PANE_NEAREST || z2 > PANE_NEAREST || z3 > PANE_NEAREST) {
                part(dc, made, [z0, aside0 + a * cos, z1, aside0 + b * cos, z2, aside1 + b * cos, z3, aside1 + a * cos] as Array<Float>);
            }
        }
    }

    // Fills what is ahead of a flat shape on the floor, of whose corners each is so far ahead and so far aside.
    private function part(dc as Graphics.Dc, made as Walls, corners as Array<Float>) as Void {
        var points = [] as Array<Graphics.Point2D>;
        var focal = made.focal;
        var ahead0 = corners[6];
        var aside0 = corners[7];
        for (var i = 0; i < 8; i += 2) {
            var ahead = corners[i];
            var aside = corners[i + 1];
            if ((ahead0 < PANE_NEAREST) != (ahead < PANE_NEAREST)) {
                var at = (PANE_NEAREST - ahead0) / (ahead - ahead0);
                points.add([made.middle + (aside0 + (aside - aside0) * at) * focal / PANE_NEAREST, made.horizon + made.eye * focal / PANE_NEAREST] as Graphics.Point2D);
            }
            if (ahead >= PANE_NEAREST) { points.add([made.middle + aside * focal / ahead, made.horizon + made.eye * focal / ahead] as Graphics.Point2D); }
            ahead0 = ahead;
            aside0 = aside;
        }
        if (points.size() > 2) { dc.fillPolygon(points); }
    }
}
