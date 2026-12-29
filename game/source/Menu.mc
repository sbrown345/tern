import Toybox.Lang;
import Toybox.WatchUi;

enum { ROW_PLAY, ROW_GO_ON, ROW_LEVELS, ROW_AGAIN, ROW_SOUND, ROW_TITLE, ROW_SAVE, ROW_LOAD, ROW_DEBUG, ROW_TIMES, ROW_SAFE, ROW_FILL, ROW_NEXT, ROW_DEMO, ROW_MAP, ROW_FILM, ROW_WINDOW, ROW_SHIP, ROW_CONTROLS, ROW_ABOUT }
(:debug)
const DEBUGS = true;
(:release)
const DEBUGS = false;
// So many levels show at once, and so many rows of any other menu. A longer list moves along.
const LEVELS_SHOWN = 5;
const ROWS_SHOWN = 8;
const CONTROL_PAGES = 2;
const TITLE_ROWS_FULL = 5;
// Of the screen: from one row to the next, and the middle of all of them.
const TITLE_ROW = 56 / 466.0;
const FULL_TITLE_ROW = 48 / 466.0;
const CROWDED_TITLE_ROW = 43 / 466.0;
const LEVEL_ROW = 54 / 466.0;
const PAUSE_ROW = 47 / 466.0;
const FULL_PAUSE_ROW = 43 / 466.0;
const TITLE_MIDDLE = 262 / 466.0;
const LEVELS_MIDDLE = 235 / 466.0;
const PAUSE_MIDDLE = 233 / 466.0;
const SPEAKER_MIDDLE = 421 / 466.0;
const SPEAKER_FEELS_FROM = 356 / 466.0;

// What the title and the pause offer, or the list of levels over either.
(:extendedCode)
class Menu {
    var pick as Number = 0;
    // Whether it lists the levels.
    var lists as Boolean = false;
    // Whether it is the page of tools for testing.
    var debugs as Boolean = false;
    // Whether it goes through the saved games, how many there are, and whether it asks if the one in view may go.
    var saves as Boolean = false;
    var asks as Boolean = false;
    var chart as Chart?;
    // Which page of the controls it shows, from 1, or 0.
    var page as Number = 0;
    var about as Boolean = false;
    private var mSaved as Number = 0;
    private var mRows as Array<Number> = [ROW_PLAY, ROW_LEVELS] as Array<Number>;

    function open(paused as Boolean, saved as Boolean) as Void {
        mRows = (paused ? [ROW_GO_ON, ROW_MAP, ROW_SAVE, ROW_LEVELS, ROW_AGAIN, ROW_CONTROLS, ROW_SOUND, ROW_TITLE] : [ROW_PLAY, ROW_LEVELS, ROW_CONTROLS, ROW_DEMO, ROW_ABOUT]) as Array<Number>;
        if (saved) { offerLoad(); }
        if (DEBUGS) { mRows.addAll([paused ? ROW_DEBUG : ROW_SHIP] as Array<Number>); }
        lists = false;
        debugs = false;
        page = 0;
        about = false;
        chart = null;
        saves = false;
        asks = false;
        pick = 0;
    }

    function debug() as Void {
        mRows = [ROW_TIMES, ROW_SAFE, ROW_FILL, ROW_NEXT, ROW_FILM, ROW_WINDOW] as Array<Number>;
        debugs = true;
        pick = 0;
    }

    function look(many as Number) as Void {
        saves = true;
        asks = false;
        mSaved = many;
        pick = 0;
    }

    function map(made as Chart) as Void {
        chart = made;
    }

    function explain() as Void {
        page = 1;
    }

    // Whether something other than rows fills the screen.
    function covers() as Boolean {
        return saves || chart != null || page > 0 || about;
    }

    function offerLoad() as Void {
        if (mRows.indexOf(ROW_LOAD) >= 0) { return; }
        var at = mRows.indexOf(ROW_LEVELS);
        mRows = (mRows.slice(0, at) as Array<Number>).add(ROW_LOAD).addAll(mRows.slice(at, null)) as Array<Number>;
    }

