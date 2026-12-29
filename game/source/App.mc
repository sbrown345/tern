import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.WatchUi;

const SPEAKER_ZONE = 100;
// A browser has a volume of its own.
(:onWatch)
const STARTS_LOUD = false;
(:inBrowser)
const STARTS_LOUD = true;
// Above and below a menu's rows, where a web page's arrow keys touch the screen.
const ROWS_FEEL_FROM = 54 / 466.0;
const ROWS_FEEL_TO = 438 / 466.0;
// How far down the top corners reach.
const BEND_PART = 0.33;
const SKIRT_PIECES = 4;
const NOT_IN_BOOK = 1023;
const DECK_TINT = 0x5A6270;
const DECK_RIM = 0xC87840;
// Leaves room for a piece of a link before the frame gets too long for play.
const LINK_UNTIL_MS = 80;
const QUIET_MS = 50;
const NOTED_MS = 2500;
// People press again while a black screen opens, and mean nothing on the title by it.
const TITLE_DEAF_MS = 500;
const SWIPE_HINT = "Swipe up: next drum";
const NO_ROCKETS = "No charges";
const MORE_ROCKETS = "Charges";
// The levels at the end of the list that no other leads to.
const OFF_STORY = 2;
// Each drum that a level hands out, and that level's number. Whoever starts at a later one has it already.
const FOUND = [[FLARE, 2], [ARC, 3], [RIVETS, 4], [LINKER, 5]] as Array<Array<Number> >;

function listed() as Number {
    return levelNames().size();
}

function scriptFor(level as Level) as Script? {
    return new Story(level);
}

class TernApp extends Application.AppBase {
    private var mView as TernView?;

    function initialize() {
        AppBase.initialize();
    }

    function onStop(state as Dictionary?) as Void {
        var view = mView;
        if (view != null) { view.pack(); }
    }

    function getInitialView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] {
        var view = new TernView();
        mView = view;
        return [view, new MenuControls(view)];
    }
}

class TernView extends Stage {
    // In the outer hull in the levels before this one. Each cost the sleepers air.
    var holes as Number = 0;
    var menu as Menu = new Menu();
    // On a watch, every launch is silent until the player asks for sound.
    var loud as Boolean = STARTS_LOUD;
    var times as Boolean = false;
    var safe as Boolean = false;
    // Plays by itself, and whether it has come to the end.
    var pilot as Pilot?;
    var flown as Boolean = false;
    private var mShipTest as ShipTest?;
    // Whether what is drawn is the level at its other time.
    private var mThen as Boolean = false;
    // While the visor moves, the room as it was drawn last, then at the other time.
    private var mOnto as Graphics.Dc?;
    private var mViews as Array<Graphics.BufferedBitmap> = [] as Array<Graphics.BufferedBitmap>;
    private var mWidth as Number = 0;
    private var mHeight as Number = 0;
    private var mEndedAt as Number = 0;
    var finale as Finale?;
    private var mTitleDrawn as Boolean = false;
    private var mTitleSeenAt as Number?;
    private var mFingerEarly as Boolean = false;
    private var mFilmedAt as Number = 0;
    private var mFilmLog as FilmLog?;
    // The story that was left, whose parts still know it.
    private var mLeft as Story?;
    // The last walls of the book in hand, and from which on, while an end of a link is on one of them.
    private var mBook as Array<Number>?;
    private var mFrom as Number = 0;
    private var mAjar as Number = 1;
    // Which way the player faces, and the clip, while what shows through an end is drawn.
    private var mTurn as Array<Float> = [] as Array<Float>;
    private var mClip as Array<Number> = [] as Array<Number>;
    private var mSaving as Saving?;
    // What a menu says over its rows for a moment, and until when.
    var note as String = "";
    private var mNoteUntil as Number = 0;
    // The saved games, while they are looked through, and the picture of the one in view.
    var saves as Array<Array<Number> > = [] as Array<Array<Number> >;
    var seen as Shown?;
    // Those of the saves looked at so far, by their number, and whether there is room to draw the next ones early.
    private var mShown as Dictionary<Number, Shown> = {} as Dictionary<Number, Shown>;
    private var mEarly as Boolean = true;
    // How often drawing the picture that is waited for has failed.
    private var mFailed as Number = 0;
    private var mKept as Array?;

    function initialize() {
        Stage.initialize();
        refill(0);
        menu.open(false, savedGames().size() > 0);
    }

    protected function overlay(width as Number, height as Number) as Overlay {
        return new Screens(width, height);
    }

    protected function label(n as Number) as String {
        return levelNames()[n];
    }

    protected function hear(width as Number, height as Number) as Void {
        mWidth = width;
        mHeight = height;
        listen();
    }

    // Whether the menu is up.
    function chooses() as Boolean {
        return at == AT_TITLE || at == AT_PAUSE;
    }

    // Whether the title came up too lately for a button or a finger to be meant for it.
    function deaf() as Boolean {
        return at == AT_TITLE && (mTitleSeenAt == null || System.getTimer() - (mTitleSeenAt as Number) < TITLE_DEAF_MS);
    }

    function lands() as Void {
        mFingerEarly = deaf();
    }

    // Comes when a finger first moves, which can be long after it landed.
    function slides() as Void {
        if (deaf()) { mFingerEarly = true; }
    }

    // Whether what a finger has just done isn't for the title, as it landed too early.
    function misses() as Boolean {
        var early = at == AT_TITLE && (mFingerEarly || deaf());
        mFingerEarly = false;
        return early;
    }

    // The title's first picture is on the screen only by its second frame.
    private function noticeTitle() as Void {
        if (at != AT_TITLE || mTitleSeenAt != null) { return; }
        if (mTitleDrawn) { mTitleSeenAt = System.getTimer(); }
        mTitleDrawn = true;
    }

    function rush() as Adrenaline {
        return ((world as World).script as Story).rush as Adrenaline;
    }

