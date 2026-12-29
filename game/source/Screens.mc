import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.WatchUi;

const AMBER = 0xFFB040;
const GREEN = 0x60F088;
const OUT = 0x302820;
const BLACK = 0x08080C;
const DESIGN_WIDE = 466.0;
const WHITE = 0xFFFFFF;
const INK = 0x000000;
const LIT = 0xEEEEEE;
const QUIET = 0xAEB8BC;
const SLATE = 0x7F8C8E;
const DISC = 0x465054;
const DISC_PICKED = 0x404B4D;
const FADED = 0xA5B0B4;
const PANEL = 0xA9BCC1;
const PANEL_GROUND = 0xC7101517;
const LIGHT = 0x294440;
const LIGHT_EDGE = 0xA8F0C6;
const LIGHT_OUT = 0x263333;
const LIGHT_OUT_EDGE = 0x47625A;
const GROUND = 0x151B1E;
const SCRIM = 0xD6151B1E;
const HEADING_AT = 45;
const HEADING_ASIDE = 12;
const COUNT_AT = 425;
const MAP_NAME_AT = 60;
const LOGO_AT = 26;
const PILL_SLIDES_MS = 140;
const PILL_JUMPS_AFTER_MS = 400;
const TITLE_PILL = 46;
const TITLE_ASIDE = 26;
const PAUSE_PILL = 41;
const PAUSE_ASIDE = 24;
const ICON_WIDE = 24;
const ICON_APART = 12;
const DISC_ACROSS = 86;
const DISC_ROUND = 17;
const SHORT_AT = 422;
const NAME_ACROSS = 115;
const PLAYS_ACROSS = 385;
const HERE_ACROSS = 357;
// The buttons on the edge of the screen that shows the controls.
const BUTTON_OUT = 225;
const BUTTON_WORDS_OUT = 204;
const BUTTON_THICK = 12;
const BUTTON_HALF = 7;
const BUTTON_LEANS = 0.12;
const BUTTON_LINE = 30;
const CODES_ASIDE = 97;
const CODES_FROM = 118;
const CODES_NAMED = 326;
// What each control does has one colour, on both pages.
const WALKS = 0x23704A;
const TURNS = 0x285F9C;
const WALKS_AND_TURNS = 0x1F7480;
const SIDESTEPS = 0x8C5A14;
const STEPS_BACK = 0x7A438F;
const FIRES = 0xC2452E;
const PAUSES = 0x7F8C8E;
const AREA_SOLID = 0xE0000000;
const AREA_GAP = 2;
const AREA_BEND_OUT = 126;
const AREA_TURN_OUT = 154;
const AREA_SIDE_OUT = 118;
const AREA_STEP_OUT = 108;
const LIGHTS = 12;
const LIGHT_WIDE = 14;
const LIGHT_HIGH = 12;
const LIGHT_APART = 5;
const PLATE_WIDE = 320;
const PLATE_ASIDE = 18;
const PLATE_ABOVE = 10;
const PLATE_ROUND = 14;
const PLATE_LINE = 29;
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
const GRIP_WIDE = 0.3;
const SIGN_OPENS_MS = 160;
const LETTER_MS = 28;
const SIGN_MIDDLE = 0.45;
const SUBTITLE_DOWN = 0.195;
const SUBTITLE_UNDER_HINT = 0.3;
const SUBTITLE_AT_FOOT = 0.68;
// How dark the film gets behind its last words, of 255.
const WORDS_DIM = 150;
const SUBTITLE_APART = 0.062;
const STRIP_ASIDE = 7;
// Two faint arrows show where a finger strafes, until it has done so for a while.
const ARROWS = 0x757575;
const ARROWS_FOR_MS = 45000;
const STRAFED_MS = 1200;
// The opening's picture of the station comes nearer, towards this place in it.
const OUTSIDE_FROM = 1.0;
const OUTSIDE_TO = 1.35;
const NEARS_ACROSS = 0.3;
const NEARS_DOWN = 0.75;
const SPACE_FADES_MS = 500;
// Where the gun's head is, of the screen, so that the gun leaves by the lower right.
const DRUM_ACROSS = 0.53;
const DRUM_DOWN = 0.755;
// The pictures that each weapon needs.
const HEADS_OF = [[HEAD_BOLTS], [HEAD_CHARGES, HEAD_SPENT], [HEAD_ARC], [HEAD_RIVETS], [HEAD_FLARES], [HEAD_LINKBLUE, HEAD_LINKORANGE]] as Array<Array<Number> >;
const LOWERED = 0.35;
const PLAIN_TO = 1.012;
const GUN_IN_DARK = 0.35;
const GUN_BY_LANTERN = 0.6;
// Both numbers are on the gun's left.
const NUMBERS_ACROSS = 0.2;
const HEALTH_DOWN = 0.64;
const LOADS_DOWN = 0.72;

// Of the red arc on the side of a hit, in degrees.
const HIT_HALF = 38;
const TIMED = 16;
// So many frames go in one line of a debug build's log.
const LOGGED = 64;
const CALL_MS = 1800;
const BEAT_MS = 350;
const RIPPLE_MS = 900;

