import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

// In the order of KEEPER in art/story.py, then what it does by itself.
enum { KEEPER_HANGS, KEEPER_SEEKS, KEEPER_GAZES, KEEPER_YIELDS, KEEPER_REARS, KEEPER_FALLS, KEEPER_LIES, KEEPER_BLIND }
// Of its shutter, as the pictures of its head come: open, half shut and shut.
enum { SHUTTER_OPEN, SHUTTER_HALF, SHUTTER_SHUT }

// The cosines halfway between the angles that art/cast/great_sheets.py has its pictures from.
const HEAD_VIEWS = [0.9986, 0.9877, 0.9659, 0.9336, 0.8870, 0.8192, 0.7314, 0.6225, 0.4848, 0.3090, 0.1045, -0.1219, -0.3746, -0.6428, -0.8660, -0.9848] as Array<Float>;
const SHUTTER_VIEWS = [0.9945, 0.9511, 0.8526, 0.6756, 0.4226] as Array<Float>;
const SHUTTER_FROM = 17;
const NECK_VIEWS = [0.9816, 0.8480, 0.6428, 0.4067, 0.1392] as Array<Float>;

const NECK_PIECES = 9;
// How long one is in its picture, and how much of that shows past the next one.
const PIECE_LONG = 0.44;
const NECK_THICK = 1.25;
// The rail that it hangs from goes round the core, this far from its middle and this high.
const CORE_HALF = 1.0;
const RAIL_OUT = 1.62;
const RAIL_UP = 3.40;
const HEAD_BACK = 0.74;
const LENS_AHEAD = 0.42;
// How far from its head's middle that hides a piece of the neck behind it, seen from the front.
const HEAD_HIDES = 0.55;
const PART_NEAREST = 0.22;

// In squares, squares a second and ms.
const HEAD_OFF = 2.15;
const HEAD_LEAST = 2.35;
const SEEKS_UP = 1.75;
const SPOT_SPEED = 2.3;
const SPOT_WANDERS = 1.5;
const CATCHES_WITHIN = 0.85;
const CATCHES_MS = 700;
const GRACE_MS = 900;
const REARS_MS = 800;
const REARS_FOLLOWS_MS = 520;
const FALLS_MS = 170;
const LIES_MS = 1900;
const BLINDED_MS = 8000;
const HEAD_LIES_UP = 0.78;
const SLAM_WITHIN = 0.95;
const SLAM_HURTS = 30;
const FLINCHES_MS = 260;
const SHOT_WITHIN = 0.80;
const KEEPER_LEAST = 0x50463C;
const RAYS_NEAREST = 0.6;
const RAYS_FROM = 0.62;
const RAYS_TO = 0.80;
const RAYS_GLOW = 0x30FFC878;
const RAYS_ANGRY = 0x38FF5030;
const LENS_GLOW = 0xC89048;
const LENS_ANGRY = 0xE03018;

// What looks after the station: a lamp as wide as a door is high, on a neck that hangs from a rail round the Reactor's core. Head and neck are pictures by their angle to the eye, turned as each lies, so that both can bend and point anywhere.
(:extendedCode)
class Keeper {
    var state as Number = KEEPER_HANGS;
    var x as Float;
    var y as Float;
    var z as Float = 1.2;
    // Where its light falls.
    var spotX as Float;
    var spotY as Float;
    private var mMiddleX as Float;
    private var mMiddleY as Float;
    private var mHead as Number;
    private var mNeck as Number;
    private var mFor as Number = 0;
    private var mAge as Number = 0;
    private var mCaught as Number = 0;
    private var mFlinch as Number = 0;
    private var mAimX as Float = 0.0;
    private var mAimY as Float = 0.0;
    // Which way it points.
    private var mWayX as Float = 0.0;
    private var mWayY as Float = -0.6;
    private var mWayZ as Float = -0.8;
    // Which way from the core it hangs on its rail.
    private var mOutX as Float = 0.0;
    private var mOutY as Float = -1.0;
    private var mShutter as Number = SHUTTER_SHUT;
    // Of each piece of its neck: x, y, z, and the way on.
    private var mPieces as Array<Array<Float> > = [] as Array<Array<Float> >;
    private var mLong as Float = 1.0;
    private var mTint as Number = 0;
    private var mUnlit as Boolean = true;
    private var mMatrix as Graphics.AffineTransform = new Graphics.AffineTransform();
    private var mLook as Strip;
    // Its head on the screen: where, how large, and how far off.
    private var mDisc as Array<Float> = [0.0, 0.0, 0.0, 0.0] as Array<Float>;