    // Whether time is slow, or the gun fires at what was marked.
    function rushes() as Boolean {
        return at == AT_PLAY && world != null && walls != null && rush().busy();
    }

    protected function passes(w as World, ms as Number) as Number {
        var rush = (w.script as Story).rush as Adrenaline;
        var kept = (w.script as Story).kept;
        if (kept != null) {
            restore(w, kept);
            return 0;
        }
        var was = rush.phase;
        if (was == RUSH_IDLE && rush.charge == null) { return ms; }
        var left = rush.pace(ms, w);
        if (was != rush.phase && (was == RUSH_IDLE || rush.phase == RUSH_IDLE)) {
            touch.forget();
            listen();
        }
        return left;
    }

    // As in Kitbash, but the top corners walk round a bend, and the lowest ones back round one. Those are off the round screen, where only the keys of a web page reach.
    private function hold(width as Number, height as Number) as Void {
        var side = (width * SIDE_PART).toNumber();
        var low = (height * LOW_PART).toNumber();
        var bend = (height * BEND_PART).toNumber();
        var foot = (height * ROWS_FEEL_TO).toNumber();
        setLayout([
            zone("bend left", 0, 0, side, bend), zone("bend right", width - side, 0, side, bend),
            zone("left", 0, bend, side, low - bend), zone("right", width - side, bend, side, low - bend),
            zone("strafe left", 0, low, side, foot - low), zone("strafe right", width - side, low, side, foot - low),
            zone("back left", 0, foot, side, height - foot), zone("back right", width - side, foot, side, height - foot),
            zone("walk", side, 0, width - 2 * side, low), zone("back", side, low, width - 2 * side, height - low)
        ] as Array<WatchUi.Drawable>);
    }

    // Lays out the menu's rows for a finger, or what it can do in play.
    private function listen() as Void {
        if (mWidth == 0) { return; }
        if (rushes()) {
            // Without zones a tap comes with its place.
            setLayout([] as Array<WatchUi.Drawable>);
            return;
        }
        if (!chooses()) {
            hold(mWidth, mHeight);
            return;
        }
        var head = (mHeight * ROWS_FEEL_FROM).toNumber();
        var foot = (mHeight * ROWS_FEEL_TO).toNumber();
        var rows = [zone("up", 0, 0, mWidth, head), zone("down", 0, foot, mWidth, mHeight - foot)] as Array<WatchUi.Drawable>;
        if (menu.covers()) {
            rows.add(zone("0", 0, head, mWidth, foot - head));
            setLayout(rows);
            return;
        }
        var down = menu.down(at == AT_TITLE);
        var high = menu.high(at == AT_TITLE);
        for (var i = 0; i < menu.shown(); i++) { rows.add(zone(i.toString(), 0, (mHeight * (down + high * i)).toNumber(), mWidth, (mHeight * high).toNumber())); }
        if (at == AT_TITLE && !menu.lists) {
            var first = (mHeight * down).toNumber();
            var last = (mHeight * (down + high * menu.shown())).toNumber();
            var top = (mHeight * SPEAKER_FEELS_FROM).toNumber();
            if (top < last) { top = last; }
            rows.add(zone(SPEAKER_ZONE.toString(), 0, top, mWidth, foot - top));
            // Only a zone tells when a finger lands, so the rest of the title has some that do nothing.
            rows.add(zone("none", 0, head, mWidth, first - head));
            if (top > last) { rows.add(zone("none", 0, last, mWidth, top - last)); }
        }
        setLayout(rows);
    }

    function pause() as Void {
        Stage.pause();
        menu.open(true, savedGames().size() > 0);
        listen();
    }

    function resume() as Void {
        at = AT_PLAY;
        listen();
    }

    function unlist() as Void {
        menu.close();
        forgetShown();
        listen();
    }

    private function save() as Void {
        var w = world;
        var why = w == null || loads() || w.over != OVER_NOT ? "Not yet" : (w.script as Story).unsaved(w);
        if (why.length() == 0 && savedGames().size() >= MOST_SAVES) { why = SAVES_FULL; }
        if (why.length() > 0) {
            say(why);
            return;
        }
        var it = w as World;
        mSaving = new Saving(self, [stampOf(it.level), holes, pastMs, first, mCarryHealth, mCarryAmmo, mCarryRockets, owned, spoken, dodged, (it.script as Story).keep(it)], number, pastMs + it.ms);
        note = "Saving";
    }

    private function say(words as String) as Void {
        note = words;
        mNoteUntil = System.getTimer() + NOTED_MS;
    }

    function saving() as Boolean {
        return mSaving != null;
    }

    // What the frame shows of the room, without the gun and all that lies over the view.
    private function sketch(w as World) as Void {
        tape = new Tape(mWidth, mHeight, [] as Array<Array>, [] as Array<Graphics.BufferedBitmap>, 0);
        (mSaving as Saving).tape = tape;
        var dc = (tape as Object) as Graphics.Dc;
        (mSaving as Saving).since = System.getTimer();
        try {
            picture(dc, w);
            linked(dc, w);
            hang(dc, w);
        } finally {
            tape = null;
        }
    }

    // Puts what one screen in sight shows before the frame that shows it, or returns false if none is left. Each is a callback's work. One camera can see another's screen.
    private function screened(w as World, it as Saving) as Boolean {
        var cameras = (w.script as Story).cameras;
        for (var i = 0; i < cameras.size(); i++) {
            if (cameras[i].empty == null || cameras[i].seenAt < it.since || it.filmed.indexOf(i) >= 0) { continue; }
            it.filmed.add(i);
            var on = it.tape as Tape;
            var frame = on.all;
            on.all = [] as Array<Array>;
            tape = on;
            try {
                cameras[i].develop(still(w, cameras[i].at, mWidth, FEED_ROWS));
                people(w, cameras[i], it.since);
            } catch (e instanceof Graphics.OutOfGraphicsMemoryException) {
                // That screen is blank then.
                on.all = [] as Array<Array>;
            } finally {
                tape = null;
            }
            on.all.addAll(frame);
            return true;
        }
        return false;
    }

