import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.WatchUi;

// In the order of MESHES in art/plan.py, each with its pictures.
function meshes() as Array<ResourceId> {
    return [Rez.JsonData.MeshBench, Rez.Drawables.MeshBench] as Array<ResourceId>;
}

const HULL_LAMPS = 12;
const MESH_FROM = 200;
const FEED_FROM = 300;
// How near and how far to the side a prop's square is that a hand can press.
const PRESS_FROM = 0.3;
const PRESS_TO = 1.7;
const PRESS_ASIDE = 0.45;
// How near and how level with it a zip line's handle can be reached.
const HOLDS_FROM = 1.6;
const HOLDS_UP = 0.3;
const AIM_STEP = 0.2;
const AIM_MOST = 60;
// The lamps change in steps, as each new brightness costs the watch a new set of tints.
const LAMP_STEP = 0.1;
const LAMP_DROPS_MS = 2600;
const LAMP_FOLLOWS_MS = 110;
const BURNS_LEAST = 0.45;
const BURNS_BEAT_MS = 260.0;
const MOST_BURNS = 2;
const POSES_A_SQUARE = 4;
const STRIDE_POSES = 8;
// How near to a way the player has to look, and how the lamps go when a room turns.
const FACES_WITHIN = 0.8;
const FLICKER_LAMPS = 0.3;
const FLICKER_STEP_MS = 90;
const BURNS_ASIDE = LIGHT_REACH * 1.42;
// Machines keep pace with a train so far ahead of its rider and to its south, and no farther west than the pit.
const PACE_AHEAD = -0.8;
const PACE_ASIDE = 2.1;
const PACE_SPEED = 3.4;
const PACE_LEAST = 11.4;
const PACE_MOST = 15.6;
// How much farther ahead each is than the one before.
const PACE_APART = 1.5;
// Once the rider is out of the tunnel, they are turned to what flies along.
const FACES_FROM = 9.4;
const FACES_MS = 700;
const STANDS_BACK = 3.3;
const STANDS_ASIDE = 0.2;
const FACES = 3.1;

// In the order of EVENTS, ACTS and the options in art/story.py.
enum { ON_START, ON_ENTER, ON_PRESS, ON_SHOT, ON_BROKE, ON_KILLED, ON_TOOK, ON_LANDED, ON_ARRIVED, ON_DONE, ON_ROUND, ON_FACES, ON_MENDED, ON_PLUGGED, ON_FROZEN, ON_WIPED, ON_CLICKED, ON_PARTED }
enum { DO_DONE, DO_PROP, DO_THING, DO_LAMPS, DO_SCENE, DO_SCREEN, DO_WAKE, DO_OPEN, DO_ARM, DO_SOUND, DO_SAY, DO_TRAIN, DO_PACE, DO_CREW, DO_LISTEN, DO_SLIDE, DO_SPACE, DO_CAPTION, DO_SHAKE, DO_LEAVE, DO_LOSE, DO_BLINK, DO_DRAW, DO_DRUM, DO_STAND, DO_RUSH, DO_GAZE, DO_ALARM, DO_BEAM, DO_GHOST, DO_BLAST, DO_FLICKER, DO_GALE, DO_FALL, DO_BURST, DO_SHUTTERS, DO_PETREL, DO_ADRIFT, DO_STAY, DO_SPEAK, DO_VISOR, DO_METAL, DO_FREEZE, DO_KEEPER, DO_BLINDED, DO_SAIL, DO_WIPE, DO_DAWN, DO_HEART, DO_DESCEND }
enum { HAS_LIGHT, HAS_ARMS, HAS_CELLS, HAS_CHARGES, HAS_HULL, HAS_RIDE, HAS_WIRE, HAS_DEAF, HAS_DRUMS, HAS_GIANT, HAS_MOTES, HAS_CAMERAS, HAS_ROUNDS, HAS_PATROLS, HAS_MENDERS, HAS_OUTLOOK, HAS_OUTLOOK_UP, HAS_DECK, HAS_VISOR, HAS_SILVER, HAS_KEEPER, HAS_SUNSIDE, HAS_COURT, HAS_LOCK, HAS_PANE, HAS_WORKER, HAS_DESCENT, HAS_ICE }

// Whether the player has got out of the way of a heavy's claw, so that the next ones are quicker.
var dodged as Boolean = false;
// The level whose opening has been seen, so that a second try starts at once.
var told as Number = -1;
// The lines that have been spoken, which aren't again if a level is tried again.
var spoken as Array<Number> = [] as Array<Number>;
// The gun's drums that the player has, from one level to the next.
var owned as Array<Number> = [GUN, LAUNCHER] as Array<Number>;

typedef Kept as interface {
    function keep() as Array;
    function take(a as Array, world as World) as Void;
};

// The machines that a saved game keeps. The one of liquid metal is kept with that.
function living(world as World) as Array<Monster> {
    var out = [] as Array<Monster>;
    for (var i = 0; i < world.monsters.size(); i++) {
        var m = world.monsters[i];
        if (m.dyingFor < 0 && !(m instanceof SilverBody)) { out.add(m); }
    }
    return out;
}

// Tells a level's story by the rules in its file.
(:extendedCode)
class Story extends Script {
    // Whether START would press something.
    var hand as Boolean = false;
    // What lies over the view, each for so many more ms.
    var words as String = "";
    var hint as String = "";
    var wordsFor as Number = 0;
    var wordsMs as Number = 0;
    var caption as String = "";
    var captionFor as Number = 0;
    // The line that is being spoken, for so many more ms, and one that is to be.
    var line as Number = 0;
    var lineFor as Number = 0;
    var next as Number = -1;
    var onSign as Boolean = false;
    var spaceFor as Number = 0;
    var spaceMs as Number = 0;
    // The twelve lamps, which turn from green to amber over `crewMs`, if that isn't 0.
    var crewFor as Number = 0;
    var crewMs as Number = 0;
    // Holes made in this level.
    var made as Number = 0;
    // Whether all the lamps drop, one after the other.
    var falls as Boolean = false;
    var gale as Gale?;
    private var mWrecks as Wrecks?;
    private var mWrecksFrom as Number = 0;
    private var mHitsFrom as Number = 0;
    // The player's eyelids: how long they take to shut, how long they stay so and how long they take to open, and for how long that has gone on, or -1.
    var lids as Array<Number> = [0, 0, 0] as Array<Number>;
    var blinkMs as Number = -1;
    var scene as Array?;
    var arms as Arms?;
    var rush as Adrenaline?;
    var kept as Array?;
    private var mSwings as Monster?;
    private var mHealth as Number = 0;
    var giant as Giant?;
    var motes as Motes?;
    var beams as Beams?;
    var cameras as Array<Camera> = [] as Array<Camera>;
    private var mFeeds as Array<Feed> = [] as Array<Feed>;
    // The thing that stands for the player in their pictures, or -1.
    private var mActor as Number = -1;
    var rounds as Rounds?;
    var mends as Mends?;
    var outlook as Outlook?;
    // Where a round window lets it be seen, as `Outlook.through` takes it.
    var pane as Array<Float> = [] as Array<Float>;
    var deck as Deck?;
    var visor as Visor?;
    var silver as Silver?;
    var keeper as Keeper?;
    var heart as Heart?;
    var sunside as Sunside?;
    var worker as Worker?;
    var descent as Descent?;
    var ice as Ice?;
    // The thing in whose place a worker is, or -1.
    private var mBody as Number = -1;
    var court as Court?;
    // The glass that the player wipes, close up.
    var rime as Rime?;
    // The wall that it can fill, or -1.
    private var mLeak as Number = -1;
    // What sprays from it while it is open.
    private var mSpray as Number = -1;
    private var mRunning as Array = [];
    // A rule that was of no use yet, and stays.
    private var mAgain as Array?;
    // Machines that only a camera sees.
    var ghosts as Array<Monster> = [] as Array<Monster>;
    private var mPatrols as Array<Patrol> = [] as Array<Patrol>;
    private var mFlickers as Number = 0;
    // The rules for which way the player looks.
    private var mLooks as Array<Number> = [] as Array<Number>;
    private var mAt as Number = 0;
    private var mCue as Number = 0;
    private var mHere as Array<Float> = [] as Array<Float>;
    private var mProps as Array<Array>;
    private var mRules as Array<Array>;
    private var mScenes as Array<Array>;
    private var mScreens as Array<Array<String> >;
    private var mGroups as Array<Number>;
    private var mOptions as Array;
    private var mParts as Array<Number>;
    private var mMarks as Number = 0;
    private var mCell as Number = -1;
    private var mStarted as Boolean = false;
    private var mRuns as Boolean = false;
    private var mPaces as Number = -1;
    private var mFaces as Number = FACES_MS;
    // How many of its extras come before the giant's, the metal's, the Keeper's or the sails.
    private var mOwn as Number = 0;
    private var mMan as Number = 0;
    // How many come before those of a ride down.
    private var mWall as Number = 0;
    private var mDims as Float = 1.0;
    private var mDimTo as Float = 1.0;
    private var mDimMs as Number = 0;
    // Things that light the walls around them: which, and how strongly.
    private var mBurns as Array<Array> = [] as Array<Array>;
    // Things on their way: which, how much farther, and for how long.
    private var mSlides as Array<Array> = [] as Array<Array>;
    private var mPresses as Array<Number> = [] as Array<Number>;

