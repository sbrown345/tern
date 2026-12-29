import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.WatchUi;

// In the order of GIANT in art/story.py.
enum { GIANT_ASLEEP, GIANT_GAZES, GIANT_GONE, GIANT_STALKS, GIANT_HUNTS }
// In the order of LIMBS in art/cast/roles.py, and what a level's file says of each.
enum { LIMB_SHIN, LIMB_THIGH, LIMB_FOOT, LIMB_ARM, LIMB_HULL }
enum { LIMB_MODEL, LIMB_JOINTS }
const LIMB_NEAREST = 0.14;
const LEGS = 4;
// Squared.
const FOOT_FROM_ABOVE = 2.0;

const HULL_UP = 3.4;
// From the hull's middle to where its legs go in: ahead, aside and down. Their feet stand farther out.
const HIP_AHEAD = 0.80;
const HIP_ASIDE = 0.98;
const HIP_DOWN = 0.34;
const FOOT_OUT = 1.22;
const ANKLE = 0.24;
const SHIN_LONG = 1.62;
const THIGH_LONG = 1.45;
// They are drawn this much stouter than they were photographed.
const STOUT = 1.2;
const HEAD_AHEAD = 1.62;
const HEAD_UP = 2.12;
const NECK_AHEAD = 1.12;
const HANGS = 0.42;
const CLAW_UP = 1.30;

// When the lamp in its head goes on, off, on, and so on, in ms from when it wakes. The last time it stays on.
const LAMP_FLICKERS = [0, 90, 260, 330, 700, 760, 1150] as Array<Number>;
// Its enamel is large and pale, and shows from this much farther off than a wall does.
const ENAMEL_NEARS = 0.33;
// The least light there is on it, so that it never just goes black. Then with its own lamp on.
const GIANT_GLOOM = [0x303A4C, 0x6A4434] as Array<Number>;

// In squares a second, and in radians.
const STALK_SPEED = 2.6;
const HUNT_SPEED = 1.9;
const GIANT_TURNS = 1.3;
const HEAD_TURNS = 2.6;
const STEP_MS = 400;
const STEP_HIGH = 0.42;
// How far a foot may be from where it should stand before it takes a step, on the way and at rest.
const STRAYS = 0.42;
const SETTLES = 0.12;
// How much farther than its place it steps, in seconds of its way.
const LEADS = 0.30;
// It keeps so far from the walls of its hall, and goes no nearer to the player.
const GIANT_ROOM = 1.55;
const COMES_TO = 0.35;
const HEARD_FROM = 7.0;
const FELT_FROM = 2.6;
const LEG_KEEPS = 0.46;
const TREADS_WITHIN = 0.45;
const TREAD_HURTS = 12;
const GIANT_SHADOW_REACH = 1.0;

// The claw: it rises over the player and follows them, stops, falls, lies there and goes back.
const CLAW_FROM = 1.7;
const CLAW_FOLLOWS_MS = 480;
const CLAW_FALLS_AT = 760;
const CLAW_LANDS_AT = 890;
const CLAW_LIFTS_AT = 1350;
const CLAW_DONE_AT = 1900;
const CLAW_RISES = 0.55;
const CLAW_LIES = 0.42;
const CLAW_WITHIN = 0.62;
const CLAW_HURTS = 16;
const CLAW_WAITS_MS = 1100;

// Its head is in view from this far, for each square that it hangs over the eye.
const WATCHED_FROM = 1.12;
const WATCHED_ASIDE = 0.80;
const BLINDS_ASIDE = 0.34;
const BLIND_MS = 2300;
const UNBLINDABLE_MS = 5200;