    // Where a picture that was drawn is from, and which pixel of that it begins at. A camera's own has no place to come from. `many` is how many sheets there are, as counting them takes long.
    function origin(picture as Object, surfaces as Array<Graphics.BufferedBitmap>, many as Number) as Array<Number> {
        var kit = mKit as Kit;
        var at = (surfaces as Array).indexOf(picture);
        if (at >= 0) { return [FROM_SURFACE << 16 | at, 0, 0] as Array<Number>; }
        var cut = kit.origin(picture);
        if (cut != null) {
            return [cut[0] < many ? FROM_SHEET << 16 | cut[0] : FROM_LIT << 16 | cut[0] - many, cut[1], cut[2]] as Array<Number>;
        }
        var those = [kit.planes, kit.sprites, kit.models, kit.steps, (mLights as Lights).pictures(), [kit.sky]] as Array<Array>;
        var from = [FROM_PLANE << 16 | number << 8, FROM_SPRITE << 16, FROM_MODEL << 16, FROM_FIXED << 16 | FIXED_TREAD, FROM_LIGHT << 16, FROM_FIXED << 16 | FIXED_SKY] as Array<Number>;
        for (var i = 0; i < those.size(); i++) {
            at = those[i].indexOf(picture);
            if (at >= 0) { return [from[i] + at, 0, 0] as Array<Number>; }
        }
        var meshes = (world as World).level.meshes;
        var which = meshes.keys() as Array<Number>;
        for (var i = 0; i < which.size(); i++) {
            if ((meshes[which[i]] as Mesh).sheet == picture) { return [FROM_MESH << 16 | which[i], 0, 0] as Array<Number>; }
        }
        var own = ((world as World).script as Story).origin(picture);
        return own != null ? own : [FROM_NOWHERE, 0, 0] as Array<Number>;
    }

    // Shows the saved games, the last one first. The level behind them gives its room to their pictures.
    private function browse() as Void {
        saves = savedGames().reverse() as Array<Array<Number> >;
        if (saves.size() == 0) {
            unlist();
            menu.open(at == AT_PAUSE, false);
            listen();
            return;
        }
        // Also when no walls stand, as a level that was left leaves its kit behind, and a picture needs that room.
        pack();
        // A paused level keeps large pictures of its own.
        mEarly = world == null;
        mFailed = 0;
        menu.look(saves.size());
        listen();
    }

    function turn(by as Number) as Void {
        menu.move(by);
        if (!menu.saves) { return; }
        seen = null;
        mFailed = 0;
        dropFar();
    }

    function scrap() as Void {
        if (menu.saves) { menu.asks = true; }
    }

    private function load(it as Array<Number>) as Void {
        var a = Application.Storage.getValue("s" + it[SAVE_ID]) as Array?;
        if (a == null) { return; }
        var n = it[SAVE_LEVEL];
        forgetShown();
        refill(n);
        holes = a[1] as Number;
        pastMs = a[2] as Number;
        first = a[3] as Number;
        chosen = n;
        mCarryHealth = a[4] as Number;
        mCarryAmmo = a[5] as Number;
        mCarryRockets = a[6] as Number;
        owned = a[7] as Array<Number>;
        spoken = a[8] as Array<Number>;
        dodged = a[9] as Boolean;
        told = n;
        mKept = a;
        menu.open(true, true);
        resume();
        enter(n);
    }

    // Before the first frame of play. A level that has changed since then starts from its beginning.
    private function restore(w as World, kept as Array) as Void {
        var story = w.script as Story;
        story.kept = null;
        if (kept[0] == stampOf(w.level)) {
            story.take(kept[10] as Array, w);
        } else {
            w.say("Level has changed");
        }
    }

    protected function voice() as Sound {
        var made = new Heard();
        made.on = loud;
        made.quiet(beds()[number]);
        return made;
    }

    function turnSound() as Void {
        loud = !loud;
        if (sound == null) { sound = voice(); }
        (sound as Sound).on = !loud;
        (sound as Sound).toggle();
    }

    function tap(row as Number?) as Void {
        try {
            taps(row);
        } catch (e instanceof Graphics.OutOfGraphicsMemoryException) {
            shorten(e);
        }
    }

    private function taps(row as Number?) as Void {
        if (row == null || mSaving != null) { return; }
        if (row == SPEAKER_ZONE) {
            turnSound();
            return;
        }
        if (!menu.covers()) { menu.pick = menu.top() + row; }
        pick();
    }

    private function pick() as Void {
        if (mSaving != null) { return; }
        if (menu.saves) {
            var it = saves[menu.pick];
            if (!menu.asks) {
                load(it);
                return;
            }
            forgetSave(it);
            mShown.remove(it[SAVE_ID]);
            seen = null;
            browse();
            return;
        }
        if (menu.chart != null || menu.about) {
            unlist();
            return;
        }
        if (menu.page > 0) {
            if (menu.page < CONTROL_PAGES) { menu.move(1); } else { unlist(); }
            return;
        }
        if (menu.lists) {
            start(menu.pick);
            return;
        }
        var row = menu.picked();
        if (row == ROW_PLAY) {
            start(chosen);
        } else if (row == ROW_LEVELS) {
            menu.list(at == AT_TITLE ? chosen : number);
            listen();
        } else if (row == ROW_SOUND) {
            turnSound();
        } else if (row == ROW_SAVE) {
            save();
        } else if (row == ROW_LOAD) {
            browse();
        } else if (row == ROW_MAP) {
            menu.map(new Chart((world as World).level, mWidth));
            listen();
        } else if (row == ROW_CONTROLS) {
            menu.explain();
            listen();
        } else if (row == ROW_ABOUT) {
            menu.about = true;
            listen();
        } else if (row == ROW_DEBUG) {
            menu.debug();
            listen();
        } else if (row == ROW_DEMO) {
            demo(0);
        } else if (row == ROW_WINDOW) {
            resume();
            lookOut();
        } else if (row == ROW_SHIP) {
            testShip();
        } else if (row >= ROW_TIMES) {
            test(row, world as World);
        } else if (row == ROW_TITLE) {
            leave();
        } else {
            resume();
            if (row == ROW_AGAIN) { enter(number); }
        }
    }