    function initialize(level as Level) {
        var story = level.story as Array;
        mProps = story[1] as Array<Array>;
        mRules = (story[2] as Array<Array>).slice(0, null);
        mScenes = story[3] as Array<Array>;
        mScreens = story[4] as Array<Array<String> >;
        mGroups = story[5] as Array<Number>;
        mOptions = story[6] as Array;
        mParts = level.walls;
        Script.initialize(level);
        launchAside = DRUM_ASIDE;
        // The level may have been played before.
        level.alarm(false);
        for (var i = 0; i < mProps.size(); i++) { turn(i, 0); }
        findPresses();
        var from = mOptions[HAS_GIANT] as Array;
        if (from.size() > 0) { giant = new Giant(from, level.shaft); }
        from = mOptions[HAS_MOTES] as Array;
        if (from.size() > 0) {
            motes = new Motes(level, from);
            if ((from[8] as Array).size() > 0) { beams = new Beams(from[8] as Array<Array<Float> >); }
        }
        from = mOptions[HAS_CAMERAS] as Array;
        if (from.size() > 0) {
            var places = from[0] as Array<Array<Float> >;
            for (var i = 0; i < places.size(); i++) { cameras.add(new Camera(places[i])); }
            var feeds = from[1] as Array<Array<Numeric> >;
            for (var i = 0; i < feeds.size(); i++) { mFeeds.add(new Feed(feeds[i], cameras[feeds[i][0] as Number])); }
            mActor = from[2] as Number;
        }
        from = mOptions[HAS_ROUNDS] as Array;
        if (from.size() > 0) { rounds = new Rounds(from); }
        if (mOptions[HAS_OUTLOOK] as Number >= 0) { outlook = new Outlook(mOptions[HAS_OUTLOOK] as Number, mOptions[HAS_OUTLOOK_UP] as Float, false); }
        pane = mOptions[HAS_PANE] as Array<Float>;
        if (pane.size() > 0) { outlook = new Outlook(pane[2].toNumber() + PANE_PLANET_ASIDE, pane[5], true); }
        from = mOptions[HAS_DECK] as Array;
        if (from.size() > 0) { deck = new Deck(from as Array<Float>); }
        from = mOptions[HAS_VISOR] as Array;
        if (from.size() > 0) { visor = new Visor(from); }
        from = mOptions[HAS_SILVER] as Array;
        if (from.size() > 0) {
            silver = new Silver(from);
            mLeak = from[4] as Number;
            mSpray = from[5] as Number;
        }
        from = mOptions[HAS_KEEPER] as Array;
        if (from.size() > 0) {
            keeper = new Keeper(from);
            heart = new Heart();
        }
        from = mOptions[HAS_SUNSIDE] as Array;
        if (from.size() > 0) { sunside = new Sunside(from); }
        from = mOptions[HAS_WORKER] as Array;
        if (from.size() > 0) {
            mBody = from[4] as Number;
            if (mBody < 0) { worker = new Worker(from); }
        }
        from = mOptions[HAS_DESCENT] as Array;
        if (from.size() > 0) { descent = new Descent(from as Array<Number>, level); }
        from = mOptions[HAS_ICE] as Array;
        if (from.size() > 0) { ice = new Ice(from as Array<Float>); }
        from = mOptions[HAS_COURT] as Array;
        if (from.size() > 0) { court = new Court(from); }
        if (mOptions[HAS_MENDERS] as Number >= 0) { mends = new Mends(mOptions[HAS_MENDERS] as Number); }
        from = mOptions[HAS_PATROLS] as Array;
        for (var i = 0; i < from.size(); i++) { mPatrols.add(new Patrol(from[i] as Array)); }
        // Last, as these hold the story too: one that is left half made for want of graphics memory would never be freed.
        arms = new Arms(self);
        rush = new Adrenaline(self);
    }

    function isProp(column as Number, row as Number) as Boolean {
        for (var i = 0; i < mProps.size(); i++) {
            if (mProps[i][0] == column && mProps[i][1] == row) { return true; }
        }
        return false;
    }

    private function findPresses() as Void {
        mPresses = [] as Array<Number>;
        mLooks = [] as Array<Number>;
        for (var i = 0; i < mRules.size(); i++) {
            if (mRules[i][0] == ON_FACES && due(mRules[i][5] as Number, mRules[i][7] as Number)) { mLooks.add(mRules[i][1] as Number); }
            if (mRules[i][0] == ON_PRESS && due(mRules[i][5] as Number, mRules[i][7] as Number)) { mPresses.add(mRules[i][1] as Number); }
        }
    }

    private function marked(marks as Number) as Boolean {
        return (mMarks & marks) == marks;
    }

    // Whether all that a rule needs is done, and nothing that rules it out.
    private function due(needs as Number, unless as Number) as Boolean {
        return marked(needs) && (mMarks & unless) == 0;
    }

    private function begin(world as World) as Void {
        ready(world);
        happen(ON_START, 0, world);
        if (told == world.level.number) { cut(world); }
        told = world.level.number;
    }

