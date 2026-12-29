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
const TERN_STEP_MS = 440.0;
const TERN_SLOWS = 25.0;
const TERN_SLOWS_BY = 4.0;
const SHIP_COMES_MS = 18630.0;
const SHIP_FLOODS = 3;
const NEAREST = 0.05;
// What of the view the port leaves free, as it shakes.
const PORT_LEFT = 0.077;
const PORT_TOP = 0.054;
const PORT_RIGHT = 0.925;
const PORT_FOOT = 0.947;
const SHIP_LIT_MS = 4500;
const TURN_MS = 3200.0;
// How far the view turns from Tern to the ship, across and up, of the view.
const TURNS_ACROSS = 0.29;
const TURNS_UP = 0.15;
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
    private var mTern as Sliced;
    private var mShip as Sliced;
    private var mShipAlongside as Array<Array<Float> >;
    private var mShipAlongsideAt as Number;
    // Of each of the ship's lamps: how far across and down from the line it is at a distance of 1, and how far along the line.
    private var mLamps as Array<Array<Float> >;
    private var mStillWindow as Graphics.BufferedBitmap?;
    private var mStillTried as Boolean = false;
    // Of each size: how far across and down each star is.
    private var mStars as Array<Array<Float> > = [[], [], []] as Array<Array<Float> >;
    private var mOwn as WatchUi.BitmapResource?;
    private var mOwnBytes as Number = 0;
    private var mOpened as Boolean = false;
    private var mMatrix as Graphics.AffineTransform = new Graphics.AffineTransform();
    private var mLook as { :transform as Graphics.AffineTransform, :tintColor as Graphics.ColorType, :filterMode as Graphics.FilterMode };

    function initialize(side as Number) {
        mSide = side;
        var places = WatchUi.loadResource(Rez.JsonData.FarPoses) as Array<Array<Array<Float> > >;
        mTern = new Sliced(places[0], places[1], REEL_TERN, true);
        mShip = new Sliced(places[2], places[3], REEL_TERN + mTern.many(), false);
        mLamps = places[4];
        mShipAlongside = places[5];
        mShipAlongsideAt = REEL_TERN + mTern.many() + mShip.many();
        mLook = {:transform => mMatrix, :tintColor => 0xFFFFFF, :filterMode => Graphics.FILTER_MODE_BILINEAR};
        mReel = new Reel(REEL_TERN + places[0].size());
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
        mStillWindow = null;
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
        if (!mOpened) { open(); } else { (mReel as Reel).step(ms < FINALE_WINDOW_MS, mOwnBytes + (mStillWindow == null ? 0 : 2 * mSide * mSide)); }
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
        var since = ms - FINALE_THROWN_MS;
        if (since >= 0) { mStillWindow = null; }
        if (mStillWindow != null) { dc.drawBitmap(0, 0, mStillWindow as Graphics.BufferedBitmap); } else { throughPort(dc, since); }
        var opens = part(FINALE_WINDOW_MS, LID_MS);
        if (opens < 1) { lids(dc, opens); }
    }

    function frostOverDimmed(dc as Graphics.Dc) as Void {
        var cold = part(FINALE_FROST_MS, FROST_MS);
        if (cold > 0 && mReel != null) { lay(dc, (mReel as Reel).picture(mShipAlongsideAt + 1), 2.1 - 1.1 * cold, 0.0, 0.0, 0xFFFFFF); }
    }

    // Behind the shut lid, as it takes a few frames' time to draw. Without room for it, or for a part of what it shows, the window is drawn anew each frame.
    private function still() as Void {
        var reel = mReel;
        if (mStillTried || reel == null || !mTern.hasEverySlice(reel) || reel.picture(REEL_PORT) == null) { return; }
        mStillTried = true;
        try {
            var made = $.buffer({:width => mSide, :height => mSide, :colorDepth => 16});
            var dc = made.getDc();
            dc.setColor(0x000000, 0x000000);
            dc.clear();
            throughPort(dc, -1);
            mStillWindow = made;
        } catch (e instanceof Graphics.OutOfGraphicsMemoryException) {}
    }

    private function throughPort(dc as Graphics.Dc, sinceBlast as Number) as Void {
        var shake = sinceBlast < 0 || sinceBlast > SHAKES_MS ? 0.0 : (1 - sinceBlast / SHAKES_MS) * SHAKES_BY;
        var jolt = shake * Math.sin(sinceBlast * 0.071).toFloat();
        var turn = part(FINALE_TURNS_MS, TURN_MS);
        turn = turn * turn * (3 - 2 * turn);
        var x = jolt - turn * TURNS_ACROSS * mSide;
        var y = shake * Math.sin(sinceBlast * 0.053).toFloat() - turn * TURNS_UP * mSide;
        sky(dc, x, y);
        var at = gone();
        shot(dc, mTern, (TERN_FIRST * Math.pow(TERN_GROWS, at) - TERN_LAMP_NEAR).toFloat(), x, y, 255);
        // The Keeper's lamp shrinks less than all else, and never goes out.
        glow(dc, mSide / 2 + x, mSide / 2 + y, 5 + 26.0 / (1 + at * 0.28), TERN_LAMP);
        if (ms > FINALE_SHIP_MS) { ship(dc, jolt + (1 - turn) * TURNS_ACROSS * mSide * 1.4, SHIP_DOWN * mSide + (1 - turn) * TURNS_UP * mSide); }
        // The window shakes the other way.
        var port = (mReel as Reel).picture(REEL_PORT);
        if (port != null) { dc.drawBitmap((mSide - port.getWidth()) / 2 - jolt / 3, 0, port); }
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
        if (closed >= 1) {
            shut();
            still();
        }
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

    // How far off Tern is by now, in steps: it starts slowly, keeps on, and is as good as still by the time the ship comes.
    private function gone() as Float {
        var at = ms < FINALE_THROWN_MS ? 0.0 : (ms - FINALE_THROWN_MS) / TERN_STEP_MS;
        at = at * at / (at + 1.2);
        return at > TERN_SLOWS ? TERN_SLOWS + TERN_SLOWS_BY * (1 - Math.pow(Math.E, (TERN_SLOWS - at) / TERN_SLOWS_BY)).toFloat() : at.toFloat();
    }

    private function shot(dc as Graphics.Dc, it as Sliced, away as Float, x as Float, y as Float, bright as Number) as Void {
        mLook[:tintColor] = 0xFF000000 | bright << 16 | bright << 8 | bright;
        var reel = mReel as Reel;
        if (away >= it.whole || !it.hasEverySlice(reel)) {
            var copy = it.copy(reel, away);
            if (copy >= 0) {
                drawPlaced(dc, [reel.picture(it.copyAt(copy))] as Array<Graphics.BufferedBitmap?>, [it.copies[copy]] as Array<Array<Float> >, away, x, y);
                return;
            }
        } else if (!it.leaves) {
            reel.pass(it.firstPicture, it.slicesFrom);
        }
        drawPlaced(dc, it.picturesReady, it.slices, away, x, y);
    }

    private function drawPlaced(dc as Graphics.Dc, pictures as Array<Graphics.BufferedBitmap?>, places as Array<Array<Float> >, away as Float, x as Float, y as Float) as Void {
        var side = mSide;
        var scale = side / FILMED;
        var across = side / 2.0 + x;
        var down = side / 2.0 + y;
        // The port hides the rest.
        var portLeft = side * PORT_LEFT;
        var portTop = side * PORT_TOP;
        var portRight = side * PORT_RIGHT;
        var portFoot = side * PORT_FOOT;
        for (var i = 0; i < pictures.size(); i++) {
            var picture = pictures[i];
            var place = places[i];
            var deep = away - place[3];
            if (picture == null || deep < NEAREST) { continue; }
            var by = scale * place[2] / deep;
            var left = across + place[0] * by;
            var top = down + place[1] * by;
            if (left > portRight || top > portFoot || left + place[4] * by < portLeft || top + place[5] * by < portTop) { continue; }
            mMatrix.setMatrix([by, 0.0, left, 0.0, by, top]);
            dc.drawBitmap2(0, 0, picture, mLook);
        }
    }

    // First there are only her lamps.
    private function ship(dc as Graphics.Dc, x as Float, y as Float) as Void {
        var part = (ms - FINALE_SHIP_MS) / SHIP_COMES_MS;
        // She slows down as she comes alongside.
        var at = SHIP_STEPS * (1 - Math.pow(part > 1 ? 0.0 : 1 - part, 1.5)).toFloat();
        var away = (SHIP_FIRST / Math.pow(SHIP_NEARS, at)).toFloat();
        var bright = (part(FINALE_LIT_MS, SHIP_LIT_MS.toFloat()) * 255).toNumber();
        var reel = mReel as Reel;
        var ended = part > 1 ? reel.picture(mShipAlongsideAt) : null;
        if (ended != null) {
            mShip.drop();
            reel.pass(mShip.firstPicture, mShipAlongsideAt);
            mLook[:tintColor] = 0xFFFFFF;
            drawPlaced(dc, [ended] as Array<Graphics.BufferedBitmap?>, mShipAlongside, away, x, y);
        } else {
            shot(dc, mShip, away, x, y, bright);
        }
        for (var k = 0; k < mLamps.size(); k++) {
            var beacon = k >= SHIP_FLOODS;
            if (beacon && ms / 700 % 2 == (k + 1) % 2) { continue; }
            var lamp = mLamps[k];
            var by = mSide / FILMED / (away - lamp[2]);
            glow(dc, mSide / 2 + lamp[0] * by + x, mSide / 2 + lamp[1] * by + y, beacon ? 2.0 + at * 0.25 : 4.0 + at * 0.7, beacon ? SHIP_BEACON : SHIP_LAMP);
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

// A thing seen from a straight line: in slices while it is near, each as large as its own distance makes it, and farther off as one picture, in copies of several sizes.
(:extendedCode)
class Sliced {
    // Of each: how many of its own pixels its left and top are from the line, how large one of them is at a distance of 1, how far along the line it stands, its width and its height. Then of a copy how far off the next smaller one takes over.
    var slices as Array<Array<Float> >;
    var copies as Array<Array<Float> >;
    var firstPicture as Number;
    var slicesFrom as Number;
    var leaves as Boolean;
    // How far off all the slices look as the largest copy does.
    var whole as Float;
    var picturesReady as Array<Graphics.BufferedBitmap?> = [] as Array<Graphics.BufferedBitmap?>;
    // The copy that is right for how far off it is, and the one that shows.
    private var mRight as Number;
    private var mShows as Number = -1;

    function initialize(cut as Array<Array<Float> >, made as Array<Array<Float> >, from as Number, goes as Boolean) {
        slices = cut;
        copies = made;
        firstPicture = from;
        leaves = goes;
        slicesFrom = goes ? from : from + made.size();
        whole = made[0][2];
        mRight = goes ? 0 : made.size() - 1;
    }

    function many() as Number {
        return slices.size() + copies.size();
    }

    function copyAt(copy as Number) as Number {
        return leaves ? firstPicture + slices.size() + copy : firstPicture + copies.size() - 1 - copy;
    }

    function hasEverySlice(reel as Reel) as Boolean {
        while (picturesReady.size() < slices.size()) {
            var next = reel.picture(slicesFrom + picturesReady.size());
            if (next == null) { return false; }
            picturesReady.add(next);
        }
        return true;
    }

    // The copy for so far off, or the nearest in size that has its picture, or -1. Lets go of what came before it.
    function copy(reel as Reel, away as Float) as Number {
        if (leaves) {
            while (mRight < copies.size() - 1 && away >= copies[mRight][6]) { mRight++; }
        } else {
            while (mRight > 0 && away < copies[mRight - 1][6]) { mRight--; }
        }
        if (mShows == mRight) { return mShows; }
        var best = -1;
        for (var i = 0; i < copies.size(); i++) {
            if (reel.picture(copyAt(i)) != null && (best < 0 || (i - mRight).abs() < (best - mRight).abs())) { best = i; }
        }
        if (best >= 0 && best != mShows) {
            if (leaves) { picturesReady = [] as Array<Graphics.BufferedBitmap?>; }
            reel.pass(firstPicture, copyAt(best));
        }
        mShows = best;
        return best;
    }

    function drop() as Void {
        picturesReady = [] as Array<Graphics.BufferedBitmap?>;
    }
}
