import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

const STICKER_WHOLE_FROM = 64;
const STICKER_EDGE = 1;
// How many pixels longer one of its sides may be for three corners to be enough.
const STICKER_BENT = 4;

// A picture that lies on faces of a mesh. It is unpacked, as a slice of a resource takes the watch three times as long to draw, and what is drawn from a small buffer takes less again.
class Sticker {
    private var mWhole as Graphics.BufferedBitmap;
    // Half as large, on the face's own colour, so that it takes the place of the face.
    private var mSmall as Graphics.BufferedBitmap;
    private var mWide as Number;
    private var mHigh as Number;
    // From how many pixels wide a face shows it.
    private var mFrom as Number;
    // For each copy: one over its size, and where its middle is in parts of that.
    private var mWholeSizes as Array<Float>;
    private var mSizes as Array<Float>;
    private var mMatrix as Graphics.AffineTransform = new Graphics.AffineTransform();
    private var mLook as { :transform as Graphics.AffineTransform, :tintColor as Graphics.ColorType, :filterMode as Graphics.FilterMode };

    // `place` is where it is in the sheet, which has its edge there twice, and from how wide it shows. `ground` is its face's colour.
    function initialize(sheet as WatchUi.BitmapResource, place as Array<Number>, ground as Number) {
        mWide = place[2];
        mHigh = place[3];
        mFrom = place[4];
        mWholeSizes = [1.0 / mWide, 1.0 / mHigh, 0.5 + 1.0 * STICKER_EDGE / mWide, 0.5 + 1.0 * STICKER_EDGE / mHigh] as Array<Float>;
        mSizes = [2.0 / mWide, 2.0 / mHigh, 0.5 + 2.0 * STICKER_EDGE / mWide, 0.5 + 2.0 * STICKER_EDGE / mHigh] as Array<Float>;
        mLook = {:transform => mMatrix, :tintColor => 0xFFFFFF, :filterMode => Graphics.FILTER_MODE_BILINEAR};
        mWhole = copy(sheet, place, 1.0, Graphics.COLOR_TRANSPARENT);
        mSmall = copy(sheet, place, 0.5, ground);
    }

    private function copy(sheet as WatchUi.BitmapResource, place as Array<Number>, size as Float, ground as Number) as Graphics.BufferedBitmap {
        var out = Graphics.createBufferedBitmap({:width => (mWide * size).toNumber() + 2 * STICKER_EDGE, :height => (mHigh * size).toNumber() + 2 * STICKER_EDGE, :alphaBlending => Graphics.ALPHA_BLENDING_PARTIAL}).get() as Graphics.BufferedBitmap;
        var dc = out.getDc();
        dc.setColor(ground, ground);
        dc.clear();
        mMatrix.setMatrix([size, 0.0, STICKER_EDGE - place[0] * size, 0.0, size, STICKER_EDGE - place[1] * size]);
        dc.drawBitmap2(0, 0, sheet, mLook);
        return out;
    }

    // Draws a face that is far enough off, with the picture on it, by three of its corners, which go round from its bottom left. Returns whether it was, or is out of a view that is so wide.
    function replaces(dc as Graphics.Dc, shape as Array<Array<Float> >, tint as Number, view as Numeric) as Boolean {
        var a = shape[0];
        var b = shape[1];
        var acrossX = b[0] - a[0];
        var c = shape[2];
        var d = shape[3];
        if (b[0] < 0 && c[0] < 0 || a[0] > view && d[0] > view) { return true; }
        if (acrossX < mFrom || acrossX >= STICKER_WHOLE_FROM) { return false; }
        var acrossY = b[1] - a[1];
        var bent = c[1] - d[1] - acrossY;
        if (bent > STICKER_BENT || bent < -STICKER_BENT) { return false; }
        var downX = b[0] - c[0];
        var downY = b[1] - c[1];
        var sizes = mSizes;
        var x = sizes[2];
        var y = sizes[3];
        var look = mLook;
        look[:tintColor] = tint;
        mMatrix.setMatrix([acrossX * sizes[0], downX * sizes[1], (a[0] + c[0]) / 2 - acrossX * x - downX * y, acrossY * sizes[0], downY * sizes[1], (a[1] + c[1]) / 2 - acrossY * x - downY * y]);
        dc.drawBitmap2(0, 0, mSmall, look);
        return true;
    }

    // On a face that is there already, as near as it fits without bending.
    function lay(dc as Graphics.Dc, shape as Array<Array<Float> >, tint as Number) as Void {
        var a = shape[0];
        var b = shape[1];
        if (b[0] - a[0] < mFrom) { return; }
        var c = shape[2];
        var d = shape[3];
        var ax = a[0];
        var ay = a[1];
        var dy = d[1];
        var sizes = mWholeSizes;
        var x = sizes[2];
        var y = sizes[3];
        var acrossX = b[0] - ax;
        var acrossY = b[1] - ay;
        var downY = ay - dy;
        mLook[:tintColor] = tint;
        if (ax == d[0]) {
            // Upright.
            var bent = c[1] - dy - acrossY;
            acrossY += bent / 2;
            downY -= bent / 2;
            mMatrix.setMatrix([acrossX * sizes[0], 0.0, ax - acrossX * (x - 0.5), acrossY * sizes[0], downY * sizes[1], (b[1] + dy) / 2 + bent / 4 - acrossY * x - downY * y]);
        } else {
            var downX = (ax - d[0] + b[0] - c[0]) / 2;
            acrossX = (acrossX + c[0] - d[0]) / 2;
            acrossY = (acrossY + c[1] - dy) / 2;
            downY = (downY + b[1] - c[1]) / 2;
            mMatrix.setMatrix([acrossX * sizes[0], downX * sizes[1], (ax + b[0] + c[0] + d[0]) / 4 - acrossX * x - downX * y, acrossY * sizes[0], downY * sizes[1], (ay + b[1] + c[1] + dy) / 4 - acrossY * x - downY * y]);
        }
        dc.drawBitmap2(0, 0, mWhole, mLook);
    }
}
