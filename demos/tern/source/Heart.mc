import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// As in art/heartbeat.py.
const HEART_BANDS = 20;
const HEART_LEVELS = 12;
const HEART_BEATS = 64;
const HEART_BEAT_MS = 1600;
const HEART_SLIDES = 4;
const HEART_CELLS = 255;
const HEART_CLIMBS = 0.022;

// The Reactor's heart once it runs. Of each pixel its picture knows how far the light has to go to it, so one list of colours sends a beat through the whole room. Only right from where that picture was made.
(:extendedCode)
class Heart {
    private var mRoom as Graphics.BufferedBitmap;
    private var mFire as Graphics.BufferedBitmap;
    // Where the fire's picture is, from the room's left side and the horizon, and how far down in the room's picture that is.
    private var mAt as Array<Number>;
    private var mWaves as Array<Number>;
    private var mFires as Array<Array<Number> >;
    // Since it started, or -1.
    private var mMs as Number = -1;

    function initialize() {
        mRoom = numbered(Rez.Drawables.HeartBeat, HEART_BANDS * HEART_LEVELS);
        mFire = numbered(Rez.Drawables.HeartFire, HEART_CELLS + 1);
        var from = WatchUi.loadResource(Rez.JsonData.HeartWaves) as Array<Array<Number> >;
        mAt = from[0];
        mWaves = from[1];
        mFires = WatchUi.loadResource(Rez.JsonData.HeartFires) as Array<Array<Number> >;
    }

    function keep() as Array {
        return [mMs];
    }

    function take(a as Array, world as World) as Void {
        mMs = a[0] as Number;
    }

    function start() as Void {
        mMs = 0;
    }

    function advance(step as Number) as Void {
        if (mMs >= 0) { mMs += step; }
    }

    // Over the walls and all that stands before them.
    function draw(dc as Graphics.Dc, walls as Walls) as Void {
        if (mMs < 0) { return; }
        var beat = mMs * HEART_BEATS / HEART_BEAT_MS;
        var from = (HEART_BEATS - beat % HEART_BEATS) % HEART_BEATS * HEART_LEVELS;
        var light = mWaves.slice(from, from + HEART_BANDS * HEART_LEVELS) as Array<Number>;
        // Where the first beat hasn't been yet it is dark.
        for (var i = (beat + 1) * HEART_LEVELS; i < HEART_BANDS * HEART_LEVELS; i++) { light[i] = 0; }
        mRoom.setPalette(light);
        beat = beat % HEART_BEATS;
        var hot = beat < 14 ? 3 : beat < 22 ? 2 : beat < 34 ? 3 : beat < 44 ? 2 : 1;
        var climbed = (mMs * HEART_CLIMBS * HEART_SLIDES).toNumber() % (HEART_CELLS * HEART_SLIDES);
        var cell = climbed / HEART_SLIDES;
        var fire = mFires[hot * HEART_SLIDES + climbed % HEART_SLIDES].slice(cell, cell + HEART_CELLS) as Array<Number>;
        fire.add(0);
        mFire.setPalette(fire);
        dc.setBlendMode(Graphics.BLEND_MODE_ADDITIVE);
        dc.drawBitmap(0, walls.horizon - mAt[2], mRoom);
        dc.drawBitmap(mAt[0], walls.horizon + mAt[1], mFire);
        dc.setBlendMode(Graphics.BLEND_MODE_DEFAULT);
    }
}
