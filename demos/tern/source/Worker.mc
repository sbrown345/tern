import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.WatchUi;

enum { DOES_WAIT, DOES_WALK, DOES_TURN, DOES_FIX, DOES_READY, DOES_BARE }
const MAN_WAITS_MS = 250;
const MAN_MOVES_MS = 125;
const MAN_TURNS = 2.4;
const MAN_NEAR = 0.02;
// He stops for whoever stands so close in his way.
const MAN_YIELDS = 0.55;
const MAN_NEAREST = 0.25;
const MAN_LEAST = 0x5A5248;
const MAN_SHADE = 0x60000000;
// How many files stay loaded, which is the longest of his moves.
const MAN_KEEPS = 12 / MAN_TOGETHER;

// The mechanic in a room, who does the same few things over and over. It is also the player, before the camera is in their eyes.
(:extendedCode)
class Worker {
    var x as Float;
    var y as Float;
    var facing as Float;
    var move as Number = MAN_IDLES;
    var frame as Number = 0;
    private var mDoes as Array<Array<Numeric> >;
    private var mAt as Number = 0;
    private var mMs as Number = 0;
    private var mGone as Float = 0.0;
    // By side and file, the one drawn last at the end.
    private var mPictures as Array<WatchUi.BitmapResource> = [] as Array<WatchUi.BitmapResource>;
    private var mKeys as Array<Number> = [] as Array<Number>;
    private var mMatrix as Graphics.AffineTransform = new Graphics.AffineTransform();
    private var mLook as Strip;

    function initialize(from as Array) {
        x = from[0] as Float;
        y = from[1] as Float;
        facing = from[2] as Float;
        mDoes = from[3] as Array<Array<Numeric> >;
        mLook = {:bitmapX => 0, :bitmapWidth => 0, :transform => mMatrix, :tintColor => 0xFFFFFF, :filterMode => Graphics.FILTER_MODE_BILINEAR};
    }

    function advance(step as Number, world as World) as Void {
        var does = mDoes[mAt];
        var what = does[0] as Number;
        mMs += step;
        if (what == DOES_WAIT) {
            waits();
            if (mMs >= does[1] * MAN_FRAMES[MAN_IDLES] * MAN_WAITS_MS) { next(); }
        } else if (what == DOES_WALK) {
            walk(does[1] as Float, does[2] as Float, step / 1000.0, world);
        } else if (what == DOES_TURN) {
            stand();
            if (turn(Math.toRadians(does[1]).toFloat(), step / 1000.0)) { next(); }
        } else {
            act(what == DOES_FIX ? MAN_FIXS : what == DOES_READY ? MAN_READYS : MAN_CAPSULES, does[1].toNumber());
        }
    }

    private function next() as Void {
        mAt = (mAt + 1) % mDoes.size();
        mMs = 0;
        mGone = 0.0;
    }

    private function stand() as Void {
        move = MAN_IDLES;
        frame = 0;
    }

    private function waits() as Void {
        move = MAN_IDLES;
        frame = mMs / MAN_WAITS_MS % MAN_FRAMES[MAN_IDLES];
    }

    private function walk(toX as Float, toY as Float, t as Float, world as World) as Void {
        var dx = toX - x;
        var dy = toY - y;
        var left = Math.sqrt(dx * dx + dy * dy).toFloat();
        if (left < MAN_NEAR) {
            next();
            return;
        }
        // On the spot at a sharp corner, and in his stride at a slight one.
        if (!turn(Math.atan2(dx, dy).toFloat(), t) && mGone == 0) {
            stand();
            return;
        }
        var toward = (world.x - x) * dx + (world.y - y) * dy;
        var byX = world.x - x;
        var byY = world.y - y;
        if (toward > 0 && byX * byX + byY * byY < MAN_YIELDS * MAN_YIELDS) {
            waits();
            return;
        }
        var by = MAN_SPEED * t;
        if (by > left) { by = left; }
        x += dx / left * by;
        y += dy / left * by;
        mGone += by;
        move = MAN_WALKS;
        // By the way he has come, so that his feet stay where they are on the floor.
        frame = (mGone / MAN_STEP).toNumber() % MAN_FRAMES[MAN_WALKS];
    }

