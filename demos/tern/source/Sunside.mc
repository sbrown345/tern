import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.WatchUi;

enum { SAIL_SHUT, SAIL_OPEN, SAIL_LOOSE }
enum { SAIL_X, SAIL_Y, SAIL_WIDE, SAIL_FOOT, SAIL_HEAD, SAIL_STATE }

const SAIL_TURNS_MS = 2200.0;
const SAIL_SWINGS_MS = 5200.0;
const LOOSE_WITHIN = 11;
const SAIL_FRONT = 0x16327A;
const SAIL_SHINES = 0x3468C8;
const SAIL_BACK = 0x1C2540;
const SAIL_LINES = 0x8FB4E8;
const SAIL_FRAME = 0xB87848;
const SAIL_MAST = 0x9AA0A8;
const SAIL_COLUMNS = 4;
const SAIL_ROWS = 3;
const SAIL_NEAREST = 0.25;
// Under the gantry's floor, where a mast comes from.
const MAST_FROM = -1.6;
const SHADE_FILL = 0xB00A1630;
const SHADE_NEAREST = 0.12;
// No strip of the floor is laid farther off than this.
const FAR_FLOOR = 10.4;
const FAR_FLOOR_FILL = 0xFF9C9992;
// Which way the sun is, how high, and how far its light reaches on the screen.
const SUN_WAY = 3.92699;
const SUN_UP = 0.577;
const SUN_GLARE = 0.62;
// How long the sun can be borne, and when the visor starts to show it.
const HEAT_BEARS_MS = 1500;
const HEAT_MOST_MS = 2200;
const HEAT_SHOWS_MS = 150;
const HEAT_HURTS_MS = 350;
const HEAT_HURTS = 6;
const BREATH_SLOW_MS = 3600;
const BREATH_QUICK_MS = 1300;

// Outside of the station: all of it and the planet round the player, sails that turn, the shade they throw, and the sun wherever there is none.
(:extendedCode)
class Sunside {
    private var mSails as Array<Array<Numeric> >;
    // Of each sail how far round it is, from edge on to the sun, at 0, to across it, at 1, and where it turns to.
    private var mTurns as Array<Float> = [] as Array<Float>;
    private var mGoals as Array<Float> = [] as Array<Float>;
    private var mBoxes as Array<Array<Float> >;
    private var mFloors as Array<Array<Float> >;
    // How far north and east a shadow goes for each square that it falls.
    private var mFalls as Float;
    private var mTall as Float;
    // The sails' shadows on the floor, each as x and y of its corners, by turns.
    private var mShades as Array<Array<Array<Float> > > = [] as Array<Array<Array<Float> > >;
    private var mPicture as Graphics.BufferedBitmap;
    private var mGlare as Graphics.BufferedBitmap;
    private var mMatrix as Graphics.AffineTransform = new Graphics.AffineTransform();
    private var mSwings as Number = 0;
    private var mHeat as Number = 0;
    private var mHurts as Number = 0;
    // How far through a breath the player is, of 1.
    private var mBreath as Float = 0.0;

    // `from` is what art/gantry.py says of the level.
    function initialize(from as Array) {
        mSails = from[0] as Array<Array<Numeric> >;
        mBoxes = from[1] as Array<Array<Float> >;
        mFloors = from[2] as Array<Array<Float> >;
        mFalls = from[3] as Float;
        mTall = from[4] as Float;
        for (var i = 0; i < mSails.size(); i++) {
            var open = mSails[i][SAIL_STATE] == SAIL_SHUT ? 0.0 : 1.0;
            mTurns.add(open);
            mGoals.add(open);
            mShades.add([] as Array<Array<Float> >);
            cast(i);
        }
        mPicture = copied(Rez.Drawables.Round, false);
        mGlare = copied(Rez.Drawables.Glare, true);
    }

    private function copied(id as ResourceId, glass as Boolean) as Graphics.BufferedBitmap {
        var picture = WatchUi.loadResource(id) as WatchUi.BitmapResource;
        var made = Graphics.createBufferedBitmap(glass ? {:width => picture.getWidth(), :height => picture.getHeight(), :alphaBlending => Graphics.ALPHA_BLENDING_FULL} : {:width => picture.getWidth(), :height => picture.getHeight()}).get() as Graphics.BufferedBitmap;
        made.getDc().drawBitmap(0, 0, picture);
        return made;
    }

