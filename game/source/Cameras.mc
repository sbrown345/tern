import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;

const FEED_WIDE = 160;
const FEED_TALL = 120;
// Of the pixels of the whole view.
const FEED_SCALE = 0.5;
// Of the whole view, all that a picture shows, and two more at each end for the filter.
const FEED_ROWS = 244;
// How long a camera's picture stays up, and how soon after a screen was in sight it is no longer kept up to date.
const FEED_MS = 180;
const FEED_KEPT_MS = 400;
// Two sorts of light on the screens: the picture's, and a band that rolls down it.
const FEED_TINT = 0xD8FFE4;
const FEED_BAND = 0x18B0FFD0;
const FEED_BAND_TALL = 14;
const FEED_ROLL_MS = 2600;
const FEED_LINES = 0x26000000;
const FEED_FRAME = 0x1C2026;
const FEED_RIM = 0.035;
const FEED_RIM_TO = 3.6;
const FEED_NEAREST = 0.08;
const FEED_SLICES = 6;
// Less than this of a line of sight's way is none, and a top may slant by so many pixels before it is cut in two.
const FEED_STRAIGHT = 0.0001;
const FEED_LEVEL = 1;

// What one camera sees: a picture of the room without anyone, taken once, and one with them.
(:extendedCode)
class Camera {
    // As `Stage.still` takes it.
    var at as Array<Float>;
    var empty as Graphics.BufferedBitmap?;
    var picture as Graphics.BufferedBitmap?;
    var seenAt as Number = -FEED_KEPT_MS;
    var takenAt as Number = 0;
    // As `Stage.shoot` takes them.
    var fronts as Array<Number> = [] as Array<Number>;

    function initialize(at_ as Array<Float>) {
        at = at_;
    }

    // Whether its picture has been in sight and is old.
    function due(now as Number) as Boolean {
        return empty != null && now - seenAt < FEED_KEPT_MS && now - takenAt >= FEED_MS;
    }

    function develop(whole as Graphics.BufferedBitmap) as Void {
        // On tape it is only drawn again.
        var made = tape == null ? fresh() : empty as Graphics.BufferedBitmap;
        var dc = paper(made);
        var matrix = new Graphics.AffineTransform();
        matrix.setMatrix([FEED_SCALE, 0.0, FEED_WIDE / 2 - FEED_SCALE * whole.getWidth() / 2, 0.0, FEED_SCALE, FEED_TALL / 2 - FEED_SCALE * whole.getHeight() / 2]);
        dc.drawBitmap2(0, 0, whole, {:transform => matrix, :filterMode => Graphics.FILTER_MODE_BILINEAR});
        dc.setFill(FEED_LINES);
        for (var y = 0; y < FEED_TALL; y += 4) { dc.fillRectangle(0, y, FEED_WIDE, 2); }
        empty = made;
        if (picture == null) { picture = fresh(); }
        paper(picture as Graphics.BufferedBitmap).drawBitmap(0, 0, made);
    }

    // Finds what in the empty room can hide someone, column by column.
    function survey(cells as Array<Number>, focal as Float) as Void {
        var sin = Math.sin(at[3]);
        var cos = Math.cos(at[3]);
        // The fronts that the column before this one met, by their square and which way they face.
        var last = {} as Dictionary<Number, Number>;
        for (var column = 0; column < FEED_WIDE; column++) {
            var aside = (column + 0.5 - FEED_WIDE / 2) / focal;
            last = trace(cells, column, [sin + aside * cos, cos - aside * sin, FEED_TALL / 2 - at[4] * focal, at[2] * focal], last);
        }
    }

