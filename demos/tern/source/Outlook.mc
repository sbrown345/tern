import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.WatchUi;

const OUTLOOK_STARS = 70;
const STAR_COLOURS = [0xFFFFFF, 0xB8C8E8, 0x7888A8] as Array<Number>;

// What is outside of the station, so far off that it only turns: stars, and the planet one way.
class Outlook {
    private var mPlanet as Graphics.BufferedBitmap;
    // Which way the first star is that can be in view, from the middle of it, and how far from there the last one is.
    private var mFrom as Float = -0.8;
    private var mSpan as Float = 1.6;
    // Null if it is drawn as large as it is.
    private var mGrows as Graphics.AffineTransform?;
    private var mFaces as Float;
    // How far the planet's top edge is over the horizon, in the view's halves.
    private var mUp as Float;
    // Of each star which way it is, in their order round, and how high.
    private var mStars as Array<Float> = [] as Array<Float>;

    // `far` is for one that only shows through a small hole, whose picture is half as large.
    function initialize(faces as Number, up as Float, far as Boolean) {
        // Copied, as it would take the first frame that shows it a while to unpack it.
        var picture = WatchUi.loadResource(far ? Rez.Drawables.PlanetFar : Rez.Drawables.Planet) as WatchUi.BitmapResource;
        mPlanet = Graphics.createBufferedBitmap({:width => picture.getWidth(), :height => picture.getHeight(), :colorDepth => 16}).get() as Graphics.BufferedBitmap;
        mPlanet.getDc().drawBitmap(0, 0, picture);
        if (far) { mGrows = new Graphics.AffineTransform(); }
        mUp = up;
        mFaces = Math.toRadians(faces).toFloat();
        var seed = 11;
        for (var i = 0; i < OUTLOOK_STARS; i++) {
            seed = (seed * 1103 + 12345) & 0xFFFF;
            mStars.add(TURN * (i + seed / 65536.0) / OUTLOOK_STARS);
            seed = (seed * 1103 + 12345) & 0xFFFF;
            mStars.add(1.4 * seed / 0x10000 - 0.5);
        }
    }

    // Only the stars from one place across the screen to another are drawn from now on.
    function between(left as Float, right as Float, walls as Walls) as Void {
        mFrom = Math.atan((left - walls.middle) / walls.focal).toFloat();
        mSpan = Math.atan((right - walls.middle) / walls.focal).toFloat() - mFrom;
    }

    function draw(dc as Graphics.Dc, walls as Walls) as Void {
        dc.setColor(0x000000, 0x000000);
        dc.fillRectangle(0, 0, dc.getWidth(), dc.getHeight());
        var focal = walls.focal;
        var middle = walls.middle;
        var level = walls.horizon;
        var off = turned(mFaces - walls.heading);
        var stars = mStars;
        var first = ((walls.heading + mFrom) / TURN * OUTLOOK_STARS).toNumber() + OUTLOOK_STARS;
        for (var n = 0; n < OUTLOOK_STARS * mSpan / TURN + 1; n++) {
            var i = (first + n) % OUTLOOK_STARS * 2;
            var way = turned(stars[i] - walls.heading);
            var size = 1 + i % 3;
            dc.setColor(STAR_COLOURS[i / 2 % 3], Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(middle + focal * Math.tan(way), level - focal * stars[i + 1], size, size);
        }
        if (off > 1.35 || off < -1.35) { return; }
        var grows = mGrows;
        if (grows != null) {
            grows.setMatrix([2.0, 0.0, middle + focal * Math.tan(off).toFloat() - mPlanet.getWidth(), 0.0, 2.0, level - mUp * focal - 2 * mPlanet.getHeight() * PLANET_TOP]);
            dc.drawBitmap2(0, 0, mPlanet, {:transform => grows, :filterMode => Graphics.FILTER_MODE_BILINEAR});
            return;
        }
        dc.drawBitmap(middle + focal * Math.tan(off) - mPlanet.getWidth() / 2, level - mUp * focal - mPlanet.getHeight() * PLANET_TOP, mPlanet);
    }

    private function turned(way as Float) as Float {
        return way > Math.PI ? way - TURN : way < -Math.PI ? way + TURN : way;
    }
}
