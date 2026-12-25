import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// The levels of the game itself. Only a debug build lists any after them.
const LEVELS = 6;
const DECK_TINT = 0x5C5E66;
const DECK_RIM = 0xC89A30;
const SWIPE_HINT = "SWIPE UP: ROCKETS";
const NO_ROCKETS = "NO ROCKETS";
const MORE_ROCKETS = "ROCKETS";
const BEST_KEY = "best" + LEVELS;
const LEAST_CARRIED_ROCKETS = 2;

(:debug)
function listed() as Number {
    return levelNames().size();
}

(:release)
function listed() as Number {
    return LEVELS;
}

function scriptFor(level as Level) as Script? {
    return level.tipped ? new Script(level) : null;
}

class KitbashApp extends Application.AppBase {
    private var mView as KitbashView?;

    function initialize() {
        AppBase.initialize();
    }

    function onStop(state as Dictionary?) as Void {
        var view = mView;
        if (view != null) { view.pack(); }
    }

    function getInitialView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] {
        var view = new KitbashView();
        mView = view;
        return [view, new Controls(view)];
    }
}

class KitbashView extends Stage {
    private var mEndedAt as Number = 0;

    function initialize() {
        Stage.initialize();
        var saved = Application.Storage.getValue(BEST_KEY);
        if (saved instanceof Number) { best = saved; }
    }

    protected function overlay(width as Number, height as Number) as Overlay {
        return new Screens(width, height);
    }

    // Back to the title, from any other screen.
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
        mCarryHealth = FULL_HEALTH;
        mCarryAmmo = FIRST_AMMO;
        mCarryRockets = FIRST_ROCKETS;
    }

    // START, on any screen.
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
        var n = number;
        if (at == AT_CLEAR) {
            var w = world as World;
            n++;
            pastMs += w.ms;
            mCarryHealth = w.health < FULL_HEALTH / 2 ? FULL_HEALTH / 2 : w.health;
            mCarryAmmo = w.ammo < FIRST_AMMO ? FIRST_AMMO : w.ammo;
            mCarryRockets = w.rockets < LEAST_CARRIED_ROCKETS ? LEAST_CARRIED_ROCKETS : w.rockets;
        } else if (at == AT_TITLE) {
            refill();
            n = chosen;
            first = n;
        }
        at = AT_PLAY;
        enter(n);
    }

    protected function end(w as World) as Void {
        if (w.over == OVER_NOT) { return; }
        if (at == AT_TITLE) {
            enter(number);
        } else if (at == AT_PLAY) {
            mEndedAt = System.getTimer();
            if (w.over == OVER_DEAD) {
                at = AT_DEAD;
            } else if (number + 1 < LEVELS) {
                at = AT_CLEAR;
            } else {
                at = AT_WON;
                pastMs += w.ms;
                if (first == 0 && (best == 0 || pastMs < best)) {
                    best = pastMs;
                    Application.Storage.setValue(BEST_KEY, best);
                }
            }
        }
    }
}