    function demo(n as Number) as Void {
        flown = false;
        pilot = new Pilot(self);
        begin(n, false);
    }

    function testShip() as Void {
        begin(DECK_LEVEL, false);
        mShipTest = new ShipTest(self);
    }

    function lookOut() as Void {
        demo(DECK_LEVEL);
        (pilot as Pilot).paneRound = FIRST_PANE_ROUND;
    }

    private function test(row as Number, w as World) as Void {
        if (row == ROW_TIMES) {
            times = !times;
        } else if (row == ROW_SAFE) {
            safe = !safe;
        } else if (row == ROW_FILL) {
            w.health = FULL_HEALTH;
            w.ammo = FULL_AMMO;
            w.rockets = FULL_ROCKETS;
            owned = EVERY_DRUM;
            w.carries = owned;
        } else if (row == ROW_FILM) {
            resume();
            at = AT_WON;
            ends();
        } else {
            start((number + 1) % listed());
        }
    }

    // From its opening, as a new game.
    private function start(n as Number) as Void {
        refill(n);
        first = n;
        chosen = n;
        resume();
        enter(n);
    }

    private function flies(by as Pilot) as Boolean {
        try {
            return by.fly();
        } catch (e instanceof Graphics.OutOfGraphicsMemoryException) {
            shorten(e);
            return true;
        }
    }

    // Only the station is behind the title, and no level is held.
    function onUpdate(dc as Graphics.Dc) as Void {
        part();
        if (pilot != null && flies(pilot as Pilot)) {
            WatchUi.requestUpdate();
            return;
        }
        if (mShipTest != null && !(mShipTest as ShipTest).goes()) {
            mShipTest = null;
            if (at != AT_TITLE) { leave(); }
        }
        if (finale != null) {
            film(dc, finale as Finale);
            return;
        }
        noticeTitle();
        if (note.length() > 0 && mSaving == null && System.getTimer() > mNoteUntil) { note = ""; }
        if (chooses() && menu.saves) {
            look(dc);
            return;
        }
        if (at != AT_TITLE) {
            Stage.onUpdate(dc);
            if (mShipTest != null) { (mShipTest as ShipTest).number(dc); }
            // From here, as a hole in a wall takes nearly all of the stack.
            if (mSaving != null && (mSaving as Saving).tape == null) { sketch(world as World); } else { goOnSaving(); }
            return;
        }
        if (walls != null) { pack(); }
        (mOverlay as Screens).title(dc, self);
        WatchUi.requestUpdate();
    }

    // Apart from onUpdate, whose own names take stack from all that is drawn.
    private function goOnSaving() as Void {
        var it = mSaving;
        if (it == null) { return; }
        if (!screened(world as World, it)) { keep(it); }
    }

    private function keep(it as Saving) as Void {
        var over = it.advance();
        if (over.length() == 0) { return; }
        mSaving = null;
        say(over);
        if (at == AT_PAUSE) { menu.offerLoad(); }
    }

    private function shownAt(which as Number) as Shown {
        var id = saves[which][SAVE_ID];
        var known = mShown[id];
        if (known == null) {
            known = new Shown(id, mWidth, mHeight);
            mShown.put(id, known);
        }
        return known;
    }

    // Draws some of the picture before this one or after it.
    private function early() as Void {
        for (var way = 1; way >= -1; way -= 2) {
            var it = shownAt((menu.pick + way + saves.size()) % saves.size());
            if (it.done()) { continue; }
            it.advance(EARLY_FOR_MS);
            return;
        }
    }

    // Keeps the pictures of the saves next to this one, but none that is only half drawn, as that holds many others.
    private function dropFar() as Void {
        var kept = {} as Dictionary<Number, Shown>;
        for (var way = -KEEPS_ASIDE; way <= KEEPS_ASIDE; way++) {
            var id = saves[(menu.pick + way + KEEPS_ASIDE * saves.size()) % saves.size()][SAVE_ID];
            var it = mShown[id];
            if (it != null && (way == 0 || it.done())) { kept.put(id, it); }
        }
        mShown = kept;
    }

    private function forgetShown() as Void {
        seen = null;
        mShown = {} as Dictionary<Number, Shown>;
    }

    private function look(dc as Graphics.Dc) as Void {
        if (!blind()) {
            try {
                if (seen == null) { seen = shownAt(menu.pick); }
                var it = seen as Shown;
                if (!it.done()) { it.advance(DRAWS_FOR_MS); } else if (mEarly && it.settled()) { early(); }
            } catch (e) {
                // Whatever it is, the save can still be loaded without its picture.
                System.println("picture of save " + saves[menu.pick][SAVE_ID] + " failed: " + e.getErrorMessage());
                without();
            }
        }
        (mOverlay as Screens).saved(dc, self);
        WatchUi.requestUpdate();
    }

    // Whether there is no picture of the chosen save, and won't be.
    function blind() as Boolean {
        return seen == null && mFailed >= PICTURE_TRIES;
    }

    // After a picture failed: makes room and leaves out those that nobody asked for yet, then gives up on this one too.
    private function without() as Void {
        var it = seen;
        pack();
        forgetShown();
        mEarly = false;
        if (it != null && it.done()) {
            seen = it;
            mShown.put(saves[menu.pick][SAVE_ID], it);
        } else {
            mFailed++;
        }
    }

    // Only once the frame that left it is over, as that may still use them.
    private function part() as Void {
        if (mLeft != null) { (mLeft as Story).drop(); }
        mLeft = null;
    }