    function pictures() as Array<Graphics.BufferedBitmap> {
        return [mPicture, mGlare] as Array<Graphics.BufferedBitmap>;
    }

    function keep() as Array {
        return [mTurns, mGoals, mSwings, mHeat, mHurts];
    }

    function take(a as Array, world as World) as Void {
        mTurns = a[0] as Array<Float>;
        mGoals = a[1] as Array<Float>;
        mSwings = a[2] as Number;
        mHeat = a[3] as Number;
        mHurts = a[4] as Number;
        for (var i = 0; i < mSails.size(); i++) { cast(i); }
    }

    function turn(which as Number, open as Boolean) as Void {
        mGoals[which] = open ? 1.0 : 0.0;
    }

    function advance(step as Number, world as World) as Void {
        mSwings += step;
        for (var i = 0; i < mSails.size(); i++) {
            var was = mTurns[i];
            if (mSails[i][SAIL_STATE] == SAIL_LOOSE) {
                mTurns[i] = 0.5 - 0.5 * Math.cos(mSwings * TURN / SAIL_SWINGS_MS).toFloat();
            } else if (was != mGoals[i]) {
                var by = step / SAIL_TURNS_MS;
                mTurns[i] = (mGoals[i] - was).abs() <= by ? mGoals[i] : was + (mGoals[i] > was ? by : -by);
            }
            if (mTurns[i] != was && (mSails[i][SAIL_STATE] != SAIL_LOOSE || near(i, world))) { cast(i); }
        }
        var pace = BREATH_SLOW_MS - (BREATH_SLOW_MS - BREATH_QUICK_MS) * mHeat / HEAT_MOST_MS;
        mBreath += step.toFloat() / pace;
        if (mBreath >= 1) {
            mBreath -= 1;
            world.sound(mHeat > HEAT_BEARS_MS / 2 ? CUE_GASP : CUE_BREATH);
        }
        if (world.staged) {
            mHeat = 0;
            return;
        }
        if (shaded(world.x, world.y)) {
            mHeat = mHeat > 2 * step ? mHeat - 2 * step : 0;
            return;
        }
        mHeat = mHeat + step > HEAT_MOST_MS ? HEAT_MOST_MS : mHeat + step;
        if (mHeat < HEAT_BEARS_MS) { return; }
        mHurts += step;
        if (mHurts < HEAT_HURTS_MS) { return; }
        mHurts = 0;
        world.hurt(HEAT_HURTS, world.x, world.y);
        if (world.saysFor <= 0) { world.say("GET INTO THE SHADE"); }
    }

    // Whether a sail that never rests is near enough for its shadow to matter.
    private function near(i as Number, world as World) as Boolean {
        return ((mSails[i][SAIL_X] as Float) - world.x).abs() + ((mSails[i][SAIL_Y] as Float) - world.y).abs() < LOOSE_WITHIN;
    }

    // Half of a sail's width, east and north.
    private function half(i as Number) as Array<Float> {
        var way = TURN / 8 + mTurns[i] * TURN / 4;
        var wide = (mSails[i][SAIL_WIDE] as Float) / 2;
        return [wide * Math.sin(way).toFloat(), wide * Math.cos(way).toFloat()] as Array<Float>;
    }

    // Works out where a sail's shadow lies, on each part of the floor.
    private function cast(i as Number) as Void {
        var s = mSails[i] as Array<Float>;
        var by = half(i);
        var from = (s[SAIL_FOOT] as Float) * mFalls;
        var to = (s[SAIL_HEAD] as Float) * mFalls;
        var x = s[SAIL_X] as Float;
        var y = s[SAIL_Y] as Float;
        var whole = [x - by[0] + from, y - by[1] + from, x + by[0] + from, y + by[1] + from, x + by[0] + to, y + by[1] + to, x - by[0] + to, y - by[1] + to] as Array<Float>;
        var out = [] as Array<Array<Float> >;
        for (var k = 0; k < mFloors.size(); k++) {
            var f = mFloors[k];
            if (least(whole, 0) > f[2] || least(whole, 1) > f[3] || most(whole, 0) < f[0] || most(whole, 1) < f[1]) { continue; }
            var part = cut(cut(cut(cut(whole, 0, f[0], 1), 0, f[2], -1), 1, f[1], 1), 1, f[3], -1);
            if (part.size() >= 6) { out.add(part); }
        }
        mShades[i] = out;
    }