    // `from` is the core's middle and the numbers of its two models.
    function initialize(from as Array) {
        mMiddleX = from[0] as Float;
        mMiddleY = from[1] as Float;
        mHead = from[2] as Number;
        mNeck = from[3] as Number;
        x = mMiddleX;
        y = mMiddleY - HEAD_LEAST;
        spotX = x;
        spotY = y - 1.0;
        mLook = {:bitmapX => 0, :bitmapY => 0, :bitmapWidth => 0, :bitmapHeight => 0, :transform => mMatrix, :tintColor => 0xFFFFFF, :filterMode => Graphics.FILTER_MODE_BILINEAR};
        for (var i = 0; i < NECK_PIECES; i++) { mPieces.add([0.0, 0.0, 0.0, 0.0, 0.0, 1.0] as Array<Float>); }
        bend();
    }

    function turnTo(next as Number) as Void {
        state = next;
        mFor = 0;
        // It takes a moment before it can strike again.
        mCaught = -GRACE_MS;
    }

    function keep() as Array {
        return [state, x, y, z, spotX, spotY, mFor, mAge, mCaught, mAimX, mAimY, mWayX, mWayY, mWayZ, mOutX, mOutY, mShutter];
    }

    function take(a as Array, world as World) as Void {
        state = a[0] as Number;
        x = a[1] as Float;
        y = a[2] as Float;
        z = a[3] as Float;
        spotX = a[4] as Float;
        spotY = a[5] as Float;
        mFor = a[6] as Number;
        mAge = a[7] as Number;
        mCaught = a[8] as Number;
        mAimX = a[9] as Float;
        mAimY = a[10] as Float;
        mWayX = a[11] as Float;
        mWayY = a[12] as Float;
        mWayZ = a[13] as Float;
        mOutX = a[14] as Float;
        mOutY = a[15] as Float;
        mShutter = a[16] as Number;
        bend();
    }

    // Whether it has shut its eye.
    function blind() as Boolean {
        return state == KEEPER_BLIND;
    }

    function angry() as Boolean {
        return state == KEEPER_REARS || state == KEEPER_FALLS;
    }

    // Whether it throws light on the floor.
    function shines() as Boolean {
        return mShutter == SHUTTER_OPEN && state != KEEPER_LIES && state != KEEPER_HANGS && state != KEEPER_YIELDS;
    }

    private function sees(world as World) as Boolean {
        return !world.level.isLow(world.x, world.y) && world.level.clear(world.x, world.y, EYE, x, y, EYE, world.doors);
    }

    function advance(step as Number, world as World) as Void {
        mFor += step;
        mAge += step;
        mFlinch -= step;
        var t = step / 1000.0;
        if (state == KEEPER_SEEKS) {
            seek(step, t, world);
        } else if (state == KEEPER_REARS) {
            if (mFor < REARS_FOLLOWS_MS) {
                mAimX = world.x;
                mAimY = world.y;
            }
            spotX = mAimX;
            spotY = mAimY;
            var out = out(mAimX, mAimY, HEAD_OFF + 0.7);
            go(mMiddleX + mOutX * out, mMiddleY + mOutY * out, 2.55, mAimX, mAimY, 0.2, 5.5 * t);
            if (mFor >= REARS_MS) { turnTo(KEEPER_FALLS); }
        } else if (state == KEEPER_FALLS) {
            slam(step, world);
        } else if (state == KEEPER_LIES) {
            go(x, y, HEAD_LIES_UP + 0.03 * Math.sin(mAge / 60.0).toFloat(), mAimX, mAimY, -0.4, 4 * t);
            if (mFor >= LIES_MS) { turnTo(KEEPER_SEEKS); }
        } else if (state == KEEPER_BLIND) {
            var sway = Math.sin(mAge / 420.0).toFloat() * 0.35;
            go(mMiddleX + mOutX * HEAD_LEAST - mOutY * sway, mMiddleY + mOutY * HEAD_LEAST + mOutX * sway, 1.45, x + mOutX * 0.5, y + mOutY * 0.5, 0.0, 2.2 * t);
            if (mFor >= BLINDED_MS) { turnTo(KEEPER_SEEKS); }
        } else if (state == KEEPER_GAZES) {
            // Eye to eye with the player.
            spotX = world.x;
            spotY = world.y;
            var out = out(world.x, world.y, 1.75);
            go(mMiddleX + mOutX * out, mMiddleY + mOutY * out, 1.02, world.x, world.y, EYE, 1.6 * t);
        } else if (state == KEEPER_YIELDS) {
            // Aside from the lever, on the core's south, and it looks at that first.
            out(mMiddleX + 3.0, mMiddleY - 0.8, 0.0);
            var lever = mFor % 5200 < 2400;
            go(mMiddleX + 2.9, mMiddleY - 1.5, 1.5, lever ? mMiddleX : world.x, lever ? mMiddleY - 1.0 : world.y, lever ? 0.8 : EYE, 1.5 * t);
        } else {
            go(mMiddleX + mOutX * HEAD_LEAST, mMiddleY + mOutY * HEAD_LEAST, 1.0 + 0.04 * Math.sin(mAge / 900.0).toFloat(), x + mOutX * 0.6, y + mOutY * 0.6, 0.0, 2 * t);
        }
        var want = state == KEEPER_BLIND || state == KEEPER_HANGS ? SHUTTER_SHUT : mFlinch > 0 || state == KEEPER_LIES && mFor / 90 % 3 == 1 ? SHUTTER_HALF : SHUTTER_OPEN;
        mShutter += want > mShutter ? 1 : want < mShutter ? -1 : 0;
        bend();
    }

