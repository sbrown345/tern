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
const FILLS_FROM = 0.85;
const GATE_NEAREST = 0.05;
const RING_PART = 0.075;
const CORE_PART = 0.36;
const CORE_FROM = 6;
const RING_WIDEST = 26.0;
// Each piece goes on past its corners by so much of the ring's width, as a line's ends are cut square.
const PAST_CORNER = 0.14;
// How far to the side of its middle the player still fits through.
const FITS = 0.28;
const GATE_COLOURS = [0x3088FF, 0xFF8018] as Array<Number>;
const GATE_GLOWS = [0x102C5C, 0x5C2C08] as Array<Number>;
const GATE_CORES = [0xC8E8FF, 0xFFE8B0] as Array<Number>;
// By side, as `Walls` numbers them: the way a wall faces, and the way that it runs from its left end.
const FACES_X = [0, 0, -1, 1] as Array<Number>;
const FACES_Y = [-1, 1, 0, 0] as Array<Number>;
const RUNS_X = [1, -1, 0, 0] as Array<Number>;
const RUNS_Y = [0, 0, -1, 1] as Array<Number>;

// One end of a link: an oval on the wall of a square, through which the other end's room shows.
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
    // Its place among the level's walls.
    var wall as Number;
    var hole as Hole;
    // Where it shows on the screen: left, top, right and foot, as `outline` last found.
    var box as Array<Float> = [0.0, 0.0, 0.0, 0.0] as Array<Float>;
    private var mPoints as Array<Graphics.Point2D> = [] as Array<Graphics.Point2D>;
    private var mMiddle as Array<Float> = [0.0, 0.0] as Array<Float>;
    private var mShuts as Boolean;
    private var mMany as Array<Float>;
    private var mFew as Array<Float>;

    function initialize(which_ as Number, column as Number, row as Number, side_ as Number, wall_ as Number, level as Level) {
        which = which_;
        side = side_;
        wall = wall_;
        facesX = FACES_X[side];
        facesY = FACES_Y[side];
        inside = row * LEVEL_WIDE + column;
        cell = inside + facesY * LEVEL_WIDE + facesX;
        x = column + 0.5 + facesX * 0.5;
        y = row + 0.5 + facesY * 0.5;
        var f = level.walls[wall];
        var long = f >> 12 & 3;
        var along = (x - (f & 31)) * RUNS_X[side] + (y - (f >> 5 & 31)) * RUNS_Y[side];
        var step = RUNS_Y[side] * LEVEL_WIDE + RUNS_X[side];
        mShuts = (level.cells[inside + step] == CELL_SOLID || level.cells[cell + step] == CELL_SOLID) && (level.cells[inside - step] == CELL_SOLID || level.cells[cell - step] == CELL_SOLID);
        mMany = corners(GATE_CORNERS);
        mFew = corners(GATE_FEW);
        hole = new Hole((along / long).toFloat(), GATE_WIDE / long, GATE_UP, GATE_TALL);
    }

    // Of each: how far to the right, in halves of its width, and how far up, in squares.
    private function corners(many as Number) as Array<Float> {
        var out = [] as Array<Float>;
        for (var i = 0; i < many; i++) {
            out.add(Math.cos(TURN * i / many).toFloat());
            out.add(GATE_TALL * Math.sin(TURN * i / many).toFloat());
        }
        return out;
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
        var table = ahead > FEW_FROM ? mFew : mMany;
        var points = [] as Array<Graphics.Point2D>;
        var left = 9999.0;
        var right = -9999.0;
        var nearest = 99.0;
        for (var i = 0, end = table.size(); i < end; i += 2) {
            var part = table[i];
            var z = ahead + runAhead * part;
            if (z < nearest) {
                if (z < GATE_NEAREST) { z = GATE_NEAREST; }
                nearest = z;
            }
            var scale = focal / z;
            z = middle + (aside + runAside * part) * scale;
            if (z < left) { left = z; }
            if (z > right) { right = z; }
            points.add([z, level + (up - table[i + 1]) * scale] as Graphics.Point2D);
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

    // Lights the edge of what `outline` found.
    function rim(dc as Graphics.Dc, lights as Lights) as Void {
        var tall = box[3] - box[1];
        lights.gleam(dc, mMiddle[0], mMiddle[1], tall * 1.9, GATE_GLOWS[which]);
        var wide = RING_PART * (0.5 * tall + 0.6 * (box[2] - box[0]));
        if (wide > RING_WIDEST) { wide = RING_WIDEST; }
        ring(dc, wide, GATE_COLOURS[which]);
        if (wide > CORE_FROM) { ring(dc, wide * CORE_PART, GATE_CORES[which]); }
        dc.setPenWidth(1);
    }

    private function ring(dc as Graphics.Dc, wide as Float, colour as Number) as Void {
        dc.setPenWidth(wide < 2 ? 2 : wide);
        dc.setColor(colour, Graphics.COLOR_TRANSPARENT);
        var points = mPoints;
        var end = points.size();
        var from = points[end - 1];
        var past = PAST_CORNER * wide;
        for (var i = 0; i < end; i++) {
            var to = points[i];
            var dx = to[0] - from[0];
            var dy = to[1] - from[1];
            var part = past / (dx.abs() + dy.abs() + 1);
            dc.drawLine(from[0] - dx * part, from[1] - dy * part, to[0] + dx * part, to[1] + dy * part);
            from = to;
        }
    }
}