    private function ready(world as World) as Void {
        mStarted = true;
        var things = (world.level.story as Array)[0] as Array<Array>;
        for (var i = 0; i < things.size(); i++) {
            var t = things[i];
            world.props.add(new Prop(t[0] as Float, t[1] as Float, t[2] as Float, t[3] as Number, t[4] as Number, t[5] as Float, t[6] as Float, (t[7] as Number) == 1));
            world.props[i].facing = Math.toRadians(t[9] as Number).toFloat();
            if (t[3] as Number >= FEED_FROM) {
                world.props[i].mesh = mFeeds[(t[3] as Number) - FEED_FROM];
            } else if (t[3] as Number >= MESH_FROM) { world.props[i].mesh = mesh(world.level, (t[3] as Number) - MESH_FROM); }
            if (t[10] as Float > 0) { mBurns.add([world.props[i], t[10]]); }
            if (t[8] == 1) { world.level.cells[(t[1] as Float).toNumber() * LEVEL_WIDE + (t[0] as Float).toNumber()] = CELL_BARREL; }
        }
        world.propsVersion++;
        var hull = [] as Array<Number>;
        var torn = mOptions[HAS_HULL] as Array<Array<Number> >;
        for (var i = 0; outlook == null && i < torn.size(); i++) { hull.add(torn[i][0]); }
        mWrecks = new Wrecks(world, hull);
        for (var i = 0; i < world.monsters.size(); i++) {
            world.monsters[i].group = mGroups[i];
            world.monsters[i].deaf = mGroups[i] >= 0 && mGroups[i] == mOptions[HAS_DEAF] as Number;
        }
        world.watchful = false;
        world.saysFor = 0;
        mDims = (mOptions[HAS_LIGHT] as Number) / 100.0;
        mDimTo = mDims;
        world.lamps = mDims;
        world.armed = (mOptions[HAS_ARMS] as Number) == 1;
        if (world.ammo < mOptions[HAS_CELLS] as Number) { world.ammo = mOptions[HAS_CELLS] as Number; }
        if (world.rockets < mOptions[HAS_CHARGES] as Number) { world.rockets = mOptions[HAS_CHARGES] as Number; }
        if ((mOptions[HAS_DRUMS] as Array).size() > 0) { owned = mOptions[HAS_DRUMS] as Array<Number>; }
        world.carries = owned;
        world.survey();
    }

    // For a tape: where one of its own pictures is from, and which pixel of that it begins at.
    function origin(picture as Object) as Array<Number>? {
        if (motes != null && ((motes as Motes).pictures() as Array).indexOf(picture) >= 0) { return [FROM_MOTE << 16 | ((motes as Motes).pictures() as Array).indexOf(picture), 0, 0] as Array<Number>; }
        if (beams != null && (beams as Beams).picture == picture) { return [FROM_BEAM << 16, 0, 0] as Array<Number>; }
        if (worker != null && (worker as Worker).known(picture) >= 0) { return [FROM_MAN << 16 | (worker as Worker).known(picture), 0, 0] as Array<Number>; }
        if (sunside != null) {
            var at = ((sunside as Sunside).pictures() as Array).indexOf(picture);
            if (at >= 0) { return [FROM_FIXED << 16 | FIXED_ROUND + at, 0, 0] as Array<Number>; }
        }
        if (silver != null && (silver as Silver).ice() == picture || ice != null && (ice as Ice).picture() == picture) { return [FROM_FIXED << 16 | FIXED_ICE, 0, 0] as Array<Number>; }
        if (deck != null) {
            var ship = (deck as Deck).pictures();
            for (var i = 0; i < ship.size(); i++) {
                var at = (ship[i] as Array).indexOf(picture);
                if (at >= 0) { return [FROM_FIXED << 16 | FIXED_PETREL_FAR + i, at * ship[i][0].getWidth(), 0] as Array<Number>; }
            }
        }
        if (giant != null) {
            for (var i = 0; i < 2; i++) {
                var it = (i == AROUND_HEAD ? (giant as Giant).head : (giant as Giant).claw).painted();
                if (it[0] == picture) { return [FROM_AROUND << 16 | i << 12 | (it[2] as Number) << 8 | it[1] as Number, 0, 0] as Array<Number>; }
            }
        }
        var skies = (mWrecks as Wrecks).skies();
        if (outlook != null) { skies.add(outlook as Outlook); }
        for (var i = 0; i < skies.size(); i++) {
            var it = skies[i].pictured();
            if (it[0] == picture) { return [FROM_FIXED << 16 | (it[1] as Boolean ? FIXED_PLANET_FAR : FIXED_PLANET), 0, 0] as Array<Number>; }
        }
        return null;
    }

    function unsaved(world as World) as String {
        if (scene != null || rime != null || rides || !mStarted) { return "Not in a scene"; }
        var it = rush as Adrenaline;
        if (it.busy() || it.charge != null) { return "Not in a rush"; }
        return visor != null && !(visor as Visor).rests() ? "Not while it moves" : "";
    }

    private function parts() as Array<Kept?> {
        return [arms, beams, court, rounds, visor, deck, giant, keeper, silver, sunside, worker, mWrecks, heart, descent, ice] as Array<Kept?>;
    }

    // All that a saved game needs of the level but its number.
    function keep(world as World) as Array {
        var level = world.level;
        var rules = [] as Array<Number>;
        var all = (level.story as Array)[2] as Array<Array>;
        for (var i = 0; i < all.size(); i++) {
            if (mRules.indexOf(all[i]) >= 0) { rules.add(i); }
        }
        var things = [];
        for (var i = 0; i < world.props.size(); i++) {
            var it = world.props[i];
            things.add([it.x, it.y, it.z, it.shown, it.facing, it.pose]);
        }
        var shows = [] as Array<Number>;
        for (var i = 0; i < mProps.size(); i++) {
            var own = mProps[i][2] as Array<Number>;
            shows.add(own.size() == 0 ? -1 : mParts[own[0]] >> 14 & 31);
        }
        var machines = [];
        var those = living(world);
        for (var i = 0; i < those.size(); i++) { machines.add(those[i].keep()); }
        var unseen = [];
        for (var i = 0; i < ghosts.size(); i++) { unseen.add(ghosts[i].keep()); }
        var ways = [];
        for (var i = 0; i < mPatrols.size(); i++) { ways.add(mPatrols[i].keep()); }
        var kept = [];
        var of = parts();
        for (var i = 0; i < of.size(); i++) { kept.add(of[i] == null ? [] : (of[i] as Kept).keep()); }
        return [world.keep(), machines, unseen, things, shows, rules, kept, ways,
            gale == null ? [] : (gale as Gale).keep(), mends == null ? [] : (mends as Mends).keep(world), train == null ? [] : (train as Train).keep(), keepTips(level),
            [mMarks, mCell, mRuns, mPaces, mFaces, mDims, mDimTo, mDimMs, mFlickers, made, falls, crewFor, crewMs, level.alarmed, words, hint, wordsFor, wordsMs], mSlides];
    }

