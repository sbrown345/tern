import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

// In squares: half as wide as it is, how high its middle is and how far it goes up and down from there.
const GATE_WIDE = 0.4;
const GATE_UP = 0.63;
const GATE_TALL = 0.53;
// How many corners its outline has near by, and from so many squares on.
const GATE_CORNERS = 16;
const GATE_FEW = 12;
const FEW_FROM = 2.4;
const VEILED_FROM = 3.0;
const FILLS_FROM = 0.85;
const GATE_NEAREST = 0.05;
const RING_PART = 0.075;
const CORE_PART = 0.36;
const CORE_FROM = 6;
const RING_WIDEST = 26.0;
// Each piece goes on past its corners by so much of the ring's width, as a line's ends are cut square.
const PAST_CORNER = 0.14;
// How far to the side of its middle the player still fits through.
const FITS = 0.5 - RADIUS;
const GATE_COLOURS = [0x3088FF, 0xFF8018] as Array<Number>;
const GATE_GLOWS = [0x102C5C, 0x5C2C08] as Array<Number>;
const GATE_CORES = [0xC8E8FF, 0xFFE8B0] as Array<Number>;
// By side, as `Walls` numbers them: the way a wall faces, and the way that it runs from its left end.
const FACES_X = [0, 0, -1, 1] as Array<Number>;
const FACES_Y = [-1, 1, 0, 0] as Array<Number>;
const RUNS_X = [1, -1, 0, 0] as Array<Number>;
const RUNS_Y = [0, 0, -1, 1] as Array<Number>;

// One end of a link: an oval on the wall of a square, through which the other end's room shows.
(:extendedCode)
class Gate {
    var which as Number;
    // The square in front of it, and the solid one that it is on.
    var cell as Number;
    var inside as Number;
    var side as Number;
    var x as Float;
    var y as Float;
    var facesX as Number;
    var facesY as Number;
    // The places among the level's walls of those that are where it is, and that of the one that is in view.
    var walls as Array<Number>;
    var wall as Number = 0;
    var hole as Hole?;
    private var mHoles as Dictionary<Number, Hole> = {} as Dictionary<Number, Hole>;
    // Where it shows on the screen: left, top, right and foot, as `outline` last found.
    var box as Array<Float> = [0.0, 0.0, 0.0, 0.0] as Array<Float>;
    private var mPoints as Array<Graphics.Point2D>;
    private var mMiddle as Array<Float> = [0.0, 0.0] as Array<Float>;
    private var mShuts as Boolean;
    // Of the upper half's corners, from the right: how far to the right, in halves of its width, and how far up, in squares.
    private var mMany as Array<Float>;
    private var mFew as Array<Float>;
    private var mManyPoints as Array<Graphics.Point2D>;
    private var mFewPoints as Array<Graphics.Point2D>;

    function initialize(which_ as Number, column as Number, row as Number, side_ as Number, walls_ as Array<Number>, level as Level) {
        which = which_;
        side = side_;
        walls = walls_;
        facesX = FACES_X[side];
        facesY = FACES_Y[side];
        inside = row * LEVEL_WIDE + column;
        cell = inside + facesY * LEVEL_WIDE + facesX;
        x = column + 0.5 + facesX * 0.5;
        y = row + 0.5 + facesY * 0.5;
        var step = RUNS_Y[side] * LEVEL_WIDE + RUNS_X[side];
        mShuts = (level.cells[inside + step] == CELL_SOLID || level.cells[cell + step] == CELL_SOLID) && (level.cells[inside - step] == CELL_SOLID || level.cells[cell - step] == CELL_SOLID);
        mMany = corners(GATE_CORNERS);
        mFew = corners(GATE_FEW);
        mManyPoints = blank(GATE_CORNERS);
        mFewPoints = blank(GATE_FEW);
        mPoints = mManyPoints;
        takes(level, walls[0]);
    }

