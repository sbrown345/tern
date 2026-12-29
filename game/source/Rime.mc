import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.WatchUi;

// The frost's own pixels, of which each is several of the screen's.
const FROST_PIXELS = 233;
const WIPE_WIDE = 0.13;
const WIPE_STEP = 0.06;
const WIPE_ROWS = 20;
const ROW_TALL = 4;
const FROST_CELLS = 8;
// How much of the face has to show, and how long it then stays in view.
const WIPED_PART = 0.62;
const WREN_STAYS_MS = 3600;
const WREN_COMES_MS = 700;
// What START wipes, for whoever would rather not touch the screen: from where to where each time.
const STROKES = [[0.22, 0.30, 0.78, 0.36], [0.80, 0.48, 0.20, 0.52], [0.24, 0.68, 0.78, 0.66], [0.70, 0.20, 0.30, 0.80]] as Array<Array<Float> >;
const STROKE_MS = 480;

// Frost on a capsule's glass, close up, that a finger wipes off whoever sleeps behind it.
(:extendedCode)
class Rime {
    var ready as Boolean = false;
    var ms as Number = 0;
    // Since it was clear enough, or -1.
    var clearMs as Number = -1;
    private var mFace as WatchUi.BitmapResource?;
    private var mFrost as Graphics.BufferedBitmap;
    private var mOnto as Graphics.Dc;
    private var mSide as Number;
    private var mTurn as Graphics.AffineTransform = new Graphics.AffineTransform();
    private var mCells as Array<Boolean> = [] as Array<Boolean>;
    private var mWiped as Number = 0;
    private var mWas as Array<Float>?;
    // Where a finger went since the last frame, null for its lifting. Drag events come faster than a wipe of each would leave time to draw.
    private var mTouched as Array<Array<Float>?> = [] as Array<Array<Float>?>;
    private var mHeld as Boolean = false;
    private var mStroke as Number = 0;
    private var mStrokeMs as Number = -1;

    function initialize(side as Number) {
        mSide = side;
        var from = $.opened(Rez.Drawables.Frost);
        mFrost = $.buffer({:width => FROST_PIXELS, :height => FROST_PIXELS, :alphaBlending => Graphics.ALPHA_BLENDING_FULL});
        mOnto = mFrost.getDc();
        mOnto.drawBitmap(0, 0, from);
        for (var i = 0; i < FROST_CELLS * FROST_CELLS; i++) { mCells.add(false); }
    }

    function advance(step as Number) as Void {
        ms += step;
        if (clearMs >= 0) { clearMs += step; }
        for (var i = 0; i < mTouched.size(); i++) {
            var to = mTouched[i];
            if (to == null) {
                lift();
            } else {
                wipe(to[0], to[1]);
            }
        }
        mTouched = [] as Array<Array<Float>?>;
        if (mStrokeMs < 0) { return; }
        mStrokeMs += step;
        var part = mStrokeMs >= STROKE_MS ? 1.0 : mStrokeMs.toFloat() / STROKE_MS;
        var way = STROKES[mStroke % STROKES.size()];
        wipe(way[0] + (way[2] - way[0]) * part, way[1] + (way[3] - way[1]) * part);
        if (part < 1) { return; }
        mStrokeMs = -1;
        mStroke++;
        lift();
    }

    function gone() as Boolean {
        return clearMs > WREN_STAYS_MS;
    }

    // One stroke of a sleeve. Returns whether it began one.
    function stroke() as Boolean {
        if (mStrokeMs >= 0) { return false; }
        lift();
        mStrokeMs = 0;
        return true;
    }

    // A finger is there now, in parts of the screen, or lifts. Returns whether it has just landed.
    function touch(at as Array<Float>?) as Boolean {
        var many = mTouched.size();
        var landed = at != null && !mHeld;
        mHeld = at != null;
        if (at != null && many > 1 && mTouched[many - 1] != null && mTouched[many - 2] != null) {
            mTouched[many - 1] = at;
        } else {
            mTouched.add(at);
        }
        return landed;
    }

    private function wipe(x as Float, y as Float) as Void {
        var was = mWas;
        mWas = [x, y] as Array<Float>;
        if (was == null) { was = mWas; }
        var dx = x - was[0];
        var dy = y - was[1];
        var many = (Math.sqrt(dx * dx + dy * dy) / WIPE_STEP).toNumber() + 1;
        // A fill can't take alpha away, whatever its blend mode, but `clear` can.
        mOnto.setColor(Graphics.COLOR_TRANSPARENT, Graphics.COLOR_TRANSPARENT);
        for (var i = 1; i <= many; i++) {
            var acrossAt = (was[0] + dx * i / many) * FROST_PIXELS;
            var downAt = (was[1] + dy * i / many) * FROST_PIXELS;
            for (var row = 0; row < WIPE_ROWS; row++) {
                var up = (2 * row + 1.0) / WIPE_ROWS - 1;
                var half = WIPE_WIDE * FROST_PIXELS * Math.sqrt(1 - up * up).toFloat();
                mOnto.setClip(acrossAt - half, downAt + up * WIPE_WIDE * FROST_PIXELS, 2 * half, ROW_TALL);
                mOnto.clear();
            }
        }
        mOnto.clearClip();
        for (var i = 1; i <= many; i++) { uncover(was[0] + dx * i / many, was[1] + dy * i / many); }
    }

    private function lift() as Void {
        mWas = null;
    }

    // Only the middle counts, where the face is.
    private function uncover(x as Float, y as Float) as Void {
        for (var i = 1; i < FROST_CELLS - 1; i++) {
            for (var k = 1; k < FROST_CELLS - 1; k++) {
                var dx = (k + 0.5) / FROST_CELLS - x;
                var dy = (i + 0.5) / FROST_CELLS - y;
                if (mCells[i * FROST_CELLS + k] || dx * dx + dy * dy > WIPE_WIDE * WIPE_WIDE) { continue; }
                mCells[i * FROST_CELLS + k] = true;
                mWiped++;
            }
        }
        if (clearMs < 0 && mWiped > WIPED_PART * (FROST_CELLS - 2) * (FROST_CELLS - 2)) { clearMs = 0; }
    }

    function draw(dc as Graphics.Dc) as Void {
        // It comes a little nearer all the time.
        // Not opened together with the frost's own picture, as a level leaves no room for both.
        if (mFace == null) { mFace = $.opened(Rez.Drawables.Wren); }
        var face = mFace as WatchUi.BitmapResource;
        var grow = mSide * (1.0 + 0.05 * (1 - 1 / (1 + ms / 6000.0))) / face.getWidth();
        var off = (mSide - grow * face.getWidth()) / 2;
        mTurn.setMatrix([grow, 0.0, off, 0.0, grow, off]);
        dc.drawBitmap2(0, 0, face, {:transform => mTurn, :filterMode => Graphics.FILTER_MODE_BILINEAR});
        grow = mSide.toFloat() / FROST_PIXELS;
        mTurn.setMatrix([grow, 0.0, 0.0, 0.0, grow, 0.0]);
        dc.drawBitmap2(0, 0, mFrost, {:transform => mTurn, :filterMode => Graphics.FILTER_MODE_BILINEAR});
        var dark = ms < WREN_COMES_MS ? 255 - ms * 255 / WREN_COMES_MS : clearMs > WREN_STAYS_MS - WREN_COMES_MS ? (clearMs - WREN_STAYS_MS + WREN_COMES_MS) * 255 / WREN_COMES_MS : 0;
        if (dark <= 0) { return; }
        dc.setFill((dark > 255 ? 255 : dark) << 24);
        dc.fillRectangle(0, 0, mSide, mSide);
    }
}
