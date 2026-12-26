import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.WatchUi;

// What is nearer than this, or behind the player, is cut off.
const MESH_NEAR = 0.06;
// Marks a corner that is.
const BEHIND_X = -99999.0;
// From this far to one side, in squares times the focal length, such a corner is out of view on that side.
const MESH_BESIDE = 40.0;
enum { IS_AHEAD, IS_CUT, IS_ASIDE }
// Below this much light from the lamps, what glows has gone out too.
const GLOW_FROM = 0.6;
const GLOW_OUT = 0.3;

// A face that the lantern only grazes is as dark as one that faces it this many times farther off.
const GRAZED = 2.6;
// What it lights is large and pale, and shows from this much farther off than a wall does.
const LANTERN_NEARS = 0.33;
const SHINES_EVERY = 6;

const SLOW_MS = 85;
const SLOW_FRAMES = 3;
const UNSEEN_MS = 1500;

// A thing of flat faces, as an app's own tools bake it. They have worked out which faces show from each half square, and in what order.
class Mesh {
    // Upright lines that corners share. Of each: x, y, then its corners: where that is on the screen, and how high it stands.
    private var mPosts as Array<Array> = [] as Array<Array>;
    // The corners of each face, by number, and the very same pairs as in mPosts, so that moving a corner moves it in every face.
    private var mFaces as Array<Array<Number> >;
    private var mShapes as Array<Array<Graphics.Point2D> > = [] as Array<Array<Graphics.Point2D> >;
    private var mColours as Array<Number>;
    private var mGlows as Array<Number>;
    // The picture of a face, or null for one of a plain colour.
    private var mPictures as Array<Sticker?>;
    // Of each half square: which of mBooks it has, and which for the stand-in.
    private var mWhere as Dictionary<Number, Array<Number> > = {} as Dictionary<Number, Array<Number> >;
    // The corners of the ground it stands on: x and y of each.
    private var mGround as Array<Float>;
    private var mPlain as Boolean = false;
    private var mDrawnAt as Number = 0;
    private var mSlow as Number = 0;
    // Which faces, far to near, then of each part that has any, its number and the posts they stand on.
    private var mBooks as Array<Array<Array> >;
    // The view that mSpots is of.
    private var mSeen as Array<Numeric> = [0, 0, 0, 0, 0, 0] as Array<Numeric>;
    private var mSeenAt as Number = -1;
    // A bit for each part of which any corner is beside the player or behind.
    private var mPast as Number = 0;
    private var mSpots as Array<Graphics.Point2D> = [] as Array<Graphics.Point2D>;
    // Of each corner: x, y and z.
    private var mCorners as Array<Array<Float> >;
    private var mPainted as Array<Number?>;
    private var mTint as Number = -1;
    private var mGlowing as Boolean = true;
    // Of each of its parts: its middle, how far it reaches round that, and how high its foot is. Then the part of each face.
    private var mParts as Array<Array<Float> > = [] as Array<Array<Float> >;
    private var mPartOf as Array<Number> = [] as Array<Number>;
    // A bit for each part that is in view.
    private var mInView as Number = -1;
    private var mFrame as Number = 0;
    // What is drawn as pictures among its faces, whose colours are -2 and down.
    var pictured as Array<Impostor> = [] as Array<Impostor>;
    // If the player's lantern lights it: which way each face looks, and its middle.
    private var mLooks as Array<Array<Float> >?;
    // The picture that is bolted to a face, and the light on it.
    private var mBolted as Array<Sticker?> = [] as Array<Sticker?>;
    private var mTints as Array<Number> = [] as Array<Number>;
    // Each colour in each of the lantern's tints that it has been in.
    private var mRamps as Dictionary<Number, Array<Number?> > = {} as Dictionary<Number, Array<Number?> >;
    function initialize(from as Array, sheet as WatchUi.BitmapResource) {
        var stacks = from[0] as Array<Array<Numeric> >;
        mFaces = from[1] as Array<Array<Number> >;
        mColours = from[2] as Array<Number>;
        mGlows = from[3] as Array<Number>;
        mPictures = stickers(from[4] as Array<Array<Number>?>, sheet);
        var where = from[5] as Array<Number>;
        for (var i = 0; i < where.size(); i += 3) { mWhere[where[i]] = [where[i + 1], where[i + 2]] as Array<Number>; }
        mBooks = from[6] as Array<Array<Array> >;
        if (from.size() > 8) {
            mLooks = from[8] as Array<Array<Float> >;
            mParts = (from[9] as Array)[0] as Array<Array<Float> >;
            mPartOf = (from[9] as Array)[1] as Array<Number>;
            mBolted = stickers(from[10] as Array<Array<Number>?>, sheet);
            mTints = new Array<Number>[mFaces.size()];
        }
        var west = stacks[0][0] as Float;
        var south = stacks[0][1] as Float;
        var east = west;
        var north = south;
        for (var p = 1; p < stacks.size(); p++) {
            var x = stacks[p][0] as Float;
            var y = stacks[p][1] as Float;
            if (x < west) { west = x; } else if (x > east) { east = x; }
            if (y < south) { south = y; } else if (y > north) { north = y; }
        }
        mGround = [west, south, east, south, east, north, west, north] as Array<Float>;
        mCorners = new Array<Array<Float> >[from[7] as Number];
        mPainted = new Array<Number?>[mFaces.size()];
        for (var i = 0; i < mCorners.size(); i++) { mSpots.add([0.0, 0.0]); }
        for (var p = 0; p < stacks.size(); p++) {
            var stack = [stacks[p][0], stacks[p][1]] as Array;
            for (var k = 2; k < stacks[p].size(); k += 2) {
                var n = stacks[p][k] as Number;
                stack.add(mSpots[n]);
                stack.add(stacks[p][k + 1]);
                mCorners[n] = [stacks[p][0], stacks[p][1], stacks[p][k + 1] as Float] as Array<Float>;
            }
            mPosts.add(stack);
        }
        for (var i = 0; i < mFaces.size(); i++) {
            var shape = [] as Array<Graphics.Point2D>;
            for (var k = 0; k < mFaces[i].size(); k++) { shape.add(mSpots[mFaces[i][k]]); }
            mShapes.add(shape);
        }
    }