    // The story's end has the watch to itself, as its pictures need the room of a level's.
    private function film(dc as Graphics.Dc, it as Finale) as Void {
        if (walls != null) { pack(); }
        var now = System.getTimer();
        var step = now - mFilmedAt;
        mFilmedAt = now;
        if (!it.over()) {
            it.advance(step > MAX_REAL_MS ? MAX_REAL_MS : step, sound);
            if (it.over()) { mEndedAt = now; }
            if (DEBUGS) { (mFilmLog as FilmLog).add(it, step, sound != null && (sound as Sound).on); }
        }
        (mOverlay as Screens).finale(dc, self, it);
        WatchUi.requestUpdate();
    }

    // The walls that come back are those of now, whatever the visor showed.
    function pack() as Void {
        Stage.pack();
        mThen = false;
        mViews = [] as Array<Graphics.BufferedBitmap>;
    }

    protected function enter(n as Number) as Void {
        mViews = [] as Array<Graphics.BufferedBitmap>;
        // The level that was left for the title keeps its kit, for when it is played again. A new level's own pictures need that room at once.
        if (world == null && mKit != null && (mKit as Kit).wanted != n) { pack(); }
        if (world != null) {
            part();
            mLeft = (world as World).script as Story;
            if (number == n) {
                // The new one makes the same pictures, and there's no room for them twice.
                (world as World).script = null;
                part();
            }
        }
        if (mThen) {
            mThen = false;
            if (walls != null) { goTo(false); }
        }
        Stage.enter(n);
        if (mKept != null && world != null) {
            var story = (world as World).script as Story;
            story.kept = mKept;
            mKept = null;
        }
        if (sound != null) { (sound as Sound).quiet(beds()[n]); }
    }

    function begin(n as Number, bot as Boolean) as Void {
        refill(n);
        Stage.begin(n, bot);
        listen();
    }

    function leave() as Void {
        mKept = null;
        mSaving = null;
        chosen = at == AT_WON ? first : number;
        finale = null;
        choose(0);
        at = AT_TITLE;
        mTitleDrawn = false;
        mTitleSeenAt = null;
        mFingerEarly = true;
        touch.forget();
        refill(chosen);
        mViews = [] as Array<Graphics.BufferedBitmap>;
        mThen = false;
        if (world != null) {
            part();
            mLeft = (world as World).script as Story;
        }
        clear(chosen);
        if (sound != null) { (sound as Sound).quiet(beds()[chosen]); }
        menu.open(false, savedGames().size() > 0);
        listen();
    }

    // From a level's loading card, which hides the pause menu too, goes back to the title.
    function quits() as Boolean {
        if (at == AT_TITLE || finale != null || !loads() || chooses() && menu.saves || saving()) { return false; }
        leave();
        pack();
        return true;
    }

    private function refill(n as Number) as Void {
        pastMs = 0;
        holes = 0;
        told = -1;
        spoken = [] as Array<Number>;
        owned = [GUN, LAUNCHER] as Array<Number>;
        for (var i = 0; i < FOUND.size(); i++) {
            if (n > FOUND[i][1]) { owned.add(FOUND[i][0]); }
        }
        mCarryHealth = FULL_HEALTH;
        mCarryAmmo = FIRST_AMMO;
        mCarryRockets = 0;
    }

    function swipe() as Void {
        var w = world;
        if (w != null && (w.script as Story).visor != null && ((w.script as Story).visor as Visor).down) {
            lower(w, false);
            return;
        }
        var before = w == null ? GUN : w.weapon;
        Stage.swipe();
        if (w != null && w.weapon != before) { w.say(DRUM_NAMES[w.weapon]); }
    }

    // For a link, as soon as its drum is in hand and then an end of it is there. Else the words of the next drum.
    protected function spare(dc as Graphics.Dc, w as World, spentMs as Number) as Boolean {
        if (at != AT_PLAY || w.staged || rush().phase != RUSH_IDLE) { return false; }
        if (spentMs > LINK_UNTIL_MS) { return true; }
        var gates = ((w.script as Story).arms as Arms).gates;
        if (mThrough == null && w.weapon == LINKER) {
            through();
            return true;
        }
        for (var i = 0; i < 2; i++) {
            var g = gates[i];
            if (g != null && lookAhead(w, g.cell, g.past())) { return true; }
        }
        if (gates[0] != null && gates[1] == null && through().lookFrom(w, (gates[0] as Gate).cell)) { return true; }
        return spentMs < QUIET_MS && w.calm() && (mOverlay as Screens).ready(dc, w);
    }

    protected function outside(dc as Graphics.Dc, made as Walls) as Boolean {
        var story = (world as World).script as Story;
        if (story.sunside != null) {
            (story.sunside as Sunside).beyond(dc, made);
            (story.sunside as Sunside).farther(dc, made);
            return true;
        }
        var outlook = story.outlook;
        if (outlook == null || story.pane.size() > 0) { return false; }
        if (story.deck != null) {
            (story.deck as Deck).beyond(dc, made, outlook);
        } else {
            outlook.draw(dc, made);
        }
        return true;
    }

    protected function underfoot(dc as Graphics.Dc, made as Walls) as Void {
        var story = (world as World).script as Story;
        if (story.deck != null) { (story.deck as Deck).shine(dc, made); }
        if (story.pane.size() > 0) { (story.outlook as Outlook).through(dc, made, story.pane); }
        if (story.sunside != null) { (story.sunside as Sunside).shade(dc, made); }
    }

    protected function shuts(w as World) as Boolean {
        var arms = (w.script as Story).arms as Arms;
        if (!arms.linked()) { return false; }
        for (var i = 0; i < 2; i++) {
            var g = arms.gates[i] as Gate;
            if (g.fills(walls as Walls)) { return true; }
        }
        return false;
    }