// The title, the cards and what a story lays over the view.
class Screens extends Overlay {
    // The subtitle that is shown, and a picture of each of its rows.
    private var mSaid as String = "";
    private var mLabel as Graphics.BufferedBitmap?;
    private var mSubtitle as Array<Graphics.BufferedBitmap> = [] as Array<Graphics.BufferedBitmap>;
    private var mTimes as Array<Number> = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0] as Array<Number>;
    private var mTimed as Number = 0;
    private var mTimedAt as Number = 0;
    private var mLogs as Array<Number> = [0, 0, 0] as Array<Number>;
    private var mLoggedAt as Number = 0;
    private var mTimeWords as String = "";
    private var mOutside as WatchUi.BitmapResource?;
    private var mLogo as WatchUi.BitmapResource?;
    private var mCodes as Array<WatchUi.BitmapResource>?;
    private var mBehind as WatchUi.BitmapResource?;
    private var mBehindIs as ResourceId?;
    private var mBody as Graphics.FontType;
    private var mStrong as Graphics.FontType;
    private var mRow as Graphics.FontType;
    private var mIcons as Graphics.FontType;
    private var mPlate as Graphics.FontType;
    private var mHead as Graphics.FontType;
    private var mBig as Graphics.FontType;
    private var mPillFromTo as Array<Float> = [0.0, 0.0, 0.0, 0.0] as Array<Float>;
    private var mSlidesAt as Number = 0;
    private var mPillDrawnAt as Number = -PILL_JUMPS_AFTER_MS;
    private var mTurn as Graphics.AffineTransform = new Graphics.AffineTransform();
    // Of the gun, which is darker in a dark room.
    private var mTint as Number = 0xFFFFFF;
    // How it is turned and how large it is while it jumps.
    private var mLean as Float = 0.0;
    private var mGrow as Float = 1.0;
    // Those of the gun's pictures that may soon be seen, as all of them would take a level's room.
    private var mHeld as Dictionary<Number, Graphics.BufferedBitmap> = {} as Dictionary<Number, Graphics.BufferedBitmap>;
    private var mStrafed as Number = 0;
    private var mWas as Number = 0;

    function initialize(width as Number, height as Number) {
        Overlay.initialize(width, height);
        mHealthAcross = NUMBERS_ACROSS;
        mHealthDown = HEALTH_DOWN;
        mLoadsAcross = NUMBERS_ACROSS;
        mLoadsDown = LOADS_DOWN;
        mBody = WatchUi.loadResource(Rez.Fonts.Body) as WatchUi.FontResource;
        mStrong = WatchUi.loadResource(Rez.Fonts.Strong) as WatchUi.FontResource;
        mRow = WatchUi.loadResource(Rez.Fonts.Row) as WatchUi.FontResource;
        mIcons = WatchUi.loadResource(Rez.Fonts.Icons) as WatchUi.FontResource;
        mPlate = WatchUi.loadResource(Rez.Fonts.Plate) as WatchUi.FontResource;
        mHead = WatchUi.loadResource(Rez.Fonts.Head) as WatchUi.FontResource;
        mBig = WatchUi.loadResource(Rez.Fonts.Big) as WatchUi.FontResource;
        mFigures = WatchUi.loadResource(Rez.Fonts.Figures) as WatchUi.FontResource;
        mBanners = mBody;
    }

    function forget() as Void {
        Overlay.forget();
        mLogo = null;
        mCodes = null;
        mBehind = null;
        mBehindIs = null;
        mSaid = "";
        mSubtitle = [] as Array<Graphics.BufferedBitmap>;
        mHeld = {} as Dictionary<Number, Graphics.BufferedBitmap>;
    }

    function loading(dc as Graphics.Dc, view as Stage, part as Float) as Void {
        dc.setColor(GROUND, GROUND);
        dc.clear();
        // The whole of it is there once the first frame is drawn, which may have needed the picture.
        if (part < 1) { mOutside = null; }
        fetched([HEAD_BOLTS] as Array<Number>);
        line(dc, 205, mHead, levelNames()[view.number], LIT);
        bar(dc, part);
    }

    function ready(dc as Graphics.Dc, w as World) as Boolean {
        var drums = w.carries;
        var next = drums[(drums.indexOf(w.weapon) + 1) % drums.size()];
        if (fetched(HEADS_OF[w.weapon].slice(0, null).addAll(HEADS_OF[next]))) { return true; }
        if (made(DRUM_NAMES[next], PALE)) {
            if (next == LINKER || made(loadsOf(w, next).toString(), countColour(loadsOf(w, next), next))) { return false; }
            count(dc, loadsOf(w, next), next);
            return true;
        }
        words(dc, mBanners, DRUM_NAMES[next], PALE);
        return true;
    }

    // Lets go of the heads that aren't `wanted` and gets one picture that is, or returns false when all are there.
    private function fetched(wanted as Array<Number>) as Boolean {
        var held = mHeld.keys() as Array<Number>;
        for (var i = 0; i < held.size(); i++) {
            if (held[i] != HELD_BODY && wanted.indexOf(held[i] % HELD_LIT) < 0) { mHeld.remove(held[i]); }
        }
        for (var i = 0; i < wanted.size(); i++) {
            for (var k = wanted[i]; k < HELD_BODY; k += HELD_LIT) {
                if (!mHeld.hasKey(k) && picture(k) != null) { return true; }
            }
        }
        return !mHeld.hasKey(HELD_BODY) && picture(HELD_BODY) != null;
    }

    // Null for what shines on a head on which nothing does.
    private function picture(which as Number) as Graphics.BufferedBitmap? {
        var made = mHeld[which];
        if (made != null) { return made; }
        var id = heldPictures()[which];
        if (id == null) { return null; }
        var from = $.opened(id);
        made = $.buffer({:width => from.getWidth(), :height => from.getHeight(), :alphaBlending => Graphics.ALPHA_BLENDING_PARTIAL});
        made.getDc().drawBitmap(0, 0, from);
        mHeld[which] = made;
        return made;
    }

    private function loadsOf(w as World, drum as Number) as Number {
        return drum == LAUNCHER ? w.rockets : w.ammo;
    }

    // How long frames take from one to the next: the usual of the last TIMED and the longest.
    private function clocked(dc as Graphics.Dc) as Void {
        var now = System.getTimer();
        var ms = now - mTimedAt;
        mTimedAt = now;
        // A pause or a level that loads is no frame.
        if (ms > MAX_REAL_MS) { return; }
        mTimes[mTimed % TIMED] = ms;
        mTimed++;
        if (mTimed % TIMED == 0) {
            var sum = 0;
            var most = 0;
            for (var i = 0; i < TIMED; i++) {
                sum += mTimes[i];
                if (mTimes[i] > most) { most = mTimes[i]; }
            }
            mTimeWords = (sum / TIMED) + " ms  " + most;
        }
        dc.setColor(PALE, BLACK);
        dc.drawText(mWidth / 2, mHeight * 0.06, mBody, mTimeWords, Graphics.TEXT_JUSTIFY_CENTER);
    }

    // The level, where the player is, then of LOGGED frames: their mean, the longest and how many were slow, the memory in use in KB, how many times a finger moved and in how many of them one was down.
    private function log(level as Number, w as World, touch as Touch) as Void {
        var now = System.getTimer();
        var ms = now - mLoggedAt;
        mLoggedAt = now;
        if (ms > MAX_REAL_MS) { return; }
        mLogs[0]++;
        mLogs[1] += ms;
        if (ms > mLogs[2] % 10000) { mLogs[2] += ms - mLogs[2] % 10000; }
        if (ms > 80) { mLogs[2] += 10000; }
        if (mLogs[0] < LOGGED) { return; }
        System.println("T " + (level + 1) + " " + w.x.toNumber() + "," + w.y.toNumber() + " " + (mLogs[1] / LOGGED) + " " + mLogs[2] % 10000 + " " + mLogs[2] / 10000 + " " + System.getSystemStats().usedMemory / 1024 + " " + touch.moves + " " + touch.held);
        touch.moves = 0;
        touch.held = 0;
        mLogs = [0, 0, 0] as Array<Number>;
    }

    function over(dc as Graphics.Dc, view as Stage, w as World, kit as Kit, lights as Lights) as Void {
        if ((w.script as Story).spaceFor <= 0) { mOutside = null; }
        cover(dc, view, w, kit, lights);
        if ((view as TernView).times) { clocked(dc); }
        if (DEBUGS && view.at == AT_PLAY) { log(view.number, w, view.touch); }
    }

    private function cover(dc as Graphics.Dc, view as Stage, w as World, kit as Kit, lights as Lights) as Void {
        var at = view.at;
        var story = w.script as Story;
        if (story.rime != null) { (story.rime as Rime).draw(dc); }
        if (at == AT_PLAY && (story.scene != null || story.rime != null)) {
            tell(dc, w, story, (view as TernView).holes);
            return;
        }
        if (at != AT_DEAD && w.armed && !story.rides) {
            var bright = (view.walls as Walls).bright;
            var lantern = (view.walls as Walls).lantern;
            mTint = lantern != null ? dimmed(lantern.at(IN_HAND), GUN_BY_LANTERN) : bright < 1 ? dimmed(0xFFFFFF, GUN_IN_DARK + (1 - GUN_IN_DARK) * bright) : 0xFFFFFF;
            var from = MUZZLES[HEADS_OF[w.weapon][0]];
            (story.arms as Arms).over(dc, view.walls as Walls, lights, w.ms, gunAcross(w), gunDown(w));
            var rush = story.rush as Adrenaline;
            if (rush.lowered() < 1) { weapon(dc, w, kit, lights); }
            if (at == AT_PLAY && (story.rush as Adrenaline).phase != RUSH_IDLE) {
                (story.rush as Adrenaline).over(dc, view.walls as Walls, lights, self, mWidth * DRUM_ACROSS + from[0], mHeight * DRUM_DOWN + from[1]);
                return;
            }
        }
        if (at == AT_PLAY) {
            if (story.rides) {
                grip(dc, kit);
            } else {
                hud(dc, w, kit);
            }
            tell(dc, w, story, (view as TernView).holes);
            if (story.hand) { hand(dc, w, kit); }
            if (w.level.number == 0) { arrows(dc, w); }
        } else if (at == AT_PAUSE) {
            menu(dc, view as TernView);
        } else if (at == AT_DEAD) {
            // The gun gives its room to the picture, as the graphics pool is nearly full.
            mHeld = {} as Dictionary<Number, Graphics.BufferedBitmap>;
            behind(dc, Rez.Drawables.Lost);
            card(dc, "No pulse.", w.level.name, "", "try again.");
        } else {
            scrim(dc, SCRIM);
            card(dc, "End of the line.", clock(view.pastMs), hull((view as TernView).holes), "title.");
        }
    }

    function prompt(dc as Graphics.Dc, say as String) as Void {
        banner(dc, say);
    }

    function figure(dc as Graphics.Dc, n as Number, x as Float, y as Float) as Void {
        var picture = words(dc, mFigures, n.toString(), PALE);
        dc.drawBitmap(x - picture.getWidth() / 2, y - picture.getHeight() / 2, picture);
    }

    // On the side that it came from.
    protected function struck(dc as Graphics.Dc, w as World) as Void {
        var way = w.hurtWay;
        if (way == null) {
            Overlay.struck(dc, w);
            return;
        }
        var middle = 90 - Math.toDegrees(way - w.heading).toNumber();
        dc.drawArc(mWidth / 2, mHeight / 2, mWidth / 2 - 8, Graphics.ARC_COUNTER_CLOCKWISE, (middle - HIT_HALF + 720) % 360, (middle + HIT_HALF + 720) % 360);
    }

    protected function colourOf(weapon as Number) as Number {
        return DRUM_COLOURS[weapon];
    }

    // The linker needs no loads. Two pips show which of its ends hold.
    protected function loads(dc as Graphics.Dc, w as World) as Void {
        if (w.weapon != LINKER) {
            Overlay.loads(dc, w);
            return;
        }
        var gates = ((w.script as Story).arms as Arms).gates;
        for (var i = 0; i < 2; i++) {
            var x = mWidth * mLoadsAcross + (i == 0 ? -13 : 13);
            var y = mHeight * mLoadsDown + 24;
            dc.setColor(GATE_COLOURS[i], Graphics.COLOR_TRANSPARENT);
            dc.fillEllipse(x, y, 9, 14);
            if (gates[i] != null) { continue; }
            dc.setColor(BLACK, Graphics.COLOR_TRANSPARENT);
            dc.fillEllipse(x, y, 6, 11);
        }
    }

    // Where the gun is held, as it sways with the player's steps.
    private function gunAcross(w as World) as Float {
        return mWidth * DRUM_ACROSS + Math.sin(w.stride * 3.2).toFloat() * 9 + punchOf(w).aside();
    }

    private function gunDown(w as World) as Float {
        return mHeight * DRUM_DOWN + (Math.sin(w.stride * 6.4).toFloat() + 1) * 4 + punchOf(w).down();
    }

    private function punchOf(w as World) as Punch {
        return ((w.script as Story).arms as Arms).punch;
    }

    protected function drawGun(dc as Graphics.Dc, w as World, kit as Kit, drop as Float, lights as Lights) as Void {
        var x = gunAcross(w);
        var y = gunDown(w) + drop;
        var which = mInHand == LINKER ? HEAD_LINKBLUE + ((w.script as Story).arms as Arms).end : HEADS_OF[mInHand][0];
        fires(dc, w, which, x, y, lights);
    }

    // Its chambers are dark until it has loaded again.
    protected function launcher(dc as Graphics.Dc, w as World, kit as Kit, drop as Float, lights as Lights) as Void {
        fires(dc, w, w.rockets > 0 && w.sinceLaunch >= ROCKET_RELOAD_MS ? HEAD_CHARGES : HEAD_SPENT, gunAcross(w), gunDown(w) + drop, lights);
    }

    private function fires(dc as Graphics.Dc, w as World, which as Number, x as Float, y as Float, lights as Lights) as Void {
        var punch = punchOf(w);
        if (punch.drum == mInHand && punch.flashes()) { punch.flash(dc, lights, x + MUZZLES[which][0], y + MUZZLES[which][1]); }
        mLean = punch.turn();
        mGrow = punch.grow();
        held(dc, which, x, y);
    }

    private function held(dc as Graphics.Dc, which as Number, x as Float, y as Float) as Void {
        x = Math.round(x).toFloat();
        y = Math.round(y).toFloat();
        lay(dc, HELD_BODY, x, y, mTint);
        lay(dc, which, x, y, mTint);
        if (mTint != 0xFFFFFF && which != HEAD_SPENT) { lay(dc, which + HELD_LIT, x, y, 0xFFFFFF); }
    }

    private function lay(dc as Graphics.Dc, which as Number, x as Float, y as Float, tint as Number) as Void {
        var made = picture(which);
        if (made == null) { return; }
        // A turned picture costs more, and so little a turn doesn't show.
        if (mGrow > PLAIN_TO || mLean.abs() > PLAIN_TO - 1) {
            // About its head.
            var s = Math.sin(mLean).toFloat() * mGrow;
            var c = Math.cos(mLean).toFloat() * mGrow;
            var left = HELD_AT[which][0];
            var top = HELD_AT[which][1];
            mTurn.setMatrix([c, -s, x + c * left - s * top, s, c, y + s * left + c * top]);
            dc.drawBitmap2(0, 0, made, {:transform => mTurn, :tintColor => tint});
            return;
        }
        x += HELD_AT[which][0];
        y += HELD_AT[which][1];
        if (tint == 0xFFFFFF) {
            dc.drawBitmap(x, y, made);
        } else {
            dc.drawBitmap2(x, y, made, {:tintColor => tint});
        }
    }

    // What a scene shows over the view, some of which goes on after it.
    private function tell(dc as Graphics.Dc, w as World, story as Story, holes as Number) as Void {
        if (story.sunside != null) { (story.sunside as Sunside).over(dc); }
        if (story.spaceFor > 0) { space(dc, story); }
        if (story.blinkMs >= 0) { blink(dc, story); }
        if (story.crewFor > 0) { crew(dc, story, holes); }
        if (story.wordsFor > 0 && !story.signWaits()) { sign(dc, story); }
        if (story.visor != null) { visor(dc, story.visor as Visor, story.lineFor <= 0 && w.saysFor <= 0); }
        if (story.lineFor > 0 && !story.onSign) { subtitle(dc, SPOKEN[story.line], KEEPER_SAYS[story.line], w.saysFor > 0 || story.crewFor > 0 || story.hand ? SUBTITLE_UNDER_HINT : SUBTITLE_DOWN); }
        if (story.captionFor > 0) { text(dc, 0.42, mHead, story.caption, WHITE); }
    }

    private function visor(dc as Graphics.Dc, it as Visor, says as Boolean) as Void {
        if (it.part <= 0) { return; }
        it.draw(dc);
        if (it.part < 1 || !says) { return; }
        var made = mLabel;
        if (made == null) {
            made = words(dc, mBody, it.label, WHITE);
            mLabel = made;
        }
        show(dc, 0.5, 0.12, made);
    }

    // What is being said, for whoever has the sound off. The Keeper's words are in its lamps' colour.
    private function subtitle(dc as Graphics.Dc, words as String, keeper as Boolean, down as Float) as Void {
        // Text is slow, so it is drawn once.
        if (!mSaid.equals(words)) {
            mSaid = words;
            mSubtitle = [] as Array<Graphics.BufferedBitmap>;
            var cut = words.find("\n");
            var colour = keeper ? AMBER : PALE;
            if (cut != null) { mSubtitle.add(backed(dc, words.substring(0, cut) as String, colour)); }
            mSubtitle.add(backed(dc, (cut == null ? words : words.substring(cut + 1, words.length())) as String, colour));
        }
        for (var i = 0; i < mSubtitle.size(); i++) { show(dc, 0.5, down + i * SUBTITLE_APART, mSubtitle[i]); }
    }

    // Words on a dark strip, for bright rooms.
    private function backed(dc as Graphics.Dc, say as String, colour as Number) as Graphics.BufferedBitmap {
        var said = words(dc, mBody, say, colour);
        var picture = $.buffer({:width => said.getWidth() + 2 * STRIP_ASIDE, :height => (mHeight * SUBTITLE_APART).toNumber(), :alphaBlending => Graphics.ALPHA_BLENDING_FULL});
        var on = picture.getDc();
        on.setFill(PANEL_GROUND);
        on.fillRectangle(0, 0, picture.getWidth(), picture.getHeight());
        on.drawBitmap(STRIP_ASIDE, (picture.getHeight() - said.getHeight()) / 2, said);
        return picture;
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

    function dropOutside() as Void {
        mOutside = null;
    }

    // Tern, turning before its planet.
    private function space(dc as Graphics.Dc, story as Story) as Void {
        if (mOutside == null) { mOutside = $.opened(Rez.Drawables.Outside); }
        var picture = mOutside as WatchUi.BitmapResource;
        var part = 1 - story.spaceFor.toFloat() / story.spaceMs;
        var grow = mWidth * (OUTSIDE_FROM + (OUTSIDE_TO - OUTSIDE_FROM) * part * part) / picture.getWidth();
        mTurn.setMatrix([grow, 0.0, NEARS_ACROSS * (mWidth - grow * picture.getWidth()), 0.0, grow, NEARS_DOWN * (mHeight - grow * picture.getHeight())]);
        dc.drawBitmap2(0, 0, picture, {:transform => mTurn, :filterMode => Graphics.FILTER_MODE_BILINEAR});
        if (story.spaceFor <= 40) { mOutside = null; }
    }

    // The sleepers' lamps: green to amber in the opening, and later one of them that drops for each hole.
    private function crew(dc as Graphics.Dc, story as Story, before as Number) as Void {
        var turned = story.crewMs == 0 ? HULL_LAMPS : (story.crewMs - story.crewFor) / LAMP_TURNS_MS;
        var gone = story.falls ? HULL_LAMPS : before + story.made;
        // Of those that drop now, the first.
        var first = story.falls ? before : gone - 1;
        for (var i = 0; i < HULL_LAMPS; i++) {
            var way = Math.toRadians(LAMPS_FROM + LAMPS_APART * i);
            var x = mWidth / 2 + mWidth * LAMPS_OUT * Math.sin(way);
            var y = mHeight / 2 - mHeight * LAMPS_OUT * Math.cos(way);
            var colour = i < turned ? AMBER : GREEN;
            if (story.crewMs == 0 && i < gone) {
                dc.setColor(OUT, Graphics.COLOR_TRANSPARENT);
                dc.fillCircle(x, y, LAMP_PIXELS);
                var since = LAMP_DROPS_MS + (story.falls ? HULL_LAMPS : 0) * LAMP_FOLLOWS_MS - story.crewFor - (i - first) * LAMP_FOLLOWS_MS;
                if (i < first) { continue; }
                if (since < 0) { since = 0; }
                y += LAMP_FALLS * since * since / 10;
                colour = since / 120 % 3 == 2 ? OUT : AMBER;
            }
            dc.setColor(BLACK, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(x, y, LAMP_PIXELS + 3);
            dc.setColor(colour, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(x, y, LAMP_PIXELS);
        }
    }

    // One of the station's screens: what it says, and below that where to go, which it types.
    private function sign(dc as Graphics.Dc, story as Story) as Void {
        var opened = story.wordsMs < SIGN_OPENS_MS ? story.wordsMs.toFloat() / SIGN_OPENS_MS : 1.0;
        var hint = story.hint;
        var say = story.words;
        var cut = say.find("\n");
        var cutAt = breaksAt(dc, hint);
        var lines = (cut == null ? 1 : 2) + (hint.length() == 0 ? 0 : cutAt < 0 ? 1 : 2);
        var wide = px(PLATE_WIDE);
        var high = px(2 * PLATE_ABOVE + lines * PLATE_LINE) * opened;
        var left = (mWidth - wide) / 2;
        var top = mHeight * SIGN_MIDDLE - high / 2;
        var round = high < 2 * px(PLATE_ROUND) ? high / 2 : px(PLATE_ROUND);
        dc.setFill(PANEL_GROUND);
        dc.fillRoundedRectangle(left, top, wide, high, round);
        dc.setColor(PANEL, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        dc.drawRoundedRectangle(left, top, wide, high, round);
        dc.setPenWidth(1);
        if (opened < 1) { return; }
        var down = top + px(PLATE_ABOVE);
        for (var from = 0 as Number?; from != null; from = from == 0 && cut != null ? cut + 1 : null) {
            dc.drawText(mWidth / 2, down, mStrong, say.substring(from, from == 0 ? cut : null) as String, Graphics.TEXT_JUSTIFY_CENTER);
            down += px(PLATE_LINE);
        }
        var typed = (story.wordsMs - SIGN_OPENS_MS) / LETTER_MS;
        if (cutAt < 0) {
            type(dc, down, hint, typed);
        } else {
            type(dc, down, hint.substring(0, cutAt) as String, typed);
            type(dc, down + px(PLATE_LINE), hint.substring(cutAt + 1, null) as String, typed - cutAt - 1);
        }
    }

    private function breaksAt(dc as Graphics.Dc, say as String) as Number {
        if (dc.getTextWidthInPixels(say, mBody) <= px(PLATE_WIDE - 2 * PLATE_ASIDE)) { return -1; }
        var middle = say.length() / 2;
        for (var i = 0; i < middle; i++) {
            if (" ".equals(say.substring(middle - i, middle - i + 1))) { return middle - i; }
            if (" ".equals(say.substring(middle + i, middle + i + 1))) { return middle + i; }
        }
        return -1;
    }

    private function type(dc as Graphics.Dc, down as Float, say as String, typed as Number) as Void {
        if (typed <= 0) { return; }
        if (typed > say.length()) { typed = say.length(); }
        dc.drawText((mWidth - dc.getTextWidthInPixels(say, mBody)) / 2, down, mBody, say.substring(0, typed) as String, Graphics.TEXT_JUSTIFY_LEFT);
    }

    private function px(drawn as Number) as Float {
        return drawn * mWidth / DESIGN_WIDE;
    }

    private function line(dc as Graphics.Dc, down as Number, font as Graphics.FontType, say as String, colour as Number) as Void {
        dc.setColor(colour, Graphics.COLOR_TRANSPARENT);
        dc.drawText(mWidth / 2, px(down), font, say, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // In small letters where the round screen has no room for capitals.
    private function heading(dc as Graphics.Dc, down as Number, say as String) as Void {
        var off = mHeight / 2 - px(down) + dc.getFontHeight(mPlate) / 2;
        var room = 2 * Math.sqrt(mHeight * mHeight / 4 - off * off) - 2 * px(HEADING_ASIDE);
        var large = say.toUpper();
        var fits = dc.getTextWidthInPixels(large, mPlate) <= room;
        line(dc, down, fits ? mPlate : mBody, fits ? large : say, LIT);
    }

    private function bar(dc as Graphics.Dc, part as Float) as Void {
        var apart = LIGHT_WIDE + LIGHT_APART;
        var left = (DESIGN_WIDE.toNumber() - LIGHTS * apart + LIGHT_APART) / 2;
        dc.setPenWidth(2);
        for (var i = 0; i < LIGHTS; i++) {
            var lit = i < part * LIGHTS;
            dc.setColor(lit ? LIGHT : LIGHT_OUT, Graphics.COLOR_TRANSPARENT);
            dc.fillRoundedRectangle(px(left + i * apart), px(250), px(LIGHT_WIDE), px(LIGHT_HIGH), 2);
            dc.setColor(lit ? LIGHT_EDGE : LIGHT_OUT_EDGE, Graphics.COLOR_TRANSPARENT);
            dc.drawRoundedRectangle(px(left + i * apart), px(250), px(LIGHT_WIDE), px(LIGHT_HIGH), 2);
        }
        dc.setPenWidth(1);
    }

    private function behind(dc as Graphics.Dc, which as ResourceId) as Void {
        if (mBehindIs != which) {
            mBehind = null;
            mBehindIs = which;
            try {
                mBehind = $.opened(which);
            } catch (e) {
                System.println("picture behind a menu failed: " + e.getErrorMessage());
            }
        }
        var picture = mBehind;
        if (picture == null) {
            dc.setColor(GROUND, GROUND);
            dc.clear();
            return;
        }
        if (picture.getWidth() == mWidth) {
            dc.drawBitmap(0, 0, picture);
            return;
        }
        var grow = mWidth.toFloat() / picture.getWidth();
        mTurn.setMatrix([grow, 0.0, 0.0, 0.0, grow, 0.0]);
        dc.drawBitmap2(0, 0, picture, {:transform => mTurn, :filterMode => Graphics.FILTER_MODE_BILINEAR});
    }

    private function slide(dc as Graphics.Dc, middle as Float, wide as Float, high as Float) as Void {
        var now = System.getTimer();
        var p = mPillFromTo;
        if (now - mPillDrawnAt > PILL_JUMPS_AFTER_MS) { mPillFromTo = [middle, wide, middle, wide] as Array<Float>; }
        var part = now - mSlidesAt >= PILL_SLIDES_MS ? 1.0 : (now - mSlidesAt).toFloat() / PILL_SLIDES_MS;
        if (mPillFromTo[2] != middle || mPillFromTo[3] != wide) {
            mPillFromTo = [p[0] + (p[2] - p[0]) * part, p[1] + (p[3] - p[1]) * part, middle, wide] as Array<Float>;
            mSlidesAt = now;
            part = 0.0;
        }
        mPillDrawnAt = now;
        p = mPillFromTo;
        wide = p[1] + (p[3] - p[1]) * part;
        dc.setAntiAlias(true);
        dc.setColor(SLATE, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle((mWidth - wide) / 2, p[0] + (p[2] - p[0]) * part - high / 2, wide, high, high / 2);
        dc.setAntiAlias(false);
    }

    private function marked(dc as Graphics.Dc, middle as Float, icon as String, font as Graphics.FontType, say as String, colour as Number) as Void {
        var left = (mWidth - ICON_WIDE - px(ICON_APART) - dc.getTextWidthInPixels(say, font)) / 2;
        dc.setColor(colour, Graphics.COLOR_TRANSPARENT);
        dc.drawText(left, middle - ICON_WIDE / 2, mIcons, icon, Graphics.TEXT_JUSTIFY_LEFT);
        dc.drawText(left + ICON_WIDE + px(ICON_APART), middle, font, say, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    private function action(dc as Graphics.Dc, down as Number, key as String, does as String) as Void {
        var keyWide = dc.getTextWidthInPixels(key + " ", mStrong);
        var left = (mWidth - keyWide - dc.getTextWidthInPixels(does, mBody)) / 2;
        dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(left, px(down), mStrong, key, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.setColor(QUIET, Graphics.COLOR_TRANSPARENT);
        dc.drawText(left + keyWide, px(down), mBody, does, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // The zip line's handle, which the player holds on to.
    private function grip(dc as Graphics.Dc, kit as Kit) as Void {
        var picture = kit.sprites[SPRITE_GRIP1];
        var grow = mWidth * GRIP_WIDE / picture.getWidth();
        mTurn.initialize();
        mTurn.translate(mWidth * (1 - GRIP_WIDE) / 2, 0.0);
        mTurn.scale(grow, grow);
        dc.drawBitmap2(0, 0, picture, {:transform => mTurn});
    }

    // Beside the button that it presses.
    private function hand(dc as Graphics.Dc, w as World, kit as Kit) as Void {
        var picture = kit.sprites[SPRITE_HAND];
        var press = 5 * Math.sin(w.ms / HAND_PRESS_MS).toFloat();
        var x = mWidth * HAND_X;
        var y = mHeight * HAND_Y;
        dc.setColor(BLACK, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x, y, picture.getHeight() * 0.62);
        dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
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

    function title(dc as Graphics.Dc, view as Stage) as Void {
        if (!(view as TernView).menu.lists && !(view as TernView).menu.covers()) { front(dc, view as TernView); }
        menu(dc, view as TernView);
    }

    private function front(dc as Graphics.Dc, view as TernView) as Void {
        if (mLogo == null) { mLogo = $.opened(Rez.Drawables.Logo); }
        var logo = mLogo as WatchUi.BitmapResource;
        behind(dc, Rez.Drawables.Front);
        dc.drawBitmap((mWidth - logo.getWidth()) / 2, px(LOGO_AT), logo);
        if (view.gaveUp) {
            line(dc, SHORT_AT, mBody, "Out of memory", LIT);
            return;
        }
        speaker(dc, view.loud, mHeight * SPEAKER_MIDDLE);
    }

    // Until the sound is on it sends out two rings in each CALL_MS and says what a tap does.
    private function speaker(dc as Graphics.Dc, loud as Boolean, y as Float) as Void {
        var says = loud ? "Sound on" : "Tap for sound";
        if (!loud) {
            var x = (mWidth - px(ICON_APART) - dc.getTextWidthInPixels(says, mBody)) / 2;
            var since = System.getTimer() % CALL_MS;
            dc.setPenWidth(2);
            for (var i = 0; i < 2; i++) {
                var out = (since - i * BEAT_MS) / RIPPLE_MS.toFloat();
                if (out < 0 || out >= 1) { continue; }
                dc.setColor(out < 0.5 ? SLATE : DISC, Graphics.COLOR_TRANSPARENT);
                dc.drawCircle(x, y, ICON_WIDE / 2 + 8 * out);
            }
            dc.setPenWidth(1);
        }
        marked(dc, y, loud ? "s" : "m", mBody, says, loud ? WHITE : QUIET);
    }

    private function scrim(dc as Graphics.Dc, colour as Number) as Void {
        dc.setFill(colour);
        dc.fillRectangle(0, 0, mWidth, mHeight);
    }

    private function menu(dc as Graphics.Dc, view as TernView) as Void {
        var menu = view.menu;
        var onTitle = view.at == AT_TITLE;
        if (!onTitle) {
            scrim(dc, SCRIM);
        } else if (menu.lists || menu.covers()) {
            behind(dc, Rez.Drawables.Levels);
        }
        var chart = menu.chart;
        if (chart != null) {
            chart.draw(dc, view.world as World);
            heading(dc, MAP_NAME_AT, (view.world as World).level.name);
            if (chart.exits) { line(dc, COUNT_AT, mStrong, "Exit", LIGHT_EDGE); }
            return;
        }
        if (menu.about) {
            about(dc);
            return;
        }
        mCodes = null;
        if (menu.page > 0) {
            if (menu.page == 1) { buttons(dc); } else { touches(dc); }
            line(dc, COUNT_AT, mBody, menu.page + " of " + CONTROL_PAGES, QUIET);
            return;
        }
        var says = view.note.length() > 0 ? view.note : menu.lists ? "Levels" : menu.debugs ? "Debug" : "";
        if (says.length() > 0 && (menu.lists || !onTitle)) { heading(dc, HEADING_AT, says); }
        var first = menu.top();
        var shown = menu.shown();
        var high = mHeight * menu.high(onTitle);
        var down = mHeight * menu.down(onTitle);
        if (!menu.lists) {
            var wide = dc.getTextWidthInPixels(menu.label(menu.pick, view), onTitle ? mRow : mStrong) + (onTitle ? ICON_WIDE + px(ICON_APART + 2 * TITLE_ASIDE) : px(2 * PAUSE_ASIDE));
            slide(dc, down + high * (menu.pick - first + 0.5), wide, px(onTitle ? TITLE_PILL : PAUSE_PILL));
        }
        for (var i = 0; i < shown; i++) {
            var row = first + i;
            var middle = down + high * (i + 0.5);
            var colour = row == menu.pick ? WHITE : LIT;
            if (menu.lists) {
                level(dc, middle, menu.label(row, view), row == menu.pick, !onTitle && row == view.number);
            } else if (onTitle) {
                marked(dc, middle, menu.icon(row), mRow, menu.label(row, view), colour);
            } else {
                dc.setColor(colour, Graphics.COLOR_TRANSPARENT);
                dc.drawText(mWidth / 2, middle, mStrong, menu.label(row, view), Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
            }
        }
        if (menu.lists) { line(dc, COUNT_AT, mBody, (listed() - OFF_STORY) + " levels", QUIET); }
        // More of the list is above or below.
        dc.setColor(QUIET, Graphics.COLOR_TRANSPARENT);
        if (first > 0) { arrow(dc, down / mHeight - 0.012, -1); }
        if (first + shown < menu.size()) { arrow(dc, (down + high * shown) / mHeight + 0.012, 1); }
    }

    // Codes for a phone to read, as opening a link on it takes a permission that the store shows.
    private function about(dc as Graphics.Dc) as Void {
        if (mCodes == null) { mCodes = [$.opened(Rez.Drawables.CodeTern), $.opened(Rez.Drawables.CodeMonkeyjump)] as Array<WatchUi.BitmapResource>; }
        heading(dc, HEADING_AT, "About");
        line(dc, 88, mBody, "Made with monkeyjump", LIT);
        for (var i = 0; i < 2; i++) {
            var code = (mCodes as Array<WatchUi.BitmapResource>)[i];
            var x = mWidth / 2 + (i * 2 - 1) * px(CODES_ASIDE);
            dc.drawBitmap(x - code.getWidth() / 2, px(CODES_FROM), code);
            dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x, px(CODES_NAMED), mStrong, i == 0 ? "tern" : "monkeyjump", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }
        line(dc, 372, mBody, "github.com/sbrown345", QUIET);
        line(dc, 408, mBody, "Scan to open", QUIET);
    }

    private function buttons(dc as Graphics.Dc) as Void {
        heading(dc, HEADING_AT, "Buttons");
        button(dc, 180, "Up", "Walk, stop", WALKS);
        button(dc, 210, "Down", "Step back", STEPS_BACK);
        button(dc, 30, "Start", "Fire, use", FIRES);
        button(dc, 330, "Back", "Pause", PAUSES);
    }

    // Beside where it is on the watch, in degrees anticlockwise from three o'clock.
    private function button(dc as Graphics.Dc, at as Number, name as String, does as String, colour as Number) as Void {
        var left = at > 90 && at < 270;
        var way = Math.toRadians(at);
        // The mark leans in towards one of its ends.
        var x = mWidth / 2 + (left ? -1 : 1) * px(BUTTON_WORDS_OUT) * (Math.cos(way).abs() - BUTTON_LEANS * Math.sin(way).abs());
        var y = mHeight / 2 - px(BUTTON_WORDS_OUT) * Math.sin(way);
        dc.setAntiAlias(true);
        dc.setPenWidth(px(BUTTON_THICK).toNumber());
        dc.setColor(colour, Graphics.COLOR_TRANSPARENT);
        dc.drawArc(mWidth / 2, mHeight / 2, px(BUTTON_OUT), Graphics.ARC_COUNTER_CLOCKWISE, at - BUTTON_HALF, at + BUTTON_HALF);
        dc.setPenWidth(1);
        dc.setAntiAlias(false);
        var side = (left ? Graphics.TEXT_JUSTIFY_LEFT : Graphics.TEXT_JUSTIFY_RIGHT) | Graphics.TEXT_JUSTIFY_VCENTER;
        dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y - px(BUTTON_LINE) / 2, mStrong, name, side);
        dc.setColor(QUIET, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y + px(BUTTON_LINE) / 2, mBody, does, side);
    }

    // The zones of TernView.hold, so what a finger does is written where it does it.
    private function touches(dc as Graphics.Dc) as Void {
        var side = mWidth * SIDE_PART;
        var bend = mHeight * BEND_PART;
        var low = mHeight * LOW_PART;
        for (var i = 0; i < 2; i++) {
            var x = i * (mWidth - side);
            area(dc, x, 0.0, side, bend, WALKS_AND_TURNS);
            area(dc, x, bend, side, low - bend, TURNS);
            area(dc, x, low, side, mHeight - low, SIDESTEPS);
            var way = i * 2 - 1;
            zoned(dc, way * AREA_BEND_OUT, 95, "Walk +");
            zoned(dc, way * AREA_BEND_OUT, 124, "turn");
            zoned(dc, way * AREA_TURN_OUT, 258, "Turn");
            zoned(dc, way * AREA_SIDE_OUT, 383, "Side");
            zoned(dc, way * AREA_STEP_OUT, 409, "step");
        }
        area(dc, side, 0.0, mWidth - 2 * side, low, WALKS);
        area(dc, side, low, mWidth - 2 * side, mHeight - low, STEPS_BACK);
        heading(dc, HEADING_AT, "Touch");
        line(dc, 78, mBody, "and hold", LIT);
        zoned(dc, 0, 185, "Walk");
        line(dc, 285, mStrong, "Swipe up:", WHITE);
        line(dc, 314, mBody, "next drum", LIT);
        zoned(dc, 0, 387, "Back");
    }

    private function area(dc as Graphics.Dc, x as Numeric, y as Numeric, wide as Numeric, high as Numeric, colour as Number) as Void {
        dc.setFill(AREA_SOLID | colour);
        dc.fillRectangle(x + AREA_GAP, y + AREA_GAP, wide - 2 * AREA_GAP, high - 2 * AREA_GAP);
    }

    private function zoned(dc as Graphics.Dc, aside as Number, down as Number, say as String) as Void {
        dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(mWidth / 2 + px(aside), px(down), mStrong, say, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // Its number in a disc, or its first letter if it has none, and its name.
    private function level(dc as Graphics.Dc, middle as Float, name as String, picked as Boolean, here as Boolean) as Void {
        var gap = name.find(" ") as Number;
        var numbered = name.toNumber() != null;
        var x = px(DISC_ACROSS);
        dc.setAntiAlias(true);
        var mark = here ? LIGHT_EDGE : WHITE;
        if (picked || here) {
            dc.setColor(mark, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(x, middle, px(DISC_ROUND + 2));
        }
        dc.setColor(here ? LIGHT : picked ? DISC_PICKED : DISC, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x, middle, px(DISC_ROUND));
        dc.setAntiAlias(false);
        dc.setColor(here || picked ? mark : LIT, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, middle, mStrong, name.substring(0, numbered ? gap : 1) as String, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        if (here) { dc.drawText(px(picked ? HERE_ACROSS : PLAYS_ACROSS), middle - ICON_WIDE / 2, mIcons, "h", Graphics.TEXT_JUSTIFY_CENTER); }
        dc.setColor(picked ? WHITE : here ? mark : FADED, Graphics.COLOR_TRANSPARENT);
        if (picked) { dc.drawText(px(PLAYS_ACROSS), middle - ICON_WIDE / 2, mIcons, "t", Graphics.TEXT_JUSTIFY_CENTER); }
        dc.drawText(px(NAME_ACROSS), middle, picked ? mStrong : mBody, numbered ? name.substring(gap + 1, null) as String : name, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    function saved(dc as Graphics.Dc, view as TernView) as Void {
        mBehind = null;
        mBehindIs = null;
        var menu = view.menu;
        var it = view.saves[menu.pick];
        dc.setColor(INK, INK);
        dc.clear();
        var seen = view.seen;
        if (seen != null && seen.done()) {
            dc.drawBitmap(0, 0, seen.picture);
            if (seen.dark() > 0) { scrim(dc, seen.dark() << 24); }
        } else if (view.blind()) {
            line(dc, 213, mBody, "No picture", QUIET);
        } else {
            bar(dc, seen == null ? 0.0 : seen.part());
        }
        if (menu.asks) {
            scrim(dc, SCRIM);
            line(dc, 181, mHead, "Delete this save?", LIT);
            action(dc, 245, "Start:", "delete.");
            action(dc, 288, "Back:", "keep.");
            return;
        }
        dc.setFill(PANEL_GROUND);
        dc.fillRectangle(0, 0, mWidth, px(80));
        dc.fillRectangle(0, px(346), mWidth, px(120));
        var when = Time.Gregorian.info(new Time.Moment(it[SAVE_AT]), Time.FORMAT_SHORT);
        line(dc, 54, mBody, when.day.format("%02d") + "." + (when.month as Number).format("%02d") + " " + when.hour.format("%02d") + ":" + when.min.format("%02d"), QUIET);
        marked(dc, px(372), "o", mStrong, levelNames()[it[SAVE_LEVEL]], WHITE);
        line(dc, 408, mBody, clock(it[SAVE_MS]) + "  " + (menu.pick + 1) + " of " + view.saves.size(), QUIET);
        if (menu.size() < 2) { return; }
        dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
        arrow(dc, 0.05, -1);
        arrow(dc, 0.95, 1);
    }

    private function arrow(dc as Graphics.Dc, down as Float, way as Number) as Void {
        var x = mWidth / 2;
        var y = mHeight * down;
        dc.fillPolygon([[x - 9, y], [x + 9, y], [x, y + 8 * way]] as Array<Graphics.Point2D>);
    }

    // The story's end, then how the player did.
    function finale(dc as Graphics.Dc, view as TernView, it as Finale) as Void {
        it.draw(dc);
        if (!it.over()) {
            if (it.ms > FINALE_WORDS_MS) {
                var dims = (it.ms - FINALE_WORDS_MS) / 6;
                scrim(dc, (dims > WORDS_DIM ? WORDS_DIM : dims) << 24);
            }
            it.frostOverDimmed(dc);
        }
        try {
            told(dc, view, it);
        } catch (e instanceof Graphics.OutOfGraphicsMemoryException) {
            // The film goes on without these words, which are tried again in the next frame.
        }
        var dark = it.over() ? 0 : it.dark();
        if (dark <= 0) { return; }
        dc.setFill((dark > 255 ? 255 : dark) << 24);
        dc.fillRectangle(0, 0, mWidth, mHeight);
    }

    private function told(dc as Graphics.Dc, view as TernView, it as Finale) as Void {
        if (it.over()) {
            scrim(dc, SCRIM);
            card(dc, "Good night.", clock(view.pastMs), hull(view.holes), "title.");
            return;
        }
        var turned = it.turned();
        if (turned >= 0) { woken(dc, turned, view.holes); }
        if (it.lineFor > 0 && it.ms < FINALE_WORDS_MS) { subtitle(dc, SPOKEN[it.line], KEEPER_SAYS[it.line], it.ms < FINALE_LID_MS ? SUBTITLE_AT_FOOT : turned < 0 ? SUBTITLE_DOWN : SUBTITLE_UNDER_HINT); }
        if (it.ms > FINALE_WORDS_MS) {
            text(dc, 0.42, mHead, "Good night,", WHITE);
            text(dc, 0.52, mHead, "mechanic", WHITE);
        }
    }

    // The sleepers' lamps, amber until they are safe. Each hole that nobody needed leaves one so.
    private function woken(dc as Graphics.Dc, turned as Number, holes as Number) as Void {
        var spoilt = holes < HULL_LAMPS ? holes : HULL_LAMPS - 1;
        for (var i = 0; i < HULL_LAMPS; i++) {
            var way = Math.toRadians(LAMPS_FROM + LAMPS_APART * i);
            var x = mWidth / 2 + mWidth * LAMPS_OUT * Math.sin(way);
            var y = mHeight / 2 - mHeight * LAMPS_OUT * Math.cos(way);
            dc.setColor(BLACK, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(x, y, LAMP_PIXELS + 3);
            dc.setColor(i < turned && i >= spoilt ? GREEN : AMBER, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(x, y, LAMP_PIXELS);
        }
    }

    private function hull(holes as Number) as String {
        return holes == 0 ? "No holes in the hull" : holes + (holes == 1 ? " hole" : " holes") + " in the hull";
    }

    private function card(dc as Graphics.Dc, title as String, strong as String, under as String, does as String) as Void {
        var up = under.length() > 0 ? 27 : 0;
        line(dc, 179 - up, mBig, title, under.length() > 0 ? LIT : FADED);
        marked(dc, px(238 - up), "o", mStrong, strong, WHITE);
        if (under.length() > 0) { line(dc, 266, mBody, under, QUIET); }
        action(dc, 293 + up, "Start:", does);
    }

    private function clock(ms as Number) as String {
        var hours = ms / 3600000;
        return (hours > 0 ? hours + ":" + (ms / 60000 % 60).format("%02d") : ms / 60000) + ":" + (ms / 1000 % 60).format("%02d");
    }
}
