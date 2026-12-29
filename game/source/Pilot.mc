import Toybox.Attention;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.WatchUi;

const PILOT_PATIENCE_MS = 45000;
const PILOT_NEAR = 0.18;
const PILOT_FACED = 0.03;
const PILOT_STEERS = 3;
const PILOT_LEAP_SQUARES = 1;
const PILOT_WALKS_WITHIN = 0.5;
const PILOT_AIMED = 0.12;
const PILOT_TAPS_AFTER_MS = 500;
const PILOT_TAPS_APART_MS = 300;
const PILOT_DRUM_MIDDLE = 0.35;
const DECK_LEVEL = 6;
const FIRST_PANE_ROUND = 1;
const PANE_ROUND_THAT_FILLS_POOL = 2;
const PILOT_SHIP_SEEN_MS = 9000;
const PILOT_LOOKS_MS = 1000;
const PILOT_LIGHTS_EVERY_MS = 5000;

enum { PILOT_PLAYS, PILOT_PAUSES, PILOT_SAVES, PILOT_LEAVES, PILOT_LOOKS, PILOT_LOADS }

// Plays the whole story on the watch by itself, by the routes that bench/route.ts plays in the simulator. Halfway through each level it saves, leaves, and loads that game again. It logs what it does on lines that begin with "D".
(:debug, :extendedCode)
class Pilot {
    private var mView as TernView;
    private var mLevel as Number = -1;
    private var mRoute as String = "";
    private var mWords as Array<String> = [] as Array<String>;
    private var mMoves as Number = 0;
    private var mMany as Number = 0;
    private var mStage as Number = PILOT_PLAYS;
    // How long the move or the stage has taken so far.
    private var mFor as Number = 0;
    private var mLast as Number = System.getTimer();
    private var mBegan as Number = System.getTimer();
    private var mLevelAt as Number = 0;
    var paneRound as Number = 0;
    private var mRouteAfterSave as Array?;
    private var mLitAt as Number = 0;
    private var mSaved as Boolean = false;
    // Whether this is the level's second go, in which nothing harms the player.
    private var mAgain as Boolean = false;
    // The save that it made and still has to delete.
    private var mOwn as Array<Number>?;
    // Whether a button was pressed while it saved.
    private var mStops as Boolean = false;
    private var mDrum as Number = -1;
    private var mTaps as Number = 0;
    private var mStoodAt as Array<Float>?;

    function initialize(view as TernView) {
        mView = view;
    }

    private function log(what as String) as Void {
        System.println("D " + (mLevel + 1) + (paneRound > 0 ? " round " + paneRound + " " : " ") + what + " " + System.getSystemStats().usedMemory / 1024 + " KB, " + (paneRound == PANE_ROUND_THAT_FILLS_POOL ? "room " + $.roomInKbByFillingPool() + " KB, " : "") + "refused " + refusals);
    }

    // Called before each frame. Returns whether it has chosen something that begins or leaves a level, which takes a callback of its own, as a press does.
    function fly() as Boolean {
        var now = System.getTimer();
        var ms = now - mLast;
        mLast = now;
        mFor += ms > MAX_REAL_MS ? MAX_REAL_MS : ms;
        if (now - mLitAt > PILOT_LIGHTS_EVERY_MS) {
            mLitAt = now;
            // The watch refuses once it has been on for too long.
            try { Attention.backlight(true); } catch (e) {}
        }
        var view = mView;
        if (view.finale != null) {
            if (mStage == PILOT_PLAYS && mMoves >= 0) {
                log("won " + (now - mLevelAt) + " ms");
                mMoves = -1;
            }
            if (!(view.finale as Finale).over()) { return false; }
            finish();
            return true;
        }
        if (mStage != PILOT_PLAYS) {
            return visit(now);
        }
        if (view.at == AT_TITLE) {
            log("gave up in move " + mMoves);
            forget();
            onward();
            return true;
        }
        if (view.at == AT_DEAD) {
            fail("died");
            return true;
        }
        // Something else had covered the game.
        if (view.at == AT_PAUSE) { view.resume(); }
        if (view.number != mLevel) { take(now); }
        var w = view.world;
        if (w == null || view.loads() || (w.script as Story).kept != null) {
            mFor = 0;
            return false;
        }
        if (w.over != OVER_NOT) { return false; }
        if (mOwn != null) {
            log("loaded " + (now - mBegan) + " ms");
            if (paneRound == FIRST_PANE_ROUND) { mOwn = null; } else { forget(); }
        }
        if (paneRound > 0 && mRouteAfterSave != null && passed(w)) {
            again();
            return true;
        }
        if (mWords.size() == 0 ? mFor > PILOT_PATIENCE_MS : !mWords[0].equals("wait") && mFor > PILOT_PATIENCE_MS) {
            fail("stuck");
            return true;
        }
        if (mWords.size() > 0 && moves(w)) {
            steer(w, 0.0, 0.0);
            next();
            if (!mSaved && mMoves * 2 >= mMany) { offer(w); }
        }
        return false;
    }

