import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.WatchUi;

// When each part of the film begins.
const FINALE_LID_MS = 7600;
const FINALE_WINDOW_MS = 8800;
const FINALE_THROWN_MS = 10600;
const FINALE_TURNS_MS = 24000;
const FINALE_SHIP_MS = 25000;
const FINALE_LIT_MS = 28500;
const FINALE_LAMPS_MS = 37500;
const FINALE_FROST_MS = 44500;
const FINALE_WORDS_MS = 48500;
const FINALE_DARK_MS = 53000;
const FINALE_ENDS_MS = 54600;
const FADES_MS = 900;
const LID_MS = 500.0;
const SHAKES_MS = 2200.0;
const SHAKES_BY = 11;
const TERN_POSE_MS = 440.0;
const SHIP_POSE_MS = 540.0;
const SHIP_LIT_MS = 4500;
const TURN_MS = 3200.0;
// How far the view turns from Tern to the ship, across and up, of the view.
const TURNS_ACROSS = 0.29;
const TURNS_UP = 0.15;
const SHIP_DOWN = 0.05;
const GREEN_EACH_MS = 480;
// How much later than the one before it the last sleeper's lamp turns.
const LAST_WAITS_MS = 900;
const FROST_MS = 6000.0;
const PUSH_BY = 0.22;
const SKY_STARS = 46;
const SKY_PLANET_DOWN = 0.60;
// For the log: when each part begins, and what it is.
const FINALE_PARTS = [[0, "capsule"], [FINALE_WINDOW_MS, "window"], [FINALE_THROWN_MS, "away"], [FINALE_TURNS_MS, "turn"], [FINALE_LIT_MS, "ship"], [FINALE_LAMPS_MS, "lamps"], [FINALE_FROST_MS, "frost"]] as Array<[Number, String]>;
const TERN_LAMP = 0xFFA030;
const SHIP_LAMP = 0xDCEBFF;
const SHIP_BEACON = 0xFF5030;
// What is heard or said, and when.
const FINALE_CUES = [[FINALE_LID_MS, CUE_DOOR], [FINALE_WINDOW_MS + 500, CUE_LOCKED], [FINALE_THROWN_MS, CUE_BOOM]] as Array<Array<Number> >;
const FINALE_LINES = [[900, SAY_OWNNAME], [14500, SAY_ALLPOWER], [32500, SAY_STOPPING], [FINALE_WORDS_MS, SAY_GOODNIGHT]] as Array<Array<Number> >;

// The end, as the player sees it from their own capsule: Tern falls away, the Petrel comes, and the sleepers' lamps turn green.
(:extendedCode)
class Finale {
    var ms as Number = 0;
    // The line that is said, or -1, and for how much longer.
    var line as Number = -1;
    var lineFor as Number = 0;
    private var mSide as Number;
    private var mCue as Number = 0;
    private var mSays as Number = 0;
    private var mReel as Reel?;
    // Of each pose of Tern, then of the ship: its picture's left and top in the view that was filmed, how many of its pixels one of that view's gets, then where each lamp is. The ship's middle comes last.
    private var mTern as Array<Array<Float> >;
    private var mShip as Array<Array<Float> >;
    // Of each size: how far across and down each star is.
    private var mStars as Array<Array<Float> > = [[], [], []] as Array<Array<Float> >;
    private var mOwn as WatchUi.BitmapResource?;
    private var mOwnBytes as Number = 0;
    private var mOpened as Boolean = false;
    private var mMatrix as Graphics.AffineTransform = new Graphics.AffineTransform();
    private var mLook as { :transform as Graphics.AffineTransform, :tintColor as Graphics.ColorType, :filterMode as Graphics.FilterMode };