// The big machine of The Drain. It walks on four legs that are pictures from every side hung on joints that are really there, so each is seen from where the player stands and bends as it steps.
(:extendedCode)
class Giant {
    var state as Number = GIANT_ASLEEP;
    var x as Float;
    var y as Float;
    // Which way its hull points, clockwise from north.
    var way as Float;
    var head as Impostor;
    var claw as Impostor;
    var blindFor as Number = 0;
    private var mSeesFor as Number = 0;
    private var mAwake as Number = -1;
    private var mStrike as Number = -1;
    private var mWaits as Number = 0;
    private var mAimX as Float = 0.0;
    private var mAimY as Float = 0.0;
    private var mSpeedX as Float = 0.0;
    private var mSpeedY as Float = 0.0;
    // Of each foot: x, y, how high, and where its step began and ends.
    private var mFeet as Array<Array<Float> > = [] as Array<Array<Float> >;
    // Which two feet are in the air, one across from the other, or -1, and for how long.
    private var mPair as Number = -1;
    private var mStepMs as Number = 0;
    private var mBox as Array<Float>;
    private var mLimbs as Array<Array>;
    // Of each limb's pictures: how it is drawn, and where in its sheet the lower joint is. Filling one in for every limb would take the watch longer than drawing it.
    private var mLooks as Array<Array<Strip> > = [] as Array<Array<Strip> >;
    private var mJoints as Array<Array<Float> > = [] as Array<Array<Float> >;
    private var mLongs as Array<Float> = [] as Array<Float>;
    private var mUnits as Array<Float> = [] as Array<Float>;
    private var mRounds as Array<Float> = [] as Array<Float>;
    private var mViews as Array<Number> = [] as Array<Number>;
    private var mTints as Dictionary<Number, Number> = {} as Dictionary<Number, Number>;
    private var mSheets as Array<Graphics.BufferedBitmap> = [] as Array<Graphics.BufferedBitmap>;
    private var mHullDue as Boolean = false;
    private var mFree as Boolean = true;
    private var mMatrix as Graphics.AffineTransform = new Graphics.AffineTransform();

    // `from` is its place, its way in degrees and its limbs.
    function initialize(from as Array, shaft as Array<Number>) {
        x = from[0] as Float;
        y = from[1] as Float;
        way = Math.toRadians(from[2] as Number).toFloat();
        mLimbs = from[3] as Array<Array>;
        mBox = [shaft[0] + GIANT_ROOM, shaft[1] + GIANT_ROOM, shaft[2] - GIANT_ROOM, shaft[3] - GIANT_ROOM] as Array<Float>;
        for (var i = 0; i < mLimbs.size(); i++) {
            var model = mLimbs[i][LIMB_MODEL] as Number;
            var cells = WatchUi.loadResource(modelCells()[model]) as Array<Numeric>;
            var looks = [] as Array<Strip>;
            var joints = [] as Array<Float>;
            for (var k = 0; k < cells.size(); k += 6) {
                looks.add({:bitmapX => cells[k] as Number, :bitmapY => cells[k + 1] as Number, :bitmapWidth => cells[k + 2] as Number, :bitmapHeight => cells[k + 3] as Number, :transform => mMatrix, :tintColor => 0xFFFFFF, :filterMode => Graphics.FILTER_MODE_BILINEAR});
                joints.add(cells[k + 4] as Float);
                joints.add(cells[k + 5] as Float);
            }
            mLooks.add(looks);
            mJoints.add(joints);
            mLongs.add(mLimbs[i][LIMB_JOINTS] as Float);
            mUnits.add(MODELS[model][0] * (i == LIMB_ARM || i == LIMB_HULL ? 1.0 : STOUT));
            mRounds.add(MODELS[model][1]);
            mViews.add(MODELS[model][3].toNumber());
        }
        head = new Impostor(WatchUi.loadResource(aroundData()[AROUND_HEAD]) as Array, aroundPictures(AROUND_HEAD), [x, y, HEAD_UP, way] as Array<Float>);
        claw = new Impostor(WatchUi.loadResource(aroundData()[AROUND_CLAW]) as Array, aroundPictures(AROUND_CLAW), [x, y, CLAW_UP, way] as Array<Float>);
        stand(x, y);
    }

    // Puts it somewhere at once.
    private function stand(toX as Float, toY as Float) as Void {
        x = toX;
        y = toY;
        mSpeedX = 0.0;
        mSpeedY = 0.0;
        mPair = -1;
        mStrike = -1;
        mFeet = [] as Array<Array<Float> >;
        for (var i = 0; i < LEGS; i++) {
            var at = home(i);
            mFeet.add([at[0], at[1], 0.0, at[0], at[1], at[0], at[1]] as Array<Float>);
        }
        hang();
    }

    // For a saved game. A claw that is on its way down starts again.
    function keep() as Array {
        return [state, x, y, way, blindFor, mAwake, mStrike >= 0 ? CLAW_WAITS_MS : mWaits, mFeet, head.facing, head.light];
    }

