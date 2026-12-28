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
const SAVED_BAR = 0.36;
const SAVED_BAR_BACK = 0xFF24282E;
const SAVED_SHADE = 0xB808080C;
const SAVED_TOP = 0.17;
const SAVED_FOOT = 0.74;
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
const SIGN_LEFT = 0.1;
const SIGN_HIGH = 0.36;
const SIGN_MIDDLE = 0.45;
const SIGN_ROUND = 16;
const SIGN_STRIPES = 12;
const STRIPE_LEANS = 9;
const STRIPE_HIGH = 14;
const SIGN_FACE = 0x0C0E12;
const SIGN_HINT = 0xF0E6D0;
const SUBTITLE_DOWN = 0.195;
const SUBTITLE_UNDER_HINT = 0.3;
const SUBTITLE_AT_FOOT = 0.84;
// How dark the film gets behind its last words, of 255.
const WORDS_DIM = 150;
const SUBTITLE_APART = 0.055;
const STRIP_ASIDE = 7;
const STRIP_COLOUR = 0x90000000;
// Two faint arrows show where a finger strafes, until it has done so for a while.
const ARROWS = 0x7A8088;
const ARROWS_FOR_MS = 45000;
const STRAFED_MS = 1200;
// The opening's picture of the station comes nearer, towards this place in it.
const OUTSIDE_FROM = 1.0;
const OUTSIDE_TO = 1.35;
const NEARS_ACROSS = 0.3;
const NEARS_DOWN = 0.75;
const SPACE = 0x04050A;
const COPPER = 0xC87840;
const PICKED = 0x40240F;
const TITLE_LOWERS = 0.1;
const LOGO_DOWN = 0.05;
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
    private var mSmall as Graphics.FontType;
    private var mMiddle as Graphics.FontType;
    private var mLarge as Graphics.FontType;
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
        mSmall = WatchUi.loadResource(Rez.Fonts.Small) as WatchUi.FontResource;
        mMiddle = WatchUi.loadResource(Rez.Fonts.Middle) as WatchUi.FontResource;
        mLarge = WatchUi.loadResource(Rez.Fonts.Large) as WatchUi.FontResource;
        mFigures = mMiddle;
        mBanners = mSmall;
    }

    function loading(dc as Graphics.Dc, view as Stage, part as Float) as Void {
        dc.setColor(0x000000, 0x000000);
        dc.clear();
        // The whole of it is there once the first frame is drawn, which may have needed the picture.
        if (part < 1) { mOutside = null; }
        mLogo = null;
        fetched([HEAD_BOLTS] as Array<Number>);
        text(dc, 0.44, mMiddle, levelNames()[view.number], PALE);
        dc.setColor(AMBER, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(mWidth * 0.3, mHeight * 0.62, mWidth * 0.4 * part, 6);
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
        made = Graphics.createBufferedBitmap({:width => from.getWidth(), :height => from.getHeight(), :alphaBlending => Graphics.ALPHA_BLENDING_PARTIAL}).get() as Graphics.BufferedBitmap;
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
            mTimeWords = (sum / TIMED) + " MS  " + most;
        }
        dc.setColor(PALE, BLACK);
        dc.drawText(mWidth / 2, mHeight * 0.06, mSmall, mTimeWords, Graphics.TEXT_JUSTIFY_CENTER);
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
            card(dc, "NO PULSE", w.level.name, "", "START  TRY AGAIN", 0xFF4030);
        } else {
            card(dc, "END OF THE LINE", "TIME " + clock(view.pastMs), hull((view as TernView).holes), "START  TITLE", AMBER);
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
        if (story.wordsFor > 0) { sign(dc, story); }
        if (story.visor != null) { visor(dc, story.visor as Visor, story.lineFor <= 0 && w.saysFor <= 0); }
        if (story.lineFor > 0) { subtitle(dc, SPOKEN[story.line], KEEPER_SAYS[story.line], w.saysFor > 0 || story.crewFor > 0 || story.hand ? SUBTITLE_UNDER_HINT : SUBTITLE_DOWN); }
        if (story.captionFor > 0) { text(dc, 0.42, mLarge, story.caption, PALE); }
    }

    private function visor(dc as Graphics.Dc, it as Visor, says as Boolean) as Void {
        if (it.part <= 0) { return; }
        it.draw(dc);
        if (it.part < 1 || !says) { return; }
        var made = mLabel;
        if (made == null) {
            made = words(dc, mSmall, it.label, AMBER);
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
        for (var i = 0; i < mSubtitle.size(); i++) { show(dc, 0.5, down + (i - mSubtitle.size() + 1) * SUBTITLE_APART, mSubtitle[i]); }
    }

    // Words on a dark strip, for bright rooms.
    private function backed(dc as Graphics.Dc, say as String, colour as Number) as Graphics.BufferedBitmap {
        var said = words(dc, mSmall, say, colour);
        var picture = Graphics.createBufferedBitmap({:width => said.getWidth() + 2 * STRIP_ASIDE, :height => (mHeight * SUBTITLE_APART).toNumber(), :alphaBlending => Graphics.ALPHA_BLENDING_FULL}).get() as Graphics.BufferedBitmap;
        var on = picture.getDc();
        on.setFill(STRIP_COLOUR);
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

    // Tern, turning before its planet.
    private function space(dc as Graphics.Dc, story as Story) as Void {
        if (mOutside == null) { mOutside = WatchUi.loadResource(Rez.Drawables.Outside) as WatchUi.BitmapResource; }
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

    // One of the station's signs: a striped head, what it says, and below that where to go, which it types.
    private function sign(dc as Graphics.Dc, story as Story) as Void {
        var opened = story.wordsMs < SIGN_OPENS_MS ? story.wordsMs.toFloat() / SIGN_OPENS_MS : 1.0;
        var left = (mWidth * SIGN_LEFT).toNumber();
        var wide = mWidth - 2 * left;
        var high = (mHeight * SIGN_HIGH * opened).toNumber();
        var top = (mHeight * SIGN_MIDDLE).toNumber() - high / 2;
        dc.setColor(SIGN_FACE, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(left, top, wide, high, SIGN_ROUND);
        dc.setColor(AMBER, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(3);
        dc.drawRoundedRectangle(left, top, wide, high, SIGN_ROUND);
        dc.setPenWidth(1);
        if (opened < 1) { return; }
        var step = (wide - 2 * SIGN_ROUND) / SIGN_STRIPES;
        var up = top + SIGN_ROUND / 2 + 2;
        for (var i = 0; i < SIGN_STRIPES; i++) {
            var x = left + SIGN_ROUND + i * step;
            dc.fillPolygon([[x + STRIPE_LEANS, up], [x + STRIPE_LEANS + step / 2, up], [x + step / 2, up + STRIPE_HIGH], [x, up + STRIPE_HIGH]] as Array<Graphics.Point2D>);
        }
        var say = story.words;
        var cut = say.find("\n");
        if (cut != null) { say = say.substring(0, cut) + " " + say.substring(cut + 1, null); }
        var font = dc.getTextWidthInPixels(say, mMiddle) > wide - 2 * SIGN_ROUND ? mSmall : mMiddle;
        dc.drawText(mWidth / 2, mHeight * (SIGN_MIDDLE - 0.02), font, say, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        var hint = story.hint;
        var typed = (story.wordsMs - SIGN_OPENS_MS) / LETTER_MS;
        if (typed > hint.length()) { typed = hint.length(); }
        var from = (mWidth - dc.getTextWidthInPixels(hint, mSmall)) / 2;
        dc.setColor(SIGN_HINT, Graphics.COLOR_TRANSPARENT);
        dc.drawText(from, mHeight * (SIGN_MIDDLE + 0.09), mSmall, hint.substring(0, typed) as String, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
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

    // The station under its name, without a level behind them.
    function title(dc as Graphics.Dc, view as Stage) as Void {
        if (mLogo == null) { mLogo = WatchUi.loadResource(Rez.Drawables.Logo) as WatchUi.BitmapResource; }
        if (mOutside == null) { mOutside = WatchUi.loadResource(Rez.Drawables.Outside) as WatchUi.BitmapResource; }
        var logo = mLogo as WatchUi.BitmapResource;
        dc.setColor(SPACE, SPACE);
        dc.clear();
        mTurn.setMatrix([mWidth / (mOutside as WatchUi.BitmapResource).getWidth().toFloat(), 0.0, 0.0, 0.0, mWidth / (mOutside as WatchUi.BitmapResource).getWidth().toFloat(), mHeight * TITLE_LOWERS]);
        dc.drawBitmap2(0, 0, mOutside as WatchUi.BitmapResource, {:transform => mTurn});
        dc.drawBitmap((mWidth - logo.getWidth()) / 2, mHeight * LOGO_DOWN, logo);
        menu(dc, view as TernView);
        if (!(view as TernView).menu.lists) { speaker(dc, (view as TernView).loud); }
    }

    // Until the sound is on it swells twice in each CALL_MS, sends out rings and says what a tap does.
    private function speaker(dc as Graphics.Dc, loud as Boolean) as Void {
        var x = mWidth * 0.895;
        var y = mHeight * 0.5;
        var round = 30;
        if (!loud) {
            var since = System.getTimer() % CALL_MS;
            dc.setPenWidth(4);
            for (var i = 0; i < 2; i++) {
                var out = (since - i * BEAT_MS) / RIPPLE_MS.toFloat();
                if (out < 0 || out >= 1) { continue; }
                dc.setColor(out < 0.4 ? AMBER : out < 0.7 ? COPPER : PICKED, Graphics.COLOR_TRANSPARENT);
                dc.drawCircle(x, y, round + 40 * out);
            }
            if (since < 2 * BEAT_MS) { round += (5 * Math.sin(Math.PI * (since % BEAT_MS) / BEAT_MS)).toNumber(); }
            dc.setColor(AMBER, Graphics.COLOR_TRANSPARENT);
            dc.drawText(mWidth * 0.75, mHeight * 0.33, mSmall, "TAP FOR SOUND", Graphics.TEXT_JUSTIFY_CENTER);
        }
        dc.setColor(loud ? BLACK : PICKED, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x, y, round + 1);
        dc.setPenWidth(3);
        dc.setColor(AMBER, Graphics.COLOR_TRANSPARENT);
        dc.drawCircle(x, y, round);
        dc.setColor(loud ? AMBER : PALE, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([[x - 15, y - 5], [x - 8, y - 5], [x, y - 13], [x, y + 13], [x - 8, y + 5], [x - 15, y + 5]] as Array<Graphics.Point2D>);
        if (loud) {
            dc.drawArc(x, y, 8, Graphics.ARC_COUNTER_CLOCKWISE, 310, 50);
            dc.drawArc(x, y, 15, Graphics.ARC_COUNTER_CLOCKWISE, 310, 50);
        } else {
            dc.drawLine(x + 6, y - 6, x + 17, y + 6);
            dc.drawLine(x + 6, y + 6, x + 17, y - 6);
        }
        dc.setPenWidth(1);
    }

    // The rows of a menu, over the station or the level.
    private function menu(dc as Graphics.Dc, view as TernView) as Void {
        var menu = view.menu;
        var titled = view.at == AT_TITLE && !menu.lists;
        var down = menu.down(view.at == AT_TITLE);
        var top = down - (titled ? 0.02 : 0.15);
        var foot = titled ? 1.0 : down + ROW_HIGH * ROWS_SHOWN + 0.03;
        dc.setColor(BLACK, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(0, mHeight * top, mWidth, mHeight * (foot - top));
        dc.setColor(COPPER, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(0, mHeight * top, mWidth, 3);
        if (!titled) {
            dc.fillRectangle(0, mHeight * foot, mWidth, 3);
            text(dc, top + (view.note.length() > 0 ? 0.04 : 0.02), view.note.length() > 0 ? mMiddle : mLarge, view.note.length() > 0 ? view.note : menu.lists ? "LEVELS" : menu.debugs ? "DEBUG" : "PAUSED", view.note.length() > 0 ? AMBER : PALE);
        }
        var first = menu.top();
        for (var i = 0; i < menu.shown(); i++) {
            var y = down + ROW_HIGH * i;
            var picked = first + i == menu.pick;
            if (picked) {
                dc.setColor(PICKED, Graphics.COLOR_TRANSPARENT);
                dc.fillRectangle(0, mHeight * y, mWidth, mHeight * ROW_HIGH - 4);
            }
            text(dc, y + 0.006, mMiddle, menu.label(first + i, view), picked ? AMBER : PALE);
        }
        // More of the list is above or below.
        dc.setColor(PALE, Graphics.COLOR_TRANSPARENT);
        if (first > 0) { arrow(dc, down - 0.012, -1); }
        if (first + menu.shown() < menu.size()) { arrow(dc, foot - 0.012, 1); }
    }

    function saved(dc as Graphics.Dc, view as TernView) as Void {
        var menu = view.menu;
        var it = view.saves[menu.pick];
        dc.setColor(BLACK, BLACK);
        dc.clear();
        var seen = view.seen;
        if (seen != null && seen.done()) {
            dc.drawBitmap(0, 0, seen.picture);
            if (seen.dark() > 0) {
                dc.setFill(seen.dark() << 24);
                dc.fillRectangle(0, 0, mWidth, mHeight);
            }
        } else if (view.blind()) {
            text(dc, 0.46, mSmall, "NO PICTURE", PALE);
        } else {
            var wide = mWidth * SAVED_BAR;
            dc.setFill(SAVED_BAR_BACK);
            dc.fillRectangle((mWidth - wide) / 2, mHeight / 2 - 2, wide, 4);
            dc.setFill(0xFF000000 | AMBER);
            dc.fillRectangle((mWidth - wide) / 2, mHeight / 2 - 2, seen == null ? 0 : wide * seen.part(), 4);
        }
        dc.setFill(SAVED_SHADE);
        dc.fillRectangle(0, 0, mWidth, mHeight * SAVED_TOP);
        dc.fillRectangle(0, mHeight * SAVED_FOOT, mWidth, mHeight * (1 - SAVED_FOOT));
        var when = Time.Gregorian.info(new Time.Moment(it[SAVE_AT]), Time.FORMAT_SHORT);
        text(dc, 0.08, mSmall, when.day.format("%02d") + "." + (when.month as Number).format("%02d") + "  " + when.hour.format("%02d") + ":" + when.min.format("%02d"), PALE);
        text(dc, SAVED_FOOT + 0.01, mMiddle, levelNames()[it[SAVE_LEVEL]], AMBER);
        text(dc, SAVED_FOOT + 0.095, mSmall, menu.asks ? "START: DELETE" : clock(it[SAVE_MS]) + "   " + (menu.pick + 1) + " OF " + view.saves.size(), menu.asks ? 0xFF4030 : PALE);
        if (menu.size() < 2) { return; }
        dc.setColor(PALE, Graphics.COLOR_TRANSPARENT);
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
        if (it.over()) {
            card(dc, "GOOD NIGHT", "TIME " + clock(view.pastMs), hull(view.holes), "START  TITLE", GREEN);
            return;
        }
        var turned = it.turned();
        if (turned >= 0) { woken(dc, turned, view.holes); }
        if (it.lineFor > 0 && it.ms < FINALE_WORDS_MS) { subtitle(dc, SPOKEN[it.line], KEEPER_SAYS[it.line], it.ms < FINALE_LID_MS ? SUBTITLE_AT_FOOT : turned < 0 ? SUBTITLE_DOWN : SUBTITLE_UNDER_HINT); }
        if (it.ms > FINALE_WORDS_MS) {
            var dims = (it.ms - FINALE_WORDS_MS) / 6;
            dc.setFill((dims > WORDS_DIM ? WORDS_DIM : dims) << 24);
            dc.fillRectangle(0, 0, mWidth, mHeight);
            text(dc, 0.42, mLarge, "GOOD NIGHT,", PALE);
            text(dc, 0.52, mLarge, "MECHANIC", PALE);
        }
        var dark = it.dark();
        if (dark <= 0) { return; }
        dc.setFill((dark > 255 ? 255 : dark) << 24);
        dc.fillRectangle(0, 0, mWidth, mHeight);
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
        return holes == 0 ? "NO HOLES IN THE HULL" : holes + (holes == 1 ? " HOLE" : " HOLES") + " IN THE HULL";
    }

    private function card(dc as Graphics.Dc, title as String, first as String, second as String, third as String, colour as Number) as Void {
        dc.setColor(BLACK, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(0, mHeight * 0.24, mWidth, mHeight * 0.52);
        dc.setColor(colour, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(0, mHeight * 0.24, mWidth, 4);
        dc.fillRectangle(0, mHeight * 0.76, mWidth, 4);
        text(dc, 0.26, mLarge, title, colour);
        text(dc, 0.42, mSmall, first, PALE);
        if (second.length() > 0) { text(dc, 0.52, mSmall, second, PALE); }
        text(dc, 0.63, mSmall, third, AMBER);
    }

    private function clock(ms as Number) as String {
        return (ms / 60000) + ":" + (ms / 1000 % 60).format("%02d");
    }
}
