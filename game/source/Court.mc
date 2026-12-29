import Toybox.Lang;
import Toybox.Math;

// How near the player comes before a machine makes way, and how fast it does.
const COURT_NEAR = 2.9;
const COURT_SPEED = 1.15;

// Machines that mean no harm. They look at the player, and each goes to a place of its own when they come near.
(:extendedCode)
class Court {
    private var mGroup as Number;
    // x and y for each, in the order of the group.
    private var mPlaces as Array<Float>;
    private var mGoes as Array<Boolean> = [] as Array<Boolean>;
    var moved as Boolean = false;

    function initialize(from as Array) {
        mGroup = from[0] as Number;
        mPlaces = from[1] as Array<Float>;
        for (var i = 0; i < mPlaces.size(); i += 2) { mGoes.add(false); }
    }

    function keep() as Array {
        return [mGoes, moved];
    }

    function take(a as Array, world as World) as Void {
        mGoes = a[0] as Array<Boolean>;
        moved = a[1] as Boolean;
    }

    // Returns whether the first of them has just made way.
    function advance(step as Number, world as World) as Boolean {
        var before = moved;
        var by = COURT_SPEED * step / 1000;
        var which = 0;
        var monsters = world.monsters;
        for (var i = 0, last = monsters.size(); i < last; i++) {
            var m = monsters[i];
            if (m.group != mGroup) { continue; }
            var n = which;
            which++;
            var dx = world.x - m.x;
            var dy = world.y - m.y;
            m.facing = Math.atan2(dx, dy).toFloat();
            if (!mGoes[n]) {
                mGoes[n] = dx * dx + dy * dy < COURT_NEAR * COURT_NEAR;
                continue;
            }
            moved = true;
            dx = mPlaces[2 * n] - m.x;
            dy = mPlaces[2 * n + 1] - m.y;
            var far = Math.sqrt(dx * dx + dy * dy).toFloat();
            if (far < by) { continue; }
            m.x += dx / far * by;
            m.y += dy / far * by;
            m.gone += by;
            m.goal = m.y.toNumber() * LEVEL_WIDE + m.x.toNumber();
        }
        return moved && !before;
    }
}