    function list(level as Number) as Void {
        lists = true;
        pick = level;
    }

    function close() as Void {
        pick = mRows.indexOf(chart != null ? ROW_MAP : page > 0 ? ROW_CONTROLS : about ? ROW_ABOUT : saves ? ROW_LOAD : ROW_LEVELS);
        chart = null;
        page = 0;
        about = false;
        lists = false;
        saves = false;
        asks = false;
    }

    function size() as Number {
        return saves ? mSaved : lists ? listed() : mRows.size();
    }

    function shown() as Number {
        var most = lists ? LEVELS_SHOWN : ROWS_SHOWN;
        return size() < most ? size() : most;
    }

    // The row that is the highest on the screen.
    function top() as Number {
        var most = size() - shown();
        var from = pick - shown() / 2;
        return from < 0 ? 0 : from > most ? most : from;
    }

    function move(by as Number) as Void {
        if (chart != null || about) { return; }
        if (page > 0) {
            page = (page - 1 + by + CONTROL_PAGES) % CONTROL_PAGES + 1;
            return;
        }
        asks = false;
        pick = (pick + by + size()) % size();
    }

    function aim(row as Number) as Void {
        pick = mRows.indexOf(row);
    }

    function picked() as Number {
        return mRows[pick];
    }

    function high(onTitle as Boolean) as Float {
        return lists ? LEVEL_ROW : onTitle ? (shown() < TITLE_ROWS_FULL ? TITLE_ROW : shown() == TITLE_ROWS_FULL ? FULL_TITLE_ROW : CROWDED_TITLE_ROW) : shown() < ROWS_SHOWN ? PAUSE_ROW : FULL_PAUSE_ROW;
    }

    function down(onTitle as Boolean) as Float {
        return (lists ? LEVELS_MIDDLE : onTitle ? TITLE_MIDDLE : PAUSE_MIDDLE) - high(onTitle) * shown() / 2;
    }

    function icon(row as Number) as String {
        var what = mRows[row];
        return what == ROW_PLAY ? "p" : what == ROW_LOAD ? "l" : what == ROW_LEVELS ? "v" : what == ROW_CONTROLS ? "q" : what == ROW_ABOUT ? "i" : "o";
    }

    function label(row as Number, view as TernView) as String {
        if (lists) { return levelNames()[row]; }
        var what = mRows[row];
        if (what == ROW_SOUND) { return view.loud ? "Sound on" : "Sound off"; }
        if (what == ROW_SAVE || what == ROW_LOAD) { return what == ROW_SAVE ? "Save" : "Load"; }
        if (what == ROW_TIMES) { return view.times ? "Frame times on" : "Frame times off"; }
        if (what == ROW_SAFE) { return view.safe ? "No harm on" : "No harm off"; }
        if (what == ROW_MAP) { return "Map"; }
        if (what == ROW_FILM) { return "Ending"; }
        if (what == ROW_CONTROLS) { return "Controls"; }
        if (what == ROW_ABOUT) { return "About"; }
        if (what == ROW_WINDOW) { return "Pane demo"; }
        if (what == ROW_SHIP) { return "Pane modes"; }
        if (what == ROW_DEMO) { return DEBUGS && view.flown ? "Demo done" : "Demo"; }
        if (what >= ROW_DEBUG) { return what == ROW_DEBUG ? "Debug" : what == ROW_FILL ? "Fill up" : "Next level"; }
        return what == ROW_PLAY ? "Play" : what == ROW_GO_ON ? "Go on" : what == ROW_LEVELS ? "Levels" : what == ROW_AGAIN ? "Start again" : "Exit to title";
    }
}

(:extendedCode)
class MenuControls extends Controls {
    private var mGame as TernView;

    function initialize(view as TernView) {
        Controls.initialize(view);
        mGame = view;
    }

