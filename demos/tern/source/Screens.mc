import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.WatchUi;

const NAME = "TERN";
const AMBER = 0xFFB040;
const GREEN = 0x60F088;
const OUT = 0x302820;
const DIM_AMBER = 0x5A3C18;
const BLACK = 0x08080C;
// The sleepers' lamps along the top of the round screen.
const LAMPS_FROM = -52;
const LAMPS_APART = 104.0 / (HULL_LAMPS - 1);
const LAMPS_OUT = 0.42;
const LAMP_PIXELS = 9;
const LAMP_TURNS_MS = 250;
const LAMP_FALLS = 0.0009;
const HAND_X = 0.8;
const HAND_Y = 0.2;
const HAND_PRESS_MS = 260.0;
const BARS = 7;
// Two faint arrows show where a finger strafes, until it has done so for a while.
const ARROWS = 0x7A8088;
const ARROWS_FOR_MS = 45000;
const STRAFED_MS = 1200;
const SPACE = 0x04050A;
const STARS = 40;
const SPACE_FADES_MS = 500;
// Where the middle of the gun's drum is, of the screen, so that the gun leaves by the lower right.
const DRUM_ACROSS = 0.53;
const DRUM_DOWN = 0.755;
const SHOT_KICK = 14;
const GUN_IN_DARK = 0.35;
// Both numbers are on the gun's left.
const NUMBERS_ACROSS = 0.2;
const HEALTH_DOWN = 0.64;
const LOADS_DOWN = 0.72;

// The title, the cards and what a story lays over the view.
class Screens extends Overlay {
    private var mPlanet as WatchUi.BitmapResource?;
    private var mStation as Graphics.BufferedBitmap?;
    private var mTurn as Graphics.AffineTransform = new Graphics.AffineTransform();
    // Of the gun, which is darker in a dark room.
    private var mTint as Number = 0xFFFFFF;
    private var mStrafed as Number = 0;
    private var mWas as Number = 0;

    function initialize(width as Number, height as Number) {
        Overlay.initialize(width, height);
        mHealthAcross = NUMBERS_ACROSS;
        mHealthDown = HEALTH_DOWN;
        mLoadsAcross = NUMBERS_ACROSS;
        mLoadsDown = LOADS_DOWN;
    }

    function forget() as Void {
        Overlay.forget();
        mPlanet = null;
        mStation = null;
    }