    function initialize(side as Number) {
        mSide = side;
        var poses = WatchUi.loadResource(Rez.JsonData.FarPoses) as Array<Array<Array<Float> > >;
        mTern = poses[0];
        mShip = poses[1];
        mLook = {:transform => mMatrix, :tintColor => 0xFFFFFF, :filterMode => Graphics.FILTER_MODE_BILINEAR};
        mReel = new Reel();
        var seed = 23;
        for (var i = 0; i < SKY_STARS; i++) {
            for (var way = 0; way < 2; way++) {
                seed = (seed * 1103 + 12345) & 0xFFFF;
                mStars[i % 3].add((seed * (way == 0 ? 1.5 : 1.25) / 0x10000) * side);
            }
        }
    }

    function over() as Boolean {
        return ms >= FINALE_ENDS_MS;
    }

    function end() as Void {
        ms = FINALE_ENDS_MS;
        lineFor = 0;
        shut();
        mReel = null;
    }

    // How many pictures it does without, as there was no room for them.
    function lost() as Number {
        return mReel == null ? 0 : (mReel as Reel).lost;
    }

    function held() as Number {
        return mReel == null ? 0 : (mReel as Reel).bytesHeld;
    }

    // Before the first frame that shows any of it, once the level's own pictures are gone.
    private function open() as Void {
        mOpened = true;
        try {
            var own = $.opened(Rez.Drawables.FarOwn);
            mOwnBytes = 2 * own.getWidth() * own.getHeight();
            mOwn = own;
        } catch (e instanceof Graphics.OutOfGraphicsMemoryException) {}
    }

    private function shut() as Void {
        mOwn = null;
        mOwnBytes = 0;
    }

    // How many of the sleepers' lamps have turned, or -1 before they show.
    function turned() as Number {
        if (ms < FINALE_LAMPS_MS) { return -1; }
        var since = ms - FINALE_LAMPS_MS - GREEN_EACH_MS;
        var last = HULL_LAMPS - 1;
        return since >= last * GREEN_EACH_MS + LAST_WAITS_MS ? HULL_LAMPS : since >= last * GREEN_EACH_MS ? last : since / GREEN_EACH_MS;
    }

    // How dark all of it is, of 255.
    function dark() as Number {
        return ms < FADES_MS ? 255 - ms * 255 / FADES_MS : ms > FINALE_DARK_MS ? (ms - FINALE_DARK_MS) * 255 / FADES_MS : 0;
    }

    function advance(step as Number, sound as Sound?) as Void {
        ms += step;
        if (over()) {
            end();
            return;
        }
        if (lineFor > 0) { lineFor -= step; }
        var cue = CUE_NONE;
        if (mCue < FINALE_CUES.size() && ms >= FINALE_CUES[mCue][0]) {
            cue = FINALE_CUES[mCue][1];
            mCue++;
        }
        if (sound != null) { sound.step(cue); }
        if (mSays < FINALE_LINES.size() && ms >= FINALE_LINES[mSays][0]) {
            line = FINALE_LINES[mSays][1];
            lineFor = SPOKEN_MS[line];
            mSays++;
            if (sound != null) { sound.speak(spokenLines()[line], SPOKEN_MS[line]); }
            // The words take long enough to draw for one frame.
            return;
        }
        if (!mOpened) { open(); } else { (mReel as Reel).step(ms < FINALE_WINDOW_MS, mOwnBytes); }
    }