    // Turns it on its rail to a place, and says how far out its head goes to stay `off` from there.
    private function out(toX as Float, toY as Float, off as Float) as Float {
        var dx = toX - mMiddleX;
        var dy = toY - mMiddleY;
        var far = Math.sqrt(dx * dx + dy * dy).toFloat();
        if (far > 0.1) {
            mOutX += (dx / far - mOutX) * 0.14;
            mOutY += (dy / far - mOutY) * 0.14;
            // Straight across the core it would get stuck.
            if (mOutX * dx + mOutY * dy < -0.9 * far) { mOutX += 0.1 * mOutY; }
            var long = Math.sqrt(mOutX * mOutX + mOutY * mOutY).toFloat();
            mOutX /= long;
            mOutY /= long;
        }
        return far - off < HEAD_LEAST ? HEAD_LEAST : far - off;
    }

    // A part of the way to a place, and to looking at another.
    private function go(toX as Float, toY as Float, toZ as Float, atX as Float, atY as Float, atZ as Float, part as Float) as Void {
        if (part > 1) { part = 1.0; }
        x += (toX - x) * part;
        y += (toY - y) * part;
        z += (toZ - z) * part;
        var dx = atX - x;
        var dy = atY - y;
        var dz = atZ - z;
        var far = Math.sqrt(dx * dx + dy * dy + dz * dz).toFloat();
        if (far < 0.05) { return; }
        part = part * 1.6 > 1 ? 1.0 : part * 1.6;
        mWayX += (dx / far - mWayX) * part;
        mWayY += (dy / far - mWayY) * part;
        mWayZ += (dz / far - mWayZ) * part;
        far = Math.sqrt(mWayX * mWayX + mWayY * mWayY + mWayZ * mWayZ).toFloat();
        if (far < 0.05) { return; }
        mWayX /= far;
        mWayY /= far;
        mWayZ /= far;
    }

    private function seek(step as Number, t as Float, world as World) as Void {
        var found = sees(world);
        var toX = world.x;
        var toY = world.y;
        var by = SPOT_SPEED * t;
        if (!found) {
            // Round the hall, where the player might come out.
            var a = mAge / 1700.0;
            toX = mMiddleX + 4.2 * Math.sin(a).toFloat();
            toY = mMiddleY + 3.6 * Math.cos(a).toFloat();
            by = SPOT_WANDERS * t;
        }
        var dx = toX - spotX;
        var dy = toY - spotY;
        var far = Math.sqrt(dx * dx + dy * dy).toFloat();
        if (far > by) {
            spotX += dx / far * by;
            spotY += dy / far * by;
        }
        var out = out(spotX, spotY, HEAD_OFF);
        go(mMiddleX + mOutX * out, mMiddleY + mOutY * out, SEEKS_UP + 0.12 * Math.sin(mAge / 700.0).toFloat(), spotX, spotY, 0.3, 2.6 * t);
        if (mCaught < 0 || found && far < CATCHES_WITHIN) {
            mCaught += step;
        } else {
            mCaught = mCaught > step ? mCaught - step : 0;
        }
        if (mCaught < CATCHES_MS || world.staged) { return; }
        turnTo(KEEPER_REARS);
        world.sound(CUE_SERVO);
    }

