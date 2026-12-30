import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;

const RAY_LONG = 384;
const RAY_TALL = 48;
const RAY_SPECKS = 38;
const RAY_LAYERS = 5;
const RAY_ROUNDS = 0.004;
const RAY_GLOW = 0x18FFEAC0;
const RAY_WIDE = 0.62;
const RAY_NEAREST = 0.35;
const RAY_TINT = 0xFFE9B0;
const RAY_SPOT = 1.5;
const RAY_SPOT_TINT = 0xB8A468;
const RAY_DRIFTS_MS = 45;
const RAY_TURNS_MS = 1500;

// The light of lamps that turn, with the specks that it shows in the air.
class Beams {
    // Of each: where its lamp is, then what it shines on before it is turned and after.
    private var mAll as Array<Array<Float> >;
    // For how long each has been turning, or -1 before that.
    private var mTurns as Array<Number> = [] as Array<Number>;
    var picture as Graphics.BufferedBitmap;
    private var mMatrix as Graphics.AffineTransform = new Graphics.AffineTransform();

    function initialize(all as Array<Array<Float> >) {
        mAll = all;
        picture = paint();
        for (var i = 0; i < all.size(); i++) { mTurns.add(-1); }
    }

    // Turns one to where it is to shine, or with -1 puts them all out.
    function turn(which as Number) as Void {
        if (which < 0) {
            mAll = [] as Array<Array<Float> >;
            return;
        }
        mTurns[which] = 0;
    }

    function advance(step as Number) as Void {
        for (var i = 0; i < mTurns.size(); i++) {
            if (mTurns[i] >= 0 && mTurns[i] < RAY_TURNS_MS) { mTurns[i] += step; }
        }
    }

    function keep() as Array {
        return [mAll.size() == 0, mTurns];
    }

    function take(a as Array, world as World) as Void {
        if (a[0] as Boolean) { mAll = [] as Array<Array<Float> >; }
        mTurns = a[1] as Array<Number>;
    }

