import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

const SHIP_TEST_X = 8.68;
const SHIP_TEST_Y = 6.4;
const SHIP_TEST_HEADING = 0.07;
const SHIP_TEST_NOSE = 8.45;
const SHIP_TEST_DAWN_MS = 1500;
const SHIP_TEST_WAY_MS = 2600;
const FAR_GRAIN = 28;
const FAR_PIECE_TALL = 213;

enum {
    WAY_DAWN, WAY_AS_NOW, WAY_NO_FAR, WAY_FAR_ALONE, WAY_BUFFERS, WAY_MADE_NOW, WAY_FULL_ALPHA, WAY_112_WIDE, WAY_192_WIDE, WAY_NO_PART,
    WAY_NO_SLANT, WAY_NEAR_PICTURE, WAY_FILE, WAY_ALL_OPTIONS, WAY_FAR_LAST, WAY_BLACK_SKY, WAY_CLIPPED, WAY_FIX, WAY_AS_NOW_AGAIN, WAYS
}

(:debug)
const WAY_NAMES = ["", "as now", "no far side", "far side alone", "buffers", "made now", "full alpha", "112 wide", "192 wide", "whole pieces", "no slant", "near picture", "from the file", "all options", "far side last", "black sky", "clipped", "all changes", "as now again"] as Array<String>;

// The Star Deck's window with the ship held still, drawn one way after another, each with its number. For the watch, which showed plain red and green in place of the ship's far side on 28 December 2026 (fenix 9 Pro, firmware 8.26), where mj doesn't.
(:debug, :extendedCode)
class ShipTest {
    private var mView as TernView;
    private var mWay as Number = -1;
    private var mWayAt as Number = 0;
    private var mFrames as Number = 0;
    private var mDawn as Dawn?;
    private var mFar as Array<Graphics.BufferedBitmap or WatchUi.BitmapResource> = [] as Array<Graphics.BufferedBitmap or WatchUi.BitmapResource>;
    private var mSquares as Number = SHIP_PIECE;
    private var mMatrix as Graphics.AffineTransform = new Graphics.AffineTransform();

    function initialize(view as TernView) {
        mView = view;
    }

    // Called before each frame. False once it is over.
    function goes() as Boolean {
        var view = mView;
        if (view.at != AT_PLAY) { return !over("stopped"); }
        var w = view.world;
        if (w == null || view.loads()) { return true; }
        var story = w.script as Story;
        if (story.kept != null) { return true; }
        if (mWay < 0) {
            view.skip();
            view.safe = true;
        }
        var now = System.getTimer();
        if (mWay < 0 || now - mWayAt > (mWay == WAY_DAWN ? SHIP_TEST_DAWN_MS : SHIP_TEST_WAY_MS)) {
            if (mWay >= 0) { log(now - mWayAt); }
            mWay++;
            if (mWay == WAYS) { return !over("done"); }
            make();
            mFrames = 0;
            mWayAt = System.getTimer();
        }
        mFrames++;
        w.x = SHIP_TEST_X;
        w.y = SHIP_TEST_Y;
        w.heading = SHIP_TEST_HEADING;
        (story.deck as Deck).hold(self, SHIP_TEST_NOSE);
        return true;
    }

    private function over(how as String) as Boolean {
        System.println("S " + how + ", refused " + refusals);
        mView.safe = false;
        return true;
    }

    private function log(ms as Number) as Void {
        System.println("S " + mWay + " " + WAY_NAMES[mWay] + ", " + mFrames + " frames, " + ms / mFrames + " ms each, " + System.getSystemStats().usedMemory / 1024 + " KB, refused " + refusals);
    }