    function take(a as Array, world as World) as Void {
        var level = world.level;
        ready(world);
        var it = a[12] as Array;
        if (visor == null) { level.alarm(it[13] as Boolean); }
        var all = (level.story as Array)[2] as Array<Array>;
        mRules = [] as Array<Array>;
        for (var i = 0; i < (a[5] as Array).size(); i++) { mRules.add(all[(a[5] as Array<Number>)[i]]); }
        for (var i = 0; i < world.props.size(); i++) {
            var from = (a[3] as Array<Array>)[i];
            var to = world.props[i];
            to.x = from[0] as Float;
            to.y = from[1] as Float;
            to.z = from[2] as Float;
            to.shown = from[3] as Boolean;
            to.facing = from[4] as Float;
            to.pose = from[5] as Number;
        }
        if (mBody >= 0 && world.props[mBody].shown) { worker = new Worker(mOptions[HAS_WORKER] as Array); }
        for (var i = 0; i < mProps.size(); i++) { dress(mProps[i][2] as Array<Number>, (a[4] as Array<Number>)[i]); }
        world.take(a[0] as Array);
        world.monsters = machines(a[1] as Array<Array>, level);
        ghosts = machines(a[2] as Array<Array>, level);
        world.warden = null;
        for (var i = 0; i < world.monsters.size(); i++) {
            if (world.monsters[i].kind == WARDEN) { world.warden = world.monsters[i]; }
        }
        var of = parts();
        // A game saved by an older build has fewer parts.
        for (var i = 0; i < of.size() && i < (a[6] as Array).size(); i++) {
            if (of[i] != null) { (of[i] as Kept).take((a[6] as Array<Array>)[i], world); }
        }
        for (var i = 0; i < mPatrols.size(); i++) { mPatrols[i].take((a[7] as Array<Array>)[i], world); }
        var from = a[8] as Array;
        if (from.size() > 0) {
            gale = new Gale(from[0] as Float, from[1] as Float);
            (gale as Gale).take(from, world);
        }
        if (mends != null) { (mends as Mends).take(a[9] as Array, world); }
        if (train != null) { (train as Train).take(a[10] as Array, world); }
        takeTips(a[11] as Array, level);
        mMarks = it[0] as Number;
        mCell = it[1] as Number;
        mRuns = it[2] as Boolean;
        mPaces = it[3] as Number;
        mFaces = it[4] as Number;
        mDims = it[5] as Float;
        mDimTo = it[6] as Float;
        mDimMs = it[7] as Number;
        mFlickers = it[8] as Number;
        made = it[9] as Number;
        falls = it[10] as Boolean;
        crewFor = it[11] as Number;
        crewMs = it[12] as Number;
        // An older build kept no sign.
        if (it.size() > 14) {
            words = it[14] as String;
            hint = it[15] as String;
            wordsFor = it[16] as Number;
            wordsMs = it[17] as Number;
        }
        mSlides = a[13] as Array<Array>;
        findPresses();
        world.unlock();
    }

    private function machines(from as Array<Array>, level as Level) as Array<Monster> {
        var out = [] as Array<Monster>;
        for (var i = 0; i < from.size(); i++) {
            var m = new Monster([from[i][0], 0, 0] as Array<Number>, i, level);
            m.take(from[i]);
            out.add(m);
        }
        return out;
    }

    // Puts who stands for the player where they are, for a camera.
    function pictured(world as World) as Number {
        if (mActor < 0) { return -1; }
        var it = world.props[mActor];
        it.x = world.x - (rounds == null ? 0.0 : (rounds as Rounds).aside(world));
        it.y = world.y;
        it.facing = world.heading;
        it.pose = world.walk == 0 && world.strafe == 0 ? 0 : 1 + (world.stride * POSES_A_SQUARE).toNumber() % STRIDE_POSES;
        return mActor;
    }

    private function mesh(level as Level, which as Number) as Mesh {
        var made = level.meshes[which];
        if (made == null) {
            made = new Mesh(WatchUi.loadResource(meshes()[2 * which]) as Array, meshes()[2 * which + 1]);
            level.meshes[which] = made;
        }
        return made;
    }

    // How bright the lamps are on the way from any of the levels that the story sets them to, to any other. Empty if it never does.
    function brights() as Array<Float> {
        var acts = [] as Array<Array>;
        for (var i = 0; i < mRules.size(); i++) { acts.addAll(mRules[i][6] as Array<Array>); }
        var ends = [] as Array<Float>;
        for (var i = 0; i < acts.size(); i++) {
            if (acts[i][0] == DO_LAMPS) { ends.add((acts[i][1] as Number) / 100.0); }
            if (acts[i][0] == DO_FLICKER) { ends.add(FLICKER_LAMPS); }
        }
        for (var i = 0; i < mScenes.size(); i++) {
            var cues = mScenes[i][2] as Array<Array>;
            for (var k = 0; k < cues.size(); k++) {
                if (cues[k][1] == DO_LAMPS) { ends.add((cues[k][2] as Number) / 100.0); }
            }
        }
        if (ends.size() == 0) { return ends; }
        var least = (mOptions[HAS_LIGHT] as Number) / 100.0;
        var most = least;
        for (var i = 0; i < ends.size(); i++) {
            if (ends[i] < least) { least = ends[i]; }
            if (ends[i] > most) { most = ends[i]; }
        }
        for (var n = Math.round(least / LAMP_STEP).toNumber(); n <= Math.round(most / LAMP_STEP).toNumber(); n++) { ends.add(n.toFloat() * LAMP_STEP); }
        return ends;
    }

    function signWaits() as Boolean {
        return !onSign && (lineFor > 0 || next >= 0);
    }

    function advance(step as Number, world as World) as Void {
        if (!mStarted) { begin(world); }
        hand = false;
        Script.advance(step, world);
        (arms as Arms).advance(step, world);
        (mWrecks as Wrecks).advance(step, world, scene != null);
        if (motes != null) { (motes as Motes).advance(step, world); }
        if (beams != null) { (beams as Beams).advance(step); }
        if (visor != null) { (visor as Visor).advance(step); }
        if ((rush as Adrenaline).charge != null) { (rush as Adrenaline).advance(step, world); }
        if (!signWaits()) {
            wordsFor -= step;
            wordsMs += step;
        }
        captionFor -= step;
        lineFor -= step;
        spaceFor -= step;
        crewFor -= step;
        if (blinkMs >= 0) {
            blinkMs += step;
            if (blinkMs > lids[0] + lids[1] + lids[2]) { blinkMs = -1; }
        }
        if (mDims != mDimTo) { dim(step, world); }
        if (mFlickers > 0) {
            mFlickers -= step;
            world.lamps = mFlickers > 0 && mFlickers / FLICKER_STEP_MS % 3 != 1 ? FLICKER_LAMPS : mDims;
        }
        for (var i = 0; i < mPatrols.size(); i++) { mPatrols[i].advance(step, world); }
        if (giant != null) { (giant as Giant).advance(step, world); }
        if (mends != null) {
            var shut = (mends as Mends).advance(step, world);
            if (shut >= 0) { happen(ON_MENDED, shut, world); }
        }
        if (silver != null) { flow(step, world); }
        if (keeper != null) { (keeper as Keeper).advance(step, world); }
        if (heart != null) { (heart as Heart).advance(step); }
        if (sunside != null) { (sunside as Sunside).advance(step, world); }
        if (worker != null) { (worker as Worker).advance(step, world); }
        if (descent != null) { (descent as Descent).advance(step); }
        if (ice != null) { (ice as Ice).advance(step, world); }
        if (court != null && (court as Court).advance(step, world)) { happen(ON_PARTED, 0, world); }
        if (rime != null) {
            thaw(step, world);
            return;
        }
        if (mSlides.size() > 0) { glide(step, world); }
        if (gale != null) { (gale as Gale).advance(step, world); }
        if (deck != null) { (deck as Deck).advance(step, world, scene != null); }
        if (scene != null) {
            film(step, world);
            return;
        }
        if (mPaces >= 0) { pace(step, world); }
        if (!dodged) { teach(world); }
        if (rounds != null && (rounds as Rounds).advance(world, arms as Arms)) { happen(ON_ROUND, (rounds as Rounds).many, world); }
        for (var i = 0; i < mLooks.size(); i++) {
            var off = (world.heading - Math.toRadians(mLooks[i]) + TURN).toFloat();
            off -= (off / TURN).toNumber() * TURN;
            if (off < FACES_WITHIN || off > TURN - FACES_WITHIN) {
                happen(ON_FACES, mLooks[i], world);
                break;
            }
        }
        var cell = world.level.cellAt(world.x, world.y, world.z);
        if (cell != mCell) {
            mCell = cell;
            enter(world);
        }
        if (!hand && !rides) { hand = within(world) >= 0; }
    }

