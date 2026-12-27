import Toybox.Attention;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

const PUNCH_HOLDS_MS = 40;
const PUNCH_MS = 260.0;
const FLASHES_MS = 95;
// Of each drum's kick: pixels down and to the right, radians it turns, and how much larger the gun gets as it comes back at the player.
const PUNCHES = [[26.0, 5.0, 0.075, 0.09], [44.0, 8.0, 0.09, 0.13], [9.0, 0.0, -0.05, 0.03], [38.0, 8.0, 0.105, 0.13], [17.0, 3.0, 0.035, 0.05], [-7.0, 0.0, 0.13, 0.0]] as Array<Array<Float> >;
// How strong each drum's buzz is and how many ms it lasts.
const BUZZES = [[65, 45], [80, 65], [40, 35], [85, 60], [35, 40], [30, 30]] as Array<Array<Number> >;
const BUZZ_GAP_MS = 40;
const FLASH_POINTS = 6;
const FLASH_LONG = 88.0;
const FLASH_GLOW = 230.0;
const FLASH_COLOURS = [0xFF9A28, 0xE860FF, 0x38A0FF, 0xFFB038, 0x40F090, 0x90B8FF] as Array<Number>;
const FLASH_CORES = [0xFFF6D0, 0xFFF0FF, 0xF4FCFF, 0xFFF8DC, 0xE8FFF0, 0xF4F8FF] as Array<Number>;

const HITS_MOST = 7;
const HIT_BURSTS_MS = 420;
const HIT_SPARKS = 7;
const DENT_POINTS = 8;
const HIT_GLOWS = 0.5;
// Until then the flash hides the dent.
const HIT_BLINDS_MS = 60;
// Smaller dents than this are round.
const RAGGED_FROM = 5;
const HIT_LEAST = 95.0;
const HIT_COOLS_MS = 1700.0;
const HIT_LASTS_MS = 7000;
const TICKS_MS = 170;
const HIT_SPARK = [0xFFB040, 0xE860FF, 0x60C0FF, 0xFFB040, 0x60FF98, 0x90B8FF] as Array<Number>;

// How the gun jumps in the player's hand.
class Punch {
    var drum as Number = GUN;
    // Below 0 until the first frame that shows it, however long that takes.
    private var mSince as Number = 9999;
    private var mWay as Number = 1;
    private var mBuzz as Array<Array<Attention.VibeProfile> > = [] as Array<Array<Attention.VibeProfile> >;

    function initialize() {
        if (!(Attention has :vibrate)) { return; }
        for (var i = 0; i < BUZZES.size(); i++) {
            var one = new Attention.VibeProfile(BUZZES[i][0], BUZZES[i][1]);
            mBuzz.add([one] as Array<Attention.VibeProfile>);
            mBuzz.add([one, new Attention.VibeProfile(0, BUZZ_GAP_MS), one] as Array<Attention.VibeProfile>);
        }
    }

    // `lands` is felt as a second knock.
    function start(drum_ as Number, lands as Boolean, way as Number) as Void {
        drum = drum_;
        mSince = -1;
        mWay = way;
        if (mBuzz.size() > 0) { Attention.vibrate(mBuzz[2 * drum + (lands ? 1 : 0)]); }
    }

    function advance(step as Number) as Void {
        mSince = mSince < 0 ? 0 : mSince + step;
    }

    // 1 as it goes off, then past its rest and back to 0.
    private function part() as Float {
        if (mSince < PUNCH_HOLDS_MS) { return 1.0; }
        var u = (mSince - PUNCH_HOLDS_MS) / PUNCH_MS;
        return u >= 1 ? 0.0 : ((1 - u) * (1 - 1.9 * u)).toFloat();
    }

    function down() as Float {
        return PUNCHES[drum][0] * part();
    }

    function aside() as Float {
        // The arc shakes it.
        return drum == ARC && mSince < PUNCH_MS ? (mSince / 35 % 2 * 6 - 3).toFloat() : PUNCHES[drum][1] * part();
    }

    function turn() as Float {
        return PUNCHES[drum][2] * mWay * part();
    }

    function grow() as Float {
        return 1 + PUNCHES[drum][3] * part();
    }

    function flashes() as Boolean {
        return mSince < FLASHES_MS && drum != LINKER;
    }

    // The fire round a muzzle, seen past the gun's head.
    function flash(dc as Graphics.Dc, lights as Lights, x as Float, y as Float) as Void {
        lights.gleam(dc, x, y, FLASH_GLOW, dimmed(FLASH_COLOURS[drum], mSince < PUNCH_HOLDS_MS ? 1.0 : 0.6));
        var long = mSince < PUNCH_HOLDS_MS ? FLASH_LONG : FLASH_LONG * 0.7;
        if (drum == ARC) { return; }
        star(dc, x, y, long, FLASH_COLOURS[drum]);
        star(dc, x, y, long * 0.66, FLASH_CORES[drum]);
    }