    // Faces with the same picture share it.
    private function stickers(places as Array<Array<Number>?>, sheet as WatchUi.BitmapResource) as Array<Sticker?> {
        var made = {} as Dictionary<Number, Sticker>;
        var out = new Array<Sticker?>[places.size()];
        for (var i = 0; i < out.size(); i++) {
            var place = places[i];
            if (place == null) { continue; }
            if (!made.hasKey(place[0])) { made[place[0]] = new Sticker(sheet, place, mColours[i]); }
            out[i] = made[place[0]];
        }
        return out;
    }

    function draw(dc as Graphics.Dc, walls as Walls, tint as Number) as Void {
        var here = mWhere[(walls.y * 2).toNumber() * 2 * LEVEL_WIDE + (walls.x * 2).toNumber()];
        if (here == null || !inView(walls)) { return; }
        choose();
        var at = here[mPlain ? 1 : 0];
        var glowing = walls.bright >= GLOW_FROM;
        var faces = mBooks[at][0] as Array<Number>;
        if (mLooks != null) {
            findParts(walls);
            shine(walls, faces);
        } else if (tint != mTint || glowing != mGlowing) {
            paint(tint, glowing);
        }
        var past = project(walls, at, mBooks[at]);
        var shapes = mShapes;
        var painted = mPainted;
        var inView = mInView;
        var wide = 2 * walls.middle;
        var free = true;
        var partOf = mPartOf;
        var bolts = mBolted.size() > 0;
        dc.setAntiAlias(true);
        for (var i = 0, last = faces.size(); i < last; i++) {
            var f = faces[i];
            if (inView != -1 && (inView >> partOf[f] & 1) == 0) { continue; }
            var colour = painted[f];
            if (colour == null) { colour = light(walls, f); }
            if (colour < -1) {
                free = pictured[-2 - colour].draw(dc, walls, free);
                continue;
            }
            if (colour < 0) {
                if (past == 0 || where(shapes[f] as Array<Array<Float> >, wide) == IS_AHEAD) { (mPictures[f] as Sticker).lay(dc, shapes[f] as Array<Array<Float> >, mTint); }
                continue;
            }
            if (past != 0 && (bolts ? past >> partOf[f] & 1 : 1) != 0) {
                var is = where(shapes[f] as Array<Array<Float> >, wide);
                if (is == IS_CUT) {
                    dc.setColor(colour, -1);
                    cut(dc, walls, mFaces[f]);
                }
                if (is != IS_AHEAD) { continue; }
            }
            var bolted = bolts ? mBolted[f] : null;
            if (bolted != null && bolted.replaces(dc, shapes[f] as Array<Array<Float> >, mTints[f], wide)) { continue; }
            dc.setColor(colour, -1);
            dc.fillPolygon(shapes[f]);
            if (bolted != null) { bolted.lay(dc, shapes[f] as Array<Array<Float> >, mTints[f]); }
        }
        dc.setAntiAlias(false);
    }