    private function passed(w as World) as Boolean {
        return ((w.script as Story).deck as Deck).keep()[2] as Number > PILOT_SHIP_SEEN_MS;
    }

    private function again() as Void {
        log("ship has passed");
        if (paneRound == PANE_ROUND_THAT_FILLS_POOL) {
            finish();
            return;
        }
        paneRound = PANE_ROUND_THAT_FILLS_POOL;
        var after = mRouteAfterSave as Array;
        mRoute = after[0] as String;
        mWords = after[1] as Array<String>;
        mMoves = after[2] as Number;
        mOwn = after[3] as Array<Number>;
        mView.pause();
        choose(ROW_TITLE);
        to(PILOT_LEAVES);
    }

    private function take(now as Number) as Void {
        if (mLevel >= 0) { log("won " + (now - mLevelAt) + " ms" + (mAgain ? " unharmed" : "")); }
        mView.safe = paneRound > 0;
        mAgain = false;
        mSaved = false;
        mLevel = mView.number;
        mLevelAt = now;
        restart();
        log("begins");
    }

    private function restart() as Void {
        mRoute = WatchUi.loadResource(pilotRoutes()[mLevel]) as String;
        mMany = 0;
        for (var i = 0; i < mRoute.length(); i++) {
            if ((mRoute.substring(i, i + 1) as String).equals(";")) { mMany++; }
        }
        mMoves = -1;
        next();
    }

    // Cuts the next move off the route.
    private function next() as Void {
        mFor = 0;
        mTaps = 0;
        mDrum = -1;
        mStoodAt = null;
        mMoves++;
        mWords = [] as Array<String>;
        var end = mRoute.find(";");
        if (end == null) { return; }
        var line = mRoute.substring(0, end) as String;
        mRoute = mRoute.substring(end + 1, mRoute.length()) as String;
        for (var gap = line.find(" "); gap != null; gap = line.find(" ")) {
            mWords.add(line.substring(0, gap) as String);
            line = line.substring(gap + 1, line.length()) as String;
        }
        mWords.add(line);
    }

    private function fail(how as String) as Void {
        var w = mView.world as World;
        log(how + " at " + w.x.format("%.1f") + "," + w.y.format("%.1f") + " in move " + mMoves);
        mView.touch.forget();
        if (!mAgain) {
            mAgain = true;
            mView.safe = true;
            restart();
            mView.begin(mLevel, false);
            return;
        }
        onward();
    }

    private function onward() as Void {
        mAgain = false;
        mView.safe = false;
        if (mLevel + 1 < listed() - OFF_STORY) {
            var n = mLevel + 1;
            mLevel = -1;
            mView.begin(n, false);
        } else {
            finish();
        }
    }

    private function finish() as Void {
        log("done");
        mView.flown = paneRound == 0;
        mView.pilot = null;
        mView.safe = false;
        mView.leave();
    }

    private function forget() as Void {
        if (mOwn != null) { forgetSave(mOwn as Array<Number>); }
        mOwn = null;
    }

    // Gives the watch back to the player.
    function stop() as Void {
        if (mView.saving()) {
            mStops = true;
            return;
        }
        log("stopped");
        if (paneRound > 0 && mRouteAfterSave != null) { mOwn = (mRouteAfterSave as Array)[3] as Array<Number>; }
        forget();
        mView.pilot = null;
        mView.safe = false;
        if (mView.at == AT_PLAY) { mView.pause(); }
    }

    private function offer(w as World) as Void {
        if ((w.script as Story).unsaved(w).length() > 0) { return; }
        mSaved = true;
        if (savedGames().size() >= MOST_SAVES) {
            log("no room for a save");
            if (paneRound > 0) { finish(); }
            return;
        }
        mView.pause();
        to(PILOT_PAUSES);
    }