    function loading(dc as Graphics.Dc, view as Stage, part as Float) as Void {
        dc.setColor(0x000000, 0x000000);
        dc.clear();
        if (view.at == AT_TITLE) {
            title(dc, view);
        } else {
            text(dc, 0.44, Graphics.FONT_SMALL, levelNames()[view.number], PALE);
        }
        dc.setColor(AMBER, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(mWidth * 0.3, mHeight * 0.62, mWidth * 0.4 * part, 6);
    }

    function over(dc as Graphics.Dc, view as Stage, w as World, kit as Kit, lights as Lights) as Void {
        var at = view.at;
        var story = w.script as Story;
        if (at == AT_PLAY && story.scene != null) {
            tell(dc, w, story, (view as TernView).holes);
            return;
        }
        if (at != AT_DEAD && at != AT_TITLE && w.armed && !story.rides) {
            var bright = (view.walls as Walls).bright;
            mTint = bright < 1 ? dimmed(0xFFFFFF, GUN_IN_DARK + (1 - GUN_IN_DARK) * bright) : 0xFFFFFF;
            weapon(dc, w, kit, lights);
        }
        if (at == AT_PLAY) {
            if (!story.rides) { hud(dc, w, kit); }
            tell(dc, w, story, (view as TernView).holes);
            if (story.hand) { hand(dc, w, kit); }
            if (w.level.number == 0) { arrows(dc, w); }
        } else if (at == AT_TITLE) {
            title(dc, view);
        } else if (at == AT_PAUSE) {
            var sound = view.sound;
            card(dc, "PAUSED", "START  GO ON", "DOWN  SOUND " + (sound == null || sound.on ? "ON" : "OFF"), "BACK  TITLE", PALE);
        } else if (at == AT_DEAD) {
            card(dc, "NO PULSE", w.level.name, "", "START  TRY AGAIN", 0xFF4030);
        } else {
            card(dc, "END OF THE LINE", "TIME " + clock(view.pastMs), (view as TernView).holes == 0 ? "NO HOLES IN THE HULL" : (view as TernView).holes + ((view as TernView).holes == 1 ? " HOLE" : " HOLES") + " IN THE HULL", "START  TITLE", AMBER);
        }
    }

    protected function drawGun(dc as Graphics.Dc, w as World, kit as Kit, drop as Float, lights as Lights) as Void {
        var x = mWidth * DRUM_ACROSS + Math.sin(w.stride * 3.2).toFloat() * 9;
        var y = mHeight * DRUM_DOWN + (Math.sin(w.stride * 6.4).toFloat() + 1) * 4 + (w.flash > 0 ? SHOT_KICK : 0) + drop;
        if (w.flash > 0) { lights.flash(dc, x, y - DRUM_TALL / 2); }
        held(dc, kit, x, y);
    }

    // The same gun, whose drum turns violet with a charge in it and dark without one.
    protected function launcher(dc as Graphics.Dc, w as World, kit as Kit, drop as Float) as Void {
        var since = w.sinceLaunch;
        var kick = since < KICK_MS ? 1 - since / KICK_MS : 0.0;
        var x = mWidth * DRUM_ACROSS + Math.sin(w.stride * 3.2).toFloat() * 9;
        var y = mHeight * DRUM_DOWN + (Math.sin(w.stride * 6.4).toFloat() + 1) * 4 + drop + KICK * kick;
        held(dc, kit, x, y);
        dc.drawBitmap(x - DRUM_WIDE / 2, y - DRUM_TALL / 2, kit.sprites[w.rockets > 0 && since >= ROCKET_RELOAD_MS ? SPRITE_LAUNCHER1 : SPRITE_LAUNCHER0]);
    }

    private function held(dc as Graphics.Dc, kit as Kit, x as Float, y as Float) as Void {
        mTurn.initialize();
        mTurn.translate(x - DRUM_WIDE / 2 - DRUM_LEFT, y - DRUM_TALL / 2 - DRUM_TOP);
        dc.drawBitmap2(0, 0, kit.sprites[SPRITE_GUN], {:transform => mTurn, :tintColor => mTint});
    }

    // What a scene shows over the view, some of which goes on after it.
    private function tell(dc as Graphics.Dc, w as World, story as Story, holes as Number) as Void {
        if (story.spaceFor > 0) { space(dc, story); }
        if (story.blinkMs >= 0) { blink(dc, story); }
        if (story.crewFor > 0) { crew(dc, story, holes); }
        if (story.wordsFor > 0) { broken(dc, w, story); }
        if (story.captionFor > 0) { text(dc, 0.42, Graphics.FONT_MEDIUM, story.caption, PALE); }
    }

    // Two lids that meet in the middle.
    private function blink(dc as Graphics.Dc, story as Story) as Void {
        var lids = story.lids;
        var ms = story.blinkMs;
        var open = ms < lids[0] ? 1 - ms.toFloat() / lids[0] : ms < lids[0] + lids[1] ? 0.0 : (ms - lids[0] - lids[1]).toFloat() / lids[2];
        var tall = mHeight / 2 * (1 - open);
        dc.setColor(0x000000, 0x000000);
        dc.fillRectangle(0, 0, mWidth, tall);
        dc.fillRectangle(0, mHeight - tall, mWidth, tall + 1);
    }

    // Tern, turning before its planet.
    private function space(dc as Graphics.Dc, story as Story) as Void {
        if (mPlanet == null) {
            mPlanet = WatchUi.loadResource(Rez.Drawables.Planet) as WatchUi.BitmapResource;
            var picture = WatchUi.loadResource(Rez.Drawables.Station) as WatchUi.BitmapResource;
            var kept = Graphics.createBufferedBitmap({:width => picture.getWidth(), :height => picture.getHeight(), :alphaBlending => Graphics.ALPHA_BLENDING_PARTIAL}).get() as Graphics.BufferedBitmap;
            kept.getDc().drawBitmap(0, 0, picture);
            mStation = kept;
        }
        var gone = story.spaceMs - story.spaceFor;
        var part = gone.toFloat() / story.spaceMs;
        dc.setColor(SPACE, SPACE);
        dc.clear();
        dc.setColor(0xC8D0E0, Graphics.COLOR_TRANSPARENT);
        for (var i = 0; i < STARS; i++) { dc.fillRectangle(i * 137 % 454 * mWidth / 454, i * 211 % 449 * mHeight / 454, 1 + i % 3, 1 + i % 3); }
        var planet = mPlanet as WatchUi.BitmapResource;
        var wide = 1.5 * mWidth / planet.getWidth().toFloat();
        mTurn.setMatrix([wide, 0.0, mWidth * (-0.25 - 0.05 * part), 0.0, wide, mHeight * (0.44 - 0.06 * part)]);
        dc.drawBitmap2(0, 0, planet, {:transform => mTurn, :filterMode => Graphics.FILTER_MODE_BILINEAR});
        var station = mStation as Graphics.BufferedBitmap;
        var scale = 0.55 + 0.45 * part;
        mTurn.initialize();
        mTurn.translate(mWidth * (0.6 - 0.06 * part), mHeight * (0.36 + 0.06 * part));
        mTurn.rotate(0.5 + gone / 5200.0);
        mTurn.scale(scale, scale);
        mTurn.translate(-station.getWidth() / 2.0, -station.getHeight() / 2.0);
        dc.drawBitmap2(0, 0, station, {:transform => mTurn, :filterMode => Graphics.FILTER_MODE_BILINEAR});
        if (story.spaceFor <= 40) {
            mPlanet = null;
            mStation = null;
        }
    }

    // The sleepers' lamps: green to amber in the opening, and later one of them that drops for each hole.
    private function crew(dc as Graphics.Dc, story as Story, before as Number) as Void {
        var turned = story.crewMs == 0 ? HULL_LAMPS : (story.crewMs - story.crewFor) / LAMP_TURNS_MS;
        var gone = before + story.made;
        var since = LAMP_DROPS_MS - story.crewFor;
        for (var i = 0; i < HULL_LAMPS; i++) {
            var way = Math.toRadians(LAMPS_FROM + LAMPS_APART * i);
            var x = mWidth / 2 + mWidth * LAMPS_OUT * Math.sin(way);
            var y = mHeight / 2 - mHeight * LAMPS_OUT * Math.cos(way);
            var colour = i < turned ? AMBER : GREEN;
            if (story.crewMs == 0 && i < gone) {
                dc.setColor(OUT, Graphics.COLOR_TRANSPARENT);
                dc.fillCircle(x, y, LAMP_PIXELS);
                if (i < gone - 1) { continue; }
                y += LAMP_FALLS * since * since / 10;
                colour = since / 120 % 3 == 2 ? OUT : AMBER;
            }
            dc.setColor(BLACK, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(x, y, LAMP_PIXELS + 3);
            dc.setColor(colour, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(x, y, LAMP_PIXELS);
        }
    }

    // One of the Keeper's screens: the half that can be read, then the half that can't.
    private function broken(dc as Graphics.Dc, w as World, story as Story) as Void {
        var top = mHeight * 0.27;
        dc.setColor(BLACK, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(mWidth * 0.14, top, mWidth * 0.72, mHeight * 0.46);
        dc.setColor(DIM_AMBER, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(3);
        dc.drawRectangle(mWidth * 0.14, top, mWidth * 0.72, mHeight * 0.46);
        dc.setPenWidth(1);
        var say = story.words;
        var cut = say.find("\n");
        text(dc, 0.3, Graphics.FONT_SMALL, cut == null ? say : say.substring(0, cut) as String, AMBER);
        if (cut != null) { text(dc, 0.42, Graphics.FONT_SMALL, say.substring(cut + 1, null) as String, AMBER); }
        // It flickers, and never all of it at once.
        var flick = w.ms / 90;
        if (flick % 7 < 5) { text(dc, 0.58, Graphics.FONT_TINY, story.lost, DIM_AMBER); }
        dc.setColor(BLACK, Graphics.COLOR_TRANSPARENT);
        for (var i = 0; i < BARS; i++) {
            var x = mWidth * (0.17 + 0.1 * i + 0.012 * (i * 5 % 3));
            var wide = mWidth * (0.035 + 0.02 * ((i + flick / 7) % 3));
            dc.fillRectangle(x, mHeight * 0.57, wide, mHeight * 0.13);
        }
        dc.fillRectangle(mWidth * 0.15, mHeight * 0.625, mWidth * 0.7, 4);
        dc.setColor(0x8A8478, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(mWidth * 0.2, mHeight * 0.72, mWidth * 0.47, mHeight * 0.535);
        dc.drawLine(mWidth * 0.47, mHeight * 0.535, mWidth * 0.86, mHeight * 0.6);
        dc.drawLine(mWidth * 0.47, mHeight * 0.535, mWidth * 0.6, mHeight * 0.73);
    }

    // Beside the button that it presses.
    private function hand(dc as Graphics.Dc, w as World, kit as Kit) as Void {
        var picture = kit.sprites[SPRITE_HAND];
        var press = 5 * Math.sin(w.ms / HAND_PRESS_MS).toFloat();
        var x = mWidth * HAND_X;
        var y = mHeight * HAND_Y;
        dc.setColor(BLACK, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x, y, picture.getHeight() * 0.62);
        dc.setColor(GREEN, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(3);
        dc.drawCircle(x, y, picture.getHeight() * 0.62 + press / 2);
        dc.setPenWidth(1);
        dc.drawBitmap(x - picture.getWidth() / 2, y - picture.getHeight() / 2 + press, picture);
    }

    private function arrows(dc as Graphics.Dc, w as World) as Void {
        if (w.ms > ARROWS_FOR_MS || mStrafed > STRAFED_MS) { return; }
        if (w.strafe != 0 && w.ms > mWas) { mStrafed += w.ms - mWas; }
        mWas = w.ms;
        dc.setColor(ARROWS, Graphics.COLOR_TRANSPARENT);
        var y = mHeight * 0.89;
        for (var way = -1; way < 2; way += 2) {
            var x = mWidth * (0.5 + 0.21 * way);
            dc.fillPolygon([[x + 14 * way, y], [x - 4 * way, y - 13], [x - 4 * way, y + 13]] as Array<Graphics.Point2D>);
            dc.fillRectangle(way > 0 ? x - 18 : x + 4, y - 4, 14, 8);
        }
    }

    private function title(dc as Graphics.Dc, view as Stage) as Void {
        text(dc, 0.09, Graphics.FONT_LARGE, NAME, PALE);
        dc.setColor(BLACK, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(0, mHeight * 0.245, mWidth, mHeight * 0.195);
        text(dc, 0.25, Graphics.FONT_SMALL, view.offer, AMBER);
        text(dc, 0.355, Graphics.FONT_XTINY, "UP / DOWN  CHOOSE", PALE);
        text(dc, 0.74, Graphics.FONT_SMALL, "START TO PLAY", PALE);
    }

    private function card(dc as Graphics.Dc, title as String, first as String, second as String, third as String, colour as Number) as Void {
        dc.setColor(BLACK, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(0, mHeight * 0.24, mWidth, mHeight * 0.52);
        dc.setColor(colour, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(0, mHeight * 0.24, mWidth, 4);
        dc.fillRectangle(0, mHeight * 0.76, mWidth, 4);
        text(dc, 0.26, Graphics.FONT_MEDIUM, title, colour);
        text(dc, 0.42, Graphics.FONT_TINY, first, PALE);
        if (second.length() > 0) { text(dc, 0.52, Graphics.FONT_TINY, second, PALE); }
        text(dc, 0.63, Graphics.FONT_TINY, third, AMBER);
    }

    private function clock(ms as Number) as String {
        return (ms / 60000) + ":" + (ms / 1000 % 60).format("%02d");
    }
}