    function take(a as Array, world as World) as Void {
        state = a[0] as Number;
        way = a[3] as Float;
        stand(a[1] as Float, a[2] as Float);
        blindFor = a[4] as Number;
        mAwake = a[5] as Number;
        mWaits = a[6] as Number;
        mFeet = a[7] as Array<Array<Float> >;
        for (var i = 0; i < LEGS; i++) { mFeet[i][2] = 0.0; }
        head.facing = a[8] as Float;
        head.light = a[9] as Number;
    }

    // It stays where it is unless it is given a place.
    function turnTo(next as Number, toX as Float, toY as Float) as Void {
        if (mAwake < 0) { mAwake = 0; }
        if (next > GIANT_GONE) {
            if (toX > 0) { stand(toX, toY); }
            mWaits = CLAW_WAITS_MS;
        }
        state = next;
    }

    // Where a foot belongs.
    private function home(i as Number) as Array<Float> {
        var s = Math.sin(way).toFloat();
        var c = Math.cos(way).toFloat();
        var ahead = i < 2 ? FOOT_OUT : -FOOT_OUT;
        var aside = i % 2 == 0 ? -FOOT_OUT : FOOT_OUT;
        return [x + ahead * s + aside * c, y + ahead * c - aside * s] as Array<Float>;
    }

    // The head and the claw go where the hull does.
    private function hang() as Void {
        var s = Math.sin(way).toFloat();
        var c = Math.cos(way).toFloat();
        head.x = x + HEAD_AHEAD * s;
        head.y = y + HEAD_AHEAD * c;
        if (mStrike >= 0) { return; }
        claw.x = x - mSpeedX * 0.12;
        claw.y = y - mSpeedY * 0.12;
        claw.z = CLAW_UP;
        claw.facing = way;
    }

    private function turned(from as Float, to as Float, most as Float) as Float {
        var by = to - from;
        while (by > Math.PI) { by -= TURN; }
        while (by < -Math.PI) { by += TURN; }
        return (from + (by > most ? most : by < -most ? -most : by)).toFloat();
    }

    // Whether the player has its lamp in view.
    function watched(world as World) as Boolean {
        var dx = head.x - world.x;
        var dy = head.y - world.y;
        var s = Math.sin(world.heading).toFloat();
        var c = Math.cos(world.heading).toFloat();
        var ahead = dx * s + dy * c;
        return ahead > (HEAD_UP - EYE) * WATCHED_FROM && (dx * c - dy * s).abs() < WATCHED_ASIDE * ahead && world.level.clear(world.x, world.y, EYE, head.x, head.y, EYE, world.doors);
    }

    function advance(step as Number, world as World) as Void {
        if (state == GIANT_GONE) { return; }
        if (mAwake >= 0) {
            mAwake += step;
            var n = 0;
            while (n < LAMP_FLICKERS.size() && mAwake >= LAMP_FLICKERS[n]) { n++; }
            head.light = n % 2;
        }
        mSeesFor -= step;
        if (blindFor > 0) {
            blindFor -= step;
            head.light = blindFor > 0 ? 0 : 1;
            if (blindFor <= 0) { mAwake = 0; }
        }
        claw.light = mStrike >= 0 ? head.light : 0;
        if (state == GIANT_ASLEEP) { return; }
        keepOff(world);
        var watches = watched(world);
        if (state == GIANT_GAZES) {
            if (!watches) { head.facing = Math.atan2(world.x - head.x, world.y - head.y).toFloat(); }
            return;
        }
        if (watches && state == GIANT_STALKS) { return; }
        var t = step / 1000.0;
        if (blindFor <= 0) { head.facing = turned(head.facing, Math.atan2(world.x - head.x, world.y - head.y).toFloat(), HEAD_TURNS * t); }
        go(t, world);
        walk(step, world);
        strike(step, world);
        hang();
    }

    private function go(t as Float, world as World) as Void {
        var toX = world.x < mBox[0] ? mBox[0] : world.x > mBox[2] ? mBox[2] : world.x;
        var toY = world.y < mBox[1] ? mBox[1] : world.y > mBox[3] ? mBox[3] : world.y;
        var dx = toX - x;
        var dy = toY - y;
        var far = Math.sqrt(dx * dx + dy * dy).toFloat();
        var speed = blindFor > 0 || mStrike >= 0 || far < COMES_TO ? 0.0 : state == GIANT_STALKS ? STALK_SPEED : HUNT_SPEED;
        var ease = 3 * t > 1 ? 1.0 : 3 * t;
        mSpeedX += (speed == 0 ? -mSpeedX : speed * dx / far - mSpeedX) * ease;
        mSpeedY += (speed == 0 ? -mSpeedY : speed * dy / far - mSpeedY) * ease;
        x += mSpeedX * t;
        y += mSpeedY * t;
        if (speed > 0) { way = turned(way, Math.atan2(dx, dy).toFloat(), GIANT_TURNS * t); }
    }