    private function inView(walls as Walls) as Boolean {
        var s = walls.sin;
        var c = walls.cos;
        var ground = mGround;
        var behind = 0;
        var left = 0;
        var right = 0;
        for (var i = 0; i < 8; i += 2) {
            var x = ground[i] - walls.x;
            var y = ground[i + 1] - walls.y;
            var edge = (x * s + y * c) * walls.middle;
            var aside = (x * c - y * s) * walls.focal;
            if (edge < 0) { behind++; }
            if (aside < -edge) { left++; }
            if (aside > edge) { right++; }
        }
        return behind < 4 && left < 4 && right < 4;
    }

    // Its stand-in from when frames are slow until it has been out of sight, so that it never changes back and forth.
    private function choose() as Void {
        var now = System.getTimer();
        var ms = now - mDrawnAt;
        mDrawnAt = now;
        if (ms > UNSEEN_MS) {
            mPlain = false;
            mSlow = 0;
        } else {
            mSlow = ms > SLOW_MS ? mSlow + 1 : 0;
            if (mSlow == SLOW_FRAMES) { mPlain = true; }
        }
    }

    // Puts the corners on the screen, unless they are there. Returns mPast.
    private function project(walls as Walls, at as Number, book as Array<Array>) as Number {
        var s = walls.sin;
        var c = walls.cos;
        var x = walls.x;
        var y = walls.y;
        var horizon = walls.horizon;
        var eye = walls.eye;
        var seen = mSeen;
        if (x == seen[0] && y == seen[1] && s == seen[2] && c == seen[3] && horizon == seen[4] && eye == seen[5] && at == mSeenAt) { return mPast; }
        mSeen = [x, y, s, c, horizon, eye] as Array<Numeric>;
        mSeenAt = at;
        var posts = mPosts;
        var px = x * s + y * c;
        var focal = walls.focal;
        var side = c * focal;
        var other = s * focal;
        var py = x * side - y * other;
        var middle = walls.middle;
        var past = 0;
        var inView = mInView;
        for (var n = book.size() - 1; n > 0; n--) {
            if ((inView >> (book[n][0] as Number) & 1) == 0) { continue; }
            var those = book[n][1] as Array<Number>;
            for (var i = those.size() - 1; i >= 0; i--) {
                var post = posts[those[i]];
                x = post[0] as Float;
                y = post[1] as Float;
                var away = x * s + y * c - px;
                x = x * side - y * other - py;
                if (away < MESH_NEAR) {
                    past |= 1 << (book[n][0] as Number);
                    for (var k = post.size() - 2; k > 1; k -= 2) {
                        var spot = post[k] as Array<Float>;
                        spot[0] = BEHIND_X;
                        spot[1] = x;
                    }
                    continue;
                }
                x = middle + x / away;
                y = focal / away;
                for (var k = post.size() - 1; k > 2; k -= 2) {
                    var spot = post[k - 1] as Array<Float>;
                    spot[0] = x;
                    spot[1] = horizon + (eye - (post[k] as Float)) * y;
                }
            }
        }
        mPast = past;
        return past;
    }

    private function away(walls as Walls, corner as Array<Float>) as Float {
        return (corner[0] - walls.x) * walls.sin + (corner[1] - walls.y) * walls.cos;
    }

    // Whether all of a face is in front of the player, or to one side of a view so wide, or neither. A corner behind has how far aside it is instead of its height.
    private function where(shape as Array<Array<Float> >, wide as Numeric) as Number {
        var behind = false;
        var left = true;
        var right = true;
        for (var i = shape.size() - 1; i >= 0; i--) {
            var x = shape[i][0];
            if (x == BEHIND_X) {
                behind = true;
                x = shape[i][1];
                if (x > -MESH_BESIDE) { left = false; }
                if (x < MESH_BESIDE) { right = false; }
            } else {
                if (x > 0) { left = false; }
                if (x < wide) { right = false; }
            }
        }
        return left || right ? IS_ASIDE : behind ? IS_CUT : IS_AHEAD;
    }