    // Follows one column's line of sight to the first thing that is as high as the room.
    private function trace(cells as Array<Number>, column as Number, ray as Array<Numeric>, last as Dictionary<Number, Number>) as Dictionary<Number, Number> {
        var met = {} as Dictionary<Number, Number>;
        var dx = ray[0];
        var dy = ray[1];
        var perX = dx.abs() < FEED_STRAIGHT ? 1 / FEED_STRAIGHT : 1 / dx.abs();
        var perY = dy.abs() < FEED_STRAIGHT ? 1 / FEED_STRAIGHT : 1 / dy.abs();
        var partX = at[0] - at[0].toNumber();
        var partY = at[1] - at[1].toNumber();
        var nextX = (dx < 0 ? partX : 1 - partX) * perX;
        var nextY = (dy < 0 ? partY : 1 - partY) * perY;
        var cell = at[1].toNumber() * LEVEL_WIDE + at[0].toNumber();
        while (true) {
            var across = nextX < nextY;
            var ahead = across ? nextX : nextY;
            if (across) {
                cell += dx < 0 ? -1 : 1;
                nextX += perX;
            } else {
                cell += dy < 0 ? -LEVEL_WIDE : LEVEL_WIDE;
                nextY += perY;
            }
            var what = cells[cell];
            var whole = what == CELL_SOLID || what >= CELL_DOOR;
            if (!whole && what != CELL_CRATE) { continue; }
            // Of what is as high as a crate, the far edge of its top is the highest that shows.
            var top = whole ? 0 : (ray[2] + ray[3] / (nextX < nextY ? nextX : nextY)).toNumber();
            var near = (FRONT_NEAR / ahead).toNumber();
            var key = 2 * cell + (across ? 1 : 0);
            var front = last[key];
            if (front != null && ((fronts[front] & 255) - top).abs() <= FEED_LEVEL) {
                fronts[front] += 1 << 8;
                fronts[front + 1] = fronts[front + 1] & ~0xFFFF | near;
            } else {
                front = fronts.size();
                fronts.add(column << 16 | 1 << 8 | top);
                fronts.add(near << 16 | near);
            }
            met[key] = front;
            if (whole) { return met; }
        }
        return met;
    }

    private function fresh() as Graphics.BufferedBitmap {
        return $.buffer({:width => FEED_WIDE, :height => FEED_TALL, :alphaBlending => Graphics.ALPHA_BLENDING_PARTIAL});
    }

    // Without anyone in it yet.
    function clear() as Graphics.Dc {
        var dc = paper(picture as Graphics.BufferedBitmap);
        dc.drawBitmap(0, 0, empty as Graphics.BufferedBitmap);
        return dc;
    }

    function roll(dc as Graphics.Dc, now as Number) as Void {
        takenAt = now;
        dc.setFill(FEED_BAND);
        dc.fillRectangle(0, (now % FEED_ROLL_MS) * (FEED_TALL + FEED_BAND_TALL) / FEED_ROLL_MS - FEED_BAND_TALL, FEED_WIDE, FEED_BAND_TALL);
    }
}

// A screen on a wall, with what a camera sees.
(:extendedCode)
class Feed {
    var camera as Camera;
    // Its wall's left end, which way that faces as `Walls` numbers them, how far along it the screen goes and how high.
    private var mLeft as Float;
    private var mFoot as Float;
    private var mSide as Number;
    private var mFrom as Float;
    private var mTo as Float;
    private var mLow as Float;
    private var mTop as Float;
    private var mMatrix as Graphics.AffineTransform = new Graphics.AffineTransform();
    private var mLook as Strip;

    function initialize(from as Array<Numeric>, camera_ as Camera) {
        camera = camera_;
        mLeft = from[1] as Float;
        mFoot = from[2] as Float;
        mSide = from[3] as Number;
        mFrom = from[4] as Float;
        mTo = from[5] as Float;
        mLow = from[6] as Float;
        mTop = from[7] as Float;
        mLook = {:bitmapX => 0, :bitmapY => 0, :bitmapWidth => 0, :bitmapHeight => FEED_TALL, :transform => mMatrix, :tintColor => FEED_TINT, :filterMode => Graphics.FILTER_MODE_BILINEAR};
    }