    // Is to be cut out of one of its walls from now on.
    function takes(level as Level, wall_ as Number) as Void {
        wall = wall_;
        hole = mHoles[wall];
        if (hole != null) { return; }
        var f = level.walls[wall];
        var long = f >> 12 & 3;
        var from = ((x - (f & 31)) * RUNS_X[side] + (y - (f >> 5 & 31)) * RUNS_Y[side]).toFloat();
        var talls = [] as Array<Float>;
        for (var i = 0; i < HOLE_COLUMNS; i++) { talls.add(GATE_TALL * Math.sin(Math.PI * (i + 0.5) / HOLE_COLUMNS).toFloat()); }
        hole = new Hole(from / long, GATE_WIDE / long, GATE_UP, talls, talls);
        mHoles[wall] = hole as Hole;
    }

    private function blank(many as Number) as Array<Graphics.Point2D> {
        var out = [] as Array<Graphics.Point2D>;
        for (var i = 0; i < many; i++) { out.add([0.0, 0.0] as Graphics.Point2D); }
        return out;
    }

    private function corners(many as Number) as Array<Float> {
        var out = [] as Array<Float>;
        for (var i = 0; i <= many / 2; i++) {
            out.add(Math.cos(TURN * i / many).toFloat());
            out.add(GATE_TALL * Math.sin(TURN * i / many).toFloat());
        }
        return out;
    }

    function past() as Array<Float> {
        return [x, y, facesX.toFloat(), facesY.toFloat()] as Array<Float>;
    }

    // How far out from its wall a place is, and how far to its right as the wall runs.
    function out(atX as Float, atY as Float) as Float {
        return (atX - x) * facesX + (atY - y) * facesY;
    }

    function along(atX as Float, atY as Float) as Float {
        return (atX - x) * RUNS_X[side] + (atY - y) * RUNS_Y[side];
    }

    // How much who goes in here and comes out of another is turned.
    function turnTo(other as Gate) as Float {
        return Math.atan2(other.facesX, other.facesY).toFloat() - Math.atan2(-facesX, -facesY).toFloat();
    }

    // Where something that goes in here comes out of another: x and y, then the way that it goes. What is so far in front of this one is as far in front of that one, or behind it.
    function carry(other as Gate, atX as Float, atY as Float, dx as Float, dy as Float, infront as Boolean) as Array<Float> {
        var c = -(other.facesX * facesX + other.facesY * facesY);
        var s = other.facesY * facesX - other.facesX * facesY;
        var far = out(atX, atY);
        var fromX = atX - x;
        var fromY = atY - y;
        var toX = other.x + fromX * c + fromY * s;
        var toY = other.y + fromY * c - fromX * s;
        if (infront) {
            toX += 2 * far * other.facesX;
            toY += 2 * far * other.facesY;
        }
        return [toX, toY, dx * c + dy * s, dy * c - dx * s] as Array<Float>;
    }

    // Its outline on the screen, from the right round. Finds its `box` too.
    function outline(walls as Walls) as Array<Graphics.Point2D> {
        var s = walls.sin;
        var c = walls.cos;
        var dx = x - walls.x;
        var dy = y - walls.y;
        var ahead = dx * s + dy * c;
        var aside = dx * c - dy * s;
        var runAhead = (RUNS_X[side] * s + RUNS_Y[side] * c) * GATE_WIDE;
        var runAside = (RUNS_X[side] * c - RUNS_Y[side] * s) * GATE_WIDE;
        var focal = walls.focal;
        var middle = walls.middle;
        var level = walls.horizon;
        var up = walls.eye - GATE_UP;
        // Fewer corners will do for a small one.
        var few = ahead > FEW_FROM;
        var table = few ? mFew : mMany;
        var points = few ? mFewPoints : mManyPoints;
        var many = points.size();
        var left = 9999.0;
        var right = -9999.0;
        var nearest = 99.0;
        for (var i = 0, half = many / 2; i <= half; i++) {
            var part = table[i + i];
            var z = ahead + runAhead * part;
            if (z < nearest) {
                if (z < GATE_NEAREST) { z = GATE_NEAREST; }
                nearest = z;
            }
            var scale = focal / z;
            z = middle + (aside + runAside * part) * scale;
            if (z < left) { left = z; }
            if (z > right) { right = z; }
            var tall = table[i + i + 1];
            var point = points[i];
            point[0] = z;
            point[1] = level + (up - tall) * scale;
            if (i > 0 && i < half) {
                point = points[many - i];
                point[0] = z;
                point[1] = level + (up + tall) * scale;
            }
        }
        mPoints = points;
        mMiddle = [middle + aside * focal / (ahead < GATE_NEAREST ? GATE_NEAREST : ahead), level + up * focal / (ahead < GATE_NEAREST ? GATE_NEAREST : ahead)] as Array<Float>;
        var tall = GATE_TALL * focal / nearest;
        box = [left, level + up * focal / nearest - tall, right, level + up * focal / nearest + tall] as Array<Float>;
        return points;
    }