    // It comes twice side by side, so that any part of it as long as one can be drawn.
    private function paint() as Graphics.BufferedBitmap {
        var made = $.buffer({:width => 2 * RAY_LONG, :height => RAY_TALL, :alphaBlending => Graphics.ALPHA_BLENDING_PARTIAL});
        var dc = made.getDc();
        dc.setColor(0x000000, 0x000000);
        dc.clear();
        var seed = 11;
        for (var i = 0; i < RAY_SPECKS; i++) {
            seed = (seed * 1103 + 12345) % 65536;
            var x = seed * RAY_LONG / 65536;
            seed = (seed * 1103 + 12345) % 65536;
            var y = RAY_TALL * (0.1 + 0.8 * seed / 65536);
            seed = (seed * 1103 + 12345) % 65536;
            dc.setColor(0x282828, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(x, y, 1);
            dc.fillCircle(x + RAY_LONG, y, 1);
            dc.setColor((120 + seed / 600) * 0x010101, Graphics.COLOR_TRANSPARENT);
            dc.drawPoint(x, y);
            dc.drawPoint(x + RAY_LONG, y);
        }
        return made;
    }

    // With `unturned` also those of lamps that nobody has turned yet.
    function draw(dc as Graphics.Dc, walls as Walls, w as World, lights as Lights, unturned as Boolean) as Void {
        var sees = w.level.sees[w.y.toNumber() * LEVEL_WIDE + w.x.toNumber()];
        if (sees == null) { return; }
        var sin = walls.sin;
        var cos = walls.cos;
        var inside = w.level.isLow(walls.x, walls.y);
        var drifts = System.getTimer() / RAY_DRIFTS_MS % RAY_LONG;
        for (var i = 0; i < mAll.size(); i++) {
            if (!unturned && mTurns[i] < 0) { continue; }
            var it = mAll[i];
            var part = mTurns[i] <= 0 ? 0.0 : mTurns[i] >= RAY_TURNS_MS ? 1.0 : mTurns[i].toFloat() / RAY_TURNS_MS;
            part = part * part * (3 - 2 * part);
            var dx = it[0] - walls.x;
            var dy = it[1] - walls.y;
            var up = it[2];
            var toX = it[3] + (it[6] - it[3]) * part - it[0];
            var toY = it[4] + (it[7] - it[4]) * part - it[1];
            var toZ = it[5] + (it[8] - it[5]) * part - up;
            var ahead = dx * sin + dy * cos;
            var aside = dx * cos - dy * sin;
            var deeper = toX * sin + toY * cos;
            var over = toX * cos - toY * sin;
            // The part of it that is in front of the eye.
            var from = 0.0;
            var to = 1.0;
            if (ahead < RAY_NEAREST) {
                if (deeper <= 0) { continue; }
                from = (RAY_NEAREST - ahead) / deeper;
            } else if (ahead + deeper < RAY_NEAREST) {
                to = (RAY_NEAREST - ahead) / deeper;
            }
            if (from >= to) { continue; }
            var focal = walls.focal;
            var near = focal / (ahead + from * deeper);
            var far = focal / (ahead + to * deeper);
            var x0 = walls.middle + (aside + from * over) * near;
            var y0 = walls.horizon + (walls.eye - up - from * toZ) * near;
            var x1 = walls.middle + (aside + to * over) * far;
            var y1 = walls.horizon + (walls.eye - up - to * toZ) * far;
            var long = Math.sqrt((x1 - x0) * (x1 - x0) + (y1 - y0) * (y1 - y0)).toFloat();
            // From another room, it shows once all of it would.
            var clear = long > 1;
            for (var n = 1; n < 4 && clear; n++) {
                var along = from + (to - from) * n / 4;
                var atX = it[0] + along * toX;
                var atY = it[1] + along * toY;
                var cell = atY.toNumber() * LEVEL_WIDE + atX.toNumber();
                clear = (sees[cell / 32] >> (cell % 32) & 1) != 0 && !(inside && walled(w.level.cells, walls.x, walls.y, atX - walls.x, atY - walls.y));
            }
            if (clear) {
                var downX = -(y1 - y0) / long * RAY_WIDE / 2;
                var downY = (x1 - x0) / long * RAY_WIDE / 2;
                dc.setFill(RAY_GLOW);
                for (var n = 1; n <= RAY_LAYERS; n++) {
                    var a = near * n / RAY_LAYERS;
                    var b = far * n / RAY_LAYERS;
                    // The wider ones end sooner, which rounds the end.
                    var end = 1 - RAY_ROUNDS * n * n;
                    var x = x0 + (x1 - x0) * end;
                    var y = y0 + (y1 - y0) * end;
                    dc.fillPolygon([[x0 - downX * a, y0 - downY * a], [x - downX * b, y - downY * b], [x1, y1], [x + downX * b, y + downY * b], [x0 + downX * a, y0 + downY * a]]);
                }
                // The specks are as large at both ends, but spread as the light does by the middle.
                var wide = (near < far ? near : far) * 1.2 * 2 / RAY_TALL;
                var window = long < RAY_LONG ? long.toNumber() : RAY_LONG;
                downX *= wide;
                downY *= wide;
                var alongX = (x1 - x0) / window;
                var alongY = (y1 - y0) / window;
                // The matrix counts from the whole picture's corner.
                mMatrix.setMatrix([alongX, downX, x0 - drifts * alongX - downX * RAY_TALL / 2, alongY, downY, y0 - drifts * alongY - downY * RAY_TALL / 2]);
                dc.setBlendMode(Graphics.BLEND_MODE_ADDITIVE);
                dc.drawBitmap2(0, 0, picture, {:bitmapX => drifts, :bitmapY => 0, :bitmapWidth => window, :bitmapHeight => RAY_TALL, :transform => mMatrix, :tintColor => RAY_TINT});
                dc.setBlendMode(Graphics.BLEND_MODE_DEFAULT);
            }
            if (clear && to == 1.0 && ahead + deeper > RAY_NEAREST) {
                var scale = walls.focal / (ahead + deeper);
                lights.gleam(dc, walls.middle + (aside + over) * scale, walls.horizon + (walls.eye - up - toZ) * scale, RAY_SPOT * scale, RAY_SPOT_TINT);
            }
        }
    }
}