    function draw(dc as Graphics.Dc) as Void {
        dc.setColor(0x000000, 0x000000);
        dc.clear();
        if (ms < FINALE_WINDOW_MS) {
            capsule(dc);
            return;
        }
        shut();
        if (mReel == null) { return; }
        var reel = mReel as Reel;
        var since = ms - FINALE_THROWN_MS;
        var shake = since < 0 || since > SHAKES_MS ? 0.0 : (1 - since / SHAKES_MS) * SHAKES_BY;
        var jolt = shake * Math.sin(since * 0.071).toFloat();
        var turn = part(FINALE_TURNS_MS, TURN_MS);
        turn = turn * turn * (3 - 2 * turn);
        var x = jolt - turn * TURNS_ACROSS * mSide;
        var y = shake * Math.sin(since * 0.053).toFloat() - turn * TURNS_UP * mSide;
        sky(dc, x, y);
        // It starts slowly, and then keeps on.
        var at = since < 0 ? 0.0 : since / TERN_POSE_MS;
        at = at * at / (at + 1.2);
        var spot = pose(dc, mTern, REEL_TERN, at, 3, x, y, 255);
        // The Keeper's lamp shrinks less than all else, and never goes out.
        glow(dc, spot[0], spot[1], 5 + 26.0 / (1 + at * 0.28), TERN_LAMP);
        if (ms > FINALE_SHIP_MS) { ship(dc, jolt + (1 - turn) * TURNS_ACROSS * mSide * 1.4, SHIP_DOWN * mSide + (1 - turn) * TURNS_UP * mSide); }
        // The window shakes the other way.
        var port = reel.picture(REEL_PORT);
        if (port != null) { dc.drawBitmap((mSide - port.getWidth()) / 2 - jolt / 3, 0, port); }
        var opens = part(FINALE_WINDOW_MS, LID_MS);
        if (opens < 1) { lids(dc, opens); }
        var cold = part(FINALE_FROST_MS, FROST_MS);
        if (cold > 0) { lay(dc, reel.picture(REEL_TERN + mTern.size() + mShip.size()), 2.1 - 1.1 * cold, 0.0, 0.0, 0xFFFFFF); }
    }

    private function part(from as Number, lasts as Float) as Float {
        var p = (ms - from) / lasts;
        return p < 0 ? 0.0 : p > 1 ? 1.0 : p;
    }

    // The player's own, nearer and nearer, until its lid shuts over them.
    private function capsule(dc as Graphics.Dc) as Void {
        var near = ms / FINALE_LID_MS.toFloat();
        lay(dc, mOwn, 1.0 + PUSH_BY * near * near, 0.0, 0.0, 0xFFFFFF);
        var closed = part(FINALE_LID_MS, LID_MS);
        if (closed > 0) { lids(dc, 1 - closed); }
        if (closed >= 1) { shut(); }
    }

    private function lids(dc as Graphics.Dc, open as Float) as Void {
        var tall = mSide / 2 * (1 - open);
        dc.setColor(0x000000, 0x000000);
        dc.fillRectangle(0, 0, mSide, tall);
        dc.fillRectangle(0, mSide - tall, mSide, tall + 1);
    }

    // A picture as wide as the view, `grow` times that, about its middle.
    private function lay(dc as Graphics.Dc, picture as WatchUi.BitmapResource or Graphics.BufferedBitmap or Null, grow as Float, x as Float, y as Float, tint as Number) as Void {
        if (picture == null) { return; }
        var by = mSide * grow / picture.getWidth();
        var off = mSide * (1 - grow) / 2;
        mMatrix.setMatrix([by, 0.0, off + x, 0.0, by, off + y]);
        mLook[:tintColor] = tint;
        dc.drawBitmap2(0, 0, picture, mLook);
    }

    private function sky(dc as Graphics.Dc, x as Float, y as Float) as Void {
        for (var kind = 0; kind < mStars.size(); kind++) {
            var stars = mStars[kind];
            var size = 1 + kind;
            dc.setColor(STAR_COLOURS[kind], Graphics.COLOR_TRANSPARENT);
            for (var i = 0; i < stars.size(); i += 2) {
                var across = stars[i] + x;
                var down = stars[i + 1] + y;
                if (across > -size && across < mSide && down > -size && down < mSide) { dc.fillRectangle(across, down, size, size); }
            }
        }
        var planet = (mReel as Reel).picture(REEL_PLANET);
        if (planet == null) { return; }
        dc.drawBitmap((mSide - planet.getWidth()) / 2 + x, SKY_PLANET_DOWN * mSide + y, planet);
    }