    // A face that goes past the player, as far as MESH_NEAR.
    private function cut(dc as Graphics.Dc, walls as Walls, those as Array<Number>) as Void {
        var shape = [] as Array<Graphics.Point2D>;
        var many = those.size();
        var scale = walls.focal / MESH_NEAR;
        for (var i = 0; i < many; i++) {
            var from = mCorners[those[i]];
            var to = mCorners[those[(i + 1) % many]];
            var a = away(walls, from);
            var b = away(walls, to);
            if (a >= MESH_NEAR) { shape.add(mSpots[those[i]]); }
            if ((a < MESH_NEAR) == (b < MESH_NEAR)) { continue; }
            var part = (MESH_NEAR - a) / (b - a);
            var x = from[0] + (to[0] - from[0]) * part - walls.x;
            var y = from[1] + (to[1] - from[1]) * part - walls.y;
            shape.add([walls.middle + (x * walls.cos - y * walls.sin) * scale, walls.horizon + (walls.eye - from[2] - (to[2] - from[2]) * part) * scale]);
        }
        if (shape.size() > 2) { dc.fillPolygon(shape); }
    }

    private function paint(tint as Number, glowing as Boolean) as Void {
        mTint = tint;
        mGlowing = glowing;
        for (var i = 0; i < mPainted.size(); i++) { mPainted[i] = mPictures[i] != null ? -1 : mGlows[i] == 0 ? tinted(mColours[i], tint) : glowing ? mColours[i] : dimmed(mColours[i], GLOW_OUT); }
    }

    private function findParts(walls as Walls) as Void {
        var s = walls.sin;
        var c = walls.cos;
        var steepest = walls.horizon / walls.focal;
        mInView = 0;
        for (var i = mParts.size() - 1; i >= 0; i--) {
            var part = mParts[i];
            var x = part[0] - walls.x;
            var y = part[1] - walls.y;
            var reach = part[2];
            var ahead = x * s + y * c;
            var aside = x * c - y * s;
            if (aside < 0) { aside = -aside; }
            // The sides of the view are 45 degrees out.
            if (ahead + reach > 0 && aside - ahead < reach * 1.42 && part[3] - walls.eye < (ahead + reach) * steepest) { mInView |= 1 << i; }
        }
    }

    // Only a part of them each frame, as the light hardly changes from one to the next.
    private function shine(walls as Walls, faces as Array<Number>) as Void {
        var inView = mInView;
        var partOf = mPartOf;
        mFrame = (mFrame + 1) % SHINES_EVERY;
        for (var i = mFrame, last = faces.size(); i < last; i += SHINES_EVERY) {
            if ((inView >> partOf[faces[i]] & 1) != 0) { light(walls, faces[i]); }
        }
    }

    // A face by how far it is from the eye, where the lantern is, and how squarely it faces that. Returns its colour.
    private function light(walls as Walls, f as Number) as Number {
        var colour = mColours[f];
        if (colour >= 0) {
            var lantern = walls.lantern as Lantern;
            var look = (mLooks as Array<Array<Float> >)[f];
            var x = walls.x - look[3];
            var y = walls.y - look[4];
            var z = walls.eye - look[5];
            var far = Math.sqrt(x * x + y * y + z * z);
            var step = (lantern.scale * LANTERN_NEARS * (GRAZED * far - (GRAZED - 1) * (x * look[0] + y * look[1] + z * look[2]))).toNumber();
            if (step > lantern.last) { step = lantern.last; }
            mTints[f] = lantern.tints[step];
            var ramp = mRamps[colour];
            if (ramp == null) {
                ramp = new Array<Number?>[lantern.last + 1];
                mRamps[colour] = ramp;
            }
            if (ramp[step] == null) { ramp[step] = tinted(colour, mTints[f]); }
            colour = ramp[step] as Number;
        }
        mPainted[f] = colour;
        return colour;
    }

    private function tinted(colour as Number, tint as Number) as Number {
        return (colour >> 16) * (tint >> 16) / 255 << 16 | (colour >> 8 & 255) * (tint >> 8 & 255) / 255 << 8 | (colour & 255) * (tint & 255) / 255;
    }
}