    function onKeyPressed(event as WatchUi.KeyEvent) as Boolean {
        var key = event.getKey();
        if (mGame.pilot != null) {
            if (key != WatchUi.KEY_ESC) { (mGame.pilot as Pilot).stop(); }
            return key != WatchUi.KEY_ESC;
        }
        if (key != WatchUi.KEY_ESC && mGame.deaf()) { return true; }
        // onBack comes next, and must find the opening uncut.
        if (key == WatchUi.KEY_ESC && mGame.loads()) { return false; }
        if (mGame.rushes()) {
            if (key == WatchUi.KEY_ENTER && mGame.rush().marks.size() > 0) { mGame.rush().release(); }
            return true;
        }
        if (!mGame.chooses() || key != WatchUi.KEY_UP && key != WatchUi.KEY_DOWN) { return Controls.onKeyPressed(event); }
        mGame.turn(key == WatchUi.KEY_UP ? -1 : 1);
        return true;
    }

    function onBack() as Boolean {
        if (mGame.pilot != null) {
            (mGame.pilot as Pilot).stop();
            mGame.quits();
            return true;
        }
        if (mGame.quits()) { return true; }
        if (mGame.rushes() && mGame.rush().undo()) { return true; }
        if (mGame.finale != null && mGame.skip()) { return true; }
        if (!mGame.chooses()) { return Controls.onBack(); }
        if (mGame.menu.debugs) {
            mGame.pause();
            return true;
        }
        if (mGame.saving()) { return true; }
        if (mGame.menu.asks) {
            mGame.menu.asks = false;
            return true;
        }
        if (mGame.menu.lists || mGame.menu.covers()) {
            mGame.unlist();
            return true;
        }
        if (mGame.at == AT_TITLE) { return false; }
        mGame.resume();
        return true;
    }

    function onTap(event as WatchUi.ClickEvent) as Boolean {
        if (mGame.pilot != null) { return true; }
        if (!mGame.rushes()) { return Controls.onTap(event); }
        var at = event.getCoordinates();
        mGame.rush().tap(at[0], at[1], mGame.walls as Walls, mGame.world as World);
        return true;
    }

    function onDrag(event as WatchUi.DragEvent) as Boolean {
        if (mGame.pilot != null) { return true; }
        if (event.getType() == WatchUi.DRAG_TYPE_START) { mGame.slides(); }
        if (mGame.wipes()) {
            mGame.rub(event.getType() == WatchUi.DRAG_TYPE_STOP ? null : event.getCoordinates());
            return true;
        }
        return mGame.rushes() || Controls.onDrag(event);
    }

    function onSelectable(event as WatchUi.SelectableEvent) as Boolean {
        if (mGame.pilot != null) { return true; }
        if (!mGame.chooses()) { return Controls.onSelectable(event); }
        var zone = event.getInstance();
        if (zone.getState() == :stateHighlighted) {
            mGame.lands();
            var up = "up".equals(zone.identifier);
            if ((up || "down".equals(zone.identifier)) && !mGame.deaf()) { mGame.turn(up ? -1 : 1); }
        }
        // It says so only of a finger that lifts where it landed.
        if (zone.getState() == :stateSelected && !mGame.misses()) { mGame.tap((zone.identifier as String).toNumber()); }
        return true;
    }

    function onSwipe(event as WatchUi.SwipeEvent) as Boolean {
        if (mGame.pilot != null) { return true; }
        if (mGame.rushes() || mGame.wipes()) { return true; }
        if (!mGame.chooses()) { return Controls.onSwipe(event); }
        var way = event.getDirection();
        if (mGame.misses() && way != WatchUi.SWIPE_RIGHT) { return true; }
        if (way == WatchUi.SWIPE_LEFT && mGame.menu.saves) {
            mGame.scrap();
            return true;
        }
        if (way != WatchUi.SWIPE_UP && way != WatchUi.SWIPE_DOWN) { return false; }
        mGame.turn(way == WatchUi.SWIPE_UP ? 1 : -1);
        return true;
    }
}