    // Two feet at a time, one across from the other.
    private function walk(step as Number, world as World) as Void {
        if (mPair < 0) {
            var most = mSpeedX.abs() + mSpeedY.abs() > 0.3 ? STRAYS : SETTLES;
            for (var i = 0; i < LEGS; i++) {
                var at = home(i);
                var foot = mFeet[i];
                var off = (at[0] - foot[0]).abs() + (at[1] - foot[1]).abs();
                if (off > most) {
                    most = off;
                    mPair = i == 0 || i == 3 ? 0 : 1;
                }
            }
            if (mPair < 0) { return; }
            mStepMs = 0;
            for (var i = mPair; i < LEGS - mPair; i += 3 - 2 * mPair) {
                var foot = mFeet[i];
                foot[3] = foot[0];
                foot[4] = foot[1];
            }
        }
        mStepMs += step;
        var part = mStepMs >= STEP_MS ? 1.0 : mStepMs / STEP_MS.toFloat();
        var smooth = part * part * (3 - 2 * part);
        for (var i = mPair; i < LEGS - mPair; i += 3 - 2 * mPair) {
            var foot = mFeet[i];
            var at = home(i);
            foot[0] = foot[3] + (at[0] + mSpeedX * LEADS - foot[3]) * smooth;
            foot[1] = foot[4] + (at[1] + mSpeedY * LEADS - foot[4]) * smooth;
            // Up slowly, and down hard.
            foot[2] = STEP_HIGH * 6.75 * part * part * (1 - part);
            if (part >= 1) { land(foot, world); }
        }
        if (part >= 1) { mPair = -1; }
    }

    private function land(foot as Array<Float>, world as World) as Void {
        foot[2] = 0.0;
        var dx = world.x - foot[0];
        var dy = world.y - foot[1];
        var far = Math.sqrt(dx * dx + dy * dy).toFloat();
        if (far < HEARD_FROM) { world.sound(CUE_STOMP); }
        if (far < FELT_FROM) { world.shook = true; }
        if (far < TREADS_WITHIN) { world.hurt(TREAD_HURTS, foot[0], foot[1]); }
    }

    // The player can't stand where a leg does.
    private function keepOff(world as World) as Void {
        for (var i = 0; i < LEGS; i++) {
            var foot = mFeet[i];
            var dx = world.x - foot[0];
            var dy = world.y - foot[1];
            if (foot[2] > 0.15 || dx.abs() > LEG_KEEPS || dy.abs() > LEG_KEEPS) { continue; }
            var far = Math.sqrt(dx * dx + dy * dy).toFloat();
            if (far >= LEG_KEEPS || far < 0.01) { continue; }
            var toX = foot[0] + dx / far * LEG_KEEPS;
            var toY = foot[1] + dy / far * LEG_KEEPS;
            var side = dx < 0 ? -RADIUS : RADIUS;
            if (world.floorAt(toX + side, world.y - RADIUS) && world.floorAt(toX + side, world.y + RADIUS)) { world.x = toX; }
            side = dy < 0 ? -RADIUS : RADIUS;
            if (world.floorAt(world.x - RADIUS, toY + side) && world.floorAt(world.x + RADIUS, toY + side)) { world.y = toY; }
        }
    }