    // Returns whether he faces that way.
    private function turn(to as Float, t as Float) as Boolean {
        var off = to - facing;
        while (off > Math.PI) { off -= TURN; }
        while (off < -Math.PI) { off += TURN; }
        var most = MAN_TURNS * t;
        if (off.abs() <= most) {
            facing = to;
            return true;
        }
        facing += off < 0 ? -most : most;
        return false;
    }

    // Down to it, at it for so many ms, and back up the way he came.
    private function act(which as Number, ms as Number) as Void {
        var leads = MAN_LEADS[which];
        var loop = MAN_FRAMES[which] - leads;
        var into = leads * MAN_MOVES_MS;
        move = which;
        if (mMs < into) {
            frame = mMs / MAN_MOVES_MS;
        } else if (mMs < into + ms) {
            frame = leads + (mMs - into) / MAN_MOVES_MS % loop;
        } else {
            frame = leads - 1 - (mMs - into - ms) / MAN_MOVES_MS;
            if (frame < 0) {
                stand();
                next();
            }
        }
    }

    function show(dc as Graphics.Dc, walls as Walls, lights as Lights) as Void {
        var dx = x - walls.x;
        var dy = y - walls.y;
        var ahead = dx * walls.sin + dy * walls.cos;
        if (ahead < MAN_NEAREST) { return; }
        var scale = walls.focal / ahead;
        var middle = walls.middle + (dx * walls.cos - dy * walls.sin) * scale;
        var foot = walls.horizon + walls.eye * scale;
        // Which side of him the eye is on, from his front round by his left.
        var side = (facing - Math.atan2(-dx, -dy)) * MAN_VIEWS / TURN;
        var view = (Math.round(side).toNumber() % MAN_VIEWS + MAN_VIEWS) % MAN_VIEWS;
        var grow = scale * MAN_UNITS[move];
        var cut = MAN_CUTS[view * MAN_FRAMES.size() + move];
        var left = middle - grow * (MAN_FLOORS[move][0] - cut / 256);
        if (left > 2 * walls.middle || 2 * middle - left < 0) { return; }
        dc.setFill(MAN_SHADE);
        dc.fillEllipse(middle, foot, 0.13 * scale, 0.13 * scale * walls.eye / ahead);
        var from = picture(view, MAN_FIRSTS[move] + frame / MAN_TOGETHER);
        var wide = from.getWidth() / MAN_TOGETHER;
        var column = frame % MAN_TOGETHER * wide;
        mMatrix.setMatrix([grow, 0.0, left - grow * column, 0.0, grow, foot - grow * (MAN_FLOORS[move][1] - cut % 256)]);
        mLook[:bitmapX] = column;
        mLook[:bitmapWidth] = wide;
        mLook[:tintColor] = light(walls, lights);
        dc.drawBitmap2(0, 0, from, mLook);
    }

    private function light(walls as Walls, lights as Lights) as Number {
        var tint = walls.level.glows ? walls.level.glow(x, y) : UNLIT;
        if (walls.bright < 1) { tint = dimmed(tint, walls.bright); }
        if (lights.many > 0) { tint = lights.on(tint, x, y); }
        var out = 0;
        for (var shift = 16; shift >= 0; shift -= 8) {
            var least = MAN_LEAST >> shift & 255;
            out |= (least + (tint >> shift & 255) * (255 - least) / 255) << shift;
        }
        return out;
    }

    // A few frames at a time, as a whole move at once would hold up a frame.
    private function picture(view as Number, at as Number) as WatchUi.BitmapResource {
        var key = view * MAN_FILES + at;
        var i = mKeys.indexOf(key);
        var made;
        if (i >= 0) {
            made = mPictures[i];
            if (i == mKeys.size() - 1) { return made; }
            mPictures.remove(made);
            mKeys.remove(key);
        } else {
            if (mKeys.size() >= MAN_KEEPS) {
                mPictures = mPictures.slice(1, null);
                mKeys = mKeys.slice(1, null);
            }
            made = WatchUi.loadResource(manFrames(view)[at]) as WatchUi.BitmapResource;
        }
        mPictures.add(made);
        mKeys.add(key);
        return made;
    }
}