    private function slam(step as Number, world as World) as Void {
        var part = mFor >= FALLS_MS ? 1.0 : step.toFloat() / (FALLS_MS - mFor + step);
        var toX = mAimX - mOutX * 0.45;
        var toY = mAimY - mOutY * 0.45;
        x += (toX - x) * part;
        y += (toY - y) * part;
        z += (HEAD_LIES_UP - z) * part;
        if (mFor < FALLS_MS) { return; }
        turnTo(KEEPER_LIES);
        world.sound(CUE_STOMP);
        world.shook = true;
        var dx = world.x - mAimX;
        var dy = world.y - mAimY;
        if (!world.level.isLow(world.x, world.y) && dx * dx + dy * dy < SLAM_WITHIN * SLAM_WITHIN) { world.hurt(SLAM_HURTS, x, y); }
    }

    // A shot goes out from the player. Returns whether it hit its head.
    function struck(world as World) as Boolean {
        if (state == KEEPER_HANGS || state == KEEPER_YIELDS) { return false; }
        var dx = x - world.x;
        var dy = y - world.y;
        var s = Math.sin(world.heading).toFloat();
        var c = Math.cos(world.heading).toFloat();
        if (dx * s + dy * c < 0 || (dx * c - dy * s).abs() > SHOT_WITHIN || !world.level.clear(world.x, world.y, EYE, x, y, EYE, world.doors)) { return false; }
        world.sound(CUE_PAIN);
        if (state == KEEPER_LIES) {
            turnTo(KEEPER_BLIND);
            world.say("Its eye is shut");
        } else if (state != KEEPER_BLIND) {
            mFlinch = FLINCHES_MS;
            world.say("Wait till it's down");
        }
        return true;
    }

    // Hangs the pieces of its neck on a curve that comes down from the rail and goes into the back of its head.
    private function bend() as Void {
        var ax = mMiddleX + mOutX * RAIL_OUT;
        var ay = mMiddleY + mOutY * RAIL_OUT;
        var dx = x - mWayX * HEAD_BACK;
        var dy = y - mWayY * HEAD_BACK;
        var dz = z - mWayZ * HEAD_BACK;
        var pull = 0.45 + 0.28 * ((dx - ax).abs() + (dy - ay).abs());
        var bx = ax + mOutX * 0.25;
        var by = ay + mOutY * 0.25;
        var bz = RAIL_UP - 0.75 * pull;
        var cx = dx - mWayX * pull;
        var cy = dy - mWayY * pull;
        var cz = dz - mWayZ * pull;
        var long = 0.0;
        for (var i = 0; i < NECK_PIECES; i++) {
            var t = (i + 0.5) / NECK_PIECES;
            var u = 1 - t;
            var a = u * u * u;
            var b = 3 * u * u * t;
            var c = 3 * u * t * t;
            var d = t * t * t;
            var it = mPieces[i];
            it[0] = a * ax + b * bx + c * cx + d * dx;
            it[1] = a * ay + b * by + c * cy + d * dy;
            it[2] = a * RAIL_UP + b * bz + c * cz + d * dz;
            a = u * u;
            b = 2 * u * t;
            c = t * t;
            var wayX = a * (bx - ax) + b * (cx - bx) + c * (dx - cx);
            var wayY = a * (by - ay) + b * (cy - by) + c * (dy - cy);
            var wayZ = a * (bz - RAIL_UP) + b * (cz - bz) + c * (dz - cz);
            var far = Math.sqrt(wayX * wayX + wayY * wayY + wayZ * wayZ).toFloat() + 0.001;
            it[3] = wayX / far;
            it[4] = wayY / far;
            it[5] = wayZ / far;
            long += 3 * far;
        }
        mLong = long / NECK_PIECES / NECK_PIECES / PIECE_LONG;
    }

    function places() as Array<Array<Float> > {
        mUnlit = true;
        var out = [] as Array<Array<Float> >;
        for (var i = 0; i < NECK_PIECES; i++) { out.add(round(mPieces[i][0], mPieces[i][1], mPieces[i][2])); }
        out.add(round(x, y, z));
        return out;
    }

