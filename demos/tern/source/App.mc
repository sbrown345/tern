import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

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
        return [view, new Controls(view)];
    }
}

class TernView extends Stage {
    // In the outer hull in the levels before this one. Each cost the sleepers air.
    var holes as Number = 0;
    private var mFreed as Boolean = false;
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

    // Behind the title, a level goes without its opening.
    protected function enter(n as Number) as Void {
        if (at == AT_TITLE) { told = n; }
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
    }

    function leave() as Void {
        chosen = at == AT_WON ? first : number;
        choose(0);
        at = AT_TITLE;
        touch.forget();
        refill();
        enter(chosen);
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
        if (System.getTimer() - mEndedAt < ENDED_MS) { return; }
        if (at == AT_PAUSE) {
            at = AT_PLAY;
            return;
        }
        if (at == AT_WON) {
            leave();
            return;
        }
        if (at == AT_TITLE) {
            refill();
            first = chosen;
            at = AT_PLAY;
            enter(chosen);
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
            if (MODELS[i][11] > 0) {
                kit.models[i] = null;
                (mCast as Cast).drop(i);
            }
        }
        kit.wanted = -1;
        mFreed = true;
    }

    protected function end(w as World) as Void {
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
