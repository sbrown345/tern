import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

const CHART_MIDDLE = 235 / 466.0;
const CHART_HALF_HIGH = 155 / 466.0;
const CHART_REACH = 212 / 466.0;
const CHART_MOST = 26 / 466.0;
const CHART_FLOOR = [0x2D3538, 0x576367] as Array<Number>;
const CHART_DOOR = [0x7F8C8E, 0xAEB8BC] as Array<Number>;
const CHART_CRATE = [0x465054, 0x576367] as Array<Number>;
const CHART_WATER = [0x2E415A, 0x526E92] as Array<Number>;
const CHART_PIT = [0x0C1113, 0x2B3437] as Array<Number>;
const CHART_EXIT = [0x294440, 0xA8F0C6] as Array<Number>;
const CHART_ARROW = [0.0, 1.0, 0.86, -0.83, 0.0, -0.4, -0.86, -0.83] as Array<Float>;

(:extendedCode)
class Chart {
    var exits as Boolean = false;
    private var mSide as Number;
    private var mLeft as Number;
    private var mFoot as Number;
    // Of each row of squares that look alike: its left, its top, how many squares and their two colours.
    private var mRuns as Array<Array<Number> > = [] as Array<Array<Number> >;

    function initialize(level as Level, wide as Number) {
        var cells = level.cells;
        var west = LEVEL_WIDE;
        var east = 0;
        var south = LEVEL_HIGH;
        var north = 0;
        for (var i = 0; i < CELLS; i++) {
            if (cells[i] == CELL_SOLID) { continue; }
            var x = i % LEVEL_WIDE;
            var y = i / LEVEL_WIDE;
            if (x < west) { west = x; }
            if (x >= east) { east = x + 1; }
            if (y < south) { south = y; }
            if (y >= north) { north = y + 1; }
        }
        var across = east - west;
        var up = north - south;
        var side = 2 * wide * CHART_REACH / Math.sqrt(across * across + up * up);
        if (side * up > 2 * wide * CHART_HALF_HIGH) { side = 2 * wide * CHART_HALF_HIGH / up; }
        if (side > wide * CHART_MOST) { side = wide * CHART_MOST; }
        mSide = side.toNumber();
        mLeft = (wide - across * mSide) / 2 - west * mSide;
        mFoot = (wide * CHART_MIDDLE).toNumber() + up * mSide / 2 + south * mSide;
        exits = cells.indexOf(CELL_EXIT) >= 0;
        for (var y = south; y < north; y++) {
            var last = null as Array<Number>?;
            for (var x = west; x < east; x++) {
                var colours = coloursOf(level, x, y);
                if (colours != null && colours == last) {
                    mRuns[mRuns.size() - 1][2]++;
                } else if (colours != null) {
                    mRuns.add([mLeft + x * mSide, mFoot - (y + 1) * mSide, 1, colours[0], colours[1]] as Array<Number>);
                }
                last = colours;
            }
        }
    }

    function draw(dc as Graphics.Dc, w as World) as Void {
        var side = mSide;
        for (var i = 0; i < mRuns.size(); i++) {
            var run = mRuns[i];
            var x = run[0];
            var y = run[1];
            var end = x + run[2] * side;
            dc.setColor(run[4], Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(x, y, end - x, side);
            dc.setColor(run[3], Graphics.COLOR_TRANSPARENT);
            for (; x < end; x += side) { dc.fillRectangle(x + 1, y + 1, side - 2, side - 2); }
        }
        arrow(dc, w);
    }

    private function coloursOf(level as Level, x as Number, y as Number) as Array<Number>? {
        var what = level.cells[y * LEVEL_WIDE + x];
        if (what == CELL_SOLID) { return null; }
        if (what == CELL_CRATE) {
            var pool = level.pool;
            return pool.size() > 0 && !level.polished && x >= pool[0] && y >= pool[1] && x < pool[2] && y < pool[3] ? CHART_WATER : CHART_CRATE;
        }
        return what == CELL_GOO ? CHART_WATER : what >= CELL_DOOR ? CHART_DOOR : what == CELL_PIT ? CHART_PIT : what == CELL_EXIT ? CHART_EXIT : CHART_FLOOR;
    }

    private function arrow(dc as Graphics.Dc, w as World) as Void {
        var s = Math.sin(w.heading).toFloat() * mSide * 0.6;
        var c = Math.cos(w.heading).toFloat() * mSide * 0.6;
        var x = mLeft + w.x * mSide;
        var y = mFoot - w.y * mSide;
        dc.setAntiAlias(true);
        for (var grow = 1.5; grow > 0.9; grow -= 0.5) {
            var points = [] as Array<Graphics.Point2D>;
            for (var i = 0; i < CHART_ARROW.size(); i += 2) {
                var right = CHART_ARROW[i] * grow;
                var ahead = CHART_ARROW[i + 1] * grow;
                points.add([x + right * c + ahead * s, y + right * s - ahead * c] as Graphics.Point2D);
            }
            dc.setColor(grow > 1 ? 0x101517 : 0xA8F0C6, Graphics.COLOR_TRANSPARENT);
            dc.fillPolygon(points);
        }
        dc.setAntiAlias(false);
    }
}