    private function strike(step as Number, world as World) as Void {
        if (mStrike < 0) {
            mWaits -= step;
            var dx = world.x - x;
            var dy = world.y - y;
            if (mWaits > 0 || blindFor > 0 || world.staged || dx * dx + dy * dy > CLAW_FROM * CLAW_FROM || !world.level.inShaft(world.y.toNumber() * LEVEL_WIDE + world.x.toNumber())) { return; }
            mStrike = 0;
            world.sound(CUE_SERVO);
        }
        var was = mStrike;
        mStrike += step;
        if (was < CLAW_FOLLOWS_MS) {
            mAimX = world.x;
            mAimY = world.y;
        }
        if (mStrike < CLAW_FALLS_AT) {
            var part = mStrike / CLAW_FALLS_AT.toFloat();
            claw.x += (mAimX - claw.x) * part;
            claw.y += (mAimY - claw.y) * part;
            claw.z = CLAW_UP + CLAW_RISES * part;
        } else if (mStrike < CLAW_LANDS_AT) {
            var part = (mStrike - CLAW_FALLS_AT) / (CLAW_LANDS_AT - CLAW_FALLS_AT).toFloat();
            claw.x = mAimX;
            claw.y = mAimY;
            claw.z = CLAW_UP + CLAW_RISES + (CLAW_LIES - CLAW_UP - CLAW_RISES) * part * part;
        } else if (was < CLAW_LANDS_AT) {
            claw.x = mAimX;
            claw.y = mAimY;
            claw.z = CLAW_LIES;
            world.sound(CUE_STOMP);
            world.shook = true;
            var dx = world.x - mAimX;
            var dy = world.y - mAimY;
            if (dx * dx + dy * dy < CLAW_WITHIN * CLAW_WITHIN) { world.hurt(CLAW_HURTS, mAimX, mAimY); }
        } else if (mStrike >= CLAW_DONE_AT) {
            mStrike = -1;
            mWaits = CLAW_WAITS_MS;
        } else if (mStrike > CLAW_LIFTS_AT) {
            var part = (mStrike - CLAW_LIFTS_AT) / (CLAW_DONE_AT - CLAW_LIFTS_AT).toFloat();
            claw.x = mAimX + (x - mAimX) * part;
            claw.y = mAimY + (y - mAimY) * part;
            claw.z = CLAW_LIES + (CLAW_UP - CLAW_LIES) * part;
        }
    }

    // A shot goes out from the player. Returns whether it put out the lamp.
    function blinded(world as World) as Boolean {
        if (state < GIANT_STALKS || mSeesFor > 0 || !watched(world)) { return false; }
        var dx = head.x - world.x;
        var dy = head.y - world.y;
        if ((dx * Math.cos(world.heading) - dy * Math.sin(world.heading)).abs() > BLINDS_ASIDE) { return false; }
        blindFor = BLIND_MS;
        mSeesFor = UNBLINDABLE_MS;
        if (mStrike >= 0 && mStrike < CLAW_LIFTS_AT) { mStrike = CLAW_LIFTS_AT; }
        world.sound(CUE_PAIN);
        return true;
    }

    // Where what it is made of stands, for its order among the walls: its feet, its head and its claw. Called once before each picture.
    function places() as Array<Array<Float> > {
        if (state == GIANT_GONE) { return [] as Array<Array<Float> >; }
        mHullDue = true;
        mFree = true;
        return [mFeet[0], mFeet[1], mFeet[2], mFeet[3], [head.x, head.y, head.z] as Array<Float>, [claw.x, claw.y, claw.z] as Array<Float>] as Array<Array<Float> >;
    }

    function show(dc as Graphics.Dc, walls as Walls, i as Number) as Void {
        if (walls.flip < 0) { return; }
        // Over all the rest, and so before it.
        if (mHullDue) {
            mHullDue = false;
            // The kit lets go of them while the app is covered, and makes new ones.
            mSheets = [] as Array<Graphics.BufferedBitmap>;
            for (var k = 0; k < mLimbs.size(); k++) { mSheets.add(walls.kit.models[mLimbs[k][LIMB_MODEL] as Number] as Graphics.BufferedBitmap); }
            hull(dc, walls);
        }
        if (i < LEGS) {
            leg(dc, walls, i);
            return;
        }
        if (i == LEGS) {
            var color = tint(walls, head.x, head.y, head.z);
            arm(dc, walls, head.x, head.y, HEAD_UP + HANGS, x + NECK_AHEAD * Math.sin(way).toFloat(), y + NECK_AHEAD * Math.cos(way).toFloat(), HULL_UP - 0.06, color);
            mFree = head.draw(dc, walls, mFree, color);
        } else {
            var color = tint(walls, claw.x, claw.y, claw.z);
            arm(dc, walls, claw.x, claw.y, claw.z + HANGS, x, y, HULL_UP - 0.5, color);
            mFree = claw.draw(dc, walls, mFree, color);
        }
    }