    private function to(stage as Number) as Void {
        mStage = stage;
        mFor = 0;
        mBegan = System.getTimer();
    }

    private function choose(row as Number) as Void {
        mView.menu.aim(row);
        mView.go();
    }

    // Saves, leaves, looks at the save and loads it.
    private function visit(now as Number) as Boolean {
        var view = mView;
        if (mStage == PILOT_SAVES && !view.saving()) {
            log("save: " + view.note + " " + (now - mBegan) + " ms");
            if (view.note.equals("Saved")) {
                var all = savedGames();
                mOwn = all[all.size() - 1];
                mRouteAfterSave = [mRoute, mWords, mMoves, mOwn];
            }
            if (mStops) {
                stop();
                return true;
            }
            if (mOwn == null) {
                view.resume();
                to(PILOT_PLAYS);
                return false;
            }
            choose(ROW_TITLE);
            to(PILOT_LEAVES);
            return true;
        }
        if (mStage == PILOT_LOOKS && (view.blind() || view.seen != null && (view.seen as Shown).done())) {
            log(view.blind() ? "no picture" : "picture " + (now - mBegan) + " ms");
            to(PILOT_LOADS);
        }
        if (mFor < PILOT_LOOKS_MS || mStage == PILOT_SAVES || mStage == PILOT_LOOKS) { return false; }
        if (mStage == PILOT_PAUSES) {
            choose(ROW_SAVE);
            to(PILOT_SAVES);
        } else if (mStage == PILOT_LEAVES) {
            log("left");
            choose(ROW_LOAD);
            to(PILOT_LOOKS);
        } else {
            view.go();
            to(PILOT_PLAYS);
        }
        return true;
    }

    private function press() as Void {
        if (!mView.skip()) { mView.go(); }
    }

    private function steer(w as World, walk as Float, turn as Float) as Void {
        w.walk = walk;
        w.turn = turn;
    }

    // Turns to a heading, and walks once it is about right. Returns how far off it is.
    private function toward(w as World, heading as Float, walk as Float) as Float {
        var off = heading - w.heading;
        off = Math.atan2(Math.sin(off), Math.cos(off)).toFloat();
        var turn = off * PILOT_STEERS;
        steer(w, off.abs() < PILOT_WALKS_WITHIN ? walk : 0.0, turn > 1 ? 1.0 : turn < -1 ? -1.0 : turn);
        return off.abs();
    }

    private function aim(w as World, x as Float, y as Float) as Float {
        return toward(w, Math.atan2(x - w.x, y - w.y).toFloat(), 0.0);
    }

    private function number(i as Number) as Float {
        return mWords[i].toFloat() as Float;
    }

    // Does one frame of the move. Returns whether it is over.
    private function moves(w as World) as Boolean {
        var what = mWords[0];
        var story = w.script as Story;
        var thinks = (story.rush as Adrenaline).phase == RUSH_THINK;
        if (what.equals("to") || what.equals("dash")) {
            if (what.equals("to") && fights(w, thinks)) { return false; }
            var dx = number(1) - w.x;
            var dy = number(2) - w.y;
            if (thinks || dx * dx + dy * dy < PILOT_NEAR * PILOT_NEAR) { return true; }
            toward(w, Math.atan2(dx, dy).toFloat(), 1.0);
            return false;
        }
        if (what.equals("wait")) { return mFor >= number(1); }
        if (what.equals("face")) { return toward(w, Math.toRadians(number(1)).toFloat(), 0.0) < PILOT_FACED; }
        if (what.equals("through")) { return walksThroughLink(w); }
        if (what.equals("fight")) {
            if (mWords.size() == 1) { return !fights(w, thinks); }
            if (holds(w)) { return true; }
            fights(w, thinks);
            return false;
        }
        if (what.equals("until")) { return holds(w); }
        if (what.equals("round")) {
            if ((story.rounds as Rounds).many >= number(1)) { return true; }
            toward(w, (Math.PI / 2).toFloat(), 1.0);
            return false;
        }
        if (what.equals("shoot")) {
            var keeper = story.keeper as Keeper;
            if (keeper.state == number(2).toNumber()) { return true; }
            if (aim(w, keeper.x, keeper.y) < PILOT_AIMED) { press(); }
            return false;
        }
        if (what.equals("blast")) { return blasts(w); }
        if (what.equals("mark")) { return marks(w, thinks); }
        if (what.equals("press")) {
            // A press would do nothing before the scene is over, or cut it short.
            if (w.staged && story.rime == null) { return false; }
            press();
        }
        if (what.equals("swipe")) { mView.swipe(); }
        if (what.equals("down")) { mView.swipeDown(); }
        if (what.equals("skip")) { mView.skip(); }
        return true;
    }