    // Whether its wall, with those beside it, hides all else that is farther off.
    function fills(walls as Walls) as Boolean {
        var out = out(walls.x, walls.y);
        var toward = -facesX * walls.sin - facesY * walls.cos;
        var aside = -facesX * walls.cos + facesY * walls.sin;
        // How far ahead the wall is at the view's left and right, 45 degrees out.
        return out > 0 && out < FILLS_FROM * (toward - aside.abs()) && along(walls.x, walls.y).abs() < 0.5 && mShuts;
    }

    // Whether any of it or of its glow, which goes on for nearly a square around its middle, can be between the sides of the view, 45 degrees out.
    function shows(walls as Walls) as Boolean {
        var dx = x - walls.x;
        var dy = y - walls.y;
        var ahead = dx * walls.sin + dy * walls.cos;
        var aside = dx * walls.cos - dy * walls.sin;
        var nearest = ahead - GATE_WIDE;
        return nearest < GATE_NEAREST || (aside < 0 ? -aside : aside) < ahead * (1 + 1 / nearest);
    }

    // Whether what is beyond can be made out. It takes as long to draw from far off as from close by.
    function near(walls as Walls) as Boolean {
        return (x - walls.x) * walls.sin + (y - walls.y) * walls.cos < VEILED_FROM;
    }

    // Lights the edge of what `outline` found.
    function rim(dc as Graphics.Dc, lights as Lights) as Void {
        var tall = box[3] - box[1];
        lights.gleam(dc, mMiddle[0], mMiddle[1], tall * 1.9, GATE_GLOWS[which]);
        var wide = RING_PART * (0.5 * tall + 0.6 * (box[2] - box[0]));
        if (wide > RING_WIDEST) { wide = RING_WIDEST; }
        var width = dc.getWidth();
        var height = dc.getHeight();
        if (box[2] < -wide || box[0] > width + wide || box[3] < -wide || box[1] > height + wide) { return; }
        ring(dc, wide, GATE_COLOURS[which], width + wide, height + wide);
        if (wide > CORE_FROM) { ring(dc, wide * CORE_PART, GATE_CORES[which], width + wide, height + wide); }
        dc.setPenWidth(1);
    }

    // Only the pieces that show, up to so far to the right and down.
    private function ring(dc as Graphics.Dc, wide as Float, colour as Number, right as Float, foot as Float) as Void {
        dc.setPenWidth(wide < 2 ? 2 : wide);
        dc.setColor(colour, Graphics.COLOR_TRANSPARENT);
        var points = mPoints;
        var end = points.size();
        var from = points[end - 1];
        var x0 = from[0];
        var y0 = from[1];
        var least = -wide;
        var past = PAST_CORNER * wide;
        for (var i = 0; i < end; i++) {
            var to = points[i];
            var x1 = to[0];
            var y1 = to[1];
            if (!(x0 < least && x1 < least || x0 > right && x1 > right || y0 < least && y1 < least || y0 > foot && y1 > foot)) {
                var dx = x1 - x0;
                var dy = y1 - y0;
                var part = past / ((dx < 0 ? -dx : dx) + (dy < 0 ? -dy : dy) + 1);
                dx *= part;
                dy *= part;
                dc.drawLine(x0 - dx, y0 - dy, x1 + dx, y1 + dy);
            }
            x0 = x1;
            y0 = y1;
        }
    }
}