    // How much of the torch, and of its own lamp, falls on it somewhere.
    private function tint(walls as Walls, atX as Float, atY as Float, atZ as Float) as Number {
        var lantern = walls.lantern as Lantern;
        atX -= walls.x;
        atY -= walls.y;
        atZ -= walls.eye;
        var step = (Math.sqrt(atX * atX + atY * atY + atZ * atZ) * lantern.scale * ENAMEL_NEARS).toNumber();
        if (step > lantern.last) { step = lantern.last; }
        var key = step << 1 | head.light;
        var known = mTints[key];
        if (known != null) { return known; }
        var least = GIANT_GLOOM[head.light];
        var full = lantern.tints[step];
        var out = 0;
        for (var shift = 16; shift >= 0; shift -= 8) {
            var dim = least >> shift & 255;
            out |= (dim + (full >> shift & 255) * (255 - dim) / 255) << shift;
        }
        mTints[key] = out;
        return out;
    }

    private function leg(dc as Graphics.Dc, walls as Walls, i as Number) as Void {
        var s = Math.sin(way).toFloat();
        var c = Math.cos(way).toFloat();
        var ahead = i < 2 ? HIP_AHEAD : -HIP_AHEAD;
        var aside = i % 2 == 0 ? -HIP_ASIDE : HIP_ASIDE;
        var outX = ahead * s + aside * c;
        var outY = ahead * c - aside * s;
        var hipX = x + outX;
        var hipY = y + outY;
        var hipZ = HULL_UP - HIP_DOWN;
        var foot = mFeet[i];
        var footX = foot[0];
        var footY = foot[1];
        var footZ = foot[2] + ANKLE;
        // The knee is out from the line between them, as far as its bones reach.
        var dx = hipX - footX;
        var dy = hipY - footY;
        var dz = hipZ - footZ;
        var far = dx * dx + dy * dy + dz * dz;
        var along = (far + SHIN_LONG * SHIN_LONG - THIGH_LONG * THIGH_LONG) / (2 * far);
        var bent = SHIN_LONG * SHIN_LONG - along * along * far;
        bent = bent > 0 ? Math.sqrt(bent).toFloat() / Math.sqrt(outX * outX + outY * outY).toFloat() : 0.0;
        var kneeX = footX + dx * along + outX * bent;
        var kneeY = footY + dy * along + outY * bent;
        var kneeZ = footZ + dz * along;
        // Each joint is put on the screen once.
        var sin = walls.sin;
        var cos = walls.cos;
        var focal = walls.focal;
        var horizon = walls.horizon;
        var middle = walls.middle;
        var eye = walls.eye;
        dx = footX - walls.x;
        dy = footY - walls.y;
        ahead = dx * sin + dy * cos;
        aside = dx * cos - dy * sin;
        if (aside > ahead + 1.6 || -aside > ahead + 1.6) { return; }
        var color = tint(walls, footX, footY, eye);
        var at = side(LIMB_SHIN, walls, ahead, aside, Math.atan2(outX, outY).toFloat());
        dx = kneeX - walls.x;
        dy = kneeY - walls.y;
        var aheadKnee = dx * sin + dy * cos;
        if (aheadKnee < LIMB_NEAREST) { return; }
        var scale = focal / aheadKnee;
        kneeX = middle + (dx * cos - dy * sin) * scale;
        kneeY = horizon + (eye - kneeZ) * scale;
        dx = hipX - walls.x;
        dy = hipY - walls.y;
        var aheadHip = dx * sin + dy * cos;
        if (aheadHip > LIMB_NEAREST && kneeY > 0) {
            scale = focal / aheadHip;
            bone(dc, LIMB_THIGH, at, kneeX, kneeY, middle + (dx * cos - dy * sin) * scale, horizon + (eye - hipZ) * scale, (aheadKnee + aheadHip) / 2, focal, color);
        }
        if (ahead < LIMB_NEAREST) { return; }
        scale = focal / ahead;
        footX = middle + aside * scale;
        var grow = scale * mUnits[LIMB_FOOT];
        // It has half as many sides. From above, once the eye looks down at it by more than halfway between the two rows.
        put(dc, LIMB_FOOT, (at < 0 ? -at : at + 1) / 2 + (ahead * ahead + aside * aside < FOOT_FROM_ABOVE ? mViews[LIMB_FOOT] : 0), footX, horizon + (eye - foot[2]) * scale, at < 0 ? -grow : grow, 0.0, 0.0, grow, color);
        bone(dc, LIMB_SHIN, at, footX, horizon + (eye - footZ) * scale, kneeX, kneeY, (ahead + aheadKnee) / 2, focal, color);
    }

