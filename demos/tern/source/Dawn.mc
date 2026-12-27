import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.WatchUi;

// As in art/dawn.py, which draws all of it.
const DAWN_STEPS = 36;
const DAWN_CELLS = 10;
const DAWN_FLASHES = 3;
const DAWN_FOLDS = 16;
const DAWN_RAYS = 4;
const DAWN_WAVES = 8;
const DAWN_LEVELS = 6;
const DAWN_AIRS = 24 * DAWN_LEVELS;
const DAWN_SHADES = 224;
const DAWN_GLOWS = DAWN_AIRS + DAWN_CELLS * DAWN_FLASHES + DAWN_FOLDS * DAWN_RAYS;
const DAWN_FIRES = 64;
// From which step on the night's lights fade, and by which they are gone.
const DAWN_FADES = 8;
const DAWN_DARK = 16;
const BOLT_MS = 190;
const BOLT_LEAST_MS = 240;
const BOLT_MORE_MS = 700;
const BOLT_COLOURS = [0x2A3050, 0x7078B0, 0xE0E4FF, 0x101428, 0x30365C, 0x7078A8] as Array<Number>;

// A picture of numbers under `many`, which setPalette gives their colours. The watch takes only as many as it was made with.
function numbered(id as ResourceId, many as Number) as Graphics.BufferedBitmap {
    var numbers = [] as Array<Number>;
    for (var i = 0; i < many; i++) { numbers.add((i >> 5) << 21 | ((i >> 2) & 7) << 13 | (i & 3) << 6); }
    var picture = WatchUi.loadResource(id) as WatchUi.BitmapResource;
    var made = Graphics.createBufferedBitmap({:width => picture.getWidth(), :height => picture.getHeight(), :palette => numbers}).get() as Graphics.BufferedBitmap;
    made.getDc().drawBitmap(0, 0, picture);
    return made;
}

// The night over the planet, with its storms and its polar lights, until the sun comes up. At its last step the planet is as Outlook has it.
(:extendedCode)
class Dawn {
    // How high the sun is, from 0 while it is under the rim to 1, and how strong lightning is right now.
    var sun as Float = 0.0;
    var flash as Float = 0.0;
    private var mShade as Graphics.BufferedBitmap;
    private var mGlow as Graphics.BufferedBitmap;
    private var mSun as Graphics.BufferedBitmap;
    private var mShades as Array<Array<Number> >;
    private var mAirs as Array<Array<Number> >;
    // Of each step where the sun's picture is on the planet's, how bright it is and how high the sun is.
    private var mPath as Array<Array<Numeric> >;
    private var mWaves as Array<Array<Number> >;
    private var mFires as Array<Array<Number> >;
    private var mGlows as Array<Number> = [] as Array<Number>;
    // How long the sunrise takes, or 0 before it.
    private var mFor as Number = 0;
    private var mMs as Number = 0;
    private var mStep as Number = -1;
    private var mBolt as Number = 0;
    private var mBoltMs as Number = 0;

    function initialize() {
        mShade = numbered(Rez.Drawables.DawnShade, DAWN_SHADES);
        mGlow = numbered(Rez.Drawables.DawnGlow, DAWN_GLOWS);
        mSun = numbered(Rez.Drawables.DawnSun, DAWN_FIRES);
        mShades = WatchUi.loadResource(Rez.JsonData.DawnShades0) as Array<Array<Number> >;
        mShades.addAll(WatchUi.loadResource(Rez.JsonData.DawnShades1) as Array<Array<Number> >);
        mAirs = WatchUi.loadResource(Rez.JsonData.DawnAirs) as Array<Array<Number> >;
        var sky = WatchUi.loadResource(Rez.JsonData.DawnSky) as Array<Array>;
        mPath = sky[0] as Array<Array<Numeric> >;
        mWaves = sky[1] as Array<Array<Number> >;
        mFires = sky[2] as Array<Array<Number> >;
    }

    function rise(ms as Number) as Void {
        mFor = ms;
        mMs = 0;
    }

    // False once the sun is up.
    function advance(step as Number) as Boolean {
        mMs += step;
        mBoltMs -= step;
        if (mBoltMs < -BOLT_MS) {
            mBolt = Math.rand() % DAWN_CELLS;
            mBoltMs = BOLT_LEAST_MS + Math.rand() % BOLT_MORE_MS;
        }
        return mFor == 0 || mMs < mFor;
    }

    // Over the planet, whose picture's corner is there.
    function draw(dc as Graphics.Dc, x as Float, y as Float) as Void {
        var at = mFor == 0 ? 0.0 : (DAWN_STEPS - 1.0) * mMs / mFor;
        if (at > DAWN_STEPS - 1) { at = DAWN_STEPS - 1.0; }
        var step = at.toNumber();
        var here = mPath[step];
        var next = mPath[step + 1 < DAWN_STEPS ? step + 1 : step];
        var more = at - step;
        sun = (here[3] + (next[3] - here[3]) * more).toFloat();
        if (step != mStep) {
            mStep = step;
            mShade.setPalette(mShades[step]);
            mGlows = mAirs[step].slice(0, null) as Array<Number>;
            for (var i = 0; i < DAWN_CELLS * DAWN_FLASHES + DAWN_FOLDS * DAWN_RAYS; i++) { mGlows.add(0); }
        }
        flash = 0.0;
        if (step < DAWN_DARK) { night(at); }
        mGlow.setPalette(mGlows);
        dc.setBlendMode(Graphics.BLEND_MODE_MULTIPLY);
        dc.drawBitmap(x, y, mShade);
        dc.setBlendMode(Graphics.BLEND_MODE_ADDITIVE);
        dc.drawBitmap(x, y, mGlow);
        if (here[2] > 0) {
            mSun.setPalette(mFires[here[2] as Number]);
            dc.drawBitmap(x + here[0] + (next[0] - here[0]) * more, y + here[1] + (next[1] - here[1]) * more, mSun);
        }
        dc.setBlendMode(Graphics.BLEND_MODE_DEFAULT);
    }

    private function night(at as Float) as Void {
        var left = at < DAWN_FADES ? 1.0 : (DAWN_DARK - 1 - at) / (DAWN_DARK - 1 - DAWN_FADES);
        if (left < 0) { left = 0.0; }
        var glows = mGlows;
        for (var i = 0; i < DAWN_CELLS * DAWN_FLASHES; i++) { glows[DAWN_AIRS + i] = 0; }
        // Each bolt is seen twice.
        if (mBoltMs < 0 && left > 0.4 && (mBoltMs > -70 || mBoltMs < -110)) {
            var first = DAWN_AIRS + mBolt * DAWN_FLASHES;
            var from = mBoltMs > -70 ? 0 : DAWN_FLASHES;
            for (var i = 0; i < DAWN_FLASHES; i++) { glows[first + i] = BOLT_COLOURS[from + i]; }
            flash = from == 0 ? 1.0 : 0.4;
        }
        var out = DAWN_AIRS + DAWN_CELLS * DAWN_FLASHES;
        var ms = mMs / 1000.0;
        for (var i = 0; i < DAWN_FOLDS; i++) {
            var wave = 0.62 + 0.26 * Math.sin(i * 0.9 + ms * 1.7) + 0.16 * Math.sin(i * 2.3 - ms * 2.9);
            var level = (wave * left * (DAWN_WAVES - 1)).toNumber();
            var colours = mWaves[level >= DAWN_WAVES ? DAWN_WAVES - 1 : level];
            for (var k = 0; k < DAWN_RAYS; k++) { glows[out + k] = colours[k]; }
            out += DAWN_RAYS;
        }
    }
}