    // What lies between two poses is both of them, the later one fading in over the other, each as large as it would be by now. Returns where the lamp at `anchor` in their table is.
    private function pose(dc as Graphics.Dc, table as Array<Array<Float> >, first as Number, at as Float, anchor as Number, x as Float, y as Float, bright as Number) as Array<Float> {
        var most = table.size() - 1;
        var i = at.toNumber();
        if (i >= most) {
            i = most;
            at = most.toFloat();
        }
        var part = at - i;
        var here = table[i];
        var next = table[i < most ? i + 1 : i];
        var by = mSide / FILMED;
        var ax = (here[anchor] + (next[anchor] - here[anchor]) * part) * by + x;
        var ay = (here[anchor + 1] + (next[anchor + 1] - here[anchor + 1]) * part) * by + y;
        // Tern gets farther off, and the ship nearer.
        var step = anchor == 3 ? 1 / TERN_GROWS : SHIP_NEARS;
        var tint = bright << 16 | bright << 8 | bright;
        var reel = mReel as Reel;
        // One without its picture is the last that had one, or the next if that is ready.
        var from = i;
        while (from > 0 && reel.picture(first + from) == null) { from--; }
        reel.pass(first, first + from);
        var fades = from == i && reel.picture(first + i) != null;
        var later = i < most && reel.picture(first + i + 1) != null;
        if (fades || !later) { cut(dc, first + from, table[from], anchor, ax, ay, by * Math.pow(step, at - from).toFloat(), 0xFF000000 | tint); }
        if (later && (part > 0.02 || !fades)) { cut(dc, first + i + 1, next, anchor, ax, ay, by * Math.pow(step, part - 1).toFloat(), (fades ? part * 255 : 255).toNumber() << 24 | tint); }
        return [ax, ay] as Array<Float>;
    }

    private function cut(dc as Graphics.Dc, which as Number, from as Array<Float>, anchor as Number, x as Float, y as Float, by as Float, tint as Number) as Void {
        var picture = (mReel as Reel).picture(which);
        if (picture == null) { return; }
        var grain = by / from[2];
        mMatrix.setMatrix([grain, 0.0, x + (from[0] - from[anchor]) * by, 0.0, grain, y + (from[1] - from[anchor + 1]) * by]);
        mLook[:tintColor] = tint;
        dc.drawBitmap2(0, 0, picture, mLook);
    }

    // First there are only her lamps.
    private function ship(dc as Graphics.Dc, x as Float, y as Float) as Void {
        var at = (ms - FINALE_SHIP_MS) / SHIP_POSE_MS;
        var last = mShip.size() - 1;
        // She slows down as she comes alongside.
        at = last * (1 - Math.pow(1 - (at > 1.5 * last ? 1.0 : at / (1.5 * last)), 1.5)).toFloat();
        var middle = mShip[0].size() - 2;
        var bright = (part(FINALE_LIT_MS, SHIP_LIT_MS.toFloat()) * 255).toNumber();
        var spot = pose(dc, mShip, REEL_TERN + mTern.size(), at, middle, x, y, bright);
        var i = at.toNumber();
        var here = mShip[i];
        var next = mShip[i < last ? i + 1 : i];
        var by = mSide / FILMED;
        for (var k = 3; k < middle; k += 2) {
            var beacon = k >= 9;
            if (beacon && ms / 700 % 2 == k / 2 % 2) { continue; }
            var across = here[k] - here[middle] + (next[k] - next[middle] - here[k] + here[middle]) * (at - i);
            var down = here[k + 1] - here[middle + 1] + (next[k + 1] - next[middle + 1] - here[k + 1] + here[middle + 1]) * (at - i);
            glow(dc, spot[0] + across * by, spot[1] + down * by, beacon ? 2.0 + at * 0.25 : 4.0 + at * 0.7, beacon ? SHIP_BEACON : SHIP_LAMP);
        }
    }

    private function glow(dc as Graphics.Dc, x as Float, y as Float, wide as Float, colour as Number) as Void {
        dc.setFill(0x20000000 | colour);
        dc.fillCircle(x, y, wide);
        dc.setFill(0x50000000 | colour);
        dc.fillCircle(x, y, wide * 0.55);
        dc.setFill(0xFF000000 | colour);
        dc.fillCircle(x, y, wide * 0.22 + 1);
    }
}