    private function walksThroughLink(w as World) as Boolean {
        var was = mStoodAt;
        mStoodAt = [w.x, w.y] as Array<Float>;
        if (was != null && (w.x - was[0]).abs() + (w.y - was[1]).abs() > PILOT_LEAP_SQUARES) { return true; }
        toward(w, Math.toRadians(number(1)).toFloat(), 1.0);
        return false;
    }

    private function holds(w as World) as Boolean {
        var it = value(w, mWords[1]);
        return mWords[2].equals("<") ? it < number(3) : it > number(3);
    }

    private function value(w as World, path as String) as Numeric {
        var story = w.script as Story;
        if (path.equals("script.keeper.state")) { return (story.keeper as Keeper).state; }
        if (path.equals("script.silver.state")) { return (story.silver as Silver).state; }
        if (path.equals("script.sunside.mTurns[3]")) { return (story.sunside as Sunside).mTurns[3]; }
        if (path.equals("level.train.nose")) { return (w.level.train as Train).nose; }
        throw new Lang.InvalidValueException(path);
    }

    // Turns to the nearest machine that sees the player and fires. Returns whether there is one.
    private function fights(w as World, thinks as Boolean) as Boolean {
        var near = null as Monster?;
        var least = 0.0;
        for (var i = 0; i < w.monsters.size() && !thinks; i++) {
            var m = w.monsters[i];
            if (!m.awake || !m.sees || m.dyingFor >= 0) { continue; }
            var far = (m.x - w.x) * (m.x - w.x) + (m.y - w.y) * (m.y - w.y);
            if (near != null && far >= least) { continue; }
            near = m;
            least = far;
        }
        if (near == null) { return false; }
        if (aim(w, near.x, near.y) < PILOT_AIMED && w.armed) { press(); }
        return true;
    }

    // Sends charges at a wall until it is open.
    private function blasts(w as World) as Boolean {
        if (mDrum < 0) { mDrum = w.weapon; }
        for (var i = 0; i < w.doors.size(); i++) {
            var door = w.doors[i];
            if (door.x != number(1) || door.y != number(2)) { continue; }
            if (door.open >= 1) {
                w.weapon = mDrum;
                return true;
            }
            w.weapon = LAUNCHER;
            if (aim(w, door.x + 0.5, door.y + 0.5) < PILOT_FACED && w.rockets > 0 && w.flying.size() == 0) { press(); }
            return false;
        }
        throw new Lang.InvalidValueException(mWords[1]);
    }

    // Once time has slowed, taps each thing that is named.
    private function marks(w as World, thinks as Boolean) as Boolean {
        if (mTaps == 0 && !thinks) {
            mFor = mFor > PILOT_PATIENCE_MS / 2 ? mFor : 0;
            return false;
        }
        if (mFor < PILOT_TAPS_AFTER_MS + PILOT_TAPS_APART_MS * mTaps) { return false; }
        if (mTaps == mWords.size() - 1) { return true; }
        mTaps++;
        var what = mWords[mTaps];
        var rush = (w.script as Story).rush as Adrenaline;
        var on = rush.charge as Charge or Barrel;
        var height = PILOT_DRUM_MIDDLE;
        if (what.equals("charge")) {
            height = (on as Charge).z;
        } else {
            on = w.barrels[what.length() > 4 ? (what.substring(4, 5) as String).toNumber() as Number : 0];
        }
        var made = mView.walls as Walls;
        var dx = on.x - made.x;
        var dy = on.y - made.y;
        var scale = made.focal / (dx * made.sin + dy * made.cos);
        rush.tap((made.middle + (dx * made.cos - dy * made.sin) * scale).toNumber(), (made.horizon + (made.eye - height) * scale).toNumber(), made, w);
        return false;
    }
}

(:release)
class Pilot {
    var paneRound as Number = 0;

    function initialize(view as TernView) {}

    function fly() as Boolean {
        return false;
    }

    function stop() as Void {}
}
