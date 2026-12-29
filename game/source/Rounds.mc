import Toybox.Lang;
import Toybox.Math;

const PATROL_SPEED = 0.75;
const PATROL_NEAR = 0.05;
// How far to the side of the way on a player may look and not see the door behind them, as the sine of it.
const LOOKS_ON = 0.72;
// So far past the middle of the second room its far door would soon open.
const ROUND_LAST = 0.9;

// Two rooms that are the same. Whoever is far enough into the second is put back into the first, with its doors as they were, and so walks straight on for ever.
class Rounds {
    var many as Number = 0;
    private var mAt as Float;
    private var mBack as Float;
    private var mBelow as Float;
    // From the way in to the far one that never opens.
    private var mDoors as Array<Number>;

    function initialize(from as Array) {
        mAt = from[0] as Float;
        mBack = from[1] as Float;
        mBelow = from[2] as Float;
        mDoors = from[3] as Array<Number>;
    }

    function keep() as Array {
        return [many];
    }

    function take(a as Array, world as World) as Void {
        many = a[0] as Number;
    }

    // How far west of the player their picture is, for the camera that both rooms' screens show.
    function aside(world as World) as Float {
        return world.y < mBelow && world.x > world.doors[mDoors[1]].x + 1 ? mBack : 0.0;
    }

    // Returns whether the player has just been put back.
    function advance(world as World, arms as Arms) as Boolean {
        if (world.x < mAt || world.y > mBelow) { return false; }
        var behind = world.doors[mDoors[1]];
        if (behind.open > 0 && Math.sin(world.heading) < LOOKS_ON && world.x < mAt + ROUND_LAST) { return false; }
        // Only one of the rooms has the end of a link in its wall.
        arms.stepOut(world);
        world.x -= mBack;
        world.doors[mDoors[0]].open = behind.open;
        behind.open = world.doors[mDoors[2]].open;
        world.doors[mDoors[2]].open = 0.0;
        world.shots = [] as Array<Shot>;
        world.flying = [] as Array<Rocket>;
        world.blasts = [] as Array<Remains>;
        world.puffs = [] as Array<Remains>;
        many++;
        return true;
    }
}

// Machines that go round and round until something wakes them.
class Patrol {
    private var mGroup as Number;
    // x and y of each place on the way.
    private var mWay as Array<Float>;
    private var mNext as Array<Number> = [] as Array<Number>;

    function initialize(from as Array) {
        mGroup = from[0] as Number;
        mWay = from[1] as Array<Float>;
        // Each of the group sets off for another place.
        for (var i = 0; i < mWay.size() / 2; i++) { mNext.add(i); }
    }

    function keep() as Array {
        return mNext as Array;
    }

    function take(a as Array, world as World) as Void {
        mNext = a as Array<Number>;
    }

    function advance(step as Number, world as World) as Void {
        var by = PATROL_SPEED * step / 1000;
        var which = 0;
        for (var i = 0; i < world.monsters.size(); i++) {
            var m = world.monsters[i];
            if (m.group != mGroup) { continue; }
            var n = which % mNext.size();
            which++;
            if (m.awake || m.dyingFor >= 0) { continue; }
            var to = mNext[n];
            var dx = mWay[2 * to] - m.x;
            var dy = mWay[2 * to + 1] - m.y;
            var far = Math.sqrt(dx * dx + dy * dy).toFloat();
            if (far < PATROL_NEAR + by) {
                mNext[n] = (to + 1) % mNext.size();
                continue;
            }
            m.x += dx / far * by;
            m.y += dy / far * by;
            m.gone += by;
            m.facing = Math.atan2(dx, dy).toFloat();
            m.goal = m.y.toNumber() * LEVEL_WIDE + m.x.toNumber();
        }
    }
}