    private function star(dc as Graphics.Dc, x as Float, y as Float, long as Float, colour as Number) as Void {
        var points = [] as Array<Graphics.Point2D>;
        for (var i = 0; i < 2 * FLASH_POINTS; i++) {
            var way = Math.PI * i / FLASH_POINTS + 0.2;
            var far = i % 2 == 1 ? long * 0.5 : long * (0.72 + (Math.rand() & 255) / 720.0);
            points.add([x + far * Math.sin(way), y - far * Math.cos(way)] as Graphics.Point2D);
        }
        dc.setColor(colour, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(points);
    }
}

// Where a shot landed: sparks, and on a wall a dent that glows until it is cold.
class Hit {
    var x as Float;
    var y as Float;
    var z as Float;
    var age as Number = 0;
    private var mDrum as Number;
    // Which way the wall faces, or null for what keeps no dent.
    private var mFacesX as Number?;
    private var mFacesY as Number = 0;
    private var mSeed as Number;
    // One of a handful does for all of them.
    private var mGlows as Boolean;

    function initialize(x_ as Float, y_ as Float, z_ as Float, drum as Number, side as Number, glows as Boolean) {
        mGlows = glows;
        x = x_;
        y = y_;
        z = z_;
        mDrum = drum;
        mSeed = Math.rand() & 255;
        if (side < 0) { return; }
        mFacesX = FACES_X[side];
        mFacesY = FACES_Y[side];
    }

    function gone() as Boolean {
        return age > (mFacesX == null ? HIT_BURSTS_MS : HIT_LASTS_MS);
    }

    function show(dc as Graphics.Dc, lights as Lights, at as Array<Float>, scale as Float, sin as Float, cos as Float) as Void {
        var facesX = mFacesX;
        var small = mDrum == RIVETS ? 0.6 : 1.0;
        if (facesX != null && age > HIT_BLINDS_MS) { dent(dc, lights, at, scale * small, (facesX * sin + mFacesY * cos).abs()); }
        if (age >= HIT_BURSTS_MS) { return; }
        // Those far off are still to be seen.
        if (scale < HIT_LEAST) { scale = HIT_LEAST; }
        var part = age.toFloat() / HIT_BURSTS_MS;
        if (part < HIT_GLOWS && mGlows) { lights.gleam(dc, at[0], at[1], scale * 0.9, dimmed(HIT_SPARK[mDrum], 1 - part / HIT_GLOWS)); }
        if (part < 0.2) {
            dc.setColor(FLASH_CORES[mDrum], Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(at[0], at[1], scale * 0.07 * small + 2);
        }
        dc.setColor(part < 0.4 ? FLASH_CORES[mDrum] : HIT_SPARK[mDrum], Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(part < 0.4 ? 3 : 2);
        // Even in the first frame they are some way out.
        var t = 0.05 + age / 1000.0;
        var many = mDrum == RIVETS ? 2 : HIT_SPARKS;
        for (var i = 0; i < many; i++) {
            var way = TURN * i / many + mSeed;
            var speed = scale * (0.9 + (mSeed * (i + 3) & 127) / 140.0);
            var goesX = speed * Math.sin(way);
            var goesY = -speed * (0.35 + 0.8 * Math.cos(way));
            var falls = scale * 3.2 * t * t;
            var past = t * 0.62;
            dc.drawLine(at[0] + goesX * t, at[1] + goesY * t + falls, at[0] + goesX * past, at[1] + goesY * past + scale * 3.2 * past * past);
        }
        dc.setPenWidth(1);
    }

    private function dent(dc as Graphics.Dc, lights as Lights, at as Array<Float>, scale as Float, faces as Float) as Void {
        var tall = scale * 0.055 + 1.5;
        var hot = 1 - age / HIT_COOLS_MS;
        if (hot > 0 && mGlows && age > HIT_GLOWS * HIT_BURSTS_MS) { lights.gleam(dc, at[0], at[1], scale * 0.42, dimmed(mDrum == ARC ? 0x3060C0 : 0xC04810, hot)); }
        var core = hot <= 0 ? 0x040404 : dimmed(mDrum == ARC ? 0x90D8FF : hot > 0.6 ? 0xFFD060 : 0xFF6418, hot > 0.6 ? 1.0 : hot + 0.3);
        if (mDrum == RIVETS || tall < RAGGED_FROM) {
            dc.setColor(0x14100E, Graphics.COLOR_TRANSPARENT);
            dc.fillEllipse(at[0], at[1], tall * faces + 1, tall);
            dc.setColor(core, Graphics.COLOR_TRANSPARENT);
            dc.fillEllipse(at[0], at[1], 0.55 * tall * faces + 1, 0.55 * tall);
            return;
        }
        ragged(dc, at[0], at[1], tall * 1.1, faces, 0x14100E, 0);
        ragged(dc, at[0], at[1], tall * 0.6, faces, core, 3);
    }

    // Torn metal, in the same shape for as long as it is there.
    private function ragged(dc as Graphics.Dc, x as Float, y as Float, tall as Float, faces as Float, colour as Number, from as Number) as Void {
        var points = [] as Array<Graphics.Point2D>;
        for (var i = 0; i < DENT_POINTS; i++) {
            var way = TURN * i / DENT_POINTS;
            var far = tall * (0.7 + (mSeed * (i + 5 + from) * 29 & 127) / 230.0);
            points.add([x + far * (faces * 0.95 + 0.05) * Math.sin(way), y - far * Math.cos(way)] as Graphics.Point2D);
        }
        dc.setColor(colour, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(points);
    }
}