    private function make() as Void {
        mFar = [] as Array<Graphics.BufferedBitmap or WatchUi.BitmapResource>;
        mSquares = SHIP_PIECE;
        mDawn = null;
        if (mWay == WAY_DAWN) {
            var dawn = new Dawn();
            dawn.rise(SHIP_TEST_DAWN_MS);
            mDawn = dawn;
        } else if (mWay == WAY_MADE_NOW || mWay == WAY_FULL_ALPHA || mWay == WAY_192_WIDE) {
            cut(SHIP_PIECE * FAR_GRAIN, mWay == WAY_192_WIDE ? 192 : SHIP_PIECE * FAR_GRAIN, mWay == WAY_FULL_ALPHA ? Graphics.ALPHA_BLENDING_FULL : Graphics.ALPHA_BLENDING_PARTIAL);
        } else if (mWay == WAY_112_WIDE || mWay == WAY_FIX) {
            mSquares = RACKS_PIECE;
            cut(RACKS_PIECE * FAR_GRAIN, RACKS_PIECE * FAR_GRAIN, Graphics.ALPHA_BLENDING_PARTIAL);
        } else if (mWay == WAY_FILE) {
            mSquares = SHIP_LONG.toNumber();
            mFar.add($.opened(Rez.Drawables.PetrelFar));
        }
    }

    private function cut(step as Number, wide as Number, edges as Graphics.AlphaBlending) as Void {
        var picture = $.opened(Rez.Drawables.PetrelFar);
        for (var x = 0; x < picture.getWidth(); x += step) {
            var made = $.buffer({:width => wide, :height => picture.getHeight(), :alphaBlending => edges});
            made.getDc().drawBitmap(-x, 0, picture);
            mFar.add(made);
        }
    }

    // What is beyond the glass.
    function beyond(dc as Graphics.Dc, made as Walls, sky as Outlook, deck as Deck, nose as Float, at as Float) as Void {
        if (mWay == WAY_BLACK_SKY) {
            dc.setColor(0x000000, 0x000000);
            dc.fillRectangle(0, 0, dc.getWidth(), dc.getHeight());
        } else {
            sky.draw(dc, made);
        }
        var dawn = mDawn;
        if (dawn != null) {
            dawn.advance(FRAME_MS_IN_TEST);
            dawn.draw(dc, sky.left, sky.top);
            return;
        }
        var ship = deck.pictures();
        if (mWay == WAY_CLIPPED || mWay == WAY_FIX) { dc.setClip(0, dc.getHeight() / 4, dc.getWidth(), dc.getHeight() / 3); }
        if (mWay != WAY_NO_FAR && mWay != WAY_FAR_LAST) { far(dc, made, deck, ship, nose, at + SHIP_FAR); }
        if (mWay != WAY_FAR_ALONE) { deck.layer(dc, made, ship[1], RACKS_PIECE, nose + RACKS_FROM, at + SHIP_NEAR); }
        if (mWay == WAY_FAR_LAST) { far(dc, made, deck, ship, nose, at + SHIP_FAR); }
        dc.clearClip();
    }

    private function far(dc as Graphics.Dc, made as Walls, deck as Deck, ship as Array<Array<Graphics.BufferedBitmap> >, nose as Float, at as Float) as Void {
        if (mWay == WAY_MADE_NOW || mWay == WAY_FULL_ALPHA) {
            deck.layer(dc, made, mFar as Array<Graphics.BufferedBitmap>, SHIP_PIECE, nose, at);
        } else if (mWay == WAY_112_WIDE) {
            deck.layer(dc, made, mFar as Array<Graphics.BufferedBitmap>, RACKS_PIECE, nose, at);
        } else if (mWay == WAY_NEAR_PICTURE) {
            deck.layer(dc, made, ship[1], RACKS_PIECE, nose, at);
        } else if (mWay == WAY_NO_PART || mWay == WAY_NO_SLANT || mWay == WAY_192_WIDE || mWay == WAY_FILE || mWay == WAY_ALL_OPTIONS || mWay == WAY_FIX) {
            strips(dc, made, (mFar.size() > 0 ? mFar : ship[0]) as Array<Graphics.BufferedBitmap or WatchUi.BitmapResource>, nose, at);
        } else {
            deck.layer(dc, made, ship[0], SHIP_PIECE, nose, at);
        }
    }