    private function least(points as Array<Float>, axis as Number) as Float {
        var out = points[axis];
        for (var i = axis + 2; i < points.size(); i += 2) {
            if (points[i] < out) { out = points[i]; }
        }
        return out;
    }

    private function most(points as Array<Float>, axis as Number) as Float {
        var out = points[axis];
        for (var i = axis + 2; i < points.size(); i += 2) {
            if (points[i] > out) { out = points[i]; }
        }
        return out;
    }

    // What of a flat shape is on one side of a line, across x or y.
    private function cut(points as Array<Float>, axis as Number, at as Float, side as Number) as Array<Float> {
        if (side > 0 ? least(points, axis) >= at : most(points, axis) <= at) { return points; }
        var out = [] as Array<Float>;
        var n = points.size();
        for (var i = 0; i < n; i += 2) {
            var j = (i + 2) % n;
            var a = (points[i + axis] - at) * side;
            var b = (points[j + axis] - at) * side;
            if (a >= 0) {
                out.add(points[i]);
                out.add(points[i + 1]);
            }
            if ((a >= 0) != (b >= 0)) {
                var part = a / (a - b);
                out.add(points[i] + (points[j] - points[i]) * part);
                out.add(points[i + 1] + (points[j + 1] - points[i + 1]) * part);
            }
        }
        return out;
    }

    // Whether a wall or a sail is between a place on the floor and the sun.
    function shaded(x as Float, y as Float) as Boolean {
        for (var i = 0; i < mBoxes.size(); i++) {
            var b = mBoxes[i];
            var low = x - b[2] > y - b[3] ? x - b[2] : y - b[3];
            var high = x - b[0] < y - b[1] ? x - b[0] : y - b[1];
            if (low < 0) { low = 0.0; }
            if (high > mTall * mFalls) { high = mTall * mFalls; }
            if (low < high) { return true; }
        }
        for (var i = 0; i < mShades.size(); i++) {
            for (var k = 0; k < mShades[i].size(); k++) {
                if (holds(mShades[i][k], x, y)) { return true; }
            }
        }
        return false;
    }

    private function holds(points as Array<Float>, x as Float, y as Float) as Boolean {
        var way = 0;
        var n = points.size();
        for (var i = 0; i < n; i += 2) {
            var j = (i + 2) % n;
            var side = (points[j] - points[i]) * (y - points[i + 1]) - (points[j + 1] - points[i + 1]) * (x - points[i]);
            if (side * way < 0) { return false; }
            if (side != 0) { way = side > 0 ? 1 : -1; }
        }
        return true;
    }

    // What the floor hides: more floor beyond its last strip, in one colour, and the masts under it.
    function farther(dc as Graphics.Dc, walls as Walls) as Void {
        dc.setFill(FAR_FLOOR_FILL);
        for (var i = 0; i < mFloors.size(); i++) {
            var f = mFloors[i];
            var ahead = (walls.sin > 0 ? f[2] - walls.x : f[0] - walls.x) * walls.sin + (walls.cos > 0 ? f[3] - walls.y : f[1] - walls.y) * walls.cos;
            if (ahead > FAR_FLOOR) { lie(dc, walls, [f[0], f[1], f[2], f[1], f[2], f[3], f[0], f[3]] as Array<Float>, FAR_FLOOR); }
        }
        dc.setColor(SAIL_MAST, Graphics.COLOR_TRANSPARENT);
        for (var i = 0; i < mSails.size(); i++) {
            var dx = (mSails[i][SAIL_X] as Float) - walls.x;
            var dy = (mSails[i][SAIL_Y] as Float) - walls.y;
            var ahead = dx * walls.sin + dy * walls.cos;
            if (ahead < SAIL_NEAREST) { continue; }
            var scale = walls.focal / ahead;
            dc.fillRectangle(walls.middle + (dx * walls.cos - dy * walls.sin - 0.05) * scale, walls.horizon + walls.eye * scale, 0.1 * scale + 1, -MAST_FROM * scale);
        }
    }