    private function thaw(step as Number, world as World) as Void {
        var it = rime as Rime;
        var was = it.clearMs;
        it.advance(step);
        if (was < 0 && it.clearMs >= 0) { happen(ON_WIPED, 0, world); }
        if (!it.gone()) { return; }
        rime = null;
        world.staged = false;
    }

    private function flow(step as Number, world as World) as Void {
        var it = silver as Silver;
        it.advance(step, world);
        if (!it.changed) { return; }
        it.changed = false;
        var fills = it.state == SILVER_PLUGS;
        turn(mLeak, fills ? 1 : 0);
        put(mSpray, !fills, world);
        world.say(fills ? "Hit the cold switch" : "It is out again");
        if (fills) { happen(ON_PLUGGED, 0, world); }
    }

    // The first claw to come at the player opens slowly, and again until they have stepped back from one.
    private function teach(world as World) as Void {
        world.warns = LESSON_MS;
        for (var i = 0; i < world.monsters.size(); i++) {
            var m = world.monsters[i];
            if (m.kind != BRUTE || m.dyingFor >= 0) { continue; }
            if (m.aims) {
                mSwings = m;
                mHealth = world.health;
                if (world.saysFor <= 0 || !world.says.equals("Step back")) { world.say("Step back"); }
            } else if (m == mSwings) {
                mSwings = null;
                if (m.poseFor <= 0 || world.health < mHealth) { continue; }
                dodged = true;
                world.warns = WARNS_MS;
                world.say("Now shoot");
            }
        }
    }

    // Whether a machine is after the player. START then fires, wherever the player stands on the train.
    private function hunted(world as World) as Boolean {
        for (var i = 0; i < world.monsters.size(); i++) {
            var m = world.monsters[i];
            if (m.awake && m.sees && m.dyingFor < 0) { return true; }
        }
        return false;
    }

    function offer(world as World, hint as String) as Void {
        hand = scene == null && (!hint.equals(TRAIN_HINT) || mRuns && !hunted(world));
    }

    function waits(world as World) as Boolean {
        if (rides || mLong <= 0 || !marked(mOptions[HAS_WIRE] as Number)) { return false; }
        var dx = wire[0] + 0.5 - world.x;
        var dy = wire[1] + 0.5 - world.y;
        return dx * dx + dy * dy < HOLDS_FROM * HOLDS_FROM && (world.z - wire[WIRE_HEAD]).abs() < HOLDS_UP;
    }

    // Whether something hides a prop that is only seen at the level's other time.
    private function buried(prop as Array, level as Level) as Boolean {
        var part = mParts[(prop[2] as Array<Number>)[0]] >> 14 & 31;
        return level.then[part] != part;
    }

    // The prop that the player stands before and START would press, or -1.
    private function within(world as World) as Number {
        for (var i = 0; i < mPresses.size(); i++) {
            var prop = mProps[mPresses[i]];
            if (visor != null && (visor as Visor).part < 1 && buried(prop, world.level)) { continue; }
            var dx = (prop[0] as Number) + 0.5 - world.x;
            var dy = (prop[1] as Number) + 0.5 - world.y;
            if (dx.abs() + dy.abs() > 2 * PRESS_TO) { continue; }
            var s = Math.sin(world.heading).toFloat();
            var c = Math.cos(world.heading).toFloat();
            var ahead = dx * s + dy * c;
            if (ahead > PRESS_FROM && ahead < PRESS_TO && (dx * c - dy * s).abs() < PRESS_ASIDE) { return mPresses[i]; }
        }
        return -1;
    }

    function grab(world as World) as Boolean {
        if (scene != null) { return true; }
        var prop = within(world);
        if (prop >= 0) {
            happen(ON_PRESS, prop, world);
            return true;
        }
        if (mOptions[HAS_LOCK] as Boolean && world.armed) {
            world.sound(CUE_EMPTY);
            world.say("The gun won't fire");
            happen(ON_CLICKED, 0, world);
            return true;
        }
        if (train != null && (!mRuns || hunted(world))) { return false; }
        if (!Script.grab(world)) { return false; }
        if (train != null) {
            var ride = mOptions[HAS_RIDE] as Array<Float>;
            (train as Train).fastest = ride[(train as Train).aboard ? 0 : 1];
        }
        return true;
    }

    function notice(what as Number, which as Number, world as World) as Void {
        if (what == A_KILL) {
            for (var i = 0; i < world.monsters.size(); i++) {
                if (world.monsters[i].group == which && world.monsters[i].dyingFor < 0) { return; }
            }
            happen(ON_KILLED, which, world);
        } else if (what == A_BREAK) {
            var hull = mOptions[HAS_HULL] as Array<Array<Number> >;
            for (var i = 0; i < hull.size(); i++) {
                if (hull[i][0] != which) { continue; }
                turn(hull[i][1], 1);
                lose();
                if (outlook == null) { world.say("Hole in the hull"); }
            }
            if (mends != null) { (mends as Mends).tear(which, world); }
            happen(ON_BROKE, which, world);
        } else {
            happen(what == A_PICKUP ? ON_TOOK : what == A_LANDING ? ON_LANDED : ON_ARRIVED, which, world);
        }
    }

    // One of the sleepers' lamps drops.
    private function lose() as Void {
        made++;
        crewMs = 0;
        crewFor = LAMP_DROPS_MS;
    }

    function shoot(world as World) as Number {
        return (arms as Arms).shoot(world);
    }

    function hasLoads(weapon as Number, world as World) as Boolean {
        return world.ammo >= TAKES[weapon];
    }

    function opens(world as World, x as Float, y as Float) as Boolean {
        return (arms as Arms).opens(world, x, y);
    }

    function passes(r as Rocket) as Boolean {
        return (arms as Arms).passes(r);
    }

    function shine(lights as Lights, world as World) as Void {
        (arms as Arms).shine(lights, world);
        (rush as Adrenaline).shine(lights, world);
        if (mends != null) { (mends as Mends).shine(lights, world); }
        if (mBurns.size() > 0) { warn(lights, world); }
        if (keeper != null && (keeper as Keeper).shines()) {
            var it = keeper as Keeper;
            lights.add(it.spotX, it.spotY, 0.0, KEEPER_LIGHTS, it.angry() ? ALARM_LIGHT : FIRE_LIGHT, LIGHT_REACH, world);
        }
    }

    // The emergency lamps beat. Only the nearest few light the walls, as each takes several ms of a frame.
    private function warn(lights as Lights, world as World) as Void {
        var beat = BURNS_LEAST + (1 - BURNS_LEAST) * (0.5 + 0.5 * Math.sin(System.getTimer() / BURNS_BEAT_MS).toFloat());
        var sin = Math.sin(world.heading).toFloat();
        var cos = Math.cos(world.heading).toFloat();
        var past = -1.0;
        var burns = mBurns;
        var x = world.x;
        var y = world.y;
        for (var n = 0; n < MOST_BURNS; n++) {
            var best = null as Array?;
            var least = 99.0;
            for (var i = 0; i < burns.size(); i++) {
                var it = burns[i][0] as Prop;
                var dx = it.x - x;
                var dy = it.y - y;
                var ahead = dx * sin + dy * cos;
                // Whether its light can fall between the sides of the view, 45 degrees out.
                if (!it.shown || ahead < -LIGHT_REACH || (dx * cos - dy * sin).abs() - ahead > BURNS_ASIDE) { continue; }
                var off = dx.abs() + dy.abs();
                if (off > past && off < least) {
                    least = off;
                    best = burns[i];
                }
            }
            if (best == null) { return; }
            var lamp = best[0] as Prop;
            lights.add(lamp.x, lamp.y, 0.0, (best[1] as Float) * beat, ALARM_LIGHT, world.level.alarmed ? 0.0 : LIGHT_REACH, world);
            past = least;
        }
    }

