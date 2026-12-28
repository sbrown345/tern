import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// In bytes. With the 0.5 MB that the rest of the app holds it is 80% of the pool: the watch has up to 160 KB less than mj, and restarted once with 85% held.
const REEL_MOST = 6100000;
// In flight a strip is made ready every third frame, unless the picture is wanted within this many.
const REEL_NEAR = 3;
const REEL_EVERY = 2;
const REEL_TRIES = 5;
const REEL_LEFTS = 3;
// Of the film's pictures: where each kind starts.
const REEL_PORT = 0;
const REEL_PLANET = 1;
const REEL_TERN = 2;

// The film's pictures, each made ready some time before it shows and let go once it is past. All of them take more than the watch has room for.
(:extendedCode)
class Reel {
    // How many never got their room.
    var lost as Number = 0;
    // Of each picture: its width and height, whether any of it can be seen through, then how far in each of its strips starts.
    private var mSizes as Array<Array<Number> >;
    private var mStrips as Array<ResourceId>;
    private var mHas as Array<Graphics.BufferedBitmap?>;
    private var mPast as Array<Boolean>;
    var bytesHeld as Number = 0;
    // The first picture that isn't past yet.
    private var mFront as Number = 0;
    private var mFrame as Number = 0;
    // The picture that is being made: which, its next strip, how many are left, and how far down that goes.
    private var mAt as Number = 0;
    private var mMaking as Graphics.BufferedBitmap?;
    private var mStrip as Number = 0;
    private var mLeft as Number = 0;
    private var mDown as Number = 0;
    private var mTries as Number = 0;

    function initialize() {
        mSizes = WatchUi.loadResource(Rez.JsonData.ReelSizes) as Array<Array<Number> >;
        mStrips = reelStrips();
        mHas = new Array<Graphics.BufferedBitmap?>[mSizes.size()];
        mPast = [] as Array<Boolean>;
        for (var i = 0; i < mSizes.size(); i++) { mPast.add(false); }
        mLeft = mSizes[0].size() - REEL_LEFTS;
    }

    function picture(i as Number) as Graphics.BufferedBitmap? {
        return mHas[i];
    }

    // Lets go of those before `to`, back to `from`.
    function pass(from as Number, to as Number) as Void {
        if (to > mFront) { mFront = to; }
        for (var i = to - 1; i >= from && !mPast[i]; i--) {
            mPast[i] = true;
            if (mHas[i] == null) { continue; }
            mHas[i] = null;
            bytesHeld -= bytes(i);
        }
    }

    // Makes one strip ready, if there is any to do that fits with `others` bytes held elsewhere. A picture without room is left out.
    function step(hurries as Boolean, others as Number) as Void {
        mFrame++;
        if (mAt >= mSizes.size() || (!hurries && mAt - mFront > REEL_NEAR && mFrame % REEL_EVERY != 0)) { return; }
        if (mPast[mAt]) {
            next();
            return;
        }
        if (mMaking == null && bytesHeld + others + bytes(mAt) > REEL_MOST) { return; }
        try {
            if (mMaking == null) {
                mMaking = opens(mSizes[mAt]);
                bytesHeld += bytes(mAt);
            }
            var strip = $.opened(mStrips[mStrip]);
            (mMaking as Graphics.BufferedBitmap).getDc().drawBitmap(mSizes[mAt][mSizes[mAt].size() - mLeft], mDown, strip);
            mDown += strip.getHeight();
        } catch (e instanceof Graphics.OutOfGraphicsMemoryException) {
            mTries++;
            if (mTries < REEL_TRIES) { return; }
            lost++;
            next();
            return;
        }
        mStrip++;
        mLeft--;
        if (mLeft > 0) { return; }
        mHas[mAt] = mMaking;
        mMaking = null;
        next();
    }

    private function opens(size as Array<Number>) as Graphics.BufferedBitmap {
        return size[2] == 1 ? $.buffer({:width => size[0], :height => size[1], :alphaBlending => Graphics.ALPHA_BLENDING_FULL}) : $.buffer({:width => size[0], :height => size[1], :colorDepth => 16});
    }

    private function next() as Void {
        if (mMaking != null) { bytesHeld -= bytes(mAt); }
        mMaking = null;
        mStrip += mLeft;
        mDown = 0;
        mTries = 0;
        mAt++;
        mLeft = mAt < mSizes.size() ? mSizes[mAt].size() - REEL_LEFTS : 0;
    }

    // Rows are padded to 64 bytes.
    private function bytes(i as Number) as Number {
        var size = mSizes[i];
        return (size[0] * (size[2] == 1 ? 4 : 2) + 63) / 64 * 64 * size[1];
    }
}

// How long the frames of each part of the film take, for a debug build's log.
(:extendedCode)
class FilmLog {
    private var mPart as Number = 0;
    private var mFrames as Number = 0;
    private var mSum as Number = 0;
    private var mWorst as Number = 0;
    private var mWorstAtMs as Number = 0;
    private var mSearched as Boolean = false;
    // The frame that writes a line isn't one of the film's.
    private var mWrote as Boolean = true;

    function add(it as Finale, tookMs as Number, loud as Boolean) as Void {
        // The search for what room is left takes long enough to see, so it waits for the lid: that is when the film holds the most.
        if (!mSearched && it.ms > FINALE_LID_MS + LID_MS) {
            mSearched = true;
            mWrote = true;
            System.println("F shut, room " + $.roomInKb() + " KB");
        }
        if (!mWrote) {
            mFrames++;
            mSum += tookMs;
            if (tookMs > mWorst) {
                mWorst = tookMs;
                mWorstAtMs = it.ms;
            }
        }
        mWrote = false;
        if (it.ms < (mPart + 1 < FINALE_PARTS.size() ? FINALE_PARTS[mPart + 1][0] : FINALE_ENDS_MS) || mFrames == 0) { return; }
        System.println("F " + FINALE_PARTS[mPart][1] + " " + mFrames + " frames, mean " + mSum / mFrames + " worst " + mWorst + " ms at " + mWorstAtMs + ", sound " + (loud ? "on" : "off") + ", lost " + it.lost() + ", held " + it.held() / 1024 + " KB, refused " + refusals);
        mPart++;
        mFrames = 0;
        mSum = 0;
        mWorst = 0;
        mWrote = true;
    }
}