    protected function holds(book as Array<Number>, from as Number, ajar as Number) as Boolean {
        var gates = (((world as World).script as Story).arms as Arms).gates;
        if (gates[0] == null && gates[1] == null) { return false; }
        mBook = book;
        mFrom = from;
        mAjar = ajar;
        return true;
    }

    // For the visor, the room at both times is drawn once each. Those two pictures are all that shows until it has come to rest, as both rooms in every frame would take twice as long.
    protected function canvas(dc as Graphics.Dc, w as World) as Graphics.Dc? {
        if ((w.script as Story).rime != null) { return null; }
        var visor = (w.script as Story).visor;
        if (visor == null) { return dc; }
        if (mViews.size() == 2) {
            mOnto = null;
            if (!visor.rests()) { return null; }
            visor.ready = false;
            mViews = [] as Array<Graphics.BufferedBitmap>;
        }
        if (mViews.size() == 0) {
            if (visor.down == mThen) { return dc; }
            if (visor.rests()) {
                turnTo(w, visor);
                return dc;
            }
        } else {
            turnTo(w, visor);
        }
        mViews.add($.buffer({:width => mWidth, :height => mHeight, :colorDepth => 16}));
        visor.ready = mViews.size() == 2;
        mOnto = mViews[mViews.size() - 1].getDc();
        return mOnto;
    }

    private function turnTo(w as World, visor as Visor) as Void {
        mThen = visor.down;
        goTo(mThen);
        visor.dress(w, mThen);
    }

    private function wipe(dc as Graphics.Dc, visor as Visor) as Void {
        var first = mThen == (mViews.size() == 2) ? 0 : 1;
        dc.drawBitmap(0, 0, mViews[mViews.size() == 2 ? first : 0]);
        if (mViews.size() < 2 || visor.part <= 0) { return; }
        dc.setClip(0, 0, mWidth, visor.edge(mHeight));
        dc.drawBitmap(0, 0, mViews[1 - first]);
        dc.clearClip();
    }

    function swipeDown() as Void {
        var w = world;
        if (at == AT_PLAY && w != null && (w.script as Story).scene == null) { lower(w, true); }
    }

    private function lower(w as World, down as Boolean) as Void {
        var visor = (w.script as Story).visor;
        if (visor == null || !visor.owned || visor.down == down) { return; }
        visor.down = down;
        w.sound(CUE_SERVO);
    }

    protected function rest(dc as Graphics.Dc, w as World) as Void {
        var visor = (w.script as Story).visor;
        touch.minds = visor != null && visor.owned;
        if (mViews.size() > 0) {
            if (mOnto != null) { hang(mOnto as Graphics.Dc, w); }
            wipe(dc, visor as Visor);
            utter(w.script as Story);
            return;
        }
        linked(dc, w);
        hang(dc, w);
        watch(w);
        utter(w.script as Story);
    }

    // What hangs in the air of the whole room.
    private function hang(dc as Graphics.Dc, w as World) as Void {
        var heart = (w.script as Story).heart;
        if (heart != null) { heart.draw(dc, walls as Walls); }
        var beams = (w.script as Story).beams;
        if (beams != null) { beams.draw(dc, walls as Walls, w, mLights as Lights, (w.script as Story).visor == null || mThen); }
        var motes = (w.script as Story).motes;
        if (motes != null) { motes.draw(dc, walls as Walls, w, mLights as Lights); }
    }

    private function utter(story as Story) as Void {
        var line = story.next;
        if (line < 0) { return; }
        story.next = -1;
        story.line = line;
        story.lineFor = SPOKEN_MS[line];
        if (sound != null) { (sound as Sound).speak(spokenLines()[line], SPOKEN_MS[line]); }
    }

    protected function develops(w as World) as Boolean {
        var cameras = (w.script as Story).cameras;
        for (var i = 0; i < cameras.size(); i++) {
            if (cameras[i].empty != null) { continue; }
            cameras[i].develop(still(w, cameras[i].at, mWidth, FEED_ROWS));
            cameras[i].survey(w.level.cells, (walls as Walls).focal * FEED_SCALE);
            return true;
        }
        return false;
    }

    // Takes one new picture, for the screen in sight whose own is the oldest.
    private function watch(w as World) as Void {
        var story = w.script as Story;
        var cameras = story.cameras;
        var now = System.getTimer();
        var next = null as Camera?;
        for (var i = 0; i < cameras.size(); i++) {
            if (cameras[i].due(now) && (next == null || cameras[i].takenAt < next.takenAt)) { next = cameras[i]; }
        }
        if (next != null) { people(w, next, now); }
    }

    // Puts whoever moves on a camera's picture.
    private function people(w as World, next as Camera, now as Number) as Void {
        var story = w.script as Story;
        var dc = next.clear();
        var solid = w.monsters;
        if (story.ghosts.size() > 0) { w.monsters = solid.slice(0, null).addAll(story.ghosts) as Array<Monster>; }
        shoot(dc, w, next.at, FEED_SCALE, FEED_WIDE / 2.0, FEED_TALL / 2.0, story.pictured(w), next.empty as Graphics.BufferedBitmap, next.fronts);
        w.monsters = solid;
        next.roll(dc, now);
    }

