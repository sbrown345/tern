import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

const HOLE_COLUMNS = 16;

// An oval cut out of a wall's picture.
class Hole {
    // How far along the wall its middle is and how far it goes to either side, in parts of the wall's length, then the same up it, in squares.
    private var mAlong as Float;
    private var mWide as Float;
    private var mUp as Float;
    private var mTall as Float;
    private var mFrom as Graphics.BufferedBitmap?;
    private var mColumn as Number = 0;
    private var mPicture as Graphics.BufferedBitmap?;

    function initialize(along as Float, wide as Float, up as Float, tall as Float) {
        mAlong = along;
        mWide = wide;
        mUp = up;
        mTall = tall;
    }

    // The part of a sheet from `column` on with the hole in it, kept until another is asked for. The rest is as `Walls.face` knows it.
    function cut(sheet as Graphics.BufferedBitmap, column as Number, wide as Number, tall as Number, eyeRow as Float, high as Float, slant as Float) as Graphics.BufferedBitmap {
        var picture = mPicture;
        if (picture != null && sheet.equals(mFrom) && column == mColumn) { return picture; }
        if (picture == null || picture.getWidth() != wide || picture.getHeight() != tall) {
            mPicture = null;
            picture = Graphics.createBufferedBitmap({:width => wide, :height => tall, :alphaBlending => Graphics.ALPHA_BLENDING_PARTIAL}).get() as Graphics.BufferedBitmap;
        }
        mPicture = picture;
        mFrom = sheet;
        mColumn = column;
        var dc = picture.getDc();
        dc.clearClip();
        dc.drawBitmap(-column, 0, sheet);
        dc.setColor(Graphics.COLOR_TRANSPARENT, Graphics.COLOR_TRANSPARENT);
        var bend = 1 - 1 / slant;
        var rows = tall / high * (slant < 1 ? slant : 1.0);
        var left = place(-1.0, slant, bend) * wide;
        for (var i = 0; i < HOLE_COLUMNS; i++) {
            var right = place(-Math.cos(Math.PI * (i + 1) / HOLE_COLUMNS).toFloat(), slant, bend) * wide;
            var up = mTall * Math.sin(Math.PI * (i + 0.5) / HOLE_COLUMNS).toFloat();
            var scale = rows * (1 - (left + right) / 2 / wide * bend);
            var top = (eyeRow + (EYE - mUp - up) * scale).toNumber();
            dc.setClip(left.toNumber(), top, right.toNumber() - left.toNumber(), (2 * up * scale).toNumber() + 1);
            dc.clear();
            left = right;
        }
        dc.clearClip();
        return picture;
    }

    // Where in the picture a part of the hole's width lies, from -1 to 1.
    private function place(part as Float, slant as Float, bend as Float) as Float {
        var along = mAlong + mWide * part;
        return bend == 0 ? along : (1 - 1 / (1 + along * (slant - 1))) / bend;
    }
}