    function casts(it as Shadow) as Boolean {
        var from = giant;
        if (from == null || from.state == GIANT_GONE) { return false; }
        it.x = from.x;
        it.y = from.y;
        it.reach = GIANT_SHADOW_REACH;
        return true;
    }

    function extras() as Array<Array<Float> > {
        var at = (arms as Arms).extras();
        var charge = (rush as Adrenaline).charge;
        if (charge != null) { at.add([charge.x, charge.y, charge.z] as Array<Float>); }
        if (mends != null) { at.addAll((mends as Mends).places()); }
        mHitsFrom = at.size();
        (arms as Arms).marks(at);
        mWrecksFrom = at.size();
        if (mWrecks != null) { at.addAll((mWrecks as Wrecks).places()); }
        mMan = at.size();
        if (worker != null) { at.add([(worker as Worker).x, (worker as Worker).y, 0.0] as Array<Float>); }
        mOwn = at.size();
        if (giant != null) { at.addAll((giant as Giant).places()); }
        if (silver != null) { at.addAll((silver as Silver).places()); }
        if (keeper != null) { at.addAll((keeper as Keeper).places()); }
        if (sunside != null) { at.addAll((sunside as Sunside).places()); }
        mWall = at.size();
        if (descent != null) { at.addAll((descent as Descent).places()); }
        if (ice != null) { at.addAll((ice as Ice).places()); }
        return at;
    }

    function show(dc as Graphics.Dc, walls as Walls, lights as Lights, i as Number) as Void {
        if (i >= mWall && ice != null) {
            (ice as Ice).show(dc, walls, i - mWall);
        } else if (i >= mWall) {
            slab = (descent as Descent).show(dc, walls, i - mWall);
        } else if (i >= mOwn) {
            if (giant != null) {
                (giant as Giant).show(dc, walls, i - mOwn);
            } else if (keeper != null) {
                (keeper as Keeper).show(dc, walls, lights, i - mOwn);
            } else if (sunside != null) {
                (sunside as Sunside).show(dc, walls, i - mOwn);
            } else {
                (silver as Silver).show(dc, walls, lights, i - mOwn);
            }
        } else if (i >= mMan) {
            (worker as Worker).show(dc, walls, lights);
        } else if (i >= mWrecksFrom) {
            (mWrecks as Wrecks).show(dc, walls, lights, i - mWrecksFrom);
        } else if (i >= mHitsFrom) {
            (arms as Arms).mark(dc, walls, lights, i - mHitsFrom);
        } else if (i < (arms as Arms).burners.size()) {
            (arms as Arms).show(dc, walls, lights, i);
        } else if (i == (arms as Arms).burners.size() && (rush as Adrenaline).charge != null) {
            (rush as Adrenaline).show(dc, walls, lights);
        } else {
            (mends as Mends).show(dc, walls, lights, i - (arms as Arms).burners.size() - ((rush as Adrenaline).charge == null ? 0 : 1));
        }
    }

    function rocket(dc as Graphics.Dc, walls as Walls, lights as Lights, r as Rocket) as Boolean {
        (arms as Arms).flight(dc, walls, lights, r);
        return true;
    }

    function owns(weapon as Number) as Boolean {
        return weapon == GUN;
    }

    // A shot of any kind has gone past every machine but the great ones. Returns where it hit one of those.
    function struck(world as World) as Array<Float>? {
        if (giant != null && (giant as Giant).blinded(world)) {
            world.say("It can't see");
            var head = (giant as Giant).head;
            return [head.x, head.y, head.z] as Array<Float>;
        }
        if (keeper != null && (keeper as Keeper).struck(world)) { return [(keeper as Keeper).x, (keeper as Keeper).y, (keeper as Keeper).z] as Array<Float>; }
        var s = Math.sin(world.heading).toFloat() * AIM_STEP;
        var c = Math.cos(world.heading).toFloat() * AIM_STEP;
        var x = world.x;
        var y = world.y;
        var cells = world.level.cells;
        for (var i = 0; i < AIM_MOST; i++) {
            x += s;
            y += c;
            var what = cells[y.toNumber() * LEVEL_WIDE + x.toNumber()];
            if (what == CELL_SOLID || what >= CELL_DOOR && world.doors[what - CELL_DOOR].open < DOOR_OPEN_ENOUGH) { break; }
        }
        for (var i = 0; i < mProps.size(); i++) {
            if (mProps[i][0] == x.toNumber() && mProps[i][1] == y.toNumber()) { happen(ON_SHOT, i, world); }
        }
        return null;
    }

    private function enter(world as World) as Void {
        var x = mCell % LEVEL_WIDE;
        var y = mCell / LEVEL_WIDE % LEVEL_HIGH;
        for (var i = 0; i < mRules.size(); i++) {
            var r = mRules[i] as Array<Number>;
            if (r[0] == ON_ENTER && x >= r[1] && y >= r[2] && x <= r[3] && y <= r[4] && due(r[5], r[7])) {
                run(i, world);
                i--;
            }
        }
    }

    private function happen(event as Number, which as Number, world as World) as Void {
        for (var i = 0; i < mRules.size(); i++) {
            var r = mRules[i];
            if (r[0] == event && r[1] == which && due(r[5] as Number, r[7] as Number)) {
                run(i, world);
                // What it did may have run others.
                i = -1;
            }
        }
        if (mAgain != null) {
            mRules.add(mAgain as Array);
            mAgain = null;
            findPresses();
        }
    }

    private function run(i as Number, world as World) as Void {
        var rule = mRules[i];
        var acts = rule[6] as Array<Array>;
        mRules.remove(rule);
        mRunning = rule;
        for (var k = 0; k < acts.size() && mAgain == null; k++) { act(acts[k], 0, world); }
        findPresses();
    }

    // `a[at]` says what to do, and what comes after it with what.
    private function act(a as Array, at as Number, world as World) as Void {
        var what = a[at] as Number;
        var one = a.size() > at + 1 ? a[at + 1] : 0;
        if (what == DO_DONE) {
            mMarks |= 1 << (one as Number);
            mCell = -1;
            happen(ON_DONE, one as Number, world);
        } else if (what == DO_PROP) {
            turn(one as Number, a[at + 2] as Number);
        } else if (what == DO_THING) {
            put(one as Number, (a[at + 2] as Number) == 1, world);
        } else if (what == DO_LAMPS) {
            mDimTo = (one as Number) / 100.0;
            mDimMs = a[at + 2] as Number;
        } else if (what == DO_SCENE) {
            open(mScenes[one as Number], world);
        } else if (what == DO_SCREEN) {
            words = mScreens[one as Number][0];
            hint = mScreens[one as Number][1];
            wordsFor = a[at + 2] as Number;
            wordsMs = 0;
            if (words.equals(world.says)) { world.saysFor = 0; }
        } else if (what == DO_WAKE) {
            for (var i = 0; i < world.monsters.size(); i++) {
                if (world.monsters[i].group == one) { world.monsters[i].awake = true; }
            }
        } else if (what == DO_OPEN) {
            world.doors[one as Number].released = true;
            world.unlock();
        } else {
            more(a, at, world);
        }
    }