    private function round(atX as Float, atY as Float, atZ as Float) as Array<Float> {
        return [atX, atY, atZ, mMiddleX - CORE_HALF, mMiddleY - CORE_HALF, mMiddleX + CORE_HALF, mMiddleY + CORE_HALF] as Array<Float>;
    }

    function show(dc as Graphics.Dc, walls as Walls, lights as Lights, i as Number) as Void {
        if (walls.flip < 0) { return; }
        if (mUnlit) {
            mUnlit = false;
            light(walls, lights);
            cover(walls);
        }
        if (i < NECK_PIECES) {
            var it = mPieces[i];
            piece(dc, walls, mNeck, 0, NECK_VIEWS, it[0], it[1], it[2], it[3], it[4], it[5], NECK_THICK, NECK_THICK * mLong);
            return;
        }
        var open = mShutter == SHUTTER_OPEN;
        if (shines()) { beam(dc, walls); }
        var faces = piece(dc, walls, mHead, open ? 0 : SHUTTER_FROM + (mShutter - 1) * (SHUTTER_VIEWS.size() + 1), open ? HEAD_VIEWS : SHUTTER_VIEWS, x, y, z, mWayX, mWayY, mWayZ, 1.0, 1.0);
        if (mShutter == SHUTTER_SHUT || faces < 0.15) { return; }
        var dx = x + mWayX * LENS_AHEAD - walls.x;
        var dy = y + mWayY * LENS_AHEAD - walls.y;
        var ahead = dx * walls.sin + dy * walls.cos;
        if (ahead < PART_NEAREST) { return; }
        var scale = walls.focal / ahead;
        lights.gleam(dc, walls.middle + (dx * walls.cos - dy * walls.sin) * scale, walls.horizon + (walls.eye - z - mWayZ * LENS_AHEAD) * scale, (open ? 3.6 : 2.0) * faces * scale, angry() ? LENS_ANGRY : LENS_GLOW);
    }

    // What of its light the dust in the air shows, from its lens to the floor.
    private function beam(dc as Graphics.Dc, walls as Walls) as Void {
        var fromX = x + mWayX * LENS_AHEAD - walls.x;
        var fromY = y + mWayY * LENS_AHEAD - walls.y;
        var fromZ = z + mWayZ * LENS_AHEAD;
        var ahead = fromX * walls.sin + fromY * walls.cos;
        var aside = fromX * walls.cos - fromY * walls.sin;
        fromX = spotX - walls.x;
        fromY = spotY - walls.y;
        var aheadTo = fromX * walls.sin + fromY * walls.cos;
        var asideTo = fromX * walls.cos - fromY * walls.sin;
        // Who stands in it sees only the lamp.
        if (ahead < RAYS_NEAREST || aheadTo < RAYS_NEAREST) { return; }
        var scale = walls.focal / ahead;
        var scaleTo = walls.focal / aheadTo;
        var x0 = walls.middle + aside * scale;
        var y0 = walls.horizon + (walls.eye - fromZ) * scale;
        var x1 = walls.middle + asideTo * scaleTo;
        var y1 = walls.horizon + walls.eye * scaleTo;
        var dx = x1 - x0;
        var dy = y1 - y0;
        var long = Math.sqrt(dx * dx + dy * dy).toFloat();
        if (long < scale) { return; }
        dx /= long;
        dy /= long;
        dc.setFill(angry() ? RAYS_ANGRY : RAYS_GLOW);
        for (var n = 2; n <= 3; n++) {
            var a = RAYS_FROM * scale * n / 3;
            var b = RAYS_TO * scaleTo * n / 3;
            dc.fillPolygon([[x0 - dy * a, y0 + dx * a], [x1 - dy * b, y1 + dx * b], [x1 - dy * 0.75 * b + dx * 0.26 * b, y1 + dx * 0.75 * b + dy * 0.26 * b], [x1 + dx * b * 0.4, y1 + dy * b * 0.4], [x1 + dy * 0.75 * b + dx * 0.26 * b, y1 - dx * 0.75 * b + dy * 0.26 * b], [x1 + dy * b, y1 - dx * b], [x0 + dy * a, y0 - dx * a]]);
        }
    }

