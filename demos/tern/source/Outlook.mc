import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.WatchUi;

const OUTLOOK_STARS = 70;
// The planet's top edge, in the view's halves below its middle.
const PLANET_UNDER = 0.10;
const STAR_COLOURS = [0xFFFFFF, 0xB8C8E8, 0x7888A8] as Array<Number>;

// What is outside of the station, so far off that it only turns: stars, and the planet one way.
class Outlook {
    private var mPlanet as Graphics.BitmapType;
    private var mFaces as Float;
    // Of each star which way it is, how high and its colour.
    private var mStars as Array<Float> = [] as Array<Float>;

    function initialize(faces as Number) {
        mPlanet = WatchUi.loadResource(Rez.Drawables.Planet) as WatchUi.BitmapResource;
        mFaces = Math.toRadians(faces).toFloat();
        var seed = 11;
        for (var i = 0; i < OUTLOOK_STARS; i++) {
            seed = (seed * 1103 + 12345) & 0xFFFF;
            mStars.add(TURN * seed / 0x10000);
            seed = (seed * 1103 + 12345) & 0xFFFF;
            mStars.add(1.4 * seed / 0x10000 - 0.5);
        }
    }

    function draw(dc as Graphics.Dc, walls as Walls) as Void {
        dc.setColor(0x000000, 0x000000);
        dc.fillRectangle(0, 0, dc.getWidth(), dc.getHeight());
        var focal = walls.focal;
        var middle = walls.middle;
        var level = walls.horizon;
        var off = turned(mFaces - walls.heading);
        var stars = mStars;
        for (var i = 0; i < stars.size(); i += 2) {
            var way = turned(stars[i] - walls.heading);
            if (way > 0.8 || way < -0.8) { continue; }
            var size = 1 + i % 3;
            dc.setColor(STAR_COLOURS[i / 2 % 3], Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(middle + focal * Math.tan(way), level - focal * stars[i + 1], size, size);
        }
        if (off > 1.35 || off < -1.35) { return; }
        dc.drawBitmap(middle + focal * Math.tan(off) - mPlanet.getWidth() / 2, level + PLANET_UNDER * focal - mPlanet.getHeight() * PLANET_TOP, mPlanet);
    }

    private function turned(way as Float) as Float {
        return way > Math.PI ? way - TURN : way < -Math.PI ? way + TURN : way;
    }
}
