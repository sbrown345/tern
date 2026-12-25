import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

const DRAW = 0;
const PLAIN = 1;
const GLOW = 2;
const STAR = 3;
const TURN = 4;

class ReplayApp extends Application.AppBase {
    function initialize() { AppBase.initialize(); }
    function getInitialView() as [Views] or [Views, InputDelegates] { return [new ReplayView()]; }
}

class ReplayView extends WatchUi.View {
    private var mPictures as Array<Graphics.BufferedBitmap> = [] as Array<Graphics.BufferedBitmap>;
    private var mFrame as Array<Array<Number or Float> > = [] as Array<Array<Number or Float> >;
    private var mPlans as Array<Graphics.BufferedBitmap> = [] as Array<Graphics.BufferedBitmap>;
    private var mMatrix as Graphics.AffineTransform = new Graphics.AffineTransform();
    private var mLook as Dictionary = {};

    function initialize() {
        View.initialize();
        mLook = {:bitmapX => 0, :bitmapY => 0, :bitmapWidth => 0, :bitmapHeight => 0, :transform => mMatrix, :tintColor => 0xFFFFFF, :filterMode => Graphics.FILTER_MODE_POINT};
        for (var i = 0; i < 3; i++) { mPlans.add(buffer(240, 186, false)); }
    }

    private function buffer(wide as Number, high as Number, soft as Boolean) as Graphics.BufferedBitmap {
        return Graphics.createBufferedBitmap({:width => wide, :height => high, :alphaBlending => soft ? Graphics.ALPHA_BLENDING_FULL : Graphics.ALPHA_BLENDING_PARTIAL}).get() as Graphics.BufferedBitmap;
    }

    function show(n as Number) as Void {
        mPictures = [] as Array<Graphics.BufferedBitmap>;
        var softs = WatchUi.loadResource(softOf()[n]) as Array<Number>;
        var ids = pictureOf()[n];
        for (var i = 0; i < ids.size(); i++) {
            var from = WatchUi.loadResource(ids[i]) as WatchUi.BitmapResource;
            var to = buffer(from.getWidth(), from.getHeight(), softs[i] == 1);
            to.getDc().drawBitmap(0, 0, from);
            mPictures.add(to);
        }
        mFrame = WatchUi.loadResource(frameOf()[n]) as Array<Array<Number or Float> >;
        for (var i = 0; i < mFrame.size(); i++) {
            for (var j = 6; j < 12 && j < mFrame[i].size(); j++) { mFrame[i][j] = mFrame[i][j].toFloat(); }
        }
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Dc) as Void {
        dc.setColor(0, 0);
        dc.clear();
        var frame = mFrame;
        var pictures = mPictures;
        var look = mLook;
        var matrix = mMatrix;
        for (var i = 0; i < frame.size(); i++) {
            var d = frame[i];
            var how = d[0] as Number;
            if (how == DRAW || how == TURN) {
                var which = d[1] as Number;
                var from = which < 0 ? mPlans[-1 - which] : pictures[which];
                matrix.setMatrix([d[6] as Float, d[7] as Float, d[8] as Float, d[9] as Float, d[10] as Float, d[11] as Float]);
                look[:bitmapX] = d[2];
                look[:bitmapY] = d[3];
                look[:bitmapWidth] = d[4];
                look[:bitmapHeight] = d[5];
                look[:tintColor] = d[12];
                look[:filterMode] = d[13] == 1 ? Graphics.FILTER_MODE_BILINEAR : Graphics.FILTER_MODE_POINT;
                if (how == TURN) {
                    var plan = mPlans[d[14] as Number].getDc();
                    plan.setClip(0, d[15] as Number, 240, d[16] as Number);
                    if (d[17] == 1) {
                        plan.setColor(Graphics.COLOR_TRANSPARENT, Graphics.COLOR_TRANSPARENT);
                        plan.clear();
                    }
                    plan.drawBitmap2(0, 0, from, look);
                } else if (d.size() > 14) {
                    dc.setClip(d[14] as Number, d[15] as Number, d[16] as Number, d[17] as Number);
                    dc.drawBitmap2(0, 0, from, look);
                    dc.clearClip();
                } else {
                    dc.drawBitmap2(0, 0, from, look);
                }
            } else if (how == STAR) {
                dc.setColor(d[4] as Number, d[4] as Number);
                dc.fillRectangle(d[1] as Number, d[2] as Number, d[3] as Number, d[3] as Number);
            } else {
                if (how == GLOW) { dc.setBlendMode(Graphics.BLEND_MODE_ADDITIVE); }
                dc.drawBitmap(d[2] as Number, d[3] as Number, pictures[d[1] as Number]);
                if (how == GLOW) { dc.setBlendMode(Graphics.BLEND_MODE_DEFAULT); }
            }
        }
        WatchUi.requestUpdate();
    }
}