    private function cover(walls as Walls) as Void {
        var dx = x - walls.x;
        var dy = y - walls.y;
        var ahead = dx * walls.sin + dy * walls.cos;
        if (ahead < PART_NEAREST) {
            mDisc[2] = 0.0;
            return;
        }
        var scale = walls.focal / ahead;
        var far = Math.sqrt(dx * dx + dy * dy).toFloat();
        mDisc = [walls.middle + (dx * walls.cos - dy * walls.sin) * scale, walls.horizon + (walls.eye - z) * scale, HEAD_HIDES * scale * -(dx * mWayX + dy * mWayY) / far, ahead] as Array<Float>;
    }

    private function light(walls as Walls, lights as Lights) as Void {
        var tint = walls.level.glows ? walls.level.glow(x, y) : UNLIT;
        if (lights.many > 0) { tint = lights.on(tint, x, y); }
        var out = 0;
        for (var shift = 16; shift >= 0; shift -= 8) {
            var least = KEEPER_LEAST >> shift & 255;
            out |= (least + (tint >> shift & 255) * (255 - least) / 255) << shift;
        }
        mTint = out;
    }

    // Something that is alike all round its axis, by the picture for the angle at which that is seen, turned as it lies on the screen. Returns the cosine of the angle.
    private function piece(dc as Graphics.Dc, walls as Walls, model as Number, from as Number, turns as Array<Float>, atX as Float, atY as Float, atZ as Float, wayX as Float, wayY as Float, wayZ as Float, thick as Float, long as Float) as Float {
        var sin = walls.sin;
        var cos = walls.cos;
        atX -= walls.x;
        atY -= walls.y;
        atZ -= walls.eye;
        var ahead = atX * sin + atY * cos;
        if (ahead < PART_NEAREST) { return 0.0; }
        var scale = walls.focal / ahead;
        var aside = atX * cos - atY * sin;
        var toX = walls.middle + aside * scale;
        var toY = walls.horizon - atZ * scale;
        if (toY < -scale || toX < -scale || toX > 2 * walls.middle + scale) { return 0.0; }
        if (model == mNeck) {
            var disc = mDisc;
            if (ahead > disc[3] && disc[2] > 0 && (toX - disc[0]) * (toX - disc[0]) + (toY - disc[1]) * (toY - disc[1]) < disc[2] * disc[2]) { return 0.0; }
        }
        var far = Math.sqrt(atX * atX + atY * atY + atZ * atZ).toFloat();
        var faces = -(atX * wayX + atY * wayY + atZ * wayZ) / far;
        // A piece of the neck is the same from both ends.
        if (model == mNeck && faces < 0) {
            faces = -faces;
            wayX = -wayX;
            wayY = -wayY;
            wayZ = -wayZ;
        }
        // The part of its way that goes across the view.
        var by = faces / far;
        wayX += atX * by;
        wayY += atY * by;
        wayZ += atZ * by;
        var deeper = wayX * sin + wayY * cos;
        var downX = wayX * cos - wayY * sin - deeper * aside / ahead;
        var downY = -wayZ + deeper * atZ / ahead;
        var size = Math.sqrt(downX * downX + downY * downY).toFloat();
        if (size < 0.02) {
            downX = 0.0;
            downY = 1.0;
        } else {
            downX /= size;
            downY /= size;
        }
        var at = 0;
        while (at < turns.size() && faces < turns[at]) { at++; }
        at = 6 * (from + at);
        var cells = walls.kit.cells[model] as Array<Numeric>;
        var grow = scale * MODELS[model][0];
        // Seen from its end, it is no longer than it is thick.
        long = grow * (thick + (long - thick) * (1 - faces.abs()));
        thick *= grow;
        var u = cells[at + 4] as Float;
        var v = cells[at + 5] as Float;
        var look = mLook;
        look[:bitmapX] = cells[at] as Number;
        look[:bitmapY] = cells[at + 1] as Number;
        look[:bitmapWidth] = cells[at + 2] as Number;
        look[:bitmapHeight] = cells[at + 3] as Number;
        look[:tintColor] = mTint;
        mMatrix.setMatrix([downY * thick, downX * long, toX - downY * thick * u - downX * long * v, -downX * thick, downY * long, toY + downX * thick * u - downY * long * v]);
        dc.drawBitmap2(0, 0, walls.kit.models[model] as Graphics.BufferedBitmap, look);
        return faces;
    }
}