    // The walls, with the ends of a link each in its place among them. Only the nearer one shows what is beyond it.
    private function linked(dc as Graphics.Dc, w as World) as Void {
        var book = mBook;
        if (book == null) { return; }
        mBook = null;
        var ranks = ranked(w, walls as Walls);
        for (var n = 0; n < 2; n++) {
            if (ranks[n + 1] < 0) { continue; }
            var to;
            var gate = ((w.script as Story).arms as Arms).gates[n == 0 ? ranks[0] : 1 - ranks[0]] as Gate;
            var opens = ((w.script as Story).arms as Arms).linked() && (n == 1 || ranks[2] < 0) && gate.near(walls as Walls);
            var own = upTo(book, mFrom, ranks[n + 1], gate);
            to = own >> 10;
            own &= NOT_IN_BOOK;
            // Few names, as the watch's stack has no room for more under this.
            if (!gate.shows(walls as Walls) || own == NOT_IN_BOOK) {
                (walls as Walls).draw(dc, book, mFrom, to, mAjar, mCast as Cast, ranks[n + 1]);
                mFrom = to;
                // Without its wall only its glow can still show.
                if (gate.shows(walls as Walls)) {
                    gate.outline(walls as Walls);
                    gate.rim(dc, mLights as Lights);
                }
                continue;
            }
            // The wall that it is on comes again with a hole in it.
            if (opens) {
                (walls as Walls).draw(dc, book, mFrom, own, mAjar, mCast as Cast, HIGHEST_RANK);
                (walls as Walls).draw(dc, book, own + 1, to, mAjar, mCast as Cast, ranks[n + 1]);
            } else {
                (walls as Walls).draw(dc, book, mFrom, to, mAjar, mCast as Cast, ranks[n + 1]);
            }
            mFrom = to;
            var beyond = window(dc, w, walls as Walls, gate, opens ? ((w.script as Story).arms as Arms).other(gate) : null);
            if (beyond != null) {
                skirt(dc, walls as Walls, w, gate);
                (walls as Walls).draw(dc, beyond, BOOK_HEAD, beyond.size(), mAjar, mThrough as Cast, -1);
                back();
                dc.clearClip();
                (walls as Walls).patch(dc, w.level.walls[gate.wall], gate.hole as Hole);
            }
            gate.rim(dc, mLights as Lights);
        }
        (walls as Walls).draw(dc, book, mFrom, book.size(), mAjar, mCast as Cast, -1);
    }

    // From where on a book's walls are nearer than a rank, times 1024, plus where an end's wall is among those before, or NOT_IN_BOOK. The end then takes that one.
    private function upTo(book as Array<Number>, at as Number, rank as Number, gate as Gate) as Number {
        var own = NOT_IN_BOOK;
        var walls = gate.walls;
        var one = walls[0];
        var many = walls.size();
        var end = book.size();
        while (at < end) {
            var it = book[at];
            if ((it >> 10 & 1023) < rank) { break; }
            it &= 1023;
            if (it == one || many > 1 && walls.indexOf(it) > 0) {
                own = at;
                if (it != gate.wall) { gate.takes((world as World).level, it); }
            }
            at++;
        }
        return at << 10 | own;
    }

    // Which end is drawn first, as it is farther off, then the rank of its square and of the other's, or -1 for one out of sight.
    private function ranked(w as World, made as Walls) as Array<Number> {
        var gates = ((w.script as Story).arms as Arms).gates;
        var sees = w.level.sees[w.y.toNumber() * LEVEL_WIDE + w.x.toNumber()];
        var ranks = [-1, -1] as Array<Number>;
        var x = w.x;
        var y = w.y;
        for (var i = 0; i < 2 && sees != null; i++) {
            var g = gates[i];
            if (g == null) { continue; }
            var cell = g.cell;
            if ((sees[cell / 32] >> (cell % 32) & 1) == 0 || g.out(x, y) <= 0 || (g.x - x) * made.sin + (g.y - y) * made.cos < -GATE_WIDE) { continue; }
            ranks[i] = (mCast as Cast).rank(cell);
        }
        var first = ranks[0] >= ranks[1] ? 0 : 1;
        return [first, ranks[first], ranks[1 - first]] as Array<Number>;
    }

    // Draws what shows through an end up to the walls, which it returns, or without `to` the dark of one that leads nowhere.
    private function window(dc as Graphics.Dc, w as World, made as Walls, gate as Gate, to as Gate?) as Array<Number>? {
        var points = gate.outline(made);
        var box = gate.box;
        var left = box[0] < 0 ? 0 : box[0].toNumber();
        var right = box[2] > mWidth ? mWidth : box[2].toNumber() + 1;
        if (right <= left) { return null; }
        if (to == null) {
            dc.setColor(dimmed(GATE_COLOURS[gate.which], 0.22), Graphics.COLOR_TRANSPARENT);
            dc.fillPolygon(points);
            return null;
        }
        var top = box[1] < 0 ? 0 : box[1].toNumber();
        // No lower than its wall goes at the farther end, as that hides what is outside the hole.
        var far = (gate.x - w.x) * made.sin + (gate.y - w.y) * made.cos + GATE_WIDE * (RUNS_X[gate.side] * made.sin + RUNS_Y[gate.side] * made.cos).abs();
        var foot = made.horizon + made.eye * made.focal / far;
        if (box[3] < foot) { foot = box[3] + 1; }
        if (foot > mHeight) { foot = mHeight; }
        if (foot < mHeight && foot <= box[3]) {
            // `beyond` fills the rest in the same colour.
            dc.setColor(GROUND_FOG, Graphics.COLOR_TRANSPARENT);
            dc.fillPolygon(points);
        }
        var eye = gate.carry(to, w.x, w.y, made.sin, made.cos, false);
        var heading = Math.atan2(eye[2], eye[3]).toFloat();
        mTurn = [made.sin, made.cos] as Array<Float>;
        mClip = [left, top, right - left, (foot - top).toNumber()] as Array<Number>;
        dc.setClip(mClip[0], mClip[1], mClip[2], mClip[3]);
        return beyond(dc, w, to.cell, eye[0], eye[1], heading < 0 ? heading + TURN : heading, [to.x, to.y, to.facesX.toFloat(), to.facesY.toFloat(), (left - made.middle) / made.focal, (right - made.middle) / made.focal] as Array<Float>, top, (box[3] > mHeight ? mHeight : box[3]).toNumber() + 1, foot.toNumber() + 1, mAjar == 1 ? 0 : 1);
    }