    private function more(a as Array, at as Number, world as World) as Void {
        var what = a[at] as Number;
        var one = a.size() > at + 1 ? a[at + 1] : 0;
        if (what == DO_ARM) {
            world.armed = a.size() < at + 2 || (one as Number) == 1;
        } else if (what == DO_SOUND) {
            world.sound(one as Number);
        } else if (what == DO_SAY) {
            world.say(one as String);
        } else if (what == DO_TRAIN) {
            mRuns = true;
            (train as Train).fastest = one as Float;
            (train as Train).go(world);
        } else if (what == DO_PACE) {
            mPaces = one as Number;
        } else if (what == DO_CREW) {
            crewMs = one as Number;
            crewFor = crewMs;
        } else if (what == DO_LISTEN) {
            world.listens = (one as Number) == 1;
        } else if (what == DO_SLIDE) {
            mSlides.add([one, a[at + 2], a[at + 3], a[at + 4]]);
        } else if (what == DO_SPACE) {
            spaceMs = one as Number;
            spaceFor = spaceMs;
        } else if (what == DO_CAPTION) {
            caption = one as String;
            captionFor = a[at + 2] as Number;
        } else if (what == DO_SHAKE) {
            world.shook = true;
        } else if (what == DO_LEAVE) {
            world.over = OVER_CLEAR;
        } else if (what == DO_LOSE) {
            lose();
        } else if (what == DO_BLINK) {
            lids = [one, a[at + 2], a[at + 3]] as Array<Number>;
            blinkMs = 0;
        } else if (what == DO_DRAW) {
            // Only its second half, in which it comes up.
            world.swapFor = SWAP_MS / 2;
        } else if (what == DO_DRUM) {
            give(one as Number, world);
        } else if (what == DO_STAND) {
            stand(one as Number, a[at + 2] as Float, a[at + 3] as Float, a[at + 4] as Number, world);
        } else if (what == DO_RUSH) {
            var x = a[at + 3] as Float;
            (rush as Adrenaline).launch(one as Number, a[at + 2] as Number, x > 0 ? [x, a[at + 4] as Float] as Array<Float> : null, world);
        } else if (what == DO_ALARM) {
            world.level.alarm(one as Number == 1);
        } else if (what == DO_BEAM) {
            (beams as Beams).turn(one as Number);
        } else if (what == DO_GHOST) {
            haunt(one as Number, (a[at + 2] as Number) == 1, world);
        } else if (what == DO_BLAST) {
            for (var i = 0; i < world.barrels.size(); i++) {
                if (world.barrels[i].x.toNumber() == one && world.barrels[i].y.toNumber() == a[at + 2]) { world.barrels[i].fuse = 0; }
            }
        } else if (what == DO_FLICKER) {
            mFlickers = one as Number;
        } else if (what == DO_GALE) {
            gale = new Gale(one as Float, a[at + 2] as Float);
        } else if (what == DO_BURST) {
            if (world.doors[one as Number].open < 1) { world.smash(world.doors[one as Number]); }
        } else if (what == DO_FALL) {
            falls = true;
            crewMs = 0;
            crewFor = LAMP_DROPS_MS + HULL_LAMPS * LAMP_FOLLOWS_MS;
        } else if (what == DO_SHUTTERS) {
            (deck as Deck).rise(one as Number);
        } else if (what == DO_PETREL) {
            (deck as Deck).pass();
        } else if (what == DO_DAWN) {
            (deck as Deck).dawn(one as Number);
        } else if (what == DO_HEART) {
            if (heart != null) { (heart as Heart).start(); }
        } else if (what == DO_ADRIFT) {
            (deck as Deck).lift();
        } else if (what == DO_STAY) {
            mHere = [one as Float, a[at + 2] as Float, a[at + 3] as Float, 0.0] as Array<Float>;
        } else if (what == DO_VISOR) {
            if (one == 1) {
                (visor as Visor).owned = true;
                (visor as Visor).down = true;
            } else {
                (visor as Visor).off();
            }
        } else if (what == DO_METAL) {
            (silver as Silver).wake();
        } else if (what == DO_FREEZE) {
            if ((silver as Silver).freeze()) {
                turn(mLeak, 2);
                happen(ON_FROZEN, 0, world);
            } else {
                world.say("Nothing in the break");
                world.sound(CUE_EMPTY);
                mAgain = mRunning;
            }
        } else if (what == DO_KEEPER) {
            (keeper as Keeper).turnTo(one as Number);
        } else if (what == DO_BLINDED) {
            if (!(keeper as Keeper).blind()) {
                world.say("Not while it watches");
                world.sound(CUE_LOCKED);
                mAgain = mRunning;
            }
        } else if (what == DO_SAIL) {
            (sunside as Sunside).turn(one as Number, (a[at + 2] as Number) == 1);
        } else if (what == DO_DESCEND) {
            (descent as Descent).runs = true;
        } else if (what == DO_WIPE) {
            world.halt();
            world.staged = true;
            rime = new Rime(System.getDeviceSettings().screenWidth);
        } else if (what == DO_SPEAK) {
            if (spoken.indexOf(one) < 0) {
                spoken.add(one as Number);
                next = one as Number;
                onSign = a.size() > at + 2;
                if (!onSign && wordsMs > 0) { wordsFor = 0; }
            }
        } else if (what == DO_GAZE) {
            (giant as Giant).turnTo(one as Number, a[at + 2] as Float, a[at + 3] as Float);
        }
    }

    // Shows a thing or takes it away, and with it what keeps the player out of its square.
    private function put(which as Number, shown as Boolean, world as World) as Void {
        var it = world.props[which];
        it.shown = shown;
        world.propsVersion++;
        if (which == mBody) { worker = shown ? new Worker(mOptions[HAS_WORKER] as Array) : null; }
        if (((world.level.story as Array)[0] as Array<Array>)[which][8] != 1) { return; }
        world.level.cells[it.y.toNumber() * LEVEL_WIDE + it.x.toNumber()] = shown ? CELL_BARREL : CELL_FLOOR;
        world.survey();
    }

    // Takes a group's machines away from all but the cameras, or puts them back.
    private function haunt(group as Number, gone as Boolean, world as World) as Void {
        var from = gone ? world.monsters : ghosts;
        var to = gone ? ghosts : world.monsters;
        for (var i = from.size() - 1; i >= 0; i--) {
            var m = from[i];
            if (m.group != group) { continue; }
            from.remove(m);
            to.add(m);
        }
    }

    // Puts a group's machines somewhere else.
    private function stand(group as Number, x as Float, y as Float, facing as Number, world as World) as Void {
        for (var i = 0; i < world.monsters.size() + ghosts.size(); i++) {
            var m = i < world.monsters.size() ? world.monsters[i] : ghosts[i - world.monsters.size()];
            if (m.group != group) { continue; }
            m.x = x;
            m.y = y;
            m.goal = y.toNumber() * LEVEL_WIDE + x.toNumber();
            m.facing = Math.toRadians(facing).toFloat();
            m.turned = m.facing;
            // Until it wakes, its lamp is red and its claw is open.
            m.aims = true;
        }
    }

    // The watch counts references, and never frees what refers to each other.
    function drop() as Void {
        arms = null;
        rush = null;
        mends = null;
        if (silver != null) { (silver as Silver).body = null; }
    }