    // Which picture of a limb whose front is turned a way shows from the eye, or, less one and below 0, that mirrored.
    private function side(which as Number, walls as Walls, ahead as Float, aside as Float, facing as Float) as Number {
        var s = Math.sin(facing).toFloat();
        var c = Math.cos(facing).toFloat();
        var frontX = s * walls.cos - c * walls.sin;
        var frontZ = s * walls.sin + c * walls.cos;
        var across = frontX * ahead - frontZ * aside;
        var at = (Math.atan2(across < 0 ? -across : across, -frontX * aside - frontZ * ahead) * mRounds[which] + 0.5).toNumber();
        if (at >= mViews[which]) { at = mViews[which] - 1; }
        return across > 0 ? -1 - at : at;
    }

    // From its lower joint to its upper one, wherever they are on the screen. `at` is as `side` tells it.
    private function bone(dc as Graphics.Dc, which as Number, at as Number, lowX as Float, lowY as Float, highX as Float, highY as Float, ahead as Float, focal as Float, color as Number) as Void {
        var long = mLongs[which];
        var downX = (lowX - highX) / long;
        var downY = (lowY - highY) / long;
        var grow = focal / ahead * mUnits[which] / Math.sqrt(downX * downX + downY * downY).toFloat();
        if (at < 0) {
            at = -1 - at;
            grow = -grow;
        }
        put(dc, which, at, lowX, lowY, downY * grow, -downX * grow, downX, downY, color);
    }

    // What the head or the claw hangs by, from its foot to where it comes out of the hull.
    private function arm(dc as Graphics.Dc, walls as Walls, ax as Float, ay as Float, az as Float, bx as Float, by as Float, bz as Float, color as Number) as Void {
        ax -= walls.x;
        ay -= walls.y;
        bx -= walls.x;
        by -= walls.y;
        var s = walls.sin;
        var c = walls.cos;
        var aheadA = ax * s + ay * c;
        var aheadB = bx * s + by * c;
        if (aheadA < LIMB_NEAREST || aheadB < LIMB_NEAREST) { return; }
        var focal = walls.focal;
        var lowY = walls.horizon + (walls.eye - az) * focal / aheadA;
        if (lowY < 0) { return; }
        bone(dc, LIMB_ARM, 0, walls.middle + (ax * c - ay * s) * focal / aheadA, lowY, walls.middle + (bx * c - by * s) * focal / aheadB, walls.horizon + (walls.eye - bz) * focal / aheadB, (aheadA + aheadB) / 2, focal, color);
    }

    private function hull(dc as Graphics.Dc, walls as Walls) as Void {
        var dx = x - walls.x;
        var dy = y - walls.y;
        var ahead = dx * walls.sin + dy * walls.cos;
        if (ahead < 0.8) { return; }
        var aside = dx * walls.cos - dy * walls.sin;
        var up = HULL_UP - walls.eye;
        var scale = walls.focal / ahead;
        if (aside.abs() > ahead + 1.6 || walls.horizon - (up - 1.0) * scale < 0) { return; }
        var at = side(LIMB_HULL, walls, ahead, aside, way);
        var mirror = at < 0;
        if (mirror) { at = -1 - at; }
        var steep = up / Math.sqrt(dx * dx + dy * dy).toFloat();
        // The tangents of what is halfway between its rows.
        at += steep < 0.51 ? 0 : steep < 0.90 ? mViews[LIMB_HULL] : 2 * mViews[LIMB_HULL];
        var grow = scale * mUnits[LIMB_HULL];
        // What is high over a level view is stretched away from its middle.
        put(dc, LIMB_HULL, at, walls.middle + aside * scale, walls.horizon - up * scale, mirror ? -grow : grow, 0.0, 0.0, grow * Math.sqrt(1 + steep * steep).toFloat(), tint(walls, x, y, HULL_UP));
    }

    // One of a limb's pictures, with its lower joint at a place on the screen, and how far a step across it and one down it go.
    private function put(dc as Graphics.Dc, which as Number, at as Number, toX as Float, toY as Float, acrossX as Float, acrossY as Float, downX as Float, downY as Float, color as Number) as Void {
        var look = mLooks[which][at];
        look[:tintColor] = color;
        var u = mJoints[which][at + at];
        var v = mJoints[which][at + at + 1];
        mMatrix.setMatrix([acrossX, downX, toX - acrossX * u - downX * v, acrossY, downY, toY - acrossY * u - downY * v]);
        dc.drawBitmap2(0, 0, mSheets[which], look);
    }
}
