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
const DIM = 0x757575;
const LIT = 0xDDDDDD;
// Of the rows that aren't picked. The design has 757575, which is too dark over a lit room.
const ROW_INK = 0x9A9A9A;
const GROUND = 0x111111;
const RULE = 0x222222;
const PILL_SHADE = 0x333333;
const PLATE = 0xCCCCCC;
const PLATE_FRAME = 0x151515;
const PLATE_SHADE = 0x444444;
const SCRIM = 0xD0080808;
const SAVED_SCRIM = 0xB8080808;
const HEADING_AT = 56;
const RULE_AT = 90;
const PILL_ASIDE = 22;
const PILL_RIGHT = 4;
const PILL_DOWN = 5;
const PILL_SLIDES_MS = 140;
const PILL_JUMPS_AFTER_MS = 400;
const KEY_APART = 14;
const BAR_WIDE = 200;
const BAR_HIGH = 6;
const PLATE_WIDE = 356;
const PLATE_EDGE = 7;
const PLATE_ROUND = 12;
const PLATE_LIFTS = 10;
const PLATE_ABOVE = 28;
const PLATE_BELOW = 21;
const PLATE_HEAD = 46;
const PLATE_LINE = 30;
const SPEAKER_ROUND = 23;
const BIRD = [0, 95, 12, 62, 20, 36, 95, 74, 155, 60, 305, -30, 160, 16, 95, 14, 27, -12, 17, -50, 46, -145, 0, -72] as Array<Number>;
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
const SUBTITLE_AT_FOOT = 0.84;
// How dark the film gets behind its last words, of 255.
const WORDS_DIM = 150;
const SUBTITLE_APART = 0.062;
const STRIP_ASIDE = 7;
const STRIP_COLOUR = 0x90000000;
// Two faint arrows show where a finger strafes, until it has done so for a while.
const ARROWS = 0x757575;
const ARROWS_FOR_MS = 45000;
const STRAFED_MS = 1200;
// The opening's picture of the station comes nearer, towards this place in it.
const OUTSIDE_FROM = 1.0;
const OUTSIDE_TO = 1.35;
const NEARS_ACROSS = 0.3;
const NEARS_DOWN = 0.75;
const SPACE = 0x04050A;
const STATION_TOP_IN_PICTURE = 0.275;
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
    private var mBody as Graphics.FontType;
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
        mPlate = WatchUi.loadResource(Rez.Fonts.Plate) as WatchUi.FontResource;
        mHead = WatchUi.loadResource(Rez.Fonts.Head) as WatchUi.FontResource;
        mBig = WatchUi.loadResource(Rez.Fonts.Big) as WatchUi.FontResource;
        mFigures = mPlate;
        mBanners = mBody;
    }

    function loading(dc as Graphics.Dc, view as Stage, part as Float) as Void {
        dc.setColor(GROUND, GROUND);
        dc.clear();
        // The whole of it is there once the first frame is drawn, which may have needed the picture.
        if (part < 1) { mOutside = null; }
        mLogo = null;
        fetched([HEAD_BOLTS] as Array<Number>);
        line(dc, 211, mHead, levelNames()[view.number], WHITE);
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
        var from = WatchUi.loadResource(id) as WatchUi.BitmapResource;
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
            card(dc, w.level.name, "No pulse", "", "try again");
        } else {
            card(dc, clock(view.pastMs), "End of the line", hull((view as TernView).holes), "title");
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
        for (var i = 0; i < mSubtitle.size(); i++) { show(dc, 0.5, down + (i - mSubtitle.size() + 1) * SUBTITLE_APART, mSubtitle[i]); }
    }

    // Words on a dark strip, for bright rooms.
    private function backed(dc as Graphics.Dc, say as String, colour as Number) as Graphics.BufferedBitmap {
        var said = words(dc, mBody, say, colour);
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

    // One of the station's enamel plates: what it says, and below that where to go, which it types. It casts its shadow once it is open.
    private function sign(dc as Graphics.Dc, story as Story) as Void {
        var opened = story.wordsMs < SIGN_OPENS_MS ? story.wordsMs.toFloat() / SIGN_OPENS_MS : 1.0;
        var hint = story.hint;
        var cutAt = breaksAt(dc, hint);
        var wide = px(PLATE_WIDE);
        var high = px(PLATE_ABOVE + PLATE_HEAD + (hint.length() == 0 ? 0 : cutAt < 0 ? PLATE_LINE : 2 * PLATE_LINE) + PLATE_BELOW + PLATE_EDGE) * opened;
        var left = (mWidth - wide) / 2;
        var top = mHeight * SIGN_MIDDLE - high / 2;
        var edge = px(PLATE_EDGE);
        if (opened >= 1) {
            dc.setColor(PLATE_SHADE, Graphics.COLOR_TRANSPARENT);
            dc.fillRoundedRectangle(left + px(PLATE_LIFTS), top + px(PLATE_LIFTS), wide, high, px(PLATE_ROUND));
        }
        dc.setColor(PLATE_FRAME, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(left, top, wide, high, px(PLATE_ROUND));
        if (high <= 2 * edge) { return; }
        dc.setColor(PLATE, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(left + edge, top + edge, wide - 2 * edge, high - 2 * edge, px(PLATE_ROUND - PLATE_EDGE));
        if (opened < 1) { return; }
        var say = story.words;
        var cut = say.find("\n");
        if (cut != null) { say = say.substring(0, cut) + " " + say.substring(cut + 1, null); }
        dc.setColor(INK, Graphics.COLOR_TRANSPARENT);
        dc.drawText(mWidth / 2, top + px(PLATE_ABOVE + PLATE_EDGE + PLATE_HEAD / 2 - 5), mPlate, say, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        var typed = (story.wordsMs - SIGN_OPENS_MS) / LETTER_MS;
        var down = top + px(PLATE_ABOVE + PLATE_EDGE + PLATE_HEAD);
        if (cutAt < 0) {
            type(dc, down, hint, typed);
        } else {
            type(dc, down, hint.substring(0, cutAt) as String, typed);
            type(dc, down + px(PLATE_LINE), hint.substring(cutAt + 1, null) as String, typed - cutAt - 1);
        }
    }

    private function breaksAt(dc as Graphics.Dc, say as String) as Number {
        if (dc.getTextWidthInPixels(say, mBody) <= px(PLATE_WIDE - 2 * (PLATE_EDGE + PLATE_ROUND))) { return -1; }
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

    private function bar(dc as Graphics.Dc, part as Float) as Void {
        var left = (mWidth - px(BAR_WIDE)) / 2;
        dc.setColor(PILL_SHADE, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(left, px(256), px(BAR_WIDE), px(BAR_HIGH));
        dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(left, px(256), px(BAR_WIDE) * part, px(BAR_HIGH));
    }

    private function rule(dc as Graphics.Dc, down as Number) as Void {
        dc.setColor(RULE, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(0, px(down), mWidth, 1);
    }

    private function pill(dc as Graphics.Dc, middle as Numeric, top as Float, wide as Float) as Void {
        var high = mHeight * ROW_HIGH;
        dc.setColor(PILL_SHADE, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(middle - wide / 2 + px(PILL_RIGHT), top + px(PILL_DOWN), wide, high, high / 2);
        dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(middle - wide / 2, top, wide, high, high / 2);
    }

    private function slide(dc as Graphics.Dc, top as Float, wide as Float) as Boolean {
        var now = System.getTimer();
        var p = mPillFromTo;
        if (now - mPillDrawnAt > PILL_JUMPS_AFTER_MS) { mPillFromTo = [top, wide, top, wide] as Array<Float>; }
        var part = now - mSlidesAt >= PILL_SLIDES_MS ? 1.0 : (now - mSlidesAt).toFloat() / PILL_SLIDES_MS;
        if (mPillFromTo[2] != top || mPillFromTo[3] != wide) {
            mPillFromTo = [p[0] + (p[2] - p[0]) * part, p[1] + (p[3] - p[1]) * part, top, wide] as Array<Float>;
            mSlidesAt = now;
            part = 0.0;
        }
        mPillDrawnAt = now;
        p = mPillFromTo;
        pill(dc, mWidth / 2, p[0] + (p[2] - p[0]) * part, p[1] + (p[3] - p[1]) * part);
        return part > 0.5 || p[0] == p[2];
    }

    private function action(dc as Graphics.Dc, down as Number, key as String, does as String, first as Boolean) as Void {
        var keyWide = dc.getTextWidthInPixels(key, mBody) + 2 * px(PILL_ASIDE);
        var left = (mWidth - keyWide - px(KEY_APART) - dc.getTextWidthInPixels(does, mBody)) / 2;
        var top = px(down);
        var middle = top + mHeight * ROW_HIGH / 2;
        if (first) { pill(dc, left + keyWide / 2, top, keyWide); }
        dc.setColor(first ? INK : DIM, Graphics.COLOR_TRANSPARENT);
        dc.drawText(left + keyWide / 2, middle, mBody, key, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.setColor(first ? WHITE : DIM, Graphics.COLOR_TRANSPARENT);
        dc.drawText(left + keyWide + px(KEY_APART), middle, mBody, does, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    private function badge(dc as Graphics.Dc, down as Number) as Void {
        var x = mWidth / 2;
        var y = px(down);
        dc.setColor(0x292929, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x + 4, y + 4, px(24));
        dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x, y, px(24));
        dc.setColor(INK, Graphics.COLOR_TRANSPARENT);
        var grow = px(24) * 0.0024;
        for (var way = -1; way < 2; way += 2) {
            var points = [] as Array<Graphics.Point2D>;
            for (var i = 0; i < BIRD.size(); i += 2) { points.add([x + way * BIRD[i] * grow, y - BIRD[i + 1] * grow] as Graphics.Point2D); }
            dc.fillPolygon(points);
        }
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
        if (!(view as TernView).menu.lists) { front(dc, view as TernView); }
        menu(dc, view as TernView);
    }

    private function front(dc as Graphics.Dc, view as TernView) as Void {
        if (mLogo == null) { mLogo = WatchUi.loadResource(Rez.Drawables.Logo) as WatchUi.BitmapResource; }
        if (mOutside == null) { mOutside = WatchUi.loadResource(Rez.Drawables.Outside) as WatchUi.BitmapResource; }
        var logo = mLogo as WatchUi.BitmapResource;
        dc.setColor(SPACE, SPACE);
        dc.clear();
        mTurn.setMatrix([mWidth / (mOutside as WatchUi.BitmapResource).getWidth().toFloat(), 0.0, 0.0, 0.0, mWidth / (mOutside as WatchUi.BitmapResource).getWidth().toFloat(), mHeight * (view.menu.speakerDown() + SPEAKER_HIGH - STATION_TOP_IN_PICTURE)]);
        dc.drawBitmap2(0, 0, mOutside as WatchUi.BitmapResource, {:transform => mTurn});
        dc.drawBitmap((mWidth - logo.getWidth()) / 2, px(30), logo);
        speaker(dc, view.loud, mHeight * (view.menu.speakerDown() + SPEAKER_HIGH / 2));
    }

    // Until the sound is on it swells twice in each CALL_MS, sends out rings and says what a tap does.
    private function speaker(dc as Graphics.Dc, loud as Boolean, y as Float) as Void {
        var says = "Tap for sound";
        var round = px(SPEAKER_ROUND);
        var x = mWidth / 2.0;
        if (!loud) {
            x -= (px(KEY_APART) + dc.getTextWidthInPixels(says, mBody)) / 2;
            var since = System.getTimer() % CALL_MS;
            dc.setPenWidth(2);
            for (var i = 0; i < 2; i++) {
                var out = (since - i * BEAT_MS) / RIPPLE_MS.toFloat();
                if (out < 0 || out >= 1) { continue; }
                dc.setColor(out < 0.4 ? DIM : out < 0.7 ? PLATE_SHADE : RULE, Graphics.COLOR_TRANSPARENT);
                dc.drawCircle(x, y, round + 20 * out);
            }
            if (since < 2 * BEAT_MS) { round += (3 * Math.sin(Math.PI * (since % BEAT_MS) / BEAT_MS)).toNumber(); }
            dc.setColor(LIT, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x + px(SPEAKER_ROUND + KEY_APART), y, mBody, says, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
        }
        dc.setColor(GROUND, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x, y, round + 1);
        dc.setPenWidth(2);
        dc.setColor(loud ? WHITE : LIT, Graphics.COLOR_TRANSPARENT);
        dc.drawCircle(x, y, round);
        dc.drawLine(x - 11, y - 4, x - 6, y - 4);
        dc.drawLine(x - 11, y + 4, x - 6, y + 4);
        dc.drawLine(x - 11, y - 4, x - 11, y + 4);
        dc.drawLine(x - 6, y - 4, x, y - 9);
        dc.drawLine(x - 6, y + 4, x, y + 9);
        dc.drawLine(x, y - 9, x, y + 9);
        if (loud) {
            dc.drawArc(x, y, 6, Graphics.ARC_COUNTER_CLOCKWISE, 310, 50);
            dc.drawArc(x, y, 12, Graphics.ARC_COUNTER_CLOCKWISE, 310, 50);
        } else {
            dc.drawLine(x + 5, y - 4, x + 13, y + 4);
            dc.drawLine(x + 5, y + 4, x + 13, y - 4);
        }
        dc.setPenWidth(1);
    }

    private function scrim(dc as Graphics.Dc, colour as Number) as Void {
        dc.setFill(colour);
        dc.fillRectangle(0, 0, mWidth, mHeight);
    }

    // The rows of a menu, over the station or the level.
    private function menu(dc as Graphics.Dc, view as TernView) as Void {
        var menu = view.menu;
        if (menu.lists) {
            dc.setColor(GROUND, GROUND);
            dc.clear();
        } else if (view.at != AT_TITLE) {
            scrim(dc, SCRIM);
            rule(dc, RULE_AT);
        }
        if (menu.lists || view.at != AT_TITLE) {
            line(dc, HEADING_AT, mHead, view.note.length() > 0 ? view.note : menu.lists ? "Levels" : menu.debugs ? "Debug" : "Paused", WHITE);
        }
        rows(dc, view, menu.down(view.at == AT_TITLE));
    }

    private function rows(dc as Graphics.Dc, view as TernView, down as Float) as Void {
        var menu = view.menu;
        var first = menu.top();
        var shown = menu.shown();
        var under = slide(dc, mHeight * (down + ROW_HIGH * (menu.pick - first)), dc.getTextWidthInPixels(menu.label(menu.pick, view), mBody) + 2 * px(PILL_ASIDE));
        for (var i = 0; i < shown; i++) {
            dc.setColor(first + i == menu.pick && under ? INK : view.at == AT_TITLE && !menu.lists ? LIT : ROW_INK, Graphics.COLOR_TRANSPARENT);
            dc.drawText(mWidth / 2, mHeight * (down + ROW_HIGH * (i + 0.5)), mBody, menu.label(first + i, view), Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }
        if (menu.lists) { line(dc, 360, mBody, (listed() - OFF_STORY) + " levels", ROW_INK); }
        // More of the list is above or below.
        dc.setColor(ROW_INK, Graphics.COLOR_TRANSPARENT);
        if (first > 0) { arrow(dc, down - 0.012, -1); }
        if (first + shown < menu.size()) { arrow(dc, menu.lists ? 0.82 : down + ROW_HIGH * shown + 0.012, 1); }
    }

    function saved(dc as Graphics.Dc, view as TernView) as Void {
        if (view.menu.asks) {
            asks(dc);
            return;
        }
        var menu = view.menu;
        var it = view.saves[menu.pick];
        dc.setColor(INK, INK);
        dc.clear();
        var seen = view.seen;
        if (seen != null && seen.done()) {
            dc.drawBitmap(0, 0, seen.picture);
            if (seen.dark() > 0) { scrim(dc, seen.dark() << 24); }
        } else {
            bar(dc, seen == null ? 0.0 : seen.part());
        }
        dc.setFill(SAVED_SCRIM);
        dc.fillRectangle(0, 0, mWidth, px(80));
        dc.fillRectangle(0, px(346), mWidth, px(120));
        var when = Time.Gregorian.info(new Time.Moment(it[SAVE_AT]), Time.FORMAT_SHORT);
        line(dc, 54, mBody, when.day.format("%02d") + "." + (when.month as Number).format("%02d") + "  " + when.hour.format("%02d") + ":" + when.min.format("%02d"), LIT);
        line(dc, 372, mPlate, levelNames()[it[SAVE_LEVEL]], WHITE);
        line(dc, 408, mBody, clock(it[SAVE_MS]) + "   " + (menu.pick + 1) + " of " + view.saves.size(), LIT);
        if (menu.size() < 2) { return; }
        dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
        arrow(dc, 0.05, -1);
        arrow(dc, 0.95, 1);
    }

    private function asks(dc as Graphics.Dc) as Void {
        dc.setColor(GROUND, GROUND);
        dc.clear();
        line(dc, 78, mHead, "Delete this save?", WHITE);
        badge(dc, 148);
        action(dc, 202, "Start:", "delete", true);
        action(dc, 264, "Back:", "keep", false);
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
            card(dc, clock(view.pastMs), "Good night", hull(view.holes), "title");
            return;
        }
        var turned = it.turned();
        if (turned >= 0) { woken(dc, turned, view.holes); }
        if (it.lineFor > 0 && it.ms < FINALE_WORDS_MS) { subtitle(dc, SPOKEN[it.line], KEEPER_SAYS[it.line], it.ms < FINALE_LID_MS ? SUBTITLE_AT_FOOT : turned < 0 ? SUBTITLE_DOWN : SUBTITLE_UNDER_HINT); }
        if (it.ms > FINALE_WORDS_MS) {
            var dims = (it.ms - FINALE_WORDS_MS) / 6;
            dc.setFill((dims > WORDS_DIM ? WORDS_DIM : dims) << 24);
            dc.fillRectangle(0, 0, mWidth, mHeight);
            text(dc, 0.42, mHead, "Good night,", WHITE);
            text(dc, 0.52, mHead, "mechanic", WHITE);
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
        return holes == 0 ? "No holes in the hull" : holes + (holes == 1 ? " hole" : " holes") + " in the hull";
    }

    private function card(dc as Graphics.Dc, over as String, title as String, under as String, does as String) as Void {
        scrim(dc, SCRIM);
        line(dc, 69, mPlate, over, 0x888888);
        rule(dc, 98);
        line(dc, 183, mBig, title, WHITE);
        if (under.length() > 0) { line(dc, 228, mBody, under, LIT); }
        action(dc, 259, "Start:", does, true);
    }

    private function clock(ms as Number) as String {
        var hours = ms / 3600000;
        return (hours > 0 ? hours + ":" + (ms / 60000 % 60).format("%02d") : ms / 60000) + ":" + (ms / 1000 % 60).format("%02d");
    }
}
