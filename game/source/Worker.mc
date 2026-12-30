import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.WatchUi;

// As art/story.py has them.
enum { DOES_READY = 4, DOES_SLEEP, DOES_RISE }
const MAN_MOVES_MS = 125;
// When each frame of his waking starts. He stays on his elbow for a while.
const MAN_RISES_MS = [0, 250, 500, 1300, 1550, 1800] as Array<Number>;
const MAN_NEAREST = 0.25;
const MAN_LEAST = 0x5A5248;
const MAN_SHADE = 0x60000000;
// How far his shadow reaches from the middle, on his feet and on the floor. His pictures there are from lower down than the player's eyes, so that one is flat and higher up.
const MAN_SHADES = 0.13;
const MAN_LIES = 0.21;
const MAN_LIES_FLAT = 0.25;
// How many files stay loaded.
const MAN_KEEPS = 2;

// The mechanic, who is the player before the camera is in their eyes.
(:extendedCode)
class Worker {
    var x as Float;
    var y as Float;
    var facing as Float;
    var move as Number;
    var frame as Number = 0;
    private var mDoes as Array<Array<Numeric> >;
    private var mAt as Number = 0;
    private var mMs as Number = 0;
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
        move = mDoes[0][0] == DOES_READY ? MAN_READYS : MAN_WAKES;
        mLook = {:bitmapX => 0, :bitmapWidth => 0, :transform => mMatrix, :tintColor => 0xFFFFFF, :filterMode => Graphics.FILTER_MODE_BILINEAR};
    }

    function advance(step as Number, world as World) as Void {
        mMs += step;
        var does = mDoes[mAt];
        if (does[0] == DOES_SLEEP) {
            move = MAN_WAKES;
            frame = 0;
            if (mMs >= does[1]) {
                mAt++;
                mMs = 0;
            }
        } else if (does[0] == DOES_RISE) {
            // Then he stays as he is.
            move = MAN_WAKES;
            while (frame + 1 < MAN_RISES_MS.size() && mMs >= MAN_RISES_MS[frame + 1]) { frame++; }
        } else {
            move = MAN_READYS;
            frame = mMs / MAN_MOVES_MS;
            if (frame >= MAN_FRAMES[MAN_READYS]) { frame = MAN_FRAMES[MAN_READYS] - 1; }
        }
    }

    // For a tape: which of its pictures this is, as `picture` numbers them, or -1.
    function known(picture as Object) as Number {
        var at = (mPictures as Array).indexOf(picture);
        return at < 0 ? -1 : mKeys[at];
    }

    function keep() as Array {
        return [x, y, facing, move, frame, mAt, mMs];
    }

    function take(a as Array, world as World) as Void {
        x = a[0] as Float;
        y = a[1] as Float;
        facing = a[2] as Float;
        mAt = a[5] as Number;
        mMs = a[6] as Number;
        // An older save numbers his moves in another way.
        advance(0, world);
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
        var wide = MAN_SHADES * scale;
        if (move == MAN_WAKES) {
            wide = MAN_LIES * scale;
            dc.fillEllipse(middle, foot - wide * MAN_LIES_FLAT, wide, wide * MAN_LIES_FLAT);
        } else {
            dc.fillEllipse(middle, foot, wide, wide * walls.eye / ahead);
        }
        var from = picture(view, MAN_FIRSTS[move] + frame / MAN_TOGETHER);
        wide = from.getWidth() / MAN_TOGETHER;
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
            made = $.opened(manFrames(view)[at]);
        }
        mPictures.add(made);
        mKeys.add(key);
        return made;
    }
}