    // As `Deck.layer`, one strip to a piece, or five squares long from the one long picture.
    private function strips(dc as Graphics.Dc, made as Walls, pieces as Array<Graphics.BufferedBitmap or WatchUi.BitmapResource>, nose as Float, at as Float) as Void {
        var dy = at - made.y;
        var even = made.eye - SHIP_EVEN;
        var row = (SHIP_MIDDLE - SHIP_EVEN) * FAR_GRAIN + FAR_PIECE_TALL / 2;
        var file = mWay == WAY_FILE;
        var long = file ? SHIP_PIECE : mSquares;
        var wide = long * FAR_GRAIN;
        for (var i = 0; i < (file ? SHIP_LONG.toNumber() / long : pieces.size()); i++) {
            var x = nose + i * long - made.x;
            var ahead = x * made.sin + dy * made.cos;
            var near = made.focal / ahead;
            var far = made.focal / (ahead + long * made.sin);
            var aside = x * made.cos - dy * made.sin;
            var left = made.middle + aside * near;
            var right = made.middle + (aside + long * made.cos) * far;
            if (left > 2 * made.middle) { return; }
            if (right <= 0) { continue; }
            var cut = file ? i * wide : 0;
            var across = (right - left + 1) / wide;
            var slant = mWay == WAY_NO_SLANT ? 0.0 : even * (far - near) / wide;
            var down = (near + far) / 2 / FAR_GRAIN;
            var matrix = mWay == WAY_ALL_OPTIONS || mWay == WAY_FIX ? new Graphics.AffineTransform() : mMatrix;
            matrix.setMatrix([across, 0.0, left - cut * across, slant, down, made.horizon + even * near - row * down - cut * slant]);
            var picture = pieces[file ? 0 : i];
            if (mWay == WAY_NO_PART) {
                dc.drawBitmap2(0, 0, picture, {:transform => matrix});
            } else if (mWay == WAY_FIX) {
                dc.drawBitmap2(0, 0, picture, {:transform => matrix, :tintColor => 0xFFFFFF, :filterMode => Graphics.FILTER_MODE_POINT});
            } else if (mWay == WAY_ALL_OPTIONS) {
                dc.drawBitmap2(0, 0, picture, {:bitmapX => cut, :bitmapY => 0, :bitmapWidth => wide, :bitmapHeight => FAR_PIECE_TALL, :transform => matrix, :tintColor => 0xFFFFFF, :filterMode => Graphics.FILTER_MODE_POINT});
            } else {
                dc.drawBitmap2(0, 0, picture, {:bitmapX => cut, :bitmapY => 0, :bitmapWidth => wide, :bitmapHeight => FAR_PIECE_TALL, :transform => matrix});
            }
        }
    }

    // Over all of the frame: the number, or the far side's buffers as they are.
    function number(dc as Graphics.Dc) as Void {
        if (mWay <= WAY_DAWN || mWay >= WAYS) { return; }
        var wide = dc.getWidth();
        var tall = dc.getHeight();
        dc.setColor(0x000000, 0x000000);
        dc.fillRectangle(0, tall * 2 / 3, wide, tall);
        if (mWay == WAY_BUFFERS) {
            dc.setColor(0x404860, 0x404860);
            dc.fillRectangle(0, 0, wide, tall);
            var ship = (((mView.world as World).script as Story).deck as Deck).pictures()[0];
            for (var i = 0; i < ship.size(); i++) { dc.drawBitmap(wide / 2 + (i % 3 - 1.5) * (SHIP_PIECE * FAR_GRAIN + 4), tall / 2 + (i / 3 - 1) * (FAR_PIECE_TALL + 4), ship[i]); }
        }
        dc.setColor(0xFFFFFF, Graphics.COLOR_TRANSPARENT);
        var middle = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        if (mWay == WAY_BUFFERS) {
            dc.setColor(0xFFFFFF, 0x000000);
            dc.drawText(wide / 2, tall / 2, Graphics.FONT_NUMBER_MEDIUM, mWay.toString(), middle);
            return;
        }
        dc.drawText(wide / 2, tall * 77 / 100, Graphics.FONT_NUMBER_HOT, mWay.toString(), middle);
        dc.drawText(wide / 2, tall * 90 / 100, Graphics.FONT_TINY, WAY_NAMES[mWay], middle);
    }
}

(:debug)
const FRAME_MS_IN_TEST = 40;

(:release)
class ShipTest {
    function initialize(view as TernView) {}

    function goes() as Boolean {
        return false;
    }

    function beyond(dc as Graphics.Dc, made as Walls, sky as Outlook, deck as Deck, nose as Float, at as Float) as Void {}

    function number(dc as Graphics.Dc) as Void {}
}