    function draw(dc as Graphics.Dc, walls as Walls, tint as Number) as Void {
        var shown = camera.picture;
        if (shown == null) { return; }
        // From behind, its wall hides it.
        if ((walls.x - mLeft) * FACES_X[mSide] + (walls.y - mFoot) * FACES_Y[mSide] <= 0) { return; }
        var at = walls.stand(mLeft, mFoot, mSide, 1, mFrom, mTo);
        if (at == null) { return; }
        camera.seenAt = System.getTimer();
        var x0 = at[0];
        var z0 = at[1];
        var ax = at[2];
        var az = at[3];
        var from = at[4];
        var to = at[5];
        if (z0 + az * from < FEED_NEAREST) { from = (FEED_NEAREST - z0) / az; }
        if (z0 + az * to < FEED_NEAREST) { to = (FEED_NEAREST - z0) / az; }
        var focal = walls.focal;
        var middle = walls.middle;
        var level = walls.horizon;
        var over = (walls.eye - mTop) * focal;
        var under = (walls.eye - mLow) * focal;
        var za = z0 + az * from;
        var zb = z0 + az * to;
        var many = 1 + (Math.ln(zb / za).abs() * FEED_SLICES).toNumber();
        if (many > FEED_SLICES) { many = FEED_SLICES; }
        var across = FEED_WIDE / (mTo - mFrom);
        var t = from;
        var x = middle + focal * (x0 + ax * t) / za;
        var top = level + over / za;
        var foot = level + under / za;
        var ends = [x, top, foot] as Array<Float>;
        var look = mLook;
        for (var i = 1; i <= many; i++) {
            var next = from + (to - from) * i / many;
            var z = z0 + az * next;
            var right = middle + focal * (x0 + ax * next) / z;
            var nextTop = level + over / z;
            var nextFoot = level + under / z;
            var u = (t - mFrom) * across;
            var first = u.toNumber();
            var last = Math.ceil((next - mFrom) * across).toNumber();
            if (last > FEED_WIDE) { last = FEED_WIDE; }
            var wide = (right - x) / ((next - t) * across);
            // Half of how much taller it gets goes to each side, so the lean is that of its middle.
            var lean = (nextTop + nextFoot - top - foot) / 2 / ((next - t) * across);
            var down = (foot - top + nextFoot - nextTop) / 2 / FEED_TALL;
            look[:bitmapX] = first;
            look[:bitmapWidth] = last - first;
            mMatrix.setMatrix([wide, 0.0, x - u * wide, lean, down, (top + foot) / 2 - down * FEED_TALL / 2 - u * lean]);
            dc.drawBitmap2(0, 0, shown, look);
            t = next;
            x = right;
            top = nextTop;
            foot = nextFoot;
        }
        // From across a room the steps under it are too small to see.
        if (za > FEED_RIM_TO && zb > FEED_RIM_TO) { return; }
        rim(dc, ends, [x, top, foot] as Array<Float>, FEED_RIM * focal / za, FEED_RIM * focal / zb);
    }

    // Four straight pieces over its edges, which come out in steps where the wall slants.
    private function rim(dc as Graphics.Dc, a as Array<Float>, b as Array<Float>, thickA as Float, thickB as Float) as Void {
        dc.setColor(FEED_FRAME, Graphics.COLOR_TRANSPARENT);
        for (var i = 1; i < 3; i++) {
            var way = i == 1 ? 1 : -1;
            dc.fillPolygon([[a[0], a[i] - way * thickA], [b[0], b[i] - way * thickB], [b[0], b[i] + way * thickB / 2], [a[0], a[i] + way * thickA / 2]] as Array<Graphics.Point2D>);
        }
        dc.fillPolygon([[a[0] - thickA / 2, a[1] - thickA], [a[0] + thickA / 2, a[1] - thickA], [a[0] + thickA / 2, a[2] + thickA], [a[0] - thickA / 2, a[2] + thickA]] as Array<Graphics.Point2D>);
        dc.fillPolygon([[b[0] - thickB / 2, b[1] - thickB], [b[0] + thickB / 2, b[1] - thickB], [b[0] + thickB / 2, b[2] + thickB], [b[0] - thickB / 2, b[2] + thickB]] as Array<Graphics.Point2D>);
    }
}
