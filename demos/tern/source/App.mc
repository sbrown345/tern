import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

const SPEAKER_ZONE = 100;
const DECK_TINT = 0x5A6270;
const DECK_RIM = 0xC87840;
const SWIPE_HINT = "SWIPE UP: CHARGES";
const NO_ROCKETS = "NO CHARGES";
const MORE_ROCKETS = "CHARGES";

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
    // Every launch is silent until the player asks for sound.
    var loud as Boolean = false;
    var times as Boolean = false;
    var safe as Boolean = false;
    private var mFreed as Boolean = false;
    private var mWidth as Number = 0;
    private var mHeight as Number = 0;
    private var mEndedAt as Number = 0;

    function initialize() {
        Stage.initialize();
        refill();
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

    // Lays out the menu's rows for a finger, or what it can do in play.
    private function listen() as Void {
        if (mWidth == 0) { return; }
        if (!chooses()) {
            Stage.hear(mWidth, mHeight);
            return;
        }
        var rows = [] as Array<WatchUi.Drawable>;
        var down = menu.down(at == AT_TITLE);
        for (var i = 0; i < menu.shown(); i++) { rows.add(zone(i.toString(), 0, (mHeight * (down + ROW_HIGH * i)).toNumber(), mWidth, (mHeight * ROW_HIGH).toNumber())); }
        if (at == AT_TITLE && !menu.lists) { rows.add(zone(SPEAKER_ZONE.toString(), (mWidth * 0.78).toNumber(), (mHeight * 0.4).toNumber(), (mWidth * 0.22).toNumber(), (mHeight * 0.2).toNumber())); }
        setLayout(rows);
    }

    function pause() as Void {
        Stage.pause();
        menu.open(true);
        listen();
    }

    function resume() as Void {
        at = AT_PLAY;
        listen();
    }

    function unlist() as Void {
        menu.close();
        listen();
    }

    protected function voice() as Sound {
        var made = Stage.voice();
        made.on = loud;
        return made;
    }

    function turnSound() as Void {
        loud = !loud;
        if (sound == null) { sound = Stage.voice(); }
        (sound as Sound).on = !loud;
        (sound as Sound).toggle();
    }

    function tap(row as Number?) as Void {
        if (row == null) { return; }
        if (row == SPEAKER_ZONE) {
            turnSound();
            return;
        }
        menu.pick = menu.top() + row;
        pick();
    }

    private function pick() as Void {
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
        } else if (row == ROW_DEBUG) {
            menu.debug();
            listen();
        } else if (row >= ROW_TIMES) {
            test(row, world as World);
        } else if (row == ROW_TITLE) {
            leave();
        } else {
            resume();
            if (row == ROW_AGAIN) { enter(number); }
        }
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
        } else {
            start((number + 1) % listed());
        }
    }

    // From its opening, as a new game.
    private function start(n as Number) as Void {
        refill();
        first = n;
        chosen = n;
        resume();
        enter(n);
    }

    // Only the station is behind the title, and no level is held.
    function onUpdate(dc as Graphics.Dc) as Void {
        if (at != AT_TITLE) {
            Stage.onUpdate(dc);
            return;
        }
        if (walls != null) { pack(); }
        (mOverlay as Screens).title(dc, self);
        WatchUi.requestUpdate();
    }

    protected function enter(n as Number) as Void {
        // The player's own pictures are gone by now, and this time they are to be seen.
        if (mFreed && told != n && number == n) {
            walls = null;
            mCast = null;
            strike();
        }
        mFreed = false;
        Stage.enter(n);
    }

    function begin(n as Number, bot as Boolean) as Void {
        refill();
        Stage.begin(n, bot);
        listen();
    }

    function leave() as Void {
        chosen = at == AT_WON ? first : number;
        choose(0);
        at = AT_TITLE;
        touch.forget();
        refill();
        enter(chosen);
        menu.open(false);
        listen();
    }

    private function refill() as Void {
        pastMs = 0;
        holes = 0;
        told = -1;
        mCarryHealth = FULL_HEALTH;
        mCarryAmmo = FIRST_AMMO;
        mCarryRockets = 0;
    }

    function skip() as Boolean {
        var w = world;
        return w != null && walls != null && w.over == OVER_NOT && (w.script as Story).cut(w);
    }

    function go() as Void {
        if (at == AT_PLAY) {
            var w = world;
            if (w != null && walls != null) { w.fire(); }
            return;
        }
        if (chooses()) {
            pick();
            return;
        }
        if (System.getTimer() - mEndedAt < ENDED_MS) { return; }
        if (at == AT_WON) {
            leave();
            return;
        }
        at = AT_PLAY;
        enter(number);
    }

    // Lets go of the player's own pictures, which only the opening shows.
    private function free() as Void {
        var kit = mKit as Kit;
        for (var i = 0; i < MODELS.size(); i++) {
            // They are what has no view from the front.
            if (MODELS[i][4] > 0) {
                kit.models[i] = null;
                (mCast as Cast).drop(i);
            }
        }
        kit.wanted = -1;
        mFreed = true;
    }

    protected function end(w as World) as Void {
        if (safe && w.over == OVER_NOT) { w.health = FULL_HEALTH; }
        if (at == AT_PLAY && !mFreed && !w.staged) { free(); }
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
        holes += (w.script as Story).made;
        if (number + 1 == listed()) {
            at = AT_WON;
            return;
        }
        mCarryHealth = w.health < FULL_HEALTH / 2 ? FULL_HEALTH / 2 : w.health;
        mCarryAmmo = w.ammo < FIRST_AMMO ? FIRST_AMMO : w.ammo;
        mCarryRockets = w.rockets;
        // Straight on, behind the next one's loading card.
        enter(number + 1);
    }
}