    // The floor that shows lower than the wall goes at its farther end: a few upright pieces, each as low as the wall does there. Then puts the clip back.
    private function skirt(dc as Graphics.Dc, made as Walls, w as World, gate as Gate) as Void {
        var eye = made.eye;
        var ahead = (gate.x - w.x) * mTurn[0] + (gate.y - w.y) * mTurn[1];
        var run = GATE_WIDE * (RUNS_X[gate.side] * mTurn[0] + RUNS_Y[gate.side] * mTurn[1]);
        var aside = (gate.x - w.x) * mTurn[1] - (gate.y - w.y) * mTurn[0];
        var runAside = GATE_WIDE * (RUNS_X[gate.side] * mTurn[1] - RUNS_Y[gate.side] * mTurn[0]);
        var foot = made.horizon + eye * made.focal / (ahead + run.abs());
        if (gate.box[3] <= foot || foot >= mHeight) { return; }
        var floor = mFloors[0];
        var first = floor.until(eye, foot - made.horizon) - 1;
        if (first < 0) { first = 0; }
        var end = floor.until(eye, mHeight - made.horizon);
        // Each piece is lower than those farther off, so they go in bands from the top, each as wide as the pieces that reach it, and no strip is laid for every piece.
        var way = run < 0 ? 1 : -1;
        var outer = shown(made, ahead + way * run, aside + way * runAside);
        var top = foot.toNumber();
        var tall = 0;
        for (var i = 0; i < SKIRT_PIECES; i++) {
            var part = way * (2.0 * i / SKIRT_PIECES - 1);
            var depth = ahead + run * part;
            var inner = shown(made, depth, aside + runAside * part);
            var low = made.horizon + eye * made.focal / (depth < GATE_NEAREST ? GATE_NEAREST : depth);
            if (low > mHeight) { low = mHeight; }
            var to = (low - foot).toNumber();
            var left = way > 0 ? inner : outer;
            var right = way > 0 ? outer : inner;
            if (to <= tall || right <= left) { continue; }
            dc.setClip(left, top + tall, right - left + 1, to - tall);
            // A strip's picture begins up to a row above it.
            var from = floor.until(eye, top + tall - made.horizon) - 2;
            var until = floor.until(eye, top + to - made.horizon) + 1;
            floor.lay(dc, eye, from < first ? first : from, until > end || until == 1 ? end : until);
            tall = to;
        }
        dc.setClip(mClip[0], mClip[1], mClip[2], mClip[3]);
    }

    // Which column a place on the floor is in, or the view's edge that it is past.
    private function shown(made as Walls, ahead as Float, aside as Float) as Float {
        var x = made.middle + aside * made.focal / (ahead < GATE_NEAREST ? GATE_NEAREST : ahead);
        return x < 0 ? 0.0 : x > mWidth ? mWidth.toFloat() : x;
    }

    // Whether the player is wiping a capsule's glass.
    function wipes() as Boolean {
        return at == AT_PLAY && world != null && walls != null && ((world as World).script as Story).rime != null;
    }

    // A finger's place on it, or null once it lifts.
    function rub(at as [Number, Number]?) as Void {
        var it = world as World;
        var to = at == null ? null : [at[0].toFloat() / mWidth, at[1].toFloat() / mHeight] as Array<Float>;
        if (((it.script as Story).rime as Rime).touch(to)) { it.sound(CUE_RUB); }
    }

    // What a button starts can want graphics memory too.
    function skip() as Boolean {
        try {
            return skips();
        } catch (e instanceof Graphics.OutOfGraphicsMemoryException) {
            shorten(e);
            return true;
        }
    }

    private function skips() as Boolean {
        var w = world;
        if (finale != null) {
            if ((finale as Finale).over()) { return false; }
            (finale as Finale).end();
            mEndedAt = System.getTimer();
            return true;
        }
        if (wipes()) {
            var it = w as World;
            if (((it.script as Story).rime as Rime).stroke()) { it.sound(CUE_RUB); }
            return true;
        }
        // What the scene leads to may open pictures of its own.
        if (mOverlay != null) { (mOverlay as Screens).dropOutside(); }
        return w != null && walls != null && w.over == OVER_NOT && (w.script as Story).cut(w);
    }

    function go() as Void {
        try {
            goes();
        } catch (e instanceof Graphics.OutOfGraphicsMemoryException) {
            shorten(e);
        }
    }

    private function goes() as Void {
        if (at == AT_PLAY) {
            var w = world;
            if (w != null && walls != null) { w.fire(); }
            return;
        }
        if (chooses()) {
            pick();
            return;
        }
        if (finale != null && skip() || System.getTimer() - mEndedAt < ENDED_MS) { return; }
        if (at == AT_WON) {
            leave();
            return;
        }
        at = AT_PLAY;
        enter(number);
    }

    private function ends() as Void {
        finale = new Finale(mWidth);
        mFilmedAt = System.getTimer();
        if (DEBUGS) { mFilmLog = new FilmLog(); }
        if (sound != null) { (sound as Sound).quiet(Rez.Audios.Bedstardeck); }
    }

    protected function end(w as World) as Void {
        if (safe && w.over == OVER_NOT) { w.health = FULL_HEALTH; }
        if (w.over == OVER_NOT || at != AT_TITLE && at != AT_PLAY) { return; }
        if (at == AT_TITLE) {
            enter(number);
            return;
        }
        mEndedAt = System.getTimer();
        if (w.over == OVER_DEAD) {
            at = AT_DEAD;
            return;
        }
        pastMs += w.ms;
        // Where the hull goes and every lamp falls, a hole is the only way on.
        if (!(w.script as Story).falls) { holes += (w.script as Story).made; }
        if (number + 1 >= listed() - OFF_STORY) {
            at = AT_WON;
            if (number + 1 == listed() - OFF_STORY) { ends(); }
            return;
        }
        mCarryHealth = w.health < FULL_HEALTH / 2 ? FULL_HEALTH / 2 : w.health;
        mCarryAmmo = w.ammo < FIRST_AMMO ? FIRST_AMMO : w.ammo;
        mCarryRockets = w.rockets;
        // Straight on, behind the next one's loading card.
        enter(number + 1);
    }
}