    // The station, the planet and the stars all round, in tiles that fit the screen at both ends, then the sun.
    function beyond(dc as Graphics.Dc, walls as Walls) as Void {
        var width = dc.getWidth();
        var focal = walls.focal;
        var middle = walls.middle;
        var top = walls.horizon - ROUND_UP * focal;
        dc.setColor(0x000000, 0x000000);
        if (top > 0) { dc.fillRectangle(0, 0, width, top + 1); }
        var tile = TURN / ROUND_TILES;
        var wide = mPicture.getWidth() / ROUND_TILES;
        var tall = mPicture.getHeight();
        var down = (ROUND_UP + ROUND_DOWN) * focal / tall;
        var n = Math.floor((walls.heading - TURN / 8) / tile).toNumber();
        var left = middle + focal * Math.tan(n * tile - walls.heading).toFloat();
        for (; n * tile < walls.heading + TURN / 8; n++) {
            var right = middle + focal * Math.tan((n + 1) * tile - walls.heading).toFloat();
            var column = (n + ROUND_TILES) % ROUND_TILES * wide;
            var across = (right - left + 0.5) / wide;
            mMatrix.setMatrix([across, 0.0, left - across * column, 0.0, down, top]);
            dc.drawBitmap2(0, 0, mPicture, {:bitmapX => column, :bitmapY => 0, :bitmapWidth => wide, :bitmapHeight => tall, :transform => mMatrix});
            left = right;
        }
        var off = sunward(walls);
        if (off.abs() < SUN_GLARE + TURN / 8) {
            dc.drawBitmap(middle + focal * Math.tan(off) - mGlare.getWidth() / 2, walls.horizon - SUN_UP * focal - mGlare.getHeight() / 2, mGlare);
        }
    }

    // How far to the right the sun is.
    private function sunward(walls as Walls) as Float {
        var off = SUN_WAY - walls.heading;
        return off > Math.PI ? off - TURN : off < -Math.PI ? off + TURN : off;
    }

    // The sails' shadows, on the floor before all that stands on it.
    function shade(dc as Graphics.Dc, walls as Walls) as Void {
        dc.setFill(SHADE_FILL);
        for (var i = 0; i < mShades.size(); i++) {
            for (var k = 0; k < mShades[i].size(); k++) { lie(dc, walls, mShades[i][k], SHADE_NEAREST); }
        }
    }

    // Fills what of a flat shape on the floor is so far ahead or farther.
    private function lie(dc as Graphics.Dc, walls as Walls, from as Array<Float>, nearest as Float) as Void {
        var x = walls.x;
        var y = walls.y;
        var sin = walls.sin;
        var cos = walls.cos;
        var turned = [] as Array<Float>;
        // Whether any corner is in front, not past the view's left side and not past its right one.
        var ahead = false;
        var left = false;
        var right = false;
        for (var i = 0; i < from.size(); i += 2) {
            var dx = from[i] - x;
            var dy = from[i + 1] - y;
            var aside = dx * cos - dy * sin;
            var on = dx * sin + dy * cos;
            if (on > nearest) { ahead = true; }
            if (aside > -on) { left = true; }
            if (aside < on) { right = true; }
            turned.add(aside);
            turned.add(on);
        }
        if (!ahead || !left || !right) { return; }
        turned = cut(turned, 1, nearest, 1);
        var middle = walls.middle;
        var horizon = walls.horizon;
        var focal = walls.focal;
        var eye = walls.eye;
        var points = [] as Array<Graphics.Point2D>;
        for (var i = 0; i < turned.size(); i += 2) {
            var scale = focal / turned[i + 1];
            points.add([middle + turned[i] * scale, horizon + eye * scale] as Graphics.Point2D);
        }
        if (points.size() > 2) { dc.fillPolygon(points); }
    }

    // Where the sails stand among all else.
    function places() as Array<Array<Float> > {
        var out = [] as Array<Array<Float> >;
        for (var i = 0; i < mSails.size(); i++) { out.add([mSails[i][SAIL_X], mSails[i][SAIL_Y], mSails[i][SAIL_FOOT]] as Array<Float>); }
        return out;
    }

