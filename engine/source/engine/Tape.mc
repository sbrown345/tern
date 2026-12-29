import Toybox.Graphics;
import Toybox.Lang;

enum { TAPE_COLOR, TAPE_FILL, TAPE_STROKE, TAPE_PEN, TAPE_BLEND, TAPE_CLIP, TAPE_NO_CLIP, TAPE_CLEAR, TAPE_RECTANGLE, TAPE_LINE, TAPE_CIRCLE, TAPE_RING, TAPE_ELLIPSE, TAPE_OVAL, TAPE_POLYGON, TAPE_BITMAP, TAPE_PICTURE }

// While there is one, what a frame draws on its way to the screen goes on it too.
var tape as Tape? = null;

// What to draw on a picture with.
function paper(picture as Graphics.BufferedBitmap) as Graphics.Dc {
    return tape == null ? picture.getDc() : (tape as Tape).surface(picture);
}

// Stands in for the screen and writes down what is drawn, as the watch gives no app the pixels of a picture. Each entry begins with what was done and on which surface: 0 is the screen, and any other a picture that the frame drew first.
(:extendedCode)
class Tape {
    var all as Array<Array>;
    // The pictures that the frame drew, in the order of their numbers less 1.
    var surfaces as Array<Graphics.BufferedBitmap>;
    private var mOnto as Number;
    private var mWidth as Number;
    private var mHeight as Number;

    function initialize(width as Number, height as Number, all_ as Array<Array>, surfaces_ as Array<Graphics.BufferedBitmap>, onto as Number) {
        mWidth = width;
        mHeight = height;
        all = all_;
        surfaces = surfaces_;
        mOnto = onto;
    }

    // To draw on a picture that later goes on the screen.
    function surface(picture as Graphics.BufferedBitmap) as Graphics.Dc {
        var at = surfaces.indexOf(picture);
        if (at < 0) {
            at = surfaces.size();
            surfaces.add(picture);
        }
        return (new Tape(picture.getWidth(), picture.getHeight(), all, surfaces, at + 1) as Object) as Graphics.Dc;
    }

    function getWidth() as Number {
        return mWidth;
    }

    function getHeight() as Number {
        return mHeight;
    }

    function setColor(front as Number, back as Number) as Void {
        all.add([TAPE_COLOR, mOnto, front, back]);
    }

    function setFill(color as Number) as Void {
        all.add([TAPE_FILL, mOnto, color]);
    }

    function setStroke(color as Number) as Void {
        all.add([TAPE_STROKE, mOnto, color]);
    }

    function setPenWidth(wide as Numeric) as Void {
        all.add([TAPE_PEN, mOnto, wide]);
    }

    function setBlendMode(mode as Number) as Void {
        all.add([TAPE_BLEND, mOnto, mode]);
    }

    function setAntiAlias(on as Boolean) as Void {}

    function setClip(x as Numeric, y as Numeric, wide as Numeric, tall as Numeric) as Void {
        all.add([TAPE_CLIP, mOnto, x, y, wide, tall]);
    }

    function clearClip() as Void {
        all.add([TAPE_NO_CLIP, mOnto]);
    }

    function clear() as Void {
        all.add([TAPE_CLEAR, mOnto]);
    }

    function fillRectangle(x as Numeric, y as Numeric, wide as Numeric, tall as Numeric) as Void {
        all.add([TAPE_RECTANGLE, mOnto, x, y, wide, tall]);
    }

    function drawLine(x as Numeric, y as Numeric, toX as Numeric, toY as Numeric) as Void {
        all.add([TAPE_LINE, mOnto, x, y, toX, toY]);
    }

    function fillCircle(x as Numeric, y as Numeric, round as Numeric) as Void {
        all.add([TAPE_CIRCLE, mOnto, x, y, round]);
    }

    function drawCircle(x as Numeric, y as Numeric, round as Numeric) as Void {
        all.add([TAPE_RING, mOnto, x, y, round]);
    }

    function fillEllipse(x as Numeric, y as Numeric, wide as Numeric, tall as Numeric) as Void {
        all.add([TAPE_ELLIPSE, mOnto, x, y, wide, tall]);
    }

    function drawEllipse(x as Numeric, y as Numeric, wide as Numeric, tall as Numeric) as Void {
        all.add([TAPE_OVAL, mOnto, x, y, wide, tall]);
    }

    // The points are copied, as the caller may move them for its next shape.
    function fillPolygon(points as Array<Array<Numeric> >) as Void {
        var one = [TAPE_POLYGON, mOnto] as Array;
        for (var i = 0; i < points.size(); i++) { one.add(points[i][0]).add(points[i][1]); }
        all.add(one);
    }

    function drawBitmap(x as Numeric, y as Numeric, picture as Object) as Void {
        all.add([TAPE_BITMAP, mOnto, picture, x, y]);
    }

    function drawBitmap2(x as Numeric, y as Numeric, picture as Object, how as Dictionary) as Void {
        all.add([TAPE_PICTURE, mOnto, picture, x, y, how[:bitmapX], how[:bitmapY], how[:bitmapWidth], how[:bitmapHeight], how[:tintColor], how[:filterMode], how[:transform] == null ? null : (how[:transform] as Graphics.AffineTransform).getMatrix()]);
    }
}