    // Puts a new drum on the gun at once.
    private function give(drum as Number, world as World) as Void {
        if (owned.indexOf(drum) < 0) { owned = owned.slice(0, null).add(drum); }
        world.carries = owned;
        world.last = world.weapon;
        world.weapon = drum;
        world.swapFor = SWAP_MS;
        world.ammo = world.ammo + BOX_AMMO > FULL_AMMO ? FULL_AMMO : world.ammo + BOX_AMMO;
        world.say(DRUM_NAMES[drum]);
        world.sound(CUE_ROCKETS);
    }

    // Gives a prop's walls the part of another of its states.
    private function turn(prop as Number, state as Number) as Void {
        var own = mProps[prop][2] as Array<Number>;
        dress(own, (mProps[prop][3] as Array<Number>)[state]);
    }

    private function dress(own as Array<Number>, part as Number) as Void {
        for (var i = 0; i < own.size(); i++) { mParts[own[i]] = mParts[own[i]] & ~(31 << 14) | part << 14; }
    }

    private function dim(step as Number, world as World) as Void {
        var by = mDimMs <= step ? 1.0 : step.toFloat() / mDimMs;
        mDims += (mDimTo - mDims) * by;
        mDimMs -= step;
        if (by >= 1) { mDims = mDimTo; }
        world.lamps = by >= 1 ? mDimTo : Math.round(mDims / LAMP_STEP).toFloat() * LAMP_STEP;
    }

    private function glide(step as Number, world as World) as Void {
        for (var i = mSlides.size() - 1; i >= 0; i--) {
            var s = mSlides[i];
            var left = s[3] as Number;
            var by = step >= left ? 1.0 : step.toFloat() / left;
            var dx = (s[1] as Float) * by;
            var dy = (s[2] as Float) * by;
            world.props[s[0] as Number].x += dx;
            world.props[s[0] as Number].y += dy;
            s[1] = (s[1] as Float) - dx;
            s[2] = (s[2] as Float) - dy;
            s[3] = left - step;
            if (by >= 1) { mSlides.remove(s); }
        }
    }

    private function open(next as Array, world as World) as Void {
        if (scene == null) { mHere = [world.x, world.y, Math.toDegrees(world.heading).toFloat(), 0.0, 0.0] as Array<Float>; }
        scene = next;
        mAt = 0;
        mCue = 0;
        world.halt();
        world.staged = true;
        look(world);
    }

    private function film(step as Number, world as World) as Void {
        mAt += step;
        cue(world, false);
        // One of its cues can have opened another.
        if (mAt >= (scene as Array)[0] as Number) {
            shut(world);
        } else {
            look(world);
        }
    }

    // Without what is only heard or seen for a moment, if it is cut short.
    private function cue(world as World, short as Boolean) as Void {
        var cues = (scene as Array)[2] as Array<Array>;
        while (mCue < cues.size() && (short || cues[mCue][0] as Number <= mAt)) {
            var c = cues[mCue];
            var what = c[1] as Number;
            mCue++;
            if (!short || what != DO_SOUND && what != DO_SHAKE && what != DO_SCREEN && what != DO_CAPTION && what != DO_SPEAK && what != DO_CREW && what != DO_SPACE && what != DO_BLINK) { act(c, 1, world); }
        }
    }

    // Puts the camera where it is at this time, and turns it the shorter way.
    private function look(world as World) as Void {
        var eyes = (scene as Array)[1] as Array<Array<Float> >;
        if (eyes.size() == 0) { return; }
        var i = 0;
        while (i + 1 < eyes.size() && eyes[i + 1][0] <= mAt) { i++; }
        var from = place(eyes[i]);
        if (i + 1 < eyes.size()) {
            var to = place(eyes[i + 1]);
            var part = smooth((mAt - eyes[i][0]) / (eyes[i + 1][0] - eyes[i][0]));
            var turn = to[2] - from[2];
            turn = turn > 180 ? turn - 360 : turn < -180 ? turn + 360 : turn;
            from = [from[0] + (to[0] - from[0]) * part, from[1] + (to[1] - from[1]) * part, from[2] + turn * part, from[3] + (to[3] - from[3]) * part, from[4] + (to[4] - from[4]) * part] as Array<Float>;
        }
        world.x = from[0];
        world.y = from[1];
        world.z = world.level.height(from[0], from[1], 0.0) + from[4];
        var way = Math.toRadians(from[2]).toFloat();
        world.heading = way < 0 ? way + TURN : way >= TURN ? way - TURN : way;
        tip = from[3];
    }

    // Of a key with only a time, where the player stands. How much higher than their eyes it is comes last, if at all.
    private function place(key as Array<Float>) as Array<Float> {
        if (key.size() == 1) { return mHere; }
        var at = key.slice(1, null);
        if (at.size() == 4) { at.add(0.0); }
        return at;
    }

    private function shut(world as World) as Void {
        if (((scene as Array)[1] as Array).size() > 0) {
            world.x = mHere[0];
            world.y = mHere[1];
            world.heading = Math.toRadians(mHere[2]).toFloat();
            world.z = world.level.height(world.x, world.y, 0.0);
            tip = 0.0;
        }
        scene = null;
        world.staged = false;
        mCell = -1;
    }

    // Ends a scene or a ride now. Returns whether there was one.
    function cut(world as World) as Boolean {
        if (rides) {
            mGone = mLong.toFloat();
            return true;
        }
        if (scene == null) { return false; }
        wordsFor = 0;
        captionFor = 0;
        lineFor = 0;
        next = -1;
        spaceFor = 0;
        crewFor = 0;
        blinkMs = -1;
        cue(world, true);
        shut(world);
        mDims = mDimTo;
        world.lamps = mDims;
        while (mSlides.size() > 0) { glide((mSlides[0] as Array)[3] as Number, world); }
        return true;
    }

    // Flyers that go along beside the train that the player rides.
    private function pace(step as Number, world as World) as Void {
        var on = train as Train;
        if (!on.aboard || !on.moves()) { return; }
        if (mFaces > 0 && world.x > FACES_FROM) {
            var left = FACES - world.heading;
            left = left > Math.PI ? left - TURN : left < -Math.PI ? left + TURN : left;
            world.heading += left * (step < mFaces ? step.toFloat() / mFaces : 1.0);
            world.heading = world.heading < 0 ? world.heading + TURN : world.heading >= TURN ? world.heading - TURN : world.heading;
            // Away from the cab, which would hide half of what comes.
            var part = step < mFaces ? step.toFloat() / mFaces : 1.0;
            world.x += (on.nose - STANDS_BACK - world.x) * part;
            world.y += (on.row + 0.5 - STANDS_ASIDE - world.y) * part;
            mFaces -= step;
        }
        var by = PACE_SPEED * step / 1000;
        var ahead = PACE_AHEAD;
        for (var i = 0; i < world.monsters.size(); i++) {
            var m = world.monsters[i];
            if (m.group != mPaces || m.dyingFor >= 0) { continue; }
            var toX = world.x + ahead * (on.speed > 0 ? 1 : -1);
            toX = toX < PACE_LEAST ? PACE_LEAST : toX > PACE_MOST ? PACE_MOST : toX;
            var dx = toX - m.x;
            var dy = on.row + 0.5 - PACE_ASIDE - m.y;
            m.x += dx > by ? by : dx < -by ? -by : dx;
            m.y += dy > by ? by : dy < -by ? -by : dy;
            m.goal = m.y.toNumber() * LEVEL_WIDE + m.x.toNumber();
            m.awake = true;
            ahead += PACE_APART;
        }
    }
}