    function show(dc as Graphics.Dc, walls as Walls, i as Number) as Void {
        var s = mSails[i] as Array<Float>;
        var dx = (s[SAIL_X] as Float) - walls.x;
        var dy = (s[SAIL_Y] as Float) - walls.y;
        var ahead = dx * walls.sin + dy * walls.cos;
        var aside = dx * walls.cos - dy * walls.sin;
        var by = half(i);
        var deeper = by[0] * walls.sin + by[1] * walls.cos;
        var over = by[0] * walls.cos - by[1] * walls.sin;
        var focal = walls.focal;
        var foot = walls.eye - (s[SAIL_FOOT] as Float);
        var head = walls.eye - (s[SAIL_HEAD] as Float);
        if (ahead > SAIL_NEAREST) {
            var scale = focal / ahead;
            dc.setColor(SAIL_MAST, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(walls.middle + (aside - 0.05) * scale, walls.horizon + foot * scale, 0.1 * scale + 1, (s[SAIL_FOOT] as Float) * scale + 1);
        }
        // From one of its ends to the other, as much as is ahead.
        var from = -1.0;
        var to = 1.0;
        if (ahead - deeper < SAIL_NEAREST) {
            if (ahead + deeper < SAIL_NEAREST) { return; }
            from = (SAIL_NEAREST - ahead) / deeper;
        } else if (ahead + deeper < SAIL_NEAREST) { to = (SAIL_NEAREST - ahead) / deeper; }
        var near = focal / (ahead + from * deeper);
        var far = focal / (ahead + to * deeper);
        var left = walls.middle + (aside + from * over) * near;
        var right = walls.middle + (aside + to * over) * far;
        // Whether the eye is on the side that the sun shines on.
        var lit = (dy * by[0] - dx * by[1]) * (by[0] - by[1]) > 0 ? mTurns[i] : -1.0;
        dc.setFill(0xFF000000 | (lit < 0 ? SAIL_BACK : mixed(SAIL_FRONT, SAIL_SHINES, lit * lit)));
        var level = walls.horizon;
        dc.fillPolygon([[left, level + head * near], [right, level + head * far], [right, level + foot * far], [left, level + foot * near]]);
        if ((right - left).abs() < 6) { return; }
        dc.setColor(lit < 0 ? 0x43507A : SAIL_LINES, Graphics.COLOR_TRANSPARENT);
        for (var k = 1; k < SAIL_ROWS; k++) {
            var up = head + (foot - head) * k / SAIL_ROWS;
            dc.drawLine(left, level + up * near, right, level + up * far);
        }
        for (var k = 1; k < SAIL_COLUMNS; k++) {
            var at = -1 + 2.0 * k / SAIL_COLUMNS;
            if (at <= from || at >= to) { continue; }
            var scale = focal / (ahead + at * deeper);
            var x = walls.middle + (aside + at * over) * scale;
            dc.drawLine(x, level + head * scale, x, level + foot * scale);
        }
        dc.setColor(SAIL_FRAME, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(near > 90 || far > 90 ? 5 : 3);
        dc.drawLine(left, level + head * near, right, level + head * far);
        dc.drawLine(left, level + foot * near, right, level + foot * far);
        dc.drawLine(left, level + head * near, left, level + foot * near);
        dc.drawLine(right, level + head * far, right, level + foot * far);
        dc.setPenWidth(1);
    }

    private function mixed(a as Number, b as Number, part as Float) as Number {
        var out = 0;
        for (var shift = 16; shift >= 0; shift -= 8) {
            var one = a >> shift & 255;
            out |= (one + ((b >> shift & 255) - one) * part).toNumber() << shift;
        }
        return out;
    }

    // The helmet's rim, the breath on its glass, and the glare that the sun leaves on it.
    function over(dc as Graphics.Dc) as Void {
        var width = dc.getWidth();
        var middle = width / 2;
        var fog = Math.sin(mBreath * TURN / 2).toFloat();
        dc.setFill((14 + 30 * fog).toNumber() << 24 | 0xD8E8FF);
        dc.fillEllipse(middle, width * 1.02, width * (0.30 + 0.05 * fog), width * (0.12 + 0.05 * fog));
        dc.fillEllipse(middle, width * 1.03, width * (0.20 + 0.04 * fog), width * (0.09 + 0.04 * fog));
        if (mHeat > HEAT_SHOWS_MS) {
            var part = (mHeat - HEAT_SHOWS_MS).toFloat() / (HEAT_MOST_MS - HEAT_SHOWS_MS);
            dc.setStroke((50 + 150 * part).toNumber() << 24 | 0xFFB060);
            dc.setPenWidth(14 + 90 * part);
            dc.drawCircle(middle, middle, middle);
            dc.setStroke((40 + 120 * part).toNumber() << 24 | 0xFFF0D0);
            dc.setPenWidth(8 + 40 * part);
            dc.drawCircle(middle, middle, middle);
        }
        dc.setColor(0x14161A, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(12);
        dc.drawCircle(middle, middle, middle - 3);
        dc.setPenWidth(1);
    }
}
